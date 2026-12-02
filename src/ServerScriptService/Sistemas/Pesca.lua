--[[
	PESCA (trabalho honesto, Config.Trabalhos.Pesca) — no pesqueiro (Sistemas/Pesqueiro.lua monta o lugar).
	- Segure E num ponto de pesca do deck: joga a linha. Depois de alguns segundos o peixe morde
	  (mais rápido quanto maior o nível de 🎣 Pescador). Se andar para longe, a linha solta.
	- O peixe vai para a mochila (Config.Itens, tipo "peixe"; cai no chão se morrer, como os outros itens).
	- Peixaria (BalcaoPeixaria, com o NPC Seu Bené): vende todos os peixes; o dinheiro vai LIMPO para o banco,
	  com o bônus de nível de Pescador.
	Chame depois de Pesqueiro.iniciar() e antes de NPCs.iniciar().
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local Pesca = {}
local pescando = {} -- [Player] = número do lance atual (cancela o anterior)

local function sortearPeixe(): string
	local r, soma = math.random(), 0
	for _, p in Config.Trabalhos.Pesca.peixes do
		soma += p.chance
		if r <= soma then
			return p.id
		end
	end
	return Config.Trabalhos.Pesca.peixes[1].id
end

local function raiz(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function lancar(player: Player, ponto: BasePart)
	local cfg = Config.Trabalhos.Pesca
	if pescando[player] then
		Remotes.notificar(player, "🎣 Sua linha já está na água. Espere o peixe morder.", Remotes.Cores.Amarelo)
		return
	end
	local lance = os.clock()
	pescando[player] = lance
	local nivel = Habilidades.nivel(player, "Pesca")
	local espera = (cfg.espera[1] + math.random() * (cfg.espera[2] - cfg.espera[1])) * Niveis.fatorTempo(nivel)
	player:SetAttribute("ObjetivoTexto", "🎣 Linha na água... espere o peixe morder")
	task.delay(espera, function()
		if pescando[player] ~= lance or not player.Parent then
			return
		end
		pescando[player] = nil
		player:SetAttribute("ObjetivoTexto", nil)
		local r = raiz(player)
		if not r or (r.Position - ponto.Position).Magnitude > cfg.distanciaMax then
			Remotes.notificar(player, "A linha soltou: você se afastou do ponto de pesca.", Remotes.Cores.Vermelho)
			return
		end
		local id = sortearPeixe()
		local info = Config.Itens[id]
		Inventario.adicionar(player, id, 1)
		Personagem.ganhar(player, math.max(1, Config.Personagem.xp.trabalho // 2))
		local novo = Habilidades.ganhar(player, "Pesca", Config.Habilidades.xpPorTarefa)
		Remotes.notificar(player, ("%s Pegou um %s! Vende na peixaria (vale ~$%d)"):format(info.emoji, info.nome, info.valor), Remotes.Cores.Verde)
		if novo then
			Remotes.notificar(player, ("⭐ 🎣 Pescador subiu para o nível %d! O peixe morde mais rápido e vale mais."):format(novo), Remotes.Cores.Amarelo)
		end
	end)
end

local function vender(player: Player)
	local nivel = Habilidades.nivel(player, "Pesca")
	local bonus = Niveis.bonusPagamento(nivel)
	local total, quantos = 0, 0
	for id, info in Config.Itens do
		if info.tipo == "peixe" then
			local n = Inventario.qtd(player, id)
			if n > 0 then
				local tirados = Inventario.tirar(player, id, n)
				total += math.floor(tirados * info.valor * bonus + 0.5)
				quantos += tirados
			end
		end
	end
	if quantos == 0 then
		Remotes.notificar(player, "🐟 Você não tem peixe. Pesque no deck do pesqueiro (segure E num ponto de pesca).", Remotes.Cores.Amarelo)
		return
	end
	Dados.addDinheiro(player, total)
	Ranking.ganho(player, total)
	Missoes.registrar(player, "trabalho", 1)
	Remotes.notificar(player, ("🐟 Vendeu %d peixe(s): +$%d no banco"):format(quantos, total), Remotes.Cores.Verde)
end

function Pesca.iniciar()
	local pesqueiro = workspace:FindFirstChild("Pesqueiro")
	if not pesqueiro then
		warn("[Pesca] Pesqueiro não encontrado (Pesqueiro.iniciar precisa rodar antes)")
		return
	end
	local cfg = Config.Trabalhos.Pesca
	for _, ponto in pesqueiro:GetDescendants() do
		if ponto:IsA("BasePart") and ponto.Name:match("^PontoPesca%d+$") then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Jogar a linha"
			prompt.ObjectText = "Ponto de pesca"
			prompt.HoldDuration = cfg.jogarLinha
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("Trabalho", "Pesca") -- o cliente encurta o segurar E pelo nível
			prompt:SetAttribute("TempoBase", cfg.jogarLinha)
			prompt.Parent = ponto
			prompt.Triggered:Connect(function(player)
				lancar(player, ponto)
			end)
		end
	end
	local balcao = pesqueiro:FindFirstChild("BalcaoPeixaria", true)
	if balcao then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Vender peixes"
		prompt.ObjectText = "Peixaria"
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = balcao
		prompt.Triggered:Connect(vender)
	end
	Players.PlayerRemoving:Connect(function(p)
		pescando[p] = nil
	end)
end

return Pesca
