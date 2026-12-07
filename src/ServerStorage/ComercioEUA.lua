--[[
	POSTOS DE GASOLINA e STRIP MALLS de esquina, estilo EUA (pedido do Felipe, 07/12/2026: "o jogo vai ser mais
	parecido com o estilo de cidade dos EUA, posto de gasolinas, lojas, dê uma repaginada").

	Montados por código a partir da tabela COMERCIOS que o ferramentas/gerar_cidade.py gera dentro do
	MontarCidade.lua: { tipo, cantoX, cantoZ, uX, uZ, vX, vZ, comprimento, fundo, nome }.
	Espaço do lote: o canto (cantoX, cantoZ) fica junto do cruzamento; u = ao longo da rua da FRENTE (para longe do
	cruzamento); v = para dentro do lote (a rua da frente fica em v < 0 e a rua do lado em u < 0).

	- "posto": chão de concreto, cobertura branca com a faixa e o nome da bandeira, 3 ilhas com 2 bombas cada,
	  luzes embaixo da cobertura (acendem de noite), placa alta de preço na esquina, calibrador, freezer de gelo
	  e uma lojinha de conveniência "24/7" no fundo que DÁ PARA ENTRAR e tem caixas/baús para revirar
	  (tag "LugarSaque", TipoSaque "Conveniencia" → Config.Caixas.tipos.Conveniencia).
	- "strip": estacionamento com vagas pintadas, calçada, fileira de 5 lojinhas de 1 andar com toldo e letreiro,
	  torre com o nome do centro, placa alta na esquina e postes de luz. Uma das lojinhas é uma CASA DE PENHORES
	  aberta (TipoSaque "Penhores"); as outras são fechadas (vitrine escura).

	Lugar com saque: Model com "Piso" (invisível, topo no chão) e "Visual" (só a casca da loja + móveis: o Saque.lua
	procura dentro da caixa do Visual e só aceita ponto com o TETO do Visual em cima). Cobertura e placas ficam FORA.
]]

local CollectionService = game:GetService("CollectionService")

local ComercioEUA = {}

local MAT = Enum.Material
local CHAO = 0.6 -- topo do concreto/asfalto do lote = topo da calçada das ruas grandes (0,4 + guia 0,2)

local BRANCO = Color3.fromRGB(238, 238, 234)
local CONCRETO = Color3.fromRGB(158, 156, 150)
local ESCURO = Color3.fromRGB(34, 36, 40)
local VIDRO = Color3.fromRGB(70, 96, 116)
local ASFALTO_LOTE = Color3.fromRGB(64, 64, 66)

-- cor da bandeira do posto (pelo nome)
local BANDEIRAS = {
	{ Color3.fromRGB(200, 30, 36), Color3.fromRGB(255, 210, 40) },
	{ Color3.fromRGB(30, 80, 170), Color3.fromRGB(240, 240, 240) },
	{ Color3.fromRGB(240, 120, 20), Color3.fromRGB(255, 240, 200) },
	{ Color3.fromRGB(26, 130, 70), Color3.fromRGB(250, 220, 60) },
	{ Color3.fromRGB(110, 40, 150), Color3.fromRGB(255, 200, 60) },
}

local LOJINHAS = {
	{ "DONUTS", Color3.fromRGB(230, 90, 150) }, { "PIZZA", Color3.fromRGB(200, 40, 30) },
	{ "TACOS", Color3.fromRGB(240, 160, 20) }, { "NAIL SPA", Color3.fromRGB(200, 120, 200) },
	{ "PHONE FIX", Color3.fromRGB(40, 140, 220) }, { "LAVANDERIA", Color3.fromRGB(60, 170, 200) },
	{ "CHINESE FOOD", Color3.fromRGB(190, 30, 30) }, { "BARBER", Color3.fromRGB(40, 60, 150) },
	{ "DOLLAR+", Color3.fromRGB(40, 150, 60) }, { "WINGS", Color3.fromRGB(230, 110, 30) },
	{ "TATTOO", Color3.fromRGB(60, 60, 70) }, { "CHECKS CASHED", Color3.fromRGB(30, 120, 80) },
	{ "BURGERS", Color3.fromRGB(210, 60, 40) }, { "SUBS", Color3.fromRGB(40, 130, 60) },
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

local function texto(parte: BasePart, face: Enum.NormalId, linhas: { { string | Color3 | number | Enum.Font } }, fundo: Color3?, aceso: boolean?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.LightInfluence = if aceso then 0 else 1
	g.Brightness = if aceso then 1.6 else 1
	g.MaxDistance = 350
	local caixa = Instance.new("Frame")
	caixa.Size = UDim2.fromScale(1, 1)
	caixa.BackgroundTransparency = if fundo then 0 else 1
	caixa.BackgroundColor3 = fundo or Color3.new()
	caixa.BorderSizePixel = 0
	caixa.Parent = g
	local lista = Instance.new("UIListLayout")
	lista.FillDirection = Enum.FillDirection.Vertical
	lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lista.VerticalAlignment = Enum.VerticalAlignment.Center
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Parent = caixa
	for i, l in linhas do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.92, (l[3] :: number?) or (1 / #linhas))
		t.Font = (l[4] :: Enum.Font?) or Enum.Font.GothamBlack
		t.TextScaled = true
		t.Text = l[1] :: string
		t.TextColor3 = l[2] :: Color3
		t.Parent = caixa
	end
	g.Parent = parte
	return g
end

local function luzNoite(parte: BasePart, alcance: number, brilho: number, angulo: number?)
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = angulo or 120
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = Color3.fromRGB(255, 236, 210)
	luz.Shadows = false
	luz:AddTag("LuzNoite") -- o cliente só acende de noite e de perto (Cliente/Desempenho.lua)
	luz.Parent = parte
end

------------------------------------------------------------------------ espaço do lote
type Lote = {
	P: (a: number, b: number, y: number) -> Vector3,
	cf: (a: number, b: number, y: number) -> CFrame,
	caixa: (pai: Instance, a0: number, a1: number, b0: number, b1: number, y0: number, y1: number, cor: Color3, mat: Enum.Material?, colide: boolean?) -> BasePart,
	faceRua: Enum.NormalId, faceFundo: Enum.NormalId, faceLado: Enum.NormalId,
}

local function lote(c): Lote
	local origem = Vector3.new(c[2], 0, c[3])
	local u = Vector3.new(c[4], 0, c[5])
	local v = Vector3.new(c[6], 0, c[7])
	local Z = u:Cross(Vector3.yAxis)
	local rot = CFrame.fromMatrix(Vector3.zero, u, Vector3.yAxis, Z)
	local sgn = if Z:Dot(v) > 0 then 1 else -1
	local L = {} :: any
	function L.P(a, b, y)
		return origem + u * a + v * b + Vector3.new(0, y, 0)
	end
	function L.cf(a, b, y)
		return CFrame.new(L.P(a, b, y)) * rot
	end
	function L.caixa(pai, a0, a1, b0, b1, y0, y1, cor, mat, colide)
		return peca(pai, Vector3.new(math.abs(a1 - a0), math.abs(y1 - y0), math.abs(b1 - b0)), L.cf((a0 + a1) / 2, (b0 + b1) / 2, (y0 + y1) / 2),
			cor, mat, colide)
	end
	-- o -Z local de uma peça é a face Front: -v (rua da frente) = Front se Z == v
	L.faceRua = if sgn == 1 then Enum.NormalId.Front else Enum.NormalId.Back
	L.faceFundo = if sgn == 1 then Enum.NormalId.Back else Enum.NormalId.Front
	L.faceLado = Enum.NormalId.Left -- -u = rua do lado
	return L
end

-- carro estacionado: cópia de um dos carros que já ficam parados no posto do jogo (se existirem no lugar)
local function carrosParados(): { Model }
	local lista = {}
	local posto = workspace:FindFirstChild("Posto")
	local pasta = posto and posto:FindFirstChild("Visual") and posto.Visual:FindFirstChild("CarrosClientes")
	if pasta then
		for _, m in pasta:GetChildren() do
			if m:IsA("Model") then
				table.insert(lista, m)
			end
		end
	end
	return lista
end

local function estacionar(pai: Instance, L: Lote, molde: Model, a: number, b: number, y: number, deFrente: boolean)
	local carro = molde:Clone()
	for _, d in carro:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Seat") or d:IsA("VehicleSeat") or d:IsA("ProximityPrompt") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local cfCaixa, tam = carro:GetBoundingBox()
	local deslocado = cfCaixa:ToObjectSpace(carro:GetPivot())
	local giro = if tam.X > tam.Z then 90 else 0 -- comprimento no eixo v (entra de frente na vaga)
	if deFrente then
		giro += 180
	end
	carro:PivotTo(L.cf(a, b, y + tam.Y / 2 + 0.02) * CFrame.Angles(0, math.rad(giro), 0) * deslocado)
	carro.Name = "CarroParado"
	carro.Parent = pai
end

------------------------------------------------------------------------ POSTO
local function bomba(pai: Instance, L: Lote, a: number, b: number, cor: Color3)
	L.caixa(pai, a - 1.1, a + 1.1, b - 1.5, b + 1.5, 1.2, 2, CONCRETO, MAT.Concrete)
	local corpo = L.caixa(pai, a - 0.9, a + 0.9, b - 1.3, b + 1.3, 2, 6.6, BRANCO, MAT.SmoothPlastic)
	corpo.Name = "Bomba"
	L.caixa(pai, a - 0.95, a + 0.95, b - 1.35, b + 1.35, 6.6, 7.6, cor, MAT.SmoothPlastic)
	for _, s in { -1, 1 } do
		-- visor e bico dos dois lados (os carros param dos dois lados da ilha)
		L.caixa(pai, a + s * 0.9, a + s * 0.98, b - 0.8, b + 0.8, 4.6, 5.8, ESCURO, MAT.Glass, false)
		L.caixa(pai, a + s * 0.9, a + s * 1.25, b + 0.4, b + 0.7, 3.2, 4, Color3.fromRGB(30, 30, 30), MAT.Plastic, false)
	end
end

local function montarPosto(pai: Instance, c, sorte: Random, carros: { Model })
	local L = lote(c)
	local nome = c[10]
	local bandeira = BANDEIRAS[(string.len(nome) % #BANDEIRAS) + 1]
	local corB, corB2 = bandeira[1], bandeira[2]
	local m = Instance.new("Model")
	m.Name = "Posto_" .. nome:gsub("%s", "")

	-- chão de concreto (nível da calçada) com faixa de grama nos fundos
	local chao = L.caixa(m, 0, 80, 0, 66, 0.05, CHAO, CONCRETO, MAT.Concrete)
	chao.Name = "ChaoPosto"
	L.caixa(m, 0, 80, 65.4, 66, CHAO, CHAO + 0.4, Color3.fromRGB(128, 126, 120), MAT.Concrete) -- meio-fio dos fundos
	L.caixa(m, 79.4, 80, 0, 66, CHAO, CHAO + 0.4, Color3.fromRGB(128, 126, 120), MAT.Concrete)

	-- cobertura
	local cob = Instance.new("Model")
	cob.Name = "Cobertura"
	local A0, A1, B0, B1, Y0 = 12, 68, 9, 35, 14.5
	L.caixa(cob, A0, A1, B0, B1, Y0, Y0 + 1, BRANCO, MAT.SmoothPlastic)
	local faixaRua = L.caixa(cob, A0 - 0.3, A1 + 0.3, B0 - 0.3, B0, Y0 - 0.4, Y0 + 2, corB, MAT.SmoothPlastic)
	L.caixa(cob, A0 - 0.3, A1 + 0.3, B1, B1 + 0.3, Y0 - 0.4, Y0 + 2, corB, MAT.SmoothPlastic)
	local faixaLado = L.caixa(cob, A0 - 0.3, A0, B0, B1, Y0 - 0.4, Y0 + 2, corB, MAT.SmoothPlastic)
	L.caixa(cob, A1, A1 + 0.3, B0, B1, Y0 - 0.4, Y0 + 2, corB, MAT.SmoothPlastic)
	texto(faixaRua, L.faceRua, { { nome, corB2 } }, nil, true)
	texto(faixaLado, L.faceLado, { { nome, corB2 } }, nil, true)
	-- luzes embaixo
	for _, a in { 22, 40, 58 } do
		for _, b in { 15, 29 } do
			local painel = L.caixa(cob, a - 2.5, a + 2.5, b - 1.2, b + 1.2, Y0 - 0.15, Y0, Color3.fromRGB(255, 252, 240), MAT.Neon, false)
			luzNoite(painel, 26, 2.2)
		end
	end
	-- ilhas, colunas e bombas
	for _, a in { 24, 40, 56 } do
		L.caixa(cob, a - 2, a + 2, 13, 31, CHAO, 1.2, Color3.fromRGB(176, 174, 168), MAT.Concrete)
		for _, b in { 12.6, 31.4 } do
			local poste = peca(cob, Vector3.new(2.6, 0.7, 0.7), L.cf(a, b, CHAO + 1.3) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(240, 200, 30), MAT.SmoothPlastic)
			poste.Shape = Enum.PartType.Cylinder
		end
		L.caixa(cob, a - 0.7, a + 0.7, 21.3, 22.7, 1.2, Y0, corB, MAT.Metal) -- coluna
		bomba(cob, L, a, 17.2, corB)
		bomba(cob, L, a, 26.8, corB)
		local lixo = L.caixa(cob, a - 0.6, a + 0.6, 29.4, 30.6, 1.2, 3.8, Color3.fromRGB(40, 44, 48), MAT.Plastic)
		lixo.Name = "Lixeira"
	end
	cob.Parent = m

	-- placa alta de preços na esquina (dos dois lados)
	local placa = Instance.new("Model")
	placa.Name = "PlacaPrecos"
	L.caixa(placa, 4.4, 5.6, 4.4, 5.6, CHAO, 16, Color3.fromRGB(90, 92, 96), MAT.Metal)
	local painel = L.caixa(placa, 1, 9, 4.6, 5.4, 14, 24, BRANCO, MAT.SmoothPlastic)
	local valor = 3 + sorte:NextInteger(19, 89) / 100
	local preco = ("%.2f"):format(valor)
	local diesel = ("%.2f"):format(3.6 + sorte:NextInteger(0, 50) / 100)
	-- \u{A0} = espaço que não quebra a linha (senão o TextScaled põe "REGULAR" e "$3.71" em 2 linhas)
	local linhas = {
		{ nome, corB, 0.3 },
		{ "REGULAR\u{A0}$" .. preco, Color3.fromRGB(255, 96, 60), 0.23, Enum.Font.Code },
		{ "PREMIUM\u{A0}$" .. ("%.2f"):format(valor + 0.6), Color3.fromRGB(255, 96, 60), 0.23, Enum.Font.Code },
		{ "DIESEL\u{A0}$" .. diesel, Color3.fromRGB(255, 96, 60), 0.23, Enum.Font.Code },
	}
	texto(painel, L.faceRua, linhas, Color3.fromRGB(22, 22, 26), true)
	texto(painel, L.faceFundo, linhas, Color3.fromRGB(22, 22, 26), true)
	L.caixa(placa, 0.8, 9.2, 4.5, 5.5, 23.8, 24.4, corB2, MAT.SmoothPlastic)
	placa.Parent = m

	-- lojinha de conveniência 24/7 (dá para entrar; caixas e baús pelo Saque.lua)
	local loja = Instance.new("Model")
	loja.Name = "Conveniencia_" .. nome:gsub("%s", "")
	local vis = Instance.new("Model")
	vis.Name = "Visual"
	local SA0, SA1, SB0, SB1, H = 18, 62, 44, 62, 11
	local corParede = if sorte:NextNumber() < 0.5 then Color3.fromRGB(214, 206, 188) else Color3.fromRGB(176, 96, 74)
	local matParede = if corParede.R > 0.8 then MAT.Concrete else MAT.Brick
	L.caixa(vis, SA0 + 0.8, SA1 - 0.8, SB0 + 0.8, SB1 - 0.8, CHAO, CHAO + 0.1, Color3.fromRGB(226, 226, 220), MAT.Marble) -- piso
	L.caixa(vis, SA0, SA0 + 0.8, SB0, SB1, CHAO, CHAO + H, corParede, matParede)
	L.caixa(vis, SA1 - 0.8, SA1, SB0, SB1, CHAO, CHAO + H, corParede, matParede)
	L.caixa(vis, SA0, SA1, SB1 - 0.8, SB1, CHAO, CHAO + H, corParede, matParede)
	L.caixa(vis, SA0 - 0.4, SA1 + 0.4, SB0 - 0.4, SB1 + 0.4, CHAO + H, CHAO + H + 0.8, Color3.fromRGB(90, 90, 94), MAT.Concrete) -- laje
	-- frente: vitrine com porta aberta no meio
	local porta0, porta1 = 37, 43
	L.caixa(vis, SA0, SA1, SB0, SB0 + 0.8, CHAO + 8.6, CHAO + H, corParede, matParede) -- faixa de cima
	for _, t in { { SA0 + 0.8, porta0 }, { porta1, SA1 - 0.8 } } do
		L.caixa(vis, t[1], t[2], SB0, SB0 + 0.8, CHAO, CHAO + 1.4, corParede, matParede)
		local v = L.caixa(vis, t[1], t[2], SB0 + 0.2, SB0 + 0.6, CHAO + 1.4, CHAO + 8.6, VIDRO, MAT.Glass)
		v.Transparency = 0.55
		for k = 1, 3 do -- montantes
			local x = t[1] + (t[2] - t[1]) * k / 4
			L.caixa(vis, x - 0.15, x + 0.15, SB0 + 0.1, SB0 + 0.7, CHAO + 1.4, CHAO + 8.6, Color3.fromRGB(60, 62, 66), MAT.Metal)
		end
	end
	L.caixa(vis, porta0 - 0.3, porta0, SB0, SB0 + 0.8, CHAO, CHAO + 8.6, Color3.fromRGB(60, 62, 66), MAT.Metal)
	L.caixa(vis, porta1, porta1 + 0.3, SB0, SB0 + 0.8, CHAO, CHAO + 8.6, Color3.fromRGB(60, 62, 66), MAT.Metal)
	local aberto = L.caixa(vis, 21, 26, SB0 - 0.05, SB0 + 0.1, CHAO + 5.6, CHAO + 7.4, Color3.new(), MAT.SmoothPlastic, false)
	aberto.Transparency = 1
	texto(aberto, L.faceRua, { { "OPEN 24H", Color3.fromRGB(255, 60, 70) } }, nil, true)
	-- dentro: balcão com caixa registradora, 2 gôndolas, geladeiras no fundo
	L.caixa(vis, 45, 55, SB0 + 2.5, SB0 + 5, CHAO, CHAO + 3.6, Color3.fromRGB(120, 86, 60), MAT.Wood)
	L.caixa(vis, 46, 48, SB0 + 3, SB0 + 4.4, CHAO + 3.6, CHAO + 4.6, ESCURO, MAT.Plastic)
	L.caixa(vis, 50, 54.5, SB0 + 4.2, SB0 + 4.9, CHAO + 3.6, CHAO + 7, Color3.fromRGB(200, 50, 50), MAT.SmoothPlastic) -- prateleira de balas
	for _, a in { 24, 31 } do
		L.caixa(vis, a - 1.2, a + 1.2, SB0 + 5, SB0 + 14, CHAO, CHAO + 4.6, Color3.fromRGB(230, 230, 226), MAT.Metal)
		for k = 0, 3 do
			local cor = Color3.fromHSV(sorte:NextNumber(), 0.6, 0.85)
			for _, s in { -1, 1 } do
				L.caixa(vis, a + s * 1.2, a + s * 1.45, SB0 + 5.4 + k * 2.2, SB0 + 7.2 + k * 2.2, CHAO + 1, CHAO + 4.2, cor, MAT.SmoothPlastic, false)
			end
		end
	end
	for k = 0, 4 do
		local a = 20 + k * 4
		L.caixa(vis, a, a + 3.8, SB1 - 2.8, SB1 - 0.8, CHAO, CHAO + 8, Color3.fromRGB(70, 74, 80), MAT.Metal)
		local frente = L.caixa(vis, a + 0.2, a + 3.6, SB1 - 2.95, SB1 - 2.8, CHAO + 0.4, CHAO + 7.6, Color3.fromRGB(200, 236, 255), MAT.Neon, false)
		frente.Transparency = 0.4
	end
	local teto = L.caixa(vis, 38, 42, 52, 54, CHAO + H - 0.15, CHAO + H, Color3.fromRGB(255, 252, 240), MAT.Neon, false)
	local luz = Instance.new("PointLight")
	luz.Range = 30
	luz.Brightness = 1.2
	luz.Shadows = false
	luz.Parent = teto
	vis.Parent = loja
	-- letreiro em cima (fora do Visual não precisa: fica dentro da caixa da loja)
	local letreiro = L.caixa(loja, 26, 54, SB0 - 0.6, SB0, CHAO + H + 0.8, CHAO + H + 4, corB, MAT.SmoothPlastic)
	texto(letreiro, L.faceRua, { { "24/7  MART", corB2, 0.62 }, { nome, BRANCO, 0.34 } }, nil, true)
	local piso = L.caixa(loja, SA0 + 0.8, SA1 - 0.8, SB0 + 0.8, SB1 - 0.8, CHAO - 0.2, CHAO, Color3.new(), MAT.SmoothPlastic, false)
	piso.Name = "Piso"
	piso.Transparency = 1
	loja:SetAttribute("TipoSaque", "Conveniencia")
	loja.Parent = m

	-- do lado da loja: gelo, calibrador, vagas
	local gelo = L.caixa(m, 63, 67.5, 44.4, 46.8, CHAO, CHAO + 4.4, BRANCO, MAT.SmoothPlastic)
	texto(gelo, L.faceRua, { { "ICE", Color3.fromRGB(40, 120, 220) } }, nil, false)
	local ar = L.caixa(m, 72, 73.4, 40, 41.4, CHAO, CHAO + 4.2, Color3.fromRGB(200, 40, 40), MAT.SmoothPlastic)
	texto(ar, L.faceRua, { { "AIR", BRANCO } }, nil, false)
	for k = 0, 2 do
		local a = 64 + k * 5
		L.caixa(m, a - 0.15, a + 0.15, 50, 61, CHAO, CHAO + 0.03, BRANCO, MAT.SmoothPlastic, false)
	end
	if #carros > 0 and sorte:NextNumber() < 0.7 then
		estacionar(m, L, carros[sorte:NextInteger(1, #carros)], 66.5, 56, CHAO, true)
	end
	-- caçamba nos fundos
	L.caixa(m, 66, 72, 62.2, 65.2, CHAO, CHAO + 4, Color3.fromRGB(38, 86, 54), MAT.Metal)

	m.Parent = pai
	CollectionService:AddTag(loja, "LugarSaque")
end

------------------------------------------------------------------------ STRIP MALL
local function montarStrip(pai: Instance, c, sorte: Random, carros: { Model })
	local L = lote(c)
	local nome = c[10]
	local m = Instance.new("Model")
	m.Name = "Strip_" .. nome:gsub("%s", "")
	local LEN = c[8] -- 104
	-- estacionamento
	local estac = L.caixa(m, 0, LEN, 0, 44, 0.05, CHAO, ASFALTO_LOTE, MAT.Asphalt)
	estac.Name = "Estacionamento"
	local vagas = {}
	for k = 0, 9 do
		local a = 8 + k * 9.5
		L.caixa(m, a - 0.15, a + 0.15, 27, 42, CHAO, CHAO + 0.03, BRANCO, MAT.SmoothPlastic, false)
		if k < 9 then
			table.insert(vagas, a + 4.75)
			L.caixa(m, a + 2.5, a + 7, 40.6, 41.4, CHAO, CHAO + 0.4, Color3.fromRGB(190, 188, 180), MAT.Concrete) -- trava de roda
		end
	end
	local azul = L.caixa(m, 8.2, 17.3, 28, 40, CHAO, CHAO + 0.025, Color3.fromRGB(40, 90, 180), MAT.SmoothPlastic, false)
	azul.Name = "VagaEspecial"
	-- calçada da frente das lojas
	L.caixa(m, 0, LEN, 44, 50, 0.05, CHAO + 0.3, CONCRETO, MAT.Concrete)

	-- as 5 lojinhas (uma é a casa de penhores aberta)
	local B0, B1, H = 50, 70, 12
	local Y = CHAO + 0.3
	local nLojas = 5
	local larg = (LEN - 4) / nLojas
	local penhor = sorte:NextInteger(2, nLojas - 1)
	local usadas = {}
	local nomes = {} -- para a placa alta da esquina
	local corParede = ({ Color3.fromRGB(206, 190, 160), Color3.fromRGB(170, 96, 72), Color3.fromRGB(196, 200, 204) })[sorte:NextInteger(1, 3)]
	local matParede = if corParede.G < 0.5 then MAT.Brick else MAT.Concrete
	for i = 1, nLojas do
		local a0 = 2 + (i - 1) * larg
		local a1 = a0 + larg
		local info
		if i == penhor then
			info = { "PAWN SHOP", Color3.fromRGB(230, 180, 30) }
		else
			repeat
				info = LOJINHAS[sorte:NextInteger(1, #LOJINHAS)]
			until not usadas[info[1]]
			usadas[info[1]] = true
		end
		local cor = info[2] :: Color3
		table.insert(nomes, info[1] :: string)
		local loja = Instance.new("Model")
		loja.Name = if i == penhor then "Penhores_" .. nome:gsub("%s", "") else "Loja_" .. (info[1] :: string):gsub("%W", "")
		local vis = Instance.new("Model")
		vis.Name = "Visual"
		-- casca: paredes dos lados, fundo, laje
		L.caixa(vis, a0, a0 + 0.6, B0, B1, Y, Y + H, corParede, matParede)
		L.caixa(vis, a1 - 0.6, a1, B0, B1, Y, Y + H, corParede, matParede)
		L.caixa(vis, a0, a1, B1 - 0.8, B1, Y, Y + H, corParede, matParede)
		L.caixa(vis, a0 - 0.05, a1 + 0.05, B0 - 0.2, B1 + 0.3, Y + H, Y + H + 0.8, Color3.fromRGB(86, 86, 90), MAT.Concrete)
		L.caixa(vis, a0 + 0.6, a1 - 0.6, B0 + 0.8, B1 - 0.8, Y, Y + 0.1, if i == penhor then Color3.fromRGB(120, 96, 70) else Color3.fromRGB(220, 220, 214),
			if i == penhor then MAT.WoodPlanks else MAT.Marble)
		-- frente: vitrine, porta e faixa do letreiro
		local pm = (a0 + a1) / 2 + (if i % 2 == 0 then 4 else -4)
		local p0, p1 = pm - 2.2, pm + 2.2
		L.caixa(vis, a0, a1, B0, B0 + 0.8, Y + 8.4, Y + H, corParede, matParede)
		for _, t in { { a0 + 0.6, p0 }, { p1, a1 - 0.6 } } do
			L.caixa(vis, t[1], t[2], B0, B0 + 0.8, Y, Y + 1.2, corParede, matParede)
			local vd = L.caixa(vis, t[1], t[2], B0 + 0.2, B0 + 0.6, Y + 1.2, Y + 8.4, VIDRO, MAT.Glass)
			vd.Transparency = if i == penhor then 0.55 else 0.3
			if i == penhor then -- grade de segurança na vitrine
				local n = math.floor((t[2] - t[1]) / 1.4)
				for k = 1, n do
					local x = t[1] + (t[2] - t[1]) * k / (n + 1)
					L.caixa(vis, x - 0.08, x + 0.08, B0 - 0.1, B0 + 0.1, Y + 1.2, Y + 8.4, Color3.fromRGB(40, 40, 44), MAT.Metal, false)
				end
			end
		end
		L.caixa(vis, p0 - 0.25, p0, B0, B0 + 0.8, Y, Y + 8.4, Color3.fromRGB(56, 58, 62), MAT.Metal)
		L.caixa(vis, p1, p1 + 0.25, B0, B0 + 0.8, Y, Y + 8.4, Color3.fromRGB(56, 58, 62), MAT.Metal)
		if i ~= penhor then
			-- lojinha fechada: porta de vidro e o fundo escuro com prateleiras (só para ver pela vitrine)
			local porta = L.caixa(vis, p0, p1, B0 + 0.3, B0 + 0.5, Y, Y + 8.4, VIDRO, MAT.Glass)
			porta.Transparency = 0.3
			L.caixa(vis, a0 + 0.6, a1 - 0.6, B0 + 3, B0 + 3.4, Y, Y + 8.4, Color3.fromRGB(46, 44, 48), MAT.SmoothPlastic)
			for k = 0, 2 do
				L.caixa(vis, a0 + 1.5, a1 - 1.5, B0 + 2.2, B0 + 3, Y + 2 + k * 2.2, Y + 2.3 + k * 2.2, cor:Lerp(BRANCO, 0.4), MAT.SmoothPlastic, false)
			end
			local luzDentro = L.caixa(vis, a0 + 3, a1 - 3, B0 + 1, B0 + 2.6, Y + 8.2, Y + 8.4, Color3.fromRGB(255, 250, 236), MAT.Neon, false)
			luzDentro.Name = "LuzVitrine"
		else
			-- casa de penhores por dentro: vitrines de joias, guitarras e TVs na parede, balcão no fundo
			L.caixa(vis, a0 + 3, a1 - 3, B1 - 6.5, B1 - 4.5, Y, Y + 3.6, Color3.fromRGB(90, 66, 46), MAT.Wood)
			local tampo = L.caixa(vis, a0 + 3, a1 - 3, B1 - 6.5, B1 - 4.5, Y + 3.6, Y + 4.6, Color3.fromRGB(200, 230, 240), MAT.Glass)
			tampo.Transparency = 0.5
			L.caixa(vis, a0 + 3.5, a0 + 5.5, B1 - 6, B1 - 5, Y + 3.6, Y + 4.4, Color3.fromRGB(230, 190, 40), MAT.Foil, false) -- joias
			L.caixa(vis, a0 + 7, a0 + 8.5, B1 - 6, B1 - 5, Y + 3.6, Y + 4.2, Color3.fromRGB(220, 220, 230), MAT.Foil, false)
			for k = 0, 3 do -- guitarras na parede do lado
				local b = B0 + 4 + k * 3.2
				L.caixa(vis, a0 + 0.6, a0 + 0.9, b - 0.9, b + 0.9, Y + 4, Y + 6.6, Color3.fromHSV(sorte:NextNumber(), 0.7, 0.7), MAT.SmoothPlastic, false)
				L.caixa(vis, a0 + 0.6, a0 + 0.8, b - 0.15, b + 0.15, Y + 6.6, Y + 9, Color3.fromRGB(70, 46, 30), MAT.Wood, false)
			end
			for k = 0, 2 do -- TVs na outra parede
				local b = B0 + 4.5 + k * 4.4
				L.caixa(vis, a1 - 1.6, a1 - 0.6, b - 1.8, b + 1.8, Y + 5, Y + 7.6, ESCURO, MAT.Plastic, false)
			end
			L.caixa(vis, a1 - 2.4, a1 - 0.6, B0 + 2, B0 + 16, Y + 4.6, Y + 4.9, Color3.fromRGB(110, 80, 56), MAT.Wood) -- prateleira
			local teto = L.caixa(vis, (a0 + a1) / 2 - 2, (a0 + a1) / 2 + 2, B0 + 8, B0 + 10, Y + H - 0.15, Y + H, Color3.fromRGB(255, 244, 220), MAT.Neon, false)
			local luz = Instance.new("PointLight")
			luz.Range = 26
			luz.Brightness = 1.1
			luz.Shadows = false
			luz.Parent = teto
			local piso = L.caixa(loja, a0 + 0.6, a1 - 0.6, B0 + 0.8, B1 - 0.8, Y - 0.2, Y, Color3.new(), MAT.SmoothPlastic, false)
			piso.Name = "Piso"
			piso.Transparency = 1
			loja:SetAttribute("TipoSaque", "Penhores")
		end
		vis.Parent = loja
		-- letreiro aceso, toldo
		local placa = L.caixa(loja, a0 + 1.5, a1 - 1.5, B0 - 0.5, B0, Y + 8.9, Y + 11.4, ESCURO, MAT.SmoothPlastic)
		if i == penhor then
			texto(placa, L.faceRua, { { "PAWN SHOP", cor, 0.62 }, { "PENHORES · COMPRA E VENDE", BRANCO, 0.32 } }, nil, true)
		else
			texto(placa, L.faceRua, { { info[1] :: string, cor } }, nil, true)
		end
		local toldo = peca(loja, Vector3.new(larg - 2, 0.25, 3.4), L.cf((a0 + a1) / 2, B0 - 1.5, Y + 8.2) * CFrame.Angles(math.rad(-18), 0, 0),
			cor, MAT.Fabric, false)
		toldo.Name = "Toldo"
		loja.Parent = m
	end
	-- platibanda e torre com o nome do centro
	L.caixa(m, 1.6, LEN - 1.6, B0 - 0.2, B0 + 0.6, CHAO + 0.3 + H + 0.8, CHAO + 0.3 + H + 2.4, corParede, matParede)
	local tm = LEN / 2
	local torre = L.caixa(m, tm - 12, tm + 12, B0 - 0.8, B0 + 3, CHAO + 0.3 + H, CHAO + 0.3 + H + 7, corParede, matParede)
	torre.Name = "Torre"
	local nomeCentro = L.caixa(m, tm - 10.5, tm + 10.5, B0 - 1, B0 - 0.8, CHAO + 0.3 + H + 1.2, CHAO + 0.3 + H + 6, ESCURO, MAT.SmoothPlastic, false)
	texto(nomeCentro, L.faceRua, { { nome, Color3.fromRGB(255, 220, 120) } }, nil, true)

	-- placa alta (pilão) na esquina
	local pilao = Instance.new("Model")
	pilao.Name = "PlacaCentro"
	L.caixa(pilao, 3, 4, 3.5, 4.5, CHAO, CHAO + 22, Color3.fromRGB(80, 82, 86), MAT.Metal)
	L.caixa(pilao, 11, 12, 3.5, 4.5, CHAO, CHAO + 22, Color3.fromRGB(80, 82, 86), MAT.Metal)
	local topoPlaca = L.caixa(pilao, 2.5, 12.5, 3.4, 4.6, CHAO + 17, CHAO + 23, corParede, matParede)
	local linhas = { { nome, Color3.fromRGB(255, 220, 120), 0.5 } }
	texto(topoPlaca, L.faceRua, linhas, Color3.fromRGB(30, 30, 34), true)
	texto(topoPlaca, L.faceFundo, linhas, Color3.fromRGB(30, 30, 34), true)
	local inquilinos = L.caixa(pilao, 3, 12, 3.6, 4.4, CHAO + 10, CHAO + 17, BRANCO, MAT.SmoothPlastic)
	local linhasInq = {}
	for _, n in nomes do
		table.insert(linhasInq, { n, Color3.fromRGB(30, 30, 34) })
	end
	texto(inquilinos, L.faceRua, linhasInq, BRANCO, true)
	texto(inquilinos, L.faceFundo, linhasInq, BRANCO, true)
	pilao.Parent = m

	-- postes de luz do estacionamento
	for _, a in { LEN * 0.3, LEN * 0.72 } do
		L.caixa(m, a - 0.4, a + 0.4, 14.6, 15.4, CHAO, CHAO + 20, Color3.fromRGB(80, 82, 86), MAT.Metal)
		for _, s in { -1, 1 } do
			local cab = L.caixa(m, a + s * 1.2 - 1, a + s * 1.2 + 1, 14.4, 15.6, CHAO + 19.4, CHAO + 20.2, Color3.fromRGB(60, 62, 66), MAT.Metal, false)
			luzNoite(cab, 46, 2.6, 110)
		end
	end
	-- lixeiras na calçada e carros parados
	for _, a in { 18, LEN / 2, LEN - 18 } do
		L.caixa(m, a - 0.7, a + 0.7, 45, 46.4, CHAO + 0.3, CHAO + 3.3, Color3.fromRGB(46, 48, 52), MAT.Plastic)
	end
	if #carros > 0 then
		for _ = 1, sorte:NextInteger(1, 3) do
			local k = sorte:NextInteger(2, #vagas)
			local a = table.remove(vagas, k)
			if a then
				estacionar(m, L, carros[sorte:NextInteger(1, #carros)], a, 34.5, CHAO, sorte:NextNumber() < 0.5)
			end
		end
	end
	m.Parent = pai
	-- a tag só DEPOIS de estar no Workspace: o Saque.lua procura o chão com raios assim que a tag chega
	for _, filho in m:GetChildren() do
		if filho:GetAttribute("TipoSaque") then
			CollectionService:AddTag(filho, "LugarSaque")
		end
	end
end

function ComercioEUA.montar(comercios, pasta: Instance)
	if not comercios or #comercios == 0 then
		return
	end
	local pai = Instance.new("Folder")
	pai.Name = "ComercioEsquina"
	pai.Parent = pasta
	local carros = carrosParados()
	local postos, strips = 0, 0
	for i, c in comercios do
		local sorte = Random.new(math.floor(c[2] * 13 + c[3] * 7) + i)
		local ok, erro = pcall(function()
			if c[1] == "posto" then
				montarPosto(pai, c, sorte, carros)
				postos += 1
			else
				montarStrip(pai, c, sorte, carros)
				strips += 1
			end
		end)
		if not ok then
			warn(("[Cidade] Erro ao montar %s %s: %s"):format(c[1], c[10], tostring(erro)))
		end
		task.wait()
	end
	print(("[Cidade] Comércio de esquina: %d postos e %d strip malls."):format(postos, strips))
end

return ComercioEUA
