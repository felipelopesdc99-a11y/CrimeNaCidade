--[[
	LOJAS DE VISUAL (Config.LojasVisual, pedido do Felipe 07/12/2026): loja de roupas, estúdio de tatuagem e loja de
	joias/acessórios. Todas são ZONA SEGURA (Config.ZonasSeguras) e aparecem no mapa (Config.Mapa.lugares).
	- O prédio é uma fachada da Avenida Principal com o térreo aberto (ServerStorage/Fachadas.lua, modelo com o nome
	  `modelo` e os atributos Largura/Profundidade/Altura). Depois que a cidade é montada, este módulo tira o modelo
	  da pasta da cidade (vai para o Workspace: zona segura e mapa acham pelo nome) e põe os móveis, as luzes e o
	  balcão `balcao` com o "E"; o vendedor (Config.NPCs, `depois = true`) fica atrás do balcão.
	- Falou com o vendedor → o cliente abre o menu de visual no modo "loja" (Menu.lua, remote "LojaVisual") →
	  Visual "comprar" pergunta aqui se pode (falou há pouco e está perto) e cobra do banco.
	Coordenadas locais (pivô do modelo): x = largura, +Z = rua, a vitrine fica em z = 0 e o fundo em z = -Profundidade;
	o piso fica com o topo em y = 0,5 (mesma altura da calçada).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Visual = require(ServerScriptService.Sistemas.Visual)
local NPCs = require(ServerScriptService.Sistemas.NPCs)

local LV = Config.LojasVisual
local LojasVisual = {}

local liberado = {} -- [Player] = { [lojaId] = os.clock() da última conversa com o vendedor }
local balcoes = {} -- [lojaId] = BasePart

local PISO = 0.5 -- topo do piso
local SEM_COLISAO = { CanCollide = false, CanQuery = false, CanTouch = false }

------------------------------------------------------------------------ peças
local function peca(m: Instance, base: CFrame, nome: string, tam: Vector3, pos: Vector3, cor: Color3, material: Enum.Material?, props: { [string]: any }?): BasePart
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = tam
	p.CFrame = base * CFrame.new(pos)
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	if props then
		for k, v in props do
			if k == "giro" then
				p.CFrame = base * CFrame.new(pos) * v
			elseif k == "forma" then
				p.Shape = v
			else
				(p :: any)[k] = v
			end
		end
	end
	p.Parent = m
	return p
end

local function textoEm(p: BasePart, face: Enum.NormalId, texto: string, cor: Color3, fonte: Enum.Font?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = fonte or Enum.Font.GothamBlack
	t.TextColor3 = cor
	t.Parent = sg
	return t
end

local function luz(p: BasePart, cor: Color3, brilho: number, alcance: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Brightness = brilho
	l.Range = alcance
	l.Shadows = false
	l.Parent = p
end

-- forro das paredes de dentro (as paredes de fora são de tijolo) + luminárias no teto
local function interior(m: Model, base: CFrame, W: number, D: number, H: number, corParede: Color3, corLuz: Color3)
	local x = W / 2 - 1
	local alto = H - 0.8 - PISO
	for _, lado in { -1, 1 } do
		peca(m, base, "Forro", Vector3.new(0.2, alto, D - 1.4), Vector3.new(lado * (x - 0.1), PISO + alto / 2, -D / 2 - 0.2), corParede)
	end
	peca(m, base, "Forro", Vector3.new(W - 2, alto, 0.2), Vector3.new(0, PISO + alto / 2, -D + 1.1), corParede)
	for i = 1, 3 do
		local z = -D * i / 4
		local l = peca(m, base, "Luminaria", Vector3.new(W * 0.45, 0.2, 1.2), Vector3.new(0, H - 0.9, z), corLuz, Enum.Material.Neon, SEM_COLISAO)
		luz(l, corLuz, 1.1, 18)
	end
end

------------------------------------------------------------------------ móveis de cada loja
local function balcao(m: Model, base: CFrame, D: number, cor: Color3, detalhe: Color3, nome: string): BasePart
	local z = -D + 6.5
	local b = peca(m, base, nome, Vector3.new(9, 3.6, 2.4), Vector3.new(0, PISO + 1.8, z), cor, Enum.Material.Wood)
	peca(m, base, "TampoBalcao", Vector3.new(9.4, 0.25, 2.8), Vector3.new(0, PISO + 3.72, z), detalhe, Enum.Material.Marble)
	peca(m, base, "Caixa", Vector3.new(1.4, 1, 1), Vector3.new(2.6, PISO + 4.35, z), Color3.fromRGB(30, 30, 34), nil, SEM_COLISAO)
	return b
end

local CORES_ROUPA = {
	Color3.fromRGB(30, 30, 34), Color3.fromRGB(240, 240, 240), Color3.fromRGB(190, 40, 45), Color3.fromRGB(40, 80, 160),
	Color3.fromRGB(90, 120, 70), Color3.fromRGB(150, 150, 155), Color3.fromRGB(230, 170, 40), Color3.fromRGB(120, 70, 50),
}

-- arara com cabides e roupas penduradas, ao longo do eixo Z
local function arara(m: Model, base: CFrame, x: number, z0: number, z1: number, semente: number)
	local metal = Color3.fromRGB(200, 200, 205)
	local comp = math.abs(z1 - z0)
	local zc = (z0 + z1) / 2
	peca(m, base, "Arara", Vector3.new(0.25, 0.25, comp), Vector3.new(x, PISO + 6, zc), metal, Enum.Material.Metal, SEM_COLISAO)
	for _, z in { z0, z1 } do
		peca(m, base, "AraraPe", Vector3.new(0.25, 6, 0.25), Vector3.new(x, PISO + 3, z), metal, Enum.Material.Metal)
	end
	local n = math.floor(comp / 0.9)
	for i = 1, n do
		local z = math.min(z0, z1) + (i - 0.5) * comp / n
		local cor = CORES_ROUPA[1 + (i * 7 + semente) % #CORES_ROUPA]
		peca(m, base, "Roupa", Vector3.new(2.2, 3, 0.18), Vector3.new(x, PISO + 4.3, z), cor, Enum.Material.Fabric,
			{ CanCollide = false, CanQuery = false, CanTouch = false, giro = CFrame.Angles(0, math.rad(90), 0) })
	end
end

-- manequim simples (pedestal, pernas, tronco, cabeça) vestido com duas cores
local function manequim(m: Model, base: CFrame, x: number, z: number, corCima: Color3, corBaixo: Color3)
	local pele = Color3.fromRGB(235, 232, 226)
	peca(m, base, "Manequim", Vector3.new(2.4, 0.3, 2.4), Vector3.new(x, PISO + 0.15, z), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
	for _, lado in { -0.45, 0.45 } do
		peca(m, base, "Manequim", Vector3.new(0.8, 2.6, 0.8), Vector3.new(x + lado, PISO + 1.6, z), corBaixo, Enum.Material.Fabric)
	end
	peca(m, base, "Manequim", Vector3.new(2, 2.4, 1), Vector3.new(x, PISO + 4.1, z), corCima, Enum.Material.Fabric)
	for _, lado in { -1.3, 1.3 } do
		peca(m, base, "Manequim", Vector3.new(0.6, 2.2, 0.6), Vector3.new(x + lado, PISO + 4, z), corCima, Enum.Material.Fabric)
	end
	peca(m, base, "Manequim", Vector3.new(1.1, 1.1, 1.1), Vector3.new(x, PISO + 5.9, z), pele, nil, { forma = Enum.PartType.Ball })
end

local function mobiliarRoupas(m: Model, base: CFrame, W: number, D: number, H: number, loja): BasePart
	local x = W / 2 - 1
	local piso = m:FindFirstChild("Piso") :: BasePart?
	if piso then
		piso.Color = Color3.fromRGB(150, 110, 75)
		piso.Material = Enum.Material.WoodPlanks
	end
	interior(m, base, W, D, H, Color3.fromRGB(242, 240, 234), Color3.fromRGB(255, 244, 225))
	arara(m, base, -x + 1.6, -3.5, -12, 1)
	arara(m, base, x - 1.6, -3.5, -12, 4)
	manequim(m, base, -4.5, -3, Color3.fromRGB(30, 30, 34), Color3.fromRGB(40, 70, 130))
	manequim(m, base, 4.5, -3, Color3.fromRGB(190, 40, 45), Color3.fromRGB(30, 30, 34))
	-- espelho e provador no fundo
	peca(m, base, "Espelho", Vector3.new(4, 8, 0.2), Vector3.new(-x + 3, PISO + 4.6, -D + 1.3), Color3.fromRGB(200, 220, 230), Enum.Material.Glass,
		{ Reflectance = 0.5, Transparency = 0.1, CanCollide = false })
	for i, cx in { x - 2.2, x - 5.6 } do
		peca(m, base, "Provador", Vector3.new(0.3, 8.5, 4), Vector3.new(cx - 1.65, PISO + 4.25, -D + 3.2), Color3.fromRGB(60, 60, 64))
		peca(m, base, "Cortina", Vector3.new(3.1, 8, 0.15), Vector3.new(cx, PISO + 4.2, -D + 5.1), if i == 1 then loja.cor else Color3.fromRGB(150, 40, 60), Enum.Material.Fabric,
			{ CanCollide = false, Transparency = 0.05 })
	end
	-- prateleira com roupas dobradas atrás do balcão
	peca(m, base, "Prateleira", Vector3.new(7, 0.3, 1.4), Vector3.new(0, PISO + 5, -D + 1.9), Color3.fromRGB(110, 80, 55), Enum.Material.Wood, SEM_COLISAO)
	for i = 1, 5 do
		peca(m, base, "Dobrada", Vector3.new(1.1, 0.6, 1), Vector3.new(-3 + (i - 1) * 1.5, PISO + 5.45, -D + 1.9), CORES_ROUPA[i], Enum.Material.Fabric, SEM_COLISAO)
	end
	return balcao(m, base, D, Color3.fromRGB(240, 240, 238), Color3.fromRGB(40, 40, 44), loja.balcao)
end

local FLASH = { "🐉", "💀", "🌹", "⚡", "🦅", "🐍", "⚓", "❤", "⭐", "🔥", "👑", "🗡" }

local function mobiliarTatuagem(m: Model, base: CFrame, W: number, D: number, H: number, loja): BasePart
	local x = W / 2 - 1
	local piso = m:FindFirstChild("Piso") :: BasePart?
	if piso then
		piso.Color = Color3.fromRGB(28, 28, 32)
		piso.Material = Enum.Material.Slate
	end
	interior(m, base, W, D, H, Color3.fromRGB(72, 64, 80), Color3.fromRGB(255, 235, 245))
	-- tapete xadrez no meio
	for i = 0, 5 do
		for j = 0, 3 do
			local branco = (i + j) % 2 == 0
			peca(m, base, "Xadrez", Vector3.new(2, 0.05, 2), Vector3.new(-5 + i * 2, PISO + 0.03, -4 - j * 2),
				if branco then Color3.fromRGB(230, 230, 230) else Color3.fromRGB(20, 20, 22), nil, SEM_COLISAO)
		end
	end
	-- 2 cadeiras de tatuagem reclinadas encostadas na parede esquerda, com carrinho e luminária
	local couro = Color3.fromRGB(20, 20, 22)
	for k, z in { -4.5, -10.5 } do
		local cx = -x + 3.2
		peca(m, base, "CadeiraTattoo", Vector3.new(1.6, 2, 1.6), Vector3.new(cx, PISO + 1, z), Color3.fromRGB(150, 150, 155), Enum.Material.Metal)
		peca(m, base, "CadeiraTattoo", Vector3.new(2.6, 0.7, 3.4), Vector3.new(cx, PISO + 2.35, z), couro, Enum.Material.Leather)
		peca(m, base, "CadeiraTattoo", Vector3.new(2.6, 0.7, 3.2), Vector3.new(cx, PISO + 3.4, z + 2.9), couro, Enum.Material.Leather,
			{ giro = CFrame.Angles(math.rad(35), 0, 0) })
		peca(m, base, "CadeiraTattoo", Vector3.new(2.4, 0.6, 2.4), Vector3.new(cx, PISO + 1.8, z - 2.6), couro, Enum.Material.Leather,
			{ giro = CFrame.Angles(math.rad(-25), 0, 0) })
		-- carrinho com a máquina
		peca(m, base, "Carrinho", Vector3.new(1.6, 3.2, 1.6), Vector3.new(cx + 2.6, PISO + 1.6, z + 1.5), Color3.fromRGB(180, 180, 185), Enum.Material.Metal)
		peca(m, base, "Maquina", Vector3.new(0.3, 0.3, 0.9), Vector3.new(cx + 2.6, PISO + 3.35, z + 1.3), Color3.fromRGB(200, 40, 120), Enum.Material.Metal, SEM_COLISAO)
		for c = 0, 2 do
			peca(m, base, "Tinta", Vector3.new(0.25, 0.35, 0.25), Vector3.new(cx + 2.2 + c * 0.35, PISO + 3.38, z + 1.9),
				({ Color3.fromRGB(20, 20, 20), Color3.fromRGB(200, 30, 40), Color3.fromRGB(30, 90, 200) })[c + 1], nil, SEM_COLISAO)
		end
		local lamp = peca(m, base, "Luminaria", Vector3.new(1.2, 0.4, 1.2), Vector3.new(cx + 1.2, PISO + 7.5, z + 1.6), Color3.fromRGB(255, 255, 240), Enum.Material.Neon, SEM_COLISAO)
		luz(lamp, Color3.fromRGB(255, 250, 240), 1, 10)
		peca(m, base, "Haste", Vector3.new(0.15, 7, 0.15), Vector3.new(cx + 2.6, PISO + 3.6, z + 0.6), Color3.fromRGB(150, 150, 155), Enum.Material.Metal, SEM_COLISAO)
		-- quadros de "flash" (desenhos de tatuagem) na parede de cima da cadeira
		for q = 0, 1 do
			local quadro = peca(m, base, "Flash", Vector3.new(0.15, 2.6, 2.6), Vector3.new(-x + 0.3, PISO + 7.2, z - 1.4 + q * 2.9), Color3.fromRGB(240, 230, 205))
			textoEm(quadro, Enum.NormalId.Right, FLASH[(k * 2 + q) % #FLASH + 1], Color3.new(0, 0, 0), Enum.Font.GothamBold)
		end
	end
	-- parede direita: mural de flash e sofá de espera
	for q = 0, 3 do
		local quadro = peca(m, base, "Flash", Vector3.new(0.15, 2.4, 2.4), Vector3.new(x - 0.3, PISO + 6.8, -3.5 - q * 2.9), Color3.fromRGB(240, 230, 205))
		textoEm(quadro, Enum.NormalId.Left, FLASH[(q + 5) % #FLASH + 1], Color3.new(0, 0, 0), Enum.Font.GothamBold)
	end
	peca(m, base, "Sofa", Vector3.new(2.6, 1.4, 7), Vector3.new(x - 1.6, PISO + 0.7, -7.5), Color3.fromRGB(120, 25, 40), Enum.Material.Leather)
	peca(m, base, "Sofa", Vector3.new(0.8, 2.4, 7), Vector3.new(x - 0.6, PISO + 2.2, -7.5), Color3.fromRGB(120, 25, 40), Enum.Material.Leather)
	-- letreiro neon no fundo
	local neon = peca(m, base, "NeonTattoo", Vector3.new(8, 2, 0.2), Vector3.new(0, PISO + 8.6, -D + 1.3), Color3.fromRGB(20, 10, 20), nil, SEM_COLISAO)
	textoEm(neon, Enum.NormalId.Back, "TATTOO", loja.cor, Enum.Font.Arcade)
	luz(neon, loja.cor, 1.5, 14)
	return balcao(m, base, D, Color3.fromRGB(30, 26, 32), Color3.fromRGB(70, 70, 76), loja.balcao)
end

local function mobiliarJoias(m: Model, base: CFrame, W: number, D: number, H: number, loja): BasePart
	local x = W / 2 - 1
	local ouro = Color3.fromRGB(220, 175, 60)
	local piso = m:FindFirstChild("Piso") :: BasePart?
	if piso then
		piso.Color = Color3.fromRGB(232, 228, 220) -- mármore claro (escuro, a loja ficava preta)
		piso.Material = Enum.Material.Marble
		piso.Reflectance = 0.08
	end
	interior(m, base, W, D, H, Color3.fromRGB(236, 226, 206), Color3.fromRGB(255, 240, 210))
	-- faixa dourada nas paredes
	for _, lado in { -1, 1 } do
		peca(m, base, "Friso", Vector3.new(0.1, 0.3, D - 2), Vector3.new(lado * (x - 0.25), PISO + 8, -D / 2 - 0.2), ouro, Enum.Material.Foil, SEM_COLISAO)
	end
	-- vitrines dos dois lados (base de madeira escura, tampo de vidro, joias dentro)
	local cores = { ouro, Color3.fromRGB(215, 215, 225), Color3.fromRGB(140, 220, 255) }
	for _, lado in { -1, 1 } do
		for v = 0, 1 do
			local cx, cz = lado * (x - 1.8), -4 - v * 5.5
			peca(m, base, "Vitrine", Vector3.new(2.6, 3, 4.6), Vector3.new(cx, PISO + 1.5, cz), Color3.fromRGB(45, 30, 22), Enum.Material.Wood)
			peca(m, base, "VitrineFriso", Vector3.new(2.7, 0.15, 4.7), Vector3.new(cx, PISO + 3.05, cz), ouro, Enum.Material.Foil)
			peca(m, base, "VitrineVidro", Vector3.new(2.6, 1.4, 4.6), Vector3.new(cx, PISO + 3.8, cz), Color3.fromRGB(220, 235, 240), Enum.Material.Glass,
				{ Transparency = 0.75, Reflectance = 0.15 })
			for j = 0, 3 do
				local cor = cores[(j + v) % #cores + 1]
				local material = if cor == cores[3] then Enum.Material.Neon else Enum.Material.Foil
				peca(m, base, "Joia", Vector3.new(0.5, 0.3, 0.5), Vector3.new(cx, PISO + 3.3, cz - 1.6 + j * 1.05), cor, material,
					{ CanCollide = false, CanQuery = false, CanTouch = false, forma = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)) })
			end
			local spot = peca(m, base, "Spot", Vector3.new(0.6, 0.3, 0.6), Vector3.new(cx, H - 1, cz), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, SEM_COLISAO)
			luz(spot, Color3.fromRGB(255, 245, 220), 0.9, 9)
		end
	end
	-- busto com corrente atrás do balcão e espelho dourado
	peca(m, base, "Busto", Vector3.new(1.4, 2.4, 0.9), Vector3.new(-3.2, PISO + 5.2, -D + 2), Color3.fromRGB(20, 20, 22), Enum.Material.Fabric, SEM_COLISAO)
	peca(m, base, "BustoBase", Vector3.new(2, 4, 1.4), Vector3.new(-3.2, PISO + 2, -D + 2), Color3.fromRGB(45, 30, 22), Enum.Material.Wood)
	peca(m, base, "Corrente", Vector3.new(1.1, 0.2, 0.2), Vector3.new(-3.2, PISO + 5.6, -D + 2.5), ouro, Enum.Material.Foil, SEM_COLISAO)
	peca(m, base, "Espelho", Vector3.new(3.4, 5, 0.2), Vector3.new(3.2, PISO + 5, -D + 1.3), Color3.fromRGB(200, 215, 225), Enum.Material.Glass,
		{ Reflectance = 0.5, Transparency = 0.1, CanCollide = false })
	peca(m, base, "Moldura", Vector3.new(3.8, 5.4, 0.15), Vector3.new(3.2, PISO + 5, -D + 1.2), ouro, Enum.Material.Foil, SEM_COLISAO)
	local placa = peca(m, base, "PlacaJoias", Vector3.new(7, 1.4, 0.2), Vector3.new(0, PISO + 9.4, -D + 1.3), Color3.fromRGB(20, 18, 16), nil, SEM_COLISAO)
	textoEm(placa, Enum.NormalId.Back, "💎 OURO & PRATA 💎", ouro)
	local b = balcao(m, base, D, Color3.fromRGB(45, 30, 22), ouro, loja.balcao)
	b.Material = Enum.Material.Wood
	return b
end

local MOBILIAR = { roupas = mobiliarRoupas, tatuagem = mobiliarTatuagem, joias = mobiliarJoias }

-- árvores da calçada (e do quintal de trás) com a copa entrando na loja: a copa não tem colisão e aparecia lá dentro
local function tirarArvores(cidade: Instance, m: Model)
	local cf, tam = m:GetBoundingBox()
	local lo, hi = cf.Position - tam / 2, cf.Position + tam / 2
	for _, a in cidade:GetChildren() do
		if a:IsA("Model") and a.Name:sub(1, 6) == "arvore" then
			local acf, atam = a:GetBoundingBox()
			local alo, ahi = acf.Position - atam / 2, acf.Position + atam / 2
			if alo.X < hi.X - 0.5 and ahi.X > lo.X + 0.5 and alo.Z < hi.Z - 0.5 and ahi.Z > lo.Z + 0.5 then
				a:Destroy()
			end
		end
	end
end

------------------------------------------------------------------------ montar
local function montar(lojaId: string, loja)
	local cidade = workspace:FindFirstChild("CidadeGerada")
	local m = cidade and cidade:FindFirstChild(loja.modelo, true)
	if not m or not m:IsA("Model") then
		warn(("[LojasVisual] Fachada da loja '%s' não encontrada (Config.LojasVisual.lojas.%s.fachada)"):format(loja.modelo, lojaId))
		return
	end
	m.Parent = workspace -- zona segura e mapa acham o lugar pelo nome no Workspace
	tirarArvores(cidade, m)
	local base = m.WorldPivot
	local W, D, H = m:GetAttribute("Largura") or 22, m:GetAttribute("Profundidade") or 22, m:GetAttribute("Altura") or 13
	-- pivô no meio do térreo: o GPS e o ícone do mapa apontam para o meio da loja
	m.WorldPivot = base * CFrame.new(0, 0, -D / 2)
	local b = MOBILIAR[lojaId](m, base, W, D, H, loja)
	balcoes[lojaId] = b

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptLojaVisual"
	prompt.ActionText = "Ver itens"
	prompt.ObjectText = loja.titulo
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt:SetAttribute("Cor", loja.cor)
	prompt.Parent = b
	prompt.Triggered:Connect(function(player)
		liberado[player] = liberado[player] or {}
		liberado[player][lojaId] = os.clock()
		Remotes.LojaVisual:FireClient(player, lojaId)
	end)

	for _, info in Config.NPCs do
		if info.alvo == loja.balcao then
			task.spawn(NPCs.criarUm, info)
		end
	end
end

-- Visual "comprar" pergunta aqui se o jogador pode comprar agora naquela loja
local function pode(player: Player, lojaId: string): (boolean, string?)
	local quando = liberado[player] and liberado[player][lojaId]
	if not quando or os.clock() - quando > LV.tempoLiberado then
		return false, "Fale com o vendedor da loja"
	end
	local b = balcoes[lojaId]
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or not b or (raiz.Position - b.Position).Magnitude > LV.distancia then
		return false, "Você saiu da loja"
	end
	return true
end

function LojasVisual.iniciar()
	Visual.loja = {
		pode = pode,
		feito = function(player: Player, lojaId: string)
			-- continua liberado: dá para comprar mais coisas sem falar de novo (até sair ou o tempo acabar)
		end,
	}
	Players.PlayerRemoving:Connect(function(player)
		liberado[player] = nil
	end)
	task.spawn(function()
		-- espera a cidade (as fachadas) ficar pronta
		local inicio = os.clock()
		while not workspace:GetAttribute("CidadeMontada") and os.clock() - inicio < 180 do
			task.wait(1)
		end
		local n = 0
		for lojaId, loja in LV.lojas do
			local ok, erro = pcall(montar, lojaId, loja)
			if not ok then
				warn("[LojasVisual] erro ao montar " .. lojaId .. ": " .. tostring(erro))
			elseif balcoes[lojaId] then
				n += 1
			end
		end
		print(("[LojasVisual] %d lojas prontas (roupas, tatuagem, joias)."):format(n))
	end)
end

return LojasVisual
