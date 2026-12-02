"""Adiciona modelos da Kenney (com textura embutida) ao entregas/KitCidade.zip e a uma pasta para importar no Studio.
Uso: python adicionar_ao_kit.py <pasta_kit_kenney_extraido> <pasta_saida_para_importar> nome1 nome2 ...
Ex.: python adicionar_ao_kit.py C:/.../AssetsCidade/KenneyRoads C:/.../AssetsCidade/ParaImportar6 road-crossing light-square-double
"""
import json, os, struct, sys, zipfile, shutil

AQUI = os.path.dirname(os.path.abspath(__file__))
ZIP = os.path.join(AQUI, "..", "..", "entregas", "KitCidade.zip")

def embutir(origem: str) -> bytes:
    b = open(origem, "rb").read()
    assert b[:4] == b"glTF"
    jlen = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jlen])
    resto = b[20 + jlen:]
    binario = b""
    if len(resto) >= 8:
        binario = resto[8:8 + struct.unpack("<I", resto[:4])[0]]
    for img in j.get("images", []):
        uri = img.pop("uri", None)
        if uri is None:
            continue
        png = open(os.path.join(os.path.dirname(origem), uri), "rb").read()
        while len(binario) % 4:
            binario += b"\x00"
        j.setdefault("bufferViews", []).append({"buffer": 0, "byteOffset": len(binario), "byteLength": len(png)})
        img["bufferView"] = len(j["bufferViews"]) - 1
        img["mimeType"] = "image/png"
        binario += png
    while len(binario) % 4:
        binario += b"\x00"
    j["buffers"] = [{"byteLength": len(binario)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(binario)
    return b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(binario)) + b"BIN\x00" + binario

kit, saida, nomes = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(saida, exist_ok=True)
with zipfile.ZipFile(ZIP) as z:
    existentes = set(z.namelist())
    prefixo = os.path.dirname(next(n for n in existentes if n.endswith(".glb")))
novos = {}
for nome in nomes:
    origem = None
    for d, _, fs in os.walk(kit):
        if nome + ".glb" in fs and "GLB" in d:
            origem = os.path.join(d, nome + ".glb")
            break
    if not origem:
        print("NAO ACHEI", nome)
        continue
    dados = embutir(origem)
    open(os.path.join(saida, nome + ".glb"), "wb").write(dados)
    novos[(prefixo + "/" if prefixo else "") + nome + ".glb"] = dados
# regrava o zip (substitui se já existir)
tmp = ZIP + ".tmp"
with zipfile.ZipFile(ZIP) as zin, zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
    for item in zin.infolist():
        if item.filename not in novos:
            zout.writestr(item, zin.read(item.filename))
    for nome, dados in novos.items():
        zout.writestr(nome, dados)
shutil.move(tmp, ZIP)
print("adicionados ao KitCidade.zip:", ", ".join(sorted(novos)))
