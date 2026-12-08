-- TRADUÇÃO (07/12/2026, Felipe: "tudo em inglês e em português... e outras línguas mais jogadas").
-- O jogo é escrito em português. Cada idioma tem um dicionário em ReplicatedStorage.Idiomas.<id> = { [texto pt] = texto }
-- GERADO por `python ferramentas/traducoes.py` a partir de ferramentas/traducoes/*.tsv (pt / en / es).
-- `Traducao.t(texto)` devolve o texto no idioma do jogador. Quem usa: Cliente/Idioma.lua, que troca sozinho o texto
-- de TODA tela (PlayerGui) e placa (BillboardGui/SurfaceGui), então o resto do código continua escrevendo em português.
--
-- Como acha a tradução (na ordem): igual → igual sem diferença de maiúsculas (devolve em MAIÚSCULAS se o original
-- era) → MOLDE (chave com %s/%d: "Nível %d de %d" acha "Nível 3 de 10"; os pedaços também são traduzidos) →
-- texto com <font> (traduz entre as marcas) → linha por linha → pedaços separados por " · " " | " " — " →
-- sem o emoji/sinal do começo e do fim ("🏦 Banco" acha "Banco").
-- Idioma: o que o jogador escolheu no celular (atributo "Idioma" no jogador, salvo) ou o do Roblox dele;
-- idioma sem dicionário = inglês.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalizationService = game:GetService("LocalizationService")

local Traducao = {}

Traducao.IDIOMAS = {
	{ id = "auto", nome = "Automático", icone = "🌐" },
	{ id = "pt", nome = "Português", icone = "🇧🇷" },
	{ id = "en", nome = "English", icone = "🇺🇸" },
	{ id = "es", nome = "Español", icone = "🇪🇸" },
}
local TEM = { pt = true, en = true, es = true }

-- idioma do Roblox do jogador: "pt", "es" ou "en" (o resto)
function Traducao.doRoblox(): string
	local ok, loc = pcall(function()
		return LocalizationService.RobloxLocaleId
	end)
	local p = string.sub(string.lower(ok and loc or ""), 1, 2)
	if TEM[p] then
		return p
	end
	return "en"
end

-- idioma em uso: a escolha salva ou o do Roblox
function Traducao.idioma(player: Player?): string
	player = player or Players.LocalPlayer
	local escolha = player and player:GetAttribute("Idioma")
	if type(escolha) == "string" and TEM[escolha] then
		return escolha
	end
	return Traducao.doRoblox()
end

------------------------------------------------------------------------ maiúsculas com acento
local MAI = {}
local MIN = {}
for _, par in { "àÀ", "áÁ", "âÂ", "ãÃ", "äÄ", "çÇ", "èÈ", "éÉ", "êÊ", "ëË", "ìÌ", "íÍ", "îÎ", "ïÏ", "ñÑ", "òÒ", "óÓ", "ôÔ", "õÕ", "öÖ", "ùÙ", "úÚ", "ûÛ", "üÜ" } do
	local min, mai = string.sub(par, 1, 2), string.sub(par, 3, 4)
	MAI[min] = mai
	MIN[mai] = min
end
local function maiusculas(s: string): string
	return (string.upper(s):gsub("[\195][\128-\191]", function(c)
		return MAI[c] or c
	end))
end
local function minusculas(s: string): string
	return (string.lower(s):gsub("[\195][\128-\191]", function(c)
		return MIN[c] or c
	end))
end
Traducao.maiusculas = maiusculas
Traducao.minusculas = minusculas

-- primeira letra (pode ter acento)
local function primeira(s: string): (string, string)
	local c = string.match(s, "^[\195][\128-\191]") or string.sub(s, 1, 1)
	return c, string.sub(s, #c + 1)
end
local function ehMaiuscula(c: string): boolean
	return (string.match(c, "^%u$") ~= nil) or (MIN[c] ~= nil)
end
local function ehMinuscula(c: string): boolean
	return (string.match(c, "^%l$") ~= nil) or (MAI[c] ~= nil)
end

------------------------------------------------------------------------ dicionários
local dic = {} -- [idioma] = { exato, minus, moldes, cache, ncache }

local MAGICOS = "[%^%$%(%)%%%.%[%]%*%+%-%?]"

-- "Nível %d de %d" -> padrão Lua ancorado + pedaços
local function montarMolde(chave: string)
	local padrao = { "^" }
	local prefixo = nil
	local literal = 0
	local i = 1
	local n = #chave
	local caps = 0
	while i <= n do
		local c = string.sub(chave, i, i)
		if c == "%" then
			local prox = string.sub(chave, i + 1, i + 1)
			if prox == "%" then
				table.insert(padrao, "%%")
				literal += 1
				i += 2
			else
				local _, fim, tipo = string.find(chave, "^%%[%-%+0]*%d*%.?%d*([sdifgx])", i)
				if fim then
					prefixo = prefixo or string.sub(chave, 1, i - 1)
					caps += 1
					if tipo == "s" then
						table.insert(padrao, "(.-)")
					else
						table.insert(padrao, "([%-%+]?[%d%.,]+)")
					end
					i = fim + 1
				else
					table.insert(padrao, "%%")
					literal += 1
					i += 1
				end
			end
		else
			if string.match(c, MAGICOS) then
				table.insert(padrao, "%" .. c)
			else
				table.insert(padrao, c)
			end
			literal += 1
			i += 1
		end
	end
	if caps == 0 then
		return nil
	end
	table.insert(padrao, "$")
	return {
		padrao = table.concat(padrao),
		prefixo = string.gsub(prefixo or "", "%%%%", "%%"),
		literal = literal,
	}
end

local function carregar(id: string)
	if dic[id] then
		return dic[id]
	end
	local d = { exato = {}, minus = {}, moldes = {}, cache = {}, ncache = 0 }
	dic[id] = d
	local pasta = script.Parent:FindFirstChild("Idiomas") or script.Parent:WaitForChild("Idiomas", 10)
	local mod = pasta and pasta:FindFirstChild(id)
	local ok, tabela = false, nil
	if mod then
		ok, tabela = pcall(require, mod)
	end
	if not ok or type(tabela) ~= "table" then
		warn("[Traducao] dicionário não encontrado: " .. id)
		return d
	end
	for pt, tr in tabela do
		local molde = string.find(pt, "%%") and montarMolde(pt)
		if molde then
			molde.valor = tr
			table.insert(d.moldes, molde)
		else
			d.exato[pt] = tr
			d.minus[minusculas(pt)] = tr
		end
	end
	-- moldes mais compridos (mais específicos) primeiro
	table.sort(d.moldes, function(a, b)
		if a.literal ~= b.literal then
			return a.literal > b.literal
		end
		return a.padrao < b.padrao
	end)
	return d
end

------------------------------------------------------------------------ tradução
local traduzir -- (d, s, prof) -> string?

-- valor do molde com as partes: "Level %d of %d" ou "{2} {1}"
local function preencher(valor: string, partes: { string }): string
	if string.find(valor, "{%d}") then
		return (string.gsub(valor, "{(%d)}", function(n)
			return partes[tonumber(n)] or ""
		end))
	end
	local k = 0
	return (string.gsub(valor, "%%([%-%+0]*%d*%.?%d*[sdifgx%%])", function(esp)
		if esp == "%" then
			return "%"
		end
		k += 1
		return partes[k] or ""
	end))
end

local function caixaComo(original: string, tr: string): string
	-- devolve a tradução com as maiúsculas parecidas com as do original
	local temMin = string.find(original, "%l") or string.find(original, "[\195][\160-\191]")
	local temMai = string.find(original, "%u") or string.find(original, "[\195][\128-\159]")
	if temMai and not temMin then
		return maiusculas(tr)
	end
	local c1 = primeira(original)
	local t1, resto = primeira(tr)
	if ehMaiuscula(c1) and ehMinuscula(t1) then
		return maiusculas(t1) .. resto
	elseif ehMinuscula(c1) and ehMaiuscula(t1) and not ehMaiuscula(string.sub(resto, 1, 1)) then
		return minusculas(t1) .. resto
	end
	return tr
end

local function inteiro(d, s: string, prof: number): string?
	local r = d.exato[s]
	if r then
		return r
	end
	r = d.minus[minusculas(s)]
	if r then
		return caixaComo(s, r)
	end
	if prof > 3 then
		return nil
	end
	for _, m in d.moldes do
		if string.sub(s, 1, #m.prefixo) == m.prefixo then
			local partes = { string.match(s, m.padrao) }
			if partes[1] ~= nil then
				for i, p in partes do
					if string.find(p, "%a") then
						partes[i] = traduzir(d, p, prof + 1) or p
					end
				end
				-- molde genérico ("%s $%d") que não mudou nada: tenta o próximo
				local res = preencher(m.valor, partes)
				if res ~= s then
					return res
				end
			end
		end
	end
	return nil
end

local SEPARADORES = { "\n", " · ", " | ", " — ", " - ", "   " }

traduzir = function(d, s: string, prof: number): string?
	if s == "" or not string.find(s, "[%a\195]") then
		return nil
	end
	local r = inteiro(d, s, prof)
	if r then
		return r
	end
	if prof > 4 then
		return nil
	end
	-- texto com marcas (<font>, <b>): traduz o que está entre elas
	if string.find(s, "<[%a/]") then
		local mudou = false
		local out = {}
		local pos = 1
		while pos <= #s do
			local a, b = string.find(s, "<[^>]*>", pos)
			local texto = string.sub(s, pos, (a or #s + 1) - 1)
			if texto ~= "" then
				local t = traduzir(d, texto, prof + 1)
				if t then
					mudou = true
					texto = t
				end
				table.insert(out, texto)
			end
			if not a then
				break
			end
			table.insert(out, string.sub(s, a, b))
			pos = b + 1
		end
		if mudou then
			return table.concat(out)
		end
		return nil
	end
	-- pedaços: linhas, " · ", " | "...
	for _, sep in SEPARADORES do
		if string.find(s, sep, 1, true) then
			local pecas = string.split(s, sep)
			local mudou = false
			for i, p in pecas do
				local t = traduzir(d, p, prof + 1)
				if t then
					pecas[i] = t
					mudou = true
				end
			end
			if mudou then
				return table.concat(pecas, sep)
			end
			return nil
		end
	end
	-- sem emoji/símbolos e espaços nas pontas ("🏡 Bairro Nobre (casas)", "💨 Recarga: +0%", "▶ Missão")
	do
		local ok = utf8.len(s) ~= nil -- texto com UTF-8 quebrado: pula esta parte
		local a, b = 1, if ok then #s else 0
		while a <= b do
			local c = utf8.codepoint(s, a)
			if c == 32 or c >= 0x2000 then
				a = utf8.offset(s, 2, a) or (b + 1)
			else
				break
			end
		end
		while b >= a do
			local p = utf8.offset(s, 0, b)
			local c = p and utf8.codepoint(s, p)
			if not c then
				ok = false
				break
			end
			if c == 32 or c >= 0x2000 then
				b = p - 1
			else
				break
			end
		end
		if ok and b >= a and (a > 1 or b < #s) then
			local t = traduzir(d, string.sub(s, a, b), prof + 1)
			if t then
				return string.sub(s, 1, a - 1) .. t .. string.sub(s, b + 1)
			end
		end
	end
	-- sem o que vem antes da 1ª letra e depois da última ("Comprar!", "(10 dias)")
	local ini = string.find(s, "[%w\195\194]")
	local fim = nil
	for i = #s, 1, -1 do
		local b = string.byte(s, i)
		if (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or (b >= 128 and b <= 191 and string.byte(s, i - 1) == 195) then
			fim = i
			break
		end
	end
	if ini and fim and (ini > 1 or fim < #s) and fim >= ini then
		local meio = string.sub(s, ini, fim)
		local t = traduzir(d, meio, prof + 1)
		if t then
			return string.sub(s, 1, ini - 1) .. t .. string.sub(s, fim + 1)
		end
	end
	return nil
end

-- "$1.234.567" -> "$1,234,567" (inglês)
local function moedaIngles(s: string): string
	if not string.find(s, "$", 1, true) then
		return s
	end
	return (string.gsub(s, "%$(%d[%d%.]*%d)", function(n)
		-- só "1.234" / "12.345.678" (grupos de 3 depois do ponto); "1.5" fica
		local cabeca, grupos = string.match(n, "^(%d%d?%d?)([%.%d]+)$")
		if cabeca and string.gsub(grupos, "%.%d%d%d", "") == "" then
			return "$" .. cabeca .. string.gsub(grupos, "%.", ",")
		end
		return nil
	end))
end

Traducao.faltando = {} -- (Studio) textos que apareceram e não têm tradução

function Traducao.t(s: string, idioma: string?): string
	if type(s) ~= "string" then
		return s
	end
	idioma = idioma or Traducao.idioma()
	if idioma == "pt" or s == "" then
		return s
	end
	local d = carregar(idioma)
	local c = d.cache[s]
	if c then
		return c
	end
	local r = traduzir(d, s, 0)
	if not r then
		r = s
		if RunService:IsStudio() and string.find(s, "%a%a") then
			Traducao.faltando[s] = (Traducao.faltando[s] or 0) + 1
		end
	end
	if idioma == "en" then
		r = moedaIngles(r)
	end
	if d.ncache > 6000 then
		table.clear(d.cache)
		d.ncache = 0
	end
	d.cache[s] = r
	d.ncache += 1
	return r
end

-- (Studio) mostra na Saída o que ficou sem tradução
function Traducao.listarFaltando(max: number?)
	local lista = {}
	for s, n in Traducao.faltando do
		table.insert(lista, { s, n })
	end
	table.sort(lista, function(a, b)
		return a[2] > b[2]
	end)
	for i = 1, math.min(#lista, max or 200) do
		print(("[Traducao] falta (%d×): %q"):format(lista[i][2], lista[i][1]))
	end
	return #lista
end

return Traducao
