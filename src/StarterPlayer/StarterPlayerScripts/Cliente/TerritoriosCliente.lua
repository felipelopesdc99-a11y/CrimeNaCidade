--[[
	TERRITÓRIOS na tela (Config.Territorios; servidor = Sistemas/Territorios.lua).
	- Pílula no alto da tela: bairro onde você está, quem domina e a influência da sua facção ali.
	- Ao entrar num bairro novo, aparece um aviso grande por alguns segundos.
	- TerritoriosCliente.estado() devolve o estado publicado pelo servidor (o mapa e o app 👥 Facção usam).
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local T = Config.Territorios
local TerritoriosCliente = {}

local estado = {} -- [bairroId] = { dono, nome, cor, top = { {id, nome, pontos, cor} } }
local ouvintes = {}

function TerritoriosCliente.estado()
	return estado
end

function TerritoriosCliente.aoMudar(f)
	table.insert(ouvintes, f)
end

function TerritoriosCliente.bairroEm(x: number, z: number)
	for _, b in T.bairros do
		local a = b.area
		if x >= a[1] and x < a[2] and z >= a[3] and z < a[4] then
			return b
		end
	end
	return nil
end

function TerritoriosCliente.corFaccao(indice: number?): Color3
	return T.cores[indice or 0] or Color3.fromRGB(150, 150, 160)
end

-- pontos da sua facção num bairro
function TerritoriosCliente.meusPontos(bairroId: string): number
	local meu = player:GetAttribute("FaccaoId") or ""
	local e = estado[bairroId]
	if meu == "" or not e then
		return 0
	end
	for _, t in e.top do
		if t.id == meu then
			return t.pontos
		end
	end
	return 0
end

function TerritoriosCliente.iniciar(gui: ScreenGui)
	local pasta = ReplicatedStorage:WaitForChild("Territorios")

	-- PÍLULA (alto da tela)
	local pilula = UI.novo("Frame", {
		Name = "Bairro", Size = UDim2.fromOffset(330, 40), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(16, 18, 26), BackgroundTransparency = 0.2, Visible = false, Parent = gui,
	})
	UI.cantos(pilula, 12)
	local borda = UI.novo("UIStroke", { Color = Color3.fromRGB(70, 74, 92), Thickness = 2, Parent = pilula })
	local faixa = UI.novo("Frame", {
		Size = UDim2.new(0, 6, 1, -10), Position = UDim2.fromOffset(6, 5), BorderSizePixel = 0, Parent = pilula,
	})
	UI.cantos(faixa, 3)
	local titulo = UI.texto({
		Size = UDim2.new(1, -26, 0, 18), Position = UDim2.fromOffset(18, 3), TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = pilula,
	})
	local detalhe = UI.texto({
		Size = UDim2.new(1, -26, 0, 15), Position = UDim2.fromOffset(18, 21), TextScaled = false, TextSize = 12,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(190, 194, 210), TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Parent = pilula,
	})

	-- AVISO GRANDE ao entrar num bairro
	local aviso = UI.texto({
		Name = "AvisoBairro", Size = UDim2.fromOffset(600, 50), Position = UDim2.new(0.5, 0, 0.2, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		TextScaled = false, TextSize = 34, Font = Enum.Font.GothamBlack, Text = "", TextStrokeTransparency = 0.3,
		TextTransparency = 1, Parent = gui,
	})
	local subAviso = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, 0), TextScaled = false, TextSize = 17,
		Font = Enum.Font.GothamBold, Text = "", TextStrokeTransparency = 0.4, TextTransparency = 1, Parent = aviso,
	})

	local atualId = nil
	local avisoN = 0
	local function mostrarAviso(b, e)
		avisoN += 1
		local n = avisoN
		aviso.Text = string.upper(b.nome)
		subAviso.Text = if e and e.dono then ("Dominado por %s"):format(e.nome or "?") else "Sem dono"
		aviso.TextColor3 = if e and e.dono then TerritoriosCliente.corFaccao(e.cor):Lerp(Color3.new(1, 1, 1), 0.35) else Color3.new(1, 1, 1)
		local info = TweenInfo.new(0.4)
		TweenService:Create(aviso, info, { TextTransparency = 0, TextStrokeTransparency = 0.3 }):Play()
		TweenService:Create(subAviso, info, { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
		task.delay(3, function()
			if n == avisoN then
				TweenService:Create(aviso, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				TweenService:Create(subAviso, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end

	local function desenhar()
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local b = raiz and TerritoriosCliente.bairroEm(raiz.Position.X, raiz.Position.Z)
		pilula.Visible = b ~= nil
		-- não fica em cima do aviso verde de zona segura
		pilula.Position = UDim2.new(0.5, 0, 0, if player:GetAttribute("ZonaSegura") then 52 else 12)
		-- celular: só a linha de cima (bairro e dono); o resto está no app Facção
		local toque = UI.compacto()
		detalhe.Visible = not toque
		pilula.Size = if toque then UDim2.fromOffset(250, 26) else UDim2.fromOffset(330, 40)
		titulo.TextTruncate = Enum.TextTruncate.AtEnd
		aviso.TextSize = if toque then 24 else 34
		subAviso.TextSize = if toque then 14 else 17
		if not b then
			atualId = nil
			return
		end
		local e = estado[b.id]
		local cor = if e and e.dono then TerritoriosCliente.corFaccao(e.cor) else Color3.fromRGB(120, 124, 140)
		faixa.BackgroundColor3 = cor
		borda.Color = cor
		titulo.Text = ("📍 %s · %s"):format(b.nome, if e and e.dono then "🚩 " .. (e.nome or "?") else "sem dono")
		local meu = player:GetAttribute("FaccaoId") or ""
		if meu == "" then
			detalhe.Text = ("Rende $%d/min para quem dominar · entre numa facção"):format(b.renda)
		elseif e and e.dono == meu then
			detalhe.Text = ("Sua facção domina! +$%d/min no caixa · influência %d"):format(b.renda, TerritoriosCliente.meusPontos(b.id))
		else
			-- com dono: é só passar a influência dele (contestar); sem dono: chegar no mínimo e passar as outras
			local dono = nil
			for _, f in (e and e.top) or {} do
				if e.dono and f.id == e.dono then
					dono = f
				end
			end
			if dono then
				-- para tomar: 25% a mais que o dono (margemTomar) e pelo menos o mínimo
				local alvo = math.max(T.minimo, math.floor(dono.pontos * (T.margemTomar or 1)) + 1)
				detalhe.Text = ("⚔ Contestando: sua influência %d / %d para tomar · cometa crimes aqui"):format(TerritoriosCliente.meusPontos(b.id), alvo)
			else
				local lider = e and e.top[1]
				local alvo = math.max(T.minimo, if lider then lider.pontos + 1 else T.minimo)
				detalhe.Text = ("Sua influência %d / %d para dominar · $%d/min"):format(TerritoriosCliente.meusPontos(b.id), alvo, b.renda)
			end
		end
		if b.id ~= atualId then
			atualId = b.id
			mostrarAviso(b, e)
		end
	end

	local function ler()
		local ok, dados = pcall(HttpService.JSONDecode, HttpService, pasta:GetAttribute("Estado") or "{}")
		estado = if ok and typeof(dados) == "table" then dados else {}
		for _, e in estado do
			e.top = e.top or {}
		end
		for _, f in ouvintes do
			task.spawn(f, estado)
		end
		desenhar()
	end
	pasta:GetAttributeChangedSignal("Estado"):Connect(ler)
	player:GetAttributeChangedSignal("FaccaoId"):Connect(desenhar)
	player:GetAttributeChangedSignal("ZonaSegura"):Connect(desenhar)
	ler()
	while true do
		task.wait(0.5)
		desenhar()
	end
end

return TerritoriosCliente
