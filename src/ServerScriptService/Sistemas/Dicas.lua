--[[
	DICAS PARA INICIANTES (Config.Dicas)
	- Guarda quando o jogador entrou pela 1ª vez, quantas vezes cada dica já apareceu e quais ele desligou
	  ("Não mostrar mais"). Salvo em Dados "Dicas".
	- Atributo "Dica_<nome>" = true enquanto a dica ainda pode aparecer (o cliente só mostra se estiver true).
	- RemoteEvent "Dica": ("vista", nome) conta uma vez · ("desligar", nome) nunca mais mostra.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local Dicas = {}
local estado = {} -- [Player] = { inicio = os.time(), vistas = {nome = n}, desligadas = {nome = true} }

local function atualizar(player: Player)
	local e = estado[player]
	if not e then
		return
	end
	for nome, cfg in Config.Dicas do
		local pode = not e.desligadas[nome]
			and (e.vistas[nome] or 0) < cfg.maxVezes
			and os.time() - e.inicio < cfg.primeiroDia
		player:SetAttribute("Dica_" .. nome, pode)
	end
end

function Dicas.carregar(player: Player, salvo)
	local e = { inicio = os.time(), vistas = {}, desligadas = {} }
	if typeof(salvo) == "table" then
		if typeof(salvo.inicio) == "number" then
			e.inicio = salvo.inicio
		end
		if typeof(salvo.vistas) == "table" then
			e.vistas = salvo.vistas
		end
		if typeof(salvo.desligadas) == "table" then
			e.desligadas = salvo.desligadas
		end
	end
	estado[player] = e
	atualizar(player)
end

function Dicas.iniciar()
	Dados.registrar("Dicas", function(player)
		return estado[player]
	end)
	Remotes.Dica.OnServerEvent:Connect(function(player, acao, nome)
		local e = estado[player]
		if not e or typeof(nome) ~= "string" or not Config.Dicas[nome] then
			return
		end
		if acao == "vista" then
			e.vistas[nome] = (e.vistas[nome] or 0) + 1
		elseif acao == "desligar" then
			e.desligadas[nome] = true
		end
		atualizar(player)
	end)
	-- o primeiro dia acaba mesmo com o jogador online
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				atualizar(p)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.delay(10, function() -- espera o salvamento ler
			estado[player] = nil
		end)
	end)
end

return Dicas
