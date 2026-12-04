--!strict
--[[
	CASAS AMERICANAS (pedido do Felipe, 03/12/2026: "menos prédios, casas também, que pareça uma cidade dos EUA").
	Montadas por código a partir das tabelas CASAS_EUA e EXTRAS_BAIRRO que o ferramentas/gerar_cidade.py gera
	dentro do MontarCidade.lua.

	Cada casa (poucas peças, ~45): fundação, corpo com "siding" colorido (ou tijolo), telhado de duas águas com
	beiral, garagem de um andar com portão, porta com moldura, varanda (às vezes com telhadinho e colunas),
	janelas com moldura branca e persianas, cerca-viva embaixo das janelas e, às vezes, chaminé.
	A FRENTE da casa é o -Z local (LookVector) e aponta para a rua; a garagem fica no lado `garagem` (-1/1 em X local).
	As casas são sólidas (não dá para entrar) e as balas acertam as paredes — menos as poucas que viram lugares
	abertos com saque (ServerStorage.LugaresAbertos, escolhidas por Config.LugaresAbertos).

	Bairro (EXTRAS_BAIRRO): 1 calçada de concreto na beira da rua, 2 entrada de carro, 3 caminho até a porta,
	4 caixa de correio.
]]

local CasasEUA = {}

local G = 11 -- largura da garagem (mesmo valor no gerar_cidade.py)
local ANDAR = 10 -- altura de cada andar
local BASE = 1.2 -- fundação (a varanda fica nessa altura)
local ALT_GARAGEM = 9

type Estilo = { parede: Color3, tijolo: boolean, telhado: Color3, porta: Color3, persiana: Color3 }
local ESTILOS: { Estilo } = {
	{ parede = Color3.fromRGB(236, 236, 230), tijolo = false, telhado = Color3.fromRGB(58, 60, 66), porta = Color3.fromRGB(150, 38, 38), persiana = Color3.fromRGB(38, 40, 46) },
	{ parede = Color3.fromRGB(168, 194, 214), tijolo = false, telhado = Color3.fromRGB(68, 70, 76), porta = Color3.fromRGB(30, 45, 82), persiana = Color3.fromRGB(240, 240, 236) },
	{ parede = Color3.fromRGB(214, 200, 168), tijolo = false, telhado = Color3.fromRGB(88, 68, 54), porta = Color3.fromRGB(40, 72, 52), persiana = Color3.fromRGB(78, 56, 40) },
	{ parede = Color3.fromRGB(234, 220, 160), tijolo = false, telhado = Color3.fromRGB(84, 84, 90), porta = Color3.fromRGB(240, 240, 236), persiana = Color3.fromRGB(44, 74, 54) },
	{ parede = Color3.fromRGB(164, 180, 150), tijolo = false, telhado = Color3.fromRGB(56, 58, 62), porta = Color3.fromRGB(118, 80, 50), persiana = Color3.fromRGB(240, 240, 236) },
	{ parede = Color3.fromRGB(150, 156, 162), tijolo = false, telhado = Color3.fromRGB(44, 44, 50), porta = Color3.fromRGB(160, 40, 40), persiana = Color3.fromRGB(240, 240, 236) },
	{ parede = Color3.fromRGB(150, 76, 60), tijolo = true, telhado = Color3.fromRGB(54, 54, 58), porta = Color3.fromRGB(240, 240, 236), persiana = Color3.fromRGB(36, 36, 40) },
	{ parede = Color3.fromRGB(190, 152, 116), tijolo = true, telhado = Color3.fromRGB(86, 66, 52), porta = Color3.fromRGB(30, 45, 82), persiana = Color3.fromRGB(240, 240, 236) },
}

local BRANCO = Color3.fromRGB(242, 242, 238)
local VIDRO = Color3.fromRGB(58, 78, 98)
local CONCRETO = Color3.fromRGB(186, 184, 178)
local ASFALTO = Color3.fromRGB(84, 84, 86) -- igual ao Config.Ruas.corAsfalto (material Asphalt, como as ruas grandes)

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

-- telhado de duas águas com a cumeeira no eixo X local: oitões (triângulos) na cor da parede + duas placas de telhado
local function telhado(pai: Instance, base: CFrame, largura: number, prof: number, topo: number, alturaTelhado: number,
	corParede: Color3, corTelhado: Color3, materialParede: Enum.Material)
	local meia = prof / 2
	-- WedgePart: a rampa sobe do -Z (baixo) para o +Z (alto)
	peca(pai, Vector3.new(largura, alturaTelhado, meia), base * CFrame.new(0, topo + alturaTelhado / 2, -meia / 2),
		corParede, materialParede, "WedgePart")
	peca(pai, Vector3.new(largura, alturaTelhado, meia),
		base * CFrame.new(0, topo + alturaTelhado / 2, meia / 2) * CFrame.Angles(0, math.pi, 0), corParede, materialParede, "WedgePart")
	local ang = math.atan2(alturaTelhado, meia)
	local comp = math.sqrt(meia * meia + alturaTelhado * alturaTelhado)
	local beiral = 1.4
	local esp = 0.6
	for _, s in { -1, 1 } do
		-- s = -1 água da frente, s = 1 água de trás
		local cf = base * CFrame.new(0, topo + alturaTelhado / 2, s * meia / 2) * CFrame.Angles(s * ang, 0, 0)
		cf = cf * CFrame.new(0, esp / 2, s * beiral / 2)
		peca(pai, Vector3.new(largura + beiral * 2, esp, comp + beiral), cf, corTelhado, Enum.Material.Slate)
	end
	-- cumeeira
	peca(pai, Vector3.new(largura + beiral * 2, 0.5, 0.9), base * CFrame.new(0, topo + alturaTelhado + 0.35, 0), corTelhado,
		Enum.Material.Slate)
end

local function janela(pai: Instance, base: CFrame, x: number, y: number, z: number, frente: number, persiana: Color3?)
	-- frente = -1: parede da frente (-Z); a janela é desenhada para fora da parede
	local cf = base * CFrame.new(x, y, z)
	peca(pai, Vector3.new(4, 4.8, 0.2), cf * CFrame.new(0, 0, frente * 0.1), BRANCO)
	local vidro = peca(pai, Vector3.new(3.3, 4.1, 0.2), cf * CFrame.new(0, 0, frente * 0.2), VIDRO)
	vidro.Reflectance = 0.25
	if persiana then
		for _, s in { -1, 1 } do
			peca(pai, Vector3.new(1.3, 4.8, 0.2), cf * CFrame.new(s * 2.75, 0, frente * 0.12), persiana)
		end
	end
end

local function janelaLateral(pai: Instance, base: CFrame, x: number, y: number, z: number, lado: number)
	-- lado = -1/1: parede da esquerda/direita (X local); a janela fica deitada na parede lateral
	local cf = base * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0)
	peca(pai, Vector3.new(4, 4.8, 0.2), cf * CFrame.new(0, 0, lado * 0.1), BRANCO)
	local vidro = peca(pai, Vector3.new(3.3, 4.1, 0.2), cf * CFrame.new(0, 0, lado * 0.2), VIDRO)
	vidro.Reflectance = 0.25
end

local function casa(pai: Instance, d: { number })
	local x, z, giro, W, D, andares, estilo, gar = d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8]
	local e = ESTILOS[estilo] or ESTILOS[1]
	local matParede = if e.tijolo then Enum.Material.Brick else Enum.Material.WoodPlanks -- "siding" de madeira
	local m = Instance.new("Model")
	m.Name = "CasaEUA"
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)

	local Wm = W - G
	local xm = -gar * G / 2 -- meio do corpo principal
	local xg = gar * (W / 2 - G / 2) -- meio da garagem
	local H = andares * ANDAR

	-- fundação e corpo
	peca(m, Vector3.new(W + 0.6, BASE, D + 0.6), base * CFrame.new(0, BASE / 2, 0), CONCRETO, Enum.Material.Concrete)
	peca(m, Vector3.new(Wm, H, D), base * CFrame.new(xm, BASE + H / 2, 0), e.parede, matParede)
	telhado(m, base * CFrame.new(xm, 0, 0), Wm, D, BASE + H, D * 0.34, e.parede, e.telhado, matParede)

	-- garagem (um andar, recuada 1 stud) com portão de painéis
	local Dg = D - 2
	local zg = 1
	peca(m, Vector3.new(G, ALT_GARAGEM, Dg), base * CFrame.new(xg, BASE + ALT_GARAGEM / 2, zg), e.parede, matParede)
	telhado(m, base * CFrame.new(xg, 0, zg), G, Dg, BASE + ALT_GARAGEM, Dg * 0.26, e.parede, e.telhado, matParede)
	local frenteG = zg - Dg / 2
	peca(m, Vector3.new(G - 2, 7.4, 0.25), base * CFrame.new(xg, BASE + 3.7, frenteG - 0.12), BRANCO)
	for i = 1, 3 do
		peca(m, Vector3.new(G - 2.2, 0.15, 0.1), base * CFrame.new(xg, BASE + i * 1.85, frenteG - 0.28),
			Color3.fromRGB(200, 200, 196))
	end

	-- porta com moldura
	local frente = -D / 2
	peca(m, Vector3.new(4.6, 7.8, 0.2), base * CFrame.new(xm, BASE + 3.9, frente - 0.1), BRANCO)
	peca(m, Vector3.new(3.6, 7.2, 0.2), base * CFrame.new(xm, BASE + 3.6, frente - 0.2), e.porta, Enum.Material.Wood)
	peca(m, Vector3.new(0.35, 0.35, 0.3), base * CFrame.new(xm + gar * 1.3, BASE + 3.4, frente - 0.35),
		Color3.fromRGB(200, 170, 80), Enum.Material.Metal)

	-- varanda (sobe 1,2: dá para subir andando)
	peca(m, Vector3.new(8, BASE, 5), base * CFrame.new(xm, BASE / 2, frente - 2.5), CONCRETO, Enum.Material.Concrete)
	local sorte = Random.new(math.floor(x * 7 + z * 13))
	if sorte:NextNumber() < 0.55 then
		local altV = if andares == 1 then H - 0.8 else ANDAR - 0.5
		for _, s in { -1, 1 } do
			peca(m, Vector3.new(0.6, altV, 0.6), base * CFrame.new(xm + s * 3.6, BASE + altV / 2, frente - 4.6), BRANCO)
		end
		peca(m, Vector3.new(9, 0.5, 5.6), base * CFrame.new(xm, BASE + altV + 0.25, frente - 2.6), e.telhado,
			Enum.Material.Slate)
	end

	-- janelas da frente (térreo dos dois lados da porta; no 2º andar três)
	local off = Wm / 2 - 3.4
	local yT = BASE + 4.6
	for _, s in { -1, 1 } do
		janela(m, base, xm + s * off, yT, frente, -1, e.persiana)
		-- cerca-viva embaixo da janela
		peca(m, Vector3.new(4.6, 2.2, 1.8), base * CFrame.new(xm + s * off, 1.1, frente - 1.3), Color3.fromRGB(56, 96, 46),
			Enum.Material.Grass)
	end
	if andares >= 2 then
		local y2 = BASE + ANDAR + 4.8
		for _, xx in { xm - off, xm, xm + off } do
			janela(m, base, xx, y2, frente, -1, e.persiana)
		end
	end
	-- janelas na lateral sem garagem
	local lateral = -gar
	local xl = xm + lateral * Wm / 2
	for f = 1, andares do
		local y = BASE + (f - 1) * ANDAR + 4.8
		janelaLateral(m, base, xl, y, -D / 4, lateral)
		janelaLateral(m, base, xl, y, D / 4, lateral)
	end

	-- chaminé de tijolo do lado de fora da parede sem garagem
	if sorte:NextNumber() < 0.4 then
		local topoCh = BASE + H + D * 0.34 + 2.5
		peca(m, Vector3.new(2.6, topoCh, 3), base * CFrame.new(xl + lateral * 1.3, topoCh / 2, D / 6),
			Color3.fromRGB(140, 70, 56), Enum.Material.Brick)
	end

	m.Parent = pai
end

local function extra(pai: Instance, d: { number })
	local tipo, x, z, giro, sx, sz = d[1], d[2], d[3], d[4], d[5], d[6]
	if tipo == 1 then -- calçada
		peca(pai, Vector3.new(sx, 0.5, sz), CFrame.new(x, 0.25, z), Color3.fromRGB(192, 190, 184), Enum.Material.Concrete)
	elseif tipo == 2 then -- entrada de carro
		peca(pai, Vector3.new(sx, 0.32, sz), CFrame.new(x, 0.16, z), Color3.fromRGB(168, 166, 160), Enum.Material.Concrete)
	elseif tipo == 3 then -- caminho até a porta
		peca(pai, Vector3.new(sx, 0.3, sz), CFrame.new(x, 0.15, z), Color3.fromRGB(204, 198, 188), Enum.Material.Concrete)
	elseif tipo == 5 then -- asfalto da rua de bairro (sem faixa pintada, como as ruas grandes desde 03/12/2026)
		peca(pai, Vector3.new(sx, 0.4, sz), CFrame.new(x, 0.2, z), ASFALTO, Enum.Material.Asphalt)
	elseif tipo == 6 then -- remendo de asfalto onde a ruazinha encosta na rua grande (cobre a guia)
		local p = peca(pai, Vector3.new(sx, 0.1, sz), CFrame.new(x, 0.4, z), ASFALTO, Enum.Material.Asphalt)
		p.CanCollide = false
		p.CanQuery = false
	elseif tipo == 4 then -- caixa de correio (a tampa olha para a rua)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
		peca(pai, Vector3.new(0.35, 3.4, 0.35), cf * CFrame.new(0, 1.7, 0), Color3.fromRGB(110, 80, 56), Enum.Material.Wood)
		local sorte = Random.new(math.floor(x * 3 + z * 5))
		local cores = { Color3.fromRGB(30, 30, 34), Color3.fromRGB(235, 235, 230), Color3.fromRGB(40, 60, 110) }
		peca(pai, Vector3.new(1.1, 1.1, 2), cf * CFrame.new(0, 3.75, 0), cores[sorte:NextInteger(1, #cores)], Enum.Material.Metal)
		peca(pai, Vector3.new(0.1, 0.7, 0.3), cf * CFrame.new(0.6, 4.1, 0.5), Color3.fromRGB(200, 30, 30))
	end
end

function CasasEUA.montar(casas: { { number } }, extras: { { number } }, pastaPai: Instance, verAgora: boolean?)
	local pasta = Instance.new("Folder")
	pasta.Name = "Bairros"
	local ruas = Instance.new("Model")
	ruas.Name = "CalcadasEntradas"
	for _, d in extras do
		extra(ruas, d)
	end
	ruas.Parent = pasta
	pasta.Parent = pastaPai
	-- algumas casas viram LUGARES QUE DÁ PARA ENTRAR com caixas e baús (ServerStorage.LugaresAbertos,
	-- Config.LugaresAbertos): casa abandonada, depósito, oficina e trailer no mesmo lote
	local modulo = script.Parent:FindFirstChild("LugaresAbertos")
	local abertos = if modulo then require(modulo :: ModuleScript) :: any else nil
	local escolhidas = if abertos then abertos.escolher(casas) else {}
	for i, d in casas do
		local tipo = escolhidas[i]
		if tipo then
			local ok, erro = pcall(abertos.montar, d, tipo, i)
			if not ok then
				warn("[LugaresAbertos] " .. tostring(erro))
				casa(pasta, d)
			end
		else
			casa(pasta, d)
		end
		if not verAgora and i % 6 == 0 then
			task.wait()
		end
	end
end

return CasasEUA
