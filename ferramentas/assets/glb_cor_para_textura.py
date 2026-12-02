"""Converte .glb que usa só baseColorFactor (cor por material) em .glb com textura-paleta embutida.
Junta todas as malhas (aplicando as transformações dos nós) numa malha só.
Uso: python glb_cor_para_textura.py <saida_dir> <arquivo.glb> [...]
"""
import json, math, os, struct, sys, zlib

def srgb(c):
    c = max(0.0, min(1.0, c))
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055

def png_rgb(w, h, pixels):
    raw = b"".join(b"\x00" + bytes(pixels[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

def matmul(a, b):
    return [sum(a[r + 4 * k] * b[k + 4 * c] for k in range(4)) for c in range(4) for r in range(4)]  # coluna-maior

def mat_no(n):
    if "matrix" in n:
        return n["matrix"]
    t = n.get("translation", [0, 0, 0]); r = n.get("rotation", [0, 0, 0, 1]); s = n.get("scale", [1, 1, 1])
    x, y, z, w = r
    R = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0,
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0,
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0,
         0, 0, 0, 1]
    for c in range(3):
        for r_ in range(3):
            R[c * 4 + r_] *= s[c]
    R[12], R[13], R[14] = t
    return R

def aplicar(m, p, w=1.0):
    return tuple(m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r] * w for r in range(3))

TIPOS = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def ler_acc(j, binario, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    fmt = TIPOS[a["componentType"]]; n = NCOMP[a["type"]]; tam = struct.calcsize(fmt)
    passo = bv.get("byteStride", tam * n)
    ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    return [struct.unpack_from("<%d%s" % (n, fmt), binario, ini + k * passo) for k in range(a["count"])]

def converter(arq, saida):
    b = open(arq, "rb").read()
    jlen = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jlen])
    resto = b[20 + jlen:]
    binario = resto[8:8 + struct.unpack("<I", resto[:4])[0]]
    mats = j.get("materials", [])
    cor = lambda mi: (mats[mi].get("pbrMetallicRoughness", {}).get("baseColorFactor", [0.8, 0.8, 0.8, 1])[:3] if mi is not None and mi < len(mats) else [0.8, 0.8, 0.8])
    tris = []  # (material, (p,n) x3)
    def visitar(ni, pai):
        n = j["nodes"][ni]
        m = matmul(pai, mat_no(n))
        if "mesh" in n:
            for pr in j["meshes"][n["mesh"]]["primitives"]:
                if pr.get("mode", 4) != 4:
                    continue
                P = ler_acc(j, binario, pr["attributes"]["POSITION"])
                N = ler_acc(j, binario, pr["attributes"]["NORMAL"]) if "NORMAL" in pr["attributes"] else None
                I = [x[0] for x in ler_acc(j, binario, pr["indices"])] if "indices" in pr else list(range(len(P)))
                for k in range(0, len(I) - 2, 3):
                    tri = []
                    for idx in I[k:k + 3]:
                        p = aplicar(m, P[idx])
                        nn = aplicar(m, N[idx], 0.0) if N else None
                        tri.append((p, nn))
                    tris.append((pr.get("material"), tri, n.get("name", "Parte")))
        for c in n.get("children", []):
            visitar(c, m)
    ident = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    cena = j["scenes"][j.get("scene", 0)]
    for ni in cena["nodes"]:
        visitar(ni, ident)
    usados = sorted({t[0] for t in tris}, key=lambda x: -1 if x is None else x)
    lado = math.ceil(math.sqrt(len(usados))); B = 4; W = H = max(4, lado * B)
    pix = [255] * (W * H * 3); uv = {}
    for i, mi in enumerate(usados):
        gx, gy = i % lado, i // lado
        r, g, bb = (int(round(srgb(c) * 255)) for c in cor(mi))
        for y in range(gy * B, gy * B + B):
            for x in range(gx * B, gx * B + B):
                o = (y * W + x) * 3; pix[o:o + 3] = [r, g, bb]
        uv[mi] = ((gx * B + B / 2) / W, (gy * B + B / 2) / H)
    LIM = 15000
    if POR_NO:
        grupos = {}
        for t in tris:
            grupos.setdefault(t[2], []).append(t)
        pedacos, nomes_p = [], []
        for gn, lista in grupos.items():
            for k in range(0, len(lista), LIM):
                pedacos.append(lista[k:k + LIM]); nomes_p.append(gn if len(lista) <= LIM else "%s_%d" % (gn, k // LIM + 1))
        return escrever_pedacos(pedacos, uv, W, H, pix, arq, saida, len(usados), nomes_p)
    pedacos = [tris[k:k + LIM] for k in range(0, len(tris), LIM)]
    if len(pedacos) > 1:
        return escrever_pedacos(pedacos, uv, W, H, pix, arq, saida, len(usados))
    pos, nor, uvs = [], [], []
    for mi, tri, _ in tris:
        a, b_, c = (t[0] for t in tri)
        u = [b_[i] - a[i] for i in range(3)]; w = [c[i] - a[i] for i in range(3)]
        fn = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
        L = math.sqrt(sum(x * x for x in fn)) or 1.0; fn = tuple(x / L for x in fn)
        for p, nn in tri:
            pos.extend(p)
            if nn:
                l = math.sqrt(sum(x * x for x in nn)) or 1.0; nn = tuple(x / l for x in nn)
            nor.extend(nn or fn); uvs.extend(uv[mi])
    nv = len(pos) // 3
    bp = struct.pack("<%df" % len(pos), *pos); bn = struct.pack("<%df" % len(nor), *nor); bu = struct.pack("<%df" % len(uvs), *uvs)
    img = png_rgb(W, H, pix)
    dados = bp + bn + bu + img
    while len(dados) % 4:
        dados += b"\x00"
    mn = [min(pos[i::3]) for i in range(3)]; mx = [max(pos[i::3]) for i in range(3)]
    nome = os.path.splitext(os.path.basename(arq))[0]
    out = {
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": nome}],
        "meshes": [{"name": nome, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "material": 0}]}],
        "materials": [{"name": nome, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
        "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9728, "minFilter": 9728}],
        "images": [{"bufferView": 3, "mimeType": "image/png"}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": nv, "type": "VEC3", "min": mn, "max": mx},
            {"bufferView": 1, "componentType": 5126, "count": nv, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": nv, "type": "VEC2"}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": len(bp)},
            {"buffer": 0, "byteOffset": len(bp), "byteLength": len(bn)},
            {"buffer": 0, "byteOffset": len(bp) + len(bn), "byteLength": len(bu)},
            {"buffer": 0, "byteOffset": len(bp) + len(bn) + len(bu), "byteLength": len(img)}],
        "buffers": [{"byteLength": len(dados)}],
    }
    js = json.dumps(out, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(dados)
    open(os.path.join(saida, nome + ".glb"), "wb").write(
        b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(dados)) + b"BIN\x00" + dados)
    return nome, len(usados), len(tris), [round(mx[i] - mn[i], 2) for i in range(3)]

def escrever_pedacos(pedacos, uv, W, H, pix, arq, saida, nmat, nomes_p=None):
    nome = os.path.splitext(os.path.basename(arq))[0]
    dados = b""; views = []; accs = []; meshes = []; nodes = []
    def add_view(buf):
        nonlocal dados
        while len(dados) % 4:
            dados += b"\x00"
        views.append({"buffer": 0, "byteOffset": len(dados), "byteLength": len(buf)})
        dados += buf
        return len(views) - 1
    tot = [0, 0, 0]; mins = [1e9] * 3; maxs = [-1e9] * 3
    for k, ped in enumerate(pedacos):
        pos, nor, uvs = [], [], []
        for mi, tri, _ in ped:
            a, b_, c = (t[0] for t in tri)
            u = [b_[i] - a[i] for i in range(3)]; w = [c[i] - a[i] for i in range(3)]
            fn = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
            L = math.sqrt(sum(x * x for x in fn)) or 1.0; fn = tuple(x / L for x in fn)
            for p, nn in tri:
                pos.extend(p)
                if nn:
                    l = math.sqrt(sum(x * x for x in nn)) or 1.0; nn = tuple(x / l for x in nn)
                nor.extend(nn or fn); uvs.extend(uv[mi])
        nv = len(pos) // 3
        mn = [min(pos[i::3]) for i in range(3)]; mx = [max(pos[i::3]) for i in range(3)]
        for i in range(3):
            mins[i] = min(mins[i], mn[i]); maxs[i] = max(maxs[i], mx[i])
        vp = add_view(struct.pack("<%df" % len(pos), *pos)); vn_ = add_view(struct.pack("<%df" % len(nor), *nor)); vu = add_view(struct.pack("<%df" % len(uvs), *uvs))
        accs += [{"bufferView": vp, "componentType": 5126, "count": nv, "type": "VEC3", "min": mn, "max": mx},
                 {"bufferView": vn_, "componentType": 5126, "count": nv, "type": "VEC3"},
                 {"bufferView": vu, "componentType": 5126, "count": nv, "type": "VEC2"}]
        b0 = len(accs) - 3
        nm = nomes_p[k] if nomes_p else "%s_Parte%d" % (nome, k + 1)
        meshes.append({"name": nm, "primitives": [{"attributes": {"POSITION": b0, "NORMAL": b0 + 1, "TEXCOORD_0": b0 + 2}, "material": 0}]})
        nodes.append({"mesh": k, "name": nm})
    vi = add_view(png_rgb(W, H, pix))
    while len(dados) % 4:
        dados += b"\x00"
    out = {"asset": {"version": "2.0"}, "scene": 0,
           "scenes": [{"nodes": [len(nodes)]}],
           "nodes": nodes + [{"name": nome, "children": list(range(len(nodes)))}],
           "meshes": meshes,
           "materials": [{"name": nome, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
           "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9728, "minFilter": 9728}],
           "images": [{"bufferView": vi, "mimeType": "image/png"}],
           "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(dados)}]}
    js = json.dumps(out, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(dados)
    open(os.path.join(saida, nome + ".glb"), "wb").write(
        b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(dados)) + b"BIN\x00" + dados)
    return nome, nmat, sum(len(p) for p in pedacos), "em %d partes" % len(pedacos), [round(maxs[i] - mins[i], 2) for i in range(3)]

POR_NO = "--por-no" in sys.argv
argv = [a for a in sys.argv[1:] if a != "--por-no"]
saida = argv[0]
os.makedirs(saida, exist_ok=True)
for a in argv[1:]:
    print(*converter(a, saida))
