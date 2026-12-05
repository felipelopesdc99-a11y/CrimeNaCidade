--[[
	📸 FLAGRA — a rede social do celular (Felipe, 05/12/2026: "criar uma rede social dentro do jogo, invente um nome; tirar
	uma foto em 3ª ou 1ª pessoa e postar com legenda; seguir outros players (vale para todo o jogo mundial)").
	Números em Config.Flagra. Cliente: Cliente/Flagra.lua (câmera + app) e Cliente/FotoCena.lua (desenha a foto).

	MUNDIAL:
	- Perfil de cada jogador no DataStore `Flagra_<versao>`, chave "u<userId>": { seguindo = {ids}, seguidores = n,
	  posts = {os últimos posts, inteiros}, curtidos = {[postId] = true} }. Tudo que outro jogador muda (curtida, seguidor)
	  é UpdateAsync, então vale entre servidores.
	- Feed EXPLORAR = MemoryStore (SortedMap "FlagraRecentes_<versao>"): todo post de todos os servidores fica lá
	  `recentesDias` dias. A chave começa com (9999999999 − hora), então a ordem crescente já é "mais novo primeiro".
	- Feed SEGUINDO = os recentes filtrados por quem você segue (+ os seus).
	- Avisos (alguém te seguiu / curtiu) vão pelo MessagingService para o servidor onde a pessoa estiver.
	Sem DataStore/MemoryStore (Studio sem "acesso às APIs") tudo fica só na memória deste servidor.

	A FOTO: o cliente manda a CENA (câmera, campo de visão, hora e quem aparece). O servidor completa com o visual de cada
	pessoa (Visual.escolhaDe) e guarda. Quem vê a foto monta a cena de novo (FotoCena) e pede os bonecos aqui ("modelo").
	Com o jogo publicado, o print de verdade sobe pela CaptureService e o cliente avisa o asset ("foto").

	RemoteFunction "Flagra": ("eu") · ("perfil", userId) · ("buscar", nome) · ("feed", "explorar"|"seguindo") ·
	("postar", { legenda, cena, lugar }) · ("foto", { id, asset }) · ("curtir", postId) · ("apagar", postId) ·
	("seguir", userId) · ("deixar", userId) · ("modelo", { u, e }).  RemoteEvent "FlagraAviso": texto para o jogador.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local TextService = game:GetService("TextService")
local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Visual = require(ServerScriptService.Sistemas.Visual)

local F = Config.Flagra
local Flagra = {}

local store: DataStore? = nil
local mapa: MemoryStoreSortedMap? = nil
local memPerfis = {} -- modo sem DataStore: [userId] = perfil
local memRecentes = {} -- modo sem MemoryStore: [chave] = post
local cachePerfil = {} -- [userId] = { t, perfil } (perfil dos outros, 15 s)
local nomes = {} -- [userId] = { nome, usuario }
local esperas = {} -- [Player] = { [acao] = os.clock() }
local podeTexto = {} -- [userId] = pode escrever legenda (chat liberado)

local TOPICO = "FlagraAviso_" .. F.versao

-- PERFIS ------------------------------------------------------------------------------------------
local function novoPerfil()
	return { seguindo = {}, seguidores = 0, posts = {}, curtidos = {} }
end

local function arrumar(p)
	p = p or novoPerfil()
	p.seguindo = p.seguindo or {}
	p.seguidores = math.max(0, p.seguidores or 0)
	p.posts = p.posts or {}
	p.curtidos = p.curtidos or {}
	return p
end

local function lerPerfil(userId: number, fresco: boolean?)
	if not fresco then
		local c = cachePerfil[userId]
		if c and os.clock() - c[1] < 15 then
			return c[2]
		end
	end
	local p
	if store then
		local ok, v = pcall(function()
			return store:GetAsync("u" .. userId)
		end)
		if not ok then
			return nil
		end
		p = arrumar(v)
	else
		p = arrumar(memPerfis[userId])
		memPerfis[userId] = p
	end
	cachePerfil[userId] = { os.clock(), p }
	return p
end

-- muda o perfil de alguém (de qualquer servidor) com segurança
local function mudarPerfil(userId: number, mudar: (any) -> ()): boolean
	if store then
		local ok, novo = pcall(function()
			return store:UpdateAsync("u" .. userId, function(antigo)
				local p = arrumar(antigo)
				mudar(p)
				return p
			end)
		end)
		if ok and novo then
			cachePerfil[userId] = { os.clock(), novo }
		end
		return ok
	end
	local p = arrumar(memPerfis[userId])
	memPerfis[userId] = p
	mudar(p)
	cachePerfil[userId] = { os.clock(), p }
	return true
end

local function nomeDe(userId: number)
	if nomes[userId] then
		return nomes[userId]
	end
	local jogador = Players:GetPlayerByUserId(userId)
	if jogador then
		nomes[userId] = { nome = jogador.DisplayName, usuario = jogador.Name }
	else
		local ok, usuario = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		nomes[userId] = { nome = if ok then usuario else "?", usuario = if ok then usuario else "?" }
	end
	return nomes[userId]
end

-- FEED (MemoryStore) --------------------------------------------------------------------------------
local function chaveRecente(post): string
	return ("%010d_%s"):format(9999999999 - (post.t or 0), post.id)
end

local function guardarRecente(post)
	if mapa then
		pcall(function()
			mapa:SetAsync(chaveRecente(post), post, F.recentesDias * 86400)
		end)
	else
		memRecentes[chaveRecente(post)] = post
	end
end

local function mudarRecente(post, mudar: (any) -> ())
	local chave = chaveRecente(post)
	if mapa then
		pcall(function()
			mapa:UpdateAsync(chave, function(v)
				if v then
					mudar(v)
				end
				return v
			end, F.recentesDias * 86400)
		end)
	elseif memRecentes[chave] then
		mudar(memRecentes[chave])
	end
end

local function tirarRecente(post)
	if mapa then
		pcall(function()
			mapa:RemoveAsync(chaveRecente(post))
		end)
	else
		memRecentes[chaveRecente(post)] = nil
	end
end

local function recentes(quantos: number)
	local lista = {}
	if mapa then
		local ok, itens = pcall(function()
			return mapa:GetRangeAsync(Enum.SortDirection.Ascending, math.clamp(quantos, 1, 200))
		end)
		if ok then
			for _, item in itens do
				table.insert(lista, item.value)
			end
		end
	else
		local chaves = {}
		for chave in memRecentes do
			table.insert(chaves, chave)
		end
		table.sort(chaves)
		for i = 1, math.min(quantos, #chaves) do
			table.insert(lista, memRecentes[chaves[i]])
		end
	end
	return lista
end

-- AVISOS entre servidores ---------------------------------------------------------------------------
local function avisar(userId: number, texto: string)
	local aqui = Players:GetPlayerByUserId(userId)
	if aqui then
		Remotes.FlagraAviso:FireClient(aqui, texto)
		return
	end
	task.spawn(pcall, function() -- em outra thread: o PublishAsync pode demorar (e não trava quem curtiu/seguiu)
		MessagingService:PublishAsync(TOPICO, { para = userId, texto = texto })
	end)
end

-- AJUDANTES -----------------------------------------------------------------------------------------
local function espera(player: Player, acao: string, segundos: number): boolean
	esperas[player] = esperas[player] or {}
	local ultimo = esperas[player][acao]
	if ultimo and os.clock() - ultimo < segundos then
		return false
	end
	esperas[player][acao] = os.clock()
	return true
end

local function numero(v, minimo: number, maximo: number): number?
	if typeof(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(v, minimo, maximo)
end

local function filtrar(texto: string, userId: number): string?
	local ok, r = pcall(function()
		local f = TextService:FilterStringAsync(texto, userId, Enum.TextFilterContext.PublicChat)
		return f:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then r else nil
end

local function chatLiberado(userId: number): boolean
	if podeTexto[userId] == nil then
		local ok, pode = pcall(TextChatService.CanUserChatAsync, TextChatService, userId)
		podeTexto[userId] = if ok then pode == true else true
	end
	return podeTexto[userId]
end

-- confere a cena que o cliente mandou e completa com o visual de quem aparece
local function limparCena(player: Player, c)
	if typeof(c) ~= "table" or typeof(c.cam) ~= "table" then
		return nil
	end
	local cam = {}
	for i = 1, 6 do
		local v = numero(c.cam[i], -100000, 100000)
		if not v then
			return nil
		end
		cam[i] = math.floor(v * 100 + 0.5) / 100
	end
	local cena = {
		cam = cam,
		fov = numero(c.fov, 5, 120) or 70,
		hora = numero(c.hora, 0, 24) or 14,
		gente = {},
	}
	if typeof(c.gente) == "table" then
		for _, g in c.gente do
			if #cena.gente >= F.pessoasNaFoto then
				break
			end
			if typeof(g) == "table" and typeof(g.u) == "number" then
				local quem = Players:GetPlayerByUserId(g.u)
				local x, y, z, giro = numero(g.x, -5000, 5000), numero(g.y, -500, 3000), numero(g.z, -5000, 5000), numero(g.r, -360, 360)
				if quem and x and y and z and giro then
					table.insert(cena.gente, {
						u = g.u, x = math.floor(x * 100) / 100, y = math.floor(y * 100) / 100, z = math.floor(z * 100) / 100,
						r = math.floor(giro), e = Visual.escolhaDe(quem),
						agachado = g.agachado == true or nil,
					})
				end
			end
		end
	end
	return cena
end

local function resumoPerfil(userId: number, p, euId: number)
	local n = nomeDe(userId)
	local eu = cachePerfil[euId] and cachePerfil[euId][2]
	local sigo = false
	if eu then
		for _, id in eu.seguindo do
			if id == userId then
				sigo = true
			end
		end
	end
	return {
		userId = userId, nome = n.nome, usuario = n.usuario, seguidores = p.seguidores, seguindo = #p.seguindo,
		posts = p.posts, sigo = sigo, eu = userId == euId,
	}
end

local function acharPost(autor: number, postId: string)
	local p = lerPerfil(autor, true)
	if not p then
		return nil
	end
	for i, post in p.posts do
		if post.id == postId then
			return post, i
		end
	end
	return nil
end

local function autorDoPost(postId): number?
	if typeof(postId) ~= "string" or #postId > 40 then
		return nil
	end
	return tonumber(string.match(postId, "^(%d+)_"))
end

-- AÇÕES ---------------------------------------------------------------------------------------------
local ACOES = {}

function ACOES.eu(player: Player)
	local p = lerPerfil(player.UserId, true)
	if not p then
		return false, "Não consegui abrir seu perfil agora. Tente de novo."
	end
	local r = resumoPerfil(player.UserId, p, player.UserId)
	r.curtidos = p.curtidos
	r.listaSeguindo = p.seguindo
	r.modoTeste = store == nil
	r.podeLegenda = chatLiberado(player.UserId)
	return true, r
end

function ACOES.perfil(player: Player, userId)
	if typeof(userId) ~= "number" or userId <= 0 then
		return false, "Perfil inválido."
	end
	lerPerfil(player.UserId) -- (para saber se você segue)
	local p = lerPerfil(userId)
	if not p then
		return false, "Não consegui abrir esse perfil agora."
	end
	return true, resumoPerfil(userId, p, player.UserId)
end

function ACOES.buscar(player: Player, nome)
	if typeof(nome) ~= "string" or #nome < 3 or #nome > 20 or not string.match(nome, "^[%w_]+$") then
		return false, "Digite o nome de usuário do Roblox (3 a 20 letras, sem espaço)."
	end
	if not espera(player, "buscar", 2) then
		return false, "Espere um pouquinho."
	end
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, nome)
	if not ok or not userId then
		return false, "Ninguém com esse nome."
	end
	return ACOES.perfil(player, userId)
end

function ACOES.feed(player: Player, tipo)
	local eu = lerPerfil(player.UserId)
	local lista = recentes(if tipo == "seguindo" then 200 else F.feedMax)
	if tipo ~= "seguindo" then
		return true, lista
	end
	local sigo = { [player.UserId] = true }
	for _, id in (eu and eu.seguindo) or {} do
		sigo[id] = true
	end
	local filtrada = {}
	for _, post in lista do
		if sigo[post.autor] and #filtrada < F.feedMax then
			table.insert(filtrada, post)
		end
	end
	return true, filtrada
end

function ACOES.postar(player: Player, dados)
	if typeof(dados) ~= "table" then
		return false, "Foto inválida."
	end
	if not espera(player, "postar", F.esperaPostar) then
		return false, ("Espere %d s entre um post e outro."):format(F.esperaPostar)
	end
	local cena = limparCena(player, dados.cena)
	if not cena then
		esperas[player].postar = nil
		return false, "Não deu para guardar a foto."
	end
	local legenda = if typeof(dados.legenda) == "string" then string.sub(dados.legenda, 1, F.legendaMax) else ""
	legenda = string.gsub(legenda, "[\r\n\t]", " ")
	if legenda ~= "" then
		if not chatLiberado(player.UserId) then
			legenda = "" -- conta sem chat liberado: só a foto
		else
			local filtrada = filtrar(legenda, player.UserId)
			if not filtrada then
				esperas[player].postar = nil
				return false, "O filtro de texto da Roblox não respondeu. Tente de novo."
			end
			legenda = filtrada
		end
	end
	local lugar = if typeof(dados.lugar) == "string" then string.sub(dados.lugar, 1, 40) else ""
	local t = os.time()
	local post = {
		id = ("%d_%d"):format(player.UserId, t), autor = player.UserId, nome = player.DisplayName, usuario = player.Name,
		legenda = legenda, lugar = lugar, t = t, cena = cena, foto = 0, curtidas = 0,
	}
	local ok = mudarPerfil(player.UserId, function(p)
		table.insert(p.posts, 1, post)
		while #p.posts > F.postsNoPerfil do
			local velho = table.remove(p.posts)
			tirarRecente(velho)
		end
	end)
	if not ok then
		esperas[player].postar = nil
		return false, "Não consegui postar agora. Tente de novo."
	end
	guardarRecente(post)
	return true, post
end

function ACOES.foto(player: Player, dados)
	if typeof(dados) ~= "table" or autorDoPost(dados.id) ~= player.UserId or typeof(dados.asset) ~= "number" or dados.asset <= 0 then
		return false
	end
	local postFinal = nil
	mudarPerfil(player.UserId, function(p)
		for _, post in p.posts do
			if post.id == dados.id then
				post.foto = math.floor(dados.asset)
				postFinal = post
			end
		end
	end)
	if postFinal then
		mudarRecente(postFinal, function(v)
			v.foto = postFinal.foto
		end)
	end
	return postFinal ~= nil
end

function ACOES.curtir(player: Player, postId)
	local autor = autorDoPost(postId)
	if not autor or not espera(player, "curtir", 0.4) then
		return false
	end
	local curtiu = false
	mudarPerfil(player.UserId, function(p)
		if p.curtidos[postId] then
			p.curtidos[postId] = nil
		else
			p.curtidos[postId] = true
			curtiu = true
		end
		-- não deixa a lista crescer para sempre
		local n = 0
		for _ in p.curtidos do
			n += 1
		end
		if n > 400 then
			for id in p.curtidos do
				p.curtidos[id] = nil
				n -= 1
				if n <= 300 then
					break
				end
			end
		end
	end)
	local delta = if curtiu then 1 else -1
	local postFinal = nil
	mudarPerfil(autor, function(p)
		for _, post in p.posts do
			if post.id == postId then
				post.curtidas = math.max(0, (post.curtidas or 0) + delta)
				postFinal = post
			end
		end
	end)
	if postFinal then
		mudarRecente(postFinal, function(v)
			v.curtidas = postFinal.curtidas
		end)
		if curtiu and autor ~= player.UserId then
			avisar(autor, ("❤ %s curtiu sua foto no Flagra"):format(player.DisplayName))
		end
	end
	return true, curtiu, postFinal and postFinal.curtidas or 0
end

function ACOES.apagar(player: Player, postId)
	if autorDoPost(postId) ~= player.UserId then
		return false
	end
	local apagado = nil
	mudarPerfil(player.UserId, function(p)
		for i, post in p.posts do
			if post.id == postId then
				apagado = table.remove(p.posts, i)
				break
			end
		end
	end)
	if apagado then
		tirarRecente(apagado)
	end
	return apagado ~= nil
end

function ACOES.seguir(player: Player, userId)
	if typeof(userId) ~= "number" or userId <= 0 or userId == player.UserId then
		return false, "Não dá para seguir esse perfil."
	end
	if not espera(player, "seguir", 1) then
		return false, "Calma, um de cada vez."
	end
	local novo, cheio = false, false
	local ok = mudarPerfil(player.UserId, function(p)
		if table.find(p.seguindo, userId) then
			return
		end
		if #p.seguindo >= F.seguindoMax then
			cheio = true
			return
		end
		table.insert(p.seguindo, userId)
		novo = true
	end)
	if not ok then
		return false, "Não consegui agora. Tente de novo."
	end
	if cheio then
		return false, ("Você já segue %d perfis (o máximo)."):format(F.seguindoMax)
	end
	if novo then
		mudarPerfil(userId, function(p)
			p.seguidores += 1
		end)
		avisar(userId, ("👤 %s começou a te seguir no Flagra"):format(player.DisplayName))
	end
	return true
end

function ACOES.deixar(player: Player, userId)
	if typeof(userId) ~= "number" then
		return false
	end
	if not espera(player, "seguir", 1) then
		return false, "Calma, um de cada vez."
	end
	local saiu = false
	mudarPerfil(player.UserId, function(p)
		local i = table.find(p.seguindo, userId)
		if i then
			table.remove(p.seguindo, i)
			saiu = true
		end
	end)
	if saiu then
		mudarPerfil(userId, function(p)
			p.seguidores = math.max(0, p.seguidores - 1)
		end)
	end
	return true
end

-- bonecos para desenhar a foto: montados aqui (só o servidor monta) e copiados para a PlayerGui de quem pediu
local moldes = {} -- [chave] = Model
local ordemMoldes = {}
function ACOES.modelo(player: Player, dados)
	if typeof(dados) ~= "table" or typeof(dados.u) ~= "number" then
		return false
	end
	if typeof(dados.e) ~= "table" then
		-- prévia (foto ainda não postada): o visual vem de quem está no servidor agora
		local quem = Players:GetPlayerByUserId(dados.u)
		if not quem then
			return false
		end
		dados.e = Visual.escolhaDe(quem)
	end
	local chave = HttpService:GenerateGUID(false)
	local okJ, json = pcall(HttpService.JSONEncode, HttpService, { dados.u, dados.e })
	if okJ then
		local limpo = string.gsub(json, "[^%w]", "")
		chave = string.sub(limpo, 1, 180)
	end
	local molde = moldes[chave]
	if not molde then
		molde = Visual.modeloDe(dados.e, dados.u)
		if not molde then
			return false
		end
		moldes[chave] = molde
		table.insert(ordemMoldes, chave)
		while #ordemMoldes > F.cena.modelosCache do
			local velha = table.remove(ordemMoldes, 1)
			if moldes[velha] then
				moldes[velha]:Destroy()
				moldes[velha] = nil
			end
		end
	end
	local gui = player:FindFirstChild("PlayerGui")
	if not gui then
		return false
	end
	local pasta = gui:FindFirstChild("FlagraModelos")
	if not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "FlagraModelos"
		pasta.Parent = gui
	end
	local nome = "M" .. HttpService:GenerateGUID(false):gsub("-", "")
	local copia = molde:Clone()
	copia.Name = nome
	copia.Parent = pasta
	task.delay(30, function()
		if copia.Parent then
			copia:Destroy() -- o cliente já copiou para a foto
		end
	end)
	return true, nome
end

function Flagra.iniciar()
	-- tudo que fala com os serviços da Roblox vai numa thread separada: no Studio sem jogo publicado o
	-- MemoryStore/MessagingService podem demorar muito para responder e travavam o Main (servidor não subia)
	task.spawn(function()
		pcall(function()
			local s = DataStoreService:GetDataStore("Flagra_" .. F.versao)
			s:GetAsync("teste")
			store = s
		end)
		if not store then
			warn("[Flagra] Sem DataStore: perfis e posts ficam só na memória deste servidor (modo de teste).")
		end
		print(("[Flagra] Rede social pronta (%s)."):format(if store then "mundial" else "modo de teste: só neste servidor"))
	end)
	task.spawn(function()
		pcall(function()
			local m = MemoryStoreService:GetSortedMap("FlagraRecentes_" .. F.versao)
			m:GetRangeAsync(Enum.SortDirection.Ascending, 1)
			mapa = m
		end)
	end)
	task.spawn(pcall, function()
		MessagingService:SubscribeAsync(TOPICO, function(msg)
			local d = msg.Data
			local quem = typeof(d) == "table" and typeof(d.para) == "number" and Players:GetPlayerByUserId(d.para)
			if quem and typeof(d.texto) == "string" then
				Remotes.FlagraAviso:FireClient(quem, string.sub(d.texto, 1, 120))
			end
		end)
	end)
	Remotes.Flagra.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false
		end
		local ok, a, b, c = pcall(f, player, arg)
		if not ok then
			warn("[Flagra] erro em", acao, a)
			return false, "Deu um erro. Tente de novo."
		end
		return a, b, c
	end
	Players.PlayerRemoving:Connect(function(player)
		esperas[player] = nil
		cachePerfil[player.UserId] = nil
		podeTexto[player.UserId] = nil
	end)
end

return Flagra
