--[[
	ARMAS (cliente)
	- A bala vai exatamente no centro da mira (a câmera estilo FPS).
	- Fuzil e submetralhadora têm RECUO: cada tiro sobe a mira um pouco (valores no Config).
	  Quando para de atirar, a mira volta sozinha.
	- Desenha o rastro da bala na hora para o tiro parecer instantâneo.
	- R recarrega (no celular aparece um botão).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local ArmasCliente = {}

local remotes
local ferramentaAtual: Tool? = nil
local atirando = false
local ultimoTiro = 0
local preparadas = setmetatable({}, { __mode = "k" })

local function pontoCano(tool: Tool): Vector3
	local handle = tool:FindFirstChild("Handle")
	local cano = handle and handle:FindFirstChild("Cano", true)
	if cano and cano:IsA("Attachment") then
		return cano.WorldPosition
	end
	return handle and handle.Position or Vector3.zero
end

local function efeitoBase(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	return p
end

local function desenharRastro(origem: Vector3, fim: Vector3, cor: Color3?)
	local dist = (fim - origem).Magnitude
	if dist < 0.2 then
		return
	end
	local p = efeitoBase()
	p.Color = cor or Color3.fromRGB(255, 225, 130)
	p.Size = Vector3.new(0.08, 0.08, dist)
	p.CFrame = CFrame.lookAt(origem, fim) * CFrame.new(0, 0, -dist / 2)
	p.Parent = workspace.CurrentCamera
	Debris:AddItem(p, 0.06)
end

local function desenharImpacto(pos: Vector3)
	local p = efeitoBase()
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.Color = Color3.fromRGB(255, 200, 90)
	p.Position = pos
	p.Parent = workspace.CurrentCamera
	Debris:AddItem(p, 0.08)
end

local function direcoesComEspalhamento(origem: Vector3, alvo: Vector3, info)
	local base = CFrame.lookAt(origem, alvo)
	local lista = {}
	for i = 1, info.projeteis do
		local giro = math.random() * math.pi * 2
		local angulo = math.rad(math.random() * info.espalhamento)
		lista[i] = (base * CFrame.Angles(0, 0, giro) * CFrame.Angles(angulo, 0, 0)).LookVector
	end
	return lista
end

function ArmasCliente.recarregar()
	local tool = ferramentaAtual
	if not tool then
		return
	end
	local info = Config.Armas[tool:GetAttribute("Arma")]
	if not info or tool:GetAttribute("Recarregando") then
		return
	end
	if (tool:GetAttribute("Municao") or 0) >= info.pente then
		return
	end
	remotes.Recarregar:FireServer(tool)
end

-- RECUO -------------------------------------------------------------------
local RunService = game:GetService("RunService")
local recuoVertical = 0 -- radianos acumulados (mira para cima)
local recuoHorizontal = 0 -- radianos acumulados (para os lados)
local ultimoTiroRecuo = 0
local tirosSeguidos = 0

local function aplicarRecuo(info)
	local r = info.recuo
	if not r then
		return
	end
	-- tiros seguidos (sem soltar por mais de 0,3 s) chutam cada vez mais
	if os.clock() - ultimoTiroRecuo > 0.3 then
		tirosSeguidos = 0
	end
	tirosSeguidos += 1
	local crescimento = math.min(1 + (tirosSeguidos - 1) * (r.crescimento or 0), r.crescimentoMax or 1)
	local fator = crescimento * (if player:GetAttribute("Agachado") then Config.Movimento.recuoAgachado else 1)
	recuoVertical = math.min(recuoVertical + math.rad(r.vertical * fator), math.rad(r.maximo))
	recuoHorizontal += math.rad((math.random() * 2 - 1) * r.horizontal * fator)
	recuoHorizontal = math.clamp(recuoHorizontal, -math.rad(r.maximo) / 2, math.rad(r.maximo) / 2)
	ultimoTiroRecuo = os.clock()
end

-- ponto exato no centro da tela (onde está a mira)
local function pontoDaMira(personagem: Model, alcance: number): Vector3
	local camera = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personagem, camera }
	local origem = camera.CFrame.Position
	local direcao = camera.CFrame.LookVector * (alcance + 50)
	local r = workspace:Raycast(origem, direcao, params)
	return if r then r.Position else origem + direcao
end

local function disparar()
	local tool = ferramentaAtual
	if not tool then
		return
	end
	local info = Config.Armas[tool:GetAttribute("Arma")]
	local personagem = player.Character
	local cabeca = personagem and personagem:FindFirstChild("Head")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not info or not cabeca or not hum or hum.Health <= 0 then
		return
	end
	if tool:GetAttribute("Recarregando") then
		return
	end
	if (tool:GetAttribute("Municao") or 0) <= 0 then
		ArmasCliente.recarregar()
		return
	end
	local agora = os.clock()
	if agora - ultimoTiro < info.cadencia then
		return
	end
	ultimoTiro = agora

	local origem = cabeca.Position
	local alvo = pontoDaMira(personagem, info.alcance)
	if (alvo - origem).Magnitude < 2 then
		alvo = origem + cabeca.CFrame.LookVector * 50
	end
	local direcoes = direcoesComEspalhamento(origem, alvo, info)
	remotes.Disparar:FireServer(tool, origem, direcoes)
	aplicarRecuo(info)

	-- efeito local imediato
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personagem }
	local inicio = pontoCano(tool)
	for _, dir in direcoes do
		local r = workspace:Raycast(origem, dir * info.alcance, params)
		local fim = if r then r.Position else origem + dir * info.alcance
		desenharRastro(inicio, fim)
		if r then
			desenharImpacto(fim)
		end
	end
end

local function aoAtivar(tool: Tool)
	local info = Config.Armas[tool:GetAttribute("Arma")]
	if not info then
		return
	end
	atirando = true
	if info.automatica then
		task.spawn(function()
			while atirando and ferramentaAtual == tool do
				disparar()
				task.wait(0.03) -- disparar() já respeita a cadência
			end
		end)
	else
		disparar()
	end
end

local function preparar(tool: Instance)
	if not tool:IsA("Tool") or preparadas[tool] then
		return
	end
	preparadas[tool] = true

	if tool:GetAttribute("Arma") then
		tool.Equipped:Connect(function()
			ferramentaAtual = tool
		end)
		tool.Unequipped:Connect(function()
			if ferramentaAtual == tool then
				ferramentaAtual = nil
			end
			atirando = false
		end)
		tool.Activated:Connect(function()
			aoAtivar(tool)
		end)
		tool.Deactivated:Connect(function()
			atirando = false
		end)
	elseif tool:GetAttribute("Algemas") then
		tool.Activated:Connect(function()
			remotes.Prender:FireServer(mouse.Target)
		end)
	end
end

local function observar(container: Instance)
	for _, c in container:GetChildren() do
		preparar(c)
	end
	container.ChildAdded:Connect(preparar)
end

function ArmasCliente.iniciar(gui: ScreenGui)
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	mouse.TargetFilter = workspace.CurrentCamera -- ignora os efeitos

	-- RECUO: a cada quadro, gira a câmera só pela DIFERENÇA desde o último quadro.
	-- Assim a mira sobe a cada tiro e volta sozinha, sem ficar subindo sem parar.
	local Camera = require(script.Parent.Camera)
	local aplicadoV, aplicadoH = 0, 0
	RunService:BindToRenderStep("Recuo", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local tool = ferramentaAtual
		local info = tool and Config.Armas[tool:GetAttribute("Arma")]
		local volta = if info and info.recuo then math.rad(info.recuo.recuperacao) else math.rad(20)
		if os.clock() - ultimoTiroRecuo > 0.12 then
			local passo = volta * dt
			recuoVertical = math.max(0, recuoVertical - passo)
			if recuoHorizontal > 0 then
				recuoHorizontal = math.max(0, recuoHorizontal - passo)
			else
				recuoHorizontal = math.min(0, recuoHorizontal + passo)
			end
		end
		Camera.girar(recuoVertical - aplicadoV, recuoHorizontal - aplicadoH)
		aplicadoV, aplicadoH = recuoVertical, recuoHorizontal
	end)

	local function aoPersonagem(personagem: Model)
		recuoVertical, recuoHorizontal = 0, 0
		observar(player:WaitForChild("Backpack"))
		observar(personagem)
	end
	player.CharacterAdded:Connect(aoPersonagem)
	if player.Character then
		aoPersonagem(player.Character)
	end

	UserInputService.InputBegan:Connect(function(input, processado)
		if not processado and input.KeyCode == Enum.KeyCode.R then
			ArmasCliente.recarregar()
		end
	end)

	-- botão de recarregar (aparece no celular/tablet)
	local botao = UI.botao({
		Size = UDim2.fromOffset(70, 70), Position = UDim2.new(1, -90, 1, -170),
		BackgroundColor3 = Color3.fromRGB(60, 60, 72), Text = "🔄", Visible = false, Parent = gui,
	})
	botao.MouseButton1Click:Connect(ArmasCliente.recarregar)
	task.spawn(function()
		while true do
			botao.Visible = UserInputService.TouchEnabled and ferramentaAtual ~= nil
			task.wait(0.2)
		end
	end)

	-- rastros dos tiros dos outros jogadores
	remotes:WaitForChild("EfeitoTiro").OnClientEvent:Connect(function(tool, acertos)
		if typeof(tool) ~= "Instance" or not tool.Parent or typeof(acertos) ~= "table" then
			return
		end
		local inicio = pontoCano(tool)
		for _, fim in pairs(acertos) do
			desenharRastro(inicio, fim, Color3.fromRGB(255, 190, 90))
		end
	end)
end

return ArmasCliente
