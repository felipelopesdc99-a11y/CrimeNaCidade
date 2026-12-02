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
LIM = 300
RUAS_H = [-120, 0, 120]   # ruas no eixo X (z fixo)
RUAS_V = [-160, 0, 200]   # ruas no eixo Z (x fixo)
MEIA_RUA = 12
# AVENIDAS DUPLAS (bulevar): duas pistas a ±PISTA do centro, canteiro gramado no meio com postes duplos
DUPLAS_H = {0}
DUPLAS_V = {0}
PISTA = 20
def meia_faixa(centro, duplas):  # meia largura ocupada pela rua (até a calçada)
    return (PISTA + MEIA_RUA) if centro in duplas else MEIA_RUA
def pistas(centro, duplas):
    return [centro - PISTA, centro + PISTA] if centro in duplas else [centro]
HZ = sorted(z for rz in RUAS_H for z in pistas(rz, DUPLAS_H))   # z de cada pista horizontal
VX = sorted(x for rx in RUAS_V for x in pistas(rx, DUPLAS_V))   # x de cada pista vertical

# áreas reservadas (prédios do jogo, spawns, etc.) xmin,xmax,zmin,zmax
M_ = 5
reservas = [
    (-105, -35, -105, -55),  # banco (mudou 10 para oeste por causa da avenida dupla x = 0)
    (50, 90, -85, -55),      # loja de armas
    (-130, -70, 50, 90),     # delegacia
    (235, 265, 217, 243), (212, 228, 222, 238),  # esconderijo + spawn
    (-275, -205, -255, -185),  # prisão
    (55, 95, 58, 102),       # posto + conveniência
    (130, 170, 60, 90),      # restaurante
    (-145, -105, -165, -135),  # joalheria
    (251, 259, -253, -237),  # receptador (canto nordeste, longe do esconderijo)
    (213, 247, -72, -48),    # lava-jato
    (-215, -185, 138, 162),  # lavanderia
    (38, 82, 153, 187),      # clube
    (34, 66, 34, 46),        # bonecos de treino
    (216, 258, 138, 182),    # concessionária (Sistemas/Veiculos.lua monta o prédio)
]
AREAS_JOGO = list(reservas)  # vão para o mapa (MapaCidade.lua) como "prédio do jogo"
reservas = [(a - M_, b + M_, c - M_, d + M_) for a, b, c, d in reservas]
# PESQUEIRO (lago com deck e peixaria): montado por Sistemas/Pesqueiro.lua; o mapa desenha pelo Config.Pesqueiro
reservas.append((-305, -195, 200, 305))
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
def zona_centro(x, z):
    return -160 < x < 200 and -120 < z < 120

def tentar(modelo, cx, cz, rot):
    w, d = largura(modelo) * S, prof(modelo) * S
    if rot in (90, -90):
        w, d = d, w
    r = (cx - w / 2 - 3, cx + w / 2 + 3, cz - d / 2 - 3, cz + d / 2 + 3)
    if livre(r):
        ocupado.append(r)
        add(modelo, cx, cz, rot)
        tipo = 2 if "skyscraper" in modelo else (3 if "type" in modelo else 1)  # 1 comercial · 2 arranha-céu · 3 casa
        predios_mapa.append((round(cx, 1), round(cz, 1), round(w, 1), round(d, 1), tipo))
        return w, d
    return None
predios_mapa = []  # (x, z, largura, profundidade, tipo) para o mapa do celular

CHANCE_LOTE_VAZIO = 0.2  # fora do centro, 1 em cada 5 lotes de casa fica vazio (quintal / árvore)
def escolher(x, z):
    if zona_centro(x, z):
        return random.choice(ARRANHA) if random.random() < 0.25 else random.choice(COMERCIAL)
    if random.random() < CHANCE_LOTE_VAZIO:
        return None
    return random.choice(CASAS)

for rz in RUAS_H:
    mf = meia_faixa(rz, DUPLAS_H)
    for lado in (1, -1):
        x = -LIM + 10
        while x < LIM:
            m = escolher(x, rz + lado * (mf + 18))
            if m is None:
                x += 30
                continue
            d = prof(m) * S
            cz = rz + lado * (mf + 4 + d / 2)
            rot = 180 if lado == 1 else 0
            res = tentar(m, x + largura(m) * S / 2, cz, rot)
            x += (res[0] if res else 10) + 6
for rx in RUAS_V:
    mf = meia_faixa(rx, DUPLAS_V)
    for lado in (1, -1):
        z = -LIM + 10
        while z < LIM:
            m = escolher(rx + lado * (mf + 18), z)
            if m is None:
                z += 30
                continue
            w = largura(m) * S  # vira profundidade quando gira 90
            cx = rx + lado * (mf + 4 + w / 2)
            rot = -90 if lado == 1 else 90
            res = tentar(m, cx, z + prof(m) * S / 2, rot)
            z += (res[1] if res else 10) + 6

# --- ÁRVORES nos espaços que sobraram (fora do centro) ---
for _ in range(900):
    x, z = random.uniform(-LIM + 8, LIM - 8), random.uniform(-LIM + 8, LIM - 8)
    if zona_centro(x, z): continue
    m = random.choice(["tree-large", "tree-small"])
    r = (x - 5, x + 5, z - 5, z + 5)
    if livre(r):
        ocupado.append(r)
        add(m, x, z, random.choice([0, 90, 180, -90]))
    if sum(1 for p in pecas if p[0].startswith("tree")) >= 90: break

# --- HORIZONTE: prédios simples em volta do mapa, de frente para o centro ---
BAIXO = so_kit(["low-detail-building-" + c for c in "abcdefghijklmn"] + ["low-detail-building-wide-a", "low-detail-building-wide-b"])
for lado, (fixo, eixo, rot) in enumerate([(345, "z", 180), (-345, "z", 0), (345, "x", -90), (-345, "x", 90)]):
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
for (x, z) in [(232, 214), (268, 246), (-150, -170), (40, 92)]:
    add("dumpster", x, z, random.choice([0, 90]))
for (x, z) in [(212, -40), (216, -40), (220, -40)]:
    add("construction-cone", x, z, 0)

usados = sorted(set(p[0] for p in pecas))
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

-- largura original de cada modelo (eixo X, em blocos Kenney) para acertar o tamanho
local LARGURA = {''' % S)
for u in usados:
    L.append('\t["%s"] = %s,' % (u, largura(u)))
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
			moldes[nome] = m
		else
			table.insert(faltando, nome)
		end
	end
	if #faltando > 0 then
		warn("[Cidade] Modelos que faltam no KitCidade (essas peças ficam de fora): " .. table.concat(faltando, ", "))
	end

	local colocadas = 0
	for i, p in PECAS do
		local molde = moldes[p[1]]
		if molde then
			local m = molde:Clone()
			-- encosta a base no chão (y = 0) e gira em volta do centro
			local cf, tamanho = m:GetBoundingBox()
			local pivo = m:GetPivot()
			local base = cf.Position - Vector3.new(0, tamanho.Y / 2, 0)
			local deslocamento = pivo.Position - base
			local giro = p[4] + (if ehPredio(p[1]) then FRENTE else 0)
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
	print(("[Cidade] Cidade montada: %d peças."):format(colocadas))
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
ML.append('\t-- prédios do jogo { xmin, xmax, zmin, zmax }')
ML.append('\tareasJogo = {')
for a in AREAS_JOGO:
    ML.append('\t\t{ %s, %s, %s, %s },' % a)
ML.append('\t},')
ML.append('}')
open(MAPA, 'w', encoding='utf-8').write("\n".join(ML) + "\n")
print("mapa:", len(predios_mapa), "predios ->", os.path.abspath(MAPA))
