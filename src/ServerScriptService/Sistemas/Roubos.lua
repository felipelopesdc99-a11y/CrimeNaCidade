--[[
	JOALHERIA E RECEPTADOR
	- Joalheria: quebre as vitrines segurando uma ARMA DE FOGO na mão.
	  Cada vitrine dá joias/relógios/colares (itens roubados, vão para o inventário).
	  O alarme avisa o servidor inteiro. As vitrines voltam depois de um tempo.
	- Receptador (van no canto nordeste, longe do esconderijo): compra os itens roubados e paga em DINHEIRO SUJO (precisa lavar).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Alertas = require(ServerScriptService.Servicos.Alertas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local Roubos = {}

-- sorteia a raridade pela chance e depois um item dessa raridade: { item, quantidade, raridade }
local function sortearPremio()
	local r = math.random()
	local soma = 0
	local faixa = Config.Joalheria.premios[1]
	for _, p in Config.Joalheria.premios do
		soma += p.chance
		if r <= soma then
			faixa = p
			break
		end
	end
	local escolhido = faixa.itens[math.random(1, #faixa.itens)]
	return { item = escolhido.item, quantidade = escolhido.quantidade, raridade = faixa.raridade }
end

local function iniciarVitrine(vitrine: BasePart)
	local transparenciaOriginal = vitrine.Transparency
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Quebrar vitrine"
	prompt.ObjectText = "Joalheria"
	prompt.HoldDuration = Config.Joalheria.tempoQuebrar
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = vitrine

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" or vitrine:GetAttribute("Quebrada") then
			return
		end
		if not Armas.armaNaMao(player) then
			Remotes.notificar(player, "🔫 Você precisa estar SEGURANDO uma arma de fogo para roubar a joalheria.", Remotes.Cores.Vermelho)
			return
		end

		vitrine:SetAttribute("Quebrada", true)
		vitrine.Transparency = 0.9
		prompt.Enabled = false
		Estado.encerrarProtecao(player)
		Estado.marcarProcurado(player)

		Personagem.ganhar(player, Config.Personagem.xp.vitrine)
		Missoes.registrar(player, "vitrine", 1)
		local premio = sortearPremio()
		Inventario.adicionar(player, premio.item, premio.quantidade)
		local info = Config.Itens[premio.item]
		local rar = Config.Raridades[premio.raridade] or Config.Raridades.comum
		Remotes.notificar(player, ("%s [%s] +%d %s (venda no receptador)"):format(info.emoji, string.upper(rar.nome), premio.quantidade, info.nome), rar.cor)

		-- o alarme avisa o SERVIDOR INTEIRO (faixa vermelha + marcador no mapa)
		Alertas.disparar("Joalheria", "JOALHERIA", "Alguém está quebrando as vitrines!", vitrine.Position)

		task.delay(Config.Joalheria.reposicao, function()
			vitrine:SetAttribute("Quebrada", false)
			vitrine.Transparency = transparenciaOriginal
			prompt.Enabled = true
		end)
	end)
end

local function iniciarReceptador(van: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vender itens roubados"
	prompt.ObjectText = "Receptador"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = van

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" then
			return
		end
		-- paga em DINHEIRO SUJO (vai para a bolsa, cai se morrer, precisa lavar)
		local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
		local total, sobrou = 0, false
		local ids = {}
		for id, info in Config.Itens do
			if info.tipo == "roubado" and Inventario.qtd(player, id) > 0 then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(a, b)
			return Config.Itens[a].valor > Config.Itens[b].valor
		end)
		for _, id in ids do
			local valor = Config.Itens[id].valor
			local cabe = math.min(Inventario.qtd(player, id), (espaco - total) // valor)
			if cabe > 0 then
				total += Inventario.tirar(player, id, cabe) * valor
			end
			if Inventario.qtd(player, id) > 0 then
				sobrou = true
			end
		end
		if #ids == 0 then
			Remotes.notificar(player, "O receptador só compra itens roubados (joias, relógios...).", Remotes.Cores.Amarelo)
			return
		end
		if total <= 0 then
			Remotes.notificar(player, "Sua bolsa está cheia de dinheiro sujo. Guarde ou lave antes de vender.", Remotes.Cores.Vermelho)
			return
		end
		Estado.setBolsa(player, Estado.getBolsa(player) + total)
		Ranking.ganho(player, total)
		Personagem.ganhar(player, (total // 100) * Config.Personagem.xp.vendaPor100)
		Missoes.registrar(player, "venda", 1)
		local aviso = ("💵 +$%d SUJOS na bolsa. Lave no lava-jato, lavanderia ou clube para ir ao banco."):format(total)
		if sobrou then
			aviso ..= " (Não coube tudo: alguns itens ficaram com você.)"
		end
		Remotes.notificar(player, aviso, Remotes.Cores.Amarelo)
	end)
end

function Roubos.iniciar()
	for i = 1, 6 do
		local v = workspace:FindFirstChild("Vitrine" .. i, true)
		if v and v:IsA("BasePart") then
			iniciarVitrine(v)
		end
	end
	local van = workspace:FindFirstChild("Receptador", true)
	if van and van:IsA("BasePart") then
		iniciarReceptador(van)
	else
		warn("[Roubos] Peça 'Receptador' não encontrada no mapa")
	end
end

return Roubos
