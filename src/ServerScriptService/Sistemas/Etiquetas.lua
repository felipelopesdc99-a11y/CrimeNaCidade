--[[
	ETIQUETA ACIMA DA CABEÇA: "[Facção] 05 | Nick"
	- Facção (se tiver) + nível do personagem com 2 dígitos + nome de exibição.
	- Vermelho = bandido, azul = policial (Config.CorEtiqueta).
	- Substitui o nome padrão do Roblox e se atualiza ao subir de nível ou trocar de lado.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Estado = require(ServerScriptService.Servicos.Estado)

local Etiquetas = {}

local function atualizar(player: Player)
	local personagem = player.Character
	local cabeca = personagem and personagem:FindFirstChild("Head")
	local etiqueta = cabeca and cabeca:FindFirstChild("Etiqueta")
	if not etiqueta then
		return
	end
	local texto = etiqueta:FindFirstChild("Texto") :: TextLabel
	local nivel = player:GetAttribute("NivelPersonagem") or 1
	local faccao = player:GetAttribute("Faccao") or ""
	texto.Text = (if faccao ~= "" then ("[%s] "):format(faccao) else "") .. ("%02d | %s"):format(nivel, player.DisplayName)
	texto.TextColor3 = Config.CorEtiqueta[Estado.time(player) or "Ladroes"] or Color3.new(1, 1, 1)
end

local function criar(player: Player, personagem: Model, cabecaNova: BasePart?)
	local hum = personagem:WaitForChild("Humanoid") :: Humanoid
	local cabeca = cabecaNova or personagem:WaitForChild("Head") :: BasePart
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- esconde o nome padrão do Roblox
	if cabeca:FindFirstChild("Etiqueta") then
		atualizar(player)
		return
	end

	local etiqueta = Instance.new("BillboardGui")
	etiqueta.Name = "Etiqueta"
	etiqueta.Size = UDim2.fromOffset(220, 30)
	etiqueta.StudsOffset = Vector3.new(0, 2.3, 0)
	etiqueta.MaxDistance = 120
	etiqueta.LightInfluence = 0
	etiqueta.Adornee = cabeca
	local texto = Instance.new("TextLabel")
	texto.Name = "Texto"
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBlack
	texto.TextScaled = true
	texto.TextStrokeTransparency = 0.2
	texto.TextStrokeColor3 = Color3.new(0, 0, 0)
	texto.Parent = etiqueta
	etiqueta.Parent = cabeca
	atualizar(player)
end

local function aoEntrar(player: Player)
	local function preparar(personagem: Model)
		criar(player, personagem)
		-- o Roblox troca a cabeça quando termina de carregar o avatar: a etiqueta sumia junto
		personagem.ChildAdded:Connect(function(filho)
			if filho.Name == "Head" and filho:IsA("BasePart") and player.Character == personagem then
				criar(player, personagem, filho)
			end
		end)
	end
	player.CharacterAdded:Connect(preparar)
	player.CharacterAppearanceLoaded:Connect(function(personagem)
		criar(player, personagem)
	end)
	if player.Character then
		task.spawn(preparar, player.Character)
	end
	player:GetAttributeChangedSignal("NivelPersonagem"):Connect(function()
		atualizar(player)
	end)
	player:GetAttributeChangedSignal("Faccao"):Connect(function()
		atualizar(player)
	end)
	player:GetPropertyChangedSignal("Team"):Connect(function()
		atualizar(player)
	end)
	player:GetPropertyChangedSignal("DisplayName"):Connect(function()
		atualizar(player)
	end)
end

function Etiquetas.iniciar()
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		aoEntrar(p)
	end
end

return Etiquetas
