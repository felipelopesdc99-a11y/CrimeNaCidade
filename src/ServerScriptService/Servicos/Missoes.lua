--[[
	MISSÕES (cadeia em ordem, definida em Config.Missoes)
	- registrar(player, tipo, quantidade): as atividades chamam isto.
	- Publica no jogador: MissaoIndice (qual missão) e MissaoProgresso. O celular mostra.
	- Ao completar: paga a recompensa (banco + XP) e passa para a próxima.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Eventos = require(ServerScriptService.Servicos.Eventos)

local Missoes = {}
local estado = {}

local function publicar(player: Player)
	local e = estado[player]
	if e then
		player:SetAttribute("MissaoIndice", e.indice)
		player:SetAttribute("MissaoProgresso", e.progresso)
	end
end

function Missoes.carregar(player: Player, salvo)
	local indice = salvo and typeof(salvo.indice) == "number" and math.floor(salvo.indice) or 1
	local progresso = salvo and typeof(salvo.progresso) == "number" and math.floor(salvo.progresso) or 0
	estado[player] = { indice = math.max(1, indice), progresso = math.max(0, progresso) }
	publicar(player)
end

function Missoes.registrar(player: Player, tipo: string, quantidade: number)
	Eventos.disparar(player, tipo, quantidade) -- o tutorial também conta
	local e = estado[player]
	local missao = e and Config.Missoes[e.indice]
	if not missao or missao.tipo ~= tipo or quantidade <= 0 then
		return
	end
	e.progresso = math.min(missao.meta, e.progresso + math.floor(quantidade))
	if e.progresso >= missao.meta then
		local dinheiro = Config.ganhoVip(player, missao.dinheiro) -- VIP ganha 50% a mais
		if dinheiro > 0 then
			Dados.addDinheiro(player, dinheiro)
			Ranking.ganho(player, dinheiro)
		end
		Personagem.ganhar(player, missao.xp)
		local premio = if dinheiro > 0 then ("+$%d no banco e +%d XP"):format(dinheiro, missao.xp) else ("+%d XP"):format(missao.xp)
		Remotes.notificar(player, ("📋 Missão completa: %s! %s"):format(missao.titulo, premio), Remotes.Cores.Verde)
		e.indice += 1
		e.progresso = 0
		local proxima = Config.Missoes[e.indice]
		if proxima then
			task.delay(2, function()
				if player.Parent then
					Remotes.notificar(player, "📱 Nova missão no celular: " .. proxima.titulo, Remotes.Cores.Amarelo)
				end
			end)
		end
	end
	publicar(player)
end

function Missoes.iniciar()
	Dados.registrar("Missoes", function(player)
		local e = estado[player]
		return e and { indice = e.indice, progresso = e.progresso } or nil
	end)
	Players.PlayerRemoving:Connect(function(p)
		task.defer(function()
			estado[p] = nil -- depois do salvamento
		end)
	end)
end

return Missoes
