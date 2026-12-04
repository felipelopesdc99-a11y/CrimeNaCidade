--[[
	CATÁLOGO DA LOJA DE ROBUX — rodar no execute_luau (modo Edição). Devolve um JSON com TUDO o que precisa existir
	no Creator Hub (game passes, developer products e cada opção de aluguel), tirado do Config.LojaRobux.
	Usado para:
	  1) gerar ferramentas/loja_robux_catalogo.json e entregas/LojaRobux_Itens.md (python ferramentas/loja_robux.py catalogo)
	  2) criar os itens pelo Open Cloud quando o jogo estiver publicado (ver CLAUDE.md, "IDs da loja de Robux")
	Cada item: tipo ("passe" | "produto"), chave (única, é como o jogo acha o item), nome, descricao, robux, id (0 = falta criar).
	Aluguel: tipo "produto", chave "<passe>_<dias>d", aluguelDe = chave do passe, dias.
]]
local HttpService = game:GetService("HttpService")
local Config = require(game:GetService("ReplicatedStorage").Config)
local L = Config.LojaRobux

local function limpar(t: string?): string
	-- descrição do Creator Hub: texto simples, sem quebra de linha
	return ((t or ""):gsub("%s+", " "))
end

local itens = {}
local vistos = {}
local problemas = {}

local function add(item)
	if vistos[item.chave] then
		table.insert(problemas, "chave repetida: " .. item.chave)
	end
	vistos[item.chave] = true
	table.insert(itens, item)
end

for _, p in L.passes do
	add({ tipo = "passe", chave = p.chave, nome = p.nome, descricao = limpar(p.desc), robux = p.robux, id = p.id or 0 })
	for _, op in p.aluguel or {} do
		add({
			tipo = "produto", chave = ("%s_%dd"):format(p.chave, op.dias), nome = ("%s (%d dias)"):format(p.nome, op.dias),
			descricao = limpar(("Aluguel de %d dias: %s"):format(op.dias, p.desc or "")), robux = op.robux, id = op.id or 0,
			aluguelDe = p.chave, dias = op.dias,
		})
	end
end
for _, p in L.produtos do
	local desc = p.desc
	if not desc and p.efeito == "dinheiro" then
		desc = ("%s direto no seu banco (dinheiro limpo)."):format(p.nome)
	end
	add({ tipo = "produto", chave = p.chave, nome = p.nome, descricao = limpar(desc), robux = p.robux, id = p.id or 0 })
end

-- nomes repetidos (o Creator Hub não deixa dois produtos com o mesmo nome no mesmo jogo)
local nomes = {}
for _, it in itens do
	local k = it.tipo .. "|" .. it.nome
	if nomes[k] then
		table.insert(problemas, "nome repetido: " .. it.nome)
	end
	nomes[k] = true
end

return HttpService:JSONEncode({
	universeId = game.GameId, placeId = game.PlaceId, itens = itens, problemas = problemas,
})
