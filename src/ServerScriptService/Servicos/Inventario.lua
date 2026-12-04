--[[
	INVENTÁRIO (servidor manda, cliente só mostra)
	- itens:  { [idDoItem] = quantidade }   (munição, joias roubadas, comida...)
	- armas:  { "Pistola", "Fuzil", ... }    (cada arma vira uma ferramenta na mão)
	- raridades: { [idDaArmaOuAcessorio] = "raro" }  (sorteada na compra; sem entrada = comum;
	  itens de pilha usam a raridade fixa de Config.Itens)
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

local function ordemRaridade(r: string?): number
	local info = r and Config.Raridades[r]
	return info and info.ordem or 1
end

function Inventario.criar(player: Player, salvo)
	local itens, armas, raridades = {}, {}, {}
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
		for id, r in salvo.raridades or {} do
			if typeof(r) == "string" and Config.Raridades[r] and r ~= "comum" and (Config.Armas[id] or Config.Itens[id]) then
				raridades[id] = r
			end
		end
	end
	dados[player] = { itens = itens, armas = armas, raridades = raridades }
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
	return { itens = copiar(d.itens), armas = copiar(d.armas), raridades = copiar(d.raridades) }
end

function Inventario.enviar(player: Player)
	local d = dados[player]
	if d then
		Remotes.Inventario:FireClient(player, { itens = d.itens, armas = d.armas, raridades = d.raridades })
	end
end

function Inventario.qtd(player: Player, id: string): number
	local d = dados[player]
	return d and d.itens[id] or 0
end

-- raridade da arma/acessório que o jogador tem ("comum" se não tiver nada melhor)
function Inventario.raridade(player: Player, id: string): string
	local d = dados[player]
	return (d and d.raridades[id]) or (Config.Itens[id] and Config.Itens[id].raridade) or "comum"
end

-- fica com a MELHOR raridade entre a que já tem e a nova; devolve a que ficou e se melhorou
function Inventario.definirRaridade(player: Player, id: string, r: string?): (string, boolean)
	local d = dados[player]
	if not d or not r or not Config.Raridades[r] then
		return Inventario.raridade(player, id), false
	end
	local atual = d.raridades[id] or "comum"
	if ordemRaridade(r) > ordemRaridade(atual) then
		d.raridades[id] = r
		Inventario.enviar(player)
		return r, true
	end
	return atual, false
end

-- sorteio da compra (Config.RaridadeCompra: comum 95%, raro 4%, épico 0,9%, lendário 0,1%)
function Inventario.sortearRaridade(): string
	local total = 0
	for _, e in Config.RaridadeCompra do
		total += e.chance
	end
	local r = math.random() * total
	for _, e in Config.RaridadeCompra do
		r -= e.chance
		if r <= 0 then
			return e.id
		end
	end
	return "comum"
end

-- raridade: só para acessórios (sorteada na compra / vinda do saque); fica a melhor
function Inventario.adicionar(player: Player, id: string, n: number, raridade: string?)
	local d = dados[player]
	if not d or not Config.Itens[id] or n <= 0 then
		return
	end
	d.itens[id] = (d.itens[id] or 0) + math.floor(n)
	if raridade and Config.Itens[id].tipo == "acessorio" then
		Inventario.definirRaridade(player, id, raridade)
	end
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
	if not d.itens[id] then
		d.raridades[id] = nil -- acabou o acessório: a raridade vai junto
	end
	Inventario.enviar(player)
	return tirou
end

function Inventario.temArma(player: Player, nome: string): boolean
	local d = dados[player]
	return d ~= nil and table.find(d.armas, nome) ~= nil
end

-- raridade = a da arma que chegou (compra, saque do chão); se já tem a arma, só melhora a raridade
function Inventario.adicionarArma(player: Player, nome: string, raridade: string?): boolean
	local d = dados[player]
	if not d or not Config.Armas[nome] then
		return false
	end
	if table.find(d.armas, nome) then
		Inventario.definirRaridade(player, nome, raridade)
		return false
	end
	table.insert(d.armas, nome)
	raridade = Config.Armas[nome].raridadeFixa or raridade -- exclusiva de Robux já vem com a raridade dela
	d.raridades[nome] = if raridade and raridade ~= "comum" and Config.Raridades[raridade] then raridade else nil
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
	d.raridades[nome] = nil
	Inventario.enviar(player)
	return true
end

-- esvazia tudo (morte) e devolve o conteúdo para virar saque no chão
function Inventario.esvaziar(player: Player)
	local d = dados[player]
	if not d then
		return { itens = {}, armas = {}, raridades = {} }
	end
	local conteudo = { itens = d.itens, armas = d.armas, raridades = d.raridades }
	dados[player] = { itens = {}, armas = {}, raridades = {} }
	Inventario.enviar(player)
	return conteudo
end

function Inventario.remover(player: Player)
	dados[player] = nil
end

return Inventario
