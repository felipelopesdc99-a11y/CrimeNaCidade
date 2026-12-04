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
LIM = 320
RUAS_H = [-130, 0, 130]   # ruas no eixo X (z fixo)
RUAS_V = [-170, 0, 210]   # ruas no eixo Z (x fixo)
MEIA_RUA = 12
# AVENIDAS DUPLAS (bulevar): duas pistas a ±PISTA do centro, canteiro gramado no meio com postes duplos
DUPLAS_H = {0}
DUPLAS_V = {0}
PISTA = 20
# RUAS LARGAS: duas pistas coladas a ±PISTA_LARGA do centro (4 faixas, sem canteiro)
LARGAS = {-130, 130, -170, 210}
PISTA_LARGA = 10
def meia_faixa(centro, duplas):  # meia largura ocupada pela rua (até a calçada)
    if centro in duplas:
        return PISTA + MEIA_RUA
    if centro in LARGAS:
        return PISTA_LARGA + MEIA_RUA
    return MEIA_RUA
def pistas(centro, duplas):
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
HZ = sorted(z for rz in RUAS_H for z in pistas(rz, DUPLAS_H))   # z de cada pista horizontal
VX = sorted(x for rx in RUAS_V for x in pistas(rx, DUPLAS_V))   # x de cada pista vertical

# áreas reservadas (prédios do jogo, spawns, etc.) xmin,xmax,zmin,zmax
M_ = 5
reservas = [
    # medidas dos prédios de verdade (modelos da Creator Store em Workspace.<Lugar>.Visual), conferidas no Studio.
    # 03/12/2026: lugares AUMENTADOS (portas apertadas); Restaurante e Delegacia mudaram de quarteirão.
    (-112, -47, -106, -38),  # banco
    (38, 99, -107, -33),     # loja de armas
    (-292, -218, 40, 85),    # delegacia
    (235, 265, 217, 243), (212, 228, 222, 238),  # esconderijo + spawn
    (-277, -203, -255, -185),  # prisão
    (35, 155, 38, 102),      # posto + conveniência
    (-144, -65, 38, 102),    # restaurante
    (-147, -98, -173, -133),  # joalheria
    (249, 299, -298, -223),  # receptador (galpão; canto nordeste, longe do esconderijo)
    (214, 259, -78, -61),    # lava-jato
    (-222, -176, 134, 203),  # lavanderia
    (35, 141, 136, 244),     # clube (Wave Nightclub)
    (108, 142, -78, -62),    # bonecos de treino (Bonecos.server.lua)
    (210, 264, 130, 190),    # concessionária (Sistemas/Veiculos.lua monta o prédio)
]
reservas = [desloca(r) for r in reservas]  # (as medidas acima são as de antes da grade abrir)
AREAS_JOGO = list(reservas)  # vão para o mapa (MapaCidade.lua) como "prédio do jogo"
reservas = [(a - M_, b + M_, c - M_, d + M_) for a, b, c, d in reservas]
# PESQUEIRO (lago com deck e peixaria): montado por Sistemas/Pesqueiro.lua; o mapa desenha pelo Config.Pesqueiro
reservas.append((-420, -192, 232, 420))  # pesqueiro/lago (Config.Pesqueiro.area, até a beira do chão)
# PARQUE (montado por ServerStorage/Parque.lua): um quarteirão inteiro com gramado, caminhos, fonte, bancos,
# quadra e árvores. Pedido do Felipe (03/12/2026): "cada espaço meio diferente" (casas, árvores, um parque).
PARQUE = (36, 186, -316, -154)
reservas.append(PARQUE)
N_RESERVAS_PREDIOS = len(reservas)  # daqui para baixo são as ruas
for rz in RUAS_H:
    m = meia_faixa(rz, DUPLAS_H)
    reservas.append((-LIM - 20, LIM + 20, rz - m, rz + m))
for rx in RUAS_V:
    m = meia_faixa(rx, DUPLAS_V)
    reservas.append((rx - m, rx + m, -LIM - 20, LIM + 20))

ocupado = []
def livre(r):
    a, b, c, d = r
    if a < -LIM or b > LIM or c < -LIM or d > LIM:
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
for z in HZ:
    for x in range(-LIM, LIM + 1, 20):
        if x in VX:
            add("road-crossroad", x, z, 0)
        elif x == -LIM:
            add("road-end", x, z, 0)
        elif x == LIM:
            add("road-end", x, z, 180)
        elif (x - 20) in VX or (x + 20) in VX:
            add("road-crossing", x, z, 0)
        else:
            add("road-straight", x, z, 0)
for x in VX:
    for z in range(-LIM, LIM + 1, 20):
        if z in HZ:
            continue  # cruzamento já colocado
        if z == -LIM:
            add("road-end", x, z, -90)
        elif z == LIM:
            add("road-end", x, z, 90)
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
    if rz in DUPLAS_H:  # canteiro central: poste duplo e árvore alternados
        for x in range(-LIM + 20, LIM, 40):
            if not perto_cruz(x, rz):
                add("light-square-double", x, rz, 0)
                if not perto_cruz(x + 20, rz):
                    add("tree-large", x + 20, rz, random.choice([0, 90, 180, -90]))
for rx in RUAS_V:
    m = meia_faixa(rx, DUPLAS_V) - 1
    for z in range(-LIM + 30, LIM, 60):
        if not perto_cruz(rx + m, z):
            add("light-square", rx + m, z, 90)     # lado leste, braço para -X
        if not perto_cruz(rx - m, z + 30):
            add("light-square", rx - m, z + 30, -90)  # lado oeste
    if rx in DUPLAS_V:
        for z in range(-LIM + 20, LIM, 40):
            if not perto_cruz(rx, z):
                add("light-square-double", rx, z, 90)
                if not perto_cruz(rx, z + 20):
                    add("tree-large", rx, z + 20, random.choice([0, 90, 180, -90]))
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

def zona_centro(x, z):
    return -160 < x < 200 and -120 < z < 120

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

def fileira(vertical, c, lado, ini, fim, chance_residencial=0.15):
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
        if livre(r) and livre_sem_ruas(cal) and not no_bairro(r) and not no_bairro(cal):
            ocupado.append(r)
            ocupado.append(cal)
            andares = random.choice([2, 3, 3, 3, 4, 4])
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
BAIRROS = [(-148, -32, 152, 320),    # entre a rua x = -170 e a avenida x = 0, abaixo da rua z = 130
           (-320, -192, -108, -32)]  # oeste, entre a rua z = -130 e a avenida z = 0
def no_bairro(r):
    return any(r[0] < f and r[1] > e and r[2] < h and r[3] > g_ for (e, f, g_, h) in BAIRROS)

def livre_sem_ruas(r):  # como livre(), mas ignora as faixas das ruas (a calçada encosta na rua)
    a, b, c_, d = r
    for (e, f, g, h) in reservas[:N_RESERVAS_PREDIOS] + ocupado:
        if a < f and b > e and c_ < h and d > g:
            return False
    return True

# Felipe (03/12/2026) escolheu "cidade toda urbana": prédios colados em TODAS as ruas (onde couber); as casas
# só entram no que sobrar. Nas avenidas quase tudo é loja; nas ruas, parte é prédio só de apartamentos.
for rx in sorted(DUPLAS_V):   # avenidas primeiro (ficam com as melhores fachadas)
    for lado in (1, -1):
        fileira(True, rx, lado, -LIM + 4, LIM - 4)
for rz in sorted(DUPLAS_H):
    for lado in (1, -1):
        fileira(False, rz, lado, -LIM + 4, LIM - 4)
for rx in RUAS_V:
    if rx not in DUPLAS_V:
        for lado in (1, -1):
            fileira(True, rx, lado, -LIM + 4, LIM - 4, 0.4)
for rz in RUAS_H:
    if rz not in DUPLAS_H:
        for lado in (1, -1):
            fileira(False, rz, lado, -LIM + 4, LIM - 4, 0.4)
print('lojas: %d em %d fileiras' % (len(lojas), len(calcadas)))

CHANCE_LOTE_VAZIO = 0.08 if NOVOS else 0.2  # fora do centro, alguns lotes de casa ficam vazios (quintal / árvore)
CHANCE_PREDIO_CENTRO = 0.45  # no centro (com os modelos novos): parte prédio de loja/apartamento, parte casa
usos = {}  # quantas vezes cada modelo novo já foi colocado (para respeitar o "max")
def sortear(lista):
    if not NOVOS:
        return random.choice(lista)
    ok = [n for n in lista if usos.get(n, 0) < NOVOS[n].get('max', 999)]
    if not ok:
        return None
    return random.choices(ok, weights=[NOVOS[n].get('peso', 1) for n in ok])[0]
def escolher(x, z):
    if zona_centro(x, z):
        if NOVOS:
            return sortear(COMERCIAL) if random.random() < CHANCE_PREDIO_CENTRO else sortear(CASAS)
        return random.choice(ARRANHA) if random.random() < 0.25 else random.choice(COMERCIAL)
    if random.random() < CHANCE_LOTE_VAZIO:
        return None
    if NOVOS and random.random() < 0.1:  # de vez em quando um prédio de loja/apto no meio das casas
        return sortear(COMERCIAL)
    return sortear(CASAS)
TENTATIVAS = 10  # se o modelo sorteado não cabe no lote, tenta outros antes de andar

for rz in RUAS_H:
    mf = meia_faixa(rz, DUPLAS_H)
    for lado in (1, -1):
        x = -LIM + 10
        while x < LIM:
            res = None
            for _t in range(TENTATIVAS):
                m = escolher(x, rz + lado * (mf + 18))
                if m is None:
                    break
                d = dim_d(m)
                cz = rz + lado * (mf + 4 + d / 2)
                rot = 180 if lado == 1 else 0
                res = tentar(m, x + dim_w(m) / 2, cz, rot)
                if res:
                    usos[m] = usos.get(m, 0) + 1
                    break
            if m is None and not res:
                x += 30
                continue
            x += res[0] + 6 if res else 4
for rx in RUAS_V:
    mf = meia_faixa(rx, DUPLAS_V)
    for lado in (1, -1):
        z = -LIM + 10
        while z < LIM:
            res = None
            for _t in range(TENTATIVAS):
                m = escolher(rx + lado * (mf + 18), z)
                if m is None:
                    break
                w = dim_d(m)  # a profundidade fica em X quando gira 90
                cx = rx + lado * (mf + 4 + w / 2)
                rot = -90 if lado == 1 else 90
                res = tentar(m, cx, z + dim_w(m) / 2, rot)
                if res:
                    usos[m] = usos.get(m, 0) + 1
                    break
            if m is None and not res:
                z += 30
                continue
            z += res[1] + 6 if res else 4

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
for _ in range(4000):
    x, z = random.uniform(-LIM + 8, LIM - 8), random.uniform(-LIM + 8, LIM - 8)
    if zona_centro(x, z): continue
    m = random.choice(["tree-large", "tree-small"])
    r = (x - 5, x + 5, z - 5, z + 5)
    if livre(r):
        ocupado.append(r)
        add(m, x, z, random.choice([0, 90, 180, -90]))
    if sum(1 for p in pecas if p[0].startswith("tree")) >= 260: break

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
for (x, z) in [(232, 214), (268, 246), (-150, -170)]:
    add("dumpster", x + desloca_x(x), z + desloca_z(z), random.choice([0, 90]))
for (x, z) in [(212, -40), (216, -40), (220, -40)]:
    add("construction-cone", x + desloca_x(x), z + desloca_z(z), 0)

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
ini_l, fim_l = -LIM + 10, LIM - 10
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
	local Parque = ServerStorage:FindFirstChild("Parque")
	if Parque then
		local ok, erro = pcall(function()
			require(Parque).montar(PARQUE, pasta)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar o parque: " .. tostring(erro))
		end
	end
	print(("[Cidade] Cidade montada: %d peças, %d lojas."):format(colocadas, #LOJAS))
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
ML.append('\tlimite = %d, -- a cidade vai de -limite a +limite' % (LIM + 10))
ML.append('\tlarguraPista = %d, -- cada pista tem esta largura' % S)
ML.append('\truasH = %s, -- centro das ruas leste-oeste (z)' % lista_lua(RUAS_H))
ML.append('\truasV = %s, -- centro das ruas norte-sul (x)' % lista_lua(RUAS_V))
ML.append('\tmeiaRua = { %s }, -- meia largura com calçada, por centro de rua' % ', '.join(
    '[%d] = %d' % (c, meia_faixa(c, DUPLAS_H if c in RUAS_H else DUPLAS_V)) for c in sorted(set(RUAS_H) | set(RUAS_V))))
ML.append('\tpistasH = %s, -- z de cada pista' % lista_lua(HZ))
ML.append('\tpistasV = %s, -- x de cada pista' % lista_lua(VX))
ML.append('\tcanteirosH = %s, -- avenidas duplas: canteiro no centro' % lista_lua(sorted(DUPLAS_H)))
ML.append('\tcanteirosV = %s,' % lista_lua(sorted(DUPLAS_V)))
ML.append('\t-- { x, z, largura, profundidade, tipo } · tipo 1 comercial, 2 arranha-céu, 3 casa')
ML.append('\tpredios = {')
for p in predios_mapa:
    ML.append('\t\t{ %s, %s, %s, %s, %d },' % p)
ML.append('\t},')
ML.append('\tparques = { { %s, %s, %s, %s } }, -- { xmin, xmax, zmin, zmax } (gramado no mapa do celular)' % PARQUE)
ML.append('\t-- prédios do jogo { xmin, xmax, zmin, zmax }')
ML.append('\tareasJogo = {')
for a in AREAS_JOGO:
    ML.append('\t\t{ %s, %s, %s, %s },' % a)
ML.append('\t},')
ML.append('}')
open(MAPA, 'w', encoding='utf-8').write("\n".join(ML) + "\n")
print("mapa:", len(predios_mapa), "predios ->", os.path.abspath(MAPA))
