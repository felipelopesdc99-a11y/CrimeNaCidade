--[[
	PESQUEIRO / LAGO (Config.Pesqueiro) — montado por código quando o servidor liga, no canto sudoeste da cidade
	(a área fica livre em ferramentas/gerar_cidade.py; vai além da última rua, até a beira do chão).
	Pedido do Felipe (03/12/2026): lago grande com cadeiras de praia, todo seguro (sem PvP), para relaxar e
	ganhar um dinheiro pescando.
	- O chão do mapa (workspace.Chao, uma peça só) ganha um BURACO e o lago é feito com o Terreno da Roblox:
	  água de verdade (com onda e reflexo), fundo de lama, areia em volta e grama até a borda do buraco.
	- Píeres de madeira entrando na água (é deles que se pesca melhor), cadeiras de praia com guarda-sol,
	  palmeiras (ServerStorage > ArvoresReais, uso "praia"), postes e placa.
	- Peixaria (BalcaoPeixaria, NPC Seu Bené) vende os peixes; o ExpositorVaras vende a vara de pescar.
	- Peça invisível "Area" cobre tudo: a zona segura (Config.ZonasSeguras) usa a caixa do modelo.
	Chame antes de Pesca.iniciar() e de NPCs.iniciar().
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Config)

local Pesqueiro = {}

local MADEIRA = Color3.fromRGB(124, 88, 56)
local MADEIRA_ESCURA = Color3.fromRGB(86, 60, 40)
local ALTURA_PIER = 1.4 -- topo da madeira do píer (a água vai até y = 0)

local function bloco(pai: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.WoodPlanks
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = pai
	return p
end

local function cilindro(pai: Instance, nome: string, diametro: number, altura: number, pos: Vector3, cor: Color3, material: Enum.Material?, props)
	local p = bloco(pai, nome, Vector3.new(altura, diametro, diametro), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- texto nas faces da placa
local function escrever(placa: BasePart, texto: string, faces)
	for _, face in faces or { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = placa
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = texto
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.4
		label.Parent = gui
		-- margem: o texto não encosta na beira da placa (os postes ficavam por cima das letras)
		local margem = Instance.new("UIPadding")
		margem.PaddingLeft = UDim.new(0.06, 0)
		margem.PaddingRight = UDim.new(0.06, 0)
		margem.PaddingTop = UDim.new(0.12, 0)
		margem.PaddingBottom = UDim.new(0.12, 0)
		margem.Parent = label
	end
end

-- o lago é a união de vários círculos (Config.Pesqueiro.circulos: x, z relativos ao centro, raio)
local function circulos(): { { number } }
	local P = Config.Pesqueiro
	local t = {}
	for _, c in P.circulos do
		table.insert(t, { P.lago.X + c[1], P.lago.Z + c[2], c[3] })
	end
	return t
end

local function naAgua(x: number, z: number, folga: number): boolean
	for _, c in circulos() do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 <= (c[3] + folga) ^ 2 then
			return true
		end
	end
	return false
end

-- ponto na beira do lago, na direção "angulo" (graus, 0 = +X) a partir do centro, "folga" studs para fora da água
local function beira(angulo: number, folga: number): Vector3
	local P = Config.Pesqueiro
	local d = Vector3.new(math.cos(math.rad(angulo)), 0, math.sin(math.rad(angulo)))
	local r = 0
	while r < 200 and naAgua(P.lago.X + d.X * r, P.lago.Z + d.Z * r, folga) do
		r += 1
	end
	return Vector3.new(P.lago.X, 0, P.lago.Z) + d * r
end

-- abre um buraco retangular no chão (workspace.Chao) trocando a peça por 4 pedaços em volta
local function abrirBuraco(x0: number, x1: number, z0: number, z1: number)
	local chao = workspace:FindFirstChild("Chao")
	if not chao or not chao:IsA("BasePart") or chao:GetAttribute("Furado") then
		return
	end
	local c, s = chao.Position, chao.Size
	local cx0, cx1, cz0, cz1 = c.X - s.X / 2, c.X + s.X / 2, c.Z - s.Z / 2, c.Z + s.Z / 2
	local y = c.Y
	local function pedaco(nome: string, a: number, b: number, d: number, e: number)
		if b - a < 0.5 or e - d < 0.5 then
			return
		end
		local p = chao:Clone()
		p:ClearAllChildren()
		p.Name = nome
		p.Size = Vector3.new(b - a, s.Y, e - d)
		p.Position = Vector3.new((a + b) / 2, y, (d + e) / 2)
		p:SetAttribute("Furado", true)
		p.Parent = chao.Parent
	end
	pedaco("ChaoOeste", cx0, x0, cz0, cz1)
	pedaco("ChaoLeste", x1, cx1, cz0, cz1)
	pedaco("ChaoNorte", x0, x1, cz0, z0)
	pedaco("ChaoSul", x0, x1, z1, cz1)
	-- o maior pedaço continua se chamando "Chao" (se algum script procurar por ele)
	local leste = chao.Parent:FindFirstChild("ChaoLeste")
	chao:Destroy()
	if leste then
		leste.Name = "Chao"
	end
end

local function lago(modelo: Model)
	local P = Config.Pesqueiro
	local T = workspace.Terrain
	local B = P.buraco
	abrirBuraco(B[1], B[2], B[3], B[4])
	local chao = workspace:FindFirstChild("Chao")
	if chao and chao:IsA("BasePart") then
		T:SetMaterialColor(Enum.Material.Grass, chao.Color) -- a grama do terreno com a mesma cor do chão
	end
	-- água bonita: um pouco transparente (vê o fundo perto da beira), ondas pequenas, reflexo do céu
	T.WaterColor = P.agua.cor
	T.WaterTransparency = P.agua.transparencia
	T.WaterReflectance = P.agua.reflexo
	T.WaterWaveSize = P.agua.onda
	T.WaterWaveSpeed = P.agua.velocidade

	local largB, profB = B[2] - B[1], B[4] - B[3]
	local centroB = Vector3.new((B[1] + B[2]) / 2, 0, (B[3] + B[4]) / 2)
	-- O terreno trabalha em blocos de 4 studs: tudo aqui fica em múltiplos de 4 (a água vai até y = 0,
	-- rente à grama; o píer fica acima). Limpa o ar em cima (o tanque antigo ficava aqui).
	T:FillBlock(CFrame.new(centroB + Vector3.new(0, 12, 0)), Vector3.new(largB + 40, 24, profB + 40), Enum.Material.Air)
	-- um pouco de terreno por baixo do chão em volta do buraco (sem isso aparece uma fresta na borda)
	T:FillBlock(CFrame.new(centroB + Vector3.new(0, -8.25, 0)), Vector3.new(largB + 16, 15.5, profB + 16), Enum.Material.Grass)
	T:FillBlock(CFrame.new(centroB + Vector3.new(0, -8, 0)), Vector3.new(largB, 16, profB), Enum.Material.Grass)
	local circ = circulos()
	for _, c in circ do
		T:FillCylinder(CFrame.new(c[1], -4, c[2]), 8, c[3] + P.praia, Enum.Material.Sand) -- areia na beira (y -8 a 0)
	end
	for _, c in circ do
		T:FillCylinder(CFrame.new(c[1], -10, c[2]), 12, c[3] * 0.85, Enum.Material.Mud) -- fundo de lama (y -16 a -4)
	end
	-- água em degraus de 4: rasa na beira, funda no meio. Primeiro cava (Air), porque água não substitui
	-- terra no terreno da Roblox (ela só ocupa o espaço vazio).
	for _, material in { Enum.Material.Air, Enum.Material.Water } do
		for _, c in circ do
			T:FillCylinder(CFrame.new(c[1], -2, c[2]), 4, c[3], material)
			T:FillCylinder(CFrame.new(c[1], -6, c[2]), 4, c[3] * 0.8, material)
			T:FillCylinder(CFrame.new(c[1], -10, c[2]), 4, c[3] * 0.6, material)
		end
	end
	-- caixa invisível da área toda (a zona segura usa a caixa do modelo)
	local A = P.area
	bloco(modelo, "Area", Vector3.new(A[2] - A[1], 1, A[4] - A[3]), CFrame.new((A[1] + A[2]) / 2, 0.5, (A[3] + A[4]) / 2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic,
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
end

-- píer de madeira saindo de "inicio" (na terra) até "fim" (na água)
local function pier(modelo: Model, nome: string, inicio: Vector3, fim: Vector3, largura: number)
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = modelo
	local meio = (inicio + fim) / 2
	local comp = (fim - inicio).Magnitude
	local cf = CFrame.lookAt(Vector3.new(meio.X, ALTURA_PIER - 0.3, meio.Z), Vector3.new(fim.X, ALTURA_PIER - 0.3, fim.Z))
	bloco(m, "Deck", Vector3.new(largura, 0.6, comp), cf, MADEIRA)
	-- vigas embaixo e estacas até o fundo
	for _, s in { -1, 1 } do
		bloco(m, "Viga", Vector3.new(0.5, 0.8, comp), cf * CFrame.new(s * (largura / 2 - 0.4), -0.7, 0), MADEIRA_ESCURA)
	end
	local n = math.floor(comp / 7)
	for i = 0, n do
		local z = -comp / 2 + i * comp / math.max(n, 1)
		for _, s in { -1, 1 } do
			local pos = (cf * CFrame.new(s * (largura / 2 - 0.4), 0, z)).Position
			cilindro(m, "Estaca", 0.8, 12, Vector3.new(pos.X, ALTURA_PIER - 6.4, pos.Z), MADEIRA_ESCURA, Enum.Material.Wood)
			if i == n then
				cilindro(m, "Poste", 0.7, 2.4, Vector3.new(pos.X, ALTURA_PIER + 1.2, pos.Z), MADEIRA_ESCURA, Enum.Material.Wood)
			end
		end
	end
	-- degrau na terra (o píer fica um pouco acima do chão)
	local degrau = CFrame.lookAt(Vector3.new(inicio.X, 0.5, inicio.Z), Vector3.new(fim.X, 0.5, fim.Z)) * CFrame.new(0, 0, 1.5)
	local rampa = Instance.new("WedgePart")
	rampa.Name = "Rampa"
	rampa.Anchored = true
	rampa.Size = Vector3.new(largura, ALTURA_PIER, 3)
	rampa.CFrame = degrau * CFrame.new(0, ALTURA_PIER / 2 - 0.5, -3) * CFrame.Angles(0, math.rad(180), 0)
	rampa.Color = MADEIRA
	rampa.Material = Enum.Material.WoodPlanks
	rampa.Parent = m
	-- lampião na ponta
	local ponta = (cf * CFrame.new(largura / 2 - 0.4, 0, -comp / 2 + 0.4)).Position
	cilindro(m, "PosteLuz", 0.4, 7, Vector3.new(ponta.X, ALTURA_PIER + 3.5, ponta.Z), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	local lampada = bloco(m, "Lampada", Vector3.new(1, 1.2, 1), CFrame.new(ponta.X, ALTURA_PIER + 7.4, ponta.Z), Color3.fromRGB(255, 226, 170), Enum.Material.Neon)
	local luz = Instance.new("PointLight")
	luz.Range = 20
	luz.Brightness = 1
	luz.Color = Color3.fromRGB(255, 225, 170)
	luz.Parent = lampada
end

local CORES_TECIDO = {
	Color3.fromRGB(230, 80, 70), Color3.fromRGB(60, 150, 220), Color3.fromRGB(250, 200, 60),
	Color3.fromRGB(70, 180, 120), Color3.fromRGB(240, 130, 190), Color3.fromRGB(250, 250, 245),
}

-- cadeira de praia (espreguiçadeira) de sentar; "cf" no chão, olhando para o -Z (para o lago)
local function cadeira(pai: Instance, cf: CFrame, cor: Color3)
	local m = Instance.new("Model")
	m.Name = "CadeiraDePraia"
	m.Parent = pai
	local branco = Color3.fromRGB(235, 235, 230)
	for _, s in { -1, 1 } do
		bloco(m, "Perna", Vector3.new(0.25, 1.2, 0.25), cf * CFrame.new(s * 1.1, 0.6, -1.6), branco, Enum.Material.Metal)
		bloco(m, "Perna", Vector3.new(0.25, 1.2, 0.25), cf * CFrame.new(s * 1.1, 0.6, 1.2), branco, Enum.Material.Metal)
	end
	local assento = Instance.new("Seat")
	assento.Name = "Assento"
	assento.Anchored = true
	assento.Size = Vector3.new(2.4, 0.3, 3.4)
	assento.CFrame = cf * CFrame.new(0, 1.3, -0.4)
	assento.Color = cor
	assento.Material = Enum.Material.Fabric
	assento.TopSurface = Enum.SurfaceType.Smooth
	assento.Parent = m
	-- encosto reclinado
	bloco(m, "Encosto", Vector3.new(2.4, 3.0, 0.3), cf * CFrame.new(0, 2.4, 1.6) * CFrame.Angles(math.rad(-35), 0, 0), cor, Enum.Material.Fabric)
	bloco(m, "Moldura", Vector3.new(2.6, 0.2, 3.6), cf * CFrame.new(0, 1.12, -0.4), branco, Enum.Material.Metal)
end

local function guardaSol(pai: Instance, pos: Vector3, cor: Color3)
	local m = Instance.new("Model")
	m.Name = "GuardaSol"
	m.Parent = pai
	cilindro(m, "Haste", 0.3, 8.5, pos + Vector3.new(0, 4.25, 0), Color3.fromRGB(240, 240, 235), Enum.Material.Metal)
	-- lona em gomos: 8 cunhas inclinadas formando um "chapéu"
	for k = 0, 7 do
		local a = math.rad(k * 45)
		local cor2 = if k % 2 == 0 then cor else Color3.fromRGB(250, 250, 245)
		local w = Instance.new("WedgePart")
		w.Name = "Lona"
		w.Anchored = true
		w.Size = Vector3.new(3.4, 0.9, 4.2)
		w.CFrame = CFrame.new(pos + Vector3.new(0, 8.4, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -2.1) * CFrame.Angles(math.rad(-6), 0, 0)
		w.Color = cor2
		w.Material = Enum.Material.Fabric
		w.CanCollide = false
		w.Parent = m
	end
end

local function peixaria(modelo: Model, base: CFrame)
	-- casinha de madeira; a frente (aberta) fica para o -Z do "base"
	local casa = Instance.new("Model")
	casa.Name = "Peixaria"
	casa.Parent = modelo
	local L, P, A = 22, 16, 11
	local function b(nome, tam, off, cor, mat, props)
		return bloco(casa, nome, tam, base * CFrame.new(off), cor, mat, props)
	end
	b("Piso", Vector3.new(L, 0.4, P), Vector3.new(0, 0.2, 0), Color3.fromRGB(160, 160, 155), Enum.Material.Concrete)
	b("ParedeFundo", Vector3.new(L, A, 1), Vector3.new(0, A / 2, P / 2), MADEIRA)
	b("ParedeEsq", Vector3.new(1, A, P), Vector3.new(-L / 2, A / 2, 0), MADEIRA)
	b("ParedeDir", Vector3.new(1, A, P), Vector3.new(L / 2, A / 2, 0), MADEIRA)
	b("Teto", Vector3.new(L + 3, 1, P + 3), Vector3.new(0, A + 0.5, 0), Color3.fromRGB(150, 50, 40), Enum.Material.Slate)
	b("Fachada", Vector3.new(L, 2, 0.4), Vector3.new(0, A - 1, -P / 2), MADEIRA_ESCURA)
	b("BalcaoPeixaria", Vector3.new(12, 3.6, 3), Vector3.new(0, 1.8, P / 2 - 5), Color3.fromRGB(210, 210, 215), Enum.Material.Marble)
	local placa = b("PlacaPeixaria", Vector3.new(14, 2.6, 0.2), Vector3.new(0, A - 1, -P / 2 - 0.35), Color3.fromRGB(30, 60, 110), Enum.Material.SmoothPlastic)
	escrever(placa, "🐟 PEIXARIA DO SEU BENÉ", { Enum.NormalId.Front })
	-- isopores com gelo e o expositor das varas (onde se compra a vara)
	for _, s in { -1, 1 } do
		b("Isopor", Vector3.new(3, 1.8, 2.4), Vector3.new(s * 8, 0.9, P / 2 - 2), Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic)
	end
	local expo = b("ExpositorVaras", Vector3.new(4, 7, 1), Vector3.new(-L / 2 + 3, 3.5, -1), MADEIRA_ESCURA)
	for i = -1, 1 do
		bloco(casa, "VaraExposta", Vector3.new(0.18, 6.4, 0.18), expo.CFrame * CFrame.new(i * 1.2, 0.2, -0.6) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal, { CanCollide = false })
	end
end

-- placa com texto numa face (Front = -Z da peça)
local function letreiro(pai: Instance, nome: string, tamanho: Vector3, cf: CFrame, texto: string, cor: Color3)
	local p = bloco(pai, nome, tamanho, cf, cor, Enum.Material.SmoothPlastic, { CanCollide = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = texto
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.Parent = gui
	local margem = Instance.new("UIPadding")
	margem.PaddingLeft = UDim.new(0.05, 0)
	margem.PaddingRight = UDim.new(0.05, 0)
	margem.PaddingTop = UDim.new(0.1, 0)
	margem.PaddingBottom = UDim.new(0.1, 0)
	margem.Parent = label
	return p
end

-- PEIXARIA DE VERDADE (pedido do Felipe, 04/12/2026: "escolhe algum modelo de pesqueiro... está um quadradão"):
-- loja de pesca da Creator Store (ServerStorage > PrediosNovos > Predio_Peixaria, frente = -Z, pivô no chão, sem as
-- letras em inglês e com a porta de vidro aberta). `base` = meio da frente, no chão; -Z do base aponta para a rua.
-- Medidas do molde (antes da escala): salão do meio x -24..24, frente dele em z -19; alas dos lados com portas
-- abertas (x ±44, frente em z -12): a de -X vira "VARAS" (onde fica o ExpositorVaras), a de +X vira "ISCAS".
local function peixariaModelo(modelo: Model, molde: Model, base: CFrame, escala: number)
	local casa = Instance.new("Model")
	casa.Name = "Peixaria"
	casa.Parent = modelo
	local visual = molde:Clone()
	visual.Name = "Visual"
	for _, d in visual:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	visual:ScaleTo(escala)
	local _, tam = visual:GetBoundingBox()
	visual:PivotTo(base * CFrame.new(0, -0.3, tam.Z / 2))
	visual.Parent = casa
	-- de molde para o lote: x igual, z conta da frente (molde z = -tam.Z/2 na frente)
	local frente = tam.Z / (2 * escala)
	local function em(xm, ym, zm)
		return base * CFrame.new(xm * escala, ym * escala - 0.3, (zm + frente) * escala)
	end
	local piso = 1.5 * escala - 0.3
	local function b(nome, tamanho, x, y, z, cor, mat, props)
		return bloco(casa, nome, tamanho, base * CFrame.new(x, y, z), cor, mat, props)
	end
	-- letreiros em português no lugar das letras do molde
	letreiro(casa, "PlacaPeixaria", Vector3.new(15, 4.2, 0.3), em(0, 22.8, -19.6), "🐟 PEIXARIA DO SEU BENÉ", Color3.fromRGB(30, 60, 110))
	letreiro(casa, "PlacaVaras", Vector3.new(8, 2.4, 0.3), em(-45, 18.2, -12.6), "🎣 VARAS", Color3.fromRGB(30, 90, 60))
	letreiro(casa, "PlacaIscas", Vector3.new(8, 2.4, 0.3), em(44.4, 18.9, -12.6), "ISCAS", Color3.fromRGB(150, 70, 30))
	-- balcão do Seu Bené no salão do meio (o NPC fica atrás) + isopores com gelo
	local zSalao = (frente - 19) * escala -- onde começa o salão do meio (atrás da porta)
	b("BalcaoPeixaria", Vector3.new(12, 3.6, 3), 0, piso + 1.8, zSalao + 9, Color3.fromRGB(210, 210, 215), Enum.Material.Marble)
	for _, s in { -1, 1 } do
		b("Isopor", Vector3.new(3, 1.8, 2.4), s * 8.5, piso + 0.9, zSalao + 9, Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic)
	end
	-- expositor das varas na ala "VARAS" (onde se compra a vara)
	local zAla = (frente - 12) * escala
	local expo = b("ExpositorVaras", Vector3.new(4, 7, 1), -45 * escala, piso + 3.5, zAla + 7, MADEIRA_ESCURA)
	for i = -1, 1 do
		bloco(casa, "VaraExposta", Vector3.new(0.18, 6.4, 0.18), expo.CFrame * CFrame.new(i * 1.2, 0.2, -0.6) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal, { CanCollide = false })
	end
	-- "Fachada" invisível na frente: o NPCs.lua usa ela para saber para onde fica a entrada (o Seu Bené fica
	-- atrás do balcão olhando para a porta; sem ela ele ia para o lado de fora do balcão)
	b("Fachada", Vector3.new(20, 8, 0.4), 0, 4, 0, MADEIRA, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	-- calçada da avenida até a porta do meio
	local ate = Config.Pesqueiro.peixaria.calcada or 28
	b("CaminhoPeixaria", Vector3.new(9, 0.3, ate), 0, 0.15, -ate / 2, Color3.fromRGB(175, 175, 170), Enum.Material.Concrete)
end

function Pesqueiro.iniciar()
	local P = Config.Pesqueiro
	local antigo = workspace:FindFirstChild("Pesqueiro")
	if antigo then
		antigo:Destroy()
	end
	local modelo = Instance.new("Model")
	modelo.Name = "Pesqueiro"

	lago(modelo)

	-- PÍERES (Config.Pesqueiro.piers: ângulo a partir do centro, comprimento para dentro da água)
	for i, p in P.piers do
		local terra = beira(p[1], 4)
		local dentro = (Vector3.new(P.lago.X, 0, P.lago.Z) - terra).Unit
		pier(modelo, "Pier" .. i, terra, terra + dentro * p[2], 5)
	end

	-- caminho de madeira da calçada até o primeiro píer + peixaria e placa na entrada
	local entrada = P.entrada
	local p1 = beira(P.piers[1][1], 4)
	local inicioCaminho = Vector3.new(entrada.X, 0, entrada.Z)
	local comp = (p1 - inicioCaminho).Magnitude
	bloco(modelo, "Caminho", Vector3.new(6, 0.5, comp), CFrame.lookAt((inicioCaminho + p1) / 2 + Vector3.new(0, 0.25, 0), p1 + Vector3.new(0, 0.25, 0)), MADEIRA)
	-- a frente da peixaria (-Z do base) aponta para a rua (+X)
	local molde = ServerStorage:FindFirstChild("PrediosNovos")
	molde = molde and molde:FindFirstChild("Predio_Peixaria")
	if molde and P.peixaria then
		local pos = P.peixaria.pos
		peixariaModelo(modelo, molde, CFrame.lookAt(pos, pos + Vector3.xAxis), P.peixaria.escala)
	else
		peixaria(modelo, CFrame.lookAt(Vector3.new(entrada.X - 20, 0, entrada.Z - 28), Vector3.new(entrada.X + 10, 0, entrada.Z - 28)))
	end
	local placa = bloco(modelo, "PlacaPesqueiro", Vector3.new(0.3, 3.2, 16), CFrame.new(entrada.X - 2, 8, entrada.Z + 12), Color3.fromRGB(30, 90, 60), Enum.Material.SmoothPlastic)
	escrever(placa, "🎣 PESQUEIRO · LAGO")
	-- postes FORA da placa (a placa vai de +4 a +20): antes ficavam por cima da primeira e da última letra
	for _, dz in { 3.55, 20.45 } do
		bloco(modelo, "PostePlaca", Vector3.new(0.6, 9.6, 0.6), CFrame.new(entrada.X - 2, 4.8, entrada.Z + dz), MADEIRA_ESCURA)
	end

	-- CADEIRAS DE PRAIA com guarda-sol, na areia, olhando para a água (de 2 em 2)
	local rng = Random.new(7)
	for _, ang in P.cadeiras do
		local pos = beira(ang, 5)
		local centro = Vector3.new(P.lago.X, 0, P.lago.Z)
		local paraFora = (pos - centro).Unit
		local lado = Vector3.new(-paraFora.Z, 0, paraFora.X)
		local cor = CORES_TECIDO[rng:NextInteger(1, #CORES_TECIDO)]
		for _, s in { -1.6, 1.6 } do
			local p = pos + lado * s
			cadeira(modelo, CFrame.lookAt(p, p - paraFora), cor)
		end
		guardaSol(modelo, pos + paraFora * 2.6, cor)
	end

	-- PALMEIRAS e árvores em volta (moldes realistas, se existirem) e postes na beira
	local Arvores = ServerStorage:FindFirstChild("Arvores") and require(ServerStorage.Arvores)
	for k = 0, 359, 24 do
		local pos = beira(k + 7, 12 + (k % 3) * 3)
		local A = P.area
		if pos.X > A[1] + 4 and pos.X < A[2] - 4 and pos.Z > A[3] + 4 and pos.Z < A[4] - 4 and Arvores then
			Arvores.colocarUso({ "praia" }, pos.X, pos.Z, modelo)
		end
	end
	for k = 0, 359, 40 do
		local pos = beira(k + 20, 9)
		local A = P.area
		if pos.X > A[1] + 2 and pos.X < A[2] - 2 and pos.Z > A[3] + 2 and pos.Z < A[4] - 2 then
			cilindro(modelo, "Poste", 0.5, 10, pos + Vector3.new(0, 5, 0), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
			local lampada = bloco(modelo, "Lampada", Vector3.new(1.3, 1.3, 1.3), CFrame.new(pos + Vector3.new(0, 10.5, 0)), Color3.fromRGB(255, 230, 170), Enum.Material.Neon)
			local luz = Instance.new("PointLight")
			luz.Range = 22
			luz.Brightness = 1
			luz.Color = Color3.fromRGB(255, 225, 170)
			luz.Parent = lampada
		end
	end

	modelo.Parent = workspace
	print(("[Pesqueiro] Lago montado em (%d, %d) com %d píeres e %d cadeiras de praia."):format(P.lago.X, P.lago.Z, #P.piers, #P.cadeiras * 2))
end

-- usado pela Pesca: a posição está dentro da área do pesqueiro?
function Pesqueiro.dentro(pos: Vector3): boolean
	local A = Config.Pesqueiro.area
	return pos.X >= A[1] and pos.X <= A[2] and pos.Z >= A[3] and pos.Z <= A[4]
end

return Pesqueiro
