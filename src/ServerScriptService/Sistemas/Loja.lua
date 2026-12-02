--[[
	LOJAS: cada balcão do mapa vende o que está em Config.Lojas
	(loja de armas, conveniência do posto, restaurante, concessionária). Paga com o dinheiro do BANCO.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)

local Loja = {}
local DISTANCIA_LOJA = 25
local balcoes = {}

local function vende(lojaId: string, tipo: string, id: string?): boolean
	local loja = Config.Lojas[lojaId]
	if not loja then
		return false
	end
	for _, p in loja.produtos do
		if p.tipo == tipo and (tipo == "colete" or p.id == id) then
			return true
		end
	end
	return false
end

local function cobrar(player: Player, preco: number): boolean
	if Dados.getDinheiro(player) < preco then
		return false
	end
	Dados.addDinheiro(player, -preco)
	return true
end

function Loja.iniciar()
	for lojaId, info in Config.Lojas do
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

		if tipo == "colete" then
			if not cobrar(player, Config.Colete.preco) then
				return false, "Dinheiro insuficiente no banco."
			end
			Estado.setColete(player, Config.Colete.protecao)
			return true, "Colete equipado!"
		elseif tipo == "arma" then
			local info = Config.Armas[id]
			if Inventario.temArma(player, id) then
				return false, "Você já tem essa arma."
			end
			if not cobrar(player, info.preco) then
				return false, "Dinheiro insuficiente no banco."
			end
			Inventario.adicionarArma(player, id)
			Armas.darArma(player, id)
			Missoes.registrar(player, "compraArma", 1)
			task.spawn(Dados.salvar, player)
			return true, (info.nome or id) .. " comprada! Não esqueça a munição."
		elseif tipo == "item" then
			local info = Config.Itens[id]
			if not cobrar(player, info.preco) then
				return false, "Dinheiro insuficiente no banco."
			end
			Inventario.adicionar(player, id, info.pacote or 1)
			return true, ("%s x%d no inventário (tecla I)."):format(info.nome, info.pacote or 1)
		elseif tipo == "veiculo" then
			local info = Config.Veiculos[id]
			if Veiculos.tem(player, id) then
				return false, "Você já tem esse veículo."
			end
			if not cobrar(player, info.preco) then
				return false, "Dinheiro insuficiente no banco."
			end
			Veiculos.adicionar(player, id)
			task.spawn(Dados.salvar, player)
			return true, info.nome .. " é seu! Chame pelo app 🚗 Garagem do celular (I)."
		end
		return false, "Pedido inválido."
	end
end

return Loja
