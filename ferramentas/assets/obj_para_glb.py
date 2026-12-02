"""Converte OBJ+MTL (cores Kd por material) em .glb com uma textura-paleta embutida.
Cada material vira um bloco de cor na textura; os UVs de cada face apontam para o bloco do seu material.
Uso: python obj_para_glb.py <saida_dir> <arquivo.obj> [<arquivo.obj> ...]
"""
import json, os, struct, sys, zlib, math

def srgb(c):
    c = max(0.0, min(1.0, c))
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055

def png_rgb(w, h, pixels):
    raw = b"".join(b"\x00" + bytes(pixels[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

def ler_mtl(caminho):
    cores, atual = {}, None
    for l in open(caminho, encoding="utf-8", errors="ignore"):
        p = l.split()
        if not p:
            continue
        if p[0] == "newmtl":
            atual = " ".join(p[1:]); cores[atual] = (0.8, 0.8, 0.8)
        elif p[0] == "Kd" and atual:
            cores[atual] = tuple(float(x) for x in p[1:4])
    return cores

def converter(obj, saida):
    textura = None
    if "::" in obj:
        obj, textura = obj.split("::", 1)
    pasta = os.path.dirname(obj)
    v, vn, vt, faces, mat, cores = [], [], [], [], None, {}
    for l in open(obj, encoding="utf-8", errors="ignore"):
        p = l.split()
        if not p:
            continue
        if p[0] == "v":
            v.append(tuple(float(x) for x in p[1:4]))
        elif p[0] == "vn":
            vn.append(tuple(float(x) for x in p[1:4]))
        elif p[0] == "vt":
            vt.append((float(p[1]), float(p[2]) if len(p) > 2 else 0.0))
        elif p[0] == "mtllib":
            m = os.path.join(pasta, " ".join(p[1:]))
            if os.path.exists(m):
                cores.update(ler_mtl(m))
        elif p[0] == "usemtl":
            mat = " ".join(p[1:])
        elif p[0] == "f":
            idx = []
            for t in p[1:]:
                s = t.split("/")
                vi = int(s[0]); vi = vi - 1 if vi > 0 else len(v) + vi
                ni = None
                if len(s) >= 3 and s[2]:
                    ni = int(s[2]); ni = ni - 1 if ni > 0 else len(vn) + ni
                ti = None
                if len(s) >= 2 and s[1]:
                    ti = int(s[1]); ti = ti - 1 if ti > 0 else len(vt) + ti
                idx.append((vi, ni, ti))
            for k in range(1, len(idx) - 1):
                faces.append((mat, idx[0], idx[k], idx[k + 1]))
    nomes = sorted({f[0] for f in faces}, key=lambda x: str(x))
    # paleta: blocos 4x4 numa grade
    lado = math.ceil(math.sqrt(len(nomes)))
    B = 4
    W = H = max(4, lado * B)
    pix = [255] * (W * H * 3)
    uv_mat = {}
    for i, n in enumerate(nomes):
        gx, gy = i % lado, i // lado
        r, g, b = (int(round(srgb(c) * 255)) for c in cores.get(n, (0.8, 0.8, 0.8)))
        for y in range(gy * B, gy * B + B):
            for x in range(gx * B, gx * B + B):
                o = (y * W + x) * 3
                pix[o:o + 3] = [r, g, b]
        uv_mat[n] = ((gx * B + B / 2) / W, (gy * B + B / 2) / H)
    pos, nor, uvs = [], [], []
    for m, *tri in faces:
        a, b_, c = (v[t[0]] for t in tri)
        ux, uy, uz = b_[0] - a[0], b_[1] - a[1], b_[2] - a[2]
        wx, wy, wz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        fn = (uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx)
        L = math.sqrt(sum(x * x for x in fn)) or 1.0
        fn = tuple(x / L for x in fn)
        for t in tri:
            pos.extend(v[t[0]])
            nor.extend(vn[t[1]] if t[1] is not None and t[1] < len(vn) else fn)
            if textura and t[2] is not None and t[2] < len(vt):
                uvs.extend((vt[t[2]][0], 1.0 - vt[t[2]][1]))
            else:
                uvs.extend(uv_mat[m])
    n_v = len(pos) // 3
    bp = struct.pack("<%df" % len(pos), *pos)
    bn = struct.pack("<%df" % len(nor), *nor)
    bu = struct.pack("<%df" % len(uvs), *uvs)
    img = open(textura, "rb").read() if textura else png_rgb(W, H, pix)
    binario = bp + bn + bu + img
    while len(binario) % 4:
        binario += b"\x00"
    mn = [min(pos[i::3]) for i in range(3)]
    mx = [max(pos[i::3]) for i in range(3)]
    nome = os.path.splitext(os.path.basename(obj))[0]
    j = {
        "asset": {"version": "2.0"},
        "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": nome}],
        "meshes": [{"name": nome, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "material": 0}]}],
        "materials": [{"name": nome, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
        "textures": [{"source": 0, "sampler": 0}],
        "samplers": [{"magFilter": 9728, "minFilter": 9728}],
        "images": [{"bufferView": 3, "mimeType": "image/png", "name": nome + "_paleta"}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": n_v, "type": "VEC3", "min": mn, "max": mx},
            {"bufferView": 1, "componentType": 5126, "count": n_v, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": n_v, "type": "VEC2"},
        ],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": len(bp)},
            {"buffer": 0, "byteOffset": len(bp), "byteLength": len(bn)},
            {"buffer": 0, "byteOffset": len(bp) + len(bn), "byteLength": len(bu)},
            {"buffer": 0, "byteOffset": len(bp) + len(bn) + len(bu), "byteLength": len(img)},
        ],
        "buffers": [{"byteLength": len(binario)}],
    }
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(binario)
    out = b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(binario)) + b"BIN\x00" + binario
    open(os.path.join(saida, nome + ".glb"), "wb").write(out)
    return nome, len(nomes), n_v // 3, [round(x, 2) for x in (mx[0] - mn[0], mx[1] - mn[1], mx[2] - mn[2])]

saida = sys.argv[1]
os.makedirs(saida, exist_ok=True)
for o in sys.argv[2:]:
    print(*converter(o, saida))
