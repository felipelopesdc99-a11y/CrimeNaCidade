-- Recebe "agachar" e "rolar" dos jogadores, avisa todo mundo (atributo no personagem)
-- e aplica a pose também no servidor, para o tiro acertar o corpo agachado de verdade.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Poses = require(ReplicatedStorage.Poses)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local ultimaRolagem = {}

Remotes.Agachar.OnServerEvent:Connect(function(player, valor)
	local personagem = player.Character
	if personagem and typeof(valor) == "boolean" then
		personagem:SetAttribute("Agachado", valor)
	end
end)

Remotes.Rolar.OnServerEvent:Connect(function(player)
	local personagem = player.Character
	if not personagem then
		return
	end
	local agora = workspace:GetServerTimeNow()
	local M = Config.Movimento
	if ultimaRolagem[player] and agora - ultimaRolagem[player] < (M.rolagemDuracao + M.rolagemEspera) * 0.8 then
		return
	end
	ultimaRolagem[player] = agora
	personagem:SetAttribute("Agachado", false)
	personagem:SetAttribute("RolagemInicio", agora)
end)

Players.PlayerRemoving:Connect(function(p)
	ultimaRolagem[p] = nil
end)

RunService.PreSimulation:Connect(function() -- depois do Animator: a pose não é apagada
	local agora = workspace:GetServerTimeNow()
	for _, p in Players:GetPlayers() do
		if p.Character then
			Poses.aplicar(p.Character, agora)
		end
	end
end)
