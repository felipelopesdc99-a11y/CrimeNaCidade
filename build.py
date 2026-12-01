"""Monta o arquivo .rbxlx (place do Roblox Studio) a partir de src/ + mapa provisório."""
import math
import os
import sys
from xml.sax.saxutils import escape

SRC = os.path.join(os.path.dirname(__file__), "src")
OUT = sys.argv[1]

_ref = [0]


def ref():
    _ref[0] += 1
    return f"RBX{_ref[0]:08X}"


def color(r, g, b):
    return (0xFF << 24) | (r << 16) | (g << 8) | b


MAT = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "WoodPlanks": 528,
       "Marble": 784, "Slate": 800, "Concrete": 816, "Brick": 848, "Metal": 1088, "Grass": 1280}


# ---------------------------------------------------------------- scripts
def script_item(cls, name, source):
    if "]]>" in source:
        source = source.replace("]]>", "]]]]><![CDATA[>")
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
            f'</Properties>')


def classify(fname):
    if fname.endswith(".server.lua"):
        return "Script", fname[:-len(".server.lua")]
    if fname.endswith(".client.lua"):
        return "LocalScript", fname[:-len(".client.lua")]
    return "ModuleScript", fname[:-len(".lua")]


def build_dir(path, name):
    """Pasta -> Folder, ou script se tiver init*.lua dentro."""
    entries = sorted(os.listdir(path))
    init = next((e for e in entries if e.startswith("init.")), None)
    if init:
        cls, _ = classify(init)
        with open(os.path.join(path, init), encoding="utf-8") as f:
            xml = script_item(cls, name, f.read())
        entries.remove(init)
    else:
        xml = f'<Item class="Folder" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>'
    xml += children(path, entries)
    return xml + "</Item>"


def children(path, entries):
    xml = ""
    for e in entries:
        full = os.path.join(path, e)
        if os.path.isdir(full):
            xml += build_dir(full, e)
        elif e.endswith(".lua"):
            cls, nm = classify(e)
            with open(full, encoding="utf-8") as f:
                xml += script_item(cls, nm, f.read()) + "</Item>"
    return xml


def service(cls, inner):
    return f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{cls}</string></Properties>{inner}</Item>'


# ---------------------------------------------------------------- mapa
def part(name, pos, size, rgb, mat="SmoothPlastic", cls="Part", transp=0.0, collide=True):
    x, y, z = pos
    sx, sy, sz = size
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<bool name="Anchored">true</bool>'
            f'<bool name="CanCollide">{"true" if collide else "false"}</bool>'
            f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>'
            f'<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12>'
            f'<R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>'
            f'<Color3uint8 name="Color3uint8">{color(*rgb)}</Color3uint8>'
            f'<token name="Material">{MAT[mat]}</token>'
            f'<float name="Transparency">{transp}</float>'
            f'<Vector3 name="size"><X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z></Vector3>'
            f'</Properties></Item>')


def model(name, inner):
    return f'<Item class="Model" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>{inner}</Item>'


def rot(lx, lz, side):
    """local (porta em +z) -> mundo, para porta em S(+z), N(-z), E(+x), W(-x)."""
    return {"S": (lx, lz), "N": (-lx, -lz), "E": (lz, -lx), "W": (-lz, lx)}[side]


def rsize(sx, sz, side):
    return (sx, sz) if side in ("S", "N") else (sz, sx)


def building(name, cx, cz, w, d, h, wall, roof, floor, door="S", sign=None, t=1.0, mat="Concrete"):
    """Prédio oco com porta. w = largura (eixo da fachada), d = profundidade."""
    out = []

    def add(pname, lx, y, lz, sx, sy, sz, rgb, m=mat):
        wx, wz = rot(lx, lz, door)
        ssx, ssz = rsize(sx, sz, door)
        out.append(part(pname, (cx + wx, y, cz + wz), (ssx, sy, ssz), rgb, m))

    out.append(part("Piso", (cx, 0.25, cz), (*rsize(w, d, door)[:1], 0.5, rsize(w, d, door)[1]), floor, "SmoothPlastic"))
    add("Teto", 0, h + 0.5, 0, w, 1, d, roof)
    add("ParedeFundo", 0, h / 2, -d / 2 + t / 2, w, h, t, wall)
    add("ParedeEsq", -w / 2 + t / 2, h / 2, 0, t, h, d - 2 * t, wall)
    add("ParedeDir", w / 2 - t / 2, h / 2, 0, t, h, d - 2 * t, wall)
    pw, ph = 10, 11  # porta
    seg = (w - pw) / 2
    add("Fachada", -(pw / 2 + seg / 2), h / 2, d / 2 - t / 2, seg, h, t, wall)
    add("Fachada", (pw / 2 + seg / 2), h / 2, d / 2 - t / 2, seg, h, t, wall)
    add("Fachada", 0, ph + (h - ph) / 2, d / 2 - t / 2, pw, h - ph, t, wall)
    if sign:
        add("Placa_" + sign, 0, ph + 3, d / 2 + 0.4, min(w - 4, 30), 4, 0.4, (30, 30, 40), "SmoothPlastic")
    return out


def local_to_world(cx, cz, lx, lz, door):
    wx, wz = rot(lx, lz, door)
    return cx + wx, cz + wz


def solid(name, cx, cz, w, d, h, rgb, mat="Concrete"):
    return part(name, (cx, h / 2, cz), (w, h, d), rgb, mat)


def build_map():
    m = []
    # chão e ruas
    m.append(part("Chao", (0, -0.5, 0), (800, 1, 800), (86, 140, 70), "Grass"))
    m.append(part("AvenidaPrincipal", (0, 0.1, 0), (800, 0.2, 40), (55, 55, 60), "Concrete"))
    m.append(part("AvenidaCruzada", (0, 0.1, 0), (40, 0.2, 800), (55, 55, 60), "Concrete"))
    m.append(part("Faixa", (0, 0.21, 0), (800, 0.02, 0.8), (240, 200, 40), "SmoothPlastic"))
    m.append(part("Faixa", (0, 0.21, 0), (0.8, 0.02, 800), (240, 200, 40), "SmoothPlastic"))

    # BANCO (porta virada para a avenida, +z)
    bx, bz = -60, -80
    banco = building("Banco", bx, bz, 70, 50, 24, (225, 212, 180), (120, 110, 95), (200, 195, 185), "S", "BANCO")
    banco.append(part("CofreBanco", (bx, 5, bz - 25 + 3), (12, 9, 3), (70, 75, 88), "Metal"))
    banco.append(part("PortaCofre", (bx, 5, bz - 25 + 4.6), (7, 7, 0.4), (150, 150, 160), "Metal"))
    banco.append(part("BalcaoBanco", (bx, 2, bz + 2), (40, 4, 3), (120, 80, 50), "Wood"))
    m.append(model("Banco", "".join(banco)))

    # LOJA DE ARMAS
    lx, lz = 70, -70
    loja = building("LojaDeArmas", lx, lz, 40, 30, 16, (110, 60, 50), (60, 40, 35), (150, 140, 130), "S", "ARMAS", mat="Brick")
    loja.append(part("BalcaoLoja", (lx, 2, lz - 4), (16, 4, 3), (130, 90, 55), "Wood"))
    m.append(model("LojaDeArmas", "".join(loja)))

    # DELEGACIA (porta virada para a avenida, -z)
    dx, dz = -100, 70
    deleg = building("Delegacia", dx, dz, 60, 40, 20, (200, 205, 215), (40, 60, 110), (170, 175, 185), "N", "POLÍCIA")
    deleg.append(part("SpawnPolicia", (dx, 1, dz + 6), (12, 1, 12), (40, 90, 200), "SmoothPlastic", cls="SpawnLocation"))
    m.append(model("Delegacia", "".join(deleg)))

    # ESCONDERIJO (porta para oeste)
    ex, ez = 250, 230
    esc = building("Esconderijo", ex, ez, 26, 30, 12, (95, 75, 55), (60, 45, 35), (90, 75, 60), "W", "", mat="WoodPlanks")
    esc = [p for p in esc if "Placa_" not in p]
    esc.append(part("PontoEsconderijo", (ex + 6, 2.5, ez), (6, 4, 6), (140, 100, 55), "WoodPlanks"))
    m.append(model("Esconderijo", "".join(esc)))
    m.append(part("SpawnLadroes", (ex - 30, 0.6, ez), (12, 1, 12), (200, 50, 50), "SmoothPlastic", cls="SpawnLocation"))

    # PRISÃO (pátio fechado, sem saída)
    px, pz, ps, ph = -240, -220, 70, 24
    pris = [
        part("Muro", (px, ph / 2, pz - ps / 2), (ps, ph, 2), (130, 130, 135), "Concrete"),
        part("Muro", (px, ph / 2, pz + ps / 2), (ps, ph, 2), (130, 130, 135), "Concrete"),
        part("Muro", (px - ps / 2, ph / 2, pz), (2, ph, ps), (130, 130, 135), "Concrete"),
        part("Muro", (px + ps / 2, ph / 2, pz), (2, ph, ps), (130, 130, 135), "Concrete"),
        part("PisoPrisao", (px, 0.25, pz), (ps, 0.5, ps), (110, 110, 110), "Concrete"),
        part("Placa_PRISÃO", (px, ph + 4, pz + ps / 2 + 1.2), (30, 6, 0.4), (30, 30, 40), "SmoothPlastic"),
        part("SpawnPresos", (px, 1, pz), (12, 1, 12), (230, 130, 40), "SmoothPlastic", cls="SpawnLocation"),
    ]
    m.append(model("Prisao", "".join(pris)))

    # POSTO DE GASOLINA (trabalho: abastecer carros) + conveniência
    px_, pz_ = 75, 80
    posto = [
        part("PisoPosto", (px_, 0.25, pz_), (40, 0.3, 44), (150, 150, 150), "Concrete"),
        part("Cobertura", (px_, 13, 75), (36, 1, 18), (230, 230, 230), "SmoothPlastic"),
        part("Placa_POSTO", (px_, 15.5, 66), (20, 4, 0.4), (200, 40, 40), "SmoothPlastic"),
        part("Bomba1", (68, 3, 75), (2, 6, 1.5), (200, 40, 40), "SmoothPlastic"),
        part("Bomba2", (82, 3, 75), (2, 6, 1.5), (200, 40, 40), "SmoothPlastic"),
        part("CarroPosto1", (63, 2, 75), (5, 3, 10), (40, 90, 170), "Metal"),
        part("Cabine", (63, 4.5, 76), (4.6, 2, 5), (30, 30, 40), "SmoothPlastic"),
        part("CarroPosto2", (87, 2, 75), (5, 3, 10), (200, 170, 40), "Metal"),
        part("Cabine", (87, 4.5, 76), (4.6, 2, 5), (30, 30, 40), "SmoothPlastic"),
    ]
    for (x, z) in [(59, 67), (91, 67), (59, 83), (91, 83)]:
        posto.append(part("Pilar", (x, 6.25, z), (1.5, 12.5, 1.5), (200, 200, 200), "SmoothPlastic"))
    conv = building("Conveniencia", px_, 95, 30, 14, 11, (230, 225, 210), (200, 40, 40), (190, 190, 190), "N", "CONVENIÊNCIA")
    conv.append(part("BalcaoConveniencia", (px_, 2, 98), (10, 4, 2), (130, 90, 55), "Wood"))
    m.append(model("Posto", "".join(posto + conv)))

    # RESTAURANTE (trabalho: cozinhar e servir as mesas)
    rx, rz = 150, 75
    rest = building("Restaurante", rx, rz, 40, 30, 14, (190, 120, 80), (110, 60, 40), (170, 140, 110), "N", "RESTAURANTE", mat="Brick")
    rest.append(part("Fogao", (rx + 6, 2.5, rz + 11), (6, 4, 3), (60, 60, 65), "Metal"))
    rest.append(part("BalcaoRestaurante", (rx - 10, 2, rz + 9), (10, 4, 2), (130, 90, 55), "Wood"))
    for i, (x, z) in enumerate([(rx - 13, rz - 7), (rx + 13, rz - 7), (rx - 13, rz + 1), (rx + 13, rz + 1)], start=1):
        rest.append(part("Mesa%d" % i, (x, 2, z), (5, 3, 5), (150, 100, 60), "Wood"))
    m.append(model("Restaurante", "".join(rest)))

    # JOALHERIA (roubo: só segurando arma de fogo)
    jx, jz = -125, -150
    joa = building("Joalheria", jx, jz, 40, 30, 14, (240, 232, 210), (60, 55, 50), (230, 225, 220), "S", "JOALHERIA", mat="Marble")
    vit = [(jx - 15, jz - 6), (jx - 15, jz), (jx - 15, jz + 6), (jx + 15, jz - 6), (jx + 15, jz), (jx + 15, jz + 6)]
    for i, (x, z) in enumerate(vit, start=1):
        joa.append(part("Vitrine%d" % i, (x, 2.25, z), (3, 3.5, 4), (170, 220, 255), "SmoothPlastic", transp=0.45))
    m.append(model("Joalheria", "".join(joa)))

    # LAVAGEM DE DINHEIRO: lava-jato, lavanderia e clube noturno
    lj = building("LavaJato", 230, -60, 34, 24, 12, (90, 160, 210), (40, 90, 140), (150, 150, 150), "S", "LAVA-JATO")
    lj.append(part("Lavagem_LavaJato", (238, 2, -66), (8, 4, 2), (60, 60, 70), "Metal"))
    lj.append(part("CarroLavando", (224, 2, -60), (5, 3, 10), (200, 200, 205), "Metal"))
    m.append(model("LavaJato", "".join(lj)))

    lav = building("Lavanderia", -200, 150, 30, 24, 12, (235, 235, 245), (120, 160, 210), (210, 210, 215), "N", "LAVANDERIA")
    lav.append(part("Lavagem_Lavanderia", (-200, 2, 157), (10, 4, 2), (220, 220, 230), "SmoothPlastic"))
    for i, x in enumerate([-211, -207, -203]):
        lav.append(part("Maquina", (x, 2, 160), (3, 4, 3), (245, 245, 250), "SmoothPlastic"))
    m.append(model("Lavanderia", "".join(lav)))

    clube = building("Clube", 60, 170, 44, 34, 16, (35, 30, 45), (20, 20, 25), (40, 30, 55), "N", "CLUBE NOTURNO")
    clube.append(part("Lavagem_Clube", (72, 2.25, 183), (12, 4.5, 3), (120, 40, 160), "SmoothPlastic"))
    clube.append(part("PistaDeDanca", (55, 0.55, 172), (18, 0.1, 14), (230, 60, 200), "Neon"))
    m.append(model("Clube", "".join(clube)))

    # RECEPTADOR (van no canto nordeste, do lado oposto ao esconderijo: atravessar a cidade é o risco)
    m.append(part("Receptador", (255, 3.6, -245), (8, 7, 16), (90, 40, 120), "Metal"))
    m.append(part("Placa_RECEPTADOR", (255, 9, -236.8), (12, 3, 0.4), (30, 30, 40), "SmoothPlastic"))

    # prédios de cobertura (fechados)
    m.append(solid("Predio", 150, -85, 40, 50, 28, (150, 165, 175)))
    m.append(solid("Predio", -175, -70, 40, 40, 22, (185, 170, 140)))
    m.append(solid("Predio", -190, 80, 40, 40, 30, (140, 150, 140)))
    m.append(solid("Predio", 60, -160, 50, 40, 40, (175, 175, 185)))

    # carros/caixas como cobertura na rua
    for i, (x, z) in enumerate([(-30, 10), (35, -10), (-120, -8), (110, 9), (8, -60), (-9, 90), (190, -6)]):
        m.append(part("Cobertura", (x, 2.7, z), (6, 5, 12) if i % 2 else (12, 5, 6), (90 + 20 * i % 120, 60, 60), "Metal"))
    return "".join(m)


# ---------------------------------------------------------------- montar
def main():
    rs = children(os.path.join(SRC, "ReplicatedStorage"), sorted(os.listdir(os.path.join(SRC, "ReplicatedStorage"))))
    sss = children(os.path.join(SRC, "ServerScriptService"), sorted(os.listdir(os.path.join(SRC, "ServerScriptService"))))
    sps_path = os.path.join(SRC, "StarterPlayer", "StarterPlayerScripts")
    sps = children(sps_path, sorted(os.listdir(sps_path)))

    modelos = ('<Item class="Folder" referent="%s"><Properties><string name="Name">Modelos</string></Properties>'
               '<Item class="Folder" referent="%s"><Properties><string name="Name">Armas</string></Properties></Item>'
               '</Item>') % (ref(), ref())
    ss_path = os.path.join(SRC, "ServerStorage")
    if os.path.isdir(ss_path):
        modelos += children(ss_path, sorted(os.listdir(ss_path)))
    kit = os.environ.get("KIT_RBXMX")  # pasta KitCidade exportada do Studio (.rbxmx), se existir
    if kit and os.path.exists(kit):
        import re as _re
        corpo = open(kit, encoding="utf-8").read()
        corpo = corpo[corpo.index(">", corpo.index("<roblox")) + 1: corpo.rindex("</roblox>")]
        corpo = _re.sub(r"<Meta[^>]*>.*?</Meta>", "", corpo, flags=_re.S)
        modelos += corpo

    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
           'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
           'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
           + service("Workspace", build_map())
           + service("ReplicatedStorage", rs)
           + service("ServerScriptService", sss)
           + service("ServerStorage", modelos)
           + service("StarterPlayer", service("StarterPlayerScripts", sps))
           + "</roblox>")
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(xml)
    print("ok", OUT, len(xml), "bytes")


main()
