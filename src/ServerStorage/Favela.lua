--[[
	COMUNIDADES / BAIRROS POBRES (pedido do Felipe, 05/12/2026: "um bairro pobre ou mais de um, área pobre na cidade,
	lá vai ter mais coisas para roubar, vai ter lugar para comprar e revender nos bairros nobres").

	As áreas vêm da lista "favelas" do MapaCidade (gerar_cidade.py: FAVELAS = quarteirões inteiros sem casa nem loja); o resto
	(becos largos, banca do fornecedor, áreas livres, campinho, pichações) em Config.Favelas.comunidades[id].
	Montado por código no Play (Main, depois do RuasReais e antes dos Outdoors e do Gramado):
	- chão de terra com becos de concreto: 2 becos largos cortando a comunidade e becos estreitos entre as quadras;
	- quadras com 2 fileiras de barracos (costas com costas), cada barraco virado para o beco da frente, com vielas
	  de 3,5 studs atravessando a quadra de vez em quando;
	- barracos de tijolo sem reboco ou pintados, 1 a 3 andares (o de cima às vezes recuado ou "puxadinho"), laje com
	  caixa d'água azul, antena, varal, mureta, ferro aparente; porta, janelas, degrau, toldo; pichação nas paredes;
	- postes de madeira nos cruzamentos dos becos com FIOS (Beam) e "gatos" até as lajes;
	- lixo (sacos, entulho, pneus, sofá velho, carcaça de carro), campinho de terra com traves;
	- BARRACOS ABERTOS (Config.Favelas.barracosAbertos por comunidade): dá para entrar; Model com "Piso" + "Visual",
	  atributo TipoSaque = "Barraco" e tag "LugarSaque" → o Saque.lua põe caixa e baú (Config.Caixas.tipos.Barraco);
	- a BANCA do fornecedor de contrabando (peça "Fornecedor<id>", tag "BancaFornecedor"): o Contrabando.lua põe o
	  NPC e liga a loja.
	Nada aqui bloqueia os prédios do jogo (MapaCidade.areasJogo + Config.Favelas.margemJogo, e as áreas `livres`), e
	todo barraco confere se o lugar está vazio no mundo antes (não cobre poste, árvore, caçamba...).
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)
local MapaCidade = require(ReplicatedStorage.MapaCidade)

local Favela = {}

local F = Config.Favelas
local TOPO_CHAO = 0.1 -- topo do chão de terra (o workspace.Chao tem o topo em 0)
local TOPO_BECO = 0.18
local ESP = 0.7 -- parede dos barracos abertos

local COR_TIJOLO = { Color3.fromRGB(176, 98, 62), Color3.fromRGB(160, 86, 54), Color3.fromRGB(190, 112, 74), Color3.fromRGB(150, 92, 66) }
local COR_PINTURA = {
	Color3.fromRGB(120, 160, 200), Color3.fromRGB(215, 140, 150), Color3.fromRGB(222, 190, 110), Color3.fromRGB(130, 176, 120),
	Color3.fromRGB(212, 206, 194), Color3.fromRGB(160, 140, 192), Color3.fromRGB(230, 150, 90), Color3.fromRGB(110, 180, 175),
}
local COR_LAJE = Color3.fromRGB(150, 148, 142)
local COR_PORTA = { Color3.fromRGB(70, 50, 38), Color3.fromRGB(40, 70, 120), Color3.fromRGB(120, 40, 40), Color3.fromRGB(60, 62, 66), Color3.fromRGB(30, 110, 70) }

local rng = Random.new(F.semente or 1)

------------------------------------------------------------------------ peças
local function peca(pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, colide: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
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

local function cilindro(pai: Instance, a: Vector3, b: Vector3, diametro: number, cor: Color3, material: Enum.Material?, colide: boolean?): Part
	local d = (b - a).Magnitude
	-- o eixo do cilindro do Roblox é o X da peça
	local p = peca(pai, Vector3.new(d, diametro, diametro), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), cor, material, colide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function sortear<T>(lista: { T }): T
	return lista[rng:NextInteger(1, #lista)]
end

local function variar(c: Color3, v: number): Color3
	local d = rng:NextNumber(-v, v)
	return Color3.new(math.clamp(c.R + d, 0, 1), math.clamp(c.G + d, 0, 1), math.clamp(c.B + d, 0, 1))
end

-- caixa {x0, x1, z0, z1}
local function cruza(a, b): boolean
	return a[1] < b[2] and a[2] > b[1] and a[3] < b[4] and a[4] > b[3]
end

------------------------------------------------------------------------ fios
local function anexo(parte: BasePart, pos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parte
	-- eixo X para BAIXO: CurveSize0 > 0 e CurveSize1 < 0 fazem o fio embarrigar (igual ao RuasReais)
	a.WorldCFrame = CFrame.fromMatrix(pos, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
	return a
end

local function fio(pai: Instance, a0: Attachment, a1: Attachment)
	local dist = (a0.WorldPosition - a1.WorldPosition).Magnitude
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	local flecha = math.clamp(dist * 0.07, 0.3, 3)
	b.CurveSize0 = flecha
	b.CurveSize1 = -flecha
	b.Width0 = 0.1
	b.Width1 = 0.1
	b.Segments = 10
	b.FaceCamera = true
	b.Color = ColorSequence.new(Color3.fromRGB(22, 22, 24))
	b.Transparency = NumberSequence.new(0)
	b.Parent = pai
end

------------------------------------------------------------------------ pichação
local function pichar(pai: Instance, parede: BasePart, face: Enum.NormalId, textos: { string })
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 1
	g.MaxDistance = 220
	g.Adornee = parede
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.8, 0.32)
	t.Position = UDim2.fromScale(rng:NextNumber(0.03, 0.17), rng:NextNumber(0.35, 0.6))
	t.Rotation = rng:NextNumber(-6, 6)
	t.Font = Enum.Font.PermanentMarker
	t.TextScaled = true
	t.Text = sortear(textos)
	t.TextColor3 = sortear({ Color3.fromRGB(20, 20, 22), Color3.fromRGB(200, 30, 40), Color3.fromRGB(30, 60, 170), Color3.fromRGB(240, 240, 240), Color3.fromRGB(30, 140, 60) })
	t.Parent = g
	g.Parent = pai
end

------------------------------------------------------------------------ barraco fechado (não dá para entrar)
-- b = { x, z, w, d, frente (1 = +Z, -1 = -Z), andares }
local function enfeitarLaje(m: Model, topo: number, cx: number, cz: number, w: number, d: number, frente: number, tijolo: boolean, cor: Color3, semLaje: boolean?)
	-- laje um pouco maior que a parede (o barraco aberto de 1 andar já tem o "Teto")
	if not semLaje then
		peca(m, Vector3.new(w + 0.5, 0.5, d + 0.5), CFrame.new(cx, topo + 0.25, cz), variar(COR_LAJE, 0.03), Enum.Material.Concrete)
	end
	local y = topo + 0.5
	if rng:NextNumber() < 0.6 then -- caixa d'água azul
		local px = cx + rng:NextNumber(-w / 2 + 2, w / 2 - 2)
		local pz = cz - frente * rng:NextNumber(0, d / 2 - 2)
		local c = cilindro(m, Vector3.new(px, y, pz), Vector3.new(px, y + 2.6, pz), 3.2, Color3.fromRGB(35, 85, 175), Enum.Material.SmoothPlastic)
		c.Name = "CaixaDagua"
		peca(m, Vector3.new(2.6, 0.3, 2.6), CFrame.new(px, y + 2.75, pz), Color3.fromRGB(30, 70, 150), Enum.Material.SmoothPlastic, false)
	end
	if rng:NextNumber() < 0.3 then -- mureta em volta da laje
		local h = 1.3
		local corM = if tijolo then cor else sortear(COR_TIJOLO)
		peca(m, Vector3.new(w + 0.5, h, 0.4), CFrame.new(cx, y + h / 2, cz + (d / 2) * frente), corM, Enum.Material.Brick)
		peca(m, Vector3.new(w + 0.5, h, 0.4), CFrame.new(cx, y + h / 2, cz - (d / 2) * frente), corM, Enum.Material.Brick)
		peca(m, Vector3.new(0.4, h, d + 0.5), CFrame.new(cx - w / 2, y + h / 2, cz), corM, Enum.Material.Brick)
		peca(m, Vector3.new(0.4, h, d + 0.5), CFrame.new(cx + w / 2, y + h / 2, cz), corM, Enum.Material.Brick)
	elseif rng:NextNumber() < 0.4 then -- ferro aparente (a obra vai continuar um dia)
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local p = Vector3.new(cx + s[1] * (w / 2 - 0.4), y, cz + s[2] * (d / 2 - 0.4))
			cilindro(m, p, p + Vector3.new(0, rng:NextNumber(1.5, 3), 0), 0.18, Color3.fromRGB(110, 60, 40), Enum.Material.CorrodedMetal, false)
		end
	end
	if rng:NextNumber() < 0.22 then -- antena parabólica
		local p = Vector3.new(cx + rng:NextNumber(-w / 2 + 1, w / 2 - 1), y, cz + rng:NextNumber(-d / 2 + 1, d / 2 - 1))
		cilindro(m, p, p + Vector3.new(0, 1.6, 0), 0.15, Color3.fromRGB(120, 120, 125), Enum.Material.Metal, false)
		local prato = peca(m, Vector3.new(0.2, 1.8, 1.8), CFrame.new(p + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(25)),
			Color3.fromRGB(225, 225, 225), Enum.Material.SmoothPlastic, false)
		prato.Shape = Enum.PartType.Cylinder
	end
	if rng:NextNumber() < 0.18 and w > 8 then -- varal com roupa
		local z = cz + rng:NextNumber(-d / 4, d / 4)
		local a, b = Vector3.new(cx - w / 2 + 0.8, y, z), Vector3.new(cx + w / 2 - 0.8, y, z)
		cilindro(m, a, a + Vector3.new(0, 3, 0), 0.15, Color3.fromRGB(90, 90, 95), Enum.Material.Metal, false)
		cilindro(m, b, b + Vector3.new(0, 3, 0), 0.15, Color3.fromRGB(90, 90, 95), Enum.Material.Metal, false)
		cilindro(m, a + Vector3.new(0, 2.9, 0), b + Vector3.new(0, 2.9, 0), 0.05, Color3.fromRGB(200, 200, 200), Enum.Material.SmoothPlastic, false)
		local n = math.floor((w - 2) / 1.6)
		for i = 1, n do
			if rng:NextNumber() < 0.7 then
				local x = a.X + i * (w - 1.6) / (n + 1)
				local alt = rng:NextNumber(0.8, 1.6)
				peca(m, Vector3.new(rng:NextNumber(0.8, 1.3), alt, 0.05), CFrame.new(x, y + 2.9 - alt / 2, z), sortear(COR_PINTURA), Enum.Material.Fabric, false)
			end
		end
	end
end

local function janela(m: Model, cf: CFrame)
	peca(m, Vector3.new(2.6, 2.4, 0.15), cf, Color3.fromRGB(32, 34, 40), Enum.Material.SmoothPlastic, false)
	if rng:NextNumber() < 0.45 then -- grade
		for i = -1, 1 do
			peca(m, Vector3.new(0.12, 2.4, 0.12), cf * CFrame.new(i * 0.75, 0, -0.12), Color3.fromRGB(60, 60, 64), Enum.Material.Metal, false)
		end
	elseif rng:NextNumber() < 0.5 then -- cortina
		peca(m, Vector3.new(1.2, 2.2, 0.05), cf * CFrame.new(-0.6, 0, -0.05), sortear(COR_PINTURA), Enum.Material.Fabric, false)
	end
end

-- portas, janelas e enfeites da FRENTE de um andar (frente = 1 → a fachada olha para +Z)
local function fachada(m: Model, cx: number, cz: number, w: number, d: number, frente: number, y0: number, andar: number, terreo: boolean)
	local zf = cz + frente * (d / 2 + 0.08)
	local giro = if frente > 0 then CFrame.Angles(0, math.rad(180), 0) else CFrame.new()
	local base = CFrame.new(cx, y0, zf) * giro -- -Z local = para fora
	if terreo then
		local px = rng:NextNumber(-w / 2 + 2.2, w / 2 - 2.2)
		peca(m, Vector3.new(3.4, 6.6, 0.15), base * CFrame.new(px, 3.3, 0), sortear(COR_PORTA),
			if rng:NextNumber() < 0.5 then Enum.Material.Metal else Enum.Material.WoodPlanks, false)
		peca(m, Vector3.new(4, 0.4, 1.2), CFrame.new(cx, 0, zf) * giro * CFrame.new(px, TOPO_CHAO + 0.2, -0.6), variar(COR_LAJE, 0.04), Enum.Material.Concrete)
		if rng:NextNumber() < 0.3 then -- toldo de lona por cima da porta
			peca(m, Vector3.new(4.6, 0.15, 1.8), base * CFrame.new(px, 7.1, -0.9) * CFrame.Angles(math.rad(-12), 0, 0),
				sortear(COR_PINTURA), Enum.Material.Fabric, false)
		end
		-- janela do outro lado da porta
		local jx = if px > 0 then rng:NextNumber(-w / 2 + 1.8, math.max(-w / 2 + 1.8, px - 3.6)) else rng:NextNumber(math.min(w / 2 - 1.8, px + 3.6), w / 2 - 1.8)
		if math.abs(jx - px) > 3.2 then
			janela(m, base * CFrame.new(jx, 4.4, 0))
		end
		if rng:NextNumber() < 0.15 then -- ar-condicionado velho
			peca(m, Vector3.new(2.2, 1.4, 1.2), base * CFrame.new(jx, 6.6, -0.6), Color3.fromRGB(210, 210, 205), Enum.Material.SmoothPlastic, false)
		end
	else
		local n = if w > 11 then 2 else 1
		for i = 1, n do
			local jx = if n == 1 then rng:NextNumber(-1, 1) else (i - 1.5) * w * 0.5
			janela(m, base * CFrame.new(jx, andar * 0.55, 0))
		end
	end
end

local function barracoFechado(pai: Instance, b, textos: { string }): Model
	local m = Instance.new("Model")
	m.Name = "Barraco"
	local A = F.andar
	local y = TOPO_CHAO
	local cx, cz, w, d = b.x, b.z, b.w, b.d
	local corBase = nil
	local tijoloBase = false
	local topoParte = nil
	for i = 1, b.andares do
		local tijolo = rng:NextNumber() < (if i == 1 then 0.55 else 0.75)
		local cor = if tijolo then variar(sortear(COR_TIJOLO), 0.03) else variar(sortear(COR_PINTURA), 0.03)
		if i > 1 then
			-- o andar de cima às vezes é menor (recuado) ou avança sobre o beco ("puxadinho")
			local r = rng:NextNumber()
			if r < 0.35 then
				local nw = w - rng:NextNumber(1, math.min(4, w - 7))
				cx += rng:NextNumber(-(w - nw) / 2, (w - nw) / 2)
				w = nw
				local nd = d - rng:NextNumber(0, 2)
				cz -= b.frente * (d - nd) / 2
				d = nd
			elseif r < 0.5 then
				d += 1.2
				cz += b.frente * 0.6
			end
		end
		local corpo = peca(m, Vector3.new(w, A, d), CFrame.new(cx, y + A / 2, cz), cor, if tijolo then Enum.Material.Brick else Enum.Material.Plaster)
		corpo.Name = if i == 1 then "Terreo" else "Andar" .. i
		if i == 1 then
			corBase, tijoloBase = cor, tijolo
			if rng:NextNumber() < 0.16 then
				pichar(m, corpo, if b.frente > 0 then Enum.NormalId.Back else Enum.NormalId.Front, textos)
			end
		end
		fachada(m, cx, cz, w, d, b.frente, y, A, i == 1)
		y += A
		if i < b.andares then
			-- laje entre os andares aparece como uma faixa de concreto
			peca(m, Vector3.new(w + 0.3, 0.35, d + 0.3), CFrame.new(cx, y, cz), variar(COR_LAJE, 0.03), Enum.Material.Concrete)
		end
		topoParte = corpo
	end
	enfeitarLaje(m, y, cx, cz, w, d, b.frente, tijoloBase, corBase :: Color3)
	m.PrimaryPart = topoParte
	m:SetAttribute("Topo", y)
	m.Parent = pai
	return m
end

------------------------------------------------------------------------ barraco aberto (dá para entrar; caixa e baú)
local function parede(pai: Instance, cf: CFrame, comp: number, alt: number, cor: Color3, mat: Enum.Material, vao: { x: number, l: number, a: number }?)
	-- cf = meio da BASE da parede, X ao longo dela
	if not vao then
		peca(pai, Vector3.new(comp, alt, ESP), cf * CFrame.new(0, alt / 2, 0), cor, mat)
		return
	end
	local a, b = vao.x - vao.l / 2, vao.x + vao.l / 2
	peca(pai, Vector3.new(a + comp / 2, alt, ESP), cf * CFrame.new((-comp / 2 + a) / 2, alt / 2, 0), cor, mat)
	peca(pai, Vector3.new(comp / 2 - b, alt, ESP), cf * CFrame.new((b + comp / 2) / 2, alt / 2, 0), cor, mat)
	peca(pai, Vector3.new(vao.l, alt - vao.a, ESP), cf * CFrame.new(vao.x, vao.a + (alt - vao.a) / 2, 0), cor, mat)
end

local function barracoAberto(pai: Instance, b, numero: number, idFavela: string, textos: { string }, mercado: boolean?): Model
	local m = Instance.new("Model")
	m.Name = ("Barraco_%s_%d"):format(idFavela, numero)
	local visual = Instance.new("Model")
	visual.Name = "Visual"
	visual.Parent = m
	local moveis = Instance.new("Model")
	moveis.Name = "Moveis"
	moveis.Parent = m
	local A = F.andar
	local cx, cz, w, d, fr = b.x, b.z, b.w, b.d, b.frente
	local tijolo = rng:NextNumber() < 0.6
	local cor = if tijolo then variar(sortear(COR_TIJOLO), 0.03) else variar(sortear(COR_PINTURA), 0.03)
	local mat = if tijolo then Enum.Material.Brick else Enum.Material.Plaster
	local giro = if fr > 0 then CFrame.Angles(0, math.rad(180), 0) else CFrame.new()
	local centro = CFrame.new(cx, TOPO_CHAO, cz) * giro -- -Z local = frente (beco)
	-- chão de cimento queimado e teto
	local CH = 0.4
	peca(visual, Vector3.new(w, CH, d), centro * CFrame.new(0, CH / 2, 0), Color3.fromRGB(120, 118, 112), Enum.Material.Concrete).Name = "ChaoDentro"
	peca(visual, Vector3.new(w + 0.5, 0.5, d + 0.5), centro * CFrame.new(0, A + 0.25, 0), variar(COR_LAJE, 0.03), Enum.Material.Concrete).Name = "Teto"
	-- paredes: porta na frente, janela nos fundos
	local px = rng:NextNumber(-w / 2 + 3, w / 2 - 3)
	parede(visual, centro * CFrame.new(0, 0, -d / 2 + ESP / 2), w, A, cor, mat, { x = px, l = 4.2, a = 7 })
	parede(visual, centro * CFrame.new(0, 0, d / 2 - ESP / 2), w, A, cor, mat, nil)
	parede(visual, centro * CFrame.new(-w / 2 + ESP / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0), d - 2 * ESP, A, cor, mat, nil)
	parede(visual, centro * CFrame.new(w / 2 - ESP / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0), d - 2 * ESP, A, cor, mat, nil)
	-- porta de metal escancarada (encostada na parede de dentro)
	peca(visual, Vector3.new(0.15, 6.6, 3.6), centro * CFrame.new(px - 2.2, 3.3 + CH, -d / 2 + ESP + 1.9), sortear(COR_PORTA), Enum.Material.Metal, false)
	local fundoParede = peca(visual, Vector3.new(w - 2 * ESP, A - 1, 0.1), centro * CFrame.new(0, (A - 1) / 2 + 0.5, d / 2 - ESP - 0.05),
		cor, mat, false) -- (só para a pichação de dentro)
	fundoParede.Transparency = 1
	if rng:NextNumber() < 0.6 then
		pichar(visual, fundoParede, Enum.NormalId.Front, textos)
	end
	-- andares de cima fechados (de fora parece um barraco igual aos outros)
	local y = TOPO_CHAO + A + 0.5
	for i = 2, b.andares do
		local c2 = if rng:NextNumber() < 0.75 then variar(sortear(COR_TIJOLO), 0.03) else variar(sortear(COR_PINTURA), 0.03)
		peca(visual, Vector3.new(w, A, d), CFrame.new(cx, y + A / 2, cz), c2, Enum.Material.Brick)
		y += A
	end
	if b.andares == 1 then
		enfeitarLaje(m, TOPO_CHAO + A, cx, cz, w, d, fr, tijolo, cor, true)
	else
		enfeitarLaje(m, y, cx, cz, w, d, fr, tijolo, cor)
		y += 0.5
	end
	-- móveis velhos (encostados nas paredes, o meio fica livre para as caixas)
	local yc = TOPO_CHAO + CH
	local fundo = d / 2 - ESP - 0.1
	local lado = w / 2 - ESP - 0.1
	local corLuz = Color3.fromRGB(255, 214, 150)
	if mercado then
		-- MERCADO NEGRO: balcão no fundo com armas em cima, painel de armas na parede, caixas de munição, luz vermelha.
		-- O vendedor (Contrabando.lua) fica entre o balcão e a parede do fundo, olhando para a porta.
		corLuz = Color3.fromRGB(255, 70, 60)
		local lb = math.min(w - 2 * ESP - 1.5, 7.5)
		local balcao = peca(moveis, Vector3.new(lb, 3.2, 1.6), centro * CFrame.new(0, yc + 1.6, fundo - 3), Color3.fromRGB(70, 60, 55), Enum.Material.WoodPlanks)
		balcao.Name = "MercadoNegro" .. idFavela
		balcao:SetAttribute("Favela", idFavela)
		balcao:SetAttribute("Frente", centro.LookVector) -- para a porta
		local preto = Color3.fromRGB(28, 28, 30)
		-- "armas" deitadas no balcão (só enfeite, sem colisão)
		for i, x in { -lb / 2 + 1.2, -0.6, lb / 2 - 1.6 } do
			local comp = if i == 2 then 3 else 1.4
			peca(moveis, Vector3.new(comp, 0.25, 0.5), centro * CFrame.new(x, yc + 3.33, fundo - 3) * CFrame.Angles(0, math.rad(8 * i), 0), preto, Enum.Material.Metal, false)
			peca(moveis, Vector3.new(0.3, 0.5, 0.3), centro * CFrame.new(x - comp / 2 + 0.35, yc + 3.2, fundo - 2.85), preto, Enum.Material.Metal, false)
		end
		-- painel de madeira na parede do fundo com fuzis pendurados (acima da cabeça do vendedor)
		peca(moveis, Vector3.new(lb, 2.6, 0.2), centro * CFrame.new(0, yc + 5.4, fundo - 0.1), Color3.fromRGB(110, 80, 55), Enum.Material.Wood, false)
		for k = -1, 1 do
			peca(moveis, Vector3.new(3.4, 0.35, 0.3), centro * CFrame.new(k * 2.3, yc + 5.4 + (k % 2) * 0.5, fundo - 0.35) * CFrame.Angles(0, 0, math.rad(10)), preto, Enum.Material.Metal, false)
		end
		-- caixas de munição verdes nos cantos da frente do balcão
		for _, sx in { -1, 1 } do
			peca(moveis, Vector3.new(1.6, 1.1, 1.1), centro * CFrame.new(sx * (lado - 1), yc + 0.55, fundo - 1.2), Color3.fromRGB(70, 85, 50), Enum.Material.Metal)
			peca(moveis, Vector3.new(1.6, 1.1, 1.1), centro * CFrame.new(sx * (lado - 1), yc + 1.65, fundo - 1.2), Color3.fromRGB(80, 95, 55), Enum.Material.Metal)
		end
	else
		-- colchão deitado ao longo do fundo, geladeira no canto e a TV numa prateleira na parede da direita (acima do
		-- chão): a frente e o meio ficam livres para a caixa e o baú (o Saque precisa de ~5 × 4 studs sem nada)
		peca(moveis, Vector3.new(5.6, 0.7, 3.2), centro * CFrame.new(-lado + 2.8, yc + 0.35, fundo - 1.6), Color3.fromRGB(200, 190, 170), Enum.Material.Fabric).Name = "Colchao"
		peca(moveis, Vector3.new(2.4, 5.6, 2.2), centro * CFrame.new(lado - 1.2, yc + 2.8, fundo - 1.1), Color3.fromRGB(225, 225, 220), Enum.Material.SmoothPlastic).Name = "Geladeira"
		local zm = fundo - 2.2 - 2
		peca(moveis, Vector3.new(1.4, 0.2, 2.6), centro * CFrame.new(lado - 0.7, yc + 3.4, zm), Color3.fromRGB(120, 85, 60), Enum.Material.Wood, false).Name = "Prateleira"
		peca(moveis, Vector3.new(1.3, 1.3, 1.8), centro * CFrame.new(lado - 0.75, yc + 3.5 + 0.65, zm), Color3.fromRGB(40, 40, 44), Enum.Material.SmoothPlastic, false).Name = "TVVelha"
		-- balde e chinelo jogados (sem colisão)
		peca(moveis, Vector3.new(0.9, 1, 0.9), centro * CFrame.new(-lado + 0.7, yc + 0.5, fundo - 4), Color3.fromRGB(40, 90, 160), Enum.Material.Plastic, false).Name = "Balde"
		peca(moveis, Vector3.new(0.5, 0.1, 1.1), centro * CFrame.new(-lado + 3.4, yc + 0.05, fundo - 4), Color3.fromRGB(60, 120, 60), Enum.Material.Rubber, false).Name = "Chinelo"
	end
	-- lâmpada pendurada
	local lamp = peca(moveis, Vector3.new(0.5, 0.5, 0.5), centro * CFrame.new(0, A - 1, 0), Color3.fromRGB(255, 230, 170), Enum.Material.Neon, false)
	lamp.Shape = Enum.PartType.Ball
	local luz = Instance.new("PointLight")
	luz.Brightness = 0.7
	luz.Range = 12
	luz.Color = corLuz
	luz.Parent = lamp
	lamp.Color = corLuz
	-- Piso invisível (o Saque.lua acha o chão por ele) e a tag
	local piso = peca(m, Vector3.new(w - 2 * ESP, 0.1, d - 2 * ESP), CFrame.new(cx, TOPO_CHAO + 0.05, cz), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
	piso.Name = "Piso"
	piso.Transparency = 1
	m:SetAttribute("Topo", y)
	if mercado then
		m.Name = "MercadoNegro_" .. idFavela
		m.Parent = pai
		CollectionService:AddTag(moveis:FindFirstChild("MercadoNegro" .. idFavela) :: BasePart, "MercadoNegro") -- Contrabando.lua põe o vendedor
		return m
	end
	m:SetAttribute("TipoSaque", "Barraco")
	m:SetAttribute("Nome", "Barraco")
	m.Parent = pai
	CollectionService:AddTag(m, "LugarSaque")
	return m
end

------------------------------------------------------------------------ enfeites do chão
local function lixo(pai: Instance, x: number, z: number)
	local r = rng:NextNumber()
	if r < 0.45 then -- sacos de lixo
		for _ = 1, rng:NextInteger(2, 5) do
			local s = rng:NextNumber(1, 1.6)
			local p = peca(pai, Vector3.new(s, s * 0.85, s), CFrame.new(x + rng:NextNumber(-1.5, 1.5), TOPO_CHAO + s * 0.4, z + rng:NextNumber(-1.5, 1.5)),
				sortear({ Color3.fromRGB(25, 25, 28), Color3.fromRGB(30, 50, 100), Color3.fromRGB(40, 40, 45) }), Enum.Material.Plastic, false)
			p.Shape = Enum.PartType.Ball
		end
	elseif r < 0.7 then -- entulho
		for _ = 1, rng:NextInteger(3, 6) do
			local s = Vector3.new(rng:NextNumber(0.6, 1.8), rng:NextNumber(0.4, 1), rng:NextNumber(0.6, 1.8))
			peca(pai, s, CFrame.new(x + rng:NextNumber(-2, 2), TOPO_CHAO + s.Y / 2, z + rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
				sortear(COR_TIJOLO), Enum.Material.Brick, false)
		end
	elseif r < 0.9 then -- pneus velhos
		for i = 1, rng:NextInteger(1, 3) do
			local p = peca(pai, Vector3.new(0.9, 2.4, 2.4), CFrame.new(x, TOPO_CHAO + 0.45 + (i - 1) * 0.9, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(28, 28, 30), Enum.Material.Rubber, false)
			p.Shape = Enum.PartType.Cylinder
		end
	else -- sofá velho largado
		local cf = CFrame.new(x, TOPO_CHAO, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local cor = sortear({ Color3.fromRGB(110, 70, 50), Color3.fromRGB(70, 80, 60), Color3.fromRGB(90, 60, 80) })
		peca(pai, Vector3.new(5, 1.4, 2.4), cf * CFrame.new(0, 0.7, 0), cor, Enum.Material.Fabric)
		peca(pai, Vector3.new(5, 1.6, 0.6), cf * CFrame.new(0, 2.2, 0.9), cor, Enum.Material.Fabric)
	end
end

local function carcaca(pai: Instance, x: number, z: number, giro: number)
	local cf = CFrame.new(x, TOPO_CHAO, z) * CFrame.Angles(0, giro, 0)
	local cor = Color3.fromRGB(120, 72, 48)
	peca(pai, Vector3.new(6.5, 2, 13), cf * CFrame.new(0, 1.6, 0), cor, Enum.Material.CorrodedMetal)
	peca(pai, Vector3.new(6, 1.8, 6), cf * CFrame.new(0, 3.5, 0.5), cor, Enum.Material.CorrodedMetal)
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		peca(pai, Vector3.new(1.6, 0.5, 1.6), cf * CFrame.new(s[1] * 2.6, 0.35, s[2] * 4.5), Color3.fromRGB(80, 80, 80), Enum.Material.Concrete, false)
	end
end

local function campinho(pai: Instance, c)
	local x0, x1, z0, z1 = c[1], c[2], c[3], c[4]
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	peca(pai, Vector3.new(x1 - x0, 0.06, z1 - z0), CFrame.new(cx, TOPO_CHAO + 0.03, cz), Color3.fromRGB(150, 110, 75), Enum.Material.Ground).Name = "Campinho"
	-- traves nas pontas do lado comprido
	local comprido = (z1 - z0) > (x1 - x0)
	for _, s in { -1, 1 } do
		local meio = if comprido then Vector3.new(cx, TOPO_CHAO, cz + s * ((z1 - z0) / 2 - 1.5)) else Vector3.new(cx + s * ((x1 - x0) / 2 - 1.5), TOPO_CHAO, cz)
		local lado = if comprido then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
		local a, b = meio - lado * 4, meio + lado * 4
		local branco = Color3.fromRGB(235, 235, 235)
		cilindro(pai, a, a + Vector3.new(0, 5, 0), 0.4, branco, Enum.Material.Metal)
		cilindro(pai, b, b + Vector3.new(0, 5, 0), 0.4, branco, Enum.Material.Metal)
		cilindro(pai, a + Vector3.new(0, 5, 0), b + Vector3.new(0, 5, 0), 0.4, branco, Enum.Material.Metal)
	end
end

------------------------------------------------------------------------ layout
-- corta [ini, fim] em blocos separados por becos: devolve os blocos { {a, b} }
local function cortar(ini: number, fim: number, blocoMin: number, blocoMax: number, becoMin: number, becoMax: number): { { number } }
	local blocos = {}
	local c = ini
	while fim - c > blocoMin do
		local tam = rng:NextNumber(blocoMin, blocoMax)
		if fim - (c + tam) < blocoMin + becoMin then
			tam = fim - c -- o resto vira o último bloco
		end
		table.insert(blocos, { c, c + tam })
		c += tam + rng:NextNumber(becoMin, becoMax)
	end
	return blocos
end

-- blocos de um eixo com o beco largo no meio
local function eixo(ini: number, fim: number, largo: number?, blocoMin: number, blocoMax: number): { { number } }
	if not largo then
		return cortar(ini, fim, blocoMin, blocoMax, 6, 8)
	end
	local lista = cortar(ini, largo - 6, blocoMin, blocoMax, 6, 8)
	for _, b in cortar(largo + 6, fim, blocoMin, blocoMax, 6, 8) do
		table.insert(lista, b)
	end
	return lista
end

local function montarComunidade(pasta: Folder, info, evitar, params: OverlapParams)
	local id, nome, X0, X1, Z0, Z1 = info[1], info[2], info[3], info[4], info[5], info[6]
	local C = F.comunidades[id] or {}
	local textos = C.pichacoes or { "PAZ" }
	local m = Instance.new("Model")
	m.Name = id
	m:SetAttribute("Nome", nome)
	m.Parent = pasta
	local barracos = Instance.new("Folder")
	barracos.Name = "Barracos"
	barracos.Parent = m
	local enfeites = Instance.new("Folder")
	enfeites.Name = "Enfeites"
	enfeites.Parent = m
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Chao") :: Instance, workspace.Terrain, pasta, workspace:FindFirstChild("CidadeGerada") and workspace.CidadeGerada:FindFirstChild("Gramado") or pasta }

	-- chão de terra (o Gramado não põe mancha aqui: o raio dele acerta isto e não o Chao)
	local cx, cz = (X0 + X1) / 2, (Z0 + Z1) / 2
	local chao = peca(m, Vector3.new(X1 - X0, 0.2, Z1 - Z0), CFrame.new(cx, TOPO_CHAO - 0.1, cz), Color3.fromRGB(128, 100, 72), Enum.Material.Ground)
	chao.Name = "ChaoComunidade"

	-- áreas proibidas desta comunidade: prédios do jogo (+ margem), áreas livres, banca, campinho
	local proibido = {}
	for _, a in evitar do
		table.insert(proibido, a)
	end
	for _, l in C.livres or {} do
		table.insert(proibido, l)
		-- área livre com chão de cimento
		peca(m, Vector3.new(l[2] - l[1], 0.08, l[4] - l[3]), CFrame.new((l[1] + l[2]) / 2, TOPO_CHAO + 0.04, (l[3] + l[4]) / 2),
			Color3.fromRGB(130, 128, 122), Enum.Material.Concrete, false).Name = "Largo"
	end
	if C.campinho then
		table.insert(proibido, C.campinho)
		campinho(enfeites, C.campinho)
	end
	local largoZ = C.ruaPrincipal and C.ruaPrincipal.z
	local largoX = C.ruaPrincipal and C.ruaPrincipal.x
	-- becos largos (concreto)
	if largoZ then
		peca(m, Vector3.new(X1 - X0, 0.1, 11), CFrame.new(cx, TOPO_BECO - 0.05, largoZ), Color3.fromRGB(118, 116, 110), Enum.Material.Concrete).Name = "BecoLargo"
	end
	if largoX then
		peca(m, Vector3.new(11, 0.1, Z1 - Z0), CFrame.new(largoX, TOPO_BECO - 0.04, cz), Color3.fromRGB(118, 116, 110), Enum.Material.Concrete).Name = "BecoLargo"
	end
	-- banca do fornecedor: ao lado do beco largo de z
	local banca = nil
	if C.banca and largoZ then
		local bz = largoZ + C.banca.lado * (5.5 + 5)
		banca = { C.banca.x - 7, C.banca.x + 7, bz - 5, bz + 5 }
		table.insert(proibido, banca)
	end

	local function livreNoMapa(caixa): boolean
		for _, p in proibido do
			if cruza(caixa, p) then
				return false
			end
		end
		return true
	end
	local function livreNoMundo(x: number, z: number, w: number, d: number): boolean
		local achou = workspace:GetPartBoundsInBox(CFrame.new(x, 6, z), Vector3.new(w, 10, d), params)
		for _, p in achou do
			if p.CanCollide or p.Transparency < 1 then
				return false
			end
		end
		return true
	end

	-- quadras: blocos em x e em z (o beco largo separa os do meio)
	local bx = eixo(X0, X1, largoX, 38, 64)
	local bz = eixo(Z0, Z1, largoZ, 20, 27)
	local lugares = {} -- { x, z, w, d, frente }
	local cantos = {} -- cruzamentos dos becos (postes)
	for i, fx in bx do
		for k, fz in bz do
			local x0, x1, z0, z1 = fx[1], fx[2], fz[1], fz[2]
			local prof = z1 - z0
			-- fileiras: a de cima olha para -Z, a de baixo para +Z (costas com costas)
			local fileiras = {}
			if prof >= 17 then
				local meio = (z0 + z1) / 2 + rng:NextNumber(-1, 1)
				table.insert(fileiras, { z0, meio, -1 })
				table.insert(fileiras, { meio, z1, 1 })
			else
				table.insert(fileiras, { z0, z1, if rng:NextNumber() < 0.5 then -1 else 1 })
			end
			-- vielas que atravessam a quadra
			local vielas = {}
			local nViela = if x1 - x0 > 50 then 1 else (if rng:NextNumber() < 0.4 then 1 else 0)
			for _ = 1, nViela do
				local vx = rng:NextNumber(x0 + 14, x1 - 14)
				table.insert(vielas, { vx - 1.75, vx + 1.75 })
			end
			for _, fl in fileiras do
				local za, zb, frente = fl[1], fl[2], fl[3]
				local c = x0
				while x1 - c >= 7 do
					local w = rng:NextNumber(8, 14)
					if x1 - (c + w) < 7 then
						w = x1 - c
					end
					-- não atravessa viela
					local corta = nil
					for _, v in vielas do
						if c < v[2] and c + w > v[1] then
							corta = v
						end
					end
					if corta then
						if corta[1] - c >= 7 then
							w = corta[1] - c
						else
							c = corta[2]
							continue
						end
					end
					local folga = rng:NextNumber(0, 0.5)
					local d = (zb - za) - rng:NextNumber(0, 1.2) -- às vezes recuado do beco
					local x = c + w / 2
					local z = if frente < 0 then zb - d / 2 else za + d / 2
					local ww = w - folga
					local caixa = { x - ww / 2, x + ww / 2, z - d / 2, z + d / 2 }
					if ww >= 7 and d >= 7 and livreNoMapa(caixa) and livreNoMundo(x, z, ww - 0.4, d - 0.4) then
						table.insert(lugares, { x = x, z = z, w = ww, d = d, frente = frente })
					elseif ww >= 4 and rng:NextNumber() < 0.35 and livreNoMapa(caixa) then
						lixo(enfeites, x, z) -- terreno vazio com lixo
					end
					c += w
				end
			end
			if i < #bx and k < #bz then
				table.insert(cantos, Vector3.new(x1 + 1, TOPO_CHAO, z1 + 1))
			end
		end
	end

	-- barracos abertos: os maiores, bem espalhados (o mais longe dos já escolhidos)
	local candidatos = {}
	for n, l in lugares do
		if l.w >= 11.5 and l.d >= 11 then
			table.insert(candidatos, n)
		end
	end
	local abertos = {}
	local nAbertos = math.min(F.barracosAbertos or 0, #candidatos)
	if nAbertos > 0 then
		local primeiro = candidatos[rng:NextInteger(1, #candidatos)]
		abertos[primeiro] = true
		for _ = 2, nAbertos do
			local melhor, dist = nil, -1
			for _, n in candidatos do
				if not abertos[n] then
					local perto = math.huge
					for e in abertos do
						perto = math.min(perto, (lugares[n].x - lugares[e].x) ^ 2 + (lugares[n].z - lugares[e].z) ^ 2)
					end
					if perto > dist then
						melhor, dist = n, perto
					end
				end
			end
			if melhor then
				abertos[melhor] = true
			end
		end
	end

	-- mercado negro: um barraco grande fundo na comunidade (o mais longe da banca), que não é aberto para saque
	local mercado = nil
	if Config.MercadoNegro and Config.MercadoNegro.vendedores[id] then
		local ref = if banca then Vector2.new((banca[1] + banca[2]) / 2, (banca[3] + banca[4]) / 2) else Vector2.new(X0, Z0)
		local dist = -1
		for _, n in candidatos do
			local dd = (Vector2.new(lugares[n].x, lugares[n].z) - ref).Magnitude
			if not abertos[n] and dd > dist then
				mercado, dist = n, dd
			end
		end
	end

	-- monta
	local topos = {}
	local numero = 0
	for n, l in lugares do
		local r = rng:NextNumber()
		l.andares = if r < 0.35 then 1 elseif r < 0.82 then 2 else 3
		local b
		if n == mercado then
			b = barracoAberto(barracos, l, 0, id, textos, true)
		elseif abertos[n] then
			numero += 1
			b = barracoAberto(barracos, l, numero, id, textos)
		else
			b = barracoFechado(barracos, l, textos)
		end
		table.insert(topos, { parte = b:FindFirstChildWhichIsA("BasePart", true) :: BasePart, pos = Vector3.new(l.x, b:GetAttribute("Topo") :: number, l.z) })
		if n % 25 == 0 then
			task.wait()
		end
	end

	-- postes de madeira nos cruzamentos dos becos, com fios entre eles e "gatos" para as lajes
	local postes = {}
	for _, c in cantos do
		local base = c + Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
		if not livreNoMapa({ base.X - 1, base.X + 1, base.Z - 1, base.Z + 1 }) then
			continue
		end
		local H = rng:NextNumber(17, 20)
		local p = cilindro(enfeites, base - Vector3.new(0, 1, 0), base + Vector3.new(0, H, 0), 0.9, Color3.fromRGB(92, 74, 58), Enum.Material.Wood)
		p.Name = "PosteMadeira"
		table.insert(postes, { parte = p, topo = base + Vector3.new(0, H - 0.6, 0) })
	end
	for i, a in postes do
		-- liga com os 2 postes mais perto
		local perto = {}
		for k, b in postes do
			if k ~= i then
				table.insert(perto, { k, (a.topo - b.topo).Magnitude })
			end
		end
		table.sort(perto, function(u, v)
			return u[2] < v[2]
		end)
		for j = 1, math.min(2, #perto) do
			local k, dist = perto[j][1], perto[j][2]
			if k > i and dist < 90 then
				fio(enfeites, anexo(a.parte, a.topo), anexo(postes[k].parte, postes[k].topo))
			end
		end
		-- gatos: fios do poste para as lajes em volta
		local n = 0
		for _, t in topos do
			if n >= 5 then
				break
			end
			local d = (Vector3.new(t.pos.X, 0, t.pos.Z) - Vector3.new(a.topo.X, 0, a.topo.Z)).Magnitude
			if d < 26 and rng:NextNumber() < 0.5 then
				n += 1
				fio(enfeites, anexo(a.parte, a.topo - Vector3.new(0, rng:NextNumber(0.5, 2.5), 0)), anexo(t.parte, t.pos + Vector3.new(0, 0.2, 0)))
			end
		end
	end

	-- lixo nos becos e duas carcaças de carro
	for _ = 1, math.floor((X1 - X0) * (Z1 - Z0) / 1400) do
		local x, z = rng:NextNumber(X0 + 3, X1 - 3), rng:NextNumber(Z0 + 3, Z1 - 3)
		if livreNoMapa({ x - 3, x + 3, z - 3, z + 3 }) and livreNoMundo(x, z, 4, 4) then
			lixo(enfeites, x, z)
		end
	end
	local carros = 0
	for _ = 1, 60 do
		if carros >= 2 then
			break
		end
		local x, z = rng:NextNumber(X0 + 8, X1 - 8), rng:NextNumber(Z0 + 8, Z1 - 8)
		if livreNoMapa({ x - 8, x + 8, z - 8, z + 8 }) and livreNoMundo(x, z, 8, 15) then
			carcaca(enfeites, x, z, rng:NextNumber(0, 6.28))
			carros += 1
		end
	end

	-- banca do fornecedor (lona, mesa com mercadoria) e placa com o nome da comunidade
	if banca then
		local bx0 = (banca[1] + banca[2]) / 2
		local bz0 = (banca[3] + banca[4]) / 2
		local lado = C.banca.lado -- a frente da banca olha para o beco (-lado)
		local giro = if lado < 0 then CFrame.Angles(0, math.rad(180), 0) else CFrame.new()
		local cf = CFrame.new(bx0, TOPO_CHAO, bz0) * giro -- -Z local = beco
		local mesa = peca(m, Vector3.new(9, 3.2, 2.4), cf * CFrame.new(0, 1.6, -1.5), Color3.fromRGB(120, 85, 55), Enum.Material.WoodPlanks)
		mesa.Name = "Fornecedor" .. id
		mesa:SetAttribute("Favela", id)
		mesa:SetAttribute("Lado", lado)
		CollectionService:AddTag(mesa, "BancaFornecedor") -- o Contrabando.lua põe o fornecedor e liga a loja
		-- caixas de papelão em cima e atrás
		for i = -1, 1 do
			peca(m, Vector3.new(1.8, 1.2, 1.4), cf * CFrame.new(i * 2.6, 3.8, -1.5), Color3.fromRGB(170, 130, 85), Enum.Material.Cardboard, false)
		end
		for i = 1, 4 do
			peca(m, Vector3.new(2.4, 2, 2.4), cf * CFrame.new(-3.5 + i * 1.6, 1 + (i % 2) * 2, 3), Color3.fromRGB(160, 120, 80), Enum.Material.Cardboard)
		end
		-- lona azul em cima (4 paus)
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local p = (cf * CFrame.new(s[1] * 5, 0, s[2] * 4 - 0.5)).Position
			cilindro(m, p, p + Vector3.new(0, 8, 0), 0.3, Color3.fromRGB(110, 90, 70), Enum.Material.Wood, false)
		end
		peca(m, Vector3.new(11, 0.15, 9.5), cf * CFrame.new(0, 8.1, -0.5) * CFrame.Angles(math.rad(-6), 0, 0), Color3.fromRGB(40, 90, 190), Enum.Material.Fabric, false)
	end
	-- placa pintada com o nome no primeiro barraco perto do beco largo
	if largoZ then
		local melhor, dist = nil, math.huge
		for _, b in barracos:GetChildren() do
			local t = b:IsA("Model") and b:FindFirstChild("Terreo")
			if t and t:IsA("BasePart") then
				local dz = math.abs(t.Position.Z - largoZ)
				local dx = math.min(math.abs(t.Position.X - X0), math.abs(t.Position.X - X1))
				if dz < 20 and dx < dist then
					melhor, dist = t, dx
				end
			end
		end
		if melhor then
			local g = Instance.new("SurfaceGui")
			g.Face = if melhor.Position.Z < largoZ then Enum.NormalId.Back else Enum.NormalId.Front
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 20
			g.LightInfluence = 1
			g.MaxDistance = 300
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(0.9, 0.45)
			t.Position = UDim2.fromScale(0.05, 0.08)
			t.Font = Enum.Font.PermanentMarker
			t.TextScaled = true
			t.TextWrapped = true
			t.Text = string.upper(nome)
			t.TextColor3 = Color3.fromRGB(255, 220, 60)
			t.TextStrokeTransparency = 0.2
			t.Parent = g
			g.Parent = melhor
		end
	end
	return #lugares, numero
end

function Favela.montar()
	if not F or not MapaCidade.favelas then
		return
	end
	local velha = workspace:FindFirstChild("Comunidades")
	if velha then
		velha:Destroy()
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Comunidades"
	pasta.Parent = workspace
	local evitar = {}
	local mg = F.margemJogo or 6
	for _, a in MapaCidade.areasJogo or {} do
		table.insert(evitar, { a[1] - mg, a[2] + mg, a[3] - mg, a[4] + mg })
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local total, abertos = 0, 0
	for _, info in MapaCidade.favelas do
		local ok, n, a = pcall(montarComunidade, pasta, info, evitar, params)
		if ok then
			total += n
			abertos += a
		else
			warn("[Favela] erro em " .. tostring(info[1]) .. ": " .. tostring(n))
		end
	end
	pasta:SetAttribute("Pronta", true)
	print(("[Favela] %d comunidades: %d barracos (%d abertos para saquear)."):format(#MapaCidade.favelas, total, abertos))
end

return Favela
