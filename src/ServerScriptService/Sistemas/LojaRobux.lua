--[[
	LOJA DE ROBUX (pedido do Felipe, 04/12/2026: "coisas para os players gastarem robux, pacote de armas, dinheiro
	por robux, mansão por robux, xp 2.0, vaga de gangue... carro/arma/casa exclusiva de robux... inventário protegido
	por 1 hora"). Lista e preços em Config.LojaRobux; a tela é Cliente/LojaRobuxUI.lua (botão 💎 LOJA).

	- GAME PASSES (Config.LojaRobux.passes): valem para sempre. Conferidos com UserOwnsGamePassAsync ao entrar e
	  quando a compra termina (PromptGamePassPurchaseFinished). Efeitos: atributos PassVIP / PassXP2 / PassBolsa /
	  PassSemRatos (lidos por Etiquetas, Personagem e Assalto), carro exclusivo (Veiculos.adicionar), Mansão VIP
	  (Imoveis.darPorRobux) e arma exclusiva (devolvida a cada vez que nasce, se perdeu).
	- DEVELOPER PRODUCTS (Config.LojaRobux.produtos): ProcessReceipt. Cada recibo é guardado (DataStore
	  "LojaRobux_v1") para nunca entregar duas vezes. Dinheiro vai para o BANCO.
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

local L = Config.LojaRobux
local LojaRobux = {}

local TESTE = RunService:IsStudio() and L.testeNoStudio == true
local MAX_RECIBOS = 60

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

------------------------------------------------------------------------ salvar / carregar
local function chave(player: Player): string
	return "j_" .. player.UserId
end

local function salvar(player: Player)
	local d = dados[player]
	if not d or not store then
		return
	end
	pcall(function()
		store:UpdateAsync(chave(player), function()
			return {
				recibos = d.recibos,
				passesTeste = d.passesTeste,
				xpAte = d.xpAte,
				protecaoAte = d.protecaoAte,
				vagasPendentes = d.vagasPendentes,
			}
		end)
	end)
end

local function carregar(player: Player)
	local salvo = nil
	if store then
		local ok, r = pcall(function()
			return store:GetAsync(chave(player))
		end)
		if ok then
			salvo = r
		end
	end
	salvo = if typeof(salvo) == "table" then salvo else {}
	dados[player] = {
		recibos = if typeof(salvo.recibos) == "table" then salvo.recibos else {},
		passesTeste = if TESTE and typeof(salvo.passesTeste) == "table" then salvo.passesTeste else {},
		xpAte = tonumber(salvo.xpAte) or 0,
		protecaoAte = tonumber(salvo.protecaoAte) or 0,
		vagasPendentes = tonumber(salvo.vagasPendentes) or 0,
		possui = {},
		vipUltimo = os.clock(),
	}
end

------------------------------------------------------------------------ passes
local function possui(player: Player, item): boolean
	local d = dados[player]
	if not d then
		return false
	end
	if d.possui[item.chave] or d.passesTeste[item.chave] then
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

local ATRIBUTO = { vip = "PassVIP", xp2 = "PassXP2", bolsa = "PassBolsa", ratos = "PassSemRatos" }

-- espera os dados de carro e casa do jogador carregarem (Times faz isso logo que ele entra)
local function esperarCarregar(player: Player): boolean
	for _ = 1, 120 do
		if not player.Parent then
			return false
		end
		if player:GetAttribute("VeiculosComprados") ~= nil and player:GetAttribute("ImovelTipo") ~= nil then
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
		if esperarCarregar(player) and not Veiculos.tem(player, item.veiculo) then
			Veiculos.adicionar(player, item.veiculo)
			task.spawn(Dados.salvar, player)
		end
	elseif efeito == "imovel" then
		if esperarCarregar(player) and player:GetAttribute("ImovelTipo") ~= item.imovel then
			local ok, msg = Imoveis.darPorRobux(player, item.imovel)
			if ok and avisar then
				Remotes.notificar(player, msg, Remotes.Cores.Verde)
			end
		end
	elseif efeito == "arma" then
		if item.arma and Config.Armas[item.arma] and not Inventario.temArma(player, item.arma) then
			Inventario.adicionarArma(player, item.arma, item.raridade or "lendario")
		end
	end
	if avisar then
		Remotes.notificar(player, ("💎 %s ativado! Obrigado pela compra."):format(item.nome), Remotes.Cores.Verde)
	end
end

local function conferirPasses(player: Player)
	for _, item in L.passes do
		if possui(player, item) then
			task.spawn(aplicarPasse, player, item, false)
		end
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
		for _, arma in item.armas or {} do
			if Config.Armas[arma] then
				Inventario.adicionarArma(player, arma, item.raridade)
			end
		end
		for id, pacotes in item.itens or {} do
			local info = Config.Itens[id]
			if info then
				Inventario.adicionar(player, id, pacotes * (info.pacote or 1))
			end
		end
		Inventario.enviar(player)
		task.spawn(Dados.salvar, player)
		return ("🔫 %s entregue na sua mochila!"):format(item.nome)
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

local function jaRecebido(d, recibo: string): boolean
	return table.find(d.recibos, recibo) ~= nil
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
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local recibo = tostring(info.PurchaseId)
	if jaRecebido(d, recibo) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local ok, msg = pcall(aplicarProduto, player, item)
	if not ok then
		warn("[LojaRobux] erro ao entregar " .. item.chave .. ": " .. tostring(msg))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	guardarRecibo(d, recibo)
	salvar(player)
	Remotes.notificar(player, msg, Remotes.Cores.Verde)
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
	if item.efeito == "arma" and not (item.arma and Config.Armas[item.arma]) then
		return false, "Em breve."
	end
	return true, nil
end

local ACOES = {}

function ACOES.info(player: Player)
	local d = dados[player]
	if not d then
		return false, "Carregando..."
	end
	tentarVagasPendentes(player)
	local tem = {}
	for _, item in L.passes do
		tem[item.chave] = possui(player, item)
	end
	return true, { possui = tem, xpAte = d.xpAte, protecaoAte = d.protecaoAte, agora = os.time(), teste = TESTE }
end

function ACOES.comprar(player: Player, chaveItem)
	local item = typeof(chaveItem) == "string" and porChave[chaveItem]
	local d = dados[player]
	if not item or not d then
		return false, "Pedido inválido."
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
		local msg = aplicarProduto(player, item)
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

------------------------------------------------------------------------ início
local function aoEntrar(player: Player)
	carregar(player)
	publicarTempos(player)
	conferirPasses(player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		for _, item in L.passes do
			if item.efeito == "arma" and possui(player, item) then
				aplicarPasse(player, item, false)
			end
		end
	end)
end

-- VIP: salário no banco enquanto joga
local function salarioVip()
	while true do
		task.wait(30)
		for _, p in Players:GetPlayers() do
			local d = dados[p]
			if d and p:GetAttribute("PassVIP") and os.clock() - d.vipUltimo >= L.vip.intervalo then
				d.vipUltimo = os.clock()
				Dados.addDinheiro(p, L.vip.salario)
				Remotes.notificar(p, ("💎 Salário VIP: +$%d no banco."):format(L.vip.salario), Remotes.Cores.Verde)
			end
		end
	end
end

function LojaRobux.iniciar()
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
	Players.PlayerRemoving:Connect(function(p)
		salvar(p)
		dados[p] = nil
	end)
	task.spawn(salarioVip)
	print(("[LojaRobux] %d passes e %d produtos%s."):format(#L.passes, #L.produtos, if TESTE then " (teste no Studio: id 0 = grátis)" else ""))
end

return LojaRobux
