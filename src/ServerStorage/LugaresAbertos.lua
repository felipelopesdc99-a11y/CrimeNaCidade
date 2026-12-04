--!strict
--[[
	LUGARES QUE DÁ PARA ENTRAR, COM SAQUE (pedido do Felipe, 04/12/2026: "casas ou lugares que dê pra entrar e
	tenha baús ou coisas para lootear; todas essas caixas têm que dar chance de vir chave para abrir cofre 1%").

	Ficam no LOTE de algumas casas do bairro (CasasEUA escolhe quais: Config.LugaresAbertos), então não mudam o
	mapa nem as ruas. Tipos (Config.LugaresAbertos.ordem):
	- CasaAbandonada: casa com as janelas tapadas por tábuas, porta da frente e dos fundos abertas, 2 cômodos,
	  móveis velhos, lâmpada fraca e pichação.
	- Deposito: galpão de metal enferrujado, portão de enrolar meio aberto, prateleiras e pallets.
	- Oficina: mecânica de tijolo com 2 portões, elevador de carro, pneus, bancada e tambores de óleo.
	- Trailer: trailer velho em cima de blocos, degraus, cama e pia; no quintal um tambor com fogo e pneus.

	Cada um vira um Model em workspace.LugaresAbertos com:
	- "Piso" (invisível, no chão): o Saque.lua usa para achar o chão;
	- "Visual" (paredes, chão e teto): o Saque.lua só põe caixa onde tem teto do Visual em cima (dentro);
	- "Moveis" (enfeites de dentro) e "Quintal" (enfeites de fora);
	- atributo "TipoSaque" + tag "LugarSaque": o Saque.lua liga as caixas e os baús de Config.Caixas.tipos[tipo]
	  (a chave de cofre de 1% vale para TODAS as caixas e baús do jogo, inclusive estas).
	A frente do lote é o -Z local (aponta para a rua), igual às casas.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local LugaresAbertos = {}

local ESP = 0.8 -- espessura das paredes
local CHAO = 0.6 -- altura do chão de dentro (o boneco sobe andando)
local ANDAR = 10

local function peca(pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, classe: string?): BasePart
	local p = Instance.new((classe or "Part") :: any) :: BasePart
	p.Anchored = true
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

-- enfeite: não bate em ninguém e a bala atravessa
local function enfeite(p: BasePart): BasePart
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function cilindro(pai: Instance, comprimento: number, diametro: number, cf: CFrame, cor: Color3, material: Enum.Material?): BasePart
	-- o eixo do cilindro do Roblox é o X da peça
	local p = peca(pai, Vector3.new(comprimento, diametro, diametro), cf, cor, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- parede reta com vãos (portas). cf = meio da BASE da parede, com o X da parede ao longo dela.
-- vaos = { { x = centro, l = largura, a = altura } }
type Vao = { x: number, l: number, a: number }
local function parede(pai: Instance, cf: CFrame, comp: number, alt: number, cor: Color3, mat: Enum.Material, vaos: { Vao }?)
	local lista = table.clone(vaos or {})
	table.sort(lista, function(a, b)
		return a.x < b.x
	end)
	local ini = -comp / 2
	for _, v in lista do
		local a, b = v.x - v.l / 2, v.x + v.l / 2
		if a > ini + 0.05 then
			peca(pai, Vector3.new(a - ini, alt, ESP), cf * CFrame.new((ini + a) / 2, alt / 2, 0), cor, mat)
		end
		local sobra = alt - v.a
		if sobra > 0.05 then
			peca(pai, Vector3.new(v.l, sobra, ESP), cf * CFrame.new(v.x, v.a + sobra / 2, 0), cor, mat)
		end
		ini = b
	end
	if comp / 2 > ini + 0.05 then
		peca(pai, Vector3.new(comp / 2 - ini, alt, ESP), cf * CFrame.new((ini + comp / 2) / 2, alt / 2, 0), cor, mat)
	end
end

-- olhando para FORA da parede: cf no meio da janela, na face de fora (LookVector = para fora)
local function olhandoFora(base: CFrame, ponto: Vector3, normal: Vector3): CFrame
	return base * CFrame.lookAt(ponto, ponto + normal)
end

-- janela tapada com tábuas (casa abandonada)
local TABUA = Color3.fromRGB(150, 116, 78)
local function janelaTapada(pai: Instance, cf: CFrame)
	enfeite(peca(pai, Vector3.new(3.6, 4.4, 0.1), cf * CFrame.new(0, 0, -0.06), Color3.fromRGB(28, 26, 24)))
	for i, inc in { 9, -13, 6 } do
		enfeite(peca(pai, Vector3.new(4.8, 0.62, 0.2), cf * CFrame.new(0, (i - 2) * 1.35, -0.2) * CFrame.Angles(0, 0, math.rad(inc)),
			TABUA, Enum.Material.WoodPlanks))
	end
end

-- janela suja (trailer, oficina): vidro escuro com moldura
local function janelaSuja(pai: Instance, cf: CFrame, largura: number, altura: number)
	enfeite(peca(pai, Vector3.new(largura + 0.5, altura + 0.5, 0.1), cf * CFrame.new(0, 0, -0.06), Color3.fromRGB(200, 196, 186)))
	local v = enfeite(peca(pai, Vector3.new(largura, altura, 0.12), cf * CFrame.new(0, 0, -0.1), Color3.fromRGB(70, 82, 80), Enum.Material.Glass))
	v.Transparency = 0.15
end

-- lâmpada fraca pendurada (dá para ver as caixas de noite)
local function lampada(pai: Instance, cf: CFrame, alcance: number)
	enfeite(peca(pai, Vector3.new(0.08, 1.2, 0.08), cf * CFrame.new(0, 0.6, 0), Color3.fromRGB(30, 30, 30)))
	local bulbo = enfeite(peca(pai, Vector3.new(0.6, 0.6, 0.6), cf, Color3.fromRGB(255, 214, 150), Enum.Material.Neon))
	bulbo.Shape = Enum.PartType.Ball
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = 0.9
	luz.Color = Color3.fromRGB(255, 196, 130)
	luz.Shadows = true
	luz.Parent = bulbo
end

-- texto pintado numa parede (pichação, letreiro). cf = face de fora (LookVector para fora)
local function pintura(pai: Instance, cf: CFrame, tamanho: Vector2, texto: string, cor: Color3, fonte: Enum.Font, giro: number?)
	local p = enfeite(peca(pai, Vector3.new(tamanho.X, tamanho.Y, 0.05), cf * CFrame.new(0, 0, -0.08) * CFrame.Angles(0, 0, math.rad(giro or 0)),
		Color3.new(), nil))
	p.Transparency = 1
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 1
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = fonte
	t.TextColor3 = cor
	t.Parent = sg
end

local function telhado(pai: Instance, base: CFrame, largura: number, prof: number, topo: number, alt: number, corParede: Color3,
	corTelhado: Color3, mat: Enum.Material)
	local meia = prof / 2
	-- WedgePart: a rampa sobe do -Z (baixo) para o +Z (alto)
	peca(pai, Vector3.new(largura, alt, meia), base * CFrame.new(0, topo + alt / 2, -meia / 2), corParede, mat, "WedgePart")
	peca(pai, Vector3.new(largura, alt, meia), base * CFrame.new(0, topo + alt / 2, meia / 2) * CFrame.Angles(0, math.pi, 0), corParede, mat,
		"WedgePart")
	local ang = math.atan2(alt, meia)
	local comp = math.sqrt(meia * meia + alt * alt)
	local beiral, esp = 1.2, 0.6
	for _, s in { -1, 1 } do
		local cf = base * CFrame.new(0, topo + alt / 2, s * meia / 2) * CFrame.Angles(s * ang, 0, 0) * CFrame.new(0, esp / 2, s * beiral / 2)
		peca(pai, Vector3.new(largura + beiral * 2, esp, comp + beiral), cf, corTelhado, Enum.Material.Slate)
	end
end

-- começo comum: Model com Piso invisível (no chão, para o Saque), Visual (com o chão de dentro), Moveis e Quintal
local function novoLugar(nome: string, base: CFrame, largura: number, prof: number, corChao: Color3, matChao: Enum.Material,
	alturaChao: number?): (Model, Model, Model, Model, BasePart)
	local m = Instance.new("Model")
	m.Name = nome
	local piso = peca(m, Vector3.new(largura, 1, prof), base * CFrame.new(0, -0.5, 0), Color3.new(), nil)
	piso.Name = "Piso"
	piso.Transparency = 1
	enfeite(piso)
	local visual = Instance.new("Model")
	visual.Name = "Visual"
	visual.Parent = m
	local moveis = Instance.new("Model")
	moveis.Name = "Moveis"
	moveis.Parent = m
	local quintal = Instance.new("Model")
	quintal.Name = "Quintal"
	quintal.Parent = m
	local h = alturaChao or CHAO
	local chao = peca(visual, Vector3.new(largura, h, prof), base * CFrame.new(0, h / 2, 0), corChao, matChao)
	chao.Name = "Chao"
	visual.PrimaryPart = chao
	return m, visual, moveis, quintal, chao
end

-- saco de lixo preto
local function lixo(pai: Instance, cf: CFrame, tam: number)
	local s = peca(pai, Vector3.new(tam, tam * 0.85, tam), cf * CFrame.new(0, tam * 0.4, 0), Color3.fromRGB(22, 22, 24), Enum.Material.Plastic)
	s.Shape = Enum.PartType.Ball
	s.CanCollide = false
end

-- pneu deitado (eixo para cima)
local function pneu(pai: Instance, cf: CFrame)
	cilindro(pai, 1, 3, cf * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(28, 28, 30), Enum.Material.Rubber)
end

local function tambor(pai: Instance, cf: CFrame, cor: Color3)
	cilindro(pai, 3.4, 2.2, cf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.pi / 2), cor, Enum.Material.CorrodedMetal)
end

local PICHACOES = { "NÃO ENTRE", "VAZA", "ABANDONADA", "PERIGO", "FORA" }
local CORES_PICHO = { Color3.fromRGB(200, 30, 30), Color3.fromRGB(40, 40, 46), Color3.fromRGB(30, 140, 220), Color3.fromRGB(230, 200, 30) }

-------------------------------------------------------------------------------------------------------------
-- CASA ABANDONADA: o lote inteiro vira a casa (sem garagem), 2 cômodos com passagem, porta na frente e nos fundos
-------------------------------------------------------------------------------------------------------------
local PAREDES_VELHAS = {
	Color3.fromRGB(150, 140, 122), Color3.fromRGB(126, 132, 124), Color3.fromRGB(156, 128, 104), Color3.fromRGB(136, 120, 112),
}
local function casaAbandonada(nome: string, d: { number }): Model
	local x, z, giro, W, D, andares, estilo, g = d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local sorte = Random.new(math.floor(x * 7 + z * 13))
	local cor = PAREDES_VELHAS[(estilo % #PAREDES_VELHAS) + 1]
	local mat = Enum.Material.WoodPlanks
	local H = math.max(andares, 1) * ANDAR
	local m, visual, moveis, quintal = novoLugar(nome, base, W, D, Color3.fromRGB(92, 70, 52), Enum.Material.WoodPlanks)
	peca(visual, Vector3.new(W + 0.6, 0.5, D + 0.6), base * CFrame.new(0, 0.25, 0), Color3.fromRGB(150, 148, 142), Enum.Material.Concrete)

	-- cômodos: o lateral (11 de largura) fica do lado onde era a garagem
	local xp = g * (W / 2 - 11) -- parede do meio
	local meioSala = (xp - g * W / 2) / 2
	local meioQuarto = (xp + g * W / 2) / 2
	local xPorta = meioSala -- = -5,5*g: o mesmo x da porta das casas (o caminho do jardim chega nela)
	local xJanela = meioSala - g * 5.5
	local y0 = CHAO

	-- paredes de fora
	parede(visual, base * CFrame.new(0, y0, -D / 2 + ESP / 2), W, H, cor, mat, { { x = xPorta, l = 5, a = 8 } })
	parede(visual, base * CFrame.new(0, y0, D / 2 - ESP / 2), W, H, cor, mat, { { x = meioQuarto, l = 4.5, a = 8 } })
	for _, s in { -1, 1 } do
		parede(visual, base * CFrame.new(s * (W / 2 - ESP / 2), y0, 0) * CFrame.Angles(0, math.pi / 2, 0), D - ESP * 2, H, cor, mat)
	end
	-- parede do meio com passagem
	parede(visual, base * CFrame.new(xp, y0, 0) * CFrame.Angles(0, math.pi / 2, 0), D - ESP * 2, ANDAR - 0.6, cor, mat,
		{ { x = 0, l = 5, a = 8 } })
	-- teto de dentro (o 2º andar é fechado) e telhado
	peca(visual, Vector3.new(W - ESP * 2, 0.5, D - ESP * 2), base * CFrame.new(0, ANDAR + 0.25, 0), Color3.fromRGB(120, 112, 100))
	telhado(visual, base, W, D, y0 + H, D * 0.34, cor, Color3.fromRGB(52, 50, 50), mat)

	-- janelas tapadas (frente, fundos, laterais e 2º andar)
	local fora = -D / 2
	janelaTapada(visual, olhandoFora(base, Vector3.new(xJanela, 4.6, fora), Vector3.new(0, 0, -1)))
	janelaTapada(visual, olhandoFora(base, Vector3.new(meioQuarto, 4.6, fora), Vector3.new(0, 0, -1)))
	janelaTapada(visual, olhandoFora(base, Vector3.new(meioSala, 4.6, D / 2), Vector3.new(0, 0, 1)))
	for _, s in { -1, 1 } do
		for _, zz in { -D / 4, D / 4 } do
			janelaTapada(visual, olhandoFora(base, Vector3.new(s * W / 2, 4.6, zz), Vector3.new(s, 0, 0)))
		end
	end
	if andares >= 2 then
		for _, xx in { -W / 3, 0, W / 3 } do
			janelaTapada(visual, olhandoFora(base, Vector3.new(xx, ANDAR + 4.8, fora), Vector3.new(0, 0, -1)))
		end
	end
	-- moldura da porta da frente e varanda
	for _, s in { -1, 1 } do
		enfeite(peca(visual, Vector3.new(0.4, 8.2, 0.3), base * CFrame.new(xPorta + s * 2.7, y0 + 4.1, -D / 2 - 0.1), Color3.fromRGB(200, 196, 186)))
	end
	peca(quintal, Vector3.new(8, CHAO, 4), base * CFrame.new(xPorta, CHAO / 2, -D / 2 - 2), Color3.fromRGB(150, 148, 142), Enum.Material.Concrete)
	peca(quintal, Vector3.new(6, CHAO, 3), base * CFrame.new(meioQuarto, CHAO / 2, D / 2 + 1.5), Color3.fromRGB(150, 148, 142), Enum.Material.Concrete)
	-- porta arrancada, encostada do lado de fora
	enfeite(peca(quintal, Vector3.new(3.6, 7.2, 0.25),
		base * CFrame.new(xPorta - g * 5.2, 3.6, -D / 2 - 0.9) * CFrame.Angles(math.rad(-10), 0, math.rad(4)), Color3.fromRGB(110, 70, 50),
		Enum.Material.Wood))
	-- pichação na lateral da sala
	local lado = -g
	pintura(visual, olhandoFora(base, Vector3.new(lado * W / 2, 8.3, 0), Vector3.new(lado, 0, 0)), Vector2.new(9, 2.2),
		PICHACOES[sorte:NextInteger(1, #PICHACOES)], CORES_PICHO[sorte:NextInteger(1, #CORES_PICHO)], Enum.Font.PermanentMarker,
		sorte:NextNumber(-8, 8))

	-- móveis velhos: sofá na sala, mesa com cadeira caída, colchão no quarto, lixo
	local xSofa = -g * (W / 2 - ESP - 1.8)
	peca(moveis, Vector3.new(3, 1.6, 7), base * CFrame.new(xSofa, y0 + 0.8, 0), Color3.fromRGB(96, 74, 62), Enum.Material.Fabric)
	peca(moveis, Vector3.new(1, 2.8, 7), base * CFrame.new(xSofa - g * 1.2, y0 + 1.4, 0), Color3.fromRGB(86, 66, 56), Enum.Material.Fabric)
	local mesa = base * CFrame.new(meioSala, y0, D / 2 - 4.5)
	peca(moveis, Vector3.new(5, 0.3, 3), mesa * CFrame.new(0, 3.1, 0), Color3.fromRGB(120, 86, 56), Enum.Material.Wood)
	for _, sx in { -2.2, 2.2 } do
		for _, sz in { -1.2, 1.2 } do
			peca(moveis, Vector3.new(0.3, 3, 0.3), mesa * CFrame.new(sx, 1.5, sz), Color3.fromRGB(100, 72, 48), Enum.Material.Wood)
		end
	end
	peca(moveis, Vector3.new(2, 0.3, 2), mesa * CFrame.new(3.6, 0.6, -2.2) * CFrame.Angles(math.rad(80), 0, 0), Color3.fromRGB(100, 72, 48),
		Enum.Material.Wood).CanCollide = false
	peca(moveis, Vector3.new(5, 0.8, 7), base * CFrame.new(meioQuarto, y0 + 0.4, D / 2 - 5), Color3.fromRGB(170, 160, 140), Enum.Material.Fabric)
	for i = 1, 3 do
		local ox = meioSala + sorte:NextNumber(-4, 4)
		local oz = sorte:NextNumber(-D / 2 + 3, -D / 2 + 6)
		lixo(moveis, base * CFrame.new(ox, y0, oz), sorte:NextNumber(1.2, 1.8))
		if i == 3 then
			lixo(quintal, base * CFrame.new(xPorta + g * 4, 0, -D / 2 - 2.5), 1.5)
		end
	end
	lampada(visual, base * CFrame.new(meioSala, ANDAR - 1.2, 0), 22)
	lampada(visual, base * CFrame.new(meioQuarto, ANDAR - 1.2, 0), 16)
	return m
end

-------------------------------------------------------------------------------------------------------------
-- DEPÓSITO: galpão de metal enferrujado, portão de enrolar meio aberto na frente, porta nos fundos
-------------------------------------------------------------------------------------------------------------
local function deposito(nome: string, d: { number }): Model
	local x, z, giro, W, D = d[1], d[2], d[3], d[4], d[5]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local H = 14
	local cor = Color3.fromRGB(140, 146, 146)
	local mat = Enum.Material.Metal -- (o CorrodedMetal na parede inteira parecia camuflado; ferrugem só no teto e no portão)
	local m, visual, moveis, quintal = novoLugar(nome, base, W, D, Color3.fromRGB(128, 128, 122), Enum.Material.Concrete)
	local y0 = CHAO
	parede(visual, base * CFrame.new(0, y0, -D / 2 + ESP / 2), W, H, cor, mat, { { x = 0, l = 12, a = 10 } })
	parede(visual, base * CFrame.new(0, y0, D / 2 - ESP / 2), W, H, cor, mat, { { x = W / 4, l = 4.5, a = 8 } })
	for _, s in { -1, 1 } do
		parede(visual, base * CFrame.new(s * (W / 2 - ESP / 2), y0, 0) * CFrame.Angles(0, math.pi / 2, 0), D - ESP * 2, H, cor, mat)
		-- janelas altas quebradas
		for _, zz in { -D / 4, D / 4 } do
			janelaSuja(visual, olhandoFora(base, Vector3.new(s * W / 2, y0 + 10.5, zz), Vector3.new(s, 0, 0)), 4, 1.6)
		end
	end
	-- teto reto com beiral e faixa de cor
	peca(visual, Vector3.new(W + 1.6, 0.6, D + 1.6), base * CFrame.new(0, y0 + H + 0.3, 0), Color3.fromRGB(92, 96, 98), Enum.Material.CorrodedMetal)
	enfeite(peca(visual, Vector3.new(W + 0.1, 1.2, D + 0.1), base * CFrame.new(0, y0 + H - 0.6, 0), Color3.fromRGB(150, 70, 40), Enum.Material.Metal))
	-- portão de enrolar meio aberto (só a parte de cima desce)
	peca(visual, Vector3.new(12, 3.2, 0.3), base * CFrame.new(0, y0 + 10 - 1.6, -D / 2 + ESP / 2), Color3.fromRGB(150, 150, 146), Enum.Material.CorrodedMetal)
	enfeite(peca(visual, Vector3.new(13, 1.2, 1.4), base * CFrame.new(0, y0 + 10.6, -D / 2 - 0.3), Color3.fromRGB(80, 84, 86), Enum.Material.Metal))
	pintura(visual, olhandoFora(base, Vector3.new(0, y0 + 12.3, -D / 2), Vector3.new(0, 0, -1)), Vector2.new(14, 2), "DEPÓSITO",
		Color3.fromRGB(235, 225, 200), Enum.Font.GothamBlack)

	-- prateleiras no fundo (sem tapar a porta) com caixas de papelão, pallets e tambores
	local comp = W / 2 - 4
	local xr = -W / 4
	local cfR = base * CFrame.new(xr, y0, D / 2 - ESP - 2)
	for _, sx in { -comp / 2, comp / 2 } do
		for _, sz in { -1.3, 1.3 } do
			peca(moveis, Vector3.new(0.35, 8, 0.35), cfR * CFrame.new(sx, 4, sz), Color3.fromRGB(40, 90, 160), Enum.Material.Metal)
		end
	end
	local papelao = Color3.fromRGB(176, 136, 90)
	local sorte = Random.new(math.floor(x * 3 + z * 11))
	for _, yy in { 0.4, 3.2, 6 } do
		peca(moveis, Vector3.new(comp + 0.4, 0.25, 3), cfR * CFrame.new(0, yy, 0), Color3.fromRGB(200, 120, 40), Enum.Material.Metal)
		local xx = -comp / 2 + 1.2
		while xx < comp / 2 - 1.2 do
			if sorte:NextNumber() < 0.75 then
				local t = sorte:NextNumber(1.4, 2.2)
				peca(moveis, Vector3.new(t, t * 0.8, t), cfR * CFrame.new(xx, yy + 0.12 + t * 0.4, sorte:NextNumber(-0.4, 0.4)), papelao,
					Enum.Material.Cardboard)
			end
			xx += 2.4
		end
	end
	for i = 0, 1 do
		local cf = base * CFrame.new(W / 2 - ESP - 3, y0, -D / 2 + ESP + 3 + i * 4.6)
		for k = 0, 1 + i do
			peca(moveis, Vector3.new(4, 0.5, 4), cf * CFrame.new(0, 0.25 + k * 0.55, 0), Color3.fromRGB(150, 116, 78), Enum.Material.WoodPlanks)
		end
	end
	tambor(moveis, base * CFrame.new(-W / 2 + ESP + 1.6, y0, -D / 2 + ESP + 2), Color3.fromRGB(40, 80, 140))
	tambor(moveis, base * CFrame.new(-W / 2 + ESP + 1.6, y0, -D / 2 + ESP + 4.4), Color3.fromRGB(150, 40, 30))
	lampada(visual, base * CFrame.new(-W / 4, y0 + H - 2, 0), 26)
	lampada(visual, base * CFrame.new(W / 4, y0 + H - 2, 0), 26)
	lixo(quintal, base * CFrame.new(-8, 0, -D / 2 - 1.8), 1.6)
	tambor(quintal, base * CFrame.new(8.5, 0, -D / 2 - 2), Color3.fromRGB(60, 90, 50))
	return m
end

-------------------------------------------------------------------------------------------------------------
-- OFICINA: mecânica de tijolo, 2 portões na frente (um meio fechado), elevador de carro, pneus, bancada
-------------------------------------------------------------------------------------------------------------
local function oficina(nome: string, d: { number }): Model
	local x, z, giro, W, D = d[1], d[2], d[3], d[4], d[5]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local H = 11
	local cor = Color3.fromRGB(132, 74, 60)
	local mat = Enum.Material.Brick
	local m, visual, moveis, quintal = novoLugar(nome, base, W, D, Color3.fromRGB(110, 110, 106), Enum.Material.Concrete)
	local y0 = CHAO
	local xg = W / 4
	parede(visual, base * CFrame.new(0, y0, -D / 2 + ESP / 2), W, H, cor, mat, { { x = -xg, l = 9, a = 8.5 }, { x = xg, l = 9, a = 8.5 } })
	parede(visual, base * CFrame.new(0, y0, D / 2 - ESP / 2), W, H, cor, mat, { { x = 0, l = 4.5, a = 8 } })
	for _, s in { -1, 1 } do
		parede(visual, base * CFrame.new(s * (W / 2 - ESP / 2), y0, 0) * CFrame.Angles(0, math.pi / 2, 0), D - ESP * 2, H, cor, mat)
		janelaSuja(visual, olhandoFora(base, Vector3.new(s * W / 2, y0 + 6, 0), Vector3.new(s, 0, 0)), 5, 2.6)
	end
	peca(visual, Vector3.new(W + 1, 0.6, D + 1), base * CFrame.new(0, y0 + H + 0.3, 0), Color3.fromRGB(60, 60, 64), Enum.Material.Slate)
	-- portão da direita meio fechado
	peca(visual, Vector3.new(9, 4.2, 0.3), base * CFrame.new(xg, y0 + 8.5 - 2.1, -D / 2 + ESP / 2), Color3.fromRGB(170, 170, 166), Enum.Material.CorrodedMetal)
	-- letreiro velho
	enfeite(peca(visual, Vector3.new(W - 4, 1.8, 0.3), base * CFrame.new(0, y0 + 10, -D / 2 - 0.2), Color3.fromRGB(230, 220, 190), Enum.Material.Metal))
	pintura(visual, olhandoFora(base, Vector3.new(0, y0 + 10, -D / 2 - 0.35), Vector3.new(0, 0, -1)), Vector2.new(W - 5, 1.5), "AUTO MECÂNICA",
		Color3.fromRGB(170, 40, 30), Enum.Font.GothamBlack)

	-- elevador de carro (2 colunas + braços) do lado esquerdo
	local cfE = base * CFrame.new(-xg, y0, 0)
	for _, s in { -1, 1 } do
		peca(moveis, Vector3.new(1, 9, 1), cfE * CFrame.new(s * 5.2, 4.5, 0), Color3.fromRGB(200, 40, 40), Enum.Material.Metal)
		enfeite(peca(moveis, Vector3.new(0.4, 0.4, 7), cfE * CFrame.new(s * 4.2, 3.2, 0), Color3.fromRGB(60, 60, 64), Enum.Material.Metal))
	end
	-- manchas de óleo no chão
	for _, p in { { -xg, 1 }, { xg, -2 } } do
		local mancha = cilindro(moveis, 0.05, 4, base * CFrame.new(p[1], y0 + 0.03, p[2]) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(20, 20, 22), Enum.Material.Glass)
		enfeite(mancha)
	end
	-- bancada com painel de ferramentas no fundo
	local cfB = base * CFrame.new(W / 2 - ESP - 5.5, y0, D / 2 - ESP - 1.3)
	peca(moveis, Vector3.new(8, 0.4, 2.4), cfB * CFrame.new(0, 3.2, 0), Color3.fromRGB(120, 90, 60), Enum.Material.Wood)
	peca(moveis, Vector3.new(7.6, 3, 2), cfB * CFrame.new(0, 1.5, 0), Color3.fromRGB(60, 70, 90), Enum.Material.Metal)
	enfeite(peca(moveis, Vector3.new(8, 3.6, 0.2), cfB * CFrame.new(0, 6, 1.1), Color3.fromRGB(150, 140, 110), Enum.Material.WoodPlanks))
	for i = -3, 3 do
		enfeite(peca(moveis, Vector3.new(0.2, 1.4, 0.15), cfB * CFrame.new(i, 6, 0.95), Color3.fromRGB(70, 70, 76), Enum.Material.Metal))
	end
	-- pneus empilhados e tambores de óleo
	for k = 0, 2 do
		pneu(moveis, base * CFrame.new(-W / 2 + ESP + 2.2, y0 + 0.5 + k * 1, D / 2 - ESP - 2.2))
	end
	for k = 0, 1 do
		pneu(moveis, base * CFrame.new(-W / 2 + ESP + 5.6, y0 + 0.5 + k * 1, D / 2 - ESP - 2.2))
	end
	tambor(moveis, base * CFrame.new(W / 2 - ESP - 1.6, y0, -D / 2 + ESP + 2.2), Color3.fromRGB(170, 40, 30))
	tambor(moveis, base * CFrame.new(W / 2 - ESP - 1.6, y0, -D / 2 + ESP + 4.6), Color3.fromRGB(30, 30, 34))
	lampada(visual, base * CFrame.new(-xg, y0 + H - 1.6, 0), 22)
	lampada(visual, base * CFrame.new(xg, y0 + H - 1.6, 0), 22)
	pneu(quintal, base * CFrame.new(-1.5, 0.5, -D / 2 - 2))
	return m
end

-------------------------------------------------------------------------------------------------------------
-- TRAILER: em cima de blocos, porta com degraus na frente; no quintal um tambor pegando fogo
-------------------------------------------------------------------------------------------------------------
local function trailer(nome: string, d: { number }): Model
	local x, z, giro, W, D, g = d[1], d[2], d[3], d[4], d[5], d[8]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local L = math.min(W - 4, 28) -- comprimento (ao longo da rua)
	local Lz = 10 -- largura
	local chaoT = 1.6 -- o chão do trailer fica em cima dos blocos
	local alt = 7.8 -- de dentro (o teto fica acima de 8: o Saque procura o chão por raio de 8 studs de altura)
	local cor = Color3.fromRGB(222, 216, 200)
	local mat = Enum.Material.Metal
	local m, visual, moveis, quintal = novoLugar(nome, base, L, Lz, Color3.fromRGB(120, 104, 84), Enum.Material.WoodPlanks, chaoT)
	-- o chão do novoLugar ocupa do 0 ao chaoT: troca por um chão fino em cima de blocos
	local chao = visual.PrimaryPart :: BasePart
	chao.Size = Vector3.new(L, 0.5, Lz)
	chao.CFrame = base * CFrame.new(0, chaoT - 0.25, 0)
	for _, sx in { -L / 2 + 2, 0, L / 2 - 2 } do
		for _, sz in { -Lz / 2 + 1.5, Lz / 2 - 1.5 } do
			peca(quintal, Vector3.new(1.6, chaoT - 0.5, 1.6), base * CFrame.new(sx, (chaoT - 0.5) / 2, sz), Color3.fromRGB(150, 150, 146),
				Enum.Material.Concrete)
		end
	end
	local xPorta = -g * 5.5 -- o mesmo x da porta das casas (o caminho do jardim chega nela)
	parede(visual, base * CFrame.new(0, chaoT, -Lz / 2 + ESP / 2), L, alt, cor, mat, { { x = xPorta, l = 3.6, a = 7 } })
	parede(visual, base * CFrame.new(0, chaoT, Lz / 2 - ESP / 2), L, alt, cor, mat)
	for _, s in { -1, 1 } do
		parede(visual, base * CFrame.new(s * (L / 2 - ESP / 2), chaoT, 0) * CFrame.Angles(0, math.pi / 2, 0), Lz - ESP * 2, alt, cor, mat)
	end
	peca(visual, Vector3.new(L + 0.4, 0.5, Lz + 0.4), base * CFrame.new(0, chaoT + alt + 0.25, 0), Color3.fromRGB(190, 186, 176), Enum.Material.Metal)
	-- faixa colorida, janelas e ferrugem
	for _, s in { -1, 1 } do
		enfeite(peca(visual, Vector3.new(L + 0.1, 0.8, 0.1), base * CFrame.new(0, chaoT + 3, s * (Lz / 2 + 0.03)), Color3.fromRGB(40, 120, 120), Enum.Material.Metal))
	end
	janelaSuja(visual, olhandoFora(base, Vector3.new(g * L / 4, chaoT + 4.6, -Lz / 2), Vector3.new(0, 0, -1)), 4, 2.2)
	janelaSuja(visual, olhandoFora(base, Vector3.new(0, chaoT + 4.6, Lz / 2), Vector3.new(0, 0, 1)), 4, 2.2)
	janelaSuja(visual, olhandoFora(base, Vector3.new(-g * L / 2, chaoT + 4.6, 0), Vector3.new(-g, 0, 0)), 3, 2.2)
	-- degraus até a porta
	peca(quintal, Vector3.new(3.6, 0.8, 1.3), base * CFrame.new(xPorta, 0.4, -Lz / 2 - 2), Color3.fromRGB(150, 150, 146), Enum.Material.Concrete)
	peca(quintal, Vector3.new(3.6, chaoT, 1.3), base * CFrame.new(xPorta, chaoT / 2, -Lz / 2 - 0.7), Color3.fromRGB(150, 150, 146), Enum.Material.Concrete)

	-- dentro: cama no fundo do lado da porta, pia na outra ponta, mesinha no meio (a passagem da porta fica livre)
	local y = chaoT
	peca(moveis, Vector3.new(5.5, 1.4, 4.2), base * CFrame.new(-g * (L / 2 - ESP - 2.9), y + 0.7, Lz / 2 - ESP - 2.2),
		Color3.fromRGB(150, 130, 120), Enum.Material.Fabric)
	peca(moveis, Vector3.new(6, 3.2, 2), base * CFrame.new(g * (L / 2 - ESP - 3.2), y + 1.6, Lz / 2 - ESP - 1), Color3.fromRGB(180, 170, 150),
		Enum.Material.Wood)
	local mesa = base * CFrame.new(g * 3, y, 0.5)
	peca(moveis, Vector3.new(3, 0.25, 2.2), mesa * CFrame.new(0, 2.8, 0), Color3.fromRGB(200, 190, 160), Enum.Material.Plastic)
	peca(moveis, Vector3.new(0.4, 2.7, 0.4), mesa * CFrame.new(0, 1.35, 0), Color3.fromRGB(120, 120, 124), Enum.Material.Metal)
	lampada(visual, base * CFrame.new(0, y + alt - 1, 0), 18)

	-- quintal: tambor com fogo, pneus, cadeira de praia velha (longe do caminho da porta)
	local cfF = base * CFrame.new(-g * (L / 2 - 2), 0, -Lz / 2 - 5)
	tambor(quintal, cfF, Color3.fromRGB(90, 60, 40))
	local chama = enfeite(peca(quintal, Vector3.new(1, 0.2, 1), cfF * CFrame.new(0, 3.5, 0), Color3.new(), nil))
	chama.Transparency = 1
	local fogo = Instance.new("Fire")
	fogo.Size = 4
	fogo.Heat = 6
	fogo.Parent = chama
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 150, 60)
	luz.Range = 16
	luz.Brightness = 1.2
	luz.Parent = chama
	pneu(quintal, base * CFrame.new(g * (L / 2 - 1), 0.5, -Lz / 2 - 4))
	pneu(quintal, base * CFrame.new(g * (L / 2 - 1), 1.5, -Lz / 2 - 4))
	local cad = base * CFrame.new(g * (L / 2 - 6), 0, -Lz / 2 - 4.5) * CFrame.Angles(0, math.rad(30), 0)
	enfeite(peca(quintal, Vector3.new(2, 0.2, 2), cad * CFrame.new(0, 1.2, 0), Color3.fromRGB(40, 130, 160), Enum.Material.Fabric))
	enfeite(peca(quintal, Vector3.new(2, 2.4, 0.2), cad * CFrame.new(0, 2.2, 1) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(40, 130, 160),
		Enum.Material.Fabric))
	return m
end

local MONTADORES: { [string]: (string, { number }) -> Model } = {
	CasaAbandonada = casaAbandonada,
	Deposito = deposito,
	Oficina = oficina,
	Trailer = trailer,
}

-- escolhe QUAIS casas viram lugares abertos: bem espalhadas pela cidade (a mais longe das já escolhidas) e sempre
-- as mesmas (o jogador aprende onde ficam). Devolve { [índice da casa] = tipo }.
function LugaresAbertos.escolher(casas: { { number } }): { [number]: string }
	local C = Config.LugaresAbertos
	local escolhidas: { [number]: string } = {}
	if not C or #casas == 0 then
		return escolhidas
	end
	local quantas = math.min(C.quantidade or 0, #casas)
	local lista: { number } = {}
	-- começa pela casa mais perto do centro da cidade
	local melhor, menor = 1, math.huge
	for i, d in casas do
		local dist = d[1] * d[1] + d[2] * d[2]
		if dist < menor then
			melhor, menor = i, dist
		end
	end
	if quantas > 0 then
		table.insert(lista, melhor)
	end
	while #lista < quantas do
		local idx, maior = 0, -1
		for i, d in casas do
			if table.find(lista, i) then
				continue
			end
			local perto = math.huge
			for _, j in lista do
				local e = casas[j]
				perto = math.min(perto, (d[1] - e[1]) ^ 2 + (d[2] - e[2]) ^ 2)
			end
			if perto > maior then
				idx, maior = i, perto
			end
		end
		table.insert(lista, idx)
	end
	for n, i in lista do
		escolhidas[i] = C.ordem[((n - 1) % #C.ordem) + 1]
	end
	return escolhidas
end

-- monta um lugar no lote de uma casa e avisa o Saque (tag "LugarSaque")
function LugaresAbertos.montar(d: { number }, tipo: string, numero: number): Model?
	local montar = MONTADORES[tipo]
	if not montar then
		warn("[LugaresAbertos] tipo desconhecido: " .. tostring(tipo))
		return nil
	end
	local pasta = workspace:FindFirstChild("LugaresAbertos")
	if not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "LugaresAbertos"
		pasta.Parent = workspace
	end
	local m = montar(("%s_%d"):format(tipo, numero), d)
	m:SetAttribute("TipoSaque", tipo)
	m:SetAttribute("Nome", Config.LugaresAbertos.nomes[tipo] or tipo)
	m.WorldPivot = CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, math.rad(d[3]), 0)
	m.Parent = pasta
	CollectionService:AddTag(m, "LugarSaque")
	return m
end

return LugaresAbertos
