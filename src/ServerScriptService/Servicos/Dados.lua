--[[
	SALVAR E CARREGAR o progresso do jogador (DataStore Config.NomeDataStore, chave "jogador_<UserId>"):
	- Dinheiro do banco (seguro) — aparece no placar como "Banco"
	- Inventário (armas, munição, itens) e dinheiro sujo da bolsa (sair do jogo guarda o que está com você; morrer, não)
	- tudo que os outros módulos registram com Dados.registrar(nome, exportar)

	PRONTO PARA O JOGO ONLINE (05/12/2026, Felipe: "quero lançar o jogo"):
	- TRAVA DE SESSÃO: o save guarda `_sessao = { job = JobId do servidor, em = os.time() }`. Ao entrar, se outro
	  servidor ainda está com a trava (ex.: trocou de servidor rápido e o outro ainda não terminou de salvar), espera ele
	  soltar. Assim ninguém duplica itens trocando de servidor e um servidor velho não grava por cima do novo.
	  Trava velha (servidor que caiu) vence em TRAVA_VENCE segundos; o salvamento automático renova a trava.
	- CARREGAR FALHOU (a Roblox fora do ar): tenta de novo algumas vezes e, se não der, tira o jogador com um aviso.
	  NUNCA salva por cima de um progresso que não foi carregado (antes: começava com $0 e apagava o save de verdade).
	- Dados.salvar(player) junta os pedidos: no máximo 1 gravação a cada ESPACO segundos por jogador (limite da Roblox).
	- Ao sair / servidor fechar: salva na hora e solta a trava; ao fechar, todos ao mesmo tempo (o servidor tem 30 s).
	- No Studio sem "Acesso às APIs" funciona só na memória (não salva), como antes.
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Personagem = require(ServerScriptService.Servicos.Personagem)

local Dados = {}
local cache = {} -- [Player] = { Dinheiro }
local extras = {} -- outros módulos registram o que querem salvar (ex.: missões)
local carregado = {} -- [Player] = true quando o save veio certo E todos os módulos carregaram (só então pode gravar)
local comTrava = {} -- [Player] = true enquanto este servidor segura a trava de sessão dele
local gravando = {} -- [Player] = true durante uma gravação
local pendente = {} -- [Player] = true se pediram para salvar durante a espera
local ultima = {} -- [Player] = os.clock() da última gravação
local saiu = {} -- [Player] = true depois do salvamento final (não grava mais)

local ESPACO = 7 -- s entre gravações do mesmo jogador (a Roblox aceita 1 a cada 6 s por chave)
local TRAVA_VENCE = 180 -- s: trava mais velha que isso é de um servidor que caiu
local AUTOSALVAR = 60 -- s (também renova a trava)
local TENTATIVAS = 6

-- registrar("Missoes", function(player) return ... end)
function Dados.registrar(nome: string, exportar)
	extras[nome] = exportar
end

local store = nil
local semApi = false -- Studio sem acesso às APIs: só memória
pcall(function()
	store = DataStoreService:GetDataStore(Config.NomeDataStore)
end)

-- (testes no Studio) troca o DataStore por um falso que imita UpdateAsync
function Dados._usarStore(falso)
	store = falso
	semApi = false
end

local avisou = false
local function avisarSemSalvar(erro)
	if avisou then
		return
	end
	avisou = true
	warn("[Dados] Não foi possível usar o DataStore (" .. tostring(erro) .. ").")
	warn("[Dados] No Studio: Configurações do jogo > Segurança > 'Permitir acesso do Studio aos serviços de API'. Sem isso o progresso não é salvo.")
end

local function chave(player: Player)
	return "jogador_" .. player.UserId
end

local function erroDeAcesso(erro): boolean
	local s = tostring(erro)
	return s:find("403") ~= nil or s:find("API Services") ~= nil or s:find("Studio") ~= nil or s:find("publish") ~= nil
end

local function criarPlacar(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local banco = Instance.new("IntValue")
	banco.Name = "Banco"
	banco.Value = cache[player].Dinheiro
	banco.Parent = leaderstats
	leaderstats.Parent = player
end

-- lê o save e PEGA A TRAVA (UpdateAsync). Devolve ok, save (nil = jogador novo), motivo
local function lerComTrava(player: Player)
	local k = chave(player)
	local ultimoErro = nil
	for tentativa = 1, TENTATIVAS do
		if not player.Parent then
			return false, nil, "saiu"
		end
		local travado = false
		local ok, resultado = pcall(function()
			return store:UpdateAsync(k, function(atual)
				if typeof(atual) ~= "table" then
					atual = {} -- jogador novo
				end
				local s = atual._sessao
				if typeof(s) == "table" and s.job ~= game.JobId and os.time() - (tonumber(s.em) or 0) < TRAVA_VENCE then
					travado = true
					return nil -- não grava: outro servidor ainda está com ele
				end
				travado = false
				atual._sessao = { job = game.JobId, em = os.time() }
				return atual
			end)
		end)
		if ok and not travado then
			local salvo = if typeof(resultado) == "table" then resultado else nil
			-- save "vazio" (só a trava) = jogador novo
			if salvo and next(salvo) == "_sessao" and next(salvo, "_sessao") == nil then
				salvo = nil
			end
			return true, salvo
		end
		if not ok then
			ultimoErro = resultado
			if erroDeAcesso(resultado) and RunService:IsStudio() then
				return false, nil, "semApi", resultado
			end
			task.wait(math.min(2 ^ tentativa, 10))
		else
			ultimoErro = "travado por outro servidor"
			task.wait(6) -- o outro servidor está salvando: espera ele soltar
		end
	end
	return false, nil, "falhou", ultimoErro
end

-- solta a trava sem gravar o resto (jogador saiu antes de terminar de carregar)
local function soltarTrava(player: Player)
	comTrava[player] = nil
	pcall(function()
		store:UpdateAsync(chave(player), function(atual)
			if typeof(atual) ~= "table" then
				return nil
			end
			local s = atual._sessao
			if typeof(s) ~= "table" or s.job ~= game.JobId then
				return nil
			end
			atual._sessao = nil
			return atual
		end)
	end)
end

-- carrega e devolve o que estava salvo (para o inventário e a bolsa). Pode demorar alguns segundos.
-- Devolve nil também quando o jogador não pode jogar (saiu ou foi tirado): confira Dados.pronto(player) depois.
-- Quem chama tem de chamar Dados.liberar(player) quando TODOS os módulos tiverem carregado.
function Dados.carregar(player: Player)
	local salvo = nil
	if store and not semApi then
		local ok, s, motivo, erro = lerComTrava(player)
		if ok then
			if not player.Parent then
				soltarTrava(player) -- saiu enquanto carregava
				return nil
			end
			salvo = s
			comTrava[player] = true
		elseif motivo == "saiu" then
			return nil
		elseif motivo == "semApi" then
			semApi = true
			avisarSemSalvar(erro)
		else
			warn(("[Dados] Não carregou o save de %s: %s"):format(player.Name, tostring(erro)))
			if not RunService:IsStudio() then
				player:Kick("Não conseguimos carregar o seu progresso agora (nada foi perdido). Entre de novo em 1 minuto.")
				return nil
			end
			avisarSemSalvar(erro)
		end
	else
		avisarSemSalvar("sem DataStore")
	end

	cache[player] = { Dinheiro = (salvo and tonumber(salvo.Dinheiro)) or Config.DinheiroInicial }
	criarPlacar(player)
	return salvo
end

-- já leu o save (os módulos podem carregar)
function Dados.pronto(player: Player): boolean
	return cache[player] ~= nil
end

-- todos os módulos carregaram: a partir de agora pode gravar e o jogador pode nascer (atributo DadosProntos)
function Dados.liberar(player: Player)
	if not cache[player] or not player.Parent then
		return
	end
	carregado[player] = comTrava[player] or nil
	player:SetAttribute("DadosProntos", true)
end

function Dados.getDinheiro(player: Player): number
	local d = cache[player]
	return d and d.Dinheiro or 0
end

function Dados.addDinheiro(player: Player, valor: number)
	local d = cache[player]
	if not d then
		return
	end
	d.Dinheiro = math.max(0, math.floor(d.Dinheiro + valor))
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Banco")
	if v then
		v.Value = d.Dinheiro
	end
end

local function montarPacote(player: Player)
	local d = cache[player]
	local pacote = {
		Dinheiro = d.Dinheiro,
		Inventario = Inventario.exportar(player),
		Sujo = player:GetAttribute("Bolsa") or 0,
		SujoGuardado = player:GetAttribute("SujoGuardado") or 0,
		Habilidades = Habilidades.exportar(player),
		Personagem = Personagem.exportar(player),
	}
	for nome, exportar in extras do
		local ok, v = pcall(exportar, player)
		if ok then
			pacote[nome] = v
		else
			warn("[Dados] erro ao exportar " .. nome .. ": " .. tostring(v))
		end
	end
	return pacote
end

-- grava agora (espera terminar). soltar = solta a trava (saindo). Devolve true se gravou.
-- pronto = pacote já montado (ao sair, montado ANTES de esperar: os outros módulos apagam os dados dele logo)
local function gravar(player: Player, soltar: boolean, pronto): boolean
	if not cache[player] or not store or not carregado[player] then
		return false
	end
	local okPacote, pacote = true, pronto
	if not pacote then
		okPacote, pacote = pcall(montarPacote, player)
	end
	if not okPacote then
		warn("[Dados] erro ao montar o save de " .. player.Name .. ": " .. tostring(pacote))
		return false
	end
	pacote._sessao = if soltar then nil else { job = game.JobId, em = os.time() }
	gravando[player] = true
	local perdeuTrava = false
	local ok, erro = false, nil
	for tentativa = 1, 3 do
		ok, erro = pcall(function()
			store:UpdateAsync(chave(player), function(atual)
				local s = typeof(atual) == "table" and atual._sessao
				if typeof(s) == "table" and s.job ~= game.JobId then
					perdeuTrava = true
					return nil -- outro servidor pegou o jogador: NÃO grava por cima
				end
				return pacote
			end)
		end)
		if ok then
			break
		end
		task.wait(tentativa * 2)
	end
	gravando[player] = nil
	ultima[player] = os.clock()
	if perdeuTrava then
		warn("[Dados] " .. player.Name .. " está em outro servidor: este não grava mais.")
		carregado[player] = nil
		comTrava[player] = nil
		return false
	end
	if ok and soltar then
		comTrava[player] = nil
	end
	if not ok then
		avisarSemSalvar(erro)
	end
	return ok
end

-- pede para salvar (junta pedidos seguidos: no máximo 1 gravação a cada ESPACO s)
-- (06/12/2026) Antes, um pedido feito DURANTE uma gravação marcava `pendente` sem agendar nada: a marca nunca saía
-- e o salvamento automático daquele jogador parava (só voltava ao sair ou comprar com Robux), e a trava de sessão
-- deixava de ser renovada. Agora todo pedido marcado tem uma espera agendada que grava.
function Dados.salvar(player: Player)
	if not carregado[player] or saiu[player] then
		return
	end
	if pendente[player] then
		return -- já tem uma gravação agendada: ela leva o estado mais novo
	end
	if not gravando[player] and ESPACO - (os.clock() - (ultima[player] or -math.huge)) <= 0 then
		gravar(player, false)
		return
	end
	pendente[player] = true
	task.spawn(function()
		while true do
			while gravando[player] do
				task.wait(0.2)
			end
			local falta = ESPACO - (os.clock() - (ultima[player] or -math.huge))
			if falta <= 0 then
				break
			end
			task.wait(falta)
		end
		-- salvarAgora / salvarFinal limpam `pendente` quando já gravaram: aí não precisa gravar de novo
		if pendente[player] and not saiu[player] then
			pendente[player] = nil
			gravar(player, false)
		end
	end)
end

-- salva já (compra com Robux: só confirma a compra depois que o progresso está gravado). Devolve true se gravou.
function Dados.salvarAgora(player: Player): boolean
	if not store or semApi or (RunService:IsStudio() and not comTrava[player]) then
		return true -- Studio sem API: não há onde gravar
	end
	while gravando[player] do
		task.wait(0.2)
	end
	pendente[player] = nil
	return gravar(player, false)
end

-- quantos salvamentos finais estão em andamento (o BindToClose espera todos terminarem)
local finaisEmAndamento = 0

local function salvarFinal(player: Player)
	if saiu[player] then
		return
	end
	saiu[player] = true
	pendente[player] = nil
	finaisEmAndamento += 1
	local okTudo, erro = pcall(function()
		local pacote = nil
		if carregado[player] and cache[player] then
			local ok, p = pcall(montarPacote, player) -- agora, antes de qualquer espera
			pacote = ok and p or nil
		end
		while gravando[player] do
			task.wait(0.2)
		end
		if carregado[player] and pacote then
			gravar(player, true, pacote)
		elseif comTrava[player] then
			soltarTrava(player) -- leu o save mas não chegou a jogar: só devolve a trava
		end
	end)
	finaisEmAndamento -= 1
	if not okTudo then
		warn("[Dados] erro no salvamento final de " .. player.Name .. ": " .. tostring(erro))
	end
end

function Dados.iniciar()
	Players.PlayerRemoving:Connect(function(player)
		salvarFinal(player)
		cache[player] = nil
		carregado[player] = nil
		comTrava[player] = nil
		ultima[player] = nil
		saiu[player] = nil
		Inventario.remover(player)
		Habilidades.remover(player)
		Personagem.remover(player)
	end)

	game:BindToClose(function()
		-- todos ao mesmo tempo (o servidor tem 30 s para fechar)
		-- (06/12/2026) Quando o servidor fecha, a Roblox também tira os jogadores, e o PlayerRemoving pode começar
		-- o salvamento antes deste BindToClose. Antes, aqui o salvarFinal voltava na hora (já tinha começado) e o
		-- servidor podia fechar no meio da gravação. Agora espera TODOS os salvamentos finais, de onde vierem.
		for _, p in Players:GetPlayers() do
			task.spawn(salvarFinal, p)
		end
		local t = os.clock()
		while finaisEmAndamento > 0 and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end)

	-- salvamento automático (também renova a trava de sessão)
	task.spawn(function()
		while true do
			task.wait(AUTOSALVAR)
			for _, p in Players:GetPlayers() do
				task.spawn(Dados.salvar, p)
				task.wait(0.1)
			end
		end
	end)
end

return Dados
