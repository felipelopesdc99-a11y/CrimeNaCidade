--[[
	INVENTÁRIO (servidor manda, cliente só mostra)
	- itens:  { [idDoItem] = quantidade }   (munição, joias roubadas, comida...)
	- armas:  { "Pistola", "Fuzil", ... }    (cada arma vira uma ferramenta na mão)
	- raridades: { [idDaArmaOuAcessorio] = "raro" }  (sorteada na compra; sem entrada = comum;
	  itens de pilha usam a raridade fixa de Config.Itens)
	- vence: { [nomeDaArma] = os.time() do fim }  (arma ALUGADA na loja de Robux; sem entrada = para sempre).
	  O prazo é do servidor e fica salvo junto: arma vencida não carrega do save, temArma dá false e
	  limparVencidas tira da mochila — com o jogador online ou offline, em qualquer ordem.
	- uso: { [nomeDaArma] = { g = usos gastos, c = consertos } }  (DURABILIDADE, Config.Durabilidade; sem entrada = nova)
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
	local itens, armas, raridades, vence, uso = {}, {}, {}, {}, {}
	local agora = os.time()
	if salvo then
		for nome, fim in salvo.vence or {} do
			if Config.Armas[nome] and typeof(fim) == "number" then
				vence[nome] = fim
			end
		end
		for id, n in salvo.itens or {} do
			if Config.Itens[id] and typeof(n) == "number" and n > 0 then
				itens[id] = math.floor(n)
			end
		end
		for _, nome in salvo.armas or {} do
			-- arma alugada que venceu (mesmo com o jogador fora do jogo) nem volta
			if Config.Armas[nome] and not table.find(armas, nome) and not (vence[nome] and vence[nome] <= agora) then
				table.insert(armas, nome)
			end
		end
		for nome, u in salvo.uso or {} do
			if Config.Armas[nome] and type(u) == "table" and typeof(u.g) == "number" and typeof(u.c) == "number" then
				uso[nome] = { g = math.max(0, math.floor(u.g)), c = math.max(0, math.floor(u.c)) }
			end
		end
		for id, r in salvo.raridades or {} do
			if typeof(r) == "string" and Config.Raridades[r] and r ~= "comum" and (Config.Armas[id] or Config.Itens[id]) then
				raridades[id] = r
			end
		end
	end
	for nome in vence do
		if not table.find(armas, nome) then
			vence[nome] = nil
		end
	end
	for nome in uso do
		if not table.find(armas, nome) then
			uso[nome] = nil
		end
	end
	dados[player] = { itens = itens, armas = armas, raridades = raridades, vence = vence, uso = uso }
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
	local uso = {}
	for nome, u in d.uso do
		uso[nome] = { g = u.g, c = u.c }
	end
	return { itens = copiar(d.itens), armas = copiar(d.armas), raridades = copiar(d.raridades), vence = copiar(d.vence), uso = uso }
end

function Inventario.enviar(player: Player)
	local d = dados[player]
	if d then
		Remotes.Inventario:FireClient(player, { itens = d.itens, armas = d.armas, raridades = d.raridades, vence = d.vence, uso = d.uso })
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
	if d == nil or table.find(d.armas, nome) == nil then
		return false
	end
	local fim = d.vence[nome]
	return fim == nil or fim > os.time() -- alugada e vencida = não tem
end

-- prazo da arma alugada: ate = os.time() do fim; nil = para sempre (comprou o passe)
function Inventario.definirVence(player: Player, nome: string, ate: number?)
	local d = dados[player]
	if d then
		d.vence[nome] = ate
		Inventario.enviar(player)
	end
end

function Inventario.venceEm(player: Player, nome: string): number?
	local d = dados[player]
	return d and d.vence[nome]
end

-- tira da mochila as armas com aluguel vencido; devolve os nomes tirados
function Inventario.limparVencidas(player: Player): { string }
	local d = dados[player]
	local tiradas = {}
	if not d then
		return tiradas
	end
	local agora = os.time()
	for _, nome in table.clone(d.armas) do
		local fim = d.vence[nome]
		if fim and fim <= agora then
			Inventario.removerArma(player, nome)
			table.insert(tiradas, nome)
		end
	end
	return tiradas
end

-- raridade = a da arma que chegou (compra, saque do chão); se já tem a arma, só melhora a raridade
-- `uso` = desgaste que a arma já tinha ({g, c}; arma pega do chão). nil = nova.
function Inventario.adicionarArma(player: Player, nome: string, raridade: string?, uso): boolean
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
	d.uso[nome] = if type(uso) == "table" and (uso.g or 0) + (uso.c or 0) > 0 then { g = uso.g or 0, c = uso.c or 0 } else nil
	Inventario.enviar(player)
	return true
end

---------------------------------------------------------------- DURABILIDADE (Config.Durabilidade)
-- fração que sobra (0..1), consertos feitos, usos no máximo
function Inventario.durabilidade(player: Player, nome: string): (number, number, number)
	local d = dados[player]
	local max = Config.durabilidadeMax(nome)
	local u = d and d.uso[nome]
	if not u or Config.armaInquebravel(nome) then
		return 1, (u and u.c) or 0, max
	end
	return math.clamp(1 - u.g / max, 0, 1), u.c, max
end

-- desgaste para levar junto (largar/morrer); nil = nova
function Inventario.uso(player: Player, nome: string)
	local d = dados[player]
	local u = d and d.uso[nome]
	return u and { g = u.g, c = u.c }
end

function Inventario.definirUso(player: Player, nome: string, uso)
	local d = dados[player]
	if d and table.find(d.armas, nome) then
		d.uso[nome] = if type(uso) == "table" then { g = uso.g or 0, c = uso.c or 0 } else nil
	end
end

-- gasta `n` usos. Devolve "ok", "quebrada" (acabou agora ou já estava: precisa consertar) ou "acabou"
-- (já tinha sido consertada o máximo de vezes: a arma some do inventário).
function Inventario.gastar(player: Player, nome: string, n: number): string
	local d = dados[player]
	if not d or not table.find(d.armas, nome) or Config.armaInquebravel(nome) then
		return "ok"
	end
	local max = Config.durabilidadeMax(nome)
	local u = d.uso[nome]
	if not u then
		u = { g = 0, c = 0 }
		d.uso[nome] = u
	end
	if u.g >= max then
		return "quebrada"
	end
	u.g = math.min(max, u.g + n)
	if u.g < max then
		return "ok"
	end
	if u.c >= Config.Durabilidade.maxConsertos then
		Inventario.removerArma(player, nome)
		return "acabou"
	end
	Inventario.enviar(player)
	return "quebrada"
end

-- conserto na loja de armas: volta a 100% e conta +1 conserto. false = não precisa / não pode mais
function Inventario.consertar(player: Player, nome: string): (boolean, string?)
	local d = dados[player]
	if not d or not table.find(d.armas, nome) then
		return false, "Você não tem essa arma."
	end
	if Config.armaInquebravel(nome) then
		return false, "Essa arma nunca gasta."
	end
	local u = d.uso[nome]
	if not u or u.g <= 0 then
		return false, "Essa arma está nova."
	end
	if u.c >= Config.Durabilidade.maxConsertos then
		return false, ("Essa arma já foi consertada %d vezes: não tem mais conserto."):format(u.c)
	end
	u.g = 0
	u.c += 1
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
	d.vence[nome] = nil
	d.uso[nome] = nil
	Inventario.enviar(player)
	return true
end

-- esvazia tudo (morte) e devolve o conteúdo para virar saque no chão
function Inventario.esvaziar(player: Player)
	local d = dados[player]
	if not d then
		return { itens = {}, armas = {}, raridades = {}, uso = {} }
	end
	local conteudo = { itens = d.itens, armas = d.armas, raridades = d.raridades, uso = d.uso }
	-- o prazo das alugadas fica com o DONO (a arma exclusiva volta para ele no Itens.lua e continua vencendo)
	dados[player] = { itens = {}, armas = {}, raridades = {}, vence = d.vence, uso = {} }
	Inventario.enviar(player)
	return conteudo
end

function Inventario.remover(player: Player)
	dados[player] = nil
end

return Inventario
