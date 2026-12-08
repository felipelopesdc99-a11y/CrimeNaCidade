--[[
	MAPA DA CIDADE
	- Minimapa no canto superior direito: gira junto com a câmera (o que está à sua frente fica para cima),
	  seta amarela = você, "N" = norte, ícones dos lugares, 🚨 assaltos em andamento e o 📍 do GPS.
	- Mapa grande (app 🗺 Mapa do celular): a cidade inteira com o norte para cima; tocar num lugar marca o GPS.
	- GPS: Mapa.marcar(lugar) põe um marcador 📍 no mundo (visto através das paredes) com a distância,
	  e uma linha embaixo do minimapa. Some sozinho quando você chega.
	Ruas e prédios vêm de ReplicatedStorage.MapaCidade (gerado por ferramentas/gerar_cidade.py);
	os lugares e o tamanho do minimapa ficam em Config.Mapa.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Dados = require(ReplicatedStorage:WaitForChild("MapaCidade"))
local UI = require(script.Parent.UI)
local TerritoriosCliente = require(script.Parent.TerritoriosCliente)

local player = Players.LocalPlayer
local M = Config.Mapa
local L = Dados.limite -- o mapa mostra de CX - L a CX + L (x) e de -L a +L (z)
local CX = (Dados :: any).centroX or 0 -- x do meio do mapa (a cidade + o Bairro Nobre, a leste)
local BairroNobre = require(ReplicatedStorage:WaitForChild("BairroNobre"))
local R = (Dados :: any).fimRuas or L -- as ruas grandes vão de -R a +R (o anel de bairro fica em ruasBairro)
local STUDS_POR_METRO = 3.57

local Mapa = {}
Mapa.destino = nil -- { nome, emoji, pos = Vector2 (x, z) }
local aoMudarDestino = {} -- funções chamadas quando o GPS muda
local alertas = {} -- { pos = Vector2, fim = os.clock() }

local COR = {
	fundo = Color3.fromRGB(34, 44, 40),
	calcada = Color3.fromRGB(86, 92, 104),
	pista = Color3.fromRGB(128, 134, 148),
	canteiro = Color3.fromRGB(58, 104, 66),
	predios = { Color3.fromRGB(72, 80, 104), Color3.fromRGB(92, 102, 132), Color3.fromRGB(104, 86, 74) },
	areaJogo = Color3.fromRGB(122, 104, 64),
	voce = Color3.fromRGB(255, 205, 70),
	gps = Color3.fromRGB(235, 70, 70),
}

local function metros(a: Vector2, b: Vector2): number
	return math.floor((a - b).Magnitude / STUDS_POR_METRO)
end

-- posição (x, z) de um lugar: lida do prédio no Workspace, ou a reserva do Config
function Mapa.posicaoLugar(lugar): Vector2
	local obj = workspace:FindFirstChild(lugar.alvo)
	local p = nil
	if obj and obj:IsA("Model") then
		p = obj:GetPivot().Position
	elseif obj and obj:IsA("BasePart") then
		p = obj.Position
	end
	return if p then Vector2.new(p.X, p.Z) else lugar.pos
end

-- onde o jogador está (x, z) e para onde olha (graus, 0 = norte, sentido horário)
local function minhaPosicao(): Vector2?
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return raiz and Vector2.new(raiz.Position.X, raiz.Position.Z)
end
local function rumo(vetor: Vector3): number
	return math.deg(math.atan2(vetor.X, -vetor.Z))
end

---------------------------------------------------------------------------
-- GPS
function Mapa.marcar(lugar)
	if lugar == nil or (Mapa.destino and Mapa.destino.id == lugar.id) then
		Mapa.destino = nil
	else
		Mapa.destino = { id = lugar.id, nome = lugar.nome, emoji = lugar.emoji, pos = Mapa.posicaoLugar(lugar) }
	end
	for _, f in aoMudarDestino do
		task.spawn(f)
	end
end
function Mapa.aoMudar(f)
	table.insert(aoMudarDestino, f)
end
function Mapa.distancia(lugar): number?
	local eu = minhaPosicao()
	return eu and metros(eu, Mapa.posicaoLugar(lugar))
end

---------------------------------------------------------------------------
-- ROTA PELAS RUAS: cada pista é uma linha reta (horizontal em z fixo, vertical em x fixo); os cruzamentos
-- ligam as pistas. Você e o destino são "puxados" para a pista mais perto e o caminho mais curto
-- (Dijkstra) sai daí. Mapa.rota = { Vector2 } da sua posição até o destino.
local ALCANCE = R - Dados.larguraPista / 2 -- até onde a pista vai
Mapa.rota = nil
Mapa.tamanhoRota = 0

-- ponto da pista mais perto de p: devolve o ponto e a pista ({ h = true/false, fixo = z ou x })
local function naPista(p: Vector2)
	local melhor, melhorD, pista = nil, math.huge, nil
	for _, z in Dados.pistasH do
		local q = Vector2.new(math.clamp(p.X, -ALCANCE, ALCANCE), z)
		local d = (q - p).Magnitude
		if d < melhorD then
			melhor, melhorD, pista = q, d, { h = true, fixo = z }
		end
	end
	for _, x in Dados.pistasV do
		local q = Vector2.new(x, math.clamp(p.Y, -ALCANCE, ALCANCE))
		local d = (q - p).Magnitude
		if d < melhorD then
			melhor, melhorD, pista = q, d, { h = false, fixo = x }
		end
	end
	return melhor, pista
end

local function chave(p: Vector2): string
	return ("%d,%d"):format(math.floor(p.X * 10 + 0.5), math.floor(p.Y * 10 + 0.5))
end

function Mapa.calcularRota(de: Vector2, para: Vector2): { Vector2 }
	local inicio, pistaInicio = naPista(de)
	local fim, pistaFim = naPista(para)
	-- pontos de cada pista: cruzamentos, pontas e (se for a pista deles) início e fim
	local nos, vizinhos = {}, {}
	local function no(p: Vector2): string
		local k = chave(p)
		if not nos[k] then
			nos[k] = p
			vizinhos[k] = {}
		end
		return k
	end
	local function ligarPista(h: boolean, fixo: number)
		local pts = {}
		local cruzam = if h then Dados.pistasV else Dados.pistasH
		for _, c in cruzam do
			table.insert(pts, c)
		end
		table.insert(pts, -ALCANCE)
		table.insert(pts, ALCANCE)
		for _, extra in { { inicio, pistaInicio }, { fim, pistaFim } } do
			if extra[2].h == h and extra[2].fixo == fixo then
				table.insert(pts, if h then extra[1].X else extra[1].Y)
			end
		end
		table.sort(pts)
		local anterior = nil
		for _, t in pts do
			local p = if h then Vector2.new(t, fixo) else Vector2.new(fixo, t)
			local k = no(p)
			if anterior and anterior ~= k then
				local d = (nos[anterior] - p).Magnitude
				table.insert(vizinhos[anterior], { k, d })
				table.insert(vizinhos[k], { anterior, d })
			end
			anterior = k
		end
	end
	for _, z in Dados.pistasH do
		ligarPista(true, z)
	end
	for _, x in Dados.pistasV do
		ligarPista(false, x)
	end
	-- Dijkstra (poucos nós: dá para fazer do jeito simples)
	local ki, kf = chave(inicio), chave(fim)
	local dist, veio, feito = { [ki] = 0 }, {}, {}
	while true do
		local atual, menor = nil, math.huge
		for k, d in dist do
			if not feito[k] and d < menor then
				atual, menor = k, d
			end
		end
		if not atual or atual == kf then
			break
		end
		feito[atual] = true
		for _, v in vizinhos[atual] or {} do
			local nd = menor + v[2]
			if nd < (dist[v[1]] or math.huge) then
				dist[v[1]] = nd
				veio[v[1]] = atual
			end
		end
	end
	local caminho = { para }
	local k = kf
	while k do
		table.insert(caminho, 1, nos[k])
		k = veio[k]
	end
	table.insert(caminho, 1, de)
	return caminho
end

function Mapa.textoRota(): string
	if not Mapa.rota then
		return "Siga a linha vermelha"
	end
	return ("🛣 %d m pelas ruas · siga a linha vermelha"):format(math.floor(Mapa.tamanhoRota / STUDS_POR_METRO))
end

---------------------------------------------------------------------------
-- DESENHO DA CIDADE (uma "vista" = um quadro com a cidade numa escala)
local function novaVista(escala: number, girar: boolean, aoTocarLugar)
	local v = { escala = escala, contraGiro = {}, giro = 0 }
	local tamanho = 2 * L * escala
	local mundo = UI.novo("Frame", {
		Name = "Cidade", Size = UDim2.fromOffset(tamanho, tamanho), BackgroundColor3 = COR.fundo, BorderSizePixel = 0,
	})
	v.mundo = mundo
	local function px(x: number, z: number): Vector2
		return Vector2.new((x - CX + L) * escala, (z + L) * escala)
	end
	v.px = px
	local function retangulo(xmin, xmax, zmin, zmax, cor, z, canto)
		local a = px(xmin, zmin)
		local f = UI.novo("Frame", {
			Position = UDim2.fromOffset(a.X, a.Y), Size = UDim2.fromOffset((xmax - xmin) * escala, (zmax - zmin) * escala),
			BackgroundColor3 = cor, BorderSizePixel = 0, ZIndex = z, Parent = mundo,
		})
		if canto then
			UI.cantos(f, canto)
		end
		return f
	end
	local meia = Dados.larguraPista / 2
	-- calçadas (largura total de cada rua), canteiros e pistas
	-- cada rua com a sua largura (a Avenida Principal é a mais larga; desde 04/12/2026 meiaRuaH/meiaRuaV por eixo)
	local function meiaDe(eixo, c)
		local lista = if eixo == "H" then Dados.meiaRuaH else Dados.meiaRuaV
		return (lista and lista[c]) or Dados.meiaRua[c] or 22
	end
	local function canteiroDe(eixo, c)
		local lista = if eixo == "H" then Dados.canteiroH else Dados.canteiroV
		return (lista and lista[c]) or 4
	end
	local CALCADA = 7 -- = Config.Ruas.larguraCalcada
	for _, rz in Dados.ruasH do
		local m = meiaDe("H", rz)
		retangulo(-R, R, rz - m, rz + m, COR.calcada, 1)
		retangulo(-R, R, rz - m + CALCADA, rz + m - CALCADA, COR.pista, 3)
	end
	for _, rx in Dados.ruasV do
		local m = meiaDe("V", rx)
		retangulo(rx - m, rx + m, -R, R, COR.calcada, 1)
		retangulo(rx - m + CALCADA, rx + m - CALCADA, -R, R, COR.pista, 3)
	end
	for _, c in Dados.canteirosH do
		local k = canteiroDe("H", c)
		retangulo(-R, R, c - k, c + k, COR.canteiro, 4)
	end
	for _, c in Dados.canteirosV do
		local k = canteiroDe("V", c)
		retangulo(c - k, c + k, -R, R, COR.canteiro, 4)
	end
	local _ = meia
	-- ruazinhas de bairro (só asfalto; o GPS não passa por elas)
	for _, r in (Dados :: any).ruasBairro or {} do
		retangulo(r[1], r[2], r[3], r[4], COR.pista, 3)
	end
	-- parque (gramado com os caminhos em cruz)
	for _, pq in (Dados :: any).parques or {} do
		retangulo(pq[1], pq[2], pq[3], pq[4], Color3.fromRGB(84, 132, 70), 3, 3)
		local mx, mz = (pq[1] + pq[2]) / 2, (pq[3] + pq[4]) / 2
		retangulo(mx - 4, mx + 4, pq[3], pq[4], Color3.fromRGB(176, 166, 146), 4)
		retangulo(pq[1], pq[2], mz - 4, mz + 4, Color3.fromRGB(176, 166, 146), 4)
	end
	-- COMUNIDADES (bairros pobres, ServerStorage/Favela.lua): barracos cor de tijolo com os becos largos
	for _, f in (Dados :: any).favelas or {} do
		retangulo(f[3], f[4], f[5], f[6], Color3.fromRGB(160, 104, 74), 3, 3)
		local cf = Config.Favelas and Config.Favelas.comunidades[f[1]]
		local rp = cf and cf.ruaPrincipal
		if rp and rp.z then
			retangulo(f[3], f[4], rp.z - 5.5, rp.z + 5.5, Color3.fromRGB(176, 166, 146), 4)
		end
		if rp and rp.x then
			retangulo(rp.x - 5.5, rp.x + 5.5, f[5], f[6], Color3.fromRGB(176, 166, 146), 4)
		end
		for _, l in (cf and cf.livres) or {} do
			retangulo(l[1], l[2], l[3], l[4], Color3.fromRGB(150, 148, 140), 4)
		end
	end
	-- BAIRRO NOBRE (casas e mansões à venda/aluguel, Sistemas/Imoveis.lua): ruas e imóveis
	for _, r in BairroNobre.ruas do
		retangulo(r.x0, r.x1, r.z0, r.z1, COR.calcada, 1)
		if r.eixo == "H" then
			retangulo(r.x0, r.x1, r.c - BairroNobre.asfalto, r.c + BairroNobre.asfalto, COR.pista, 3)
		else
			retangulo(r.c - BairroNobre.asfalto, r.c + BairroNobre.asfalto, r.z0, r.z1, COR.pista, 3)
		end
	end
	for _, l in BairroNobre.lotes do
		local planta = BairroNobre.planta[l.tipo]
		for _, parte in { "corpo", "garagem" } do
			local q = BairroNobre.retMundo(l, planta[parte])
			retangulo(q[1], q[2], q[3], q[4], if l.tipo == "mansao" then Color3.fromRGB(150, 128, 90) else COR.predios[2], 4, 2)
		end
		if planta.piscina then
			local q = BairroNobre.retMundo(l, planta.piscina)
			retangulo(q[1], q[2], q[3], q[4], Color3.fromRGB(70, 170, 220), 4, 2)
		end
	end
	-- prédios e casas da cidade, e os prédios do jogo
	for _, p in Dados.predios do
		local x, z, w, d = p[1], p[2], p[3], p[4]
		retangulo(x - w / 2, x + w / 2, z - d / 2, z + d / 2, COR.predios[p[5]] or COR.predios[1], 4, 2)
	end
	for _, a in Dados.areasJogo do
		retangulo(a[1], a[2], a[3], a[4], COR.areaJogo, 4, 2)
	end
	-- lago do pesqueiro: areia em volta e a água (círculos somados, como o Pesqueiro.lua monta)
	local PQ = Config.Pesqueiro
	if PQ and PQ.circulos then
		for camada = 1, 2 do
			for _, c in PQ.circulos do
				local x, z = PQ.lago.X + c[1], PQ.lago.Z + c[2]
				local r = if camada == 1 then c[3] + PQ.praia else c[3]
				retangulo(x - r, x + r, z - r, z + r, if camada == 1 then Color3.fromRGB(214, 196, 150) else Color3.fromRGB(50, 130, 200), 3 + camada, 9999)
			end
		end
	end

	-- BAIRROS (só no mapa grande): pintados com a cor da facção que domina (Territorios)
	if aoTocarLugar then
		v.bairros = {}
		for _, b in Config.Territorios.bairros do
			local a = b.area
			local x0, x1 = math.max(a[1], CX - L), math.min(a[2], CX + L)
			local z0, z1 = math.max(a[3], -L), math.min(a[4], L)
			local f = retangulo(x0, x1, z0, z1, Color3.new(1, 1, 1), 5)
			f.BackgroundTransparency = 1
			local contorno = UI.novo("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.6, Parent = f })
			local nome = UI.texto({
				Size = UDim2.new(0.92, 0, 0, 14), Position = UDim2.new(0.04, 0, 0, 3), TextScaled = true,
				Font = Enum.Font.GothamBlack, Text = string.upper(b.nome), TextTransparency = 0.15, TextStrokeTransparency = 0.4, ZIndex = 8, Parent = f,
			})
			UI.novo("UITextSizeConstraint", { MaxTextSize = 11, Parent = nome })
			local dono = UI.texto({
				Size = UDim2.new(0.92, 0, 0, 12), Position = UDim2.new(0.04, 0, 0, 16), TextScaled = true,
				Font = Enum.Font.GothamBold, Text = "", TextStrokeTransparency = 0.4, ZIndex = 8, Parent = f,
			})
			UI.novo("UITextSizeConstraint", { MaxTextSize = 10, Parent = dono })
			v.bairros[b.id] = { quadro = f, contorno = contorno, nome = nome, dono = dono }
		end
		local function pintar(estado)
			for id, q in v.bairros do
				local e = estado[id]
				if e and e.dono then
					local cor = TerritoriosCliente.corFaccao(e.cor)
					q.quadro.BackgroundColor3 = cor
					q.quadro.BackgroundTransparency = 0.72
					q.contorno.Color = cor
					q.contorno.Transparency = 0.1
					q.dono.Text = "🚩 " .. (e.nome or "?")
				else
					q.quadro.BackgroundTransparency = 1
					q.contorno.Color = Color3.new(1, 1, 1)
					q.contorno.Transparency = 0.6
					q.dono.Text = ""
				end
			end
		end
		TerritoriosCliente.aoMudar(pintar)
		pintar(TerritoriosCliente.estado())
	end

	-- lugares (ícone redondo colorido)
	local tam = if aoTocarLugar then 22 else 20
	for _, lugar in M.lugares do
		local pos = px(Mapa.posicaoLugar(lugar).X, Mapa.posicaoLugar(lugar).Y)
		local marca = UI.novo(if aoTocarLugar then "TextButton" else "Frame", {
			Name = lugar.id, Size = UDim2.fromOffset(tam, tam), Position = UDim2.fromOffset(pos.X, pos.Y),
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = lugar.cor, BorderSizePixel = 0, ZIndex = 6, Parent = mundo,
		})
		if aoTocarLugar then
			marca.Text = ""
			marca.AutoButtonColor = true
			marca.MouseButton1Click:Connect(function()
				aoTocarLugar(lugar)
			end)
		end
		UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = marca })
		UI.novo("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Parent = marca })
		UI.texto({ Size = UDim2.fromScale(0.72, 0.72), Position = UDim2.fromScale(0.14, 0.14), Text = lugar.emoji, ZIndex = 7, Parent = marca })
		table.insert(v.contraGiro, marca)
	end

	-- coisas que mudam (GPS e alertas): redesenhadas a cada meio segundo
	v.dinamicos = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8, Parent = mundo })
	v.voce = UI.icone("seta", { Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), ImageColor3 = COR.voce, ZIndex = 9 })
	if not girar then
		v.voce.Parent = mundo -- no mapa grande a seta anda pelo mapa; no minimapa ela fica parada no meio
	end

	function v.redesenharDinamicos()
		for _, c in v.dinamicos:GetChildren() do
			c:Destroy()
		end
		local novos = {}
		-- trajeto do GPS: linha vermelha pelas ruas (gira junto com o minimapa)
		if Mapa.rota then
			local espessura = if girar then 5 else 3
			for i = 1, #Mapa.rota - 1 do
				local a = px(Mapa.rota[i].X, Mapa.rota[i].Y)
				local b = px(Mapa.rota[i + 1].X, Mapa.rota[i + 1].Y)
				local d = b - a
				if d.Magnitude > 0.5 then
					local seg = UI.novo("Frame", {
						Size = UDim2.fromOffset(d.Magnitude + espessura, espessura), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
						AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = COR.gps,
						BorderSizePixel = 0, ZIndex = 8, Parent = v.dinamicos,
					})
					UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seg })
				end
			end
		end
		for i = #alertas, 1, -1 do
			if os.clock() > alertas[i].fim then
				table.remove(alertas, i)
			end
		end
		for _, a in alertas do
			local p = px(a.pos.X, a.pos.Y)
			table.insert(novos, UI.texto({
				Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(p.X, p.Y), AnchorPoint = Vector2.new(0.5, 0.5),
				Text = "🚨", ZIndex = 9, Parent = v.dinamicos,
			}))
		end
		if Mapa.destino then
			local p = px(Mapa.destino.pos.X, Mapa.destino.pos.Y)
			table.insert(novos, UI.icone("lugar", {
				Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(p.X, p.Y), AnchorPoint = Vector2.new(0.5, 1),
				ImageColor3 = COR.gps, ZIndex = 10, Parent = v.dinamicos,
			}))
		end
		for _, n in novos do
			n.Rotation = v.giro
		end
		v.dinamicosExtras = novos
	end
	v.redesenharDinamicos()
	return v
end

---------------------------------------------------------------------------
-- MAPA GRANDE (para o app do celular): devolve um quadro quadrado de "lado" pixels.
-- zoom 1 = cidade inteira; zoom > 1 = aproxima e segue o jogador.
local grandes = {}
function Mapa.novoMapaGrande(lado: number)
	local quadro = UI.novo("Frame", {
		Name = "MapaGrande", Size = UDim2.fromOffset(lado, lado), BackgroundColor3 = COR.fundo, BorderSizePixel = 0, ClipsDescendants = true,
	})
	UI.cantos(quadro, 10)
	local g = { quadro = quadro, lado = lado, zoom = 1, vistas = {} }
	local function vista(zoom)
		if not g.vistas[zoom] then
			local v = novaVista(lado / (2 * L) * zoom, false, function(lugar)
				Mapa.marcar(lugar)
			end)
			v.mundo.Parent = quadro
			g.vistas[zoom] = v
		end
		return g.vistas[zoom]
	end
	function g.mudarZoom(z)
		g.zoom = z
		for zz, v in g.vistas do
			v.mundo.Visible = zz == z
		end
		vista(z).mundo.Visible = true
	end
	function g.atualizar()
		local v = vista(g.zoom)
		local eu = minhaPosicao()
		if eu then
			local p = v.px(eu.X, eu.Y)
			v.voce.Position = UDim2.fromOffset(p.X, p.Y)
			v.voce.Rotation = rumo(player.Character.HumanoidRootPart.CFrame.LookVector)
			if g.zoom == 1 then
				v.mundo.Position = UDim2.new()
			else
				-- segue o jogador, sem mostrar fora da cidade
				local tamanho = v.mundo.Size.X.Offset
				local x = math.clamp(lado / 2 - p.X, lado - tamanho, 0)
				local y = math.clamp(lado / 2 - p.Y, lado - tamanho, 0)
				v.mundo.Position = UDim2.fromOffset(x, y)
			end
		end
	end
	g.mudarZoom(1)
	table.insert(grandes, g)
	return g
end

---------------------------------------------------------------------------
function Mapa.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("Alerta").OnClientEvent:Connect(function(info)
		if typeof(info) == "table" and typeof(info.posicao) == "Vector3" then
			table.insert(alertas, { pos = Vector2.new(info.posicao.X, info.posicao.Z), fim = os.clock() + (info.duracao or 60) })
		end
	end)

	-- MINIMAPA
	local tam, margem = UI.minimapa() -- (menor no celular: Config.Toque)
	local caixa = UI.novo("Frame", {
		Name = "Minimapa", Size = UDim2.fromOffset(tam + 8, tam + 32), Position = UDim2.new(1, -(tam + 8) - margem, 0, 12),
		BackgroundColor3 = Color3.fromRGB(16, 18, 24), BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false, Parent = gui,
	})
	UI.cantos(caixa, 14)
	UI.novo("UIStroke", { Color = Color3.fromRGB(70, 74, 92), Thickness = 2, Parent = caixa })
	local vidro = UI.novo("CanvasGroup", {
		Size = UDim2.fromOffset(tam, tam), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = COR.fundo, BorderSizePixel = 0, Parent = caixa,
	})
	UI.cantos(vidro, 12)
	local pivo = UI.novo("Frame", { Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = vidro })
	local v = novaVista(tam / M.studsNoMinimapa, true, nil)
	v.mundo.Parent = pivo
	v.voce.Position = UDim2.fromScale(0.5, 0.5)
	v.voce.Size = UDim2.fromOffset(22, 22)
	v.voce.Parent = vidro
	local norte = UI.texto({
		Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Text = "N", Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(255, 90, 90), TextStrokeTransparency = 0.3, ZIndex = 12, Parent = vidro,
	})
	-- GPS fora do minimapa: um 📍 na borda apontando a direção
	local naBorda = UI.icone("lugar", {
		Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), ImageColor3 = COR.gps, ZIndex = 12, Visible = false, Parent = vidro,
	})
	local linhaGps = UI.texto({
		Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -23), TextScaled = false, TextSize = 13,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(235, 235, 245), Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = caixa,
	})

	-- MARCADOR 3D do GPS (visto através das paredes)
	local ancora = UI.novo("Part", {
		Name = "MarcadorGPS", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one,
	})
	local placa = UI.novo("BillboardGui", {
		Size = UDim2.fromOffset(150, 64), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = math.huge, Adornee = ancora, Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	UI.icone("lugar", { Size = UDim2.fromOffset(30, 30), Position = UDim2.new(0.5, -15, 0, 0), ImageColor3 = COR.gps, Parent = placa })
	local textoPlaca = UI.texto({
		Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 32), Text = "", TextStrokeTransparency = 0.2, Parent = placa,
	})

	-- AVISO DE ZONA SEGURA (o servidor marca o atributo "ZonaSegura" com o nome do lugar)
	local avisoZona = UI.novo("Frame", {
		Name = "ZonaSegura", Size = UDim2.fromOffset(300, 34), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(30, 120, 70), BackgroundTransparency = 0.1, Visible = false, Parent = gui,
	})
	UI.cantos(avisoZona, 17)
	UI.icone("escudo", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0, 12, 0.5, -10), Parent = avisoZona })
	local textoZona = UI.texto({
		Size = UDim2.new(1, -46, 0, 18), Position = UDim2.new(0, 38, 0.5, -9), Text = "", TextScaled = false, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = avisoZona,
	})
	local function atualizarZona()
		local zona = player:GetAttribute("ZonaSegura")
		avisoZona.Visible = zona ~= nil
		textoZona.Text = if zona then ("ZONA SEGURA · %s · sem PvP"):format(zona) else ""
	end
	player:GetAttributeChangedSignal("ZonaSegura"):Connect(atualizarZona)
	atualizarZona()

	-- TRAJETO 3D: faixa vermelha brilhante no chão, por cima das ruas
	local pastaRota = UI.novo("Folder", { Name = "RotaGPS" })
	local filtroChao = RaycastParams.new()
	filtroChao.FilterType = Enum.RaycastFilterType.Exclude
	local function alturaChao(x: number, z: number): number
		filtroChao.FilterDescendantsInstances = { pastaRota, player.Character or pastaRota }
		local r = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), filtroChao)
		-- acertou telhado, árvore ou poste (alto demais): usa a altura de rua
		return if r and r.Position.Y < 3 then r.Position.Y else 1
	end
	local function calcularERedesenharRota()
		pastaRota:ClearAllChildren()
		local eu = minhaPosicao()
		if not Mapa.destino or not eu then
			Mapa.rota = nil
			Mapa.tamanhoRota = 0
			pastaRota.Parent = nil
			return
		end
		Mapa.rota = Mapa.calcularRota(eu, Mapa.destino.pos)
		local total = 0
		for i = 1, #Mapa.rota - 1 do
			local a, b = Mapa.rota[i], Mapa.rota[i + 1]
			local d = b - a
			total += d.Magnitude
			if d.Magnitude > 0.5 then
				local meio = (a + b) / 2
				local y = alturaChao(meio.X, meio.Y) + 0.12
				UI.novo("Part", {
					Name = "Trecho", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					Material = Enum.Material.Neon, Color = COR.gps, Transparency = 0.35, Size = Vector3.new(1.4, 0.15, d.Magnitude + 1.4),
					CFrame = CFrame.lookAt(Vector3.new(meio.X, y, meio.Y), Vector3.new(b.X, y, b.Y)), Parent = pastaRota,
				})
			end
		end
		Mapa.tamanhoRota = total
		pastaRota.Parent = workspace.CurrentCamera
	end

	local function atualizarGps()
		calcularERedesenharRota()
		if Mapa.destino then
			ancora.Position = Vector3.new(Mapa.destino.pos.X, 14, Mapa.destino.pos.Y)
			ancora.Parent = workspace.CurrentCamera
			placa.Enabled = true
		else
			ancora.Parent = nil
			placa.Enabled = false
		end
		v.redesenharDinamicos()
		for _, g in grandes do
			for _, gv in g.vistas do
				gv.redesenharDinamicos()
			end
		end
	end
	Mapa.aoMudar(atualizarGps)

	-- a cada meio segundo: alertas, distância do GPS, chegada
	task.spawn(function()
		local chegou = false -- o texto da linha pode estar traduzido: não comparar com ele
		while true do
			local eu = minhaPosicao()
			if Mapa.destino and eu then
				local m = metros(eu, Mapa.destino.pos)
				if (eu - Mapa.destino.pos).Magnitude < M.chegou then
					Mapa.marcar(nil)
					linhaGps.Text = "✔ Você chegou!"
					chegou = true
				else
					calcularERedesenharRota() -- o trajeto acompanha você
					local pelaRua = math.floor(Mapa.tamanhoRota / STUDS_POR_METRO)
					linhaGps.Text = ("📍 %s %s · %d m"):format(Mapa.destino.emoji, Mapa.destino.nome, pelaRua)
					textoPlaca.Text = ("%s %d m"):format(Mapa.destino.nome, m)
				end
			elseif not Mapa.destino and not chegou then
				linhaGps.Text = if UI.compacto() then "" else "🗺 GPS: marque no app Mapa"
			end
			v.redesenharDinamicos()
			for _, g in grandes do
				for _, gv in g.vistas do
					gv.redesenharDinamicos()
				end
			end
			task.wait(0.5)
			if chegou then
				task.wait(2.5)
				chegou = false
				linhaGps.Text = ""
			end
		end
	end)

	-- a cada quadro: gira o minimapa com a câmera e move o mapa grande
	RunService.RenderStepped:Connect(function()
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		caixa.Visible = raiz ~= nil
		if not raiz then
			return
		end
		local camera = workspace.CurrentCamera
		local giroCamera = rumo(camera.CFrame.LookVector)
		local p = v.px(raiz.Position.X, raiz.Position.Z)
		v.mundo.Position = UDim2.fromOffset(-p.X, -p.Y)
		pivo.Rotation = -giroCamera
		v.giro = giroCamera
		for _, marca in v.contraGiro do
			marca.Rotation = giroCamera
		end
		for _, n in v.dinamicosExtras or {} do
			n.Rotation = giroCamera
		end
		v.voce.Rotation = rumo(raiz.CFrame.LookVector) - giroCamera
		-- "N" na borda, na direção do norte
		local r = tam / 2 - 11
		local ang = math.rad(-giroCamera)
		norte.Position = UDim2.new(0.5, r * math.sin(ang), 0.5, -r * math.cos(ang))
		-- GPS fora do quadro: 📍 na borda
		if Mapa.destino then
			local d = (Mapa.destino.pos - Vector2.new(raiz.Position.X, raiz.Position.Z)) * v.escala
			local c, s = math.cos(math.rad(-giroCamera)), math.sin(math.rad(-giroCamera))
			local tela = Vector2.new(d.X * c - d.Y * s, d.X * s + d.Y * c)
			local limite = tam / 2 - 12
			if tela.Magnitude > limite then
				local b = tela.Unit * limite
				naBorda.Position = UDim2.new(0.5, b.X, 0.5, b.Y)
				naBorda.Visible = true
			else
				naBorda.Visible = false
			end
		else
			naBorda.Visible = false
		end
		-- mapas grandes abertos no celular
		for _, g in grandes do
			if g.quadro.Parent and g.quadro.Visible then
				g.atualizar()
			end
		end
	end)
end

return Mapa
