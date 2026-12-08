--[[
	RANKING MUNDIAL (todos os servidores) — Config.Ranking.
	Jogadores: 💰 dinheiro no banco · 💀 abates · ⭐ nível.
	Facções:   👑 REIS DA CIDADE (pontos de domínio de bairros, Territorios → Ranking.dominio) · 💀 abates dos membros ·
	           💰 dinheiro ganho pelos membros (trabalho, missão, cofre, receptador).
	A facção em 1º no 👑 ganha o atributo "ReiDaCidade" em todos os membros online (Etiquetas mostra a coroa).
	- Cada jogador guarda o total de abates e de dinheiro ganho (Dados.registrar "Stats").
	- As pontuações vão para OrderedDataStores; as listas (top N) são buscadas a cada Config.Ranking.atualizarListas s
	  e entregues ao celular pelo remote "Ranking".
	- Sem DataStore (lugar não publicado), o ranking mostra só quem está neste servidor (para testar no Studio).
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)

local R = Config.Ranking
local Ranking = {}

local LISTAS = {
	{ id = "facBairros", titulo = "👑 Reis da Cidade (domínio de bairros)", tipo = "faccao" },
	{ id = "dinheiro", titulo = "💰 Mais ricos", tipo = "jogador" },
	{ id = "abates", titulo = "💀 Mais abates", tipo = "jogador" },
	{ id = "nivel", titulo = "⭐ Maior nível", tipo = "jogador" },
	{ id = "facAbates", titulo = "💀 Facções com mais abates", tipo = "faccao" },
	{ id = "facDinheiro", titulo = "💰 Facções mais ricas", tipo = "faccao" },
}

local stores = {}
pcall(function()
	for _, l in LISTAS do
		stores[l.id] = DataStoreService:GetOrderedDataStore("Rank_" .. l.id .. "_" .. R.versao)
	end
end)
local temDataStore = stores.dinheiro ~= nil

local stats = {} -- [Player] = { abates, ganho }
local pendente = {} -- [faccaoId] = { abates, dinheiro, bairros } ainda não enviados
local memoriaFac = {} -- [faccaoId] = { abates, dinheiro, bairros } (modo sem DataStore)
local CAMPO_FAC = { facAbates = "abates", facDinheiro = "dinheiro", facBairros = "bairros" }
local listas = {} -- resultado mais recente: [id] = { { nome, valor, texto } }
local nomes = {} -- [userId] = nome

local function nomeDe(userId: number): string
	if nomes[userId] then
		return nomes[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	local ok, n = true, p and NomeJogador.de(p)
	if not n then
		ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	end
	nomes[userId] = if ok and n then n else ("#" .. userId)
	return nomes[userId]
end

local function xpDe(player: Player): number
	local d = Personagem.exportar(player)
	return d and d.xp or 0
end

function Ranking.carregar(player: Player, salvo)
	stats[player] = {
		abates = if typeof(salvo) == "table" and typeof(salvo.abates) == "number" then salvo.abates else 0,
		ganho = if typeof(salvo) == "table" and typeof(salvo.ganho) == "number" then salvo.ganho else 0,
	}
	player:SetAttribute("TotalAbates", stats[player].abates)
end

local function somarId(id: string, campo: string, valor: number)
	pendente[id] = pendente[id] or { abates = 0, dinheiro = 0, bairros = 0 }
	pendente[id][campo] += valor
	memoriaFac[id] = memoriaFac[id] or { abates = 0, dinheiro = 0, bairros = 0 }
	memoriaFac[id][campo] += valor
end

local function somarFaccao(player: Player, campo: string, valor: number)
	local id = Faccoes.de(player)
	if id then
		somarId(id, campo, valor)
	end
end

-- 👑 pontos de domínio de bairro (Territorios, a cada minuto, para a facção dona)
function Ranking.dominio(faccaoId: string, pontos: number)
	if typeof(faccaoId) == "string" and pontos > 0 then
		somarId(faccaoId, "bairros", math.floor(pontos))
	end
end

-- ganchos ligados por outros sistemas (Territorios): aoAbate(assassino, vitima), aoGanhar(player, valor)
-- e aoCrime(player, posicao, tipo)
Ranking.aoAbate = nil :: ((Player, Player?) -> ())?
Ranking.aoGanhar = nil :: ((Player, number) -> ())?
Ranking.aoCrime = nil :: ((Player, Vector3?, string) -> ())?

-- chamado quando o jogador comete um crime (tipo = chave de Config.Territorios.pontos.crime: "caixa",
-- "vitrine", "cofre", "banco"...). Conta influência para a facção dele no bairro do crime.
function Ranking.crime(player: Player, posicao: Vector3?, tipo: string)
	if Ranking.aoCrime then
		Ranking.aoCrime(player, posicao, tipo)
	end
end

-- chamado quando o jogador abate outro (vitima = quem morreu)
function Ranking.abate(player: Player, vitima: Player?)
	local s = stats[player]
	if not s then
		return
	end
	s.abates += 1
	player:SetAttribute("TotalAbates", s.abates)
	somarFaccao(player, "abates", 1)
	if Ranking.aoAbate then
		Ranking.aoAbate(player, vitima)
	end
end

-- chamado quando o jogador GANHA dinheiro (trabalho, missão, cofre, receptador)
function Ranking.ganho(player: Player, valor: number)
	local s = stats[player]
	if not s or valor <= 0 then
		return
	end
	s.ganho += math.floor(valor)
	somarFaccao(player, "dinheiro", math.floor(valor))
	if Ranking.aoGanhar then
		Ranking.aoGanhar(player, valor)
	end
end

-- envia as pontuações de um jogador para o ranking mundial
local function enviarJogador(player: Player)
	local s = stats[player]
	if not temDataStore or not s then
		return
	end
	local chave = tostring(player.UserId)
	pcall(stores.dinheiro.SetAsync, stores.dinheiro, chave, math.floor(Dados.getDinheiro(player)))
	pcall(stores.abates.SetAsync, stores.abates, chave, s.abates)
	pcall(stores.nivel.SetAsync, stores.nivel, chave, xpDe(player))
end

-- soma nas facções o que ficou pendente
local function enviarFaccoes()
	if not temDataStore then
		table.clear(pendente)
		return
	end
	for id, p in pendente do
		if p.abates > 0 then
			pcall(stores.facAbates.IncrementAsync, stores.facAbates, id, p.abates)
		end
		if p.dinheiro > 0 then
			pcall(stores.facDinheiro.IncrementAsync, stores.facDinheiro, id, p.dinheiro)
		end
		if p.bairros > 0 then
			pcall(stores.facBairros.IncrementAsync, stores.facBairros, id, p.bairros)
		end
	end
	table.clear(pendente)
end

local function texto(lista, valor: number): string
	if lista.id == "nivel" then
		return "Nível " .. (Niveis.personagem(valor))
	elseif lista.id == "abates" or lista.id == "facAbates" then
		return valor .. " abates"
	elseif lista.id == "facBairros" then
		return "👑 " .. valor .. " pts"
	end
	-- dinheiro: $1.234.567
	local s = tostring(math.floor(valor)):reverse():gsub("(%d%d%d)", "%1."):reverse()
	if s:sub(1, 1) == "." then
		s = s:sub(2)
	end
	return "$" .. s
end

-- busca as listas (top N) — do DataStore, ou só deste servidor se não houver DataStore
local function atualizarListas()
	for _, l in LISTAS do
		local entradas = {}
		if temDataStore then
			local ok, pagina = pcall(function()
				return stores[l.id]:GetSortedAsync(false, R.top):GetCurrentPage()
			end)
			if ok then
				for _, e in pagina do
					local nome = if l.tipo == "jogador" then nomeDe(tonumber(e.key) or 0) else (Faccoes.nome(e.key) or "(facção apagada)")
					table.insert(entradas, { nome = nome, valor = e.value, id = e.key })
				end
			end
		else
			if l.tipo == "jogador" then
				for _, p in Players:GetPlayers() do
					local s = stats[p]
					local v = if l.id == "dinheiro" then Dados.getDinheiro(p) elseif l.id == "abates" then (s and s.abates or 0) else xpDe(p)
					table.insert(entradas, { nome = NomeJogador.de(p), valor = v })
				end
			else
				for id, m in memoriaFac do
					local nome = Faccoes.nome(id)
					local v = m[CAMPO_FAC[l.id]] or 0
					if nome and v > 0 then
						table.insert(entradas, { nome = nome, valor = v, id = id })
					end
				end
			end
			table.sort(entradas, function(a, b)
				return a.valor > b.valor
			end)
			while #entradas > R.top do
				table.remove(entradas)
			end
		end
		for _, e in entradas do
			e.texto = texto(l, e.valor)
		end
		listas[l.id] = entradas
	end
	-- 👑 coroa para os membros da facção em 1º no Reis da Cidade
	local rei = listas.facBairros and listas.facBairros[1]
	local reiId = rei and rei.id
	for _, p in Players:GetPlayers() do
		local fid = p:GetAttribute("FaccaoId")
		p:SetAttribute("ReiDaCidade", if reiId and fid == reiId then true else nil)
	end
end

function Ranking.iniciar()
	Dados.registrar("Stats", function(player)
		local s = stats[player]
		return s and { abates = s.abates, ganho = s.ganho } or nil
	end)

	Remotes.Ranking.OnServerInvoke = function(_player)
		local resposta = { mundial = temDataStore, listas = {} }
		for _, l in LISTAS do
			table.insert(resposta.listas, { titulo = l.titulo, entradas = listas[l.id] or {} })
		end
		return resposta
	end

	Players.PlayerRemoving:Connect(function(player)
		enviarJogador(player)
		task.delay(10, function()
			stats[player] = nil
		end)
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			enviarJogador(p)
		end
		enviarFaccoes()
	end)

	task.spawn(function()
		local ultimoEnvio = os.clock()
		while true do
			atualizarListas()
			task.wait(if temDataStore then R.atualizarListas else 5)
			if os.clock() - ultimoEnvio >= R.enviarDados then
				ultimoEnvio = os.clock()
				for _, p in Players:GetPlayers() do
					enviarJogador(p)
				end
				enviarFaccoes()
			end
		end
	end)
end

return Ranking
