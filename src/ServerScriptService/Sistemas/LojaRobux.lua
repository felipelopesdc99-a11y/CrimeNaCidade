--[[
	LOJA DE ROBUX (pedido do Felipe, 04/12/2026: "coisas para os players gastarem robux, pacote de armas, dinheiro
	por robux, mansão por robux, xp 2.0, vaga de gangue... carro/arma/casa exclusiva de robux... inventário protegido
	por 1 hora"). Lista e preços em Config.LojaRobux; a tela é Cliente/LojaRobuxUI.lua (botão 💎 LOJA).

	- GAME PASSES (Config.LojaRobux.passes): valem para sempre. Conferidos com UserOwnsGamePassAsync ao entrar e
	  quando a compra termina (PromptGamePassPurchaseFinished). Efeitos: atributos PassVIP (1,5× XP e dinheiro) / PassBolsa /
	  PassSemRatos (lidos por Etiquetas, Personagem e Assalto), carro exclusivo (Veiculos.adicionar), Mansão VIP
	  (Imoveis.darPorRobux) e arma exclusiva (devolvida a cada vez que nasce, se perdeu).
	- DEVELOPER PRODUCTS (Config.LojaRobux.produtos): ProcessReceipt. Cada recibo é guardado (DataStore
	  "LojaRobux_v1") para nunca entregar duas vezes. Dinheiro vai para o BANCO.
	- ALUGUEL dos exclusivos (Felipe: "comprar por 1 mês por um valor menor... 7 dias mínimo"): cada passe pode ter
	  `aluguel = { {dias, robux, id}, ... }`; cada opção é um developer product com chave "<passe>_<dias>d".
	  d.alugados[chavePasse] = os.time() de quando acaba (soma se alugar de novo, conta offline). Ativo = passe OU
	  aluguel no prazo. Quando acaba (laço a cada 30 s e ao entrar), o efeito sai: atributo, carro (Veiculos.remover),
	  arma (Inventario.removerArma + Armas.tirarFerramenta); a Mansão VIP alugada vence pelo próprio Imoveis (vence = fim).
	- Item com id = 0 (ainda não criado no Creator Hub): no Studio é "comprado" de graça na hora (teste);
	  no jogo publicado aparece "Em breve".
]]
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)
local Imoveis = require(ServerScriptService.Sistemas.Imoveis)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Protecao = require(ServerScriptService.Sistemas.Protecao)
local ServidoresVip = require(ServerScriptService.Sistemas.ServidoresVip)

local L = Config.LojaRobux
local LojaRobux = {}

local TESTE = RunService:IsStudio() and L.testeNoStudio == true
local MAX_RECIBOS = 60
local DIA = 86400

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("LojaRobux_v1")
end)

-- [Player] = { recibos = { id, ... }, passesTeste = { [chave] = true }, xpAte, protecaoAte, vagasPendentes, possui = {} }
local dados = {}
local porChave = {} -- [chave] = item (passe ou produto)
local passePorId = {} -- [gamePassId] = item
local produtoPorId = {} -- [productId] = item

for _, p in L.passes do
	p.passe = true
	porChave[p.chave] = p
	if p.id and p.id > 0 then
		passePorId[p.id] = p
	end
end
for _, p in L.produtos do
	porChave[p.chave] = p
	if p.id and p.id > 0 then
		produtoPorId[p.id] = p
	end
end
-- opções de aluguel dos passes = produtos "<passe>_<dias>d"
for _, p in L.passes do
	for _, op in p.aluguel or {} do
		local prod = {
			chave = ("%s_%dd"):format(p.chave, op.dias), nome = ("%s (%d dias)"):format(p.nome, op.dias),
			robux = op.robux, id = op.id, efeito = "aluguel", de = p, dias = op.dias,
			brinde = op.brinde, -- VIP anual: armas, proteção, munição e dinheiro entregues junto
		}
		porChave[prod.chave] = prod
		if prod.id and prod.id > 0 then
			produtoPorId[prod.id] = prod
		end
	end
end

------------------------------------------------------------------------ salvar / carregar
local function chave(player: Player): string
	return "j_" .. player.UserId
end

-- devolve true se gravou (ou se não há onde gravar: Studio sem DataStore)
local function salvar(player: Player): boolean
	local d = dados[player]
	if not d then
		return false
	end
	if not store then
		return true
	end
	if d.falhou then
		return false -- não carregou: gravar agora apagaria recibos, aluguéis e permanentes de verdade
	end
	local ok = false
	for tentativa = 1, 3 do
		ok = pcall(function()
			store:UpdateAsync(chave(player), function()
			return {
				recibos = d.recibos,
				passesTeste = d.passesTeste,
				xpAte = d.xpAte,
				protecaoAte = d.protecaoAte,
				vagasPendentes = d.vagasPendentes,
				alugados = d.alugados,
				permanentes = d.permanentes,
			}
			end)
		end)
		if ok then
			break
		end
		task.wait(tentativa * 2)
	end
	if not ok then
		warn("[LojaRobux] não salvou os dados de " .. player.Name)
	end
	return ok
end

-- lê o save da loja; se a Roblox falhar, tenta de novo e marca `falhou` (aí não grava nem entrega compra)
local function ler(player: Player): (boolean, any)
	if not store then
		return true, nil
	end
	for tentativa = 1, 5 do
		local ok, r = pcall(function()
			return store:GetAsync(chave(player))
		end)
		if ok then
			return true, r
		end
		if not player.Parent then
			return false, nil
		end
		task.wait(math.min(2 ^ tentativa, 8))
	end
	return false, nil
end

local function carregar(player: Player)
	local okLer, salvo = ler(player)
	if not player.Parent then
		return
	end
	salvo = if typeof(salvo) == "table" then salvo else {}
	local antes = dados[player]
	dados[player] = {
		falhou = not okLer,
		recibos = if typeof(salvo.recibos) == "table" then salvo.recibos else {},
		passesTeste = if TESTE and typeof(salvo.passesTeste) == "table" then salvo.passesTeste else {},
		xpAte = tonumber(salvo.xpAte) or 0,
		protecaoAte = tonumber(salvo.protecaoAte) or 0,
		vagasPendentes = tonumber(salvo.vagasPendentes) or 0,
		alugados = if typeof(salvo.alugados) == "table" then salvo.alugados else {},
		-- passes ganhos PARA SEMPRE por um kit (developer product não dá posse de game pass: fica guardado aqui)
		permanentes = if typeof(salvo.permanentes) == "table" then salvo.permanentes else {},
		possui = antes and antes.possui or {},
		vipUltimo = antes and antes.vipUltimo or os.clock(),
	}
	if not okLer then
		warn("[LojaRobux] não carregou os dados de " .. player.Name .. ": tenta de novo a cada 30 s")
		task.delay(30, function()
			if player.Parent and dados[player] and dados[player].falhou then
				carregar(player)
			end
		end)
	end
end

------------------------------------------------------------------------ passes
local function possui(player: Player, item): boolean
	local d = dados[player]
	if not d then
		return false
	end
	if d.possui[item.chave] or d.passesTeste[item.chave] or d.permanentes[item.chave] then
		return true
	end
	if item.id and item.id > 0 then
		local ok, tem = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.id)
		end)
		if ok and tem then
			d.possui[item.chave] = true
			return true
		end
	end
	return false
end

-- tem o passe OU um aluguel dele ainda no prazo
local function alugadoAte(player: Player, item): number
	local d = dados[player]
	local ate = d and tonumber(d.alugados[item.chave]) or 0
	return if ate > os.time() then ate else 0
end

local function ativo(player: Player, item): boolean
	return alugadoAte(player, item) > 0 or possui(player, item)
end

local ATRIBUTO = { vip = "PassVIP", xp2 = "PassXP2", bolsa = "PassBolsa", ratos = "PassSemRatos" }

-- espera os dados de carro e casa do jogador carregarem (Times faz isso logo que ele entra)
-- o Times já carregou o save dele? (Inventario.criar roda antes de Veiculos.carregar e Imoveis.carregar)
local function carregou(player: Player): boolean
	return player:GetAttribute("VeiculosComprados") ~= nil and player:GetAttribute("ImovelTipo") ~= nil
end

local function esperarCarregar(player: Player): boolean
	for _ = 1, 120 do
		if not player.Parent then
			return false
		end
		if carregou(player) then
			return true
		end
		task.wait(0.5)
	end
	return false
end

local function aplicarPasse(player: Player, item, avisar: boolean?)
	local efeito = item.efeito
	if ATRIBUTO[efeito] then
		player:SetAttribute(ATRIBUTO[efeito], true)
		if efeito == "bolsa" then
			Personagem.atualizar(player)
		end
	elseif efeito == "veiculo" then
		if not esperarCarregar(player) then
			return
		end
		-- o prazo fica GRAVADO NO CARRO (nil = para sempre): vencido, ele não volta nem com o jogador offline
		local ate = if possui(player, item) then nil else alugadoAte(player, item)
		if ate == 0 then
			return
		end
		if not Veiculos.tem(player, item.veiculo) or Veiculos.venceEm(player, item.veiculo) ~= ate then
			Veiculos.adicionar(player, item.veiculo, ate)
			task.spawn(Dados.salvar, player)
		end
	elseif efeito == "imovel" then
		if not esperarCarregar(player) then
			return
		end
		local ate = if possui(player, item) then nil else alugadoAte(player, item)
		if ate == 0 then
			return
		end
		-- muda se ainda não mora nela, se virou PARA SEMPRE (era alugada) ou se o aluguel ficou mais longo
		local mudar = player:GetAttribute("ImovelTipo") ~= item.imovel
			or (ate == nil and player:GetAttribute("ImovelComprado") ~= true)
			or (ate ~= nil and player:GetAttribute("ImovelComprado") ~= true and (player:GetAttribute("ImovelVence") or 0) < ate)
		if mudar then
			local ok, msg = Imoveis.darPorRobux(player, item.imovel, ate)
			if ok and avisar then
				Remotes.notificar(player, msg, Remotes.Cores.Verde)
			end
		end
	elseif efeito == "arma" then
		if not esperarCarregar(player) or not item.arma or not Config.Armas[item.arma] then
			return
		end
		-- o prazo fica GRAVADO NA ARMA (nil = para sempre): vencida, ela não volta nem com o jogador offline
		local ate = if possui(player, item) then nil else alugadoAte(player, item)
		if ate == 0 then
			return
		end
		if Inventario.venceEm(player, item.arma) ~= ate or not Inventario.temArma(player, item.arma) then
			Inventario.definirVence(player, item.arma, ate)
			if not Inventario.temArma(player, item.arma) then
				Inventario.adicionarArma(player, item.arma, item.raridade or "lendario")
			end
			task.spawn(Dados.salvar, player)
		end
		for _, lugar in { player:FindFirstChild("Backpack"), player.Character } do
			local tool = lugar and lugar:FindFirstChild(item.arma)
			if tool and tool:IsA("Tool") then
				tool:SetAttribute("VenceEm", ate) -- renovou: a contagem da barra acompanha
			end
		end
		Armas.darArma(player, item.arma) -- vai para a barra na hora (antes só aparecia ao renascer)
	end
	if avisar then
		Remotes.notificar(player, ("💎 %s ativado! Obrigado pela compra."):format(item.nome), Remotes.Cores.Verde)
	end
end

local function conferirPasses(player: Player)
	for _, item in L.passes do
		if ativo(player, item) then
			task.spawn(aplicarPasse, player, item, false)
		end
	end
end

-- aluguel acabou (e não tem o passe): tira o efeito
local function tirarPasse(player: Player, item)
	local efeito = item.efeito
	if ATRIBUTO[efeito] then
		player:SetAttribute(ATRIBUTO[efeito], nil)
		if efeito == "bolsa" then
			Personagem.atualizar(player)
		end
	elseif efeito == "veiculo" then
		Veiculos.remover(player, item.veiculo)
		task.spawn(Dados.salvar, player)
	elseif efeito == "arma" then
		Armas.tirarFerramenta(player, item.arma)
		Inventario.removerArma(player, item.arma)
		Inventario.enviar(player)
		task.spawn(Dados.salvar, player)
	end
	-- imóvel: o Imoveis vence sozinho (vence = fim do aluguel) e devolve a casa de antes
	Remotes.notificar(player, ("⏰ O aluguel de %s acabou. Renove na loja 💎."):format(item.nome), Remotes.Cores.Amarelo)
end

local function conferirAlugueis(player: Player)
	local d = dados[player]
	-- só depois que o save do jogador carregou: antes disso o Inventario/Veiculos ainda estão vazios, o item não
	-- seria tirado e depois voltaria com o save — para sempre (o laço de 30 s tenta de novo)
	if not d or not carregou(player) then
		return
	end
	local agora = os.time()
	for chaveP, ate in d.alugados do
		local item = porChave[chaveP]
		if not item or (tonumber(ate) or 0) <= agora then
			d.alugados[chaveP] = nil
			if item and not possui(player, item) then
				tirarPasse(player, item)
			end
		end
	end
end

-- 2ª garantia, pelo prazo gravado no PRÓPRIO item (Inventario.vence / Veiculos vence): tira o que venceu
local function limparItensVencidos(player: Player)
	if not carregou(player) then
		return
	end
	local mudou = false
	for _, nome in Inventario.limparVencidas(player) do
		Armas.tirarFerramenta(player, nome)
		local info = Config.Armas[nome]
		Remotes.notificar(player, ("⏰ O aluguel de %s acabou. Renove na loja 💎."):format(info and info.nome or nome), Remotes.Cores.Amarelo)
		mudou = true
	end
	for _, id in Veiculos.limparVencidos(player) do
		local info = Config.Veiculos[id]
		Remotes.notificar(player, ("⏰ O aluguel de %s acabou. Renove na loja 💎."):format(info and info.nome or id), Remotes.Cores.Amarelo)
		mudou = true
	end
	if mudou then
		task.spawn(Dados.salvar, player)
	end
end

------------------------------------------------------------------------ produtos
local function publicarTempos(player: Player)
	local d = dados[player]
	if not d then
		return
	end
	player:SetAttribute("XPBoostAte", d.xpAte)
	player:SetAttribute("InventarioProtegidoAte", d.protecaoAte)
end

local function tentarVagasPendentes(player: Player)
	local d = dados[player]
	while d and d.vagasPendentes > 0 and Faccoes.podeVagaRobux(player) do
		local ok, msg = Faccoes.vagaRobux(player)
		if not ok then
			break
		end
		d.vagasPendentes -= 1
		Remotes.notificar(player, msg, Remotes.Cores.Verde)
	end
end

-- aluga um passe por `dias` (soma no prazo que já tiver); devolve o fim. O prazo vai para o item (aplicarPasse).
local function alugar(player: Player, passe, dias: number): number
	local d = dados[player]
	local ate = math.max(tonumber(d.alugados[passe.chave]) or 0, os.time()) + dias * DIA
	if passe.efeito == "imovel" then
		local ok, msg = Imoveis.darPorRobux(player, passe.imovel, ate)
		if not ok then
			error("imóvel: " .. tostring(msg)) -- não entrega: a Roblox tenta de novo depois
		end
	end
	d.alugados[passe.chave] = ate
	if passe.efeito ~= "imovel" then
		task.spawn(aplicarPasse, player, passe, false)
	end
	return ate
end

-- pacote de armas (efeito "pacote" e brinde do VIP anual): armas, itens, colete/capacete e dinheiro no banco
local function entregarPacote(player: Player, pac)
	for _, arma in pac.armas or {} do
		if Config.Armas[arma] then
			if Inventario.adicionarArma(player, arma, pac.raridade) then
				Armas.darArma(player, arma) -- vai para a barra na hora (antes só aparecia ao renascer)
			else
				Armas.recriarArma(player, arma) -- já tinha na barra: a raridade pode ter melhorado
				Armas.darArma(player, arma) -- tinha só na mochila do celular (sem a ferramenta): vai para a barra
			end
		end
	end
	for id, pacotes in pac.itens or {} do
		local info = Config.Itens[id]
		if info then
			Inventario.adicionar(player, id, pacotes * (info.pacote or 1))
		end
	end
	for tipo, raridade in pac.protecao or {} do -- colete/capacete (fica o melhor que já tiver)
		Protecao.equipar(player, tipo, raridade)
	end
	if (pac.dinheiro or 0) > 0 then
		Dados.addDinheiro(player, pac.dinheiro)
	end
	Inventario.enviar(player)
	task.spawn(Dados.salvar, player)
end

-- entrega um produto; devolve uma mensagem para o jogador
local function aplicarProduto(player: Player, item): string
	local d = dados[player]
	local efeito = item.efeito
	if efeito == "dinheiro" then
		Dados.addDinheiro(player, item.valor)
		task.spawn(Dados.salvar, player)
		return ("💵 %s depositados no seu banco!"):format(item.nome)
	elseif efeito == "xpTempo" then
		d.xpAte = math.max(d.xpAte, os.time()) + item.segundos
		publicarTempos(player)
		return ("⭐ XP em dobro ativo por mais %d min!"):format(math.floor((d.xpAte - os.time()) / 60))
	elseif efeito == "protecaoTempo" then
		d.protecaoAte = math.max(d.protecaoAte, os.time()) + item.segundos
		publicarTempos(player)
		return ("🛡 Inventário protegido por mais %d min: ao morrer você não perde armas nem itens."):format(math.floor((d.protecaoAte - os.time()) / 60))
	elseif efeito == "vaga" then
		local ok, msg = Faccoes.vagaRobux(player)
		if ok then
			return msg
		end
		d.vagasPendentes += 1
		return "👥 Vaga guardada: entra na sua facção assim que você for líder de uma (" .. tostring(msg) .. ")"
	elseif efeito == "pacote" then
		entregarPacote(player, item)
		return ("🔫 %s entregue na sua mochila!"):format(item.nome)
	elseif efeito == "aluguel" then
		local passe = item.de
		local ate = alugar(player, passe, item.dias)
		if item.brinde then -- só o plano anual do VIP
			entregarPacote(player, item.brinde)
			return ("💎 %s ativo por %d dias + brinde entregue (armas, proteção, munição e $%d no banco)!"):format(
				passe.nome, math.ceil((ate - os.time()) / DIA), item.brinde.dinheiro or 0)
		end
		return ("💎 Aluguel de %s ativo! Faltam %d dias."):format(passe.nome, math.ceil((ate - os.time()) / DIA))
	elseif efeito == "kit" then
		-- a mansão primeiro: se ela não der, nada é entregue (a Roblox tenta o recibo de novo depois)
		local lista = table.clone(item.passes or {})
		table.sort(lista, function(a, b)
			return (porChave[a] and porChave[a].efeito == "imovel" and 0 or 1) < (porChave[b] and porChave[b].efeito == "imovel" and 0 or 1)
		end)
		for _, chaveP in lista do
			local passe = porChave[chaveP]
			if passe and passe.passe and not possui(player, passe) then
				if item.dias then
					alugar(player, passe, item.dias)
				else
					if passe.efeito == "imovel" then
						local ok, msg = Imoveis.darPorRobux(player, passe.imovel, nil)
						if not ok then
							error("imóvel: " .. tostring(msg))
						end
					end
					d.permanentes[passe.chave] = true
					d.possui[passe.chave] = true
					d.alugados[passe.chave] = nil
					task.spawn(aplicarPasse, player, passe, false)
				end
			end
		end
		return if item.dias then ("👑 %s ativo! Tudo seu por %d dias."):format(item.nome, item.dias)
			else ("👑 %s: tudo seu PARA SEMPRE!"):format(item.nome)
	elseif efeito == "imovel" then
		local ok, msg = Imoveis.darPorRobux(player, item.imovel)
		if ok then
			return msg
		end
		-- não dava para receber (já tinha): vira o valor do imóvel em dinheiro no banco
		local valor = Config.Imoveis.tipos[item.imovel].preco
		Dados.addDinheiro(player, valor)
		task.spawn(Dados.salvar, player)
		return ("🏠 %s. Você recebeu $%d no banco no lugar."):format(tostring(msg), valor)
	end
	return "Compra recebida."
end

-- Cópia dos recibos no save PRINCIPAL (Dados "RecibosLoja"): se a gravação do DataStore da loja falhar depois
-- do save principal e o jogador trocar de servidor, o outro servidor ainda sabe que aquela compra já foi entregue.
local recibosSave = {} -- [Player] = { id, ... } (lido do save principal pelo Times)

function LojaRobux.carregarRecibos(player: Player, lista)
	local l = {}
	if typeof(lista) == "table" then
		for _, r in lista do
			if typeof(r) == "string" then
				table.insert(l, r)
			end
		end
	end
	recibosSave[player] = l
end

local function jaRecebido(d, recibo: string, player: Player?): boolean
	if table.find(d.recibos, recibo) ~= nil then
		return true
	end
	local l = player and recibosSave[player]
	return l ~= nil and table.find(l, recibo) ~= nil
end

local function recibosParaSalvar(player: Player)
	local d = dados[player]
	local l = table.clone(recibosSave[player] or {})
	for _, r in (d and d.recibos) or {} do
		if not table.find(l, r) then
			table.insert(l, r)
		end
	end
	while #l > MAX_RECIBOS do
		table.remove(l, 1)
	end
	return l
end

local function guardarRecibo(d, recibo: string)
	table.insert(d.recibos, recibo)
	while #d.recibos > MAX_RECIBOS do
		table.remove(d.recibos, 1)
	end
end

local function processarRecibo(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local item = produtoPorId[info.ProductId]
	if not player or not item then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _ = 1, 40 do
		if dados[player] then
			break
		end
		task.wait(0.25)
	end
	local d = dados[player]
	if not d or d.falhou then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- a Roblox tenta de novo depois
	end
	-- espera o progresso dele carregar (o item entra no inventário/banco dele)
	for _ = 1, 60 do
		if player:GetAttribute("DadosProntos") or not player.Parent then
			break
		end
		task.wait(0.25)
	end
	if not player.Parent or not player:GetAttribute("DadosProntos") then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local recibo = tostring(info.PurchaseId)
	if not jaRecebido(d, recibo, player) then
		local ok, msg = pcall(aplicarProduto, player, item)
		if not ok then
			warn("[LojaRobux] erro ao entregar " .. item.chave .. ": " .. tostring(msg))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		guardarRecibo(d, recibo) -- na memória já conta como entregue (não entrega 2x neste servidor)
		Remotes.notificar(player, msg, Remotes.Cores.Verde)
	end
	-- só confirma para a Roblox depois que o progresso E o recibo estão gravados
	-- (se a gravação falhar, a Roblox chama de novo e aqui só tenta gravar outra vez)
	if not Dados.salvarAgora(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not salvar(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

------------------------------------------------------------------------ remote "LojaRobux"
-- confere antes de abrir a janela de compra da Roblox (para ninguém pagar por algo que não pode receber)
local function podeComprar(player: Player, item): (boolean, string?)
	if item.passe and possui(player, item) then
		return false, "Você já tem " .. item.nome .. "."
	end
	if item.efeito == "imovel" and item.passe then
		return Imoveis.podeRobux(player, item.imovel)
	end
	if item.efeito == "imovel" then
		local ok, motivo = Imoveis.podeRobux(player, item.imovel)
		if not ok then
			return false, motivo
		end
	end
	if item.efeito == "vaga" then
		return Faccoes.podeVagaRobux(player)
	end
	if item.efeito == "aluguel" then
		if possui(player, item.de) then
			return false, "Você já tem " .. item.de.nome .. " para sempre."
		end
		local d = dados[player]
		if (tonumber(d.alugados[item.de.chave]) or 0) - os.time() > 60 * DIA then
			return false, "Dá para alugar no máximo uns 90 dias adiantados."
		end
		if item.de.efeito == "imovel" then
			return Imoveis.podeRobux(player, item.de.imovel)
		end
		if item.de.efeito == "arma" and not (item.de.arma and Config.Armas[item.de.arma]) then
			return false, "Em breve."
		end
	end
	if item.efeito == "arma" and not (item.arma and Config.Armas[item.arma]) then
		return false, "Em breve."
	end
	if item.efeito == "kit" then
		local d = dados[player]
		local falta = 0
		for _, chaveP in item.passes or {} do
			local passe = porChave[chaveP]
			if passe and not possui(player, passe) then
				falta += 1
				if item.dias and (tonumber(d.alugados[chaveP]) or 0) - os.time() > 60 * DIA then
					return false, "Dá para alugar no máximo uns 90 dias adiantados (" .. passe.nome .. ")."
				end
				if passe.efeito == "imovel" then
					local ok, motivo = Imoveis.podeRobux(player, passe.imovel)
					if not ok then
						return false, motivo
					end
				end
			end
		end
		if falta == 0 then
			return false, "Você já tem tudo deste kit para sempre."
		end
	end
	return true, nil
end

local ACOES = {}

-- PREÇO DE VERDADE: com o item criado no Creator Hub (id > 0), o preço mostrado na loja é o de lá
-- (dá para mudar preço só no Creator Hub). [chave] = robux
local precoReal = {}

local function conferirIds()
	local faltam, porId = {}, {}
	for chaveItem, item in porChave do
		if not item.id or item.id <= 0 then
			table.insert(faltam, chaveItem)
		else
			local tipoId = (if item.passe then "passe:" else "produto:") .. item.id
			if porId[tipoId] then
				warn(("[LojaRobux] id %d repetido em %s e %s"):format(item.id, chaveItem, porId[tipoId]))
			end
			porId[tipoId] = chaveItem
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.id, if item.passe then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					precoReal[chaveItem] = info.PriceInRobux
					if info.PriceInRobux ~= item.robux then
						warn(("[LojaRobux] %s: Creator Hub cobra %d, Config diz %d (a loja mostra o do Creator Hub)"):format(chaveItem, info.PriceInRobux, item.robux))
					end
				elseif ok and info and info.IsForSale == false then
					warn("[LojaRobux] " .. chaveItem .. " está FORA DE VENDA no Creator Hub")
				elseif not ok then
					warn("[LojaRobux] não achei o id " .. item.id .. " de " .. chaveItem .. ": " .. tostring(info))
				end
			end)
		end
	end
	if #faltam > 0 and game.GameId ~= 0 then
		table.sort(faltam)
		warn(("[LojaRobux] %d itens sem id (aparecem \"EM BREVE\"): %s. Ver CLAUDE.md, \"IDs da loja de Robux\"."):format(#faltam, table.concat(faltam, ", ")))
	end
end

function ACOES.info(player: Player)
	local d = dados[player]
	if not d then
		return false, "Carregando..."
	end
	tentarVagasPendentes(player)
	local tem, alugados = {}, {}
	for _, item in L.passes do
		tem[item.chave] = possui(player, item)
		local ate = alugadoAte(player, item)
		alugados[item.chave] = if ate > 0 then ate else nil
	end
	return true, {
		possui = tem, alugados = alugados, xpAte = d.xpAte, protecaoAte = d.protecaoAte, agora = os.time(), teste = TESTE,
		precos = precoReal, servidorVip = ServidoresVip.ehVip(),
	}
end

-- SERVIDORES VIP (Sistemas/ServidoresVip.lua): entrar num servidor só de VIPs / voltar para um normal
function ACOES.servidorVip(player: Player)
	return ServidoresVip.entrar(player)
end

function ACOES.sairVip(player: Player)
	return ServidoresVip.sair(player)
end

function ACOES.comprar(player: Player, chaveItem)
	local item = typeof(chaveItem) == "string" and porChave[chaveItem]
	local d = dados[player]
	if not item or not d then
		return false, "Pedido inválido."
	end
	if d.falhou then
		return false, "A loja ainda está carregando os seus dados. Tente de novo em instantes."
	end
	local ok, motivo = podeComprar(player, item)
	if not ok then
		return false, motivo
	end
	if not item.id or item.id <= 0 then
		if not TESTE then
			return false, "Em breve!"
		end
		-- TESTE NO STUDIO: entrega na hora, sem Robux
		if item.passe then
			d.passesTeste[item.chave] = true
			d.possui[item.chave] = true
			task.spawn(aplicarPasse, player, item, true)
			salvar(player)
			return true, "(teste no Studio) " .. item.nome .. " liberado."
		end
		local okP, msg = pcall(aplicarProduto, player, item)
		if not okP then
			return false, tostring(msg)
		end
		salvar(player)
		Remotes.notificar(player, msg, Remotes.Cores.Verde)
		return true, "(teste no Studio) " .. msg
	end
	if item.passe then
		MarketplaceService:PromptGamePassPurchase(player, item.id)
	else
		MarketplaceService:PromptProductPurchase(player, item.id)
	end
	return true, nil
end

-- SUPORTE/TESTES: muda o fim do aluguel de um passe (os.time; 0 = acabar agora) e já confere.
-- Ex.: num Script temporário, require(Sistemas.LojaRobux).definirAluguel(player, "CarroOuro", 0)
function LojaRobux.definirAluguel(player: Player, chavePasse: string, ate: number)
	local d = dados[player]
	if not d or not porChave[chavePasse] then
		return false
	end
	d.alugados[chavePasse] = ate
	if porChave[chavePasse].efeito == "imovel" then
		Imoveis.encerrarAluguelRobux(player, ate)
	elseif ate > os.time() then
		aplicarPasse(player, porChave[chavePasse], false) -- grava o prazo novo no item
	end
	conferirAlugueis(player)
	limparItensVencidos(player)
	salvar(player)
	return true
end

------------------------------------------------------------------------ início
-- dono com certeza? true / false / nil (não deu para saber: a Roblox não respondeu)
local function donoCerteza(player: Player, item): boolean?
	local d = dados[player]
	if d and (d.possui[item.chave] or d.passesTeste[item.chave] or d.permanentes[item.chave]) then
		return true
	end
	if not item.id or item.id <= 0 then
		return false
	end
	local ok, tem = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.id)
	end)
	if not ok then
		return nil
	end
	if tem and d then
		d.possui[item.chave] = true
	end
	return tem
end

-- ao entrar: arma/carro EXCLUSIVO de Robux no save sem passe nem aluguel ativo (ex.: aluguel venceu e algo falhou)
-- é tirado. Só tira quando tem CERTEZA de que não é dono (se a Roblox não responder, deixa como está).
local function varrerExclusivos(player: Player)
	if not esperarCarregar(player) then
		return
	end
	if not dados[player] or dados[player].falhou then
		return -- sem os dados da loja não dá para saber o que é dele: não tira nada
	end
	for _, item in L.passes do
		if (item.efeito == "arma" or item.efeito == "veiculo") and alugadoAte(player, item) == 0 then
			local tem = if item.efeito == "arma" then Inventario.temArma(player, item.arma) else Veiculos.tem(player, item.veiculo)
			if tem and donoCerteza(player, item) == false then
				tirarPasse(player, item)
			end
		end
	end
end

local function aoEntrar(player: Player)
	carregar(player)
	publicarTempos(player)
	task.spawn(function()
		if esperarCarregar(player) then
			conferirAlugueis(player)
			limparItensVencidos(player)
			varrerExclusivos(player)
		end
	end)
	conferirPasses(player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		for _, item in L.passes do
			if item.efeito == "arma" and ativo(player, item) then
				aplicarPasse(player, item, false)
			end
		end
	end)
end

function LojaRobux.iniciar()
	task.spawn(conferirIds)
	ServidoresVip.iniciar()
	MarketplaceService.ProcessReceipt = processarRecibo
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passeId, comprou)
		local item = passePorId[passeId]
		if comprou and item and dados[player] then
			dados[player].possui[item.chave] = true
			aplicarPasse(player, item, true)
		end
	end)
	Remotes.LojaRobux.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false, "Pedido inválido."
		end
		local ok, msg = f(player, arg)
		if acao ~= "info" and msg and not ok then
			Remotes.notificar(player, msg, Remotes.Cores.Vermelho)
		end
		return ok, msg
	end
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		task.spawn(aoEntrar, p)
	end
	Dados.registrar("RecibosLoja", recibosParaSalvar)
	Players.PlayerRemoving:Connect(function(p)
		salvar(p)
		dados[p] = nil
		task.delay(30, function() -- o save principal monta o pacote na saída; depois disso pode limpar
			if not p.Parent then
				recibosSave[p] = nil
			end
		end)
	end)
	game:BindToClose(function()
		local faltam = 0
		for _, p in Players:GetPlayers() do
			faltam += 1
			task.spawn(function()
				salvar(p)
				faltam -= 1
			end)
		end
		local t = os.clock()
		while faltam > 0 and os.clock() - t < 20 do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in Players:GetPlayers() do
				conferirAlugueis(p)
				limparItensVencidos(p)
			end
		end
	end)
	local nAlugueis = 0
	for _, item in porChave do
		if item.efeito == "aluguel" then
			nAlugueis += 1
		end
	end
	print(("[LojaRobux] %d passes, %d produtos e %d opções de aluguel%s."):format(#L.passes, #L.produtos, nAlugueis, if TESTE then " (teste no Studio: id 0 = grátis)" else ""))
end

return LojaRobux
