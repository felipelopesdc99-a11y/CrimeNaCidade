--!strict
-- PARQUE DA CIDADE (pedido do Felipe, 03/12/2026: "pode ter casas, árvores, um parque em algum lugar da cidade").
-- Montado por código pelo MontarCidade, num quarteirão inteiro reservado no gerar_cidade.py (tabela PARQUE).
-- Tem: gramado, cerca viva com 4 entradas, caminhos em cruz, praça redonda com chafariz (água saindo),
-- bancos de sentar, postes de luz, canteiros de flores, lixeiras, quadra de basquete e um portal com o nome.
-- As árvores são colocadas pelo gerador (modelos da Kenney), longe dos caminhos, da praça e da quadra.

local Parque = {}

local CAMINHO = 10        -- largura dos caminhos
local RAIO_PRACA = 24     -- raio da praça da fonte
local ALTURA_CERCA = 3.2

local COR_GRAMA = Color3.fromRGB(92, 140, 72)
local COR_CERCA = Color3.fromRGB(52, 92, 46)
local COR_PISO = Color3.fromRGB(184, 172, 152)
local COR_PEDRA = Color3.fromRGB(150, 146, 140)
local COR_MADEIRA = Color3.fromRGB(122, 84, 52)
local COR_FERRO = Color3.fromRGB(40, 42, 46)
local COR_AGUA = Color3.fromRGB(70, 140, 190)
local CORES_FLOR = {
	Color3.fromRGB(230, 70, 80), Color3.fromRGB(250, 200, 60), Color3.fromRGB(240, 130, 200),
	Color3.fromRGB(250, 250, 245), Color3.fromRGB(150, 90, 220),
}

local function peca(pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = pai
	return p
end

local function cilindro(pai: Instance, diametro: number, altura: number, pos: Vector3, cor: Color3, material: Enum.Material, props: { [string]: any }?): Part
	-- cilindro em pé (o eixo do cilindro do Roblox é o X: gira 90° no Z)
	local p = peca(pai, Vector3.new(altura, diametro, diametro), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function texto(parte: BasePart, face: Enum.NormalId, txt: string, cor: Color3)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0.3
	sg.Parent = parte
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = cor
	t.Text = txt
	t.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.16, 0)
	pad.PaddingBottom = UDim.new(0.16, 0)
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.Parent = t
end

-- banco de praça de madeira; "cf" fica no chão, no meio do banco, e quem senta olha para o -Z do cf
local function banco(pai: Instance, cf: CFrame)
	local m = Instance.new("Model")
	m.Name = "Banco"
	m.Parent = pai
	local assento = Instance.new("Seat")
	assento.Anchored = true
	assento.TopSurface = Enum.SurfaceType.Smooth
	assento.Size = Vector3.new(6, 0.5, 2)
	assento.CFrame = cf * CFrame.new(0, 1.75, 0)
	assento.Color = COR_MADEIRA
	assento.Material = Enum.Material.WoodPlanks
	assento.Parent = m
	peca(m, Vector3.new(6, 1.6, 0.4), cf * CFrame.new(0, 2.9, 1.0) * CFrame.Angles(math.rad(-12), 0, 0), COR_MADEIRA, Enum.Material.WoodPlanks)
	for _, lx in { -2.6, 2.6 } do
		peca(m, Vector3.new(0.4, 1.5, 2), cf * CFrame.new(lx, 0.75, 0), COR_FERRO, Enum.Material.Metal)
		peca(m, Vector3.new(0.4, 2.0, 0.4), cf * CFrame.new(lx, 2.6, 0.9), COR_FERRO, Enum.Material.Metal)
	end
	m.PrimaryPart = assento
end

local function poste(pai: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "PosteParque"
	m.Parent = pai
	cilindro(m, 0.6, 11, pos + Vector3.new(0, 5.5, 0), COR_FERRO, Enum.Material.Metal)
	cilindro(m, 1.2, 0.8, pos + Vector3.new(0, 0.4, 0), COR_FERRO, Enum.Material.Metal)
	local lampada = peca(m, Vector3.new(1.4, 1.6, 1.4), CFrame.new(pos + Vector3.new(0, 11.6, 0)), Color3.fromRGB(255, 236, 190), Enum.Material.Neon)
	peca(m, Vector3.new(2.0, 0.4, 2.0), CFrame.new(pos + Vector3.new(0, 12.6, 0)), COR_FERRO, Enum.Material.Metal)
	local luz = Instance.new("PointLight")
	luz.Range = 22
	luz.Brightness = 0.8
	luz.Color = Color3.fromRGB(255, 226, 170)
	luz.Parent = lampada
end

local function lixeira(pai: Instance, pos: Vector3)
	cilindro(pai, 1.6, 2.4, pos + Vector3.new(0, 1.2, 0), Color3.fromRGB(46, 104, 60), Enum.Material.Metal)
	cilindro(pai, 1.8, 0.3, pos + Vector3.new(0, 2.5, 0), COR_FERRO, Enum.Material.Metal)
end

local function canteiro(pai: Instance, centro: Vector3, tamanho: Vector2, semente: number)
	peca(pai, Vector3.new(tamanho.X + 0.8, 0.9, tamanho.Y + 0.8), CFrame.new(centro + Vector3.new(0, 0.45, 0)), COR_PEDRA, Enum.Material.Concrete)
	peca(pai, Vector3.new(tamanho.X, 0.3, tamanho.Y), CFrame.new(centro + Vector3.new(0, 0.95, 0)), Color3.fromRGB(86, 60, 42), Enum.Material.Ground)
	local rng = Random.new(semente)
	local n = math.floor(tamanho.X * tamanho.Y / 3)
	for _ = 1, n do
		local x = rng:NextNumber(-tamanho.X / 2 + 0.6, tamanho.X / 2 - 0.6)
		local z = rng:NextNumber(-tamanho.Y / 2 + 0.6, tamanho.Y / 2 - 0.6)
		local caule = peca(pai, Vector3.new(0.2, 0.8, 0.2), CFrame.new(centro + Vector3.new(x, 1.5, z)), Color3.fromRGB(60, 120, 50), Enum.Material.Grass)
		caule.CanCollide = false
		local flor = peca(pai, Vector3.new(0.7, 0.7, 0.7), CFrame.new(centro + Vector3.new(x, 2.0, z)), CORES_FLOR[rng:NextInteger(1, #CORES_FLOR)], Enum.Material.SmoothPlastic)
		flor.Shape = Enum.PartType.Ball
		flor.CanCollide = false
	end
end

local function chafariz(pai: Instance, centro: Vector3)
	local m = Instance.new("Model")
	m.Name = "Chafariz"
	m.Parent = pai
	-- bacia OCA (borda de pedra em gomos + fundo) com água do Terreno dentro: tem onda e reflexo de verdade
	local R = 10
	local gomos = 20
	for k = 0, gomos - 1 do
		local a = (k + 0.5) * 2 * math.pi / gomos
		local comp = 2 * math.pi * R / gomos + 0.4
		peca(m, Vector3.new(comp, 2.6, 1.2), CFrame.new(centro + Vector3.new(math.cos(a) * (R - 0.6), 1.3, math.sin(a) * (R - 0.6))) * CFrame.Angles(0, -a + math.pi / 2, 0),
			COR_PEDRA, Enum.Material.Slate)
	end
	cilindro(m, 2 * R, 0.4, centro + Vector3.new(0, 0.2, 0), Color3.fromRGB(70, 90, 96), Enum.Material.Slate)
	workspace.Terrain:FillCylinder(CFrame.new(centro + Vector3.new(0, 1.3, 0)), 1.8, R - 1.4, Enum.Material.Water)
	cilindro(m, 2.2, 6, centro + Vector3.new(0, 5, 0), COR_PEDRA, Enum.Material.Slate)
	cilindro(m, 7, 0.8, centro + Vector3.new(0, 7.6, 0), COR_PEDRA, Enum.Material.Slate)
	cilindro(m, 6, 0.3, centro + Vector3.new(0, 8.05, 0), COR_AGUA, Enum.Material.Glass, { Transparency = 0.4, CanCollide = false, Reflectance = 0.3 })
	local bico = cilindro(m, 0.8, 1.6, centro + Vector3.new(0, 8.8, 0), COR_PEDRA, Enum.Material.Slate)
	-- água saindo do bico e caindo na bacia
	local saida = Instance.new("Attachment")
	saida.Name = "Agua"
	saida.Parent = bico
	saida.WorldCFrame = CFrame.new(centro + Vector3.new(0, 9.6, 0)) -- sem giro: o "Top" aponta para cima
	local agua = Instance.new("ParticleEmitter")
	agua.EmissionDirection = Enum.NormalId.Top
	agua.Rate = 70
	agua.Lifetime = NumberRange.new(1.0, 1.4)
	agua.Speed = NumberRange.new(13, 16)
	agua.SpreadAngle = Vector2.new(9, 9)
	agua.Acceleration = Vector3.new(0, -34, 0)
	agua.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.25) })
	agua.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.8) })
	agua.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	agua.LightEmission = 0.3
	agua.Parent = saida
end

local function quadra(pai: Instance, centro: Vector3)
	local m = Instance.new("Model")
	m.Name = "QuadraBasquete"
	m.Parent = pai
	local L, C = 34, 20 -- comprido em X
	peca(m, Vector3.new(L + 4, 0.4, C + 4), CFrame.new(centro + Vector3.new(0, 0.2, 0)), Color3.fromRGB(70, 110, 150), Enum.Material.Concrete)
	peca(m, Vector3.new(L, 0.42, C), CFrame.new(centro + Vector3.new(0, 0.21, 0)), Color3.fromRGB(196, 110, 64), Enum.Material.Concrete)
	local branco = Color3.fromRGB(240, 240, 236)
	local function linha(tam: Vector3, off: Vector3)
		peca(m, tam, CFrame.new(centro + off + Vector3.new(0, 0.43, 0)), branco, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	linha(Vector3.new(L, 0.02, 0.3), Vector3.new(0, 0, C / 2))
	linha(Vector3.new(L, 0.02, 0.3), Vector3.new(0, 0, -C / 2))
	linha(Vector3.new(0.3, 0.02, C), Vector3.new(L / 2, 0, 0))
	linha(Vector3.new(0.3, 0.02, C), Vector3.new(-L / 2, 0, 0))
	linha(Vector3.new(0.3, 0.02, C), Vector3.new(0, 0, 0))
	for _, s in { -1, 1 } do
		linha(Vector3.new(6, 0.02, 0.3), Vector3.new(s * (L / 2 - 3), 0, 3))
		linha(Vector3.new(6, 0.02, 0.3), Vector3.new(s * (L / 2 - 3), 0, -3))
		linha(Vector3.new(0.3, 0.02, 6), Vector3.new(s * (L / 2 - 6), 0, 0))
		-- tabela: poste, braço, tabela e aro
		local base = centro + Vector3.new(s * (L / 2 + 1.2), 0, 0)
		cilindro(m, 0.7, 11, base + Vector3.new(0, 5.5, 0), COR_FERRO, Enum.Material.Metal)
		peca(m, Vector3.new(2.2, 0.5, 0.5), CFrame.new(base + Vector3.new(-s * 1.1, 10.6, 0)), COR_FERRO, Enum.Material.Metal)
		local tabela = peca(m, Vector3.new(0.3, 3.6, 6), CFrame.new(base + Vector3.new(-s * 2.2, 11.2, 0)), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic)
		peca(m, Vector3.new(0.32, 1.4, 2.0), tabela.CFrame * CFrame.new(0, -0.5, 0), Color3.fromRGB(200, 60, 50), Enum.Material.SmoothPlastic, { CanCollide = false })
		local aro = centro + Vector3.new(s * (L / 2 + 1.2 - 2.2 - 1.1), 10.2, 0)
		for k = 0, 11 do
			local a = k * math.pi / 6
			peca(m, Vector3.new(0.18, 0.18, 0.55), CFrame.new(aro + Vector3.new(math.cos(a) * 0.9, 0, math.sin(a) * 0.9)) * CFrame.Angles(0, -a, 0),
				Color3.fromRGB(230, 90, 40), Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- alambrado baixo em volta (deixa um vão no meio de cada lado comprido)
	for _, s in { -1, 1 } do
		for _, meio in { -1, 1 } do
			peca(m, Vector3.new(L / 2 - 3, 2.4, 0.2), CFrame.new(centro + Vector3.new(meio * (L / 4 + 1.5), 1.6, s * (C / 2 + 2))), COR_FERRO, Enum.Material.DiamondPlate, { Transparency = 0.55 })
		end
		peca(m, Vector3.new(0.2, 2.4, C + 4), CFrame.new(centro + Vector3.new(s * (L / 2 + 2), 1.6, 0)), COR_FERRO, Enum.Material.DiamondPlate, { Transparency = 0.55 })
	end
end

-- portal com o nome na entrada; "cf" no chão, no meio da entrada, olhando para fora (para a rua)
local function portal(pai: Instance, cf: CFrame, largura: number)
	local m = Instance.new("Model")
	m.Name = "PortalParque"
	m.Parent = pai
	for _, s in { -1, 1 } do
		peca(m, Vector3.new(1.6, 12, 1.6), cf * CFrame.new(s * (largura / 2 + 0.8), 6, 0), Color3.fromRGB(110, 76, 50), Enum.Material.Brick)
		peca(m, Vector3.new(2.2, 0.8, 2.2), cf * CFrame.new(s * (largura / 2 + 0.8), 12.4, 0), COR_PEDRA, Enum.Material.Concrete)
	end
	local placa = peca(m, Vector3.new(largura + 4, 3, 0.8), cf * CFrame.new(0, 10.4, 0), Color3.fromRGB(42, 82, 52), Enum.Material.Wood)
	texto(placa, Enum.NormalId.Front, "PARQUE DA CIDADE", Color3.fromRGB(250, 236, 200))
	texto(placa, Enum.NormalId.Back, "PARQUE DA CIDADE", Color3.fromRGB(250, 236, 200))
end

-- dados = { xmin, xmax, zmin, zmax, quadraX, quadraZ } (gerado pelo gerar_cidade.py)
function Parque.montar(dados: { number }, pastaPai: Instance)
	local x0, x1, z0, z1 = dados[1], dados[2], dados[3], dados[4]
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local W, D = x1 - x0, z1 - z0
	local pasta = Instance.new("Model")
	pasta.Name = "Parque"
	pasta.Parent = pastaPai

	-- gramado (um pouco acima do chão, sem cobrir a calçada da rua)
	peca(pasta, Vector3.new(W, 0.3, D), CFrame.new(cx, 0.15, cz), COR_GRAMA, Enum.Material.Grass)

	-- caminhos em cruz, de ponta a ponta (passam pelas entradas da cerca)
	peca(pasta, Vector3.new(CAMINHO, 0.36, D), CFrame.new(cx, 0.18, cz), COR_PISO, Enum.Material.Pavement)
	peca(pasta, Vector3.new(W, 0.36, CAMINHO), CFrame.new(cx, 0.18, cz), COR_PISO, Enum.Material.Pavement)
	-- praça redonda da fonte
	cilindro(pasta, RAIO_PRACA * 2, 0.4, Vector3.new(cx, 0.2, cz), COR_PISO, Enum.Material.Pavement)

	-- cerca viva em volta, com entrada no fim de cada caminho
	local vao = CAMINHO + 2
	local function cerca(a: Vector3, b: Vector3)
		local meio = (a + b) / 2
		local comp = (b - a).Magnitude
		if comp < 1 then
			return
		end
		local cf = CFrame.lookAt(meio, b) -- comprimento no Z
		peca(pasta, Vector3.new(2.4, ALTURA_CERCA, comp), cf + Vector3.new(0, ALTURA_CERCA / 2, 0), COR_CERCA, Enum.Material.Grass)
	end
	local y = 0
	cerca(Vector3.new(x0 + 1.2, y, z0 + 1.2), Vector3.new(cx - vao / 2, y, z0 + 1.2))
	cerca(Vector3.new(cx + vao / 2, y, z0 + 1.2), Vector3.new(x1 - 1.2, y, z0 + 1.2))
	cerca(Vector3.new(x0 + 1.2, y, z1 - 1.2), Vector3.new(cx - vao / 2, y, z1 - 1.2))
	cerca(Vector3.new(cx + vao / 2, y, z1 - 1.2), Vector3.new(x1 - 1.2, y, z1 - 1.2))
	cerca(Vector3.new(x0 + 1.2, y, z0 + 1.2), Vector3.new(x0 + 1.2, y, cz - vao / 2))
	cerca(Vector3.new(x0 + 1.2, y, cz + vao / 2), Vector3.new(x0 + 1.2, y, z1 - 1.2))
	cerca(Vector3.new(x1 - 1.2, y, z0 + 1.2), Vector3.new(x1 - 1.2, y, cz - vao / 2))
	cerca(Vector3.new(x1 - 1.2, y, cz + vao / 2), Vector3.new(x1 - 1.2, y, z1 - 1.2))

	-- portais com o nome nas entradas que dão para as ruas (sul = z1, oeste = x0, leste = x1)
	portal(pasta, CFrame.lookAt(Vector3.new(cx, 0, z1 - 1.2), Vector3.new(cx, 0, z1 + 10)), vao)
	portal(pasta, CFrame.lookAt(Vector3.new(x0 + 1.2, 0, cz), Vector3.new(x0 - 10, 0, cz)), vao)
	portal(pasta, CFrame.lookAt(Vector3.new(x1 - 1.2, 0, cz), Vector3.new(x1 + 10, 0, cz)), vao)

	-- chafariz no meio, bancos em volta da praça olhando para a fonte, canteiros entre os caminhos
	local centro = Vector3.new(cx, 0.4, cz)
	chafariz(pasta, centro)
	for k = 0, 7 do
		local a = math.rad(22.5 + k * 45) -- entre os caminhos
		local p = centro + Vector3.new(math.cos(a), 0, math.sin(a)) * (RAIO_PRACA - 3)
		-- o assento olha para o -Z do cf: aponta o -Z para a fonte
		banco(pasta, CFrame.lookAt(p, Vector3.new(cx, p.Y, cz)))
		if k % 2 == 0 then
			lixeira(pasta, centro + Vector3.new(math.cos(a + 0.2), 0, math.sin(a + 0.2)) * (RAIO_PRACA - 2.5))
		end
	end
	for _, d in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		canteiro(pasta, centro + d * 12.5, Vector2.new(4, 4), math.floor(cx + d.X * 7 + d.Z * 13))
	end

	-- postes e bancos ao longo dos caminhos
	local passo = 22
	local t = RAIO_PRACA + 8
	local lado = 1
	while t < math.max(W, D) / 2 - 6 do
		for _, dir in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
			local limite = if dir.X ~= 0 then W / 2 - 6 else D / 2 - 6
			if t < limite then
				local lateral = Vector3.new(dir.Z, 0, dir.X) * lado
				local p = Vector3.new(cx, 0.36, cz) + dir * t
				poste(pasta, p + lateral * (CAMINHO / 2 + 1.2))
				-- banco do outro lado, olhando para o caminho
				local pb = p - lateral * (CAMINHO / 2 + 2.2)
				banco(pasta, CFrame.lookAt(pb, pb + lateral))
			end
		end
		t += passo
		lado = -lado
	end

	-- quadra de basquete num canto
	if dados[5] and dados[6] then
		quadra(pasta, Vector3.new(dados[5], 0.3, dados[6]))
	end
end

return Parque
