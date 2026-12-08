--[[
	LOJAS: cada balcão do mapa vende o que está em Config.Lojas
	(loja de armas, conveniência do posto, restaurante, concessionária). Paga com o dinheiro do BANCO.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)
local Protecao = require(ServerScriptService.Sistemas.Protecao)

local Loja = {}
local DISTANCIA_LOJA = 25
local balcoes = {}

local function vende(lojaId: string, tipo: string, id: string?): boolean
	local loja = Config.Lojas[lojaId]
	if not loja then
		return false
	end
	for _, p in loja.produtos do
		if p.tipo == tipo and (tipo == "colete" or tipo == "capacete" or tipo == "conserto" or p.id == id) then
			return true
		end
	end
	return false
end

-- "RARO" / "ÉPICO"... e a cor para o aviso do sorteio
local function nomeRaridade(r: string): string
	return string.upper((Config.Raridades[r] or Config.Raridades.comum).nome)
end

-- aviso colorido quando o sorteio sai acima de comum
local function avisarSorteio(player: Player, r: string, oQue: string)
	if r ~= "comum" then
		local info = Config.Raridades[r]
		Remotes.notificar(player, ("🎲 SAIU %s! %s"):format(nomeRaridade(r), oQue), info and info.cor or Remotes.Cores.Amarelo)
	end
end

local lojaAtual = nil -- loja do pedido que está sendo atendido (para o cobrar saber se aceita dinheiro sujo)

local function cobrar(player: Player, preco: number): boolean
	local loja = lojaAtual and Config.Lojas[lojaAtual]
	preco = Config.precoLoja(lojaAtual, preco) -- mercado negro: mais caro
	if loja and loja.soSujo then
		-- mercado negro: SÓ dinheiro sujo
		local sujo = Estado.getBolsa(player)
		if sujo < preco then
			return false
		end
		Estado.setBolsa(player, sujo - preco)
		return true
	end
	if loja and loja.pagaSujo then
		-- fornecedor de contrabando: primeiro o dinheiro SUJO da bolsa, o que faltar sai do banco
		local sujo = Estado.getBolsa(player)
		local doSujo = math.min(sujo, preco)
		if Dados.getDinheiro(player) < preco - doSujo then
			return false
		end
		Estado.setBolsa(player, sujo - doSujo)
		if preco - doSujo > 0 then
			Dados.addDinheiro(player, -(preco - doSujo))
		end
		return true
	end
	if Dados.getDinheiro(player) < preco then
		return false
	end
	Dados.addDinheiro(player, -preco)
	return true
end

-- balcão montado por código depois do Loja.iniciar (ex.: bancas das comunidades, Contrabando.lua)
function Loja.registrarBalcao(lojaId: string, balcao: BasePart, prompt: ProximityPrompt?)
	balcoes[lojaId] = balcao
	if prompt then
		prompt.Triggered:Connect(function(player)
			Remotes.AbrirLoja:FireClient(player, lojaId)
		end)
	end
end

function Loja.iniciar()
	for lojaId, info in Config.Lojas do
		if info.semBalcao then
			continue -- montado por código (Loja.registrarBalcao)
		end
		local balcao = workspace:FindFirstChild(lojaId, true)
		if not balcao or not balcao:IsA("BasePart") then
			warn("[Loja] Balcão não encontrado no mapa:", lojaId)
			continue
		end
		balcoes[lojaId] = balcao
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Comprar"
		prompt.ObjectText = info.titulo
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = balcao
		prompt.Triggered:Connect(function(player)
			Remotes.AbrirLoja:FireClient(player, lojaId)
		end)
	end

	Remotes.Comprar.OnServerInvoke = function(player, lojaId, tipo, id)
		if typeof(lojaId) ~= "string" or typeof(tipo) ~= "string" then
			return false, "Pedido inválido."
		end
		if id ~= nil and typeof(id) ~= "string" then
			return false, "Pedido inválido."
		end
		local balcao = balcoes[lojaId]
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not balcao or not raiz or (raiz.Position - balcao.Position).Magnitude > DISTANCIA_LOJA then
			return false, "Você precisa estar no balcão."
		end
		if not vende(lojaId, tipo, id) then
			return false, "Esta loja não vende isso."
		end
		lojaAtual = lojaId -- (o atendimento abaixo não espera nada: o cobrar lê isso na hora)
		local semDinheiro = if Config.Lojas[lojaId].soSujo then "Dinheiro SUJO insuficiente (aqui só aceita sujo)."
			elseif Config.Lojas[lojaId].pagaSujo then "Dinheiro insuficiente (sujo + banco)."
			else "Dinheiro insuficiente no banco."

		if tipo == "colete" or tipo == "capacete" then
			local chave = if tipo == "colete" then "Colete" else "Capacete"
			local cfg = if tipo == "colete" then Config.Colete else Config.Capacete
			if not cobrar(player, cfg.preco) then
				return false, semDinheiro
			end
			local sorteio = Inventario.sortearRaridade()
			local fica = Protecao.equipar(player, chave, sorteio)
			avisarSorteio(player, sorteio, chave .. " " .. string.lower(nomeRaridade(sorteio)))
			task.spawn(Dados.salvar, player)
			if sorteio ~= fica then
				return true, ("Saiu %s, mas o seu é %s: ficou o melhor (cheio de novo)."):format(nomeRaridade(sorteio), nomeRaridade(fica))
			end
			return true, ("%s %s equipado!"):format(chave, nomeRaridade(fica))
		elseif tipo == "arma" then
			local info = Config.Armas[id]
			local jaTem = Inventario.temArma(player, id)
			if jaTem and Inventario.raridade(player, id) == "lendario" then
				return false, "A sua já é LENDÁRIA."
			end
			if not cobrar(player, info.preco) then
				return false, semDinheiro
			end
			local sorteio = Inventario.sortearRaridade()
			local nome = info.nome or id
			avisarSorteio(player, sorteio, nome .. " " .. string.lower(nomeRaridade(sorteio)))
			if jaTem then
				-- comprar de novo: sorteia outra vez e fica com a melhor
				local fica, melhorou = Inventario.definirRaridade(player, id, sorteio)
				if melhorou then
					Armas.recriarArma(player, id)
				end
				task.spawn(Dados.salvar, player)
				return true, if melhorou then ("%s agora é %s!"):format(nome, nomeRaridade(fica))
					else ("Saiu %s. A sua continua %s."):format(nomeRaridade(sorteio), nomeRaridade(fica))
			end
			Inventario.adicionarArma(player, id, sorteio)
			Armas.darArma(player, id)
			Missoes.registrar(player, "compraArma", 1)
			task.spawn(Dados.salvar, player)
			return true, ("%s %s comprada! Não esqueça a munição."):format(nome, nomeRaridade(sorteio))
		elseif tipo == "item" then
			local info = Config.Itens[id]
			if info.max and Inventario.qtd(player, id) + (info.pacote or 1) > info.max then
				return false, ("Você só pode carregar %d de %s."):format(info.max, info.nome)
			end
			if not cobrar(player, info.preco) then
				return false, semDinheiro
			end
			if info.tipo == "acessorio" then
				local sorteio = Inventario.sortearRaridade()
				local antes = Inventario.raridade(player, id)
				Inventario.adicionar(player, id, info.pacote or 1, sorteio)
				avisarSorteio(player, sorteio, info.nome .. " " .. string.lower(nomeRaridade(sorteio)))
				local fica = Inventario.raridade(player, id)
				if fica ~= antes and Armas.acessorioMudou then
					Armas.acessorioMudou(player, id) -- remonta as armas que usam esse acessório
				end
				task.spawn(Dados.salvar, player)
				return true, ("%s %s no inventário (instale no app Mochila)."):format(info.nome, nomeRaridade(fica))
			end
			Inventario.adicionar(player, id, info.pacote or 1)
			return true, ("%s x%d no inventário (tecla TAB)."):format(info.nome, info.pacote or 1)
		elseif tipo == "conserto" then
			-- CONSERTO (Config.Durabilidade): id = arma do jogador; volta a 100% e conta +1 conserto
			if not id or not Config.Armas[id] or not Inventario.temArma(player, id) then
				return false, "Você não tem essa arma."
			end
			if Config.armaInquebravel(id) then
				return false, "Essa arma nunca gasta."
			end
			local frac, consertos = Inventario.durabilidade(player, id)
			if frac >= 1 then
				return false, "Essa arma está nova."
			end
			if consertos >= Config.Durabilidade.maxConsertos then
				return false, "Essa arma não tem mais conserto."
			end
			if not cobrar(player, Config.precoConserto(id)) then
				return false, semDinheiro
			end
			Inventario.consertar(player, id)
			Armas.recriarArma(player, id) -- a ferramenta volta a 100% (mantém as balas)
			task.spawn(Dados.salvar, player)
			local nome = Config.Armas[id].nome or id
			return true, ("🔧 %s consertada (conserto %d de %d)."):format(nome, consertos + 1, Config.Durabilidade.maxConsertos)
		elseif tipo == "caixa" then
			-- CAIXA DE ARMAS: sorteia a arma (Config.chancesCaixa) e depois a raridade, como numa compra
			local caixa = Config.CaixasArmas[id]
			if type(caixa) ~= "table" then
				return false, "Pedido inválido."
			end
			if not cobrar(player, caixa.preco) then
				return false, semDinheiro
			end
			local lista = Config.chancesCaixa(id)
			local n = Random.new():NextNumber(0, 100)
			local arma = lista[#lista] and lista[#lista].arma
			for _, e in lista do
				n -= e.chance
				if n <= 0 then
					arma = e.arma
					break
				end
			end
			local info = Config.Armas[arma]
			local nome = info.nome or arma
			local sorteio = Inventario.sortearRaridade()
			local fogo = info.tipo ~= "branca"
			Remotes.notificar(player, ("%s %s: saiu %s %s!"):format(caixa.emoji, caixa.nome, nome, nomeRaridade(sorteio)),
				if fogo or sorteio ~= "comum" then (Config.Raridades[sorteio] or Config.Raridades.comum).cor else Remotes.Cores.Verde)
			if fogo then
				Remotes.notificarTodos(("🎁 %s tirou %s numa %s!"):format(NomeJogador.de(player), nome, caixa.nome), Remotes.Cores.Amarelo)
			end
			if Inventario.temArma(player, arma) then
				local fica, melhorou = Inventario.definirRaridade(player, arma, sorteio)
				if melhorou then
					Armas.recriarArma(player, arma)
				end
				task.spawn(Dados.salvar, player)
				return true, if melhorou then ("Saiu %s: a sua agora é %s!"):format(nome, nomeRaridade(fica))
					else ("Saiu %s %s (você já tinha: ficou a %s)."):format(nome, nomeRaridade(sorteio), nomeRaridade(fica))
			end
			Inventario.adicionarArma(player, arma, sorteio)
			Armas.darArma(player, arma)
			task.spawn(Dados.salvar, player)
			return true, ("Saiu %s %s! Já está na sua barra."):format(nome, nomeRaridade(sorteio))
		elseif tipo == "veiculo" then
			local info = Config.Veiculos[id]
			if Veiculos.tem(player, id) then
				return false, "Você já tem esse veículo."
			end
			if not cobrar(player, info.preco) then
				return false, semDinheiro
			end
			Veiculos.adicionar(player, id)
			task.spawn(Dados.salvar, player)
			return true, info.nome .. " é seu! Chame pelo app 🚗 Garagem do celular (TAB)."
		end
		return false, "Pedido inválido."
	end
end

return Loja
