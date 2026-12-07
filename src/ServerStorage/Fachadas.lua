--[[
	FACHADAS — fileiras de lojas COLADAS umas nas outras nas avenidas principais (cara de cidade de verdade).
	Chamado pelo MontarCidade (as posições vêm do gerador ferramentas/gerar_cidade.py: tabelas LOJAS, CALCADAS, PLACAS_P).

	Cada loja: prédio de tijolo de 2 a 4 andares, térreo com vitrine de vidro (dá para ver prateleiras e a luz
	acesa lá dentro), letreiro com o nome, toldo, janelas com moldura nos andares de cima (algumas acesas),
	cornijas entre os andares e platibanda no topo. Na frente, uma calçada larga; na beira, placas azuis "P".

	Coordenadas locais de cada loja: a vitrine fica em z = 0 e o prédio vai para trás (z negativo); x = largura.
	A frente (+Z local) aponta para a avenida (giro igual ao das casas do gerador).
]]
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local Fachadas = {}

local PROF = 22 -- profundidade (igual ao LOJA_PROF do gerador)
local TERREO = 13 -- altura do térreo (loja)
local ANDAR = 11 -- altura de cada andar de cima
local FUNDO_LOJA = 7 -- quanto dá para ver para dentro da vitrine

local ESTILOS = {
	{ parede = Color3.fromRGB(140, 62, 48), detalhe = Color3.fromRGB(205, 198, 185), toldo = Color3.fromRGB(30, 95, 60), material = Enum.Material.Brick },
	{ parede = Color3.fromRGB(102, 68, 54), detalhe = Color3.fromRGB(196, 186, 165), toldo = Color3.fromRGB(150, 30, 35), material = Enum.Material.Brick },
	{ parede = Color3.fromRGB(178, 150, 118), detalhe = Color3.fromRGB(238, 232, 220), toldo = Color3.fromRGB(30, 60, 125), material = Enum.Material.Brick },
	{ parede = Color3.fromRGB(122, 122, 126), detalhe = Color3.fromRGB(222, 222, 222), toldo = Color3.fromRGB(205, 140, 30), material = Enum.Material.Concrete },
	{ parede = Color3.fromRGB(158, 84, 60), detalhe = Color3.fromRGB(58, 58, 64), toldo = Color3.fromRGB(25, 25, 30), material = Enum.Material.Brick },
	{ parede = Color3.fromRGB(86, 96, 82), detalhe = Color3.fromRGB(216, 206, 182), toldo = Color3.fromRGB(120, 30, 90), material = Enum.Material.Plaster },
}
local CORES_LETREIRO = {
	{ fundo = Color3.fromRGB(20, 22, 28), texto = Color3.fromRGB(255, 255, 255) },
	{ fundo = Color3.fromRGB(190, 30, 35), texto = Color3.fromRGB(255, 255, 255) },
	{ fundo = Color3.fromRGB(250, 205, 40), texto = Color3.fromRGB(25, 25, 25) },
	{ fundo = Color3.fromRGB(25, 70, 150), texto = Color3.fromRGB(255, 255, 255) },
	{ fundo = Color3.fromRGB(240, 240, 235), texto = Color3.fromRGB(180, 20, 30) },
	{ fundo = Color3.fromRGB(20, 110, 70), texto = Color3.fromRGB(255, 240, 200) },
}
local CORES_PRODUTO = {
	Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 130, 220), Color3.fromRGB(250, 200, 50), Color3.fromRGB(80, 180, 90),
	Color3.fromRGB(240, 240, 240), Color3.fromRGB(230, 120, 40), Color3.fromRGB(150, 80, 180),
}

local function peca(pai: Instance, base: CFrame, tamanho: Vector3, pos: Vector3, cor: Color3, material: Enum.Material, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = tamanho
	p.CFrame = base * CFrame.new(pos)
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

local function texto(parte: BasePart, face: Enum.NormalId, txt: string, corTexto: Color3, fonte: Enum.Font?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0.3
	sg.Parent = parte
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = fonte or Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = corTexto
	t.Text = txt
	t.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.14, 0)
	pad.PaddingBottom = UDim.new(0.14, 0)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = t
	return t
end

-- número "aleatório" fixo a partir da posição (a mesma loja sempre sai igual)
local function sorte(x: number, z: number, k: number): number
	local v = math.sin(x * 12.9898 + z * 78.233 + k * 37.719) * 43758.5453
	return v - math.floor(v)
end

local SEM_COLISAO = { CanCollide = false, CanQuery = false, CanTouch = false }

-- janela com verga em cima e peitoril embaixo (acesa = luz amarelada de dentro)
local function janela(m: Instance, base: CFrame, jx: number, y: number, E, acesa: boolean)
	peca(m, base, Vector3.new(3.2, 6, 0.3), Vector3.new(jx, y, 0.02),
		if acesa then Color3.fromRGB(236, 206, 150) else Color3.fromRGB(52, 64, 78),
		if acesa then Enum.Material.SmoothPlastic else Enum.Material.Glass, { Reflectance = if acesa then 0 else 0.2, CanQuery = false })
	peca(m, base, Vector3.new(3.9, 0.5, 0.6), Vector3.new(jx, y + 3.25, 0.15), E.detalhe, Enum.Material.Concrete, SEM_COLISAO) -- verga
	peca(m, base, Vector3.new(3.9, 0.35, 0.8), Vector3.new(jx, y - 3.15, 0.25), E.detalhe, Enum.Material.Concrete, SEM_COLISAO) -- peitoril
end

-- térreo de LOJA: vitrine de vidro com prateleiras e luz dentro, letreiro e toldo
local function terreoLoja(m: Instance, base: CFrame, w: number, E, L, x: number, z: number, nome: string)
	local semColisao = SEM_COLISAO
	-- fundo do térreo (atrás da área que aparece pela vitrine)
	peca(m, base, Vector3.new(w, TERREO, PROF - FUNDO_LOJA), Vector3.new(0, TERREO / 2, -FUNDO_LOJA - (PROF - FUNDO_LOJA) / 2), E.parede, E.material)
	-- pilares dos lados da vitrine
	for _, lado in { -1, 1 } do
		peca(m, base, Vector3.new(1.2, TERREO, FUNDO_LOJA), Vector3.new(lado * (w / 2 - 0.6), TERREO / 2, -FUNDO_LOJA / 2), E.parede, E.material)
	end

	-- dentro da loja: piso, parede do fundo clara com luz, prateleiras com produtos e balcão
	local larguraDentro = w - 2.4
	peca(m, base, Vector3.new(larguraDentro, 0.6, FUNDO_LOJA), Vector3.new(0, 0.3, -FUNDO_LOJA / 2), Color3.fromRGB(205, 200, 190), Enum.Material.Marble)
	local fundo = peca(m, base, Vector3.new(larguraDentro, TERREO - 0.6, 0.2), Vector3.new(0, 0.6 + (TERREO - 0.6) / 2, -FUNDO_LOJA + 0.1),
		Color3.fromRGB(236, 232, 222), Enum.Material.SmoothPlastic, semColisao)
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 230, 190)
	luz.Brightness = 1.2
	luz.Range = 12
	luz.Shadows = false
	luz.Parent = fundo
	local nPrat = math.max(1, math.floor(larguraDentro / 7))
	for i = 1, nPrat do
		local px = -larguraDentro / 2 + (i - 0.5) * (larguraDentro / nPrat)
		peca(m, base, Vector3.new(4.6, 0.3, 1.2), Vector3.new(px, 3.2, -FUNDO_LOJA + 0.9), Color3.fromRGB(110, 80, 55), Enum.Material.Wood, semColisao)
		peca(m, base, Vector3.new(4.6, 0.3, 1.2), Vector3.new(px, 5.6, -FUNDO_LOJA + 0.9), Color3.fromRGB(110, 80, 55), Enum.Material.Wood, semColisao)
		for j = 1, 3 do
			local cor = CORES_PRODUTO[1 + math.floor(sorte(x + i, z + j, 2) * #CORES_PRODUTO)]
			peca(m, base, Vector3.new(1, 1.4, 0.8), Vector3.new(px - 1.5 + (j - 1) * 1.5, 4.05, -FUNDO_LOJA + 0.9), cor, Enum.Material.SmoothPlastic, semColisao)
		end
	end
	peca(m, base, Vector3.new(3, 3.2, 1.4), Vector3.new(larguraDentro / 2 - 2, 2.2, -2.6), Color3.fromRGB(60, 60, 66), Enum.Material.SmoothPlastic, semColisao)

	-- vitrine (vidro) e letreiro logo acima
	peca(m, base, Vector3.new(larguraDentro, TERREO - 3.2, 0.3), Vector3.new(0, 0.6 + (TERREO - 3.2) / 2, -0.3),
		Color3.fromRGB(170, 200, 212), Enum.Material.Glass, { Transparency = 0.6, Reflectance = 0.08 })
	peca(m, base, Vector3.new(larguraDentro, 0.3, 0.5), Vector3.new(0, 0.75, -0.2), E.detalhe, Enum.Material.Metal) -- rodapé da vitrine
	local letreiro = peca(m, base, Vector3.new(larguraDentro, 2.4, 0.6), Vector3.new(0, TERREO - 1.4, -0.2), L.fundo, Enum.Material.SmoothPlastic)
	texto(letreiro, Enum.NormalId.Back, nome, L.texto) -- Back = +Z local = para a rua

	-- toldo inclinado (nem toda loja tem)
	if sorte(x, z, 3) < 0.7 then
		local toldo = peca(m, base, Vector3.new(larguraDentro + 0.4, 0.25, 3.4), Vector3.new(0, TERREO - 3.5, 1.5), E.toldo, Enum.Material.Fabric)
		toldo.CFrame = base * CFrame.new(0, TERREO - 3.5, 1.5) * CFrame.Angles(math.rad(20), 0, 0)
	end
end

-- térreo ABERTO (lojas de visual, Config.LojasVisual): dá para entrar. Paredes, teto, piso "Piso" na altura da
-- calçada, vitrines "Vidro" dos lados de uma porta aberta no meio, letreiro e toldo na cor da loja. Os móveis, o
-- balcão e as luzes são postos depois pelo Sistemas/LojasVisual.lua (o modelo guarda Largura/Profundidade/Altura).
local PORTA = 7
local function terreoAberto(m: Instance, base: CFrame, w: number, E, L, nome: string, corLoja: Color3?)
	local meio = w - 2 -- largura de dentro
	for _, lado in { -1, 1 } do
		local p = peca(m, base, Vector3.new(1, TERREO, PROF), Vector3.new(lado * (w / 2 - 0.5), TERREO / 2, -PROF / 2), E.parede, E.material)
		p.Name = "Parede"
	end
	peca(m, base, Vector3.new(w, TERREO, 1), Vector3.new(0, TERREO / 2, -PROF + 0.5), E.parede, E.material).Name = "Parede"
	peca(m, base, Vector3.new(w, 0.8, PROF), Vector3.new(0, TERREO - 0.4, -PROF / 2), Color3.fromRGB(235, 232, 225), Enum.Material.SmoothPlastic).Name = "Teto"
	peca(m, base, Vector3.new(meio, 0.5, PROF - 1), Vector3.new(0, 0.25, -(PROF - 1) / 2), Color3.fromRGB(205, 200, 190), Enum.Material.Marble).Name = "Piso"
	-- frente: vitrine dos dois lados da porta + faixa de parede em cima ("Fachada")
	local vidro = (meio - PORTA) / 2
	local altoVidro = 9.1
	for _, lado in { -1, 1 } do
		local v = peca(m, base, Vector3.new(vidro, altoVidro - 0.5, 0.3), Vector3.new(lado * (PORTA / 2 + vidro / 2), 0.5 + (altoVidro - 0.5) / 2, -0.3),
			Color3.fromRGB(170, 200, 212), Enum.Material.Glass, { Transparency = 0.6, Reflectance = 0.08 })
		v.Name = "Vidro"
		peca(m, base, Vector3.new(0.5, altoVidro, 0.6), Vector3.new(lado * PORTA / 2, altoVidro / 2, -0.3), E.detalhe, Enum.Material.Metal).Name = "Batente"
		peca(m, base, Vector3.new(vidro, 0.3, 0.5), Vector3.new(lado * (PORTA / 2 + vidro / 2), 0.65, -0.2), E.detalhe, Enum.Material.Metal) -- rodapé
	end
	peca(m, base, Vector3.new(w, TERREO - altoVidro, 0.8), Vector3.new(0, (altoVidro + TERREO) / 2, -0.4), E.parede, E.material).Name = "Fachada"
	local letreiro = peca(m, base, Vector3.new(meio, 2.4, 0.6), Vector3.new(0, TERREO - 1.4, 0.3), L.fundo, Enum.Material.SmoothPlastic)
	letreiro.Name = "Letreiro"
	local t = texto(letreiro, Enum.NormalId.Back, nome, L.texto)
	if corLoja then
		letreiro.Color = Color3.fromRGB(18, 18, 22)
		t.TextColor3 = corLoja
	end
	local toldo = peca(m, base, Vector3.new(meio + 0.4, 0.25, 3.4), Vector3.new(0, altoVidro + 0.2, 1.7), corLoja or E.toldo, Enum.Material.Fabric, SEM_COLISAO)
	toldo.CFrame = base * CFrame.new(0, altoVidro + 0.2, 1.7) * CFrame.Angles(math.rad(20), 0, 0)
end

-- loja de visual que fica nesta fachada (Config.LojasVisual.lojas[id].fachada = x, z da tabela LOJAS)
local function lojaVisual(x: number, z: number)
	local LV = Config.LojasVisual
	if not LV then
		return nil
	end
	for id, loja in LV.lojas do
		if loja.fachada and math.abs(loja.fachada.X - x) < 1 and math.abs(loja.fachada.Y - z) < 1 then
			return id, loja
		end
	end
	return nil
end

-- térreo de PRÉDIO RESIDENCIAL: parede cheia, porta de entrada no meio com marquise e luminária, janelas dos lados
local function terreoResidencial(m: Instance, base: CFrame, w: number, E, x: number, z: number)
	peca(m, base, Vector3.new(w, TERREO, PROF), Vector3.new(0, TERREO / 2, -PROF / 2), E.parede, E.material)
	peca(m, base, Vector3.new(5.2, 9.6, 0.5), Vector3.new(0, 0.5 + 4.8, 0.1), E.detalhe, Enum.Material.Concrete) -- batente
	peca(m, base, Vector3.new(4, 8.6, 0.3), Vector3.new(0, 0.5 + 4.3, 0.3), Color3.fromRGB(70, 45, 30), Enum.Material.Wood) -- porta
	peca(m, base, Vector3.new(1.4, 1.2, 0.2), Vector3.new(0, 7.6, 0.5), Color3.fromRGB(150, 190, 210), Enum.Material.Glass, SEM_COLISAO) -- vidrinho da porta
	peca(m, base, Vector3.new(6.4, 0.4, 2.4), Vector3.new(0, 10.3, 1.1), E.detalhe, Enum.Material.Concrete) -- marquise
	local lamp = peca(m, base, Vector3.new(0.6, 0.9, 0.4), Vector3.new(3.4, 8.4, 0.35), Color3.fromRGB(255, 220, 160), Enum.Material.Neon, SEM_COLISAO)
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 210, 150)
	luz.Brightness = 0.8
	luz.Range = 9
	luz.Parent = lamp
	local nJan = math.max(1, math.floor((w - 2) / 5.5))
	local passo = w / nJan
	for i = 1, nJan do
		local jx = -w / 2 + (i - 0.5) * passo
		if math.abs(jx) > 4.6 then
			janela(m, base, jx, TERREO / 2 + 0.6, E, sorte(x + jx, z, 5) < 0.12)
		end
	end
end

local function montarLoja(dados, pasta: Instance)
	local x, z, giro, w, andares, estilo, nome = dados[1], dados[2], dados[3], dados[4], dados[5], dados[6], dados[7]
	local E = ESTILOS[estilo] or ESTILOS[1]
	local L = CORES_LETREIRO[1 + math.floor(sorte(x, z, 1) * #CORES_LETREIRO)]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local altura = TERREO + (andares - 1) * ANDAR

	local m = Instance.new("Model")
	m.Name = if nome == "" then "PredioResidencial" else "Loja_" .. nome
	local semColisao = SEM_COLISAO

	-- corpo dos andares de cima (igual para loja e prédio residencial); loja de 1 andar = só o térreo
	if andares > 1 then
		peca(m, base, Vector3.new(w, altura - TERREO, PROF), Vector3.new(0, TERREO + (altura - TERREO) / 2, -PROF / 2), E.parede, E.material)
	end

	local idVisual, visual = lojaVisual(x, z)
	if visual then
		m.Name = visual.modelo
		m:SetAttribute("LojaVisual", idVisual)
		m:SetAttribute("Largura", w)
		m:SetAttribute("Profundidade", PROF)
		m:SetAttribute("Altura", TERREO)
		m.WorldPivot = base
		terreoAberto(m, base, w, E, L, visual.nome, visual.cor)
	elseif nome == "" then
		terreoResidencial(m, base, w, E, x, z)
	else
		terreoLoja(m, base, w, E, L, x, z, nome)
	end

	-- cornija entre o térreo e o 1º andar, e entre os andares
	for f = 0, andares - 2 do
		peca(m, base, Vector3.new(w, 0.6, 0.7), Vector3.new(0, TERREO + f * ANDAR, 0.15), E.detalhe, Enum.Material.Concrete)
	end

	-- janelas dos andares de cima (moldura em cima e peitoril embaixo; algumas com luz acesa)
	local nJan = math.max(1, math.floor((w - 2) / 5.5))
	local passo = w / nJan
	for f = 1, andares - 1 do
		local y = TERREO + (f - 1) * ANDAR + ANDAR / 2 + 0.3
		for i = 1, nJan do
			local jx = -w / 2 + (i - 0.5) * passo
			janela(m, base, jx, y, E, sorte(x + jx, z + f, 4) < 0.18)
		end
	end

	-- topo: cornija larga + platibanda; pilastra na divisa com a vizinha
	peca(m, base, Vector3.new(w + 0.3, 1, 1.2), Vector3.new(0, altura + 0.3, 0.2), E.detalhe, Enum.Material.Concrete)
	peca(m, base, Vector3.new(w, 1.4, 0.6), Vector3.new(0, altura + 1.5, -0.3), E.parede, E.material)
	if andares > 1 then
		peca(m, base, Vector3.new(0.6, altura - TERREO, 0.4), Vector3.new(w / 2 - 0.3, TERREO + (altura - TERREO) / 2, 0.1), E.detalhe, Enum.Material.Concrete, semColisao)
	end

	m.Parent = pasta
end

local function montarPlacaP(dados, pasta: Instance)
	local base = CFrame.new(dados[1], 0, dados[2]) * CFrame.Angles(0, math.rad(dados[3]), 0)
	local m = Instance.new("Model")
	m.Name = "PlacaEstacionamento"
	local poste = peca(m, base, Vector3.new(7.5, 0.3, 0.3), Vector3.new(0, 4.25, 0), Color3.fromRGB(70, 72, 76), Enum.Material.Metal)
	poste.Shape = Enum.PartType.Cylinder
	poste.CFrame = base * CFrame.new(0, 4.25, 0) * CFrame.Angles(0, 0, math.rad(90))
	-- a placa fica de frente para quem anda pela rua (normal ao longo da rua = eixo X local)
	peca(m, base, Vector3.new(0.12, 2.3, 2.3), Vector3.new(0, 7.2, 0), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic)
	local placa = peca(m, base, Vector3.new(0.2, 2, 2), Vector3.new(0, 7.2, 0), Color3.fromRGB(20, 85, 190), Enum.Material.SmoothPlastic)
	texto(placa, Enum.NormalId.Left, "P", Color3.new(1, 1, 1))
	texto(placa, Enum.NormalId.Right, "P", Color3.new(1, 1, 1))
	m.Parent = pasta
end

function Fachadas.montar(lojas, calcadas, placas, pastaPai: Instance, verAgora: boolean?)
	local pasta = Instance.new("Folder")
	pasta.Name = "Lojas"
	pasta.Parent = pastaPai
	-- calçadas largas (concreto) na frente das lojas, com meio-fio do lado da rua
	for _, c in calcadas do
		local base = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(c[3]), 0)
		peca(pasta, base, Vector3.new(c[4], 0.5, c[5]), Vector3.new(0, 0.25, 0), Color3.fromRGB(178, 176, 170), Enum.Material.Concrete)
		peca(pasta, base, Vector3.new(c[4], 0.6, 0.5), Vector3.new(0, 0.3, c[5] / 2 - 0.25), Color3.fromRGB(140, 140, 138), Enum.Material.Concrete)
	end
	for i, dados in lojas do
		montarLoja(dados, pasta)
		if not verAgora and i % 4 == 0 then
			task.wait()
		end
	end
	for _, dados in placas do
		montarPlacaP(dados, pasta)
	end
end

return Fachadas
