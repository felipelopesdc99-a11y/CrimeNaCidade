--[[
	TESTE DE TODOS OS ITENS DA LOJA DE ROBUX — rodar no execute_luau no modo CLIENT, com o Play aberto e o boneco
	já em jogo (no Studio, item com id 0 é entregue de graça: Config.LojaRobux.testeNoStudio).
	Compra cada item, na ordem em que todos podem ser recebidos (produtos → casas → aluguéis → passes), e confere
	o efeito: dinheiro no banco, atributos, arma na mochila/barra, carro na garagem, imóvel, tempos de boost.
	Devolve um relatório "OK / FALHOU" por item. A vaga de facção só funciona para líder (crie uma facção antes,
	senão ela aparece como "recusado (esperado)").
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local L = Config.LojaRobux
local p = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes.LojaRobux

local function banco()
	local ls = p:FindFirstChild("leaderstats")
	local b = ls and ls:FindFirstChild("Banco")
	return b and b.Value or 0
end

local function temArma(nome: string): boolean
	if p.Backpack:FindFirstChild(nome) then
		return true
	end
	return p.Character ~= nil and p.Character:FindFirstChild(nome) ~= nil
end

local function temVeiculo(id: string): boolean
	return table.find(string.split(p:GetAttribute("VeiculosComprados") or "", ","), id) ~= nil
end

local porChave = {}
for _, ps in L.passes do
	porChave[ps.chave] = ps
end

-- o que conferir depois de cada efeito
local function conferir(item, antes): (boolean, string)
	local e = if item.aluguelDe then item.de.efeito else item.efeito
	local alvo = if item.aluguelDe then item.de else item
	if e == "dinheiro" then
		return banco() - antes.banco >= item.valor, ("banco +%d"):format(banco() - antes.banco)
	elseif e == "xpTempo" then
		return (p:GetAttribute("XPBoostAte") or 0) > os.time(), "XPBoostAte"
	elseif e == "protecaoTempo" then
		return (p:GetAttribute("InventarioProtegidoAte") or 0) > os.time(), "InventarioProtegidoAte"
	elseif e == "pacote" then
		for _, a in alvo.armas or {} do
			if not temArma(a) then
				return false, "faltou a arma " .. a
			end
		end
		return true, "armas na mochila"
	elseif e == "imovel" then
		return p:GetAttribute("ImovelTipo") == alvo.imovel, "ImovelTipo=" .. tostring(p:GetAttribute("ImovelTipo"))
	elseif e == "veiculo" then
		return temVeiculo(alvo.veiculo), "garagem"
	elseif e == "arma" then
		return temArma(alvo.arma), "arma " .. alvo.arma
	elseif e == "vip" then
		return p:GetAttribute("PassVIP") == true, "PassVIP"
	elseif e == "xp2" then
		return p:GetAttribute("PassVIP") == true, "PassVIP"
	elseif e == "bolsa" then
		return p:GetAttribute("PassBolsa") == true, "PassBolsa"
	elseif e == "ratos" then
		return p:GetAttribute("PassSemRatos") == true, "PassSemRatos"
	elseif e == "vaga" then
		return true, "vaga"
	elseif e == "kit" then
		for _, chave in item.passes or {} do
			local bom, detalhe = conferir(porChave[chave], antes)
			if not bom then
				return false, "kit sem " .. chave .. " (" .. detalhe .. ")"
			end
		end
		return true, "kit completo"
	end
	return false, "efeito sem checagem: " .. tostring(e)
end

-- ordem: produtos comuns → Casa → Mansão → aluguéis → kits → passes (depois do kit para sempre, os passes do kit
-- são recusados com "já tem": isso é o esperado)
local fila = {}
for _, it in L.produtos do
	if it.efeito ~= "imovel" and it.efeito ~= "kit" then
		table.insert(fila, it)
	end
end
for _, it in L.produtos do
	if it.efeito == "imovel" then
		table.insert(fila, it)
	end
end
for _, ps in L.passes do
	for _, op in ps.aluguel or {} do
		table.insert(fila, { chave = ("%s_%dd"):format(ps.chave, op.dias), nome = ("%s (%d dias)"):format(ps.nome, op.dias), aluguelDe = ps.chave, de = ps })
	end
end
for _, it in L.produtos do
	if it.efeito == "kit" then
		table.insert(fila, it)
	end
end
for _, ps in L.passes do
	table.insert(fila, ps)
end

local linhas, okN, falhaN = {}, 0, 0
for _, item in fila do
	local antes = { banco = banco() }
	local ok, msg = remote:InvokeServer("comprar", item.chave)
	task.wait(if item.efeito == "imovel" or (item.de and item.de.efeito == "imovel") then 2 else 0.8)
	if not ok then
		local esperado = item.efeito == "vaga" or (porChave[item.chave] ~= nil and string.find(tostring(msg), "já tem") ~= nil)
		table.insert(linhas, ("%s %s: recusado%s — %s"):format(if esperado then "·" else "✗", item.chave, if esperado then " (esperado)" else "", tostring(msg)))
		if not esperado then
			falhaN += 1
		end
	else
		local bom, detalhe = conferir(item, antes)
		table.insert(linhas, ("%s %s: %s"):format(if bom then "✓" else "✗", item.chave, detalhe))
		if bom then
			okN += 1
		else
			falhaN += 1
		end
	end
end
table.insert(linhas, 1, ("LOJA DE ROBUX: %d OK, %d com problema (de %d)"):format(okN, falhaN, #fila))
return table.concat(linhas, "\n")
