-- Destaca o objetivo do trabalho (carro a abastecer, mesa a servir) e só mostra o "E" nele
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))

local player = Players.LocalPlayer
local TrabalhoCliente = {}

function TrabalhoCliente.iniciar()
	local destaque = Instance.new("Highlight")
	destaque.FillColor = Color3.fromRGB(255, 205, 70)
	destaque.FillTransparency = 0.6
	destaque.OutlineColor = Color3.fromRGB(255, 240, 160)
	destaque.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	destaque.Enabled = false
	destaque.Parent = workspace.CurrentCamera

	local seta = Instance.new("BillboardGui")
	seta.Size = UDim2.fromOffset(60, 60)
	seta.StudsOffset = Vector3.new(0, 4, 0)
	seta.AlwaysOnTop = true
	seta.Enabled = false
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = "⬇"
	texto.TextScaled = true
	texto.TextColor3 = Color3.fromRGB(255, 205, 70)
	texto.TextStrokeTransparency = 0.2
	texto.Parent = seta
	seta.Parent = player:WaitForChild("PlayerGui")

	local function atualizar()
		local objetivo = player:GetAttribute("Objetivo")
		local alvo = objetivo and workspace:FindFirstChild(objetivo, true)
		destaque.Adornee = alvo
		destaque.Enabled = alvo ~= nil
		seta.Adornee = alvo
		seta.Enabled = alvo ~= nil
		-- prompts "só do objetivo": aparecem apenas na peça certa
		for _, d in workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") and d:GetAttribute("SoObjetivo") then
				d.Enabled = d.Parent ~= nil and d.Parent.Name == objetivo
			end
		end
	end

	-- quanto maior o nível no trabalho, menos tempo segurando E
	local function ajustarTempos()
		for _, d in workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") and d:GetAttribute("Trabalho") then
				local nivel = player:GetAttribute("Nivel_" .. d:GetAttribute("Trabalho")) or 1
				d.HoldDuration = (d:GetAttribute("TempoBase") or d.HoldDuration) * Niveis.fatorTempo(nivel)
			end
		end
	end
	player.AttributeChanged:Connect(function(nome)
		if nome:sub(1, 6) == "Nivel_" then
			ajustarTempos()
		end
	end)
	task.delay(3, ajustarTempos)

	player:GetAttributeChangedSignal("Objetivo"):Connect(atualizar)
	-- os prompts são criados pelo servidor logo no início; confere de novo depois de carregar
	task.delay(3, atualizar)
	atualizar()
end

return TrabalhoCliente
