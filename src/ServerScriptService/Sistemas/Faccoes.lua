--[[
	FACÇÕES criadas pelos jogadores (Config.Faccoes). Valem em todos os servidores (DataStore).
	- Criar: custa Config.Faccoes.preco do banco; o nome passa pelo filtro de texto da Roblox (obrigatório)
	  e não pode repetir.
	- Líder convida jogadores do mesmo servidor; o convidado aceita pelo app 👥 Facção do celular.
	- Sair (se o líder sai, outro membro vira líder; se era o último, a facção acaba). Líder pode expulsar.
	- Atributos publicados no jogador para a tela: Faccao (nome), FaccaoId, FaccaoLider, FaccaoMembros,
	  ConvitesFaccao ("id|nome;id|nome"), FaccaoCaixa.
	- CAIXA da facção (doc.caixa): recebe a renda dos bairros dominados (Territorios → Faccoes.depositar).
	  Só o líder mexe: "sacar" (vai para o banco dele) e "enviar" (para o banco de um membro neste servidor).
	- VAGAS (doc.vagas): começa com F.vagasIniciais (3); o líder compra mais até F.maxMembros (10) com "vaga"
	  (paga com o caixa; se não tiver, com o banco dele). Atributo FaccaoVagas.
	- Sem DataStore (lugar não publicado), funciona só na memória do servidor (bom para testar no Studio).
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local F = Config.Faccoes
local Faccoes = {}

local store, storeNomes = nil, nil
pcall(function()
	store = DataStoreService:GetDataStore("Faccoes_" .. F.versao)
	storeNomes = DataStoreService:GetDataStore("FaccoesNomes_" .. F.versao)
end)

local docs = {} -- [id] = { id, nome, lider, membros = { [userIdTexto] = true }, criada }
local nomesUsados = {} -- só na memória (quando não há DataStore)
local doJogador = {} -- [Player] = id
local convites = {} -- [Player] = { [id] = true }
local pendente = {} -- [Player] = id salvo que ainda não deu para conferir no DataStore
local nomesCache = {} -- [userId] = nome

local function nomeDe(userId: number): string
	if nomesCache[userId] then
		return nomesCache[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		nomesCache[userId] = NomeJogador.de(p)
		return NomeJogador.de(p)
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nomesCache[userId] = if ok then n else ("#" .. userId)
	return nomesCache[userId]
end

local function contar(doc): number
	local n = 0
	for _ in doc.membros do
		n += 1
	end
	return n
end

-- lê a facção (do cache ou do DataStore). fresco = ignora o cache
local function ler(id: string, fresco: boolean?)
	if docs[id] and not fresco then
		return docs[id]
	end
	if store then
		local ok, doc = pcall(store.GetAsync, store, id)
		if ok then
			docs[id] = doc
			return doc
		end
	end
	return docs[id]
end

-- altera a facção de forma segura entre servidores (UpdateAsync). mudar(doc) devolve o doc novo (ou nil = apagar)
local function alterar(id: string, mudar): (boolean, any)
	if not store then
		local novo = mudar(docs[id] and table.clone(docs[id]))
		docs[id] = novo
		return true, novo
	end
	local resultado = nil
	local ok, erro = pcall(function()
		store:UpdateAsync(id, function(atual)
			resultado = mudar(atual)
			return resultado
		end)
	end)
	if ok then
		docs[id] = resultado
		return true, resultado
	end
	warn("[Faccoes] Erro ao salvar:", erro)
	return false, nil
end

-- quantas vagas a facção tem (facções antigas, sem `vagas`, começam com as iniciais)
local function vagas(doc): number
	-- com Robux (LojaRobux) a facção passa do máximo comprado com dinheiro, até F.maxComRobux
	return math.clamp(doc.vagas or F.vagasIniciais, F.vagasIniciais, math.max(F.maxMembros, F.maxComRobux or 0))
end

local function publicar(player: Player)
	if not player.Parent then
		return
	end
	local id = doJogador[player]
	local doc = id and docs[id]
	player:SetAttribute("Faccao", if doc then doc.nome else "")
	player:SetAttribute("FaccaoId", if doc then id else "")
	player:SetAttribute("FaccaoLider", doc ~= nil and doc.lider == player.UserId)
	player:SetAttribute("FaccaoMembros", if doc then contar(doc) else 0)
	player:SetAttribute("FaccaoVagas", if doc then vagas(doc) else 0)
	player:SetAttribute("FaccaoCaixa", if doc then math.floor(doc.caixa or 0) else 0)
	local lista = {}
	for cid in convites[player] or {} do
		local c = docs[cid]
		if c then
			table.insert(lista, cid .. "|" .. c.nome)
		end
	end
	player:SetAttribute("ConvitesFaccao", table.concat(lista, ";"))
end

-- atualiza a tela de todos do servidor que são da facção
local function publicarMembros(id: string)
	for p, pid in doJogador do
		if pid == id then
			publicar(p)
		end
	end
end

local function filtrarNome(texto: string, player: Player): string?
	local ok, resultado = pcall(function()
		local filtro = TextService:FilterStringAsync(texto, player.UserId)
		return filtro:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or resultado ~= texto then
		return nil -- o filtro trocou algo (#####) ou falhou
	end
	return resultado
end

-- reserva o nome (não pode repetir); devolve true se conseguiu
local function reservarNome(nome: string, id: string): boolean
	local chave = string.lower(nome)
	if not storeNomes then
		if nomesUsados[chave] then
			return false
		end
		nomesUsados[chave] = id
		return true
	end
	local conseguiu = false
	local ok = pcall(function()
		storeNomes:UpdateAsync(chave, function(atual)
			if atual ~= nil then
				conseguiu = false
				return nil -- já existe: não muda
			end
			conseguiu = true
			return id
		end)
	end)
	return ok and conseguiu
end

local function liberarNome(nome: string)
	local chave = string.lower(nome)
	nomesUsados[chave] = nil
	if storeNomes then
		pcall(storeNomes.RemoveAsync, storeNomes, chave)
	end
end

---------------------------------------------------------------------------
function Faccoes.de(player: Player): string?
	return doJogador[player]
end

function Faccoes.nome(id: string): string?
	local doc = ler(id)
	return doc and doc.nome
end

function Faccoes.membros(id: string): number
	local doc = ler(id)
	return if doc then contar(doc) else 0
end

-- põe dinheiro no caixa da facção (renda dos bairros)
function Faccoes.depositar(id: string, valor: number)
	if valor <= 0 then
		return
	end
	local ok = alterar(id, function(atual)
		if not atual then
			return nil
		end
		atual.caixa = math.floor((atual.caixa or 0) + valor)
		return atual
	end)
	if ok then
		publicarMembros(id)
	end
end

-- tira do caixa (só se tiver o bastante); devolve true se conseguiu
local function tirarDoCaixa(id: string, valor: number): boolean
	local tirou = false
	local ok = alterar(id, function(atual)
		if not atual then
			return nil
		end
		if (atual.caixa or 0) >= valor then
			atual.caixa = atual.caixa - valor
			tirou = true
		end
		return atual
	end)
	if ok then
		publicarMembros(id)
	end
	return ok and tirou
end

local function valorValido(valor): number?
	if typeof(valor) ~= "number" or valor ~= valor then
		return nil
	end
	valor = math.floor(valor)
	if valor < 1 or valor > 1e9 then
		return nil
	end
	return valor
end

-- chamado ao entrar no jogo, com o id salvo
function Faccoes.carregar(player: Player, salvoId)
	convites[player] = {}
	publicar(player)
	if typeof(salvoId) ~= "string" or salvoId == "" then
		return
	end
	pendente[player] = salvoId -- até conferir, o save continua com a facção (a Roblox pode falhar na leitura)
	task.spawn(function()
		for tentativa = 1, 6 do
			if not player.Parent then
				return
			end
			local ok, doc = true, nil
			if store then
				ok, doc = pcall(store.GetAsync, store, salvoId)
				if ok then
					docs[salvoId] = doc
				end
			else
				doc = docs[salvoId]
			end
			if ok then
				pendente[player] = nil
				if doc and doc.membros[tostring(player.UserId)] then
					doJogador[player] = salvoId
				end
				publicar(player)
				return
			end
			task.wait(math.min(2 ^ tentativa, 15))
		end
		warn("[Faccoes] não deu para conferir a facção de " .. player.Name .. " (fica guardada no save)")
	end)
end

local ACOES = {}

function ACOES.criar(player: Player, nome)
	if doJogador[player] then
		return false, "Você já está numa facção. Saia dela primeiro."
	end
	if typeof(nome) ~= "string" then
		return false, "Nome inválido."
	end
	nome = string.gsub(nome, "^%s+", "")
	nome = string.gsub(nome, "%s+$", "")
	nome = string.gsub(nome, "%s+", " ")
	if #nome < F.minNome or #nome > F.maxNome then
		return false, ("O nome precisa ter de %d a %d letras."):format(F.minNome, F.maxNome)
	end
	if not string.match(nome, "^[%w ]+$") then
		return false, "Use só letras sem acento, números e espaço."
	end
	if Dados.getDinheiro(player) < F.preco then
		return false, ("Criar uma facção custa $%d no banco."):format(F.preco)
	end
	local filtrado = filtrarNome(nome, player)
	if not filtrado then
		return false, "Esse nome não é permitido. Tente outro."
	end
	local id = HttpService:GenerateGUID(false)
	if not reservarNome(filtrado, id) then
		return false, "Já existe uma facção com esse nome."
	end
	local ok = alterar(id, function()
		return { id = id, nome = filtrado, lider = player.UserId, membros = { [tostring(player.UserId)] = true }, criada = os.time() }
	end)
	if not ok then
		liberarNome(filtrado)
		return false, "Não consegui salvar agora. Tente de novo."
	end
	Dados.addDinheiro(player, -F.preco)
	doJogador[player] = id
	convites[player] = {}
	publicar(player)
	task.spawn(Dados.salvar, player)
	return true, ("Facção %s criada! Convide jogadores pelo app."):format(filtrado)
end

function ACOES.convidar(player: Player, userId)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder da facção convida."
	end
	local alvo = typeof(userId) == "number" and Players:GetPlayerByUserId(userId)
	if not alvo or alvo == player then
		return false, "Jogador não encontrado neste servidor."
	end
	if doJogador[alvo] then
		return false, NomeJogador.de(alvo) .. " já está numa facção."
	end
	if contar(doc) >= vagas(doc) then
		return false, ("A facção está cheia (%d vagas). Compre mais vagas no app 👥 Facção."):format(vagas(doc))
	end
	convites[alvo] = convites[alvo] or {}
	convites[alvo][id] = true
	publicar(alvo)
	Remotes.notificar(alvo, ("👥 %s convidou você para a facção %s. Abra o app Facção (TAB)."):format(NomeJogador.de(player), doc.nome), Remotes.Cores.Amarelo)
	return true, "Convite enviado para " .. NomeJogador.de(alvo) .. "."
end

function ACOES.aceitar(player: Player, id)
	if typeof(id) ~= "string" or not (convites[player] and convites[player][id]) then
		return false, "Convite não encontrado."
	end
	if doJogador[player] then
		return false, "Saia da sua facção antes."
	end
	local cheia = false
	local ok, doc = alterar(id, function(atual)
		if not atual then
			return nil
		end
		if contar(atual) >= vagas(atual) then
			cheia = true
			return atual
		end
		atual.membros[tostring(player.UserId)] = true
		return atual
	end)
	convites[player][id] = nil
	if not ok or not doc then
		publicar(player)
		return false, "Essa facção não existe mais."
	end
	if cheia then
		publicar(player)
		return false, "A facção está cheia."
	end
	doJogador[player] = id
	convites[player] = {}
	publicarMembros(id)
	task.spawn(Dados.salvar, player)
	return true, "Você entrou na facção " .. doc.nome .. "!"
end

function ACOES.recusar(player: Player, id)
	if convites[player] and typeof(id) == "string" then
		convites[player][id] = nil
	end
	publicar(player)
	return true, "Convite recusado."
end

local function removerMembro(id: string, userId: number)
	local nomeApagado = nil
	local ok, doc = alterar(id, function(atual)
		if not atual then
			return nil
		end
		atual.membros[tostring(userId)] = nil
		if next(atual.membros) == nil then
			nomeApagado = atual.nome
			return nil -- último membro saiu: a facção acaba
		end
		if atual.lider == userId then
			atual.lider = tonumber(next(atual.membros)) -- outro membro vira líder
		end
		return atual
	end)
	if ok and nomeApagado then
		liberarNome(nomeApagado)
		if store then
			pcall(store.RemoveAsync, store, id)
		end
	end
	return ok, doc
end

function ACOES.sair(player: Player)
	local id = doJogador[player]
	if not id then
		return false, "Você não está numa facção."
	end
	local ok = removerMembro(id, player.UserId)
	if not ok then
		return false, "Não consegui salvar agora. Tente de novo."
	end
	doJogador[player] = nil
	publicar(player)
	publicarMembros(id)
	task.spawn(Dados.salvar, player)
	return true, "Você saiu da facção."
end

function ACOES.expulsar(player: Player, userId)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder expulsa."
	end
	if typeof(userId) ~= "number" or userId == player.UserId or not doc.membros[tostring(userId)] then
		return false, "Esse jogador não é da sua facção."
	end
	local ok = removerMembro(id, userId)
	if not ok then
		return false, "Não consegui salvar agora. Tente de novo."
	end
	local alvo = Players:GetPlayerByUserId(userId)
	if alvo then
		doJogador[alvo] = nil
		publicar(alvo)
		Remotes.notificar(alvo, "Você foi expulso da facção " .. doc.nome .. ".", Remotes.Cores.Vermelho)
	end
	publicarMembros(id)
	return true, nomeDe(userId) .. " foi expulso."
end

-- líder tira do caixa para o próprio banco
function ACOES.sacar(player: Player, valor)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder mexe no caixa."
	end
	valor = valorValido(valor)
	if not valor then
		return false, "Digite um valor válido."
	end
	if not tirarDoCaixa(id, valor) then
		return false, "O caixa não tem esse dinheiro."
	end
	Dados.addDinheiro(player, valor)
	task.spawn(Dados.salvar, player)
	return true, ("Você sacou %s do caixa."):format("$" .. valor)
end

-- líder manda dinheiro do caixa para o banco de um membro (que esteja neste servidor)
function ACOES.enviar(player: Player, arg)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder mexe no caixa."
	end
	local valor = typeof(arg) == "table" and valorValido(arg.valor)
	if not valor then
		return false, "Digite um valor válido."
	end
	local alvo = typeof(arg.alvo) == "number" and Players:GetPlayerByUserId(arg.alvo)
	if not alvo or doJogador[alvo] ~= id then
		return false, "Esse membro não está neste servidor."
	end
	if not tirarDoCaixa(id, valor) then
		return false, "O caixa não tem esse dinheiro."
	end
	Dados.addDinheiro(alvo, valor)
	task.spawn(Dados.salvar, alvo)
	if alvo ~= player then
		Remotes.notificar(alvo, ("👥 O líder te mandou %s do caixa da facção."):format("$" .. valor), Remotes.Cores.Verde)
	end
	return true, ("%s enviado para %s."):format("$" .. valor, NomeJogador.de(alvo))
end

-- líder compra mais uma vaga (até F.maxMembros): paga com o caixa da facção; se não der, com o banco dele
function ACOES.vaga(player: Player)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder compra vagas."
	end
	local atual = vagas(doc)
	if atual >= F.maxMembros then
		return false, ("A facção já tem o máximo de %d vagas."):format(F.maxMembros)
	end
	local preco = F.precoVagas[atual - F.vagasIniciais + 1] or F.precoVagas[#F.precoVagas]
	local doCaixa = false
	if tirarDoCaixa(id, preco) then
		doCaixa = true
	elseif Dados.getDinheiro(player) >= preco then
		Dados.addDinheiro(player, -preco)
	else
		return false, ("A vaga custa $%d: não tem no caixa da facção nem no seu banco."):format(preco)
	end
	local ok, novo = alterar(id, function(a)
		if not a then
			return nil
		end
		a.vagas = math.min(vagas(a) + 1, F.maxMembros)
		return a
	end)
	if not ok or not novo then -- não salvou: devolve o dinheiro
		if doCaixa then
			Faccoes.depositar(id, preco)
		else
			Dados.addDinheiro(player, preco)
		end
		return false, "Não deu para salvar agora. Tente de novo."
	end
	publicarMembros(id)
	if not doCaixa then
		task.spawn(Dados.salvar, player)
	end
	return true, ("Vaga comprada por $%d (%s)! A facção agora tem %d vagas."):format(preco, if doCaixa then "do caixa" else "do seu banco", novo.vagas)
end

-- vaga comprada com ROBUX (Sistemas/LojaRobux.lua): de graça, passa do máximo de dinheiro até F.maxComRobux
function Faccoes.podeVagaRobux(player: Player): (boolean, string?)
	local id = doJogador[player]
	local doc = id and docs[id]
	if not doc or doc.lider ~= player.UserId then
		return false, "Só o líder de uma facção pode comprar vaga."
	end
	if vagas(doc) >= (F.maxComRobux or F.maxMembros) then
		return false, ("A facção já tem o máximo de %d vagas."):format(F.maxComRobux or F.maxMembros)
	end
	return true, nil
end

function Faccoes.vagaRobux(player: Player): (boolean, string)
	local pode, motivo = Faccoes.podeVagaRobux(player)
	if not pode then
		return false, motivo or "Não deu."
	end
	local id = doJogador[player] :: string
	local ok, novo = alterar(id, function(a)
		if not a then
			return nil
		end
		a.vagas = math.min(vagas(a) + 1, F.maxComRobux or F.maxMembros)
		return a
	end)
	if not ok or not novo then
		return false, "Não deu para salvar a vaga agora."
	end
	publicarMembros(id)
	return true, ("👥 Vaga extra! A facção agora tem %d vagas."):format(novo.vagas)
end

-- dados para a tela da facção: nome, líder e lista de membros
function ACOES.info(player: Player)
	local id = doJogador[player]
	local doc = id and ler(id, true)
	if not doc then
		return false, nil
	end
	local membros = {}
	for uid in doc.membros do
		local n = tonumber(uid)
		table.insert(membros, { id = n, nome = nomeDe(n), lider = n == doc.lider, online = Players:GetPlayerByUserId(n) ~= nil })
	end
	table.sort(membros, function(a, b)
		if a.lider ~= b.lider then
			return a.lider
		end
		return a.nome < b.nome
	end)
	return true, { nome = doc.nome, membros = membros, caixa = math.floor(doc.caixa or 0), vagas = vagas(doc) }
end

function Faccoes.iniciar()
	Dados.registrar("Faccao", function(player)
		return doJogador[player] or pendente[player] or ""
	end)
	Remotes.Faccao.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false, "Pedido inválido."
		end
		local ok, msg = f(player, arg)
		if acao ~= "info" and msg then
			Remotes.notificar(player, (if ok then "👥 " else "") .. msg, if ok then Remotes.Cores.Verde else Remotes.Cores.Vermelho)
		end
		return ok, msg
	end
	Players.PlayerRemoving:Connect(function(player)
		convites[player] = nil
		task.delay(10, function() -- espera o salvamento ler o id
			doJogador[player] = nil
			pendente[player] = nil
		end)
	end)
end

return Faccoes
