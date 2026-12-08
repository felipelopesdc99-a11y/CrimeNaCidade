--[[
	ETIQUETA ACIMA DA CABEÇA: "[Facção] 05 | Nick"
	- Facção (se tiver) + nível do personagem com 2 dígitos + nome de exibição.
	- Vermelho = bandido, azul = policial (Config.CorEtiqueta).
	- Substitui o nome padrão do Roblox e se atualiza ao subir de nível ou trocar de lado.
	- PROCURADO (Recompensas.lua): linha de cima "⭐⭐ PROCURADO · $2700", vista de mais longe.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Estado = require(ServerScriptService.Servicos.Estado)
local NomeJogador = require(ReplicatedStorage.NomeJogador)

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
	local vip = player:GetAttribute("PassVIP") == true -- passe VIP da loja de Robux (LojaRobux.lua)
	local rei = player:GetAttribute("ReiDaCidade") == true -- facção em 1º no ranking 👑 Reis da Cidade (Ranking.lua)
	texto.Text = (if rei then "👑 " else "") .. (if vip then "💎 " else "") .. (if faccao ~= "" then ("[%s] "):format(faccao) else "") .. ("%02d | %s"):format(nivel, NomeJogador.de(player))
	texto.TextColor3 = if vip then Color3.fromRGB(255, 210, 70) else (Config.CorEtiqueta[Estado.time(player) or "Ladroes"] or Color3.new(1, 1, 1))
	local procurado = etiqueta:FindFirstChild("Procurado") :: TextLabel?
	local estrelas = player:GetAttribute("Estrelas") or 0
	if procurado then
		procurado.Visible = estrelas > 0
		procurado.Text = ("%s PROCURADO · $%d"):format(string.rep("⭐", estrelas), player:GetAttribute("Recompensa") or 0)
	end
	etiqueta.MaxDistance = if estrelas > 0 then 300 else 120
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
	etiqueta.Size = UDim2.fromOffset(220, 54)
	etiqueta.StudsOffset = Vector3.new(0, 2.8, 0)
	etiqueta.MaxDistance = 120
	etiqueta.LightInfluence = 0
	etiqueta.Adornee = cabeca
	local texto = Instance.new("TextLabel")
	texto.Name = "Texto"
	texto.Size = UDim2.fromScale(1, 0.56)
	texto.Position = UDim2.fromScale(0, 0.44)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBlack
	texto.TextScaled = true
	texto.TextStrokeTransparency = 0.2
	texto.TextStrokeColor3 = Color3.new(0, 0, 0)
	texto.Parent = etiqueta
	local procurado = Instance.new("TextLabel")
	procurado.Name = "Procurado"
	procurado.Size = UDim2.fromScale(1, 0.42)
	procurado.BackgroundTransparency = 1
	procurado.Font = Enum.Font.GothamBlack
	procurado.TextScaled = true
	procurado.TextColor3 = Color3.fromRGB(255, 200, 60)
	procurado.TextStrokeTransparency = 0.1
	procurado.TextStrokeColor3 = Color3.fromRGB(90, 0, 0)
	procurado.Visible = false
	procurado.Parent = etiqueta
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
	player:GetAttributeChangedSignal("Recompensa"):Connect(function()
		atualizar(player)
	end)
	player:GetAttributeChangedSignal("Estrelas"):Connect(function()
		atualizar(player)
	end)
	player:GetAttributeChangedSignal("ReiDaCidade"):Connect(function()
		atualizar(player)
	end)
	player:GetAttributeChangedSignal("PassVIP"):Connect(function()
		atualizar(player)
	end)
	player:GetPropertyChangedSignal("Team"):Connect(function()
		atualizar(player)
	end)
	player:GetAttributeChangedSignal("NomeRP"):Connect(function()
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
