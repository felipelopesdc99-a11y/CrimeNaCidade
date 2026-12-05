--[[
	UTILITÁRIOS no cliente (Sistemas/Utilitarios.lua no servidor, números em Config.Utilitarios)
	- Teclas: G granada · T molotov · H bandagem · B blindagem (apertar de novo cancela bandagem/blindagem).
	- Quadradinhos no canto de baixo à direita com a quantidade de cada um (só aparecem os que você tem);
	  clicar/tocar no quadradinho também usa (celular).
	- Barra "🩹 Usando bandagem..." no meio da tela enquanto o servidor marca UsandoUtil/UsandoAte.
	- Explosão (remote "Explosao"): a câmera treme e o seu boneco é empurrado se estiver perto.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local UtilitariosCliente = {}

local U = Config.Utilitarios

-- ponto para onde a mira aponta (mesma regra do tiro: centro da tela, ou o cursor se o mouse está solto)
local function pontoDaMira(personagem: Model): Vector3
	local camera = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personagem, camera }
	local origem, direcao = camera.CFrame.Position, camera.CFrame.LookVector * 300
	if UserInputService.MouseBehavior == Enum.MouseBehavior.Default and UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation()
		local raio = camera:ViewportPointToRay(m.X, m.Y)
		origem, direcao = raio.Origin, raio.Direction * 300
	end
	local r = workspace:Raycast(origem, direcao, params)
	return if r then r.Position else origem + direcao
end

function UtilitariosCliente.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Utilitario")

	-- QUADRADINHOS ---------------------------------------------------------------------------
	local barra = UI.novo("Frame", {
		Name = "BarraUtilitarios", Size = UDim2.fromOffset(0, 62), Position = UDim2.new(1, -16, 1, -18),
		AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Parent = gui,
	})
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right, Parent = barra,
	})
	local slots = {}
	local usar -- declarada abaixo
	for i, id in U.ordem do
		local info = Config.Itens[id]
		local b = UI.novo("TextButton", {
			Name = id, Size = UDim2.fromOffset(56, 62), BackgroundColor3 = Color3.fromRGB(18, 20, 30), BackgroundTransparency = 0.25,
			Text = "", AutoButtonColor = true, LayoutOrder = i, Visible = false, Parent = barra,
		})
		UI.cantos(b, 10)
		UI.novo("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.82, Thickness = 1, Parent = b })
		UI.novo("TextLabel", {
			Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1, Text = info.emoji,
			TextSize = 26, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), Parent = b,
		})
		-- tecla
		local selo = UI.novo("TextLabel", {
			Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(255, 205, 70),
			Text = U.teclas[id], TextSize = 12, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(20, 20, 20), Parent = b,
		})
		UI.cantos(selo, 5)
		local qtd = UI.novo("TextLabel", {
			Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 42), BackgroundTransparency = 1, Text = "x0",
			TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(230, 230, 240), Parent = b,
		})
		b.MouseButton1Click:Connect(function()
			usar(id)
		end)
		slots[id] = { botao = b, qtd = qtd }
	end

	local quantidades = {}
	local function atualizar(dados)
		local itens = dados and dados.itens or {}
		for id, s in slots do
			local n = itens[id] or 0
			quantidades[id] = n
			s.qtd.Text = "x" .. n
			s.botao.Visible = n > 0
		end
	end
	remotes:WaitForChild("Inventario").OnClientEvent:Connect(atualizar)
	task.defer(function()
		-- o inventário pode ter chegado antes deste módulo ligar
		for _ = 1, 20 do
			if InventarioUI.dados then
				atualizar(InventarioUI.dados)
				return
			end
			task.wait(0.5)
		end
	end)

	-- USAR -----------------------------------------------------------------------------------
	local ultimoLance = 0
	usar = function(id: string)
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local cabeca = personagem and personagem:FindFirstChild("Head")
		if not hum or hum.Health <= 0 or not cabeca or hum.SeatPart then
			return
		end
		if (quantidades[id] or 0) < 1 then
			return
		end
		if id == "Bandagem" or id == "Blindagem" then
			if player:GetAttribute("UsandoUtil") == id then
				remote:FireServer("cancelar") -- apertou de novo: para
			elseif not player:GetAttribute("UsandoUtil") then
				remote:FireServer("usar", id)
			end
			return
		end
		if os.clock() - ultimoLance < U.espera then
			return
		end
		ultimoLance = os.clock()
		local alvo = pontoDaMira(personagem)
		local dir = alvo - cabeca.Position
		if dir.Magnitude < 1 then
			dir = workspace.CurrentCamera.CFrame.LookVector
		end
		remote:FireServer("usar", id, dir.Unit)
	end

	local TECLA = {}
	for id, k in U.teclas do
		TECLA[Enum.KeyCode[k]] = id
	end
	UserInputService.InputBegan:Connect(function(input, processado)
		local id = TECLA[input.KeyCode]
		if processado or not id or player:GetAttribute("UIAberta") or player:GetAttribute("Fotografando") then
			return
		end
		usar(id)
	end)

	-- BARRA DE "USANDO" ----------------------------------------------------------------------
	local caixa = UI.painel({
		Name = "UsandoUtil", Size = UDim2.fromOffset(320, 44), Position = UDim2.new(0.5, 0, 0.7, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Parent = gui,
	})
	local rotulo = UI.texto({
		Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 4), Text = "", TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamBold, Parent = caixa,
	})
	local fundo = UI.novo("Frame", {
		Size = UDim2.new(1, -16, 0, 8), Position = UDim2.fromOffset(8, 29), BackgroundColor3 = Color3.fromRGB(40, 42, 55),
		BorderSizePixel = 0, Parent = caixa,
	})
	UI.cantos(fundo, 4)
	local enche = UI.novo("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 230, 120), BorderSizePixel = 0, Parent = fundo,
	})
	UI.cantos(enche, 4)
	RunService.RenderStepped:Connect(function()
		local id = player:GetAttribute("UsandoUtil")
		local ate = player:GetAttribute("UsandoAte")
		if not id or not ate or not U[id] then
			caixa.Visible = false
			return
		end
		caixa.Visible = true
		local info = Config.Itens[id]
		local falta = math.max(0, ate - workspace:GetServerTimeNow())
		rotulo.Text = ("%s Usando %s...  [%s] cancela"):format(info.emoji, string.lower(info.nome), U.teclas[id])
		enche.Size = UDim2.fromScale(1 - falta / U[id].tempo, 1)
		enche.BackgroundColor3 = if id == "Blindagem" then Color3.fromRGB(100, 170, 255) else Color3.fromRGB(110, 230, 120)
	end)

	-- EXPLOSÃO: tremor e empurrão --------------------------------------------------------------
	local tremorFim, tremorForca = 0, 0
	remotes:WaitForChild("Explosao").OnClientEvent:Connect(function(pos: Vector3, raio: number, alcanceTremor: number)
		local camera = workspace.CurrentCamera
		local d = (camera.CFrame.Position - pos).Magnitude
		if d < alcanceTremor then
			tremorForca = math.max(tremorForca, (1 - d / alcanceTremor) ^ 2 * 1.6)
			tremorFim = os.clock() + 0.7
		end
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if raiz then
			local v = raiz.Position - pos
			if v.Magnitude < raio then
				local f = 1 - v.Magnitude / raio
				local lado = Vector3.new(v.X, 0, v.Z)
				lado = if lado.Magnitude > 0.1 then lado.Unit else Vector3.zero
				raiz.AssemblyLinearVelocity += lado * 55 * f + Vector3.new(0, 28 * f, 0)
			end
		end
	end)
	RunService:BindToRenderStep("TremorExplosao", Enum.RenderPriority.Camera.Value + 20, function()
		local resta = tremorFim - os.clock()
		if resta <= 0 then
			tremorForca = 0
			return
		end
		local f = tremorForca * (resta / 0.7)
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(
			math.rad((math.random() - 0.5) * 2 * f),
			math.rad((math.random() - 0.5) * 2 * f),
			math.rad((math.random() - 0.5) * 1.5 * f)
		)
	end)
end

return UtilitariosCliente
