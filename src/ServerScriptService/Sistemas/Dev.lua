--[[
	MENU DE DEV (só para os UserIds de Config.Dev.ids e, por padrão, só no Studio).
	O servidor confere TODA ação: quem não está na lista não consegue nada, mesmo mexendo no cliente.
	Ações: dinheiro, dinheiro infinito, bolsa cheia, todas as armas + munição, itens, todos os veículos,
	nível (+10 / máximo / voltar ao 1), curar.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)

local Dev = {}
local infinito = {} -- [Player] = true

local function autorizado(player: Player): boolean
	local naLista = table.find(Config.Dev.ids, player.UserId) ~= nil
	return naLista and (RunService:IsStudio() or Config.Dev.foraDoStudio == true)
end

local function xpParaNivel(n: number): number
	local total = 0
	for i = 1, n - 1 do
		total += Niveis.xpPersonagemParaSubir(i)
	end
	return total
end

local function irParaNivel(player: Player, n: number): string
	n = math.clamp(n, 1, Config.Personagem.maxNivel)
	Personagem.definirXP(player, xpParaNivel(n))
	return "Nível " .. n
end

local ACOES = {
	dinheiro = function(p)
		Dados.addDinheiro(p, 1000000)
		return "+$1.000.000 no banco"
	end,
	infinito = function(p)
		infinito[p] = if infinito[p] then nil else true
		p:SetAttribute("DevInfinito", infinito[p] == true)
		return if infinito[p] then "Dinheiro infinito LIGADO" else "Dinheiro infinito desligado"
	end,
	sujo = function(p)
		local limite = Personagem.maxBolsa(p)
		Estado.setBolsa(p, if limite == math.huge then Estado.getBolsa(p) + 50000 else limite)
		return if limite == math.huge then "+$50.000 sujos na bolsa" else "Bolsa cheia de dinheiro sujo"
	end,
	armas = function(p)
		for nome in Config.Armas do
			if Inventario.adicionarArma(p, nome) then
				Armas.darArma(p, nome)
			end
		end
		for id, info in Config.Itens do
			if info.tipo == "municao" then
				Inventario.adicionar(p, id, 300)
			end
		end
		return "Todas as armas + 300 balas de cada"
	end,
	itens = function(p)
		for id, info in Config.Itens do
			if info.tipo ~= "municao" then
				Inventario.adicionar(p, id, 5)
			end
		end
		return "5 de cada item (consumíveis e roubados)"
	end,
	veiculos = function(p)
		for id in Config.Veiculos do
			Veiculos.adicionar(p, id)
		end
		return "Todos os veículos na Garagem (celular)"
	end,
	nivelMais = function(p)
		return irParaNivel(p, (p:GetAttribute("NivelPersonagem") or 1) + 10)
	end,
	nivelMax = function(p)
		return irParaNivel(p, Config.Personagem.maxNivel)
	end,
	nivel1 = function(p)
		return irParaNivel(p, 1)
	end,
	curar = function(p)
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
		Remotes.Energia:FireClient(p) -- enche a energia
		return "Vida e energia cheias"
	end,
}

local function aoEntrar(player: Player)
	if autorizado(player) then
		player:SetAttribute("Dev", true)
	end
end

function Dev.iniciar()
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		aoEntrar(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		infinito[p] = nil
	end)

	Remotes.Dev.OnServerEvent:Connect(function(player, acao)
		if not autorizado(player) then
			return -- não é dev: ignora em silêncio
		end
		local f = typeof(acao) == "string" and ACOES[acao]
		if f then
			Remotes.notificar(player, "🛠 " .. f(player), Remotes.Cores.Azul)
		end
	end)

	-- dinheiro infinito: mantém o banco sempre cheio
	task.spawn(function()
		while true do
			task.wait(1)
			for p in infinito do
				if p.Parent and Dados.getDinheiro(p) < 1000000 then
					Dados.addDinheiro(p, 10000000 - Dados.getDinheiro(p))
				end
			end
		end
	end)
end

return Dev
