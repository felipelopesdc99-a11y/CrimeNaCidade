"""Gera src/ServerStorage/MontarCidade.lua: layout da cidade com os modelos da Kenney."""
import json, random, math, sys, os
random.seed(7)
M = {k.split('/', 1)[1]: v for k, v in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'medidas.json'), encoding='utf-8')).items()}
OUT = sys.argv[1]

def largura(nome):  # largura em X (unidades Kenney)
    v = M[nome]; return round(v[1] - v[0], 3)
def prof(nome):
    v = M[nome]; return round(v[5] - v[4], 3)

S = 20  # studs por unidade Kenney
# 03/12/2026 (pedido do Felipe: "ruas mais espaçadas, rua quádrupla, precisa passar 2 carros ida e volta"):
# as ruas simples viraram LARGAS (duas pistas coladas = 4 faixas). Para os quarteirões não encolherem, a grade
# abriu 20 studs para fora: x -160 -> -170, x 200 -> 210, z -120 -> -130, z 120 -> 130, e LIM 300 -> 320
# (tudo que ficava nos quarteirões de fora andou 20 studs junto: ver DESLOCA abaixo).
# 04/12/2026 (pedido do Felipe: "ruas mais espaçosas no estilo avenidas, ainda estão bem pequenas", com um jogo de
# cidade do Roblox como referência): TODAS as 6 ruas grandes viraram AVENIDAS de 84 studs (3 faixas por sentido,
# canteiro de concreto no meio, calçada larga). A grade abriu de novo para os quarteirões não encolherem:
# x -170 -> -200, 210 -> 240, z -130 -> -160, 130 -> 160, LIM 320 -> 372 (ver DESLOCA2 abaixo).
# 04/12/2026 (pedido do Felipe: "essa cidade tá meio pequena, aumenta ela" e "precisa ter uma avenida principal que
# tem que ser maior que todas e tem conexão com a maioria dos bairros e ruas"): a cidade cresceu para FORA (chão de
# ±452 para ±700) com uma rua nova de cada lado (RUAS_EXTERNAS, 2 faixas por sentido, sem canteiro) e o anel de bairro
# foi para a beira nova (ANEL 640). A avenida z = 0 virou a AVENIDA PRINCIPAL (124 studs: canteiro largo + 4 faixas
# por sentido) e cruza todas as ruas norte-sul da cidade; para caber, tudo que ficava ao norte/sul dela andou 20 studs
# (DESLOCA3). As outras avenidas grandes continuam com 84.
LIM = 622
RUAS_H = [-500, -180, 0, 180, 500]   # ruas no eixo X (z fixo)
RUAS_V = [-480, -200, 0, 240, 520]   # ruas no eixo Z (x fixo)
MEIA_AV = 42              # meia largura de toda avenida: canteiro 4 + 3 faixas (31) + calçada 7
MEIA_PRINCIPAL = 62       # avenida principal (z = 0): canteiro 10 + 4 faixas (45) + calçada 7
MEIA_EXTERNA = 26         # ruas externas: 2 faixas por sentido (19) + calçada 7, sem canteiro
PRINCIPAL_H = 0
RUAS_EXTERNAS_H = {-500, 500}
RUAS_EXTERNAS_V = {-480, 520}
MEIA_RUA = 12
# AVENIDAS DUPLAS (bulevar): duas pistas a ±PISTA do centro, canteiro gramado no meio com postes duplos
DUPLAS_H = {0}
DUPLAS_V = {0}
PISTA = 20
# RUAS LARGAS: duas pistas coladas a ±PISTA_LARGA do centro (4 faixas, sem canteiro)
LARGAS = set()  # (04/12/2026: não há mais ruas "largas" de 4 faixas: todas são avenidas)
PISTA_LARGA = 10
def meia_faixa(centro, duplas):  # meia largura ocupada pela rua (até a calçada)
    horizontal = duplas is DUPLAS_H
    if horizontal and centro == PRINCIPAL_H:
        return MEIA_PRINCIPAL
    if (horizontal and centro in RUAS_EXTERNAS_H) or (not horizontal and centro in RUAS_EXTERNAS_V):
        return MEIA_EXTERNA
    if centro in (RUAS_H if horizontal else RUAS_V):
        return MEIA_AV
    if centro in RUAS_H or centro in RUAS_V:
        return MEIA_AV
    if centro in duplas:
        return PISTA + MEIA_RUA
    if centro in LARGAS:
        return PISTA_LARGA + MEIA_RUA
    return MEIA_RUA
def pistas(centro, duplas):
    if centro in RUAS_H or centro in RUAS_V:
        return [centro - 21, centro + 21]  # (só referência: o asfalto é feito pelo ServerStorage/RuasReais)
    if centro in duplas:
        return [centro - PISTA, centro + PISTA]
    if centro in LARGAS:
        return [centro - PISTA_LARGA, centro + PISTA_LARGA]
    return [centro]
# quanto cada coisa andou quando a grade abriu (pela posição ANTIGA: fora das ruas x -160/200, z -120/120)
def desloca_x(x):
    return -20 if x < -160 else (20 if x > 200 else 0)
def desloca_z(z):
    return -20 if z < -120 else (20 if z > 120 else 0)
def desloca(caixa):
    a, b, c, d = caixa
    dx, dz = desloca_x((a + b) / 2), desloca_z((c + d) / 2)
    return (a + dx, b + dx, c + dz, d + dz)
# DESLOCA2 (04/12/2026, avenidas de 84): pela posição de ANTES (ruas em x -170/0/210, z -130/0/130):
# entre a avenida do meio e a rua de fora anda 10; depois da rua de fora anda 52 (múltiplo de 4: terreno do lago)
def desloca2_x(x):
    return 52 if x > 210 else (10 if x > 0 else (0 if x == 0 else (-10 if x > -170 else -52)))
def desloca2_z(z):
    return 52 if z > 130 else (10 if z > 0 else (0 if z == 0 else (-10 if z > -130 else -52)))
def desloca2(caixa):
    a, b, c, d = caixa
    dx, dz = desloca2_x((a + b) / 2), desloca2_z((c + d) / 2)
    return (a + dx, b + dx, c + dz, d + dz)
# DESLOCA3 (04/12/2026, avenida principal de 124): pela posição de ANTES, o que fica ao norte da avenida z = 0
# anda 20 para -Z e o que fica ao sul anda 20 para +Z (múltiplo de 4: terreno do lago)
def desloca3_z(z):
    return 20 if z > 0 else (-20 if z < 0 else 0)
def desloca3(caixa):
    a, b, c, d = caixa
    dz = desloca3_z((c + d) / 2)
    return (a, b, c + dz, d + dz)
HZ = sorted(z for rz in RUAS_H for z in pistas(rz, DUPLAS_H))   # z de cada pista horizontal
VX = sorted(x for rx in RUAS_V for x in pistas(rx, DUPLAS_V))   # x de cada pista vertical

# áreas reservadas (prédios do jogo, spawns, etc.) xmin,xmax,zmin,zmax
M_ = 5
reservas = [
    # medidas dos prédios de verdade (modelos da Creator Store em Workspace.<Lugar>.Visual), conferidas no Studio.
    # 03/12/2026: lugares AUMENTADOS (portas apertadas); Restaurante e Delegacia mudaram de quarteirão.
    # 03/12/2026 (2ª vez, "ainda com pouco espaço"): mais largos e mais altos (ferramentas/studio/escalar_lugares.lua).
    (-125, -34, -106, -34),  # banco
    (38, 124, -107, -33),    # loja de armas
    (-292, -218, 40, 85),    # delegacia
    (235, 280, 210, 250), (212, 228, 222, 238),  # esconderijo + spawn
    (-277, -203, -255, -185),  # prisão
    (35, 185, 38, 106),      # posto + conveniência
    (-143, -38, 38, 106),    # restaurante
    (-147, -74, -193, -133),  # joalheria
    (249, 299, -298, -223),  # receptador (galpão; canto nordeste, longe do esconderijo)
    (214, 286, -88, -61),    # lava-jato
    (-245, -176, 133, 210),  # lavanderia
    (35, 141, 136, 244),     # clube (Wave Nightclub)
    (138, 172, -78, -62),    # bonecos de treino (Bonecos.server.lua)
    (136, 180, -108, -82),   # barbearia (Sistemas/Barbearia.lua monta o prédio; Config.Barbearia)
    (210, 264, 130, 190),    # concessionária (Sistemas/Veiculos.lua monta o prédio)
]
reservas = [desloca3(desloca2(desloca(r))) for r in reservas]  # (as medidas acima são as de antes das 3 aberturas da grade)
AREAS_JOGO = list(reservas)  # vão para o mapa (MapaCidade.lua) como "prédio do jogo"
reservas = [(a - M_, b + M_, c - M_, d + M_) for a, b, c, d in reservas]
# PESQUEIRO (lago com deck e peixaria): montado por Sistemas/Pesqueiro.lua; o mapa desenha pelo Config.Pesqueiro
reservas.append((-452, -248, 304, 472))  # pesqueiro/lago = Config.Pesqueiro.area (depois das 3 aberturas) (Config.Pesqueiro.area, até a beira do chão)
# PARQUE (montado por ServerStorage/Parque.lua): um quarteirão inteiro com gramado, caminhos, fonte, bancos,
# quadra e árvores. Pedido do Felipe (03/12/2026): "cada espaço meio diferente" (casas, árvores, um parque).
PARQUE = desloca3(desloca2((36, 186, -316, -154)))
# BAIRRO NOBRE (04/12/2026, casas/mansões para comprar ou alugar; montado por Sistemas/Imoveis.lua com o layout de
# ReplicatedStorage/BairroNobre.lua): fica FORA do chão da cidade, a leste (x 702..970 desde a cidade maior). A
# Alameda dos Reis sai da avenida principal no anel e segue até lá: esta faixa entre o anel e a beira fica sem casa.
reservas.append((648, 710, -32, 32))
reservas.append(PARQUE)
# COMUNIDADES / BAIRROS POBRES (05/12/2026, pedido do Felipe: "um bairro pobre ou mais de um... mais coisas para
# roubar, lugar para comprar e revender nos bairros nobres"). Quarteirões INTEIROS de fora, sem casa nem loja:
# ServerStorage/Favela.lua monta barracos, vielas, fios e lixo (desviando dos prédios do jogo que já estão ali:
# Prisão no Morro Velho; Concessionária, Esconderijo e o spawn na Vila Esperança). Vão para o mapa do celular.
FAVELAS = [
    ("MorroVelho", "Comunidade do Morro Velho", -453, -243, -473, -223),  # entre x -480/-200 e z -500/-180
    ("VilaEsperanca", "Vila Esperança", 283, 493, 223, 473),             # entre x 240/520 e z 180/500
]
for _id, _nome, a, b, c, d in FAVELAS:
    reservas.append((a, b, c, d))
N_RESERVAS_PREDIOS = len(reservas)  # daqui para baixo são as ruas
for rz in RUAS_H:
    m = meia_faixa(rz, DUPLAS_H)
    reservas.append((-LIM - 10, LIM + 10, rz - m, rz + m))
for rx in RUAS_V:
    m = meia_faixa(rx, DUPLAS_V)
    reservas.append((rx - m, rx + m, -LIM - 10, LIM + 10))

ocupado = []
# ANEL DE BAIRRO (pedido do Felipe, 03/12/2026: "mais casas"): ruazinha em volta da cidade, colada nas pontas das
# ruas grandes (que agora terminam retas, sem road-end), com casas dos dois lados até quase a beira do chão (±400).
ANEL = 640          # centro das ruas do anel (asfalto de ±632 a ±648)
LIM_LOTE = 698      # até onde podem ir os lotes (o chão vai até ±700)
def livre(r):
    a, b, c, d = r
    if a < -LIM_LOTE or b > LIM_LOTE or c < -LIM_LOTE or d > LIM_LOTE:
        return False
    for (e, f, g, h) in reservas + ocupado:
        if a < f and b > e and c < h and d > g:
            return False
    return True

pecas = []  # (modelo, x, z, rotGraus)
def add(modelo, x, z, rot):
    pecas.append((modelo, round(x, 2), round(z, 2), rot))

# --- RUAS --- (cada pista é uma fileira de peças de 20 studs; avenidas duplas têm 2 pistas)
# perto de um cruzamento, a peça vira faixa de pedestre (road-crossing)
for z in ([] if MEIA_AV else HZ):  # (04/12/2026: sem peças road-* da Kenney; RuasReais faz o asfalto)
    for x in range(-LIM, LIM + 1, 20):
        if x in VX:
            add("road-crossroad", x, z, 0)
        elif x in (-LIM, LIM) and not ANEL:
            add("road-end", x, z, 0 if x < 0 else 180)
        elif (x - 20) in VX or (x + 20) in VX:
            add("road-crossing", x, z, 0)
        else:
            add("road-straight", x, z, 0)
for x in ([] if MEIA_AV else VX):
    for z in range(-LIM, LIM + 1, 20):
        if z in HZ:
            continue  # cruzamento já colocado
        if z in (-LIM, LIM) and not ANEL:
            add("road-end", x, z, -90 if z < 0 else 90)
        elif (z - 20) in HZ or (z + 20) in HZ:
            add("road-crossing", x, z, 90)
        else:
            add("road-straight", x, z, 90)

# --- POSTES DE LUZ (braço do modelo aponta para -Z) ---
def perto_cruz(x, z):
    return any(abs(x - rx) < meia_faixa(rx, DUPLAS_V) + 14 and abs(z - rz) < meia_faixa(rz, DUPLAS_H) + 14
               for rx in RUAS_V for rz in RUAS_H)
for rz in RUAS_H:
    m = meia_faixa(rz, DUPLAS_H) - 1  # na calçada de fora
    for x in range(-LIM + 30, LIM, 60):
        if not perto_cruz(x, rz + m):
            add("light-square", x, rz + m, 0)      # lado norte, braço para a rua (-Z)
        if not perto_cruz(x + 30, rz - m):
            add("light-square", x + 30, rz - m, 180)  # lado sul
    if rz not in RUAS_EXTERNAS_H:  # canteiro central (de concreto, como na referência): só poste duplo
        for x in range(-LIM + 20, LIM, 60):
            if not perto_cruz(x, rz):
                add("light-square-double", x, rz, 0)
for rx in RUAS_V:
    m = meia_faixa(rx, DUPLAS_V) - 1
    for z in range(-LIM + 30, LIM, 60):
        if not perto_cruz(rx + m, z):
            add("light-square", rx + m, z, 90)     # lado leste, braço para -X
        if not perto_cruz(rx - m, z + 30):
            add("light-square", rx - m, z + 30, -90)  # lado oeste
    if rx not in RUAS_EXTERNAS_V:
        for z in range(-LIM + 20, LIM, 60):
            if not perto_cruz(rx, z):
                add("light-square-double", rx, z, 90)
# semáforos nos cruzamentos (nas esquinas de fora)
for rx in RUAS_V:
    for rz in RUAS_H:
        mx, mz = meia_faixa(rx, DUPLAS_V) - 1, meia_faixa(rz, DUPLAS_H) - 1
        add("traffic-light", rx + mx, rz + mz, 180)
        add("traffic-light", rx - mx, rz - mz, 0)

# --- PRÉDIOS NOS LOTES (frente do modelo = +Z; ajustável no Lua) ---
# só usa modelos que existem no KitCidade.zip (o que o Felipe importa no Studio)
import zipfile
_zip = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'entregas', 'KitCidade.zip')
NO_KIT = {os.path.splitext(os.path.basename(n))[0] for n in zipfile.ZipFile(_zip).namelist() if n.endswith('.glb')}
def so_kit(lista):
    return [m for m in lista if m in NO_KIT]
COMERCIAL = so_kit(["building-" + c for c in "abcdefghijklmn"])
ARRANHA = so_kit(["building-skyscraper-" + c for c in "abcde"])
CASAS = so_kit(["building-type-" + c for c in "abcdefghijklmnopqrstu"])

# CASAS E PRÉDIOS NOVOS (modelos grátis da Creator Store em ServerStorage > CasasCidade). Se o arquivo de
# medidas existir, eles SUBSTITUEM as casas e prédios da Kenney (pedido do Felipe, 02/12/2026: sem prédios grandes,
# só casas + "loja com apartamento", "esquina NYC" e "moderna suburbio"). Medidas em studs, já com a frente em +Z.
_medidas = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'medidas_casas.json')
NOVOS = json.load(open(_medidas, encoding='utf-8')) if os.path.exists(_medidas) else {}
if NOVOS:
    CASAS = sorted(n for n, v in NOVOS.items() if v['tipo'] == 'casa')
    COMERCIAL = sorted(n for n, v in NOVOS.items() if v['tipo'] == 'predio')
    ARRANHA = []
def dim_w(m):  # largura (X) em studs com a frente em +Z
    return NOVOS[m]['w'] if m in NOVOS else largura(m) * S
def dim_d(m):  # profundidade (Z) em studs
    return NOVOS[m]['d'] if m in NOVOS else prof(m) * S

def zona_centro(x, z):  # centro = entre as avenidas de dentro (as ruas externas ficam fora)
    return RUAS_V[1] < x < RUAS_V[-2] and RUAS_H[1] < z < RUAS_H[-2]

def tentar(modelo, cx, cz, rot):
    w, d = dim_w(modelo), dim_d(modelo)
    if rot in (90, -90):
        w, d = d, w
    r = (cx - w / 2 - 3, cx + w / 2 + 3, cz - d / 2 - 3, cz + d / 2 + 3)
    if livre(r):
        ocupado.append(r)
        add(modelo, cx, cz, rot)
        if modelo in NOVOS:
            tipo = 3 if NOVOS[modelo]['tipo'] == 'casa' else 1
        else:
            tipo = 2 if "skyscraper" in modelo else (3 if "type" in modelo else 1)  # 1 comercial · 2 arranha-céu · 3 casa
        predios_mapa.append((round(cx, 1), round(cz, 1), round(w, 1), round(d, 1), tipo))
        return w, d
    return None
predios_mapa = []  # (x, z, largura, profundidade, tipo) para o mapa do celular

# --- FILEIRAS DE LOJAS nas avenidas principais (pedido do Felipe, 03/12/2026: "mais cara de cidade") ---
# Prédios de tijolo de 2 a 4 andares COLADOS uns nos outros, com vitrine, toldo e letreiro, e uma calçada larga
# na frente (com árvores e placas de estacionamento). Montados por código em ServerStorage/Fachadas.lua.
LOJA_PROF = 22   # profundidade de cada loja (da vitrine para trás)
CALCADA = 7      # calçada entre a rua e as vitrines
NOMES_LOJA = ["FARMÁCIA", "LANCHONETE", "SALÃO DE BELEZA", "PADARIA", "MERCADINHO", "BAR DO ZÉ", "LOTÉRICA",
              "CASA DE CÂMBIO", "ÓTICA", "BARBEARIA", "AÇOUGUE", "PAPELARIA", "ELETRÔNICOS", "PIZZARIA", "SAPATARIA",
              "MODA JOVEM", "CELULARES", "PET SHOP", "PENHORES", "SORVETERIA", "HAMBÚRGUER", "PASTELARIA",
              "MATERIAL DE CONSTRUÇÃO", "TATUAGEM", "LAN HOUSE", "CHAVEIRO", "ACADEMIA", "DROGARIA"]
lojas = []      # (x, z, giro, largura, andares, estilo, nome) · x, z = meio da vitrine (na linha da fachada)
calcadas = []   # (x, z, giro, comprimento, largura) · meio da calçada
placas_p = []   # (x, z, giro) placas azuis de estacionamento
_nomes = []
def _proximo_nome():
    global _nomes
    if not _nomes:
        _nomes = NOMES_LOJA[:]
        random.shuffle(_nomes)
    return _nomes.pop()

def fileira(vertical, c, lado, ini, fim, chance_residencial=0.15, andares_opcoes=(2, 3, 3, 3, 4, 4)):
    """Lojas coladas ao longo da avenida (vertical: x = c; senão z = c), do lado 'lado', de ini até fim."""
    mf = meia_faixa(c, DUPLAS_V if vertical else DUPLAS_H)
    frente = c + lado * (mf + CALCADA)
    fundo = frente + lado * LOJA_PROF
    rot = (-90 if lado == 1 else 90) if vertical else (180 if lado == 1 else 0)
    t, corrida = ini, []
    def fechar():
        if not corrida:
            return
        a, b = corrida[0][0], corrida[-1][1]
        # a calçada começa 2,2 studs antes (cobre a faixa de grama entre o asfalto e a calçada)
        larg = CALCADA + 2.2
        meio_cal = c + lado * (mf - 2.2 + larg / 2)
        if vertical:
            calcadas.append((round(meio_cal, 2), round((a + b) / 2, 2), rot, round(b - a, 2), larg))
        else:
            calcadas.append((round((a + b) / 2, 2), round(meio_cal, 2), rot, round(b - a, 2), larg))
        # árvores e placas "P" na beira da calçada, alternadas
        beira = c + lado * (mf + 1.6)
        k = a + 8
        i = 0
        while k < b - 6:
            x, z = (beira, k) if vertical else (k, beira)
            if i % 2 == 0:
                add("tree-small", x, z, random.choice([0, 90, 180, -90]))
            else:
                placas_p.append((round(x, 2), round(z, 2), rot))
            k += 14
            i += 1
        corrida.clear()
    while t < fim:
        w = random.choice([14, 16, 18, 20, 22, 24])
        if t + w > fim:
            break
        if vertical:
            r = (min(frente, fundo), max(frente, fundo), t, t + w)
        else:
            r = (t, t + w, min(frente, fundo), max(frente, fundo))
        # a calçada também precisa estar livre (não pode passar por cima de prédio do jogo)
        cal = ((min(c + lado * mf, frente), max(c + lado * mf, frente), t, t + w) if vertical
               else (t, t + w, min(c + lado * mf, frente), max(c + lado * mf, frente)))
        # fora do centro, loja só perto das esquinas (comércio de esquina); o resto da avenida fica para as casas
        pos_ = t + w / 2
        cruz_ = [rz_ for rz_ in RUAS_H if rz_ != c] if vertical else [rx_ for rx_ in RUAS_V if rx_ != c]
        dentro_ = (DOWNTOWN_Z[0] < pos_ < DOWNTOWN_Z[1]) if vertical else (DOWNTOWN_X[0] < pos_ < DOWNTOWN_X[1])
        esquina_ = min(abs(pos_ - q) for q in cruz_) < ESQUINA_LOJAS
        if (dentro_ or esquina_) and livre(r) and livre_sem_ruas(cal) and not no_bairro(r) and not no_bairro(cal):
            ocupado.append(r)
            ocupado.append(cal)
            # fora do centro (downtown) as lojas são baixas, de 1 ou 2 andares (comércio de avenida americana)
            pos = t + w / 2
            dentro = (DOWNTOWN_Z[0] < pos < DOWNTOWN_Z[1]) if vertical else (DOWNTOWN_X[0] < pos < DOWNTOWN_X[1])
            andares = random.choice(andares_opcoes if dentro else (1, 1, 2))
            # prédio só residencial (porta de entrada em vez de vitrine): nome vazio
            nome = "" if random.random() < chance_residencial else _proximo_nome()
            meio = t + w / 2
            x, z = (frente, meio) if vertical else (meio, frente)
            lojas.append((round(x, 2), round(z, 2), rot, w, andares, random.randint(1, 6), nome))
            cx, cz = (((frente + fundo) / 2, meio) if vertical else (meio, (frente + fundo) / 2))
            predios_mapa.append((round(cx, 1), round(cz, 1), w if not vertical else LOJA_PROF,
                                 LOJA_PROF if not vertical else w, 1))
            corrida.append((t, t + w))
            t += w
        else:
            fechar()
            t += 4
    fechar()

# BAIRROS DE CASAS (pedido do Felipe, 03/12/2026: "pode ter casas"): quarteirões inteiros sem prédio colado;
# as casas da Creator Store (ServerStorage > CasasCidade) ficam de frente para as ruas em volta, com quintal atrás.
BAIRROS = []  # (antigo: quarteirões sem prédio colado; desde os bairros americanos as fileiras só ficam no centro)
def no_bairro(r):
    return any(r[0] < f and r[1] > e and r[2] < h and r[3] > g_ for (e, f, g_, h) in BAIRROS)

def livre_sem_ruas(r):  # como livre(), mas ignora as faixas das ruas (a calçada encosta na rua)
    a, b, c_, d = r
    for (e, f, g, h) in reservas[:N_RESERVAS_PREDIOS] + ocupado:
        if a < f and b > e and c_ < h and d > g:
            return False
    return True

# BAIRROS AMERICANOS (pedido do Felipe, 03/12/2026: "muitos prédios, prefiro casas também e menos prédios, que
# pareça uma cidade dos EUA"). Os prédios de tijolo colados (lojas) ficam SÓ no centro, nas duas avenidas entre
# as ruas de fora (o "downtown"). Todo o resto vira bairro de casas: calçada de concreto na beira da rua, gramado na
# frente, casa recuada com garagem, entrada de carro, caminho até a porta, caixa de correio e árvore no gramado.
# As casas são montadas por código em ServerStorage/CasasEUA.lua (poucas peças cada); de vez em quando entra
# uma casa grande da Creator Store (ServerStorage > CasasCidade) num lote largo.
DOWNTOWN_X = (RUAS_V[1] + meia_faixa(RUAS_V[1], DUPLAS_V), RUAS_V[-2] - meia_faixa(RUAS_V[-2], DUPLAS_V))
DOWNTOWN_Z = (RUAS_H[1] + meia_faixa(RUAS_H[1], DUPLAS_H), RUAS_H[-2] - meia_faixa(RUAS_H[-2], DUPLAS_H))
ESQUINA_LOJAS = 70  # fora do centro, as lojas das avenidas só vão até esta distância do meio do cruzamento
CAL_RES = 4.5      # calçada do bairro (concreto), colada na beira da rua
extras_bairro = [] # (tipo, x, z, giro, sx, sz) · 1 calçada, 2 entrada de carro, 3 caminho, 4 caixa de correio,
                   # 5 asfalto da rua de bairro, 6 remendo de asfalto na junção
# RUAS DE BAIRRO: ruazinhas de mão dupla (16 de asfalto) que cortam os quarteirões grandes onde só sobrava
# quintal vazio, ligando uma rua à outra. Montadas em Parts pelo CasasEUA (tipo 5 asfalto, 6 remendo na junção).
# { vertical, centro, de, até } (de/até = beiras das ruas que ela liga)
MEIA_BAIRRO = 8
# { vertical, centro, de, até, anel } · as do anel não levam remendo (as ruas grandes terminam retas nelas)
A0, A1 = ANEL - MEIA_BAIRRO, ANEL + MEIA_BAIRRO   # 330 .. 346
_V1, _V0 = RUAS_V[1], RUAS_V[2]  # avenida x = -200 e x = 0
RUAS_BAIRRO = [
    (False, -236 - 52 - 20, _V1 + meia_faixa(_V1, DUPLAS_V), _V0 - meia_faixa(_V0, DUPLAS_V), False),  # norte, entre x = -200 e a avenida
    (False, 236 + 52 + 20, _V1 + meia_faixa(_V1, DUPLAS_V), _V0 - meia_faixa(_V0, DUPLAS_V), False),   # sul, idem
    (False, -ANEL, -A1, A1, True),   # anel norte
    (True, ANEL, -A1, A1, True),     # anel leste (inteiro: a Avenida Principal termina nele e a Alameda dos Reis sai dele)
    (False, ANEL, -A1, A1, True),    # anel sul
    (True, -ANEL, -A1, A1, True),    # anel oeste
]
ruas_bairro_mapa = []
for (vert, c, a, b, anel) in RUAS_BAIRRO:
    asf = (c - MEIA_BAIRRO, c + MEIA_BAIRRO, a, b) if vert else (a, b, c - MEIA_BAIRRO, c + MEIA_BAIRRO)
    folga = 0 if anel else 4
    # (os cantos do anel se cruzam: confere sem o que o próprio anel já reservou)
    so_outros = [o for o in ocupado if o not in [rb for rb in ruas_bairro_mapa]]
    ocupado_bkp = ocupado[:]
    ocupado[:] = so_outros
    ok_ = livre((asf[0] - folga, asf[1] + folga, asf[2] + 1, asf[3] - 1)) if vert else livre((asf[0] + 1, asf[1] - 1, asf[2] - folga, asf[3] + folga))
    ocupado[:] = ocupado_bkp
    assert ok_, ('rua de bairro em cima de algo', asf)
    ocupado.append(asf)
    ruas_bairro_mapa.append(asf)
    x, z = ((c, (a + b) / 2) if vert else ((a + b) / 2, c))
    sx, sz = ((MEIA_BAIRRO * 2, b - a) if vert else (b - a, MEIA_BAIRRO * 2))
    extras_bairro.append((5, round(x, 2), round(z, 2), 0, round(sx, 2), round(sz, 2)))
    # remendo de asfalto por cima da guia das ruas grandes onde a ruazinha encosta (sem a guia atravessada)
    for ponta, sentido in ([] if anel else ((a, -1), (b, 1))):
        px_, pz_ = ((c, ponta + sentido * 2.5) if vert else (ponta + sentido * 2.5, c))
        extras_bairro.append((6, round(px_, 2), round(pz_, 2), 0, (MEIA_BAIRRO * 2 if vert else 5), (5 if vert else MEIA_BAIRRO * 2)))

for rx in sorted(DUPLAS_V):   # avenidas: lojas em toda a extensão (altas só no centro)
    for lado in (1, -1):
        fileira(True, rx, lado, -LIM + 4, LIM - 4, 0.1, (2, 3, 3, 4))
for rz in sorted(DUPLAS_H):
    for lado in (1, -1):
        fileira(False, rz, lado, -LIM + 4, LIM - 4, 0.1, (2, 3, 3, 4))
print('lojas: %d em %d fileiras' % (len(lojas), len(calcadas)))

# ===================================================================================================================
# COMÉRCIO DE ESQUINA E BECOS ESTILO EUA (07/12/2026, pedido do Felipe: "alguns becos estreitos onde só passa 1 carro
# e moto conectando ruas igual nos EUA tem... mais parecido com o estilo de cidade dos EUA, posto de gasolinas, lojas").
# Tudo DEPOIS das fileiras de lojas (as lojas e as LojasVisual não mudam de lugar) e ANTES das casas (as casas desviam).
# Sorteio próprio (rng_eua): não mexe no random do resto.
rng_eua = random.Random(2026)

# --- POSTOS e STRIP MALLS (montados por ServerStorage/ComercioEUA.lua) ---
# Lote na esquina de duas ruas grandes, encostado na calçada das duas. Espaço do lote: canto (x, z) junto do
# cruzamento, u = ao longo da rua da FRENTE (para longe do cruzamento), v = para dentro do lote (longe da rua da frente).
POSTO_L, POSTO_D = 80, 66      # posto: cobertura com bombas na frente, loja de conveniência no fundo
STRIP_L, STRIP_D = 104, 70     # strip mall: estacionamento na frente, fileira de 5 lojinhas de 1 andar no fundo
N_POSTOS, N_STRIPS = 4, 5
NOMES_POSTO = ["REI GAS", "EAGLE FUEL", "SUNSET GAS", "STAR FUEL", "ROTA 99"]
NOMES_STRIP = ["PLAZA DO SOL", "OAK PLAZA", "PALM CENTER", "CITY PLAZA", "MAPLE SQUARE", "EAST PLAZA"]
comercios = []      # (tipo, cx, cz, ux, uz, vx, vz, L, D, nome)
comercios_mapa = [] # retângulos (para o desenho de teste)
_esquinas = []
for rx in RUAS_V:
    for rz in RUAS_H:
        for sx in (1, -1):
            for sz in (1, -1):
                _esquinas.append((rx, rz, sx, sz))
rng_eua.shuffle(_esquinas)
def _lote_esquina(rx, rz, sx, sz, L, D):
    mfv, mfh = meia_faixa(rx, DUPLAS_V), meia_faixa(rz, DUPLAS_H)
    cx, cz = rx + sx * mfv, rz + sz * mfh
    # frente para a rua mais larga (empate: a leste-oeste)
    if mfh >= mfv:
        u, v = (sx, 0), (0, sz)
    else:
        u, v = (0, sz), (sx, 0)
    x1, z1 = cx + u[0] * L + v[0] * D, cz + u[1] * L + v[1] * D
    r = (min(cx, x1), max(cx, x1), min(cz, z1), max(cz, z1))
    return cx, cz, u, v, r
def _longe(x, z, lista, dist):
    return all((x - a) ** 2 + (z - b) ** 2 >= dist ** 2 for a, b in lista)
_pos_postos, _pos_strips = [], []
for tipo, L, D, n_max, nomes in (("posto", POSTO_L, POSTO_D, N_POSTOS, NOMES_POSTO), ("strip", STRIP_L, STRIP_D, N_STRIPS, NOMES_STRIP)):
    n = 0
    for (rx, rz, sx, sz) in _esquinas:
        if n >= n_max:
            break
        cx, cz, u, v, r = _lote_esquina(rx, rz, sx, sz, L, D)
        mx, mz = (r[0] + r[1]) / 2, (r[2] + r[3]) / 2
        if not livre((r[0] + 0.5, r[1] - 0.5, r[2] + 0.5, r[3] - 0.5)):
            continue
        if not (_longe(mx, mz, _pos_postos, 380 if tipo == "posto" else 160) and _longe(mx, mz, _pos_strips, 160 if tipo == "posto" else 330)):
            continue
        ocupado.append(r)
        comercios_mapa.append(r)
        (_pos_postos if tipo == "posto" else _pos_strips).append((mx, mz))
        comercios.append((tipo, round(cx, 2), round(cz, 2), u[0], u[1], v[0], v[1], L, D, nomes[n % len(nomes)]))
        predios_mapa.append((round(mx, 1), round(mz, 1), round(r[1] - r[0], 1), round(r[3] - r[2], 1), 1))
        n += 1
print('comércio de esquina: %d postos, %d strip malls' % (len(_pos_postos), len(_pos_strips)))

# --- BECOS (montados por ServerStorage/Becos.lua) ---
# Ruela de 12 studs (só passa 1 carro ou moto) ATRÁS das casas de uma rua, ligando as duas ruas que cruzam o
# quarteirão. Cerca dos dois lados (madeira, alambrado ou muro), garagens com portão virado para o beco onde sobra
# quintal, caçambas, lixo e postes de madeira com fios. Entra no MapaCidade.ruasBairro (mapa do celular e abre a guia
# da calçada das ruas grandes onde ele encosta).
MEIA_BECO = 6
FUNDO_LOTE = 42     # até onde vai o lote de uma casa, contado da beira da rua (RECUO 15 + casa até 24 + 3)
N_BECOS = 14
GAR_W, GAR_D = 12, 22   # cada vaga de garagem (largura ao longo do beco, profundidade)
LINHAS_H = [(-ANEL, MEIA_BAIRRO)] + [(z, meia_faixa(z, DUPLAS_H)) for z in RUAS_H] + [(ANEL, MEIA_BAIRRO)]
LINHAS_V = [(-ANEL, MEIA_BAIRRO)] + [(x, meia_faixa(x, DUPLAS_V)) for x in RUAS_V] + [(ANEL, MEIA_BAIRRO)]
becos = []       # (vertical 0/1, c, a, b, ladoCasas) · c = centro; a..b = de uma rua à outra; ladoCasas = lado das casas
garagens = []    # (x, z, giro, vagas) · x, z = meio da fileira; o portão olha para o beco
cercas = []      # (x0, x1, z0, z1, tipo) · linha da cerca (uma das medidas é 0); tipo 1 madeira, 2 alambrado, 3 muro
becos_mapa = []
_quarteiroes = [(i, j) for i in range(len(LINHAS_V) - 1) for j in range(len(LINHAS_H) - 1)]
rng_eua.shuffle(_quarteiroes)
# casas das ruazinhas de bairro (que não estão em LINHAS_H/V) ainda não foram postas: o beco e as garagens não
# podem entrar na faixa delas (senão a ruazinha fica sem casas de um lado)
_ZONAS_RUAZINHA = []
for (_vb, _cb, _ab, _bb, _anel) in RUAS_BAIRRO:
    if not _anel:
        _f = MEIA_BAIRRO + FUNDO_LOTE
        _ZONAS_RUAZINHA.append((_cb - _f, _cb + _f, _ab, _bb) if _vb else (_ab, _bb, _cb - _f, _cb + _f))
def _fora_ruazinhas(r):
    return all(r[1] <= z[0] or r[0] >= z[1] or r[3] <= z[2] or r[2] >= z[3] for z in _ZONAS_RUAZINHA)
def _ret_beco(vert, c, a, b, folga):
    return (c - folga, c + folga, a, b) if vert else (a, b, c - folga, c + folga)
for (i, j) in _quarteiroes:
    if len(becos) >= N_BECOS:
        break
    (x0, mx0), (x1, mx1) = LINHAS_V[i], LINHAS_V[i + 1]
    (z0, mz0), (z1, mz1) = LINHAS_H[j], LINHAS_H[j + 1]
    opcoes = []
    # vert = False: beco leste-oeste (centro em z) atrás das casas das ruas z0/z1, de x0 até x1
    for vert, (p0, m0), (p1, m1), (q0, n0), (q1, n1) in ((False, (z0, mz0), (z1, mz1), (x0, mx0), (x1, mx1)),
                                                          (True, (x0, mx0), (x1, mx1), (z0, mz0), (z1, mz1))):
        vao = (p1 - m1 - FUNDO_LOTE) - (p0 + m0 + FUNDO_LOTE)  # entre os fundos das duas fileiras de casas
        if vao < 2 * MEIA_BECO + 4:
            continue
        a, b = q0 + n0, q1 - n1
        for lado in (1, -1):
            c = (p0 + m0 + FUNDO_LOTE + 2 + MEIA_BECO) if lado == 1 else (p1 - m1 - FUNDO_LOTE - 2 - MEIA_BECO)
            opcoes.append((b - a, vert, c, a, b, lado, vao - (2 * MEIA_BECO + 4)))
    opcoes.sort(key=lambda o: (-o[0], o[5]))  # o mais comprido primeiro (beco corre ao longo do lado maior)
    for (comp, vert, c, a, b, lado, sobra) in opcoes:
        if comp < 100 or not livre(_ret_beco(vert, c, a + 0.5, b - 0.5, MEIA_BECO + 1.5)) or not _fora_ruazinhas(_ret_beco(vert, c, a, b, MEIA_BECO + 1.5)):
            continue
        ocupado.append(_ret_beco(vert, c, a, b, MEIA_BECO + 1.5))
        asf = _ret_beco(vert, c, a, b, MEIA_BECO)
        becos_mapa.append(asf)
        ruas_bairro_mapa.append(asf)
        # lado = 1: o beco fica logo atrás das casas da rua de coordenada menor (as casas ficam no lado -1 dele)
        becos.append((1 if vert else 0, round(c, 2), round(a, 2), round(b, 2), -lado))
        # garagens do lado sem casa (o quintal que sobra entre o beco e a outra fileira), longe das esquinas
        gars = []
        if sobra >= GAR_D + 3:
            t = a + FUNDO_LOTE + 6 + rng_eua.choice([0, 8, 16])
            while t < b - FUNDO_LOTE - 6:
                k = rng_eua.choice([2, 3, 3, 4])
                L = k * GAR_W
                if t + L > b - FUNDO_LOTE - 6:
                    break
                s0 = c + lado * (MEIA_BECO + 1.5)          # beira do beco do lado das garagens
                s1 = s0 + lado * GAR_D
                r = ((min(s0, s1), max(s0, s1), t, t + L) if vert else (t, t + L, min(s0, s1), max(s0, s1)))
                if livre(r) and _fora_ruazinhas(r):
                    ocupado.append(r)
                    meio_t, meio_s = t + L / 2, (s0 + s1) / 2
                    x, z = (meio_s, meio_t) if vert else (meio_t, meio_s)
                    # giro do CFrame: a FRENTE (−Z local) olha para o beco (direção +lado no eixo da largura)
                    giro = (90 if lado == 1 else -90) if vert else (0 if lado == 1 else 180)
                    garagens.append((round(x, 2), round(z, 2), giro, k))
                    gars.append((t, t + L))
                    predios_mapa.append((round(x, 1), round(z, 1), round(r[1] - r[0], 1), round(r[3] - r[2], 1), 3))
                    t += L + rng_eua.choice([14, 24, 36, 50])
                else:
                    t += 8
        # cercas: dos dois lados, da calçada do bairro até a outra ponta; abre onde tem garagem
        ini, fim = a + 6, b - 6
        for s in (1, -1):
            linha = c + s * (MEIA_BECO + 0.6)
            cortes = gars if s == lado else []
            pedacos, t0 = [], ini
            for (g0, g1) in sorted(cortes):
                if g0 > t0:
                    pedacos.append((t0, g0))
                t0 = max(t0, g1)
            if fim > t0:
                pedacos.append((t0, fim))
            for (q0_, q1_) in pedacos:
                # trechos de 18 a 40 studs com um tipo cada (madeira, alambrado ou muro)
                tq = q0_
                while tq < q1_ - 2:
                    tam = min(q1_ - tq, rng_eua.choice([18, 24, 30, 40]))
                    tipo = rng_eua.choice([1, 1, 2, 2, 3])
                    if vert:
                        cercas.append((round(linha, 2), round(linha, 2), round(tq, 2), round(tq + tam, 2), tipo))
                    else:
                        cercas.append((round(tq, 2), round(tq + tam, 2), round(linha, 2), round(linha, 2), tipo))
                    tq += tam
        break
print('becos: %d, garagens: %d fileiras, cercas: %d trechos' % (len(becos), len(garagens), len(cercas)))

RECUO = 15         # da beira da rua até a frente da casa (calçada + gramado)
casas_eua = []     # (x, z, giro, largura, profundidade, andares, estilo, garagem) · x, z = centro da casa
CASAS_GRANDES = [n for n in CASAS if n in ("casa-canada-1", "casa-canada-2", "casa-palm")]
CHANCE_CASA_GRANDE = 0.12
usos = {}
def sortear_grande():
    ok = [n for n in CASAS_GRANDES if usos.get(n, 0) < NOVOS[n].get('max', 999)]
    return random.choices(ok, weights=[NOVOS[n].get('peso', 1) for n in ok])[0] if ok else None

def para_mundo(vertical, c, lado, t, s):
    """t = posição ao longo da rua, s = distância do centro da rua para o lado da casa -> (x, z)."""
    return (c + lado * s, t) if vertical else (t, c + lado * s)
def ret(vertical, c, lado, t0, t1, s0, s1):
    a, b = sorted((c + lado * s0, c + lado * s1))
    return (a, b, t0, t1) if vertical else (t0, t1, a, b)

def bairro(vertical, c, lado, ini=-LIM + 4, fim_rua=LIM - 4, mf=None):
    duplas = DUPLAS_V if vertical else DUPLAS_H
    if mf is None:
        mf = meia_faixa(c, duplas)
    # giro da casa: a FRENTE (LookVector do CFrame) aponta para a rua
    giro = (90 if lado == 1 else -90) if vertical else (0 if lado == 1 else 180)
    rot_kenney = (-90 if lado == 1 else 90) if vertical else (180 if lado == 1 else 0)
    t = ini
    calc_ini = None
    def fecha_calcada(fim):
        nonlocal calc_ini
        if calc_ini is not None and fim - calc_ini > 6:
            x, z = para_mundo(vertical, c, lado, (calc_ini + fim) / 2, mf + CAL_RES / 2)
            sx, sz = (CAL_RES, fim - calc_ini) if vertical else (fim - calc_ini, CAL_RES)
            extras_bairro.append((1, round(x, 2), round(z, 2), 0, round(sx, 2), round(sz, 2)))
        calc_ini = None
    while t < fim_rua:
        # casa grande da Creator Store?
        grande = sortear_grande() if (NOVOS and random.random() < CHANCE_CASA_GRANDE) else None
        if grande:
            W, D = dim_w(grande), dim_d(grande)
            L = W + 8
        else:
            andares = random.choice([1, 1, 2, 2, 2])
            W = random.choice([30, 32, 34, 36])
            D = random.choice([18, 20, 22]) if andares == 2 else random.choice([20, 22, 24])
            L = W + random.choice([6, 8, 10])
        lote = ret(vertical, c, lado, t, t + L, mf + 0.5, mf + RECUO + D + 3)
        if not livre(lote):
            # sem lote aqui: a calçada continua se a faixa dela estiver livre
            faixa = ret(vertical, c, lado, t, t + 4, mf + 0.5, mf + CAL_RES)
            if livre(faixa):
                if calc_ini is None:
                    calc_ini = t
            else:
                fecha_calcada(t)
            t += 4
            continue
        if calc_ini is None:
            calc_ini = t
        ocupado.append(lote)
        meio = t + L / 2
        sc = mf + RECUO + D / 2
        cx, cz = para_mundo(vertical, c, lado, meio, sc)
        if grande:
            usos[grande] = usos.get(grande, 0) + 1
            add(grande, cx, cz, rot_kenney)
            predios_mapa.append((round(cx, 1), round(cz, 1), round(D if vertical else W, 1), round(W if vertical else D, 1), 3))
            # caminho até a porta (no meio da frente)
            x, z = para_mundo(vertical, c, lado, meio, mf + CAL_RES + (RECUO - CAL_RES) / 2)
            sx, sz = ((RECUO - CAL_RES), 4) if vertical else (4, (RECUO - CAL_RES))
            extras_bairro.append((3, round(x, 2), round(z, 2), 0, sx, sz))
        else:
            gar = random.choice([-1, 1])  # lado da garagem (visto de quem está na rua olhando a casa: -1 esq, 1 dir)
            estilo = random.randint(1, 8)
            casas_eua.append((round(cx, 2), round(cz, 2), giro, W, D, andares, estilo, gar))
            predios_mapa.append((round(cx, 1), round(cz, 1), round(D if vertical else W, 1), round(W if vertical else D, 1), 3))
            # sinal_t = para que lado de t aponta o +X local da casa (RightVector de CFrame.Angles(0, giro, 0))
            sinal_t = {0: 1, 180: -1, 90: -1, -90: 1}[giro]
            G = 11  # largura da garagem (mesmo valor no CasasEUA.lua)
            t_gar = meio + sinal_t * gar * (W / 2 - G / 2)
            t_porta = meio - sinal_t * gar * (G / 2)
            # entrada de carro: da calçada até a garagem
            x, z = para_mundo(vertical, c, lado, t_gar, mf + CAL_RES + (RECUO + 1.5 - CAL_RES) / 2)
            sx, sz = ((RECUO + 1.5 - CAL_RES), 9) if vertical else (9, (RECUO + 1.5 - CAL_RES))
            extras_bairro.append((2, round(x, 2), round(z, 2), 0, sx, sz))
            # caminho até a porta
            x, z = para_mundo(vertical, c, lado, t_porta, mf + CAL_RES + (RECUO - CAL_RES) / 2)
            sx, sz = ((RECUO - CAL_RES), 3) if vertical else (3, (RECUO - CAL_RES))
            extras_bairro.append((3, round(x, 2), round(z, 2), 0, sx, sz))
            # caixa de correio do lado de fora da entrada de carro, na beira do gramado
            x, z = para_mundo(vertical, c, lado, t_gar + sinal_t * gar * 6, mf + CAL_RES + 1.2)
            extras_bairro.append((4, round(x, 2), round(z, 2), giro, 0, 0))
            lado_arvore = meio - sinal_t * gar * (W / 2 - 1)
        if grande:
            lado_arvore = meio + random.choice([-1, 1]) * (W / 2 - 2)
        # árvore no gramado da frente (do lado sem garagem), em parte dos lotes.
        # 04/12/2026: sempre a pequena e na beira do lote/perto da calçada — a grande (copa de parque) tampava a porta.
        # (o random.choice continua sendo chamado para o resto da cidade sair igual)
        if random.random() < 0.6:
            x, z = para_mundo(vertical, c, lado, lado_arvore, mf + CAL_RES + 1.5)
            random.choice(["tree-small", "tree-large"])
            add("tree-small", round(x, 2), round(z, 2), random.choice([0, 90, 180, -90]))
        t += L
    fecha_calcada(t)

for rz in RUAS_H:
    for lado in (1, -1):
        bairro(False, rz, lado)
for rx in RUAS_V:
    for lado in (1, -1):
        bairro(True, rx, lado)
for (vert, c, a, b, anel) in RUAS_BAIRRO:
    for lado in (1, -1):
        bairro(vert, c, lado, a + 1, b - 1, MEIA_BAIRRO)
    # postes no anel e nas ruazinhas, alternando os lados (braço para a rua)
    t, i = a + 24, 0
    while t < b - 10:
        lado = 1 if i % 2 == 0 else -1
        s_ = MEIA_BAIRRO + 1.3
        px, pz = (c + lado * s_, t) if vert else (t, c + lado * s_)
        # não põe poste na boca de um beco
        if any(r[0] - 2 <= px <= r[1] + 2 and r[2] - 2 <= pz <= r[3] + 2 for r in becos_mapa):
            t += 48
            i += 1
            continue
        if vert:
            add("light-square", round(c + lado * s_, 2), round(t, 2), 90 if lado == 1 else -90)
        else:
            add("light-square", round(t, 2), round(c + lado * s_, 2), 0 if lado == 1 else 180)
        t += 48
        i += 1
print('casas: %d americanas + %d grandes, %d peças de calçada/entrada/caixa' % (
    len(casas_eua), sum(usos.values()), len(extras_bairro)))

# --- ÁRVORES DO PARQUE (longe dos caminhos, da praça da fonte e da quadra) ---
P_CX, P_CZ = (PARQUE[0] + PARQUE[1]) / 2, (PARQUE[2] + PARQUE[3]) / 2
QUADRA = (P_CX + 40, P_CZ - 44)  # centro da quadra de basquete (34 x 20)
_arv_parque = []
for _ in range(3000):
    x = random.uniform(PARQUE[0] + 7, PARQUE[1] - 7)
    z = random.uniform(PARQUE[2] + 7, PARQUE[3] - 7)
    if abs(x - P_CX) < 11 or abs(z - P_CZ) < 11:  # caminhos em cruz (e os bancos e postes da beira)
        continue
    if math.hypot(x - P_CX, z - P_CZ) < 28:  # praça da fonte
        continue
    if abs(x - QUADRA[0]) < 23 and abs(z - QUADRA[1]) < 16:  # quadra
        continue
    if any(math.hypot(x - a, z - b) < 10 for a, b in _arv_parque):
        continue
    _arv_parque.append((x, z))
    add(random.choice(["tree-large", "tree-large", "tree-small"]), x, z, random.choice([0, 90, 180, -90]))
    if len(_arv_parque) >= 55:
        break
print('parque: %d árvores' % len(_arv_parque))

# --- ÁRVORES nos espaços que sobraram (fora do centro) ---
for _ in range(9000):
    x, z = random.uniform(-LIM_LOTE + 8, LIM_LOTE - 8), random.uniform(-LIM_LOTE + 8, LIM_LOTE - 8)
    if zona_centro(x, z): continue
    m = random.choice(["tree-large", "tree-small"])
    r = (x - 5, x + 5, z - 5, z + 5)
    if livre(r):
        ocupado.append(r)
        add(m, x, z, random.choice([0, 90, 180, -90]))
    if sum(1 for p in pecas if p[0].startswith("tree")) >= 520: break

# --- HORIZONTE: prédios simples em volta do mapa, de frente para o centro ---
# (com os modelos novos o Felipe pediu sem prédios grandes: o horizonte sai)
BAIXO = so_kit(["low-detail-building-" + c for c in "abcdefghijklmn"] + ["low-detail-building-wide-a", "low-detail-building-wide-b"])
for lado, (fixo, eixo, rot) in enumerate([] if NOVOS else [(345, "z", 180), (-345, "z", 0), (345, "x", -90), (-345, "x", 90)]):
    t = -360
    while t < 360:
        m = random.choice(BAIXO)
        w = largura(m) * S
        if eixo == "z":
            add(m, t + w / 2, fixo + random.uniform(-15, 15), rot)
        else:
            add(m, fixo + random.uniform(-15, 15), t + w / 2, rot)
        t += w + random.uniform(2, 10)

# --- ENFEITES ---
# (posições de antes da grade abrir: andam junto com o quarteirão)
for (x, z) in [(232, 214), (287, 238), (-150, -170)]:  # (o do meio: atrás do esconderijo, que cresceu em 03/12/2026)
    x, z = x + desloca_x(x), z + desloca_z(z)
    x, z = x + desloca2_x(x), z + desloca2_z(z)
    add("dumpster", x, z + desloca3_z(z), random.choice([0, 90]))
for (x, z) in [(212, -40), (216, -40), (220, -40)]:
    x, z = x + desloca_x(x), z + desloca_z(z)
    x, z = x + desloca2_x(x), z + desloca2_z(z)
    add("construction-cone", x, z + desloca3_z(z), 0)

usados = sorted(set(p[0] for p in pecas))
if NOVOS:
    _tot = 0
    for n in sorted(NOVOS):
        q = sum(1 for p in pecas if p[0] == n)
        _tot += q * NOVOS[n].get('partes', 0)
        print('  %-16s x%-3d (%d partes cada)' % (n, q, NOVOS[n].get('partes', 0)))
    print('  total de partes das casas novas: %d' % _tot)
contagem = {}
for p in pecas:
    contagem[p[0]] = contagem.get(p[0], 0) + 1

# --- GERA O LUA ---
L = []
L.append('''--[[
	MONTAR CIDADE — coloca os modelos da Kenney (ruas, prédios, casas, postes, árvores)
	em volta dos prédios do jogo. Gerado automaticamente; o layout está na tabela PECAS.

	COMO USAR
	1. Importe os modelos (.glb) da Kenney no Studio e coloque todos numa pasta
	   ServerStorage > KitCidade (o script também acha os que ficaram soltos no Workspace).
	2. Aperte Play: a cidade é montada sozinha.
	   Para VER no modo de edição, cole na barra de comandos (View > Command Bar):
	       require(game.ServerStorage.MontarCidade).montar(true)
	   (cria a pasta Workspace > CidadeGerada; apague-a antes de publicar, o jogo monta de novo ao rodar)

	AJUSTES
	- ESCALA: quantos studs vale 1 bloco da Kenney (rua = 1 bloco).
	- FRENTE: se as fachadas dos prédios ficarem de costas para a rua, troque para 180.
]]
local ServerStorage = game:GetService("ServerStorage")

local MontarCidade = {}

local ESCALA = %d
local FRENTE = 0 -- graus extras de giro só para prédios e casas
local TEXTURA_RUA = "rbxassetid://119707905118280" -- ruas com asfalto escuro

-- largura original de cada modelo (eixo X, em blocos Kenney) para acertar o tamanho
local LARGURA = {''' % S)
for u in usados:
    if u not in NOVOS:
        L.append('\t["%s"] = %s,' % (u, largura(u)))
L.append('}')
L.append('')
L.append('-- casas e prédios novos (ServerStorage > CasasCidade, { giro extra para a frente ficar em +Z, escala }')
L.append('local REAIS = {')
for u in usados:
    if u in NOVOS:
        L.append('\t["%s"] = { %s, %s },' % (u, NOVOS[u].get('giro', 0), NOVOS[u].get('escala', 1)))
L.append('}')
L.append('')
L.append('-- lojas coladas nas avenidas (montadas por ServerStorage.Fachadas): { x, z, giro, largura, andares, estilo, nome }')
L.append('local LOJAS = {')
for lj in lojas:
    L.append('\t{ %s, %s, %s, %s, %s, %s, "%s" },' % lj)
L.append('}')
L.append('-- calçadas largas na frente das lojas: { x, z, giro, comprimento, largura }')
L.append('local CALCADAS = {')
for cc in calcadas:
    L.append('\t{ %s, %s, %s, %s, %s },' % cc)
L.append('}')
# --- MEIO DAS RUAS LARGAS: as duas pistas coladas deixavam as calçadas do meio à mostra (faixa clara).
# Uma tira de asfalto cobre o meio e, fora dos cruzamentos, leva a faixa dupla amarela. { x, z, sx, sz, tipo }
# tipo 0 = asfalto, 1 = faixa amarela
LARG_MEIO = 7.6
meio = []
def trechos_livres(cortes, ini, fim):
    cortes = sorted(cortes)
    out, a = [], ini
    for (c0, c1) in cortes:
        if c0 > a:
            out.append((a, min(c0, fim)))
        a = max(a, c1)
    if a < fim:
        out.append((a, fim))
    return [(p, q) for p, q in out if q - p > 4]
ini_l, fim_l = (-LIM - 10, LIM + 10) if ANEL else (-LIM + 10, LIM - 10)
for rz in sorted(LARGAS & set(RUAS_H)):
    meio.append((0, rz, fim_l - ini_l, LARG_MEIO, 0))
    cortes = [(x - 30, x + 30) for x in VX]
    for (p, q) in trechos_livres(cortes, ini_l, fim_l):
        for d in (-0.45, 0.45):
            meio.append((round((p + q) / 2, 2), rz + d, round(q - p, 2), 0.35, 1))
for rx in sorted(LARGAS & set(RUAS_V)):
    meio.append((rx, 0, LARG_MEIO, fim_l - ini_l, 0))
    cortes = [(z - 30, z + 30) for z in HZ]
    for (p, q) in trechos_livres(cortes, ini_l, fim_l):
        for d in (-0.45, 0.45):
            meio.append((rx + d, round((p + q) / 2, 2), 0.35, round(q - p, 2), 1))
L.append('-- meio das ruas largas (4 faixas): { x, z, tamanhoX, tamanhoZ, tipo } · 0 asfalto, 1 faixa amarela')
L.append('local MEIO_RUAS = {')
for mm in meio:
    L.append('\t{ %s, %s, %s, %s, %d },' % mm)
L.append('}')
L.append('-- casas americanas (montadas por ServerStorage.CasasEUA): { x, z, giro, largura, profundidade, andares, estilo, garagem }')
L.append('local CASAS_EUA = {')
for ce in casas_eua:
    L.append('	{ %s, %s, %s, %s, %s, %s, %s, %s },' % ce)
L.append('}')
L.append('-- bairro: { tipo, x, z, giro, tamanhoX, tamanhoZ } · 1 calçada, 2 entrada de carro, 3 caminho da porta, 4 caixa de correio')
L.append('local EXTRAS_BAIRRO = {')
for eb in extras_bairro:
    L.append('	{ %s, %s, %s, %s, %s, %s },' % eb)
L.append('}')
L.append('-- postos e strip malls de esquina (montados por ServerStorage.ComercioEUA): { tipo, cantoX, cantoZ, uX, uZ, vX, vZ, comprimento, fundo, nome }')
L.append('local COMERCIOS = {')
for co in comercios:
    L.append('	{ "%s", %s, %s, %s, %s, %s, %s, %s, %s, "%s" },' % co)
L.append('}')
L.append('-- becos (montados por ServerStorage.Becos): { vertical, centro, de, ate, ladoCasas }')
L.append('local BECOS = {')
for bc in becos:
    L.append('	{ %s, %s, %s, %s, %s },' % bc)
L.append('}')
L.append('-- garagens dos becos: { x, z, giro, vagas }')
L.append('local GARAGENS = {')
for gg in garagens:
    L.append('	{ %s, %s, %s, %s },' % gg)
L.append('}')
L.append('-- cercas dos becos: { x0, x1, z0, z1, tipo } · 1 madeira, 2 alambrado, 3 muro')
L.append('local CERCAS = {')
for cc in cercas:
    L.append('	{ %s, %s, %s, %s, %s },' % cc)
L.append('}')
L.append('-- parque: { xmin, xmax, zmin, zmax, quadraX, quadraZ } (montado por ServerStorage.Parque)')
L.append('local PARQUE = { %s, %s, %s, %s, %s, %s }' % (PARQUE + (round(QUADRA[0], 1), round(QUADRA[1], 1))))
L.append('-- placas azuis de estacionamento: { x, z, giro }')
L.append('local PLACAS_P = {')
for pp in placas_p:
    L.append('\t{ %s, %s, %s },' % pp)
L.append('}')
L.append('')
L.append('-- { modelo, x, z, giro em graus }')
L.append('local PECAS = {')
for p in pecas:
    L.append('\t{ "%s", %s, %s, %s },' % p)
L.append('}')
L.append('''
-- peças de teste que a cidade de verdade substitui
local PROVISORIOS = { AvenidaPrincipal = true, AvenidaCruzada = true, Faixa = true, Predio = true, Cobertura = true }

local function ehPredio(nome: string): boolean
	return nome:sub(1, 9) == "building-"
end

local function acharKit(): Folder?
	local kit = ServerStorage:FindFirstChild("KitCidade")
	-- modelos importados e esquecidos no Workspace: move para o kit
	for _, obj in workspace:GetChildren() do
		if LARGURA[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
			if not kit then
				kit = Instance.new("Folder")
				kit.Name = "KitCidade"
				kit.Parent = ServerStorage
			end
			obj.Parent = kit
		end
	end
	return kit
end

local function prepararModelo(molde: Instance): Model
	local m = molde:Clone()
	if m:IsA("BasePart") then
		local caixa = Instance.new("Model")
		caixa.Name = molde.Name
		m.Parent = caixa
		m = caixa
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy() -- segurança: modelo de cenário não precisa de script
		end
	end
	return m
end

-- verAgora = true: monta no modo de edição (pela barra de comandos), em Workspace.CidadeGerada
function MontarCidade.montar(verAgora: boolean?)
	local kit = acharKit()
	if not kit or #kit:GetChildren() == 0 then
		warn("[Cidade] Pasta ServerStorage > KitCidade não encontrada ou vazia. Usando o mapa provisório.")
		return false
	end

	local antiga = workspace:FindFirstChild("CidadeGerada")
	if antiga then
		antiga:Destroy()
	end
	for _, obj in workspace:GetChildren() do
		if PROVISORIOS[obj.Name] then
			obj:Destroy()
		end
	end

	local pasta = Instance.new("Folder")
	pasta.Name = "CidadeGerada"
	pasta.Parent = workspace

	-- um molde por modelo, já no tamanho certo
	local moldes, faltando = {}, {}
	for nome, larguraBlocos in LARGURA do
		local original = kit:FindFirstChild(nome)
		if original then
			local m = prepararModelo(original)
			local tamanho = m:GetExtentsSize()
			if tamanho.X > 0 then
				m:ScaleTo(m:GetScale() * (larguraBlocos * ESCALA) / tamanho.X)
			end
			if nome:sub(1, 5) == "road-" then
				-- asfalto escuro/neutro, calçada cor de concreto (paleta da Kenney recolorida: entregas/PaletaRuaEscura.png)
				for _, d in m:GetDescendants() do
					if d:IsA("MeshPart") then
						d.TextureID = TEXTURA_RUA
					end
				end
				if m:IsA("MeshPart") then
					m.TextureID = TEXTURA_RUA
				end
			end
			moldes[nome] = m
		else
			table.insert(faltando, nome)
		end
	end
	-- casas/prédios novos: tamanho real (sem escala), da pasta ServerStorage > CasasCidade
	local casas = ServerStorage:FindFirstChild("CasasCidade")
	for nome in REAIS do
		local original = casas and casas:FindFirstChild(nome)
		if original then
			local m = prepararModelo(original)
			local escala = REAIS[nome][2]
			if escala ~= 1 then
				m:ScaleTo(m:GetScale() * escala)
			end
			moldes[nome] = m
		else
			table.insert(faltando, nome)
		end
	end
	if #faltando > 0 then
		warn("[Cidade] Modelos que faltam no KitCidade/CasasCidade (essas peças ficam de fora): " .. table.concat(faltando, ", "))
	end

	local colocadas = 0
	-- árvores realistas (ServerStorage > ArvoresReais) no lugar das da Kenney, se existirem
	local Arvores = if ServerStorage:FindFirstChild("Arvores") then require(ServerStorage.Arvores :: ModuleScript) :: any else nil
	for i, p in PECAS do
		local molde = moldes[p[1]]
		if Arvores and string.sub(p[1], 1, 5) == "tree-" and Arvores.colocar(p[1], p[2], p[3], pasta) then
			colocadas += 1
		elseif molde then
			local m = molde:Clone()
			-- encosta a base no chão (y = 0) e gira em volta do centro
			local cf, tamanho = m:GetBoundingBox()
			local pivo = m:GetPivot()
			local base = cf.Position - Vector3.new(0, tamanho.Y / 2, 0)
			local deslocamento = pivo.Position - base
			local giro = p[4] + (if REAIS[p[1]] then REAIS[p[1]][1] elseif ehPredio(p[1]) then FRENTE else 0)
			m:PivotTo(CFrame.new(p[2], 0, p[3]) * CFrame.Angles(0, math.rad(giro), 0) * CFrame.new(deslocamento) * pivo.Rotation)
			m.Parent = pasta
			colocadas += 1
			if verAgora == nil and i % 60 == 0 then
				task.wait() -- não trava o servidor enquanto monta
			end
		end
	end
	for _, m in moldes do
		m:Destroy()
	end
	-- meio das ruas largas: asfalto por cima das calçadas do meio + faixa dupla amarela (só visual, sem colisão)
	local meio = Instance.new("Model")
	meio.Name = "MeioDasRuas"
	for _, f in MEIO_RUAS do
		local p = Instance.new("Part")
		p.Name = if f[5] == 1 then "FaixaAmarela" else "AsfaltoMeio"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local alto = if f[5] == 1 then 0.47 else 0.45
		p.Size = Vector3.new(f[3], 0.1, f[4])
		p.CFrame = CFrame.new(f[1], alto - 0.05, f[2])
		p.Color = if f[5] == 1 then Color3.fromRGB(240, 186, 60) else Color3.fromRGB(56, 56, 59)
		p.Parent = meio
	end
	meio.Parent = pasta
	local Fachadas = ServerStorage:FindFirstChild("Fachadas")
	if Fachadas then
		local ok, erro = pcall(function()
			require(Fachadas).montar(LOJAS, CALCADAS, PLACAS_P, pasta, verAgora)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar as lojas: " .. tostring(erro))
		end
	end
	local CasasEUA = ServerStorage:FindFirstChild("CasasEUA")
	if CasasEUA then
		local ok, erro = pcall(function()
			require(CasasEUA).montar(CASAS_EUA, EXTRAS_BAIRRO, pasta, verAgora)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar as casas: " .. tostring(erro))
		end
	end
	local ComercioEUA = ServerStorage:FindFirstChild("ComercioEUA")
	if ComercioEUA then
		local ok, erro = pcall(function()
			require(ComercioEUA).montar(COMERCIOS, pasta)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar os postos e strip malls: " .. tostring(erro))
		end
	end
	local Becos = ServerStorage:FindFirstChild("Becos")
	if Becos then
		local ok, erro = pcall(function()
			require(Becos).montar(BECOS, GARAGENS, CERCAS, pasta)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar os becos: " .. tostring(erro))
		end
	end
	local Parque = ServerStorage:FindFirstChild("Parque")
	if Parque then
		local ok, erro = pcall(function()
			require(Parque).montar(PARQUE, pasta)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar o parque: " .. tostring(erro))
		end
	end
	print(("[Cidade] Cidade montada: %d peças, %d lojas, %d casas."):format(colocadas, #LOJAS, #CASAS_EUA))
	return true
end

return MontarCidade''')
open(OUT, 'w', encoding='utf-8').write("\n".join(L) + "\n")
print("pecas", len(pecas), "modelos", len(usados))
for k in sorted(contagem, key=lambda k: -contagem[k])[:12]:
    print(" ", k, contagem[k])
print("predios+casas", sum(v for k, v in contagem.items() if k.startswith('building-')))

# --- DADOS DO MAPA (src/ReplicatedStorage/MapaCidade.lua): o celular e o minimapa desenham a partir daqui ---
MAPA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'ReplicatedStorage', 'MapaCidade.lua')
def lista_lua(v):
    return '{ ' + ', '.join(str(x) for x in v) + ' }'
ML = ['''--[[
	DADOS DO MAPA DA CIDADE — gerado por ferramentas/gerar_cidade.py (não edite à mão: rode o gerador).
	Usado pelo minimapa e pelo app 🗺 Mapa do celular (Cliente/Mapa.lua).
	Coordenadas em studs (x, z). Norte do mapa = -Z.
]]
return {''']
# o mapa mostra x de centroX - limite a centroX + limite e z de -limite a +limite: cidade (±452) + Bairro Nobre (até 720)
ML.append('\tlimite = %d, -- meia largura do quadrado que o mapa mostra' % 836)
ML.append('\tcentroX = %d, -- x do meio do mapa (a cidade vai de -700 a 700 e o Bairro Nobre até 970)' % 135)
ML.append('\tfimRuas = %d, -- as ruas grandes vão de -fimRuas a +fimRuas' % (LIM + 10))
ML.append('\tlarguraPista = %d, -- cada pista tem esta largura' % S)
ML.append('\truasH = %s, -- centro das ruas leste-oeste (z)' % lista_lua(RUAS_H))
ML.append('\truasV = %s, -- centro das ruas norte-sul (x)' % lista_lua(RUAS_V))
ML.append('\tmeiaRuaH = { %s }, -- meia largura com calçada, por centro de rua leste-oeste' % ', '.join(
    '[%d] = %d' % (c, meia_faixa(c, DUPLAS_H)) for c in RUAS_H))
ML.append('\tmeiaRuaV = { %s }, -- idem, ruas norte-sul' % ', '.join(
    '[%d] = %d' % (c, meia_faixa(c, DUPLAS_V)) for c in RUAS_V))
ML.append('\tmeiaRua = { %s }, -- (antigo: a maior das duas por centro; use meiaRuaH/meiaRuaV)' % ', '.join(
    '[%d] = %d' % (c, max(meia_faixa(c, DUPLAS_H) if c in RUAS_H else 0, meia_faixa(c, DUPLAS_V) if c in RUAS_V else 0)) for c in sorted(set(RUAS_H) | set(RUAS_V))))
ML.append('\tfaixasH = { %s }, -- faixas por sentido de cada rua leste-oeste' % ', '.join(
    '[%d] = %d' % (c, 4 if c == PRINCIPAL_H else (2 if c in RUAS_EXTERNAS_H else 3)) for c in RUAS_H))
ML.append('\tfaixasV = { %s },' % ', '.join('[%d] = %d' % (c, 2 if c in RUAS_EXTERNAS_V else 3) for c in RUAS_V))
ML.append('\tcanteiroH = { [%d] = 10 }, -- meia largura do canteiro (as outras avenidas usam Config.Ruas.meioCanteiro)' % PRINCIPAL_H)
ML.append('\tprincipal = { eixo = "H", c = %d, nome = "Avenida Principal" },' % PRINCIPAL_H)
ML.append('\tpistasH = %s, -- z de cada pista' % lista_lua(HZ))
ML.append('\tpistasV = %s, -- x de cada pista' % lista_lua(VX))
ML.append('\tcanteirosH = %s, -- avenidas: canteiro no centro (as ruas externas não têm)' % lista_lua(sorted(set(RUAS_H) - RUAS_EXTERNAS_H)))
ML.append('\tcanteirosV = %s,' % lista_lua(sorted(set(RUAS_V) - RUAS_EXTERNAS_V)))
ML.append('\t-- { x, z, largura, profundidade, tipo } · tipo 1 comercial, 2 arranha-céu, 3 casa')
ML.append('\tpredios = {')
for p in predios_mapa:
    ML.append('\t\t{ %s, %s, %s, %s, %d },' % p)
ML.append('\t},')
ML.append('\truasBairro = { %s }, -- ruazinhas de bairro { xmin, xmax, zmin, zmax } (asfalto)' % ', '.join(
    '{ %s, %s, %s, %s }' % tuple(round(v, 1) for v in r) for r in ruas_bairro_mapa))
ML.append('\tparques = { { %s, %s, %s, %s } }, -- { xmin, xmax, zmin, zmax } (gramado no mapa do celular)' % PARQUE)
ML.append('\t-- comunidades (bairros pobres, ServerStorage/Favela.lua) { id, nome, xmin, xmax, zmin, zmax }')
ML.append('\tfavelas = {')
for f in FAVELAS:
    ML.append('\t\t{ "%s", "%s", %s, %s, %s, %s },' % f)
ML.append('\t},')
ML.append('\t-- prédios do jogo { xmin, xmax, zmin, zmax }')
ML.append('\tareasJogo = {')
for a in AREAS_JOGO:
    ML.append('\t\t{ %s, %s, %s, %s },' % a)
ML.append('\t},')
ML.append('}')
open(MAPA, 'w', encoding='utf-8').write("\n".join(ML) + "\n")
print("mapa:", len(predios_mapa), "predios ->", os.path.abspath(MAPA))
