--[[
	ÍCONES FLUTUANTES acima dos lugares (Config.Marcadores): bolsa de dinheiro no banco, pistola na loja de armas,
	anel na joalheria, bomba no posto... Meio transparentes, com um círculo na cor do lugar, acima do telhado.
	Todos do mesmo tamanho na tela. Só aparecem os lugares a até Config.Marcadores.longeMax studs (a cidade toda
	ao mesmo tempo poluía a tela); o lugar marcado no GPS aparece de qualquer distância. Somem quando você chega perto.
	O nome do lugar fica escrito do lado direito do ícone (pedido do Felipe).
	Só no cliente (cada jogador desenha os seus).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Mapa = require(script.Parent.Mapa)

local player = Players.LocalPlayer
local Marcadores = {}
local K = Config.Marcadores

-- altura do topo do prédio do lugar (para o ícone ficar acima do telhado)
local function topo(lugar): number
	local obj = workspace:FindFirstChild(lugar.alvo)
	if obj and obj:IsA("Model") then
		local cf, tam = obj:GetBoundingBox()
		return cf.Y + tam.Y / 2
	elseif obj and obj:IsA("BasePart") then
		return obj.Position.Y + obj.Size.Y / 2
	end
	return 20
end

local function criar(lugar, nomeIcone: string)
	local i = K.icones[nomeIcone]
	if not i then
		return nil
	end
	local ancora = Instance.new("Part")
	ancora.Name = "Marcador_" .. lugar.id
	ancora.Anchored = true
	ancora.CanCollide = false
	ancora.CanQuery = false
	ancora.CanTouch = false
	ancora.Transparency = 1
	ancora.Size = Vector3.one
	local pos = Mapa.posicaoLugar(lugar)
	ancora.Position = Vector3.new(pos.X, topo(lugar) + K.acima, pos.Y)
	ancora.Parent = workspace.CurrentCamera

	-- o BillboardGui é simétrico (espaço do nome dos dois lados) para o ícone continuar no meio, em cima do lugar
	local bb = Instance.new("BillboardGui")
	bb.Name = "Marcador_" .. lugar.id
	bb.Size = UDim2.fromOffset(K.tamanho + 2 * (K.larguraNome + 6), K.tamanho)
	bb.LightInfluence = 0
	bb.MaxDistance = K.longeMax
	bb.Adornee = ancora
	bb.ResetOnSpawn = false
	bb.Parent = player:WaitForChild("PlayerGui")

	local circulo = Instance.new("Frame")
	circulo.AnchorPoint = Vector2.new(0.5, 0)
	circulo.Position = UDim2.fromScale(0.5, 0)
	circulo.Size = UDim2.fromOffset(K.tamanho, K.tamanho)
	circulo.BackgroundColor3 = lugar.cor
	circulo.BackgroundTransparency = 0.45 + K.transparencia * 0.4
	circulo.Parent = bb
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = circulo
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.new(1, 1, 1)
	borda.Transparency = 0.35 + K.transparencia * 0.5
	borda.Thickness = 2
	borda.Parent = circulo

	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(0.68, 0.68)
	img.Position = UDim2.fromScale(0.16, 0.16)
	img.Image = K.folha
	img.ImageRectSize = Vector2.new(K.celula, K.celula)
	img.ImageRectOffset = Vector2.new((i % K.colunas) * K.celula, (i // K.colunas) * K.celula)
	img.ImageTransparency = K.transparencia
	img.Parent = circulo
	if nomeIcone == "banco" then
		-- "$" na bolsa de dinheiro
		local cifrao = Instance.new("TextLabel")
		cifrao.BackgroundTransparency = 1
		cifrao.Size = UDim2.fromScale(0.4, 0.4)
		cifrao.Position = UDim2.fromScale(0.3, 0.42)
		cifrao.Text = "$"
		cifrao.Font = Enum.Font.GothamBlack
		cifrao.TextScaled = true
		cifrao.TextColor3 = lugar.cor
		cifrao.TextTransparency = K.transparencia
		cifrao.Parent = circulo
	end

	-- nome do lugar ao lado do ícone, numa "pílula" escura meio transparente
	local pilula = Instance.new("Frame")
	pilula.AnchorPoint = Vector2.new(0, 0.5)
	pilula.Position = UDim2.new(0.5, K.tamanho / 2 + 4, 0.5, 0)
	pilula.AutomaticSize = Enum.AutomaticSize.X
	pilula.Size = UDim2.fromOffset(0, K.tamanhoNome + 8)
	pilula.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
	pilula.BackgroundTransparency = 0.55 + K.transparencia * 0.3
	pilula.Parent = bb
	local cantoP = Instance.new("UICorner")
	cantoP.CornerRadius = UDim.new(1, 0)
	cantoP.Parent = pilula
	local espaco = Instance.new("UIPadding")
	espaco.PaddingLeft = UDim.new(0, 8)
	espaco.PaddingRight = UDim.new(0, 8)
	espaco.Parent = pilula
	local nome = Instance.new("TextLabel")
	nome.BackgroundTransparency = 1
	nome.AutomaticSize = Enum.AutomaticSize.X
	nome.Size = UDim2.fromScale(0, 1)
	nome.Font = Enum.Font.GothamBold
	nome.TextSize = K.tamanhoNome
	nome.TextColor3 = Color3.new(1, 1, 1)
	nome.TextTransparency = K.transparencia * 0.6
	nome.TextStrokeTransparency = 0.6
	nome.Text = lugar.nome
	nome.Parent = pilula
	local barra = Instance.new("Frame") -- risquinho na cor do lugar
	barra.Size = UDim2.new(0, 3, 0.6, 0)
	barra.AnchorPoint = Vector2.new(0, 0.5)
	barra.Position = UDim2.new(0, -5, 0.5, 0)
	barra.BackgroundColor3 = lugar.cor
	barra.BorderSizePixel = 0
	barra.Parent = pilula
	return { bb = bb, ancora = ancora, lugar = lugar, base = img }
end

function Marcadores.iniciar()
	task.wait(3) -- dá tempo do servidor montar a concessionária e o pesqueiro
	local lista = {}
	for _, lugar in Config.Mapa.lugares do
		local nome = K.porLugar[lugar.id]
		if nome then
			local m = criar(lugar, nome)
			if m then
				table.insert(lista, m)
			end
		end
	end
	-- some quando chega perto; balança devagar para chamar atenção
	RunService.RenderStepped:Connect(function()
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local t = os.clock()
		for _, m in lista do
			local perto = raiz ~= nil and (Vector2.new(raiz.Position.X, raiz.Position.Z) - Vector2.new(m.ancora.Position.X, m.ancora.Position.Z)).Magnitude < K.pertoSome
			m.bb.Enabled = raiz ~= nil and not perto
			-- só os lugares perto aparecem; o marcado no GPS aparece de qualquer distância
			local noGps = Mapa.destino ~= nil and Mapa.destino.id == m.lugar.id
			m.bb.MaxDistance = if noGps then math.huge else K.longeMax
			m.bb.StudsOffsetWorldSpace = Vector3.new(0, math.sin(t * 1.5 + m.ancora.Position.X) * 0.8, 0)
		end
	end)
end

return Marcadores
