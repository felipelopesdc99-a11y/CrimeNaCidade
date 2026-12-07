--[[
	RUAS COM CARA DE CIDADE (pedido do Felipe, 03/12/2026: "texturas e postes").
	Roda depois do MontarCidade (Main). Troca as peças de rua da Kenney (textura de desenho, chapada) por:
	  · asfalto com material Asphalt, remendos, bueiros e faixas de pedestre gastas (sem faixa pintada no meio);
	  · calçada de concreto com guia, dos dois lados de toda rua grande; canteiro de grama nas avenidas duplas;
	  · postes de madeira com cruzeta, isoladores, transformador e FIOS (Beam que embarriga entre os postes);
	  · postes de luz curvos ("pescoço de cobra") no lugar dos light-square da Kenney, com luz amarela de sódio à noite.
	As medidas das ruas vêm do ReplicatedStorage.MapaCidade (gerado pelo gerar_cidade.py) e os números do Config.Ruas.
	Cada rua: asfalto até meiaRua − larguraCalcada; calçada de lá até meiaRua (a peça da Kenney tinha 2 studs de
	guia desenhada na ponta de fora; o asfalto novo cobre o resto).
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)
local Mapa = require(ReplicatedStorage.MapaCidade)

local RuasReais = {}

local K = Config.Ruas
local Y_ASF = 0.4 -- topo do asfalto (o mesmo das peças da Kenney)
local MAT = Enum.Material

local function peca(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material, colide: boolean?): Part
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
		p.CastShadow = false
	end
	p.Parent = pai
	return p
end

-- caixa pelos limites (x0..x1, z0..z1, y0..y1)
local function caixa(pai, x0, x1, z0, z1, y0, y1, cor, mat, colide)
	if x1 - x0 < 0.05 or z1 - z0 < 0.05 then
		return nil
	end
	return peca(pai, Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), cor, mat, colide)
end

-- cilindro de p1 até p2
local function barra(pai, p1: Vector3, p2: Vector3, diam: number, cor, mat, colide): Part
	local d = p2 - p1
	local meio = (p1 + p2) / 2
	local cf
	if math.abs(d.Unit.Y) > 0.999 then
		cf = CFrame.new(meio) * CFrame.Angles(0, 0, math.pi / 2)
	else
		cf = CFrame.lookAt(meio, p2) * CFrame.Angles(0, math.pi / 2, 0) -- eixo X (do cilindro) ao longo de p1→p2
	end
	local p = peca(pai, Vector3.new(d.Magnitude, diam, diam), cf, cor, mat, colide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

------------------------------------------------------------------------ geometria das ruas
local L = Mapa.fimRuas

local function ehAvenida(lista, c)
	for _, v in lista do
		if v == c then
			return true
		end
	end
	return false
end

local function listaRuas()
	local ruas = {}
	-- cada rua tem a sua largura (meiaRuaH/V), faixas por sentido (faixasH/V) e canteiro (canteiroH/V):
	-- a Avenida Principal é a mais larga, as ruas externas não têm canteiro (04/12/2026, cidade maior)
	local function nova(eixo, c)
		local lista = if eixo == "H" then Mapa.meiaRuaH else Mapa.meiaRuaV
		local meia = (lista and lista[c]) or Mapa.meiaRua[c] or 22
		local ave = ehAvenida(if eixo == "H" then Mapa.canteirosH else Mapa.canteirosV, c)
		local faixas = if eixo == "H" then Mapa.faixasH else Mapa.faixasV
		local canteiro = if eixo == "H" then Mapa.canteiroH else Mapa.canteiroV
		return {
			eixo = eixo, c = c, meia = meia, asf = meia - K.larguraCalcada, ave = ave,
			faixas = (faixas and faixas[c]) or K.faixasPorSentido or 3,
			mc = if ave then (canteiro and canteiro[c]) or K.meioCanteiro or 4 else 0,
		}
	end
	for _, c in Mapa.ruasH do
		table.insert(ruas, nova("H", c))
	end
	for _, c in Mapa.ruasV do
		table.insert(ruas, nova("V", c))
	end
	return ruas
end

-- trechos de [-L, L] que sobram tirando [centro − meia, centro + meia] de cada rua cruzada
local function trechos(cruzadas, largura: (any) -> number, ini: number?, fim: number?)
	local cortes = {}
	for _, q in cruzadas do
		local w = largura(q)
		table.insert(cortes, { q.c - w, q.c + w })
	end
	table.sort(cortes, function(a, b)
		return a[1] < b[1]
	end)
	local res, a = {}, ini or -L
	local b = fim or L
	for _, ct in cortes do
		if ct[1] > a then
			table.insert(res, { a, math.min(ct[1], b) })
		end
		a = math.max(a, ct[2])
	end
	if a < b then
		table.insert(res, { a, b })
	end
	return res
end

-- tira de uma lista de trechos o intervalo [c0, c1]
local function cortar(lista, c0, c1)
	local res = {}
	for _, t in lista do
		if c1 <= t[1] or c0 >= t[2] then
			table.insert(res, t)
		else
			if c0 > t[1] then
				table.insert(res, { t[1], c0 })
			end
			if c1 < t[2] then
				table.insert(res, { c1, t[2] })
			end
		end
	end
	return res
end

-- retângulo no sistema da rua: `a` ao longo dela, `b` atravessando
local function ret(r, pai, a0, a1, b0, b1, y0, y1, cor, mat, colide)
	if b0 > b1 then
		b0, b1 = b1, b0
	end
	if r.eixo == "H" then
		return caixa(pai, a0, a1, b0, b1, y0, y1, cor, mat, colide)
	else
		return caixa(pai, b0, b1, a0, a1, y0, y1, cor, mat, colide)
	end
end

local function ponto(r, a, b, y)
	if r.eixo == "H" then
		return Vector3.new(a, y, b)
	end
	return Vector3.new(b, y, a)
end

------------------------------------------------------------------------ asfalto, calçada, canteiro e detalhes
local function montarRuas(ruas, pastaAsf: Folder, pastaDet: Folder, sorte: Random)
	local H, V = {}, {}
	for _, r in ruas do
		table.insert(if r.eixo == "H" then H else V, r)
	end
	local yCal = Y_ASF + K.altCalcada
	local corGuia = Color3.fromRGB(196, 194, 188)
	local listaAsf = {}

	for _, r in ruas do
		local cruzadas = if r.eixo == "H" then V else H

		-- ASFALTO: rua H inteira; rua V só entre as H (não sobrepõe = sem "piscar")
		local tAsf = if r.eixo == "H" then { { -L, L } } else trechos(cruzadas, function(q)
			return q.asf
		end)
		for _, t in tAsf do
			local p = ret(r, pastaAsf, t[1], t[2], r.c - r.asf, r.c + r.asf, Y_ASF - 0.6, Y_ASF, K.corAsfalto, MAT.Asphalt)
			if p then
				p.Name = "Asfalto"
				table.insert(listaAsf, { r = r, a0 = t[1], a1 = t[2] })
			end
		end

		-- CALÇADA dos dois lados (rua H cobre também o quadradinho da esquina; a V para na calçada da H)
		local tCal = if r.eixo == "H"
			then trechos(cruzadas, function(q)
				return q.asf
			end)
			else trechos(cruzadas, function(q)
				return q.meia
			end)
		for _, s in { -1, 1 } do
			local lista = tCal
			-- abre a calçada onde uma ruazinha de bairro encosta nesta rua
			for _, R in Mapa.ruasBairro or {} do
				local b0, b1, a0, a1
				if r.eixo == "H" then
					b0, b1, a0, a1 = R[3], R[4], R[1], R[2]
				else
					b0, b1, a0, a1 = R[1], R[2], R[3], R[4]
				end
				local borda = r.c + s * r.meia
				local encosta = if s > 0 then (b0 <= borda + 1 and b1 > borda) else (b1 >= borda - 1 and b0 < borda)
				if encosta and (b1 - b0) > (a1 - a0) then -- só ruazinha que chega de lado (não a paralela)
					lista = cortar(lista, a0, a1)
					-- no buraco da calçada entra asfalto (emenda com a ruazinha)
					ret(r, pastaAsf, a0, a1, r.c + s * r.asf, r.c + s * r.meia, Y_ASF - 0.6, Y_ASF, K.corAsfalto, MAT.Asphalt)
				end
			end
			for _, t in lista do
				local p = ret(r, pastaAsf, t[1], t[2], r.c + s * r.asf, r.c + s * r.meia, Y_ASF - 0.6, yCal, K.corCalcada, MAT.Concrete)
				if p then
					p.Name = "Calcada"
				end
				-- guia: tira mais clara na beira do asfalto
				ret(r, pastaDet, t[1], t[2], r.c + s * r.asf, r.c + s * (r.asf + 0.35), yCal, yCal + 0.02, corGuia, MAT.Concrete, false)
			end
		end

		-- CANTEIRO do meio (avenida): de concreto com guia, como no jogo de referência (04/12/2026);
		-- para antes da faixa de pedestre
		local mc = r.mc
		if r.ave then
			for _, t in trechos(cruzadas, function(q)
				return q.meia + 6
			end, -L + 2, L - 2) do
				local p = ret(r, pastaAsf, t[1], t[2], r.c - mc, r.c + mc, Y_ASF - 0.6, yCal + 0.3, K.corCalcada, MAT.Concrete)
				if p then
					p.Name = "Canteiro"
				end
				for _, s in { -1, 1 } do
					ret(r, pastaDet, t[1], t[2], r.c + s * mc, r.c + s * (mc - 0.35), yCal + 0.3, yCal + 0.32, corGuia, MAT.Concrete, false)
				end
			end
		end

		-- FAIXAS PINTADAS: linhas brancas tracejadas entre as faixas, linha contínua na beira e no canteiro,
		-- e a linha de parada antes da faixa de pedestre (só do lado de quem chega no cruzamento)
		local nFaixas = r.faixas
		if nFaixas > 1 then
			local corLinha = Color3.fromRGB(222, 222, 214)
			local tam, vao = K.tracejado[1], K.tracejado[2]
			local larguraFaixa = (r.asf - mc) / nFaixas
			for _, t in trechos(cruzadas, function(q)
				return q.meia + 9
			end, -L + 2, L - 2) do
				for _, s in { -1, 1 } do
					for i = 1, nFaixas - 1 do
						local b = r.c + s * (mc + i * larguraFaixa)
						local a = t[1] + 2
						while a + tam <= t[2] - 2 do
							ret(r, pastaDet, a, a + tam, b - 0.25, b + 0.25, Y_ASF, Y_ASF + 0.03, corLinha, MAT.SmoothPlastic, false)
							a += tam + vao
						end
					end
					-- contínua: amarela junto do canteiro, branca junto da calçada
					local bm = r.c + s * (mc + 0.9)
					ret(r, pastaDet, t[1], t[2], bm - 0.2, bm + 0.2, Y_ASF, Y_ASF + 0.03, Color3.fromRGB(214, 176, 60), MAT.SmoothPlastic, false)
					local bc = r.c + s * (r.asf - 1)
					ret(r, pastaDet, t[1], t[2], bc - 0.2, bc + 0.2, Y_ASF, Y_ASF + 0.03, corLinha, MAT.SmoothPlastic, false)
				end
			end
			-- linha de parada (mão direita: na rua H quem vai para +X anda no lado +Z; na V quem vai para +Z anda no -X)
			for _, q in cruzadas do
				for _, t in { -1, 1 } do
					local a = q.c + t * (q.meia + 7)
					local s = if r.eixo == "H" then -t else t
					if math.abs(a) < L - 4 then
						ret(r, pastaDet, a - 0.6, a + 0.6, r.c + s * mc, r.c + s * r.asf, Y_ASF, Y_ASF + 0.03, corLinha, MAT.SmoothPlastic, false)
					end
				end
			end
		end

		-- FAIXA DE PEDESTRE (gasta) logo depois de cada rua cruzada
		if K.faixaPedestre then
			for _, q in cruzadas do
				for _, t in { -1, 1 } do
					local centro = q.c + t * (q.meia + 3.5)
					if math.abs(centro) < L - 4 then
						local b = r.c - r.asf + 1.2
						while b + 1.3 <= r.c + r.asf - 1 do
							local faixa = ret(r, pastaDet, centro - 2, centro + 2, b, b + 1.3, Y_ASF, Y_ASF + 0.035,
								Color3.fromRGB(214, 214, 208), MAT.SmoothPlastic, false)
							faixa.Transparency = 0.18 + sorte:NextNumber() * 0.2
							b += 2.6
						end
					end
				end
			end
		end
	end

	-- REMENDOS e BUEIROS em cima do asfalto
	for _, ta in listaAsf do
		local r = ta.r
		local comp = ta.a1 - ta.a0
		local n = math.floor(comp * 2 * r.asf / 1000 * K.remendosPor1000 + 0.5)
		for _ = 1, n do
			local a = sorte:NextNumber(ta.a0 + 4, ta.a1 - 4)
			local b = r.c + sorte:NextNumber(-r.asf + 3, r.asf - 3)
			local la, lb = sorte:NextNumber(3, 10), sorte:NextNumber(2, 6)
			local escuro = sorte:NextNumber() < 0.6
			local cor = if escuro then Color3.fromRGB(72, 72, 74) else Color3.fromRGB(100, 99, 96)
			local p = ret(r, pastaDet, a - la / 2, a + la / 2, b - lb / 2, b + lb / 2, Y_ASF, Y_ASF + 0.015, cor, MAT.Asphalt, false)
			if p then
				p.Name = "Remendo"
			end
		end
		local a = ta.a0 + sorte:NextNumber(10, K.bueiroCada)
		while a < ta.a1 - 8 do
			local b = r.c + (if sorte:NextNumber() < 0.5 then -1 else 1) * r.asf * 0.45
			local pos = ponto(r, a, b, Y_ASF + 0.012)
			local tampa = barra(pastaDet, pos, pos + Vector3.new(0, 0.012, 0), 2.6, Color3.fromRGB(48, 48, 50), MAT.DiamondPlate, false)
			tampa.Name = "Bueiro"
			a += K.bueiroCada * sorte:NextNumber(0.7, 1.3)
		end
	end
end

------------------------------------------------------------------------ postes de luz curvos
local luzes = {}
local noiteAtual: boolean? = nil

local function atualizarLuzes()
	local h = Lighting.ClockTime
	local noite = h < K.luzLigaAntes or h > K.luzLigaDepois
	if noite == noiteAtual then
		return
	end
	noiteAtual = noite
	for _, l in luzes do
		l.luz.Enabled = noite
		l.lente.Material = if noite then MAT.Neon else MAT.SmoothPlastic
		l.lente.Color = if noite then K.corLuz else Color3.fromRGB(214, 212, 200)
	end
end

local COR_METAL = Color3.fromRGB(86, 90, 94)

-- braço curvo saindo do topo `topo` na direção horizontal `dir`
local function bracoCobra(pai, topo: Vector3, dir: Vector3)
	local R, comp = 2.6, 6.5
	local pontos = {}
	for i = 0, 4 do
		local t = (i / 4) * (math.pi / 2)
		table.insert(pontos, topo + dir * (R - R * math.cos(t)) + Vector3.new(0, R * math.sin(t), 0))
	end
	local fimCurva = pontos[#pontos]
	table.insert(pontos, fimCurva + dir * comp - Vector3.new(0, 0.5, 0))
	for i = 1, #pontos - 1 do
		barra(pai, pontos[i], pontos[i + 1], 0.42, COR_METAL, MAT.Metal, false)
	end
	-- cabeça da luminária
	local ponta = pontos[#pontos]
	local cf = CFrame.lookAt(ponta + dir * 1.1, ponta + dir * 3)
	peca(pai, Vector3.new(1.2, 0.5, 2.8), cf, Color3.fromRGB(70, 72, 76), MAT.Metal, false)
	local lente = peca(pai, Vector3.new(0.9, 0.1, 2.2), cf * CFrame.new(0, -0.28, 0), Color3.fromRGB(214, 212, 200), MAT.SmoothPlastic, false)
	lente.Name = "Lente"
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = 120
	luz.Range = K.alcanceLuz
	luz.Brightness = K.brilhoLuz
	luz.Color = K.corLuz
	luz.Shadows = false
	luz.Enabled = false
	luz:AddTag("LuzNoite") -- o cliente só acende as de perto (Cliente/Desempenho.lua)
	luz.Parent = lente
	table.insert(luzes, { luz = luz, lente = lente })
end

local function posteCobra(pai, base: Vector3, dirs: { Vector3 })
	local m = Instance.new("Model")
	m.Name = "PosteLuz"
	local H = K.altLuz
	barra(m, base - Vector3.new(0, 0.1, 0), base + Vector3.new(0, 0.9, 0), 1.5, Color3.fromRGB(150, 148, 142), MAT.Concrete) -- sapata
	local poste = barra(m, base, base + Vector3.new(0, H, 0), 0.75, COR_METAL, MAT.Metal)
	poste.Name = "Poste"
	for _, d in dirs do
		bracoCobra(m, base + Vector3.new(0, H, 0), d)
	end
	m.Parent = pai
	return m
end

-- distância até o centro da rua mais perto e para que lado ela fica
local function direcaoRua(pos: Vector3): Vector3
	local melhor, dir = math.huge, Vector3.new(1, 0, 0)
	for _, c in Mapa.ruasH do
		local d = math.abs(pos.Z - c)
		if d < melhor then
			melhor, dir = d, Vector3.new(0, 0, if c > pos.Z then 1 else -1)
		end
	end
	for _, c in Mapa.ruasV do
		local d = math.abs(pos.X - c)
		if d < melhor then
			melhor, dir = d, Vector3.new(if c > pos.X then 1 else -1, 0, 0)
		end
	end
	return dir
end

-- o ponto cai dentro de uma ruazinha de bairro?
local function naRuazinha(p: Vector3): boolean
	for _, R in Mapa.ruasBairro or {} do
		if p.X > R[1] - 1 and p.X < R[2] + 1 and p.Z > R[3] - 1 and p.Z < R[4] + 1 then
			return true
		end
	end
	return false
end

local function trocarLuzes(cidade: Instance, pasta: Folder)
	local n = 0
	for _, d in cidade:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "light-square" or d.Name == "light-square-double") then
			local cf, tam = d.CFrame, d.Size
			local chao = Vector3.new(cf.Position.X, Y_ASF + K.altCalcada, cf.Position.Z)
			if naRuazinha(cf.Position) then
				-- (o gerador pôs alguns no meio da boca da ruazinha: só some)
			elseif d.Name == "light-square-double" then
				local lado = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
				posteCobra(pasta, chao, { lado, -lado })
			else
				-- o poste fica na ponta do modelo mais longe da rua; o braço aponta para a rua
				local h = math.max(tam.Z / 2 - 0.5, 0)
				local e1, e2 = (cf * CFrame.new(0, 0, h)).Position, (cf * CFrame.new(0, 0, -h)).Position
				local dir = direcaoRua(cf.Position)
				local base = if (e1 - e2):Dot(dir) < 0 then e1 else e2
				if not naRuazinha(base) then -- (a base pode cair na boca de um beco mesmo com o modelo fora dele)
					posteCobra(pasta, Vector3.new(base.X, chao.Y, base.Z), { dir })
				end
			end
			local pai = d.Parent
			d:Destroy()
			if pai and pai:IsA("Model") and #pai:GetChildren() == 0 then
				pai:Destroy()
			end
			n += 1
			if n % 40 == 0 then
				task.wait()
			end
		end
	end
	return n
end

------------------------------------------------------------------------ semáforos de braço (Config.Ruas.semaforo)
local COR_SEMAFORO = Color3.fromRGB(38, 40, 42)
local ACESA = { vermelho = Color3.fromRGB(255, 40, 30), amarelo = Color3.fromRGB(255, 176, 20), verde = Color3.fromRGB(40, 255, 120) }
local APAGADA = { vermelho = Color3.fromRGB(66, 22, 20), amarelo = Color3.fromRGB(66, 50, 16), verde = Color3.fromRGB(16, 56, 30) }
local lampadas = {} -- [eixo "H"/"V"] = { vermelho = {Part}, amarelo = {...}, verde = {...} }
local cicloLigado = false

-- grupo de 3 luzes com o centro em `pos`, virado para `frente` (horizontal); controla o trânsito da rua `eixo`
local function cabecaSemaforo(pai, pos: Vector3, frente: Vector3, eixo: string)
	local cf = CFrame.lookAt(pos, pos + frente) -- -Z local = frente
	peca(pai, Vector3.new(1.5, 4.4, 1.3), cf, COR_SEMAFORO, MAT.Metal, false)
	peca(pai, Vector3.new(2.3, 5.2, 0.15), cf * CFrame.new(0, 0, 0.72), COR_SEMAFORO, MAT.SmoothPlastic, false) -- placa de fundo
	for i, nome in { "vermelho", "amarelo", "verde" } do
		local y = 1.35 - (i - 1) * 1.35
		local lente = peca(pai, Vector3.new(0.2, 1.05, 1.05), cf * CFrame.new(0, y, -0.62) * CFrame.Angles(0, math.pi / 2, 0), APAGADA[nome], MAT.SmoothPlastic, false)
		lente.Shape = Enum.PartType.Cylinder
		lente.Name = "Luz_" .. nome
		peca(pai, Vector3.new(1.2, 0.08, 0.55), cf * CFrame.new(0, y + 0.6, -0.9), COR_SEMAFORO, MAT.Metal, false) -- viseira
		table.insert(lampadas[eixo][nome], lente)
	end
end

-- poste com braços: cada braço = { dir, comprimento, cabecas = {distâncias}, frente, eixo }
local function posteSemaforo(pai, base: Vector3, bracos)
	local alt = K.semaforo.altura
	barra(pai, base, base + Vector3.new(0, alt + 1.2, 0), 1.3, COR_SEMAFORO, MAT.Metal, true)
	peca(pai, Vector3.new(2.6, 0.6, 2.6), CFrame.new(base + Vector3.new(0, 0.3, 0)), COR_SEMAFORO, MAT.Metal, true)
	-- caixinha do botão de pedestre
	peca(pai, Vector3.new(0.9, 1.3, 0.6), CFrame.new(base + Vector3.new(0, 4, 0)) * CFrame.new(0, 0, -0.9), Color3.fromRGB(200, 170, 40), MAT.SmoothPlastic, false)
	for _, b in bracos do
		local ini = base + Vector3.new(0, alt, 0)
		barra(pai, ini, ini + b.dir * b.comprimento, 0.7, COR_SEMAFORO, MAT.Metal, false)
		barra(pai, ini + Vector3.new(0, 2, 0), ini + b.dir * (b.comprimento * 0.4), 0.22, COR_SEMAFORO, MAT.Metal, false) -- tirante
		for _, d in b.cabecas do
			local preso = ini + b.dir * d
			barra(pai, preso, preso - Vector3.new(0, 0.6, 0), 0.25, COR_SEMAFORO, MAT.Metal, false)
			cabecaSemaforo(pai, preso - Vector3.new(0, 2.8, 0), b.frente, b.eixo)
		end
	end
end

-- 2 postes por cruzamento (cantos {1,1} e {-1,-1}, onde ficavam os semáforos da Kenney); cada um tem um braço
-- sobre as faixas da rua H e outro sobre as da rua V daquele lado, com uma luz por faixa
local function montarSemaforos(ruas, pasta: Folder): number
	local S = K.semaforo
	lampadas = {
		H = { vermelho = {}, amarelo = {}, verde = {} },
		V = { vermelho = {}, amarelo = {}, verde = {} },
	}
	local n = 0
	for _, h in ruas do
		if h.eixo == "H" then
			for _, v in ruas do
				if v.eixo == "V" then
					for _, s in { 1, -1 } do
						local x = v.c + s * (v.asf + S.recuo)
						local z = h.c + s * (h.asf + S.recuo)
						local function cabecas(r)
							local meio = r.mc
							local largura = (r.asf - meio) / r.faixas
							local lista = {}
							for i = 1, r.faixas do
								table.insert(lista, S.recuo + (i - 0.5) * largura)
							end
							return lista, S.recuo + r.asf - meio - 0.5
						end
						local cabH, compH = cabecas(h)
						local cabV, compV = cabecas(v)
						posteSemaforo(pasta, Vector3.new(x, Y_ASF + K.altCalcada, z), {
							-- sobre a rua H (faixas do lado s): carros vindo de -s·X, luz virada para eles
							{ dir = Vector3.new(0, 0, -s), comprimento = compH, cabecas = cabH, frente = Vector3.new(-s, 0, 0), eixo = "H" },
							-- sobre a rua V (faixas do lado s): carros vindo de +s·Z
							{ dir = Vector3.new(-s, 0, 0), comprimento = compV, cabecas = cabV, frente = Vector3.new(0, 0, s), eixo = "V" },
						})
						n += 1
					end
				end
			end
		end
	end
	return n
end

local function acender(eixo: string, cor: string)
	for nome, lista in lampadas[eixo] do
		local acesa = nome == cor
		for _, l in lista do
			if l.Parent then
				l.Color = if acesa then ACESA[nome] else APAGADA[nome]
				l.Material = if acesa then MAT.Neon else MAT.SmoothPlastic
			end
		end
	end
end

-- todos os cruzamentos juntos: H verde → amarelo → todos vermelhos → V verde → amarelo → todos vermelhos
local function ligarCiclo()
	if cicloLigado then
		return
	end
	cicloLigado = true
	task.spawn(function()
		local S = K.semaforo
		while true do
			for _, eixo in { "H", "V" } do
				acender(if eixo == "H" then "V" else "H", "vermelho")
				acender(eixo, "verde")
				task.wait(S.verde)
				acender(eixo, "amarelo")
				task.wait(S.amarelo)
				acender(eixo, "vermelho")
				task.wait(S.todosVermelhos)
			end
		end
	end)
end

-- 2 postes curvos em cada cruzamento (cantos opostos), com o braço apontando para o meio dele:
-- os light-square da Kenney ficavam só no meio dos quarteirões e o cruzamento ficava escuro de noite
local function luzesCruzamentos(ruas, pasta: Folder, params: OverlapParams)
	local n = 0
	for _, h in ruas do
		if h.eixo == "H" then
			for _, v in ruas do
				if v.eixo == "V" then
					-- (os semáforos da Kenney ocupam os cantos {1,1} e {-1,-1}: tenta os outros dois primeiro)
					local postos = 0
					for _, canto in { { 1, -1 }, { -1, 1 }, { 1, 1 }, { -1, -1 } } do
						if postos >= 2 then
							break
						end
						local alvo = Vector3.new(v.c, 0, h.c)
						for _, recuo in { 1.2, 2.6, 0.6 } do
							local x = v.c + canto[1] * (v.meia - recuo)
							local z = h.c + canto[2] * (h.meia - recuo)
							if #workspace:GetPartBoundsInBox(CFrame.new(x, 7.5, z), Vector3.new(2, 12, 2), params) == 0 then
								local base = Vector3.new(x, Y_ASF + K.altCalcada, z)
								local dir = Vector3.new(alvo.X - x, 0, alvo.Z - z).Unit
								posteCobra(pasta, base, { dir })
								n += 1
								postos += 1
								break
							end
						end
					end
				end
			end
		end
	end
	return n
end

------------------------------------------------------------------------ postes de madeira com fios
local COR_MADEIRA = Color3.fromRGB(92, 74, 58)

local function anexo(parte: BasePart, pos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parte
	-- eixo X apontando para BAIXO: CurveSize0 > 0 e CurveSize1 < 0 fazem o fio embarrigar
	a.WorldCFrame = CFrame.fromMatrix(pos, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
	return a
end

local function posteMadeira(pai, base: Vector3, ao_longo: Vector3, indice: number)
	local m = Instance.new("Model")
	m.Name = "PosteMadeira"
	local H = K.altPoste
	local poste = barra(m, base - Vector3.new(0, 1, 0), base + Vector3.new(0, H, 0), 1.1, COR_MADEIRA, MAT.Wood)
	poste.Name = "Poste"
	local cruz = ao_longo:Cross(Vector3.yAxis).Unit
	local topo = base + Vector3.new(0, H - 1.4, 0)
	peca(m, Vector3.new(0.45, 0.45, 7.6), CFrame.lookAt(topo, topo + cruz), Color3.fromRGB(104, 84, 64), MAT.Wood, false)
	-- mão-francesa (as duas escoras diagonais da cruzeta)
	for _, s in { -1, 1 } do
		barra(m, topo + cruz * s * 2 - Vector3.new(0, 0.1, 0), base + Vector3.new(0, H - 3.6, 0) + cruz * s * 0.3, 0.18,
			Color3.fromRGB(70, 70, 72), MAT.Metal, false)
	end
	local pontos = {}
	for _, off in { -3.3, -1.2, 3.3 } do
		local p = topo + cruz * off
		barra(m, p + Vector3.new(0, 0.2, 0), p + Vector3.new(0, 0.85, 0), 0.4, Color3.fromRGB(150, 170, 160), MAT.Glass, false)
		table.insert(pontos, anexo(poste, p + Vector3.new(0, 0.9, 0)))
	end
	-- cabo de telefone/TV mais baixo, encostado no poste
	table.insert(pontos, anexo(poste, base + Vector3.new(0, H - 7.5, 0) + cruz * 0.6))
	if indice % K.transformadorCada == 0 then
		local tp = base + Vector3.new(0, H - 5.4, 0) - cruz * 1.45
		barra(m, tp - Vector3.new(0, 1.6, 0), tp + Vector3.new(0, 1.6, 0), 2.2, Color3.fromRGB(118, 122, 126), MAT.Metal, false)
		barra(m, tp + Vector3.new(0, 1.6, 0), tp + Vector3.new(0, 1.85, 0), 2.4, Color3.fromRGB(96, 100, 104), MAT.Metal, false)
		barra(m, tp - cruz * 0.6, tp + cruz * 0.75, 0.3, Color3.fromRGB(70, 70, 72), MAT.Metal, false) -- suporte
	end
	m.Parent = pai
	return pontos
end

local function fio(pai, a0: Attachment, a1: Attachment, dist: number, fino: boolean)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	local flecha = K.flechaFio * dist / K.distPostes
	b.CurveSize0 = flecha
	b.CurveSize1 = -flecha
	local w = if fino then 0.1 else 0.14
	b.Width0 = w
	b.Width1 = w
	b.Segments = 14
	b.FaceCamera = true
	b.Color = ColorSequence.new(Color3.fromRGB(24, 24, 26))
	b.LightInfluence = 1
	b.Transparency = NumberSequence.new(0)
	b.Parent = pai
end

-- usados também pelo ServerStorage/Becos.lua (postes de madeira com fios nos becos)
RuasReais.posteMadeira = posteMadeira
RuasReais.fio = fio

local function montarPostesMadeira(ruas, pasta: Folder, excluir: { Instance })
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluir
	local H, V = {}, {}
	for _, r in ruas do
		table.insert(if r.eixo == "H" then H else V, r)
	end
	local total = 0
	for _, r in ruas do
		local cruzadas = if r.eixo == "H" then V else H
		local s = if r.eixo == "H" then 1 else -1 -- um lado só (sul nas ruas leste-oeste, oeste nas norte-sul)
		local b = r.c + s * (r.meia - 1.2)
		local ao_longo = if r.eixo == "H" then Vector3.xAxis else Vector3.zAxis
		local anterior, posAnterior = nil, nil
		local indice = 0
		for _, t in trechos(cruzadas, function(q)
			return q.meia
		end) do
			local a = t[1] + 7
			while a <= t[2] - 7 do
				local ok = nil
				for _, desv in { 0, 5, -5, 10, -10 } do
					local aa = a + desv
					if aa >= t[1] + 5 and aa <= t[2] - 5 then
						local pos = ponto(r, aa, b, 7.5)
						if not naRuazinha(pos) and #workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(2.4, 12, 2.4), params) == 0 then
							ok = ponto(r, aa, b, Y_ASF + K.altCalcada)
							break
						end
					end
				end
				if ok then
					indice += 1
					local pontos = posteMadeira(pasta, ok, ao_longo, indice)
					if anterior and (ok - posAnterior).Magnitude < 85 then
						local dist = (ok - posAnterior).Magnitude
						for i = 1, #pontos do
							fio(pasta, anterior[i], pontos[i], dist, i == 4)
						end
					end
					anterior, posAnterior = pontos, ok
					total += 1
				end
				a += K.distPostes
			end
			task.wait()
		end
	end
	return total
end

------------------------------------------------------------------------
function RuasReais.montar()
	local cidade = workspace:FindFirstChild("CidadeGerada")
	if not cidade then
		warn("[Ruas] CidadeGerada não encontrada; nada feito.")
		return
	end
	local velha = cidade:FindFirstChild("RuasReais")
	if velha then
		velha:Destroy()
	end
	local raiz = Instance.new("Folder")
	raiz.Name = "RuasReais"
	local sorte = Random.new(20261203)
	local ruas = listaRuas()

	-- 1) asfalto + calçada (montados fora do Workspace e colocados de uma vez)
	local pastaAsf = Instance.new("Folder")
	pastaAsf.Name = "Pavimento"
	local pastaDet = Instance.new("Folder")
	pastaDet.Name = "Detalhes"
	montarRuas(ruas, pastaAsf, pastaDet, sorte)
	raiz.Parent = cidade
	pastaAsf.Parent = raiz
	task.wait()
	pastaDet.Parent = raiz
	task.wait()

	-- 2) tira as peças de rua da Kenney e a faixa amarela do meio
	local n = 0
	for _, d in cidade:GetDescendants() do
		if d:IsA("BasePart") and d.Name:sub(1, 5) == "road-" then
			local pai = d.Parent
			d:Destroy()
			if pai and pai:IsA("Model") and pai ~= cidade and #pai:GetChildren() == 0 then
				pai:Destroy()
			end
			n += 1
			if n % 100 == 0 then
				task.wait()
			end
		end
	end
	local meio = cidade:FindFirstChild("MeioDasRuas", true)
	if meio then
		meio:Destroy()
	end

	-- 2b) semáforos de braço no lugar dos semáforos da Kenney
	for _, d in cidade:GetDescendants() do
		if d.Name == "traffic-light" and d.Parent then
			d:Destroy()
		end
	end
	local pastaSem = Instance.new("Folder")
	pastaSem.Name = "Semaforos"
	local nSem = montarSemaforos(ruas, pastaSem)
	pastaSem.Parent = raiz
	ligarCiclo()
	task.wait()

	-- 3) postes de luz curvos
	local pastaLuz = Instance.new("Folder")
	pastaLuz.Name = "PostesLuz"
	pastaLuz.Parent = raiz
	local nLuz = trocarLuzes(cidade, pastaLuz)
	local excluir = { pastaAsf, pastaDet }
	local chao = workspace:FindFirstChild("Chao")
	if chao then
		table.insert(excluir, chao)
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluir
	nLuz += luzesCruzamentos(ruas, pastaLuz, params)
	atualizarLuzes()
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(atualizarLuzes)

	-- 4) postes de madeira (desviam de tudo que já está na calçada: árvore, placa, poste de luz, prédio)
	local pastaMad = Instance.new("Folder")
	pastaMad.Name = "PostesMadeira"
	pastaMad.Parent = raiz
	local nMad = montarPostesMadeira(ruas, pastaMad, excluir)

	print(string.format("[Ruas] Asfalto e calçadas prontos (%d peças da Kenney trocadas), %d semáforos, %d postes de luz curvos, %d postes de madeira.", n, nSem, nLuz, nMad))
end

return RuasReais
