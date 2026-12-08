--[[
	IMÓVEIS — Bairro Nobre (Config.Imoveis; desenho em ReplicatedStorage/BairroNobre.lua).
	Pedido do Felipe (04/12/2026): mansões e casas para COMPRAR ou ALUGAR; a casa serve para nascer nela, cofre de
	dinheiro sujo, garagem e decorar com móveis.
	- Monta o bairro por código (chão, ruas, palmeiras, postes, 4 mansões e 12 casas com interior) em workspace.BairroNobre.
	- O jogador tem 1 imóvel (um TIPO: casa/mansão). Em cada servidor ganha um lote livre desse tipo; ao sair, o lote volta
	  a ficar À VENDA. Dados salvos (Dados "Imovel"): tipo, comprado, vence (os.time), cofre, moveis, lote preferido.
	- Lote livre: placa "À VENDA" com o botão "Ver imóvel" (o cliente abre a janela de comprar/alugar) e porta aberta
	  para visitar. Lote com dono: placa com o nome e porta que só o dono atravessa (Cliente/ImoveisCliente.lua).
	- Atributos no jogador: ImovelTipo, ImovelLote, ImovelComprado, ImovelVence, CofreCasa.
	- Remote "Imovel" (RemoteFunction): info, comprar, alugar, renovar, vender, sair, colocar, remover.
]]
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local B = require(ReplicatedStorage.BairroNobre)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local AntiCheat = require(ServerScriptService.Servicos.AntiCheat)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)

local I = Config.Imoveis
local Imoveis = {}

local MAT = Enum.Material
local CHAO = 0 -- topo do chão da cidade (lido do workspace.Chao)
local PISO_ALTURA = 0.8 -- piso das casas acima do chão

local dados = {} -- [Player] = { tipo, comprado, vence, cofre, moveis = { {u, id, a, x, z, r} }, lote }
local lotes = {} -- [id] = { def, modelo, dono: Player?, areas, pastaMoveis, placa, prompt, spawn }
local catalogo = {} -- [id] = item do Config.Imoveis.moveis
local moldes = nil -- ReplicatedStorage.MoveisImoveis (o cliente usa para a prévia)
local pastaBairro = nil

local C = {
	parede = Color3.fromRGB(236, 232, 224),
	paredeEscura = Color3.fromRGB(62, 64, 70),
	pedra = Color3.fromRGB(150, 140, 126),
	madeira = Color3.fromRGB(120, 84, 56),
	piso = Color3.fromRGB(168, 126, 86),
	pisoClaro = Color3.fromRGB(214, 208, 196),
	vidro = Color3.fromRGB(150, 196, 220),
	metal = Color3.fromRGB(60, 62, 66),
	concreto = Color3.fromRGB(176, 174, 168),
	asfalto = Color3.fromRGB(70, 70, 72),
	calcada = Color3.fromRGB(190, 186, 178),
	sebe = Color3.fromRGB(52, 96, 46),
	agua = Color3.fromRGB(40, 150, 210),
}
local CORES_CASA = {
	Color3.fromRGB(236, 232, 224), Color3.fromRGB(222, 206, 180), Color3.fromRGB(190, 196, 200),
	Color3.fromRGB(205, 222, 214), Color3.fromRGB(232, 214, 196),
}

------------------------------------------------------------------------ peças
local function peca(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material, colide: boolean?, nome: string?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if colide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	if nome then
		p.Name = nome
	end
	p.Parent = pai
	return p
end

-- caixa em coordenadas locais do lote: lat0..lat1, y0..y1 (acima do chão), prof0..prof1
local function caixaL(pai, l, lat0, lat1, y0, y1, p0, p1, cor, mat, colide, nome)
	if lat0 > lat1 then
		lat0, lat1 = lat1, lat0
	end
	if p0 > p1 then
		p0, p1 = p1, p0
	end
	local cf = l.cf * CFrame.new((lat0 + lat1) / 2, CHAO + (y0 + y1) / 2, -(p0 + p1) / 2)
	return peca(pai, Vector3.new(lat1 - lat0, y1 - y0, p1 - p0), cf, cor, mat, colide, nome)
end

-- caixa no mundo pelos limites
local function caixaM(pai, x0, x1, z0, z1, y0, y1, cor, mat, colide, nome)
	return peca(pai, Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), cor, mat, colide, nome)
end

--[[ parede com vãos. base = CFrame no começo da parede, no chão dela; a parede corre no +X da base.
	vaos = { {x0, x1, y0, y1, vidro = bool} } (x ao longo da parede, y a partir da base) ]]
local function parede(pai, base: CFrame, comprimento: number, altura: number, esp: number, vaos, cor: Color3, mat: Enum.Material)
	table.sort(vaos, function(a, b)
		return a[1] < b[1]
	end)
	local function bloco(x0, x1, y0, y1, c, m, colide, nome)
		if x1 - x0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		peca(pai, Vector3.new(x1 - x0, y1 - y0, esp), base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0), c, m, colide, nome)
	end
	local x = 0
	for _, v in vaos do
		bloco(x, v[1], 0, altura, cor, mat)
		bloco(v[1], v[2], 0, v[3], cor, mat)
		bloco(v[1], v[2], v[4], altura, cor, mat)
		if v.vidro then
			local p = peca(pai, Vector3.new(v[2] - v[1], v[4] - v[3], 0.3), base * CFrame.new((v[1] + v[2]) / 2, (v[3] + v[4]) / 2, 0), C.vidro, MAT.Glass, true, "Vidro")
			p.Transparency = 0.55
			p.Reflectance = 0.1
		end
		x = v[2]
	end
	bloco(x, comprimento, 0, altura, cor, mat)
end

-- as 4 paredes de um retângulo do lote (lat0..lat1, prof0..prof1), começando na altura y0 (acima do chão)
-- vaos = { frente = {...}, fundo = {...}, esq = {...}, dir = {...} } (x medido a partir de lat0 / prof0)
local function quatroParedes(pai, l, r, y0, altura, esp, vaos, cor, mat)
	local lat0, lat1, p0, p1 = r[1], r[2], r[3], r[4]
	local h = esp / 2
	local function base(lat, prof, girar)
		local cf = l.cf * CFrame.new(lat, CHAO + y0, -prof)
		if girar then
			cf *= CFrame.Angles(0, math.pi / 2, 0) -- +X da base passa a apontar para dentro do lote (+prof)
		end
		return cf
	end
	parede(pai, base(lat0 - h, p0, false), lat1 - lat0 + esp, altura, esp, vaos.frente or {}, cor, mat)
	parede(pai, base(lat0 - h, p1, false), lat1 - lat0 + esp, altura, esp, vaos.fundo or {}, cor, mat)
	parede(pai, base(lat0, p0 + h, true), p1 - p0 - esp, altura, esp, vaos.esq or {}, cor, mat)
	parede(pai, base(lat1, p0 + h, true), p1 - p0 - esp, altura, esp, vaos.dir or {}, cor, mat)
end

local function luzTeto(pai, l, lat, y, prof)
	local p = caixaL(pai, l, lat - 1.2, lat + 1.2, y - 0.3, y, prof - 1.2, prof + 1.2, Color3.fromRGB(255, 244, 220), MAT.Neon, false, "LuzTeto")
	local luz = Instance.new("PointLight")
	luz.Range = 22
	luz.Brightness = 1.1
	luz.Color = Color3.fromRGB(255, 232, 200)
	luz.Shadows = true
	luz.Parent = p
end

local function prompt(pai: Instance, acao: string, objeto: string, tecla: Enum.KeyCode, nome: string): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = nome
	pp.ActionText = acao
	pp.ObjectText = objeto
	pp.KeyboardKeyCode = tecla
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = pai
	return pp
end

------------------------------------------------------------------------ palmeiras e postes
local palmeiras = {}
local function plantarPalmeira(pai, pos: Vector3, sorte: Random)
	if #palmeiras == 0 then
		return
	end
	local molde = palmeiras[sorte:NextInteger(1, #palmeiras)]
	local m = molde:Clone()
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, sorte:NextNumber(0, math.pi * 2), 0))
	m.Parent = pai
end

local lampadas = {}
local function posteModerno(pai, pos: Vector3, dir: Vector3)
	local alt = 16
	peca(pai, Vector3.new(0.8, alt, 0.8), CFrame.new(pos + Vector3.new(0, alt / 2, 0)), C.metal, MAT.Metal, true)
	local cabeca = CFrame.lookAt(pos + Vector3.new(0, alt, 0) + dir * 2, pos + Vector3.new(0, alt, 0) + dir * 4)
	peca(pai, Vector3.new(0.6, 0.5, 4), CFrame.lookAt(pos + Vector3.new(0, alt, 0) + dir * 1.6, pos + Vector3.new(0, alt, 0) + dir * 4), C.metal, MAT.Metal, false)
	local lente = peca(pai, Vector3.new(1.6, 0.35, 2.4), cabeca * CFrame.new(0, -0.3, -1), Color3.fromRGB(214, 212, 200), MAT.SmoothPlastic, false)
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = 110
	luz.Range = 40
	luz.Brightness = 3
	luz.Color = Color3.fromRGB(255, 226, 180)
	luz.Enabled = false
	luz:AddTag("LuzNoite") -- o cliente só acende as de perto (Cliente/Desempenho.lua)
	luz.Parent = lente
	table.insert(lampadas, { lente = lente, luz = luz })
end

local function atualizarPostes()
	local h = Lighting.ClockTime
	local noite = h < Config.Ruas.luzLigaAntes or h > Config.Ruas.luzLigaDepois
	for _, l in lampadas do
		l.luz.Enabled = noite
		l.lente.Material = if noite then MAT.Neon else MAT.SmoothPlastic
		l.lente.Color = if noite then Color3.fromRGB(255, 236, 200) else Color3.fromRGB(214, 212, 200)
	end
end

------------------------------------------------------------------------ chão e ruas do bairro
local function montarRuas(pai: Instance, sorte: Random)
	local a = B.area
	local P = B.ruas[2].c -- Rua das Palmeiras (x)
	local chao = workspace:FindFirstChild("Chao")
	local grama = caixaM(pai, a[1], a[2], a[3], a[4], CHAO - 4, CHAO, chao and chao.Color or Color3.fromRGB(80, 118, 62), chao and chao.Material or MAT.Grass, true, "ChaoBairro")
	grama.Name = "ChaoBairro"
	local asf = B.asfalto
	local yA = CHAO + 0.4
	local yC = yA + 0.25
	for _, r in B.ruas do
		if r.eixo == "H" then
			caixaM(pai, r.x0, r.x1, r.c - asf, r.c + asf, CHAO, yA, C.asfalto, MAT.Asphalt, true, "Asfalto")
			-- calçadas (abrem no cruzamento com a Rua das Palmeiras)
			for _, s in { -1, 1 } do
				local z0, z1 = r.c + s * asf, r.c + s * B.meiaRua
				for _, t in { { r.x0, P - B.meiaRua }, { P + B.meiaRua, r.x1 } } do
					caixaM(pai, t[1], t[2], math.min(z0, z1), math.max(z0, z1), CHAO, yC, C.calcada, MAT.Concrete, true, "Calcada")
				end
			end
			-- linha branca tracejada no meio
			for x = r.x0 + 4, r.x1 - 8, 14 do
				if x < P - 20 or x > P + 20 then
					caixaM(pai, x, x + 7, r.c - 0.35, r.c + 0.35, yA, yA + 0.03, Color3.new(1, 1, 1), MAT.SmoothPlastic, false)
				end
			end
		else
			caixaM(pai, r.c - asf, r.c + asf, r.z0, r.z1, CHAO, yA, C.asfalto, MAT.Asphalt, true, "Asfalto")
			for _, s in { -1, 1 } do
				local x0, x1 = r.c + s * asf, r.c + s * B.meiaRua
				for _, t in { { r.z0, -B.meiaRua }, { B.meiaRua, r.z1 } } do
					caixaM(pai, math.min(x0, x1), math.max(x0, x1), t[1], t[2], CHAO, yC, C.calcada, MAT.Concrete, true, "Calcada")
				end
			end
			for z = r.z0 + 4, r.z1 - 8, 14 do
				if z < -20 or z > 20 then
					caixaM(pai, r.c - 0.35, r.c + 0.35, z, z + 7, yA, yA + 0.03, Color3.fromRGB(240, 200, 60), MAT.SmoothPlastic, false)
				end
			end
		end
	end
	-- fim da Rua das Palmeiras e da Alameda: guarda-corpo baixo de concreto
	caixaM(pai, B.ruas[1].x1, B.ruas[1].x1 + 2, -17, 17, CHAO, CHAO + 2, C.concreto, MAT.Concrete, true)
	caixaM(pai, P - B.meiaRua, P + B.meiaRua, -314, -312, CHAO, CHAO + 2, C.concreto, MAT.Concrete, true)
	caixaM(pai, P - B.meiaRua, P + B.meiaRua, 312, 314, CHAO, CHAO + 2, C.concreto, MAT.Concrete, true)
	-- portal de entrada "BAIRRO NOBRE" na Alameda
	for _, z in { -15.5, 15.5 } do
		caixaM(pai, 716, 719, z - 1.5, z + 1.5, CHAO, CHAO + 22, C.pedra, MAT.Slate, true)
	end
	local viga = caixaM(pai, 715.5, 719.5, -17, 17, CHAO + 22, CHAO + 26, C.paredeEscura, MAT.Slate, true, "Portal")
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.LightInfluence = 0
		gui.PixelsPerStud = 20
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.Parent = viga
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "✦ BAIRRO NOBRE ✦"
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(240, 200, 90)
		t.Parent = gui
	end
	-- palmeiras e postes nas calçadas
	for x = 660, 950, 36 do
		if x < P - 26 or x > P + 26 then
			for _, s in { -1, 1 } do
				plantarPalmeira(pai, Vector3.new(x, yC, s * 15), sorte)
			end
		end
	end
	for x = 675, 950, 72 do
		if x < P - 26 or x > P + 26 then
			posteModerno(pai, Vector3.new(x, yC, -14.5), Vector3.new(0, 0, 1))
			posteModerno(pai, Vector3.new(x + 36, yC, 14.5), Vector3.new(0, 0, -1))
		end
	end
	for z = -300, 300, 50 do
		if math.abs(z) > 24 then
			posteModerno(pai, Vector3.new(P - 14.5, yC, z), Vector3.new(1, 0, 0))
			posteModerno(pai, Vector3.new(P + 14.5, yC, z + 25), Vector3.new(-1, 0, 0))
		end
	end
	atualizarPostes()
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(atualizarPostes)
end

------------------------------------------------------------------------ placa do lote
local function montarPlaca(pai, l)
	local lat = l.largura / 2 - 7
	caixaL(pai, l, lat - 0.25, lat + 0.25, 0, 7, 3, 3.5, C.metal, MAT.Metal, true)
	local placa = caixaL(pai, l, lat - 3.5, lat + 3.5, 4, 8.5, 2.8, 3.1, Color3.fromRGB(250, 250, 245), MAT.SmoothPlastic, true, "Placa")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z local = para a rua
	gui.LightInfluence = 0.2
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = placa
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BorderSizePixel = 0
	fundo.BackgroundColor3 = Color3.fromRGB(190, 30, 40)
	fundo.Parent = gui
	local function t(nome, y, h, fonte)
		local x = Instance.new("TextLabel")
		x.Name = nome
		x.BackgroundTransparency = 1
		x.Size = UDim2.new(0.92, 0, h, 0)
		x.Position = UDim2.new(0.04, 0, y, 0)
		x.TextScaled = true
		x.Font = fonte
		x.TextColor3 = Color3.new(1, 1, 1)
		x.Parent = fundo
		return x
	end
	t("Titulo", 0.06, 0.36, Enum.Font.GothamBlack)
	t("Linha1", 0.46, 0.22, Enum.Font.GothamBold)
	t("Linha2", 0.72, 0.2, Enum.Font.GothamBold)
	local pp = prompt(placa, "Ver imóvel", "", Enum.KeyCode.E, "VerImovel")
	pp.MaxActivationDistance = 14
	return { parte = placa, fundo = fundo, prompt = pp }
end

local function atualizarPlaca(lote)
	local p = lote.placa
	local tipo = I.tipos[lote.def.tipo]
	if lote.dono then
		p.fundo.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
		local vip = dados[lote.dono] and dados[lote.dono].tipo and I.tipos[dados[lote.dono].tipo].vip
		p.fundo.BackgroundColor3 = if vip then Color3.fromRGB(60, 44, 8) else p.fundo.BackgroundColor3
		p.fundo.Titulo.Text = (if vip then "💎 MANSÃO VIP DE " elseif lote.def.tipo == "mansao" then "MANSÃO DE " else "CASA DE ") .. string.upper(NomeJogador.de(lote.dono))
		p.fundo.Linha1.Text = "Propriedade particular"
		p.fundo.Linha2.Text = "🔒 Só o dono entra"
		p.prompt.Enabled = false
	else
		p.fundo.BackgroundColor3 = Color3.fromRGB(190, 30, 40)
		p.fundo.Titulo.Text = "À VENDA · ALUGA-SE"
		p.fundo.Linha1.Text = ("%s · $%s"):format(tipo.nome, tostring(tipo.preco))
		p.fundo.Linha2.Text = ("Aluguel $%s por dia"):format(tostring(tipo.aluguel))
		p.prompt.Enabled = true
		p.prompt.ObjectText = tipo.nome .. " " .. lote.def.id
	end
	lote.modelo:SetAttribute("Dono", if lote.dono then lote.dono.UserId else 0)
	lote.modelo:SetAttribute("DonoNome", if lote.dono then NomeJogador.de(lote.dono) else "")
end

------------------------------------------------------------------------ porta, cofre e garagem
local function porta(pai, l, lat0, lat1, y0, prof, altura)
	local d = caixaL(pai, l, lat0 + 0.1, lat1 - 0.1, y0, y0 + altura, prof - 0.2, prof + 0.2, C.madeira, MAT.Wood, true, "PortaImovel")
	return d
end

local function cofre(pai, lote, lat, y, prof)
	local l = lote.def
	local corpo = caixaL(pai, l, lat - 1.6, lat + 1.6, y, y + 3.6, prof - 1.4, prof + 1.4, Color3.fromRGB(70, 74, 80), MAT.DiamondPlate, true, "CofreCasa")
	caixaL(pai, l, lat - 0.4, lat + 0.4, y + 1.4, y + 2.2, prof - 1.55, prof - 1.4, Color3.fromRGB(200, 170, 60), MAT.Metal, false)
	local guardar = prompt(corpo, "Guardar dinheiro sujo", "Cofre da casa", Enum.KeyCode.E, "GuardarCofre")
	local pegar = prompt(corpo, "Pegar dinheiro sujo", "Cofre da casa", Enum.KeyCode.F, "PegarCofre")
	pegar.UIOffset = Vector2.new(0, 40)
	guardar.Triggered:Connect(function(player)
		if lote.dono ~= player then
			Remotes.notificar(player, "Esse cofre não é seu.", Remotes.Cores.Vermelho)
			return
		end
		local d = dados[player]
		local cap = I.tipos[d.tipo].cofre
		local bolsa = Estado.getBolsa(player)
		local valor = math.min(bolsa, cap - (d.cofre or 0))
		if valor <= 0 then
			Remotes.notificar(player, if bolsa <= 0 then "Você não tem dinheiro sujo." else "O cofre está cheio.", Remotes.Cores.Vermelho)
			return
		end
		Estado.setBolsa(player, bolsa - valor)
		d.cofre = (d.cofre or 0) + valor
		player:SetAttribute("CofreCasa", d.cofre)
		Remotes.notificar(player, ("🔐 Guardou $%d no cofre ($%d de $%d)."):format(valor, d.cofre, cap), Remotes.Cores.Verde)
	end)
	pegar.Triggered:Connect(function(player)
		if lote.dono ~= player then
			Remotes.notificar(player, "Esse cofre não é seu.", Remotes.Cores.Vermelho)
			return
		end
		local d = dados[player]
		local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
		local valor = math.min(d.cofre or 0, espaco)
		if valor <= 0 then
			Remotes.notificar(player, if (d.cofre or 0) <= 0 then "O cofre está vazio." else "Sua bolsa está cheia.", Remotes.Cores.Vermelho)
			return
		end
		d.cofre -= valor
		Estado.setBolsa(player, Estado.getBolsa(player) + valor)
		player:SetAttribute("CofreCasa", d.cofre)
		Remotes.notificar(player, ("🔐 Pegou $%d do cofre."):format(valor), Remotes.Cores.Verde)
	end)
end

local function promptGaragem(parte: BasePart, lote)
	local pp = prompt(parte, "Tirar veículo", "Garagem", Enum.KeyCode.E, "TirarVeiculo")
	pp.Triggered:Connect(function(player)
		if lote.dono ~= player then
			Remotes.notificar(player, "Essa garagem não é sua.", Remotes.Cores.Vermelho)
			return
		end
		local id = player:GetAttribute("VeiculoAtivo")
		if typeof(id) ~= "string" or id == "" then
			id = string.split(player:GetAttribute("VeiculosComprados") or "", ",")[1]
		end
		if not id or id == "" then
			Remotes.notificar(player, "Você ainda não tem veículo. Compre na 🏎 concessionária.", Remotes.Cores.Vermelho)
			return
		end
		local ok, msg = Veiculos.chamar(player, id)
		Remotes.notificar(player, (if ok then "🚗 " else "") .. tostring(msg), if ok then Remotes.Cores.Verde else Remotes.Cores.Vermelho)
	end)
end

------------------------------------------------------------------------ CASA
local function montarCasa(lote, pai, sorte: Random)
	local l = lote.def
	local pl = B.planta.casa
	local r = pl.corpo
	local y = PISO_ALTURA
	local cor = CORES_CASA[sorte:NextInteger(1, #CORES_CASA)]
	-- piso, entrada de carro, caminho
	caixaL(pai, l, r[1] - 0.5, r[2] + 0.5, 0, y, r[3] - 0.5, r[4] + 0.5, C.pedra, MAT.Concrete, true, "Base")
	caixaL(pai, l, r[1] + 0.5, r[2] - 0.5, y - 0.05, y, r[3] + 0.5, r[4] - 0.5, C.piso, MAT.WoodPlanks, true, "PisoImovel"):SetAttribute("Andar", 1)
	caixaL(pai, l, 2, 7, 0, 0.3, 0, r[3], C.concreto, MAT.Concrete, true)
	local g = pl.garagem
	caixaL(pai, l, g[1], g[2], 0, 0.3, 0, g[4], C.concreto, MAT.Concrete, true, "Entrada")
	-- paredes: porta na frente (lat 2..7), janelas
	local h = 12
	quatroParedes(pai, l, r, y, h, 1, {
		frente = { { 2, 8, 3.5, 8.5, vidro = true }, { 12, 17, 0, 8 }, { 20, 26, 3.5, 8.5, vidro = true } },
		fundo = { { 4, 10, 3.5, 8.5, vidro = true }, { 18, 24, 3.5, 8.5, vidro = true } },
		esq = { { 10, 18, 3.5, 8.5, vidro = true } },
		dir = { { 8, 14, 3.5, 8.5, vidro = true }, { 19, 25, 3.5, 8.5, vidro = true } },
	}, cor, MAT.Plaster)
	local d = porta(pai, l, 2, 7, y, r[3], 8)
	lote.portas = { d }
	-- divisória (sala na frente, quarto atrás) com passagem
	parede(pai, l.cf * CFrame.new(r[1], CHAO + y, -32), r[2] - r[1], h, 0.6, { { 15, 20, 0, 8.5 } }, C.parede, MAT.Plaster)
	-- telhado plano com beiral e marquise na porta
	caixaL(pai, l, r[1] - 1.5, r[2] + 1.5, y + h, y + h + 1, r[3] - 1.5, r[4] + 1.5, C.paredeEscura, MAT.Slate, true, "Telhado")
	caixaL(pai, l, 0, 9, y + 9, y + 9.4, r[3] - 4, r[3], C.paredeEscura, MAT.Slate, true)
	luzTeto(pai, l, 4, y + h, 24)
	luzTeto(pai, l, 4, y + h, 39)
	-- garagem (cobertura sobre 4 colunas)
	for _, c in { { g[1] + 0.6, g[3] + 0.6 }, { g[2] - 0.6, g[3] + 0.6 }, { g[1] + 0.6, g[4] - 0.6 }, { g[2] - 0.6, g[4] - 0.6 } } do
		caixaL(pai, l, c[1] - 0.4, c[1] + 0.4, 0, 10, c[2] - 0.4, c[2] + 0.4, C.metal, MAT.Metal, true)
	end
	caixaL(pai, l, g[1], g[2], 10, 10.6, g[3], g[4], C.paredeEscura, MAT.Slate, true)
	local poste = caixaL(pai, l, g[1] + 0.2, g[1] + 1, 0, 10, g[4] - 3, g[4] - 1, C.metal, MAT.Metal, true, "PainelGaragem")
	promptGaragem(poste, lote)
	cofre(pai, lote, 15, y, 43)
	-- cerca viva dos lados e no fundo, caixa de correio
	local W = l.largura / 2
	caixaL(pai, l, -W + 0.3, -W + 2, 0, 3, 3, l.profundidade - 1, C.sebe, MAT.LeafyGrass, true)
	caixaL(pai, l, W - 2, W - 0.3, 0, 3, 3, l.profundidade - 1, C.sebe, MAT.LeafyGrass, true)
	caixaL(pai, l, -W + 0.3, W - 0.3, 0, 3, l.profundidade - 2, l.profundidade - 0.5, C.sebe, MAT.LeafyGrass, true)
	caixaL(pai, l, 9.5, 10, 0, 3.6, 2, 2.5, C.metal, MAT.Metal, true)
	caixaL(pai, l, 9, 10.5, 3.6, 4.6, 1.6, 3, Color3.fromRGB(40, 60, 120), MAT.Metal, true)
	plantarPalmeira(pai, B.ponto(l, 15, 0, 8), sorte)
	lote.spawn = l.cf * CFrame.new(4, CHAO + y + 3, -24) * CFrame.Angles(0, math.pi, 0)
	lote.areas = {
		{ andar = 1, lat0 = r[1] + 0.6, lat1 = r[2] - 0.6, p0 = r[3] + 0.6, p1 = r[4] - 0.6, y = y },
	}
end

------------------------------------------------------------------------ MANSÃO
local function montarMansao(lote, pai, sorte: Random)
	local l = lote.def
	local pl = B.planta.mansao
	local r = pl.corpo
	local y = PISO_ALTURA
	local h1, h2 = 14, 12 -- pé-direito térreo e superior
	local y2 = y + h1 + 1 -- piso do andar de cima
	local cor = CORES_CASA[sorte:NextInteger(1, 3)]
	caixaL(pai, l, r[1] - 0.5, r[2] + 0.5, 0, y, r[3] - 0.5, r[4] + 0.5, C.pedra, MAT.Concrete, true, "Base")
	caixaL(pai, l, r[1] + 0.5, r[2] - 0.5, y - 0.05, y, r[3] + 0.5, r[4] - 0.5, C.pisoClaro, MAT.Marble, true, "PisoImovel"):SetAttribute("Andar", 1)
	-- térreo: vidro grande na frente, porta dupla, porta de vidro para a piscina atrás
	quatroParedes(pai, l, r, y, h1, 1, {
		frente = { { 4, 22, 1, 12, vidro = true }, { 28, 34, 0, 9.5 }, { 40, 60, 1, 12, vidro = true } },
		fundo = { { 6, 24, 1, 12, vidro = true }, { 28, 34, 0, 9.5 }, { 38, 58, 1, 12, vidro = true } },
		esq = { { 8, 18, 3, 10, vidro = true }, { 26, 36, 3, 10, vidro = true } },
		dir = { { 8, 18, 3, 10, vidro = true }, { 26, 36, 3, 10, vidro = true } },
	}, cor, MAT.Plaster)
	local d1 = porta(pai, l, r[1] + 28, r[1] + 34, y, r[3], 9.5)
	local d2 = porta(pai, l, r[1] + 28, r[1] + 34, y, r[4], 9.5)
	lote.portas = { d1, d2 }
	-- divisória do térreo (cozinha à esquerda, sala à direita)
	parede(pai, l.cf * CFrame.new(-8, CHAO + y, -(r[3] + 0.5)) * CFrame.Angles(0, math.pi / 2, 0), r[4] - r[3] - 1, h1, 0.6, { { 14, 22, 0, 10 } }, C.parede, MAT.Plaster)
	-- escada (encostada na parede da esquerda, sobe de trás para a frente): 15 degraus de 1 stud
	local eLat0, eLat1 = r[1] + 0.6, r[1] + 7
	local topo = r[4] - 4 -- começa aqui e vai para a frente
	for i = 1, 15 do
		caixaL(pai, l, eLat0, eLat1, y, y + i, topo - 2 * i, topo - 2 * (i - 1), C.pedra, MAT.Marble, true, "Degrau")
	end
	local vaoP0, vaoP1 = topo - 30, topo -- vão da escada no piso de cima
	-- piso do andar de cima (com o vão da escada)
	local function laje(a0, a1, p0, p1)
		caixaL(pai, l, a0, a1, y + h1, y2, p0, p1, C.pedra, MAT.Concrete, true, "Laje")
		local piso = caixaL(pai, l, a0, a1, y2 - 0.05, y2 + 0.02, p0, p1, C.piso, MAT.WoodPlanks, true, "PisoImovel")
		piso:SetAttribute("Andar", 2)
	end
	laje(eLat1, r[2] - 0.5, r[3] + 0.5, r[4] - 0.5)
	laje(r[1] + 0.5, eLat1, r[3] + 0.5, vaoP0)
	laje(r[1] + 0.5, eLat1, vaoP1, r[4] - 0.5)
	-- guarda-corpo de vidro em volta do vão
	local gc = caixaL(pai, l, eLat1, eLat1 + 0.3, y2, y2 + 3.5, vaoP0, vaoP1, C.vidro, MAT.Glass, true)
	gc.Transparency = 0.5
	-- andar de cima: paredes, varanda na frente
	quatroParedes(pai, l, r, y2, h2, 1, {
		frente = { { 4, 22, 2, 10, vidro = true }, { 34, 40, 0, 9 }, { 42, 60, 2, 10, vidro = true } },
		fundo = { { 6, 26, 2, 10, vidro = true }, { 34, 58, 2, 10, vidro = true } },
		esq = { { 8, 18, 3, 9, vidro = true }, { 26, 36, 3, 9, vidro = true } },
		dir = { { 8, 18, 3, 9, vidro = true }, { 26, 36, 3, 9, vidro = true } },
	}, cor, MAT.Plaster)
	caixaL(pai, l, r[1] + 30, r[2] + 0.5, y + h1, y2, r[3] - 8, r[3] - 0.5, C.pedra, MAT.Concrete, true, "Varanda")
	local gv = caixaL(pai, l, r[1] + 30, r[2] + 0.5, y2, y2 + 3.5, r[3] - 8, r[3] - 7.7, C.vidro, MAT.Glass, true)
	gv.Transparency = 0.5
	-- quartos em cima: parede ao longo da profundidade e outra atravessada
	parede(pai, l.cf * CFrame.new(-8, CHAO + y2, -(r[3] + 0.5)) * CFrame.Angles(0, math.pi / 2, 0), r[4] - r[3] - 1, h2, 0.6, { { 6, 12, 0, 9 }, { 30, 36, 0, 9 } }, C.parede, MAT.Plaster)
	parede(pai, l.cf * CFrame.new(-8, CHAO + y2, -46), r[2] + 7.5, h2, 0.6, { { 10, 16, 0, 9 } }, C.parede, MAT.Plaster)
	-- telhado com beiral
	caixaL(pai, l, r[1] - 2, r[2] + 2, y2 + h2, y2 + h2 + 1.2, r[3] - 2, r[4] + 2, C.paredeEscura, MAT.Slate, true, "Telhado")
	for _, p in { { -25, 34 }, { 8, 34 }, { -25, 58 }, { 8, 58 } } do
		luzTeto(pai, l, p[1], y + h1, p[2])
		luzTeto(pai, l, p[1] + 6, y2 + h2, p[2])
	end
	-- garagem fechada (2 vagas), frente toda aberta
	local g = pl.garagem
	caixaL(pai, l, g[1], g[2], 0, 0.4, g[3], g[4], C.concreto, MAT.Concrete, true, "PisoGaragem")
	quatroParedes(pai, l, g, 0.4, 11, 1, {
		frente = { { 2, 28, 0, 9.5 } },
	}, cor, MAT.Plaster)
	caixaL(pai, l, g[1] - 1, g[2] + 1, 11.4, 12.4, g[3] - 1, g[4] + 1, C.paredeEscura, MAT.Slate, true)
	luzTeto(pai, l, (g[1] + g[2]) / 2, 11.4, (g[3] + g[4]) / 2)
	local painel = caixaL(pai, l, g[1] + 2, g[1] + 4, 3, 6, g[4] - 1, g[4] - 0.5, Color3.fromRGB(30, 30, 34), MAT.SmoothPlastic, true, "PainelGaragem")
	promptGaragem(painel, lote)
	caixaL(pai, l, g[1] + 2, g[2] - 2, 0, 0.45, 0, g[3], C.concreto, MAT.Concrete, true, "Entrada")
	caixaL(pai, l, r[1] + 28, r[1] + 34, 0, 0.45, 0, r[3], C.pedra, MAT.Slate, true)
	-- piscina elevada atrás, com deck, espreguiçadeiras e palmeiras
	local ps = pl.piscina
	caixaL(pai, l, ps[1] - 5, ps[2] + 5, 0, 2.6, ps[3] - 5, ps[4] + 5, C.pedra, MAT.Slate, true, "Deck")
	caixaL(pai, l, r[1] + 26, r[1] + 36, 0, 1.3, r[4] + 0.5, ps[3] - 5, C.pedra, MAT.Slate, true)
	local agua = caixaL(pai, l, ps[1], ps[2], 2.62, 2.75, ps[3], ps[4], C.agua, MAT.Glass, false, "Agua")
	agua.Transparency = 0.25
	caixaL(pai, l, ps[1], ps[2], 2.3, 2.62, ps[3], ps[4], Color3.fromRGB(80, 190, 230), MAT.SmoothPlastic, true)
	for i = 0, 2 do
		local lat = ps[2] + 2.5
		local banco = Instance.new("Seat")
		banco.Anchored = true
		banco.Size = Vector3.new(3, 1, 6)
		banco.Color = Color3.fromRGB(245, 245, 240)
		banco.Material = MAT.Fabric
		banco.CFrame = l.cf * CFrame.new(lat - 1, CHAO + 3.2, -(ps[3] + 2 + i * 6.5))
		banco.Parent = pai
	end
	plantarPalmeira(pai, B.ponto(l, ps[1] - 3, 2.6, ps[3] - 3), sorte)
	plantarPalmeira(pai, B.ponto(l, ps[2] + 3, 2.6, ps[4] + 3), sorte)
	plantarPalmeira(pai, B.ponto(l, -60, 0, 10), sorte)
	plantarPalmeira(pai, B.ponto(l, 64, 0, 10), sorte)
	cofre(pai, lote, r[2] - 3, y2, r[4] - 3)
	-- cerca viva
	local W = l.largura / 2
	caixaL(pai, l, -W + 0.3, -W + 2.3, 0, 4, 3, l.profundidade - 1, C.sebe, MAT.LeafyGrass, true)
	caixaL(pai, l, W - 2.3, W - 0.3, 0, 4, 3, l.profundidade - 1, C.sebe, MAT.LeafyGrass, true)
	caixaL(pai, l, -W + 0.3, W - 0.3, 0, 4, l.profundidade - 2.5, l.profundidade - 0.5, C.sebe, MAT.LeafyGrass, true)
	lote.spawn = l.cf * CFrame.new(8, CHAO + y + 3, -40) * CFrame.Angles(0, math.pi, 0)
	lote.areas = {
		{ andar = 1, lat0 = r[1] + 7.5, lat1 = r[2] - 0.6, p0 = r[3] + 0.6, p1 = r[4] - 0.6, y = y },
		{ andar = 2, lat0 = eLat1 + 0.5, lat1 = r[2] - 0.6, p0 = r[3] + 0.6, p1 = r[4] - 0.6, y = y2 },
	}
end

-- MANSÃO VIP (exclusiva da loja de Robux, Config.Imoveis.tipos.mansaoVip): enfeites dourados que aparecem
-- no lote de mansão enquanto o dono VIP mora nele (heliponto, letreiro, faixas douradas, tapete vermelho)
local OURO = Color3.fromRGB(255, 196, 40)
local function enfeitarVip(lote, ligar: boolean)
	local velho = lote.modelo:FindFirstChild("VIP")
	if velho then
		velho:Destroy()
	end
	if not ligar or lote.def.tipo ~= "mansao" then
		return
	end
	local l = lote.def
	local pasta = Instance.new("Folder")
	pasta.Name = "VIP"
	local r = B.planta.mansao.corpo
	local y = PISO_ALTURA
	local yTeto = y + 14 + 1 + 12 + 1.2 -- topo do telhado (térreo 14, laje 1, andar 12, telhado 1,2)
	-- faixa dourada em volta do telhado
	for _, f in {
		{ r[1] - 2, r[2] + 2, r[3] - 2, r[3] - 1.4 }, { r[1] - 2, r[2] + 2, r[4] + 1.4, r[4] + 2 },
		{ r[1] - 2, r[1] - 1.4, r[3] - 2, r[4] + 2 }, { r[2] + 1.4, r[2] + 2, r[3] - 2, r[4] + 2 },
	} do
		caixaL(pasta, l, f[1], f[2], yTeto, yTeto + 0.6, f[3], f[4], OURO, MAT.Neon, false)
	end
	-- heliponto no telhado
	local cLat, cP = (r[1] + r[2]) / 2 + 6, (r[3] + r[4]) / 2
	local pad = Instance.new("Part")
	pad.Shape = Enum.PartType.Cylinder
	pad.Anchored = true
	pad.Size = Vector3.new(0.3, 26, 26)
	pad.Color = Color3.fromRGB(45, 48, 54)
	pad.Material = MAT.Concrete
	pad.CFrame = l.cf * CFrame.new(cLat, CHAO + yTeto + 0.15, -cP) * CFrame.Angles(0, 0, math.pi / 2)
	pad.Parent = pasta
	local branco = Color3.fromRGB(245, 245, 245)
	caixaL(pasta, l, cLat - 5, cLat - 3.5, yTeto + 0.3, yTeto + 0.36, cP - 6, cP + 6, branco, MAT.SmoothPlastic, false)
	caixaL(pasta, l, cLat + 3.5, cLat + 5, yTeto + 0.3, yTeto + 0.36, cP - 6, cP + 6, branco, MAT.SmoothPlastic, false)
	caixaL(pasta, l, cLat - 3.5, cLat + 3.5, yTeto + 0.3, yTeto + 0.36, cP - 0.75, cP + 0.75, branco, MAT.SmoothPlastic, false)
	for i = 0, 7 do -- luzes douradas em volta do heliponto
		local a = i * math.pi / 4
		caixaL(pasta, l, cLat + math.cos(a) * 12.5 - 0.4, cLat + math.cos(a) * 12.5 + 0.4, yTeto + 0.3, yTeto + 0.9,
			cP + math.sin(a) * 12.5 - 0.4, cP + math.sin(a) * 12.5 + 0.4, OURO, MAT.Neon, false)
	end
	-- letreiro dourado acima da porta da frente
	local placa = caixaL(pasta, l, r[1] + 18, r[1] + 44, y + 11, y + 13.6, r[3] - 0.9, r[3] - 0.5, Color3.fromRGB(20, 20, 24), MAT.SmoothPlastic, false, "LetreiroVIP")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z local = para a rua
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = placa
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = OURO
	t.Text = "💎 MANSÃO VIP · " .. string.upper(lote.dono and NomeJogador.de(lote.dono) or "")
	t.Parent = gui
	-- tapete vermelho do portão até a porta, com 2 colunas douradas
	caixaL(pasta, l, r[1] + 28.5, r[1] + 33.5, 0.46, 0.52, 0.5, r[3] - 0.5, Color3.fromRGB(170, 20, 30), MAT.Fabric, false)
	for _, lat in { r[1] + 25, r[1] + 37 } do
		caixaL(pasta, l, lat - 0.8, lat + 0.8, 0, 9, r[3] - 3.6, r[3] - 2, OURO, MAT.Foil, true)
		local bola = Instance.new("Part")
		bola.Shape = Enum.PartType.Ball
		bola.Anchored = true
		bola.Size = Vector3.new(2.2, 2.2, 2.2)
		bola.Color = OURO
		bola.Material = MAT.Neon
		bola.CFrame = l.cf * CFrame.new(lat, CHAO + 10, -(r[3] - 2.8))
		bola.Parent = pasta
		local luz = Instance.new("PointLight")
		luz.Color = OURO
		luz.Range = 16
		luz.Brightness = 1.5
		luz.Parent = bola
	end
	-- borda dourada na piscina
	local ps = B.planta.mansao.piscina
	for _, f in { { ps[1], ps[2], ps[3] - 0.4, ps[3] }, { ps[1], ps[2], ps[4], ps[4] + 0.4 }, { ps[1] - 0.4, ps[1], ps[3], ps[4] }, { ps[2], ps[2] + 0.4, ps[3], ps[4] } } do
		caixaL(pasta, l, f[1], f[2], 2.6, 2.9, f[3], f[4], OURO, MAT.Neon, false)
	end
	pasta.Parent = lote.modelo
end

------------------------------------------------------------------------ móveis montados por código
local FEITOS = {}
local function m(pai, tam, pos, cor, mat)
	return peca(pai, tam, CFrame.new(pos), cor, mat, true)
end
function FEITOS.camaCasal(mod)
	m(mod, Vector3.new(7, 1.4, 9), Vector3.new(0, 0.7, 0), C.madeira, MAT.Wood)
	m(mod, Vector3.new(6.8, 1, 8.6), Vector3.new(0, 1.9, 0.1), Color3.fromRGB(245, 245, 240), MAT.Fabric)
	m(mod, Vector3.new(6.9, 0.3, 5.5), Vector3.new(0, 2.5, 1.6), Color3.fromRGB(60, 80, 130), MAT.Fabric)
	m(mod, Vector3.new(2.6, 0.8, 1.6), Vector3.new(-1.7, 2.6, -3.3), Color3.new(1, 1, 1), MAT.Fabric)
	m(mod, Vector3.new(2.6, 0.8, 1.6), Vector3.new(1.7, 2.6, -3.3), Color3.new(1, 1, 1), MAT.Fabric)
	m(mod, Vector3.new(7.4, 5, 0.6), Vector3.new(0, 2.5, -4.6), C.madeira, MAT.Wood)
end
function FEITOS.camaSolteiro(mod)
	m(mod, Vector3.new(4, 1.4, 8), Vector3.new(0, 0.7, 0), C.madeira, MAT.Wood)
	m(mod, Vector3.new(3.8, 1, 7.6), Vector3.new(0, 1.9, 0.1), Color3.fromRGB(245, 245, 240), MAT.Fabric)
	m(mod, Vector3.new(3.9, 0.3, 5), Vector3.new(0, 2.5, 1.3), Color3.fromRGB(170, 60, 60), MAT.Fabric)
	m(mod, Vector3.new(2.6, 0.8, 1.5), Vector3.new(0, 2.6, -2.9), Color3.new(1, 1, 1), MAT.Fabric)
	m(mod, Vector3.new(4.4, 4, 0.5), Vector3.new(0, 2, -4.1), C.madeira, MAT.Wood)
end
function FEITOS.tv(mod)
	m(mod, Vector3.new(8, 2.2, 2.2), Vector3.new(0, 1.1, 0), Color3.fromRGB(40, 40, 44), MAT.Wood)
	m(mod, Vector3.new(1.4, 0.6, 0.8), Vector3.new(0, 2.5, 0), Color3.fromRGB(20, 20, 22), MAT.Metal)
	m(mod, Vector3.new(7.6, 4.4, 0.3), Vector3.new(0, 5, 0), Color3.fromRGB(14, 14, 16), MAT.SmoothPlastic)
	local tela = m(mod, Vector3.new(7.2, 4, 0.05), Vector3.new(0, 5, -0.18), Color3.fromRGB(40, 90, 160), MAT.Neon)
	tela.Transparency = 0.15
end
function FEITOS.tapete(mod)
	m(mod, Vector3.new(10, 0.12, 7), Vector3.new(0, 0.06, 0), Color3.fromRGB(150, 60, 50), MAT.Fabric)
	m(mod, Vector3.new(8.6, 0.14, 5.6), Vector3.new(0, 0.07, 0), Color3.fromRGB(220, 190, 140), MAT.Fabric)
end
function FEITOS.estante(mod)
	m(mod, Vector3.new(6, 8, 1.6), Vector3.new(0, 4, 0), C.madeira, MAT.Wood)
	local cores = { Color3.fromRGB(170, 40, 40), Color3.fromRGB(40, 80, 150), Color3.fromRGB(50, 120, 60), Color3.fromRGB(200, 160, 50) }
	for prat = 0, 2 do
		for i = 0, 7 do
			m(mod, Vector3.new(0.5, 1.6, 1.1), Vector3.new(-2.4 + i * 0.66, 1.4 + prat * 2.5, -0.1), cores[(i + prat) % 4 + 1], MAT.SmoothPlastic)
		end
	end
end
function FEITOS.guardaRoupa(mod)
	m(mod, Vector3.new(7, 9, 2.6), Vector3.new(0, 4.5, 0), Color3.fromRGB(230, 226, 218), MAT.Wood)
	m(mod, Vector3.new(0.1, 8.4, 0.1), Vector3.new(0, 4.5, -1.33), Color3.fromRGB(120, 120, 120), MAT.Metal)
	m(mod, Vector3.new(0.3, 1.6, 0.2), Vector3.new(-0.5, 4.5, -1.4), C.metal, MAT.Metal)
	m(mod, Vector3.new(0.3, 1.6, 0.2), Vector3.new(0.5, 4.5, -1.4), C.metal, MAT.Metal)
end

-- moldes dos móveis em ReplicatedStorage.MoveisImoveis (centro da caixa na origem, chão em y = 0)
local function prepararMoldes()
	moldes = ReplicatedStorage:FindFirstChild("MoveisImoveis") or Instance.new("Folder")
	moldes.Name = "MoveisImoveis"
	moldes:ClearAllChildren()
	local fonte = ServerStorage:FindFirstChild("Moveis")
	for _, item in I.moveis do
		catalogo[item.id] = item
		local mod: Model? = nil
		if item.modelo and fonte and fonte:FindFirstChild(item.modelo) then
			local orig = fonte[item.modelo]
			mod = Instance.new("Model")
			if orig:IsA("Model") then
				for _, c in orig:GetChildren() do
					c:Clone().Parent = mod
				end
			else
				orig:Clone().Parent = mod
			end
		elseif item.feito and FEITOS[item.feito] then
			mod = Instance.new("Model")
			FEITOS[item.feito](mod)
		end
		if mod then
			for _, d in mod:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then
					d:Destroy()
				end
			end
			-- centro da caixa em (0, altura/2, 0): o pé do móvel fica em y = 0
			local cf, tam = mod:GetBoundingBox()
			local alvo = CFrame.new(0, tam.Y / 2, 0)
			for _, d in mod:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = alvo * cf:ToObjectSpace(d.CFrame)
				end
			end
			mod.WorldPivot = CFrame.new()
			mod.Name = item.id
			mod:SetAttribute("Largura", tam.X)
			mod:SetAttribute("Profundidade", tam.Z)
			mod.Parent = moldes
		end
	end
	moldes.Parent = ReplicatedStorage
end

------------------------------------------------------------------------ móveis no lote
local function acharArea(lote, andar: number)
	for _, a in lote.areas do
		if a.andar == andar then
			return a
		end
	end
	return nil
end

-- cabe dentro da área? (caixa girada: usa a meia diagonal do retângulo girado)
local function cabe(a, molde: Model, x: number, z: number, r: number): boolean
	local w, d = molde:GetAttribute("Largura") or 2, molde:GetAttribute("Profundidade") or 2
	local rad = math.rad(r)
	local hx = (math.abs(math.cos(rad)) * w + math.abs(math.sin(rad)) * d) / 2
	local hz = (math.abs(math.sin(rad)) * w + math.abs(math.cos(rad)) * d) / 2
	return x - hx >= a.lat0 - 0.01 and x + hx <= a.lat1 + 0.01 and z - hz >= a.p0 - 0.01 and z + hz <= a.p1 + 0.01
end

local function colocarMovel(lote, mv)
	local molde = moldes:FindFirstChild(mv.id)
	local a = acharArea(lote, mv.a)
	if not molde or not a then
		return
	end
	local mod = molde:Clone()
	mod:PivotTo(lote.def.cf * CFrame.new(mv.x, CHAO + a.y, -mv.z) * CFrame.Angles(0, math.rad(mv.r), 0))
	mod:SetAttribute("Uid", mv.u)
	mod.Parent = lote.pastaMoveis
end

local function publicar(player: Player)
	local d = dados[player]
	player:SetAttribute("ImovelTipo", d and d.tipo or "")
	player:SetAttribute("ImovelComprado", d ~= nil and d.comprado == true)
	player:SetAttribute("ImovelVence", d and d.vence or 0)
	player:SetAttribute("CofreCasa", d and d.cofre or 0)
	player:SetAttribute("ImovelMoveis", d and d.moveis and #d.moveis or 0)
	local lote = nil
	for _, lt in lotes do
		if lt.dono == player then
			lote = lt
		end
	end
	player:SetAttribute("ImovelLote", if lote then lote.def.id else "")
end

local function desocupar(lote)
	enfeitarVip(lote, false)
	lote.dono = nil
	lote.pastaMoveis:ClearAllChildren()
	atualizarPlaca(lote)
end

local function ocupar(player: Player, lote)
	lote.dono = player
	local d = dados[player]
	d.lote = lote.def.id
	lote.pastaMoveis:ClearAllChildren()
	for _, mv in d.moveis or {} do
		colocarMovel(lote, mv)
	end
	enfeitarVip(lote, d.tipo ~= nil and I.tipos[d.tipo].vip == true)
	atualizarPlaca(lote)
	publicar(player)
end

local function loteDe(player: Player)
	for _, lt in lotes do
		if lt.dono == player then
			return lt
		end
	end
	return nil
end

-- acha um lote livre do tipo (prefere o `preferido`)
local function loteLivre(tipo: string, preferido: string?)
	tipo = I.tipos[tipo] and I.tipos[tipo].lote or tipo -- ex.: a Mansão VIP mora num lote de mansão
	if preferido and lotes[preferido] and not lotes[preferido].dono and lotes[preferido].def.tipo == tipo then
		return lotes[preferido]
	end
	for _, l in B.lotes do
		local lt = lotes[l.id]
		if lt and l.tipo == tipo and not lt.dono then
			return lt
		end
	end
	return nil
end

-- aluguel vencido: perde o imóvel; o dinheiro do cofre vai para o esconderijo
local function vencer(player: Player)
	local d = dados[player]
	if not d or not d.tipo or d.comprado then
		return
	end
	local lote = loteDe(player)
	if lote then
		desocupar(lote)
	end
	-- aluguel de imóvel EXCLUSIVO (loja de Robux) acabou: volta para a casa que tinha antes, se tinha
	local antes = d.antes
	d.antes = nil
	if antes and I.tipos[antes.tipo] and (antes.comprado or (antes.vence or 0) > os.time()) then
		local nomeVip = I.tipos[d.tipo].nome
		local limite = I.tipos[antes.tipo].cofre or 0
		if (d.cofre or 0) > limite then
			player:SetAttribute("SujoGuardado", (player:GetAttribute("SujoGuardado") or 0) + (d.cofre - limite))
			d.cofre = limite
		end
		if (I.tipos[antes.tipo].lote or antes.tipo) ~= (I.tipos[d.tipo].lote or d.tipo) then
			d.moveis = {}
		end
		d.tipo, d.comprado, d.vence, d.lote = antes.tipo, antes.comprado, antes.vence, nil
		local novo = loteLivre(d.tipo, nil)
		if novo then
			ocupar(player, novo)
		end
		publicar(player)
		task.spawn(Dados.salvar, player)
		Remotes.notificar(player, ("🏠 O aluguel da %s acabou. Você voltou para a sua %s."):format(nomeVip, string.lower(I.tipos[d.tipo].nome)), Remotes.Cores.Amarelo)
		return
	end
	if (d.cofre or 0) > 0 then
		player:SetAttribute("SujoGuardado", (player:GetAttribute("SujoGuardado") or 0) + d.cofre)
	end
	d.tipo, d.vence, d.cofre, d.lote = nil, nil, 0, nil
	publicar(player)
	Remotes.notificar(player, "🏠 O aluguel da sua casa venceu. O dinheiro do cofre foi para o esconderijo; os móveis ficam guardados.", Remotes.Cores.Vermelho)
end

------------------------------------------------------------------------ ações (remote "Imovel")
local ACOES = {}

local function pertoDaPlaca(player: Player, lote): boolean
	local c = player.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart")
	return raiz ~= nil and (raiz.Position - lote.placa.parte.Position).Magnitude <= I.distanciaCompra
end

local function adquirir(player: Player, loteId, comprar: boolean)
	local d = dados[player]
	if not d then
		return false, "Espere carregar."
	end
	if d.tipo then
		return false, "Você já tem um imóvel. Venda ou encerre o aluguel pelo app 🏠 Casa antes."
	end
	local lote = typeof(loteId) == "string" and lotes[loteId]
	if not lote or lote.dono then
		return false, "Esse imóvel não está disponível."
	end
	if not pertoDaPlaca(player, lote) then
		return false, "Chegue perto da placa do imóvel."
	end
	local tipo = I.tipos[lote.def.tipo]
	local valor = if comprar then tipo.preco else tipo.aluguel
	if Dados.getDinheiro(player) < valor then
		return false, ("Você precisa de $%d no banco."):format(valor)
	end
	Dados.addDinheiro(player, -valor)
	d.tipo = lote.def.tipo
	d.comprado = comprar
	d.vence = if comprar then nil else os.time() + I.diaAluguel
	d.cofre = d.cofre or 0
	ocupar(player, lote)
	task.spawn(Dados.salvar, player)
	return true, if comprar then ("🏠 Parabéns! %s comprada por $%d. Você vai nascer aqui."):format(tipo.nome, valor)
		else ("🏠 %s alugada por 1 dia ($%d). Renove pelo app 🏠 Casa."):format(tipo.nome, valor)
end

function ACOES.comprar(player, loteId)
	return adquirir(player, loteId, true)
end

function ACOES.alugar(player, loteId)
	return adquirir(player, loteId, false)
end

function ACOES.renovar(player)
	local d = dados[player]
	if not d or not d.tipo or d.comprado then
		return false, "Você não tem casa alugada."
	end
	local tipo = I.tipos[d.tipo]
	if tipo.soRobux then
		return false, "Esse imóvel só renova na loja 💎 (Robux)."
	end
	local agora = os.time()
	if (d.vence or agora) - agora > (I.maxDiasAluguel - 1) * I.diaAluguel then
		return false, ("Dá para adiantar no máximo %d dias."):format(I.maxDiasAluguel)
	end
	if Dados.getDinheiro(player) < tipo.aluguel then
		return false, ("Você precisa de $%d no banco."):format(tipo.aluguel)
	end
	Dados.addDinheiro(player, -tipo.aluguel)
	d.vence = math.max(d.vence or agora, agora) + I.diaAluguel
	publicar(player)
	task.spawn(Dados.salvar, player)
	return true, "🏠 Aluguel renovado por mais 1 dia."
end

function ACOES.vender(player)
	local d = dados[player]
	if not d or not d.tipo then
		return false, "Você não tem imóvel."
	end
	if I.tipos[d.tipo].soRobux then
		return false, "A " .. I.tipos[d.tipo].nome .. " é exclusiva (Robux) e não pode ser vendida."
	end
	local valor = 0
	if d.comprado then
		valor = math.floor(I.tipos[d.tipo].preco * I.venda)
		Dados.addDinheiro(player, valor)
	end
	local lote = loteDe(player)
	if lote then
		desocupar(lote)
	end
	-- o dinheiro do cofre volta para a bolsa (passa do limite, como a bolada do banco)
	if (d.cofre or 0) > 0 then
		Estado.setBolsa(player, Estado.getBolsa(player) + d.cofre)
	end
	d.tipo, d.comprado, d.vence, d.cofre, d.lote = nil, nil, nil, 0, nil
	publicar(player)
	task.spawn(Dados.salvar, player)
	return true, if valor > 0 then ("🏠 Imóvel vendido por $%d. O dinheiro do cofre foi para a sua bolsa."):format(valor)
		else "🏠 Aluguel encerrado. O dinheiro do cofre foi para a sua bolsa."
end
ACOES.sair = ACOES.vender

function ACOES.colocar(player, t)
	local d = dados[player]
	local lote = loteDe(player)
	if not d or not lote then
		return false, "Você precisa ter uma casa neste servidor."
	end
	if typeof(t) ~= "table" then
		return false, "Pedido inválido."
	end
	local item = typeof(t.id) == "string" and catalogo[t.id]
	local molde = item and moldes:FindFirstChild(item.id)
	local x, z, r, andar = tonumber(t.x), tonumber(t.z), tonumber(t.r), tonumber(t.a)
	if not item or not molde or not x or not z or not r or not andar then
		return false, "Pedido inválido."
	end
	local a = acharArea(lote, andar)
	if not a then
		return false, "Pedido inválido."
	end
	x, z, r = math.floor(x * 2 + 0.5) / 2, math.floor(z * 2 + 0.5) / 2, (math.floor(r / 15 + 0.5) * 15) % 360
	if not cabe(a, molde, x, z, r) then
		return false, "Não cabe aí: precisa ficar dentro da casa."
	end
	d.moveis = d.moveis or {}
	if #d.moveis >= I.tipos[d.tipo].moveis then
		return false, ("Limite de %d móveis neste imóvel."):format(I.tipos[d.tipo].moveis)
	end
	if Dados.getDinheiro(player) < item.preco then
		return false, ("%s custa $%d no banco."):format(item.nome, item.preco)
	end
	Dados.addDinheiro(player, -item.preco)
	local mv = { u = string.sub(HttpService:GenerateGUID(false), 1, 8), id = item.id, a = andar, x = x, z = z, r = r }
	table.insert(d.moveis, mv)
	colocarMovel(lote, mv)
	publicar(player)
	return true, nil
end

function ACOES.remover(player, uid)
	local d = dados[player]
	local lote = loteDe(player)
	if not d or not lote or typeof(uid) ~= "string" then
		return false, "Pedido inválido."
	end
	for i, mv in d.moveis or {} do
		if mv.u == uid then
			table.remove(d.moveis, i)
			local item = catalogo[mv.id]
			local volta = item and math.floor(item.preco * I.reembolsoMovel) or 0
			Dados.addDinheiro(player, volta)
			for _, m in lote.pastaMoveis:GetChildren() do
				if m:GetAttribute("Uid") == uid then
					m:Destroy()
				end
			end
			publicar(player)
			return true, nil
		end
	end
	return false, "Móvel não encontrado."
end

function ACOES.info(player)
	local d = dados[player]
	local lote = loteDe(player)
	if not d or not d.tipo then
		return true, nil
	end
	return true, {
		tipo = d.tipo,
		comprado = d.comprado == true,
		resta = if d.vence then d.vence - os.time() else nil,
		cofre = d.cofre or 0,
		moveis = d.moveis and #d.moveis or 0,
		lote = lote and lote.def.id,
		pos = lote and lote.spawn.Position,
	}
end

------------------------------------------------------------------------ loja de Robux (Sistemas/LojaRobux.lua)
-- pode receber este tipo de imóvel? (não deixa comprar o que já tem nem "rebaixar" a Mansão VIP)
function Imoveis.podeRobux(player: Player, tipo: string): (boolean, string?)
	local d = dados[player]
	if not d then
		return false, "Espere carregar."
	end
	if not I.tipos[tipo] then
		return false, "Imóvel inválido."
	end
	if d.tipo == tipo and d.comprado then
		return false, "Você já tem " .. I.tipos[tipo].nome .. "."
	end
	if d.tipo and I.tipos[d.tipo].vip and not I.tipos[tipo].vip then
		return false, "Você já tem a " .. I.tipos[d.tipo].nome .. " (melhor que essa)."
	end
	if tipo == "casa" and d.tipo == "mansao" and d.comprado then
		return false, "Você já tem uma mansão."
	end
	return true, nil
end

-- dá o imóvel comprado com Robux: troca o que tinha (o cofre vai junto; móveis de outro tamanho de casa voltam em $).
-- `ate` (os.time) = ALUGADO pela loja de Robux até essa hora; quando vence, volta para a casa de antes (d.antes).
function Imoveis.darPorRobux(player: Player, tipo: string, ate: number?): (boolean, string)
	local pode, motivo = Imoveis.podeRobux(player, tipo)
	if not pode then
		return false, motivo or "Não deu."
	end
	local d = dados[player]
	if d.tipo == tipo then
		-- já mora nela: só estende o aluguel ou vira dona para sempre
		if ate then
			d.vence = math.max(d.vence or 0, ate)
		else
			d.comprado, d.vence, d.antes = true, nil, nil
		end
		publicar(player)
		task.spawn(Dados.salvar, player)
		return true, if ate then ("🏠 %s: aluguel estendido."):format(I.tipos[tipo].nome) else ("🏠 %s agora é sua para sempre!"):format(I.tipos[tipo].nome)
	end
	if ate then
		d.antes = if d.tipo and not I.tipos[d.tipo].soRobux then { tipo = d.tipo, comprado = d.comprado, vence = d.vence } else nil
	else
		d.antes = nil
	end
	local loteAntes = d.tipo and (I.tipos[d.tipo].lote or d.tipo)
	local loteNovo = I.tipos[tipo].lote or tipo
	local atual = loteDe(player)
	if atual then
		desocupar(atual)
	end
	if loteAntes and loteAntes ~= loteNovo and #(d.moveis or {}) > 0 then
		local volta = 0
		for _, mv in d.moveis do
			local item = catalogo[mv.id]
			volta += item and item.preco or 0
		end
		d.moveis = {}
		Dados.addDinheiro(player, volta)
	end
	d.tipo, d.comprado, d.vence = tipo, ate == nil, ate
	d.cofre = d.cofre or 0
	local novo = loteLivre(tipo, if loteAntes == loteNovo then d.lote else nil)
	if novo then
		ocupar(player, novo)
	else
		d.lote = nil
	end
	publicar(player)
	task.spawn(Dados.salvar, player)
	return true, if novo then ("🏠 %s é sua! Você vai nascer nela."):format(I.tipos[tipo].nome)
		else ("🏠 %s é sua! Todas estão ocupadas neste servidor: ela aparece no próximo."):format(I.tipos[tipo].nome)
end

-- SUPORTE/TESTES (LojaRobux.definirAluguel): muda o fim do aluguel do imóvel exclusivo; se já passou, vence agora
function Imoveis.encerrarAluguelRobux(player: Player, ate: number)
	local d = dados[player]
	if not d or not d.tipo or d.comprado or not I.tipos[d.tipo].soRobux then
		return
	end
	d.vence = ate
	if ate <= os.time() then
		vencer(player)
	else
		publicar(player)
	end
end

------------------------------------------------------------------------ jogador
function Imoveis.carregar(player: Player, salvo)
	local d = { tipo = nil, comprado = false, vence = nil, cofre = 0, moveis = {}, lote = nil }
	if typeof(salvo) == "table" then
		d.tipo = if typeof(salvo.tipo) == "string" and I.tipos[salvo.tipo] then salvo.tipo else nil
		d.comprado = salvo.comprado == true
		d.vence = if typeof(salvo.vence) == "number" then salvo.vence else nil
		d.cofre = if typeof(salvo.cofre) == "number" then math.max(0, math.floor(salvo.cofre)) else 0
		d.moveis = if typeof(salvo.moveis) == "table" then salvo.moveis else {}
		d.lote = if typeof(salvo.lote) == "string" then salvo.lote else nil
		d.antes = if typeof(salvo.antes) == "table" and typeof(salvo.antes.tipo) == "string" then salvo.antes else nil
	end
	dados[player] = d
	if d.tipo and not d.comprado and (not d.vence or d.vence <= os.time()) then
		task.defer(vencer, player)
		publicar(player)
		return
	end
	if d.tipo then
		local lote = loteLivre(d.tipo, d.lote)
		if lote then
			ocupar(player, lote)
		else
			task.delay(8, function()
				if player.Parent then
					Remotes.notificar(player, ("🏠 Todas as %ss deste servidor estão ocupadas: a sua não aparece aqui."):format(string.lower(I.tipos[d.tipo].nome)), Remotes.Cores.Amarelo)
				end
			end)
		end
	end
	publicar(player)
end

function Imoveis.iniciar()
	local chao = workspace:FindFirstChild("Chao")
	if chao and chao:IsA("BasePart") then
		CHAO = chao.Position.Y + chao.Size.Y / 2
	end
	local arvores = ServerStorage:FindFirstChild("ArvoresReais")
	if arvores then
		for _, a in arvores:GetChildren() do
			if a:GetAttribute("Uso") == "praia" then
				table.insert(palmeiras, a)
			end
		end
	end
	prepararMoldes()

	local velho = workspace:FindFirstChild("BairroNobre")
	if velho then
		velho:Destroy()
	end
	pastaBairro = Instance.new("Folder")
	pastaBairro.Name = "BairroNobre"
	pastaBairro.Parent = workspace
	local sorte = Random.new(20261204)
	local ruas = Instance.new("Folder")
	ruas.Name = "Ruas"
	montarRuas(ruas, sorte)
	ruas.Parent = pastaBairro
	local pastaLotes = Instance.new("Folder")
	pastaLotes.Name = "Lotes"
	pastaLotes.Parent = pastaBairro
	for _, l in B.lotes do
		local modelo = Instance.new("Model")
		modelo.Name = "Lote_" .. l.id
		modelo:SetAttribute("Lote", l.id)
		modelo:SetAttribute("Tipo", l.tipo)
		local lote = { def = l, modelo = modelo, dono = nil }
		local pastaMoveis = Instance.new("Folder")
		pastaMoveis.Name = "Moveis"
		pastaMoveis.Parent = modelo
		lote.pastaMoveis = pastaMoveis
		if l.tipo == "mansao" then
			montarMansao(lote, modelo, sorte)
		else
			montarCasa(lote, modelo, sorte)
		end
		lote.placa = montarPlaca(modelo, l)
		for _, a in lote.areas do -- onde cabem móveis (o modo decorar do cliente confere antes de pedir)
			modelo:SetAttribute("Area" .. a.andar, ("%g,%g,%g,%g"):format(a.lat0, a.lat1, a.p0, a.p1))
		end
		modelo.WorldPivot = l.cf
		lotes[l.id] = lote
		atualizarPlaca(lote)
		modelo.Parent = pastaLotes
		task.wait()
	end

	Dados.registrar("Imovel", function(player)
		local d = dados[player]
		if not d then
			return nil
		end
		return { tipo = d.tipo, comprado = d.comprado, vence = d.vence, cofre = d.cofre, moveis = d.moveis, lote = d.lote, antes = d.antes }
	end)
	Remotes.Imovel.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false, "Pedido inválido."
		end
		local ok, msg = f(player, arg)
		if acao ~= "info" and msg then
			Remotes.notificar(player, msg, if ok then Remotes.Cores.Verde else Remotes.Cores.Vermelho)
		end
		return ok, msg
	end
	-- nasce em casa
	local function aoPersonagem(player: Player, personagem: Model)
		task.wait(0.15)
		local lote = loteDe(player)
		if lote and personagem.Parent then
			AntiCheat.liberar(player, 3)
			personagem:PivotTo(lote.spawn)
		end
	end
	local function aoEntrar(player: Player)
		player.CharacterAdded:Connect(function(c)
			aoPersonagem(player, c)
		end)
	end
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		aoEntrar(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local lote = loteDe(player)
		task.delay(10, function() -- o salvamento ainda lê os dados
			dados[player] = nil
			if lote and lote.dono == player then
				desocupar(lote)
			end
		end)
	end)
	-- aluguel vencendo
	task.spawn(function()
		while true do
			task.wait(30)
			local agora = os.time()
			for player, d in dados do
				if player.Parent and d.tipo and not d.comprado and d.vence and d.vence <= agora then
					vencer(player)
				end
			end
		end
	end)
	print(("[Imoveis] Bairro Nobre pronto: %d lotes."):format(#B.lotes))
end

return Imoveis
