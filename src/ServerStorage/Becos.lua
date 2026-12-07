--[[
	BECOS estilo EUA (pedido do Felipe, 07/12/2026: "alguns becos estreitos onde só passa 1 carro e moto
	conectando ruas igual nos EUA tem").

	Montados por código a partir das tabelas BECOS, GARAGENS e CERCAS que o ferramentas/gerar_cidade.py gera
	dentro do MontarCidade.lua (o beco também entra no MapaCidade.ruasBairro: aparece no mapa do celular e o
	RuasReais abre a guia da calçada onde ele encosta na rua grande).

	Beco = ruela de 12 studs de asfalto escuro com canaleta de concreto no meio, ligando duas ruas por trás das
	casas. Dos dois lados: cerca de madeira, alambrado ou muro de bloco (com pichação). Do lado das casas:
	latões de lixo, caçambas, caixas, pneus, poças e postes de madeira com fios (e uma luz amarela a cada 2).
	Onde sobra quintal do outro lado: fileira de garagens com portão de enrolar virado para o beco.
	Tudo fica encostado na beira: no meio sobram ~9 studs para passar 1 carro ou moto.

	BECOS:    { vertical (0/1), centro, de, ate, ladoCasas }  -- centro = x (vertical) ou z; de..ate no outro eixo
	GARAGENS: { x, z, giro, vagas }                            -- a frente (-Z local) olha para o beco
	CERCAS:   { x0, x1, z0, z1, tipo }                         -- 1 madeira, 2 alambrado, 3 muro
]]

local ServerStorage = game:GetService("ServerStorage")

local Becos = {}

local MEIA = 6 -- meia largura do asfalto (o mesmo MEIA_BECO do gerador)
local Y_ASF = 0.4
local MAT = Enum.Material

local ASFALTO = Color3.fromRGB(66, 66, 68)
local CONCRETO = Color3.fromRGB(150, 148, 142)
local MADEIRA = Color3.fromRGB(122, 94, 66)
local METAL = Color3.fromRGB(128, 132, 136)
local BLOCO = Color3.fromRGB(168, 164, 154)

local PICHACOES = { "WEST SIDE", "KINGS", "187", "NO PARKING", "CITY BOYZ", "EAST 13", "REIS", "LOCO", "VIVA LA CALLE", "GANG$TA" }
local CORES_PICHO = {
	Color3.fromRGB(20, 20, 22), Color3.fromRGB(200, 30, 40), Color3.fromRGB(40, 80, 190),
	Color3.fromRGB(240, 240, 240), Color3.fromRGB(40, 150, 70), Color3.fromRGB(240, 190, 30),
}

local function peca(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material?, colide: boolean?, classe: string?): BasePart
	local p = Instance.new((classe or "Part") :: any) :: BasePart
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or MAT.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if colide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = pai
	return p
end

local function cilindro(pai: Instance, base: Vector3, altura: number, diam: number, cor: Color3, mat: Enum.Material?, colide: boolean?): BasePart
	local p = peca(pai, Vector3.new(altura, diam, diam), CFrame.new(base + Vector3.new(0, altura / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		cor, mat, colide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function pichar(parte: BasePart, face: Enum.NormalId, sorte: Random)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 1
	g.MaxDistance = 160
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.8, 0.6)
	t.Position = UDim2.fromScale(0.1 + sorte:NextNumber(-0.08, 0.08), 0.15 + sorte:NextNumber(-0.1, 0.15))
	t.Rotation = sorte:NextNumber(-8, 8)
	t.Font = Enum.Font.PermanentMarker
	t.TextScaled = true
	t.Text = PICHACOES[sorte:NextInteger(1, #PICHACOES)]
	t.TextColor3 = CORES_PICHO[sorte:NextInteger(1, #CORES_PICHO)]
	t.Parent = g
	g.Parent = parte
end

------------------------------------------------------------------------ espaço do beco
-- t = ao longo do beco, s = de lado (a partir do centro)
local function ponto(b, t: number, s: number, y: number): Vector3
	if b[1] == 1 then
		return Vector3.new(b[2] + s, y, t)
	end
	return Vector3.new(t, y, b[2] + s)
end

local function tamanho(b, aoLongo: number, deLado: number, alto: number): Vector3
	if b[1] == 1 then
		return Vector3.new(deLado, alto, aoLongo)
	end
	return Vector3.new(aoLongo, alto, deLado)
end

-- giro para um objeto cuja frente (-Z local) olha para o MEIO do beco, estando no lado s
local function giroParaMeio(b, s: number): CFrame
	local dir = if b[1] == 1 then Vector3.new(-s, 0, 0) else Vector3.new(0, 0, -s)
	return CFrame.lookAt(Vector3.zero, dir)
end

------------------------------------------------------------------------ objetos do beco
local function latao(pai: Instance, pos: Vector3, sorte: Random)
	local cor = if sorte:NextNumber() < 0.5 then Color3.fromRGB(34, 36, 40) else Color3.fromRGB(46, 70, 52)
	local corpo = peca(pai, Vector3.new(2.2, 3.3, 2.2), CFrame.new(pos + Vector3.new(0, 1.65, 0)) * CFrame.Angles(0, math.rad(sorte:NextNumber(-20, 20)), 0),
		cor, MAT.Plastic)
	peca(pai, Vector3.new(2.5, 0.3, 2.5), corpo.CFrame * CFrame.new(0, 1.8, 0) * CFrame.Angles(math.rad(sorte:NextNumber(-6, 6)), 0, 0), cor, MAT.Plastic, false)
end

local function cacamba(pai: Instance, b, t: number, s: number, sorte: Random)
	local cores = { Color3.fromRGB(38, 86, 54), Color3.fromRGB(40, 60, 110), Color3.fromRGB(120, 40, 34) }
	local cor = cores[sorte:NextInteger(1, #cores)]
	local cf = CFrame.new(ponto(b, t, s * (MEIA - 1.9), 0)) * giroParaMeio(b, s)
	-- 6 de comprimento ao longo do beco (X local), 3,4 de fundo (Z local)
	local corpo = peca(pai, Vector3.new(6, 3.6, 3.4), cf * CFrame.new(0, 2.2, 0), cor, MAT.Metal)
	corpo.Name = "Cacamba"
	pichar(corpo, Enum.NormalId.Front, sorte)
	peca(pai, Vector3.new(6.2, 0.25, 3.6), cf * CFrame.new(0, 4.1, 0.2) * CFrame.Angles(math.rad(-6), 0, 0), Color3.fromRGB(30, 30, 32), MAT.Plastic, false)
	for _, x in { -2.5, 2.5 } do
		peca(pai, Vector3.new(0.5, 0.4, 0.5), cf * CFrame.new(x, 0.2, 0), Color3.fromRGB(20, 20, 20), MAT.Metal, false)
	end
	-- sacos de lixo ao lado
	for i = 1, sorte:NextInteger(1, 3) do
		local p = peca(pai, Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(3.6 + i * 1.1, 0.7, sorte:NextNumber(-0.6, 0.6)), Color3.fromRGB(26, 26, 28), MAT.Plastic, false)
		p.Shape = Enum.PartType.Ball
	end
end

local function caixas(pai: Instance, pos: Vector3, giro: CFrame, sorte: Random)
	local papelao = Color3.fromRGB(168, 132, 88)
	-- palete
	local base = CFrame.new(pos) * giro * CFrame.Angles(0, math.rad(sorte:NextNumber(-5, 5)), 0)
	peca(pai, Vector3.new(4, 0.5, 2.8), base * CFrame.new(0, 0.25, 0), Color3.fromRGB(150, 118, 80), MAT.WoodPlanks)
	for i = 1, sorte:NextInteger(2, 4) do
		local tam = Vector3.new(sorte:NextNumber(1.4, 2), sorte:NextNumber(1.2, 1.8), sorte:NextNumber(1.2, 1.7))
		local x, z = (i % 2 == 0) and 0.9 or -0.9, (i > 2) and 0.45 or -0.45
		peca(pai, tam, base * CFrame.new(x, 0.5 + tam.Y / 2, z) * CFrame.Angles(0, math.rad(sorte:NextNumber(-15, 15)), 0), papelao, MAT.Cardboard)
	end
end

local function pneus(pai: Instance, pos: Vector3, sorte: Random)
	for i = 0, sorte:NextInteger(1, 3) do
		local p = peca(pai, Vector3.new(0.9, 2.6, 2.6),
			CFrame.new(pos + Vector3.new(sorte:NextNumber(-0.2, 0.2), 0.45 + i * 0.9, sorte:NextNumber(-0.2, 0.2))) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(28, 28, 30), MAT.Rubber)
		p.Shape = Enum.PartType.Cylinder
	end
end

local function poca(pai: Instance, b, t: number, s: number, sorte: Random)
	local p = peca(pai, tamanho(b, sorte:NextNumber(3, 6), sorte:NextNumber(2, 3.5), 0.04),
		CFrame.new(ponto(b, t, s, Y_ASF + 0.03)), Color3.fromRGB(30, 33, 38), MAT.SmoothPlastic, false)
	p.Transparency = 0.2
	p.Reflectance = 0.12
end

------------------------------------------------------------------------ cercas
local function cerca(pai: Instance, c, sorte: Random)
	local x0, x1, z0, z1, tipo = c[1], c[2], c[3], c[4], c[5]
	local comp = math.max(x1 - x0, z1 - z0)
	if comp < 1 then
		return
	end
	local vertical = (z1 - z0) > (x1 - x0)
	local meio = Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local eixo = if vertical then Vector3.zAxis else Vector3.xAxis
	local function tam(aoLongo, alto, grosso)
		return if vertical then Vector3.new(grosso, alto, aoLongo) else Vector3.new(aoLongo, alto, grosso)
	end
	local m = Instance.new("Model")
	m.Name = if tipo == 1 then "CercaMadeira" elseif tipo == 2 then "Alambrado" else "Muro"
	if tipo == 1 then
		local H = 6.5
		local tabuas = peca(m, tam(comp, H, 0.4), CFrame.new(meio + Vector3.new(0, H / 2, 0)), MADEIRA:Lerp(Color3.fromRGB(90, 76, 60), sorte:NextNumber()), MAT.WoodPlanks)
		if sorte:NextNumber() < 0.3 then
			pichar(tabuas, if sorte:NextNumber() < 0.5 then Enum.NormalId.Front else Enum.NormalId.Back, sorte)
			pichar(tabuas, if vertical then Enum.NormalId.Left else Enum.NormalId.Front, sorte)
		end
		local n = math.max(1, math.floor(comp / 8))
		for i = 0, n do
			local p = meio + eixo * (-comp / 2 + comp * i / n)
			peca(m, Vector3.new(0.6, H + 0.4, 0.6), CFrame.new(p + Vector3.new(0, (H + 0.4) / 2, 0)), Color3.fromRGB(98, 76, 54), MAT.Wood)
		end
	elseif tipo == 2 then
		local H = 7
		local tela = peca(m, tam(comp, H - 0.3, 0.12), CFrame.new(meio + Vector3.new(0, (H - 0.3) / 2, 0)), Color3.fromRGB(150, 156, 160), MAT.DiamondPlate)
		tela.Transparency = 0.55
		-- tubo de cima
		peca(m, tam(comp, 0.25, 0.25), CFrame.new(meio + Vector3.new(0, H - 0.15, 0)), METAL, MAT.Metal, false)
		local n = math.max(1, math.floor(comp / 10))
		for i = 0, n do
			local p = meio + eixo * (-comp / 2 + comp * i / n)
			cilindro(m, p, H + 0.3, 0.35, METAL, MAT.Metal)
		end
	else
		local H = 6
		local corpo = peca(m, tam(comp, H, 0.9), CFrame.new(meio + Vector3.new(0, H / 2, 0)), BLOCO:Lerp(Color3.fromRGB(140, 136, 128), sorte:NextNumber()), MAT.Concrete)
		peca(m, tam(comp + 0.1, 0.35, 1.2), CFrame.new(meio + Vector3.new(0, H + 0.17, 0)), Color3.fromRGB(130, 128, 122), MAT.Concrete)
		if sorte:NextNumber() < 0.6 then
			pichar(corpo, if vertical then Enum.NormalId.Right else Enum.NormalId.Front, sorte)
			pichar(corpo, if vertical then Enum.NormalId.Left else Enum.NormalId.Back, sorte)
		end
	end
	m.Parent = pai
end

------------------------------------------------------------------------ garagens
local function garagem(pai: Instance, g, sorte: Random)
	local x, z, giro, vagas = g[1], g[2], g[3], g[4]
	local VAGA, FUNDO, H = 12, 22, 9
	local L = VAGA * vagas
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local m = Instance.new("Model")
	m.Name = "Garagens"
	local tijolo = sorte:NextNumber() < 0.5
	local corParede = if tijolo then Color3.fromRGB(146, 82, 64) else Color3.fromRGB(196, 190, 176)
	local matParede = if tijolo then MAT.Brick else MAT.Concrete
	-- piso, fundo, laterais, divisórias, laje
	peca(m, Vector3.new(L, 0.5, FUNDO), cf * CFrame.new(0, 0.25, 0), CONCRETO, MAT.Concrete)
	peca(m, Vector3.new(L, H, 0.8), cf * CFrame.new(0, H / 2, FUNDO / 2 - 0.4), corParede, matParede)
	for i = 0, vagas do
		local px = -L / 2 + i * VAGA
		peca(m, Vector3.new(0.8, H, FUNDO), cf * CFrame.new(math.clamp(px, -L / 2 + 0.4, L / 2 - 0.4), H / 2, 0), corParede, matParede)
	end
	peca(m, Vector3.new(L + 1.2, 0.8, FUNDO + 1.4), cf * CFrame.new(0, H + 0.4, 0.3) * CFrame.Angles(math.rad(-2), 0, 0), Color3.fromRGB(70, 70, 74), MAT.Slate)
	-- portões de enrolar (metal ondulado) com a viga em cima
	local cores = { Color3.fromRGB(196, 198, 196), Color3.fromRGB(150, 156, 160), Color3.fromRGB(120, 60, 50), Color3.fromRGB(60, 80, 110), Color3.fromRGB(200, 190, 160) }
	for i = 1, vagas do
		local px = -L / 2 + (i - 0.5) * VAGA
		local portao = peca(m, Vector3.new(VAGA - 1.4, H - 1.6, 0.3), cf * CFrame.new(px, (H - 1.6) / 2 + 0.5, -FUNDO / 2 + 0.3),
			cores[sorte:NextInteger(1, #cores)], MAT.Metal)
		portao.Name = "Portao"
		if sorte:NextNumber() < 0.35 then
			pichar(portao, Enum.NormalId.Front, sorte)
		end
		-- frisos horizontais do portão
		for f = 1, 4 do
			peca(m, Vector3.new(VAGA - 1.5, 0.12, 0.1), cf * CFrame.new(px, 0.5 + f * (H - 1.6) / 5, -FUNDO / 2 + 0.1), Color3.fromRGB(90, 92, 94), MAT.Metal, false)
		end
		peca(m, Vector3.new(VAGA - 0.6, 1.1, 1), cf * CFrame.new(px, H - 0.55, -FUNDO / 2 + 0.4), corParede, matParede)
	end
	-- lâmpada sobre os portões (acende de noite)
	local lamp = peca(m, Vector3.new(1, 0.5, 1.2), cf * CFrame.new(0, H - 0.4, -FUNDO / 2 - 0.5), Color3.fromRGB(40, 40, 42), MAT.Metal, false)
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = 120
	luz.Range = 26
	luz.Brightness = 2.5
	luz.Color = Color3.fromRGB(255, 196, 120)
	luz.Shadows = false
	luz:AddTag("LuzNoite") -- o cliente só acende de noite e de perto (Cliente/Desempenho.lua)
	luz.Parent = lamp
	m.Parent = pai
end

------------------------------------------------------------------------ o beco
local function montarBeco(pai: Instance, b, RuasReais)
	local vert, c, a, fim, ladoCasas = b[1], b[2], b[3], b[4], b[5]
	local sorte = Random.new(math.floor(c * 7 + a * 3 + fim))
	local m = Instance.new("Model")
	m.Name = "Beco"
	local comp = fim - a
	local meioT = (a + fim) / 2
	-- asfalto escuro, canaleta de concreto no meio e remendos
	local asf = peca(m, tamanho(b, comp, MEIA * 2, 0.4), CFrame.new(ponto(b, meioT, 0, 0.2)), ASFALTO, MAT.Asphalt)
	asf.Name = "Asfalto"
	peca(m, tamanho(b, comp - 2, 1.6, 0.04), CFrame.new(ponto(b, meioT, 0, Y_ASF + 0.015)), Color3.fromRGB(104, 102, 98), MAT.Concrete, false)
	for _ = 1, math.floor(comp / 30) do
		local t = sorte:NextNumber(a + 6, fim - 6)
		local p = peca(m, tamanho(b, sorte:NextNumber(3, 9), sorte:NextNumber(2, 5), 0.03),
			CFrame.new(ponto(b, t, sorte:NextNumber(-3, 3), Y_ASF + 0.01)), Color3.fromRGB(50, 50, 52), MAT.Asphalt, false)
		p.Name = "Remendo"
	end

	-- lixo, caçambas e caixas do lado das casas (o outro lado fica para os portões das garagens)
	local s = ladoCasas
	local t = a + 16 + sorte:NextNumber(0, 8)
	local cacambas = 0
	while t < fim - 16 do
		local r = sorte:NextNumber()
		if r < 0.38 then
			for i = 0, sorte:NextInteger(1, 2) do
				latao(m, ponto(b, t + i * 2.6, s * (MEIA - 1.4), Y_ASF), sorte)
			end
		elseif r < 0.58 and cacambas < 2 then
			cacambas += 1
			cacamba(m, b, t + 3, s, sorte)
			t += 6
		elseif r < 0.72 then
			caixas(m, ponto(b, t, s * (MEIA - 1.6), Y_ASF), giroParaMeio(b, s), sorte)
		elseif r < 0.82 then
			pneus(m, ponto(b, t, s * (MEIA - 1.6), Y_ASF), sorte)
		else
			poca(m, b, t, sorte:NextNumber(-2.5, 2.5), sorte)
		end
		t += sorte:NextNumber(14, 26)
	end
	-- uma poça perto de cada ponta
	poca(m, b, a + sorte:NextNumber(8, 14), sorte:NextNumber(-2, 2), sorte)
	poca(m, b, fim - sorte:NextNumber(8, 14), sorte:NextNumber(-2, 2), sorte)

	-- postes de madeira com fios atrás da cerca das casas; uma luz amarela a cada 2
	if RuasReais and RuasReais.posteMadeira and comp > 50 then
		local n = math.max(1, math.floor((comp - 20) / 44))
		local anterior, posAnterior = nil, nil
		local aoLongo = if vert == 1 then Vector3.zAxis else Vector3.xAxis
		for i = 0, n do
			local tt = a + 10 + (comp - 20) * i / n
			local base = ponto(b, tt, s * (MEIA + 1.6), 0)
			local pontos = RuasReais.posteMadeira(m, base, aoLongo, i + 1)
			if anterior then
				local dist = (base - posAnterior).Magnitude
				for k = 1, math.min(#pontos, #anterior) do
					RuasReais.fio(m, anterior[k], pontos[k], dist, k == 4)
				end
			end
			anterior, posAnterior = pontos, base
			if i % 2 == 1 then
				local braco = ponto(b, tt, s * (MEIA - 0.4), 15)
				local haste = peca(m, tamanho(b, 0.25, 2.2, 0.25), CFrame.new(ponto(b, tt, s * (MEIA + 0.5), 15)), Color3.fromRGB(70, 70, 72), MAT.Metal, false)
				haste.Name = "BracoLuz"
				local lamp = peca(m, Vector3.new(1.2, 0.5, 1.2), CFrame.new(braco - Vector3.new(0, 0.3, 0)), Color3.fromRGB(46, 46, 48), MAT.Metal, false)
				peca(m, Vector3.new(0.9, 0.12, 0.9), CFrame.new(braco - Vector3.new(0, 0.58, 0)), Color3.fromRGB(255, 214, 150), MAT.Glass, false)
				local luz = Instance.new("SpotLight")
				luz.Face = Enum.NormalId.Bottom
				luz.Angle = 110
				luz.Range = 34
				luz.Brightness = 3
				luz.Color = Color3.fromRGB(255, 186, 110)
				luz.Shadows = false
				luz:AddTag("LuzNoite")
				luz.Parent = lamp
			end
		end
	end
	m.Parent = pai
end

function Becos.montar(becos, garagens, cercas, pasta: Instance)
	if not becos or #becos == 0 then
		return
	end
	local RuasReais = nil
	local mod = ServerStorage:FindFirstChild("RuasReais")
	if mod then
		local ok, r = pcall(require, mod)
		if ok then
			RuasReais = r
		end
	end
	local pai = Instance.new("Folder")
	pai.Name = "Becos"
	pai.Parent = pasta
	for i, b in becos do
		montarBeco(pai, b, RuasReais)
		if i % 4 == 0 then
			task.wait()
		end
	end
	local sorteCerca = Random.new(707)
	local folhaCercas = Instance.new("Folder")
	folhaCercas.Name = "Cercas"
	for i, c in cercas or {} do
		cerca(folhaCercas, c, sorteCerca)
		if i % 40 == 0 then
			task.wait()
		end
	end
	folhaCercas.Parent = pai
	local sorteGar = Random.new(1313)
	for _, g in garagens or {} do
		garagem(pai, g, sorteGar)
	end
	print(("[Cidade] Becos: %d becos, %d fileiras de garagens, %d cercas."):format(#becos, #(garagens or {}), #(cercas or {})))
end

return Becos
