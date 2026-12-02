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

local player = Players.LocalPlayer
local M = Config.Mapa
local L = Dados.limite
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
-- DESENHO DA CIDADE (uma "vista" = um quadro com a cidade numa escala)
local function novaVista(escala: number, girar: boolean, aoTocarLugar)
	local v = { escala = escala, contraGiro = {}, giro = 0 }
	local tamanho = 2 * L * escala
	local mundo = UI.novo("Frame", {
		Name = "Cidade", Size = UDim2.fromOffset(tamanho, tamanho), BackgroundColor3 = COR.fundo, BorderSizePixel = 0,
	})
	v.mundo = mundo
	local function px(x: number, z: number): Vector2
		return Vector2.new((x + L) * escala, (z + L) * escala)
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
	for _, rz in Dados.ruasH do
		local m = Dados.meiaRua[rz]
		retangulo(-L, L, rz - m, rz + m, COR.calcada, 1)
	end
	for _, rx in Dados.ruasV do
		local m = Dados.meiaRua[rx]
		retangulo(rx - m, rx + m, -L, L, COR.calcada, 1)
	end
	for _, c in Dados.canteirosH do
		retangulo(-L, L, c - meia, c + meia, COR.canteiro, 2)
	end
	for _, c in Dados.canteirosV do
		retangulo(c - meia, c + meia, -L, L, COR.canteiro, 2)
	end
	for _, z in Dados.pistasH do
		retangulo(-L, L, z - meia + 1, z + meia - 1, COR.pista, 3)
	end
	for _, x in Dados.pistasV do
		retangulo(x - meia + 1, x + meia - 1, -L, L, COR.pista, 3)
	end
	-- prédios e casas da cidade, e os prédios do jogo
	for _, p in Dados.predios do
		local x, z, w, d = p[1], p[2], p[3], p[4]
		retangulo(x - w / 2, x + w / 2, z - d / 2, z + d / 2, COR.predios[p[5]] or COR.predios[1], 4, 2)
	end
	for _, a in Dados.areasJogo do
		retangulo(a[1], a[2], a[3], a[4], COR.areaJogo, 4, 2)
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
	local tam = M.minimapa
	local caixa = UI.novo("Frame", {
		Name = "Minimapa", Size = UDim2.fromOffset(tam + 8, tam + 32), Position = UDim2.new(1, -(tam + 8) - 60, 0, 12),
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

	local function atualizarGps()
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
		while true do
			local eu = minhaPosicao()
			if Mapa.destino and eu then
				local m = metros(eu, Mapa.destino.pos)
				if (eu - Mapa.destino.pos).Magnitude < M.chegou then
					Mapa.marcar(nil)
					linhaGps.Text = "✔ Você chegou!"
				else
					linhaGps.Text = ("📍 %s %s · %d m"):format(Mapa.destino.emoji, Mapa.destino.nome, m)
					textoPlaca.Text = ("%s %d m"):format(Mapa.destino.nome, m)
				end
			elseif not Mapa.destino and linhaGps.Text ~= "✔ Você chegou!" then
				linhaGps.Text = "🗺 GPS: marque no app Mapa"
			end
			v.redesenharDinamicos()
			for _, g in grandes do
				for _, gv in g.vistas do
					gv.redesenharDinamicos()
				end
			end
			task.wait(0.5)
			if linhaGps.Text == "✔ Você chegou!" then
				task.wait(2.5)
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
