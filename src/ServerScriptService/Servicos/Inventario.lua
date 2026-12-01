--[[
	INVENTÁRIO (servidor manda, cliente só mostra)
	- itens:  { [idDoItem] = quantidade }   (munição, joias roubadas, comida...)
	- armas:  { "Pistola", "Fuzil", ... }    (cada arma vira uma ferramenta na mão)
	- dinheiro sujo fica no atributo "Bolsa" do jogador (ver Estado)
	Tudo isso cai no chão quando o jogador morre. Só o dinheiro do BANCO é seguro.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local Inventario = {}
local dados = {}

local function copiar(t)
	local r = {}
	for k, v in t do
		r[k] = v
	end
	return r
end

function Inventario.criar(player: Player, salvo)
	local itens, armas = {}, {}
	if salvo then
		for id, n in salvo.itens or {} do
			if Config.Itens[id] and typeof(n) == "number" and n > 0 then
				itens[id] = math.floor(n)
			end
		end
		for _, nome in salvo.armas or {} do
			if Config.Armas[nome] and not table.find(armas, nome) then
				table.insert(armas, nome)
			end
		end
	end
	dados[player] = { itens = itens, armas = armas }
	Inventario.enviar(player)
end

function Inventario.get(player: Player)
	return dados[player]
end

-- versão para salvar no DataStore
function Inventario.exportar(player: Player)
	local d = dados[player]
	if not d then
		return nil
	end
	return { itens = copiar(d.itens), armas = copiar(d.armas) }
end

function Inventario.enviar(player: Player)
	local d = dados[player]
	if d then
		Remotes.Inventario:FireClient(player, { itens = d.itens, armas = d.armas })
	end
end

function Inventario.qtd(player: Player, id: string): number
	local d = dados[player]
	return d and d.itens[id] or 0
end

function Inventario.adicionar(player: Player, id: string, n: number)
	local d = dados[player]
	if not d or not Config.Itens[id] or n <= 0 then
		return
	end
	d.itens[id] = (d.itens[id] or 0) + math.floor(n)
	Inventario.enviar(player)
end

-- tira até n unidades; devolve quantas realmente tirou
function Inventario.tirar(player: Player, id: string, n: number): number
	local d = dados[player]
	if not d then
		return 0
	end
	local tem = d.itens[id] or 0
	local tirou = math.min(tem, math.floor(n))
	if tirou <= 0 then
		return 0
	end
	d.itens[id] = if tem - tirou > 0 then tem - tirou else nil
	Inventario.enviar(player)
	return tirou
end

function Inventario.temArma(player: Player, nome: string): boolean
	local d = dados[player]
	return d ~= nil and table.find(d.armas, nome) ~= nil
end

function Inventario.adicionarArma(player: Player, nome: string): boolean
	local d = dados[player]
	if not d or not Config.Armas[nome] or table.find(d.armas, nome) then
		return false
	end
	table.insert(d.armas, nome)
	Inventario.enviar(player)
	return true
end

function Inventario.removerArma(player: Player, nome: string): boolean
	local d = dados[player]
	local i = d and table.find(d.armas, nome)
	if not i then
		return false
	end
	table.remove(d.armas, i)
	Inventario.enviar(player)
	return true
end

-- esvazia tudo (morte) e devolve o conteúdo para virar saque no chão
function Inventario.esvaziar(player: Player)
	local d = dados[player]
	if not d then
		return { itens = {}, armas = {} }
	end
	local conteudo = { itens = d.itens, armas = d.armas }
	dados[player] = { itens = {}, armas = {} }
	Inventario.enviar(player)
	return conteudo
end

function Inventario.remover(player: Player)
	dados[player] = nil
end

return Inventario
