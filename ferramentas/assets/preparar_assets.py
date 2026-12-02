"""Monta a pasta ParaImportar: .glb da Kenney com textura embutida + .fbx escolhidos (armas, palmeiras, móveis)."""
import json, struct, os, shutil, sys

base = sys.argv[1]
saida = os.path.join(base, "ParaImportar")
if os.path.isdir(saida):
    shutil.rmtree(saida)
os.makedirs(saida)

def embutir(origem, destino):
    b = open(origem, "rb").read()
    assert b[:4] == b"glTF"
    jlen = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jlen])
    resto = b[20 + jlen:]
    binario = b""
    if len(resto) >= 8:
        blen = struct.unpack("<I", resto[:4])[0]
        binario = resto[8:8 + blen]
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
    out = b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(binario)) + b"BIN\x00" + binario
    open(destino, "wb").write(out)

GLB = {
    "CarKit": ("", ["police", "sedan", "sedan-sports", "suv", "suv-luxury", "taxi", "van", "delivery",
                    "hatchback-sports", "truck", "ambulance", "garbage-truck", "cone", "box"]),
    "CityKitIndustrial": ("industrial-", [f"building-{c}" for c in "abcdefghijklmnopqrst"] +
                          ["shipping-container-a", "shipping-container-b", "shipping-container-c",
                           "detail-tank", "detail-tank-large", "water-tower"]),
    "FoodKit": ("", ["burger", "fries", "soda-can", "hot-dog", "pizza", "pizza-box", "taco", "sandwich",
                     "styrofoam-dinner", "cup-coffee", "soda-bottle", "donut"]),
}
FBX = {
    "GunPack": ["Pistol_1", "Pistol_2", "Revolver_1", "Shotgun_1", "Shotgun_SawedOff",
                "SubmachineGun_1", "SubmachineGun_2", "AssaultRifle_1", "AssaultRifle2_1"],
    "PalmasExoticas": ["ExoticPalmDefalt", "ExoticPalmCurve", "ExoticPalmYoung", "ExoticPalmOld", "ExoticPalmBaby"],
    "FurnitureKit": ["kitchenBar", "kitchenBarEnd", "stoolBar", "tableGlass", "tableCoffeeGlass", "loungeSofa",
                     "desk", "chairDesk", "computerScreen", "cardboardBoxClosed", "trashcan", "speaker",
                     "lampSquareFloor", "pottedPlant", "kitchenFridge", "kitchenStove", "table", "chair"],
}

def achar(pasta, nome):
    for d, _, fs in os.walk(os.path.join(base, pasta)):
        if nome in fs:
            return os.path.join(d, nome)
    return None

n = 0
for kit, (prefixo, nomes) in GLB.items():
    for nome in nomes:
        f = None
        for d, _, fs in os.walk(os.path.join(base, kit)):
            if nome + ".glb" in fs and "GLB" in d:
                f = os.path.join(d, nome + ".glb")
                break
        if not f:
            print("NAO ACHEI", kit, nome)
            continue
        embutir(f, os.path.join(saida, prefixo + nome + ".glb"))
        n += 1
for kit, nomes in FBX.items():
    for nome in nomes:
        f = achar(kit, nome + ".fbx")
        if not f:
            print("NAO ACHEI", kit, nome)
            continue
        shutil.copy(f, os.path.join(saida, nome + ".fbx"))
        n += 1
# textura das palmeiras ao lado dos .fbx (o importador procura na mesma pasta)
t = achar("PalmasExoticas", "LowPolyTextureMap.png")
if t:
    shutil.copy(t, os.path.join(saida, "LowPolyTextureMap.png"))
print("modelos prontos:", n)
