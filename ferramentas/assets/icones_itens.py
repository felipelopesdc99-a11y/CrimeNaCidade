"""ÍCONES DOS ITENS do inventário (Felipe, 05/12/2026: "melhora os ícones dos itens que vão aparecer no inventário").
Desenhos do game-icons.net (CC BY 3.0 — crédito em CREDITOS.md), brancos com contorno escuro, numa folha só.

Uso: python -I -X utf8 ferramentas/assets/icones_itens.py <pasta de trabalho>
  1) baixa o png de cada desenho (se ainda não tiver na pasta) de game-icons.net
  2) monta entregas/IconesItens.png (16 colunas, células de 64 px)
  3) escreve src/ReplicatedStorage/IconesItens.lua (id do item/arma → { célula, cor })
Depois: suba a folha (upload_image do MCP) e ponha o rbxassetid em IconesItens.lua (FOLHA).
Item novo: acrescente no FIM da lista ITENS (a ordem é a posição na folha) e rode de novo.
"""
import os, sys, site, urllib.request
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageFilter

# (id, desenho, cor) — cor = tom que o Roblox pinta por cima do branco (ImageColor3)
OURO, PRATA, LATAO, COMIDA, PEIXE = (255, 205, 80), (215, 222, 235), (232, 182, 92), (255, 168, 92), (130, 205, 255)
ARMA, BRANCA, ELETRO, CARRO, ROUPA = (220, 226, 236), (236, 228, 214), (150, 220, 255), (255, 140, 110), (205, 160, 255)
VERDE, VERMELHO, ROXO, CINZA = (120, 230, 140), (255, 110, 100), (215, 150, 255), (200, 205, 215)
ITENS = [
    # dinheiro sujo
    ("sujo", "delapouite/money-stack", VERDE),
    # armas de fogo
    ("Pistola", "john-colburn/pistol-gun", ARMA), ("Beretta", "john-colburn/pistol-gun", (190, 200, 215)),
    ("Revolver", "skoll/revolver", ARMA), ("DesertEagle", "skoll/desert-eagle", (235, 225, 200)),
    ("Escopeta", "lorc/blunderbuss", ARMA), ("CanoSerrado", "delapouite/sawed-off-shotgun", ARMA),
    ("Submetralhadora", "delapouite/uzi", ARMA), ("MP5", "skoll/mp5", (190, 200, 215)),
    ("Fuzil", "skoll/ak47", ARMA), ("AKDourada", "skoll/ak47", OURO),
    ("Sniper", "skoll/winchester-rifle", ARMA), ("AWP", "skoll/famas", (150, 220, 140)),
    ("Estilingue", "delapouite/slingshot", BRANCA),
    # armas brancas
    ("FacaCozinha", "lorc/curvy-knife", BRANCA), ("Adaga", "skoll/trench-knife", BRANCA), ("Kunai", "lorc/thrown-knife", BRANCA),
    ("FacaCombate", "skoll/bowie-knife", BRANCA), ("CanoEnferrujado", "delapouite/lead-pipe", (215, 150, 100)),
    ("Martelo", "lorc/claw-hammer", BRANCA), ("ChaveDeRoda", "delapouite/tire-iron", BRANCA), ("Pa", "skoll/trench-spade", BRANCA),
    ("PeDeCabra", "delapouite/crowbar", (255, 120, 100)), ("Cassetete", "skoll/baton", BRANCA),
    ("Machadinha", "delapouite/hatchet", BRANCA), ("MachadinhaTatica", "lorc/hatchets", BRANCA),
    ("TacoPregos", "delapouite/baseball-bat", (230, 190, 140)), ("Machete", "lorc/machete", BRANCA),
    ("Lanca", "lorc/barbed-spear", BRANCA), ("Maca", "lorc/spiked-mace", BRANCA), ("MachadoBombeiro", "lorc/fire-axe", VERMELHO),
    ("Marreta", "lorc/flat-hammer", BRANCA), ("MarteloGuerra", "delapouite/warhammer", BRANCA),
    ("MachadoGrande", "lorc/battle-axe", BRANCA), ("Katana", "delapouite/katana", BRANCA),
    # munição
    ("Municao9mm", "lorc/bullets", LATAO), ("Cartucho12", "delapouite/shotgun-rounds", VERMELHO),
    ("Municao556", "delapouite/machine-gun-magazine", LATAO), ("Municao45", "delapouite/heavy-bullets", LATAO),
    ("Municao762", "delapouite/bullet-impacts", LATAO), ("Municao338", "delapouite/silver-bullet", PRATA),
    ("Pedras", "delapouite/stone-pile", CINZA),
    # utilitários e consumíveis
    ("Granada", "lorc/grenade", (150, 200, 110)), ("Molotov", "lorc/molotov", (255, 150, 70)),
    ("Bandagem", "lorc/bandage-roll", (255, 235, 225)), ("Blindagem", "skoll/kevlar-vest", (130, 180, 255)),
    ("Marmita", "delapouite/hot-meal", COMIDA), ("Energetico", "guard13007/soda-can", (120, 230, 255)),
    # peixes
    ("Lambari", "delapouite/double-fish", PEIXE), ("Tilapia", "delapouite/clownfish", (180, 220, 240)),
    ("Tucunare", "darkzaitzev/fried-fish", (255, 200, 90)), ("Dourado", "delapouite/porcupinefish", OURO),
    # roubados: joias
    ("Brinco", "delapouite/drop-earrings", PRATA), ("AnelPrata", "delapouite/diamond-ring", PRATA),
    ("Joia", "delapouite/ring", OURO), ("CorrenteOuro", "lorc/gem-chain", OURO), ("Relogio", "delapouite/watch", OURO),
    ("Colar", "lorc/gem-necklace", (170, 230, 255)), ("DiamanteRosa", "lorc/gems", (255, 150, 210)),
    ("RelogioCravejado", "skoll/pocket-watch", OURO),
    # roubados: lojas
    ("Fone", "delapouite/headphones", ELETRO), ("Perfume", "lorc/perfume-bottle", (255, 170, 220)),
    ("Celular", "delapouite/smartphone", ELETRO), ("Tenis", "delapouite/running-shoe", ROUPA),
    ("Notebook", "delapouite/laptop", ELETRO), ("BolsaGrife", "delapouite/shopping-bag", (255, 150, 200)),
    ("BarraOuro", "willdabeast/gold-bar", OURO), ("GarrafaVodka", "lorc/brandy-bottle", (200, 235, 255)),
    ("Narguile", "lorc/bottle-vapors", ROXO), ("Champanhe", "delapouite/champagne-cork", OURO),
    ("CaixaDeSom", "delapouite/speaker", ELETRO), ("RelogioLuxoClube", "delapouite/watch", ROXO),
    ("Talheres", "delapouite/fork-knife-spoon", PRATA), ("VinhoBarato", "delapouite/wine-bottle", (200, 110, 140)),
    ("VinhoCaro", "lorc/wine-glass", (230, 90, 120)), ("FacaChef", "lorc/curvy-knife", PRATA),
    ("Caviar", "delapouite/fish-eggs", (120, 120, 140)), ("OleoMotor", "delapouite/oil-can", CARRO),
    ("Cigarros", "delapouite/cigarette", (235, 235, 235)), ("BateriaCarro", "delapouite/car-battery", CARRO),
    ("RadioCarro", "delapouite/pocket-radio", ELETRO), ("CartaoCombustivel", "delapouite/key-card", (120, 200, 255)),
    ("CeraCarro", "lorc/spray", CARRO), ("ShampooCarro", "delapouite/liquid-soap", (150, 230, 255)),
    ("Aspirador", "delapouite/vacuum-cleaner", CINZA), ("LavadoraPressao", "delapouite/water-gun", (120, 200, 255)),
    ("ChaveEsportivo", "delapouite/car-key", VERMELHO), ("SabaoEmPo", "delapouite/soap", (180, 230, 255)),
    ("Amaciante", "delapouite/liquid-soap", (255, 180, 230)), ("RoupaMarca", "delapouite/polo-shirt", ROUPA),
    ("JaquetaCouro", "delapouite/sleeveless-jacket", (190, 140, 100)), ("CasacoPele", "delapouite/fur-shirt", (230, 200, 170)),
    ("Carimbo", "delapouite/stamper", CINZA), ("Calculadora", "delapouite/calculator", CINZA),
    ("MacoNotas", "delapouite/banknote", VERDE), ("Titulos", "lorc/scroll-unfurled", (240, 220, 170)),
    ("Hidratante", "delapouite/delicate-perfume", (200, 240, 255)), ("GelCabelo", "lorc/comb", (130, 210, 255)),
    ("Tesoura", "lorc/scissors", PRATA), ("Maquininha", "delapouite/razor", CINZA),
    ("Secador", "delapouite/handheld-fan", (255, 160, 200)), ("NavalhaOuro", "lorc/razor-blade", OURO),
    ("Coldre", "delapouite/cowboy-holster", (200, 150, 100)), ("Binoculo", "delapouite/binoculars", CINZA),
    ("Chaveiro", "delapouite/keyring", PRATA), ("Aromatizante", "lorc/pine-tree", VERDE),
    ("Calota", "delapouite/car-wheel", PRATA), ("CentralMultimidia", "delapouite/tv", ELETRO),
    ("VolanteEsportivo", "delapouite/steering-wheel", VERMELHO), ("Cafe", "delapouite/coffee-pot", (200, 150, 110)),
    ("Rosquinha", "delapouite/donut", (255, 170, 200)), ("Algemas", "lorc/handcuffs", PRATA),
    ("RadioPolicia", "delapouite/pocket-radio", (120, 170, 255)), ("DistintivoOuro", "andymeneely/police-badge", OURO),
    ("RadioVelho", "delapouite/pocket-radio", (210, 170, 120)), ("FerroPassar", "delapouite/metal-plate", CINZA),
    ("Videogame", "delapouite/gamepad", ELETRO), ("JoiasVovo", "delapouite/ring-box", (255, 180, 200)),
    ("QuadroRaro", "delapouite/wood-frame", OURO), ("FiosCobre", "delapouite/wire-coil", (230, 140, 80)),
    ("CaixaFerramentas", "delapouite/toolbox", VERMELHO), ("Furadeira", "delapouite/drill", (255, 200, 80)),
    ("Gerador", "delapouite/power-generator", (255, 210, 90)), ("CargaEletronicos", "delapouite/cardboard-box-closed", (220, 180, 130)),
    ("Pneu", "delapouite/flat-tire", (160, 165, 175)), ("Catalisador", "delapouite/pipes", CINZA),
    ("KitTurbo", "delapouite/turbine", CARRO), ("RodasCromadas", "delapouite/car-wheel", (190, 230, 255)),
    ("Latinhas", "guard13007/soda-can", PRATA), ("RadioAmador", "delapouite/satellite-communication", ELETRO),
    ("ColecaoMoedas", "delapouite/coins-pile", OURO), ("PepitaOuro", "delapouite/gold-nuggets", OURO),
    ("BotijaoGas", "delapouite/fuel-tank", (120, 170, 255)), ("TVTubo", "delapouite/tv", (210, 200, 180)),
    ("Ventilador", "delapouite/computer-fan", (180, 230, 255)), ("CaixaSomParedao", "delapouite/boombox", ROXO),
    ("CorrentePrata", "lorc/gem-chain", PRATA), ("DolaresEscondidos", "delapouite/money-stack", (150, 230, 150)),
    # contrabando
    ("CelularPirata", "delapouite/vibrating-smartphone", ROXO), ("TenisReplica", "delapouite/converse-shoe", ROXO),
    ("RelogioFalso", "skoll/pocket-watch", ROXO), ("PerfumeContrabando", "lorc/perfume-bottle", ROXO),
    ("VideogamePirata", "lorc/gamepad-cross", ROXO), ("EletronicosSemNota", "delapouite/cardboard-box", ROXO),
    # ferramentas
    ("Chave", "delapouite/house-keys", OURO), ("Esmerilhadeira", "sbed/circular-saw", (255, 150, 80)),
    ("VaraDePesca", "delapouite/fishing-pole", (150, 220, 255)),
    # acessórios de arma
    ("MiraHolo", "delapouite/crosshair", VERMELHO), ("Luneta", "delapouite/telescope", CINZA),
    ("Silenciador", "delapouite/straight-pipe", CINZA), ("PenteEstendido", "delapouite/machine-gun-magazine", CINZA),
    ("Empunhadura", "delapouite/hand-grip", CINZA),
    # proteção (loja de armas)
    ("Colete", "skoll/kevlar-vest", (120, 170, 255)), ("Capacete", "delapouite/american-football-helmet", (120, 170, 255)),
    # desenhos do app Flagra (rede social do celular), não são itens
    ("_camera", "delapouite/photo-camera", (255, 255, 255)), ("_coracao", "skoll/hearts", (255, 80, 110)),
    ("_mais", "zeromancer/heart-plus", (255, 255, 255)), ("_pessoa", "delapouite/person", (255, 255, 255)), ("_compartilhar", "delapouite/share", (255, 255, 255)),
]
CEL, COLS, LADO = 64, 16, 52

pasta = sys.argv[1]
raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
os.makedirs(os.path.join(pasta, "png"), exist_ok=True)
desenhos = {}
for _, nome, _ in ITENS:
    if nome in desenhos:
        continue
    arq = os.path.join(pasta, "png", nome.replace("/", "__") + ".png")
    if not os.path.exists(arq):
        url = "https://game-icons.net/icons/ffffff/transparent/1x1/%s.png" % nome
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (icones do jogo)"})
        with urllib.request.urlopen(req, timeout=30) as r, open(arq, "wb") as f:
            f.write(r.read())
    desenhos[nome] = arq

linhas = (len(ITENS) + COLS - 1) // COLS
folha = Image.new("RGBA", (CEL * COLS, CEL * linhas), (0, 0, 0, 0))
for i, (_, nome, _) in enumerate(ITENS):
    img = Image.open(desenhos[nome]).convert("RGBA")
    img = img.crop(img.getchannel("A").getbbox())
    escala = LADO / max(img.size)
    img = img.resize((max(1, round(img.width * escala)), max(1, round(img.height * escala))), Image.LANCZOS)
    # contorno escuro (legível em qualquer fundo; o ImageColor3 do Roblox não pinta o preto)
    a = img.getchannel("A")
    borda = a.filter(ImageFilter.MaxFilter(5))
    sombra = Image.new("RGBA", img.size, (12, 14, 20, 0))
    sombra.putalpha(borda.point(lambda v: min(255, int(v * 0.85))))
    cel = Image.new("RGBA", (CEL, CEL), (0, 0, 0, 0))
    ox, oy = (CEL - img.width) // 2, (CEL - img.height) // 2
    cel.alpha_composite(sombra, (ox, oy + 1))
    cel.alpha_composite(img, (ox, oy))
    folha.alpha_composite(cel, ((i % COLS) * CEL, (i // COLS) * CEL))
saida = os.path.join(raiz, "entregas", "IconesItens.png")
folha.save(saida)

lua = os.path.join(raiz, "src", "ReplicatedStorage", "IconesItens.lua")
folhaId = "rbxassetid://0"
if os.path.exists(lua):
    for linha in open(lua, encoding="utf-8"):
        if linha.startswith("IconesItens.FOLHA"):
            folhaId = linha.split('"')[1]
with open(lua, "w", encoding="utf-8", newline="\n") as f:
    f.write("--[[\n\tÍCONES DOS ITENS (GERADO por ferramentas/assets/icones_itens.py — não edite à mão, rode o script).\n")
    f.write("\tFolha entregas/IconesItens.png (game-icons.net, CC BY 3.0): %d colunas, células de %d px.\n" % (COLS, CEL))
    f.write("\tIconesItens.de(id) → { celula, cor } (id = chave de Config.Itens, de Config.Armas, \"sujo\", \"Colete\" ou \"Capacete\").\n]]\n")
    f.write("local IconesItens = {}\n\n")
    f.write('IconesItens.FOLHA = "%s"\n' % folhaId)
    f.write("IconesItens.COLUNAS = %d\nIconesItens.CELULA = %d\n\n" % (COLS, CEL))
    f.write("local LISTA = {\n")
    for i, (id_, nome, cor) in enumerate(ITENS):
        f.write("\t%s = { %d, Color3.fromRGB(%d, %d, %d) }, -- %s\n" % (id_, i, cor[0], cor[1], cor[2], nome))
    f.write("}\n\n")
    f.write("function IconesItens.de(id: string?)\n\tlocal e = id and LISTA[id]\n\treturn if e then { celula = e[1], cor = e[2] } else nil\nend\n\n")
    f.write("-- recorte da folha para um ImageLabel\nfunction IconesItens.aplicar(img: ImageLabel, id: string?): boolean\n")
    f.write("\tlocal e = id and LISTA[id]\n\tif not e then\n\t\treturn false\n\tend\n")
    f.write("\timg.Image = IconesItens.FOLHA\n\timg.ImageRectOffset = Vector2.new((e[1] % IconesItens.COLUNAS) * IconesItens.CELULA, (e[1] // IconesItens.COLUNAS) * IconesItens.CELULA)\n")
    f.write("\timg.ImageRectSize = Vector2.new(IconesItens.CELULA, IconesItens.CELULA)\n\timg.ImageColor3 = e[2]\n\treturn true\nend\n\nreturn IconesItens\n")
print("ok", len(ITENS), "ícones", folha.size, saida)
