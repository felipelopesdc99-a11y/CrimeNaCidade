--[[
	CONVIDAR AMIGOS / CÓDIGO DE AMIGO (Config.Indicacoes; app 🤝 Convidar no celular)
	Pedido do Felipe (04/12/2026): "1.000 por amigo convidado ou por código de amigo usado, os dois ganham".
	- Cada jogador tem um CÓDIGO fixo, feito do UserId (Indicacoes.codigo); não precisa guardar código → dono.
	- Quem USA um código ganha Config.Indicacoes.bonus no BANCO, e quem indicou também.
	- Quem entra pelo CONVITE do Roblox (SocialService:PromptGameInvite, LaunchData "conv:<código>") ou com
	  ReferredByPlayerId no GetJoinData ganha sozinho, sem digitar nada.
	- Contra abuso:
	  · cada jogador usa UM código na vida (marcado com UpdateAsync, valendo entre servidores);
	  · não vale o próprio código; o dono do código precisa já ter jogado (ter registro aqui);
	  · se I.nivelMaximo / I.diasNovato forem maiores que 0, só conta nova usa (até esse nível / dias desde a 1ª entrada);
	    0 = qualquer jogador usa (escolha do Felipe em 05/12/2026: é incentivo para trazer amigo)
	    (e conta Roblox com pelo menos I.idadeContaMinima dias);
	  · quem indicou recebe no máximo I.maxPorDia por dia (UTC) e I.maxTotal na vida. Passou do limite, o amigo
	    ainda ganha o dele, mas quem indicou não;
	  · quem indicou recebe mesmo OFFLINE: o bônus fica em `pendente` e entra no banco quando ele entrar
	    (ou em até I.conferirPendentes segundos se estiver em outro servidor).
	- DataStore "Indicacoes_<versao>", chave "j_<UserId>":
	  { inicio, usou = UserId de quem indicou, usouEm, pendente, indicados, ganhos, dia, hoje, novos = {UserId...} }
	- Sem DataStore (Studio sem acesso às APIs): funciona só na memória do servidor (para testar).
	- Atributos no jogador para a tela: IndicacaoCodigo, IndicacaoUsou, IndicacaoPode, IndicacaoMotivo,
	  IndicacaoAmigos, IndicacaoGanhos, IndicacaoHoje.
	- RemoteFunction "Indicacao": ("usar", código) → ok, mensagem.
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local I = Config.Indicacoes
local Indicacoes = {}

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("Indicacoes_" .. I.versao)
end)
local memoria = {} -- [chave] = registro (quando não há DataStore)
local registros = {} -- [Player] = registro dele (última versão lida/gravada)
local ultimoPedido = {} -- [Player] = os.clock() (sem clique repetido)

-- CÓDIGO ---------------------------------------------------------------
-- UserId (+ OFFSET, para os jogadores de teste de UserId negativo) escrito com as letras de I.letras,
-- mais 1 letra de conferência no fim (digitou errado = código inválido).
local OFFSET = 1000
local BASE = #I.letras

local function conferencia(digitos: { number }): number
	local soma = 0
	for i, d in digitos do
		soma += d * (i + 2)
	end
	return soma % BASE
end

function Indicacoes.codigo(userId: number): string
	local n = userId + OFFSET
	local digitos = {}
	repeat
		table.insert(digitos, 1, n % BASE)
		n //= BASE
	until n == 0
	local texto = {}
	for _, d in digitos do
		table.insert(texto, I.letras:sub(d + 1, d + 1))
	end
	local c = conferencia(digitos)
	table.insert(texto, I.letras:sub(c + 1, c + 1))
	return table.concat(texto)
end

-- código → UserId (nil se não for um código válido)
function Indicacoes.decodificar(codigo: string): number?
	if typeof(codigo) ~= "string" then
		return nil
	end
	codigo = string.upper((string.gsub(codigo, "[%s%-]", "")))
	if #codigo < 2 or #codigo > 14 then
		return nil
	end
	local digitos = {}
	for i = 1, #codigo do
		local p = string.find(I.letras, codigo:sub(i, i), 1, true)
		if not p then
			return nil
		end
		table.insert(digitos, p - 1)
	end
	local c = table.remove(digitos)
	if conferencia(digitos) ~= c then
		return nil
	end
	local n = 0
	for _, d in digitos do
		n = n * BASE + d
	end
	local userId = n - OFFSET
	return if userId ~= 0 then userId else nil
end

-- DATASTORE ------------------------------------------------------------
local function chave(userId: number): string
	return "j_" .. tostring(userId)
end

local function ler(userId: number): (boolean, any)
	if not store then
		return true, memoria[chave(userId)]
	end
	local ok, r = pcall(store.GetAsync, store, chave(userId))
	if not ok then
		warn("[Indicacoes] Erro ao ler:", r)
	end
	return ok, r
end

-- mudar(registro ou nil) devolve o registro novo, ou nil para NÃO gravar nada. Pode rodar mais de uma vez.
local function alterar(userId: number, mudar): (boolean, any)
	if not store then
		local atual = memoria[chave(userId)]
		local novo = mudar(atual and table.clone(atual))
		if novo then
			memoria[chave(userId)] = novo
		end
		return true, novo
	end
	local resultado = nil
	local ok, erro = pcall(function()
		store:UpdateAsync(chave(userId), function(atual)
			resultado = mudar(atual)
			return resultado
		end)
	end)
	if not ok then
		warn("[Indicacoes] Erro ao salvar:", erro)
		return false, nil
	end
	return true, resultado
end

-- 12345 -> "$12.345"
local function dinheiro(n: number): string
	local t = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1."):reverse()
	if t:sub(1, 1) == "." then
		t = t:sub(2)
	end
	return "$" .. t
end

local function hojeUTC(): string
	return os.date("!%Y%m%d") :: string
end

-- ESTADO NA TELA -------------------------------------------------------
-- por que o jogador NÃO pode usar um código (nil = pode)
local function motivoNaoPode(player: Player, r): string?
	if not r then
		return "Carregando... tente de novo em alguns segundos"
	end
	if r.usou then
		return "Você já usou um código (só dá 1 vez)"
	end
	if I.nivelMaximo > 0 and (player:GetAttribute("NivelPersonagem") or 1) > I.nivelMaximo then
		return ("Só para quem está começando (até o nível %d)"):format(I.nivelMaximo)
	end
	if I.diasNovato > 0 and os.time() - (r.inicio or 0) > I.diasNovato * 86400 then
		return ("Só nos primeiros %d dias de jogo"):format(I.diasNovato)
	end
	if player.AccountAge < I.idadeContaMinima then
		return ("Sua conta do Roblox precisa ter %d dias"):format(I.idadeContaMinima)
	end
	return nil
end

local function publicar(player: Player)
	if not player.Parent then
		return
	end
	local r = registros[player]
	local motivo = motivoNaoPode(player, r)
	player:SetAttribute("IndicacaoCodigo", Indicacoes.codigo(player.UserId))
	player:SetAttribute("IndicacaoUsou", r ~= nil and r.usou ~= nil)
	player:SetAttribute("IndicacaoPode", motivo == nil)
	player:SetAttribute("IndicacaoMotivo", motivo or "")
	player:SetAttribute("IndicacaoAmigos", r and r.indicados or 0)
	player:SetAttribute("IndicacaoGanhos", r and r.ganhos or 0)
	player:SetAttribute("IndicacaoHoje", if r and r.dia == hojeUTC() then r.hoje or 0 else 0)
end

local function nomeDe(userId: number): string
	local p = Players:GetPlayerByUserId(userId)
	if p then
		return NomeJogador.de(p)
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	return if ok and n then n else "um amigo"
end

-- BÔNUS DE QUEM INDICOU ------------------------------------------------
-- passa o `pendente` do registro para o banco (quem indicou, quando está online)
local function coletar(player: Player)
	if not registros[player] then
		return
	end
	local valor, novos = 0, {}
	local ok, r = alterar(player.UserId, function(atual)
		if not atual or (atual.pendente or 0) <= 0 then
			return nil
		end
		valor, novos = atual.pendente, atual.novos or {}
		atual.pendente = 0
		atual.novos = {}
		return atual
	end)
	if not ok or not r or valor <= 0 or not player.Parent then
		return
	end
	registros[player] = r
	Dados.addDinheiro(player, valor)
	local quem = if #novos == 1 then nomeDe(novos[1]) .. " usou" else ("%d amigos usaram"):format(math.max(#novos, 1))
	Remotes.notificar(player, ("🤝 %s o seu código: +%s no banco!"):format(quem, dinheiro(valor)), Remotes.Cores.Verde)
	publicar(player)
end

-- USAR UM CÓDIGO -------------------------------------------------------
-- origem = "codigo" (digitou) | "convite" (entrou pelo convite; sem aviso de erro)
function Indicacoes.usar(player: Player, codigo: string, origem: string?): (boolean, string)
	local alvo = Indicacoes.decodificar(codigo)
	if not alvo then
		return false, "Código inválido. Confira as letras."
	end
	if alvo == player.UserId then
		return false, "Você não pode usar o seu próprio código."
	end
	local motivo = motivoNaoPode(player, registros[player])
	if motivo then
		return false, motivo
	end
	-- o dono do código precisa já ter jogado
	local okLer, dono = ler(alvo)
	if not okLer then
		return false, "Não deu para conferir agora. Tente de novo."
	end
	if not dono then
		return false, "Esse código não é de ninguém que já jogou."
	end

	-- marca como USADO (uma vez na vida, valendo em todos os servidores)
	local jaUsou = false
	local ok, novo = alterar(player.UserId, function(atual)
		atual = atual or registros[player]
		if not atual or atual.usou then
			jaUsou = true
			return nil
		end
		atual.usou = alvo
		atual.usouEm = os.time()
		return atual
	end)
	if not ok then
		return false, "Não deu para salvar agora. Tente de novo."
	end
	if jaUsou or not novo then
		return false, "Você já usou um código (só dá 1 vez)."
	end
	registros[player] = novo
	Dados.addDinheiro(player, I.bonus)

	-- quem indicou: vai para o `pendente` dele (respeitando os limites)
	local pago = false
	alterar(alvo, function(a)
		pago = false
		if not a then
			return nil
		end
		local dia = hojeUTC()
		if a.dia ~= dia then
			a.dia, a.hoje = dia, 0
		end
		if (a.indicados or 0) >= I.maxTotal or (a.hoje or 0) >= I.maxPorDia then
			return nil
		end
		a.indicados = (a.indicados or 0) + 1
		a.hoje = (a.hoje or 0) + 1
		a.ganhos = (a.ganhos or 0) + I.bonus
		a.pendente = (a.pendente or 0) + I.bonus
		a.novos = a.novos or {}
		if #a.novos < 20 then
			table.insert(a.novos, player.UserId)
		end
		pago = true
		return a
	end)
	local quem = Players:GetPlayerByUserId(alvo)
	if quem then
		task.spawn(coletar, quem)
	end
	publicar(player)

	local nome = nomeDe(alvo)
	local texto = if origem == "convite"
		then ("🤝 Você entrou pelo convite de %s: +%s no banco!"):format(nome, dinheiro(I.bonus))
		else ("🤝 Código de %s usado: +%s no banco!"):format(nome, dinheiro(I.bonus))
	if not pago then
		texto ..= " (" .. nome .. " já ganhou o máximo de indicações por hoje)"
	end
	return true, texto
end

-- ENTRAR NO JOGO -------------------------------------------------------
-- `salvo` = o save principal (Dados). Sem registro aqui: quem já tinha save é veterano (não é novato),
-- a não ser que as dicas do 1º dia digam quando ele entrou pela 1ª vez.
function Indicacoes.carregar(player: Player, salvo)
	task.spawn(function()
		local okLer, r = ler(player.UserId)
		if not okLer then
			task.wait(5)
			okLer, r = ler(player.UserId)
		end
		if not player.Parent then
			return
		end
		if not okLer then
			publicar(player) -- sem registro: a tela mostra "carregando" e não deixa usar
			return
		end
		if not r then
			local inicio = os.time()
			if salvo ~= nil then
				local dicas = typeof(salvo) == "table" and salvo.Dicas
				inicio = if typeof(dicas) == "table" and typeof(dicas.inicio) == "number" then dicas.inicio else 0
			end
			local _, criado = alterar(player.UserId, function(atual)
				return atual or { inicio = inicio, indicados = 0, ganhos = 0, pendente = 0, hoje = 0, dia = hojeUTC(), novos = {} }
			end)
			r = criado
		end
		if not player.Parent then
			return
		end
		registros[player] = r
		publicar(player)
		coletar(player) -- bônus de amigos que usaram o código enquanto estava fora

		-- entrou pelo CONVITE de alguém: bônus automático (sem digitar)
		if r and not r.usou then
			local okJ, join = pcall(function()
				return player:GetJoinData()
			end)
			local codigo = nil
			if okJ and typeof(join) == "table" then
				local launch = join.LaunchData
				if typeof(launch) == "string" then
					codigo = string.match(launch, "^conv:(%w+)$")
				end
				local ref = join.ReferredByPlayerId
				if not codigo and typeof(ref) == "number" and ref ~= 0 then
					codigo = Indicacoes.codigo(ref)
				end
			end
			if codigo then
				local ok, texto = Indicacoes.usar(player, codigo, "convite")
				if ok then
					Remotes.notificar(player, texto, Remotes.Cores.Verde)
				end
			end
		end
	end)
end

function Indicacoes.iniciar()
	-- Studio sem acesso às APIs: o GetAsync falha → tudo só na memória
	if store then
		local ok = pcall(store.GetAsync, store, "teste")
		if not ok then
			store = nil
			warn("[Indicacoes] Sem DataStore: códigos de amigo só na memória deste servidor (modo de teste).")
		end
	end

	Remotes.Indicacao.OnServerInvoke = function(player, acao, codigo)
		if acao ~= "usar" or typeof(codigo) ~= "string" then
			return false, "Pedido inválido."
		end
		if os.clock() - (ultimoPedido[player] or -10) < 2 then
			return false, "Espere um pouco."
		end
		ultimoPedido[player] = os.clock()
		return Indicacoes.usar(player, codigo, "codigo")
	end

	-- o nível muda o "pode usar"
	Players.PlayerAdded:Connect(function(player)
		player:GetAttributeChangedSignal("NivelPersonagem"):Connect(function()
			publicar(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player:GetAttributeChangedSignal("NivelPersonagem"):Connect(function()
			publicar(player)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		registros[player] = nil
		ultimoPedido[player] = nil
	end)

	-- quem indicou e está em OUTRO servidor: confere o pendente de tempos em tempos
	task.spawn(function()
		while true do
			task.wait(I.conferirPendentes)
			for _, player in Players:GetPlayers() do
				task.spawn(coletar, player)
				task.wait(0.2)
			end
		end
	end)
end

return Indicacoes
