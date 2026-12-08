-- Janela das lojas: cada balcão (armas, conveniência, restaurante, concessionária) mostra os produtos dele
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local IconesItens = require(ReplicatedStorage:WaitForChild("IconesItens"))
local SonsJogo = require(script.Parent.SonsJogo)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local LojaUI = {}

-- devolve: emoji, nome, descrição, preço, cor do quadradinho
local function descreverProduto(p)
	if p.tipo == "arma" then
		local a = Config.Armas[p.id]
		if a.tipo == "branca" then
			return "🔪", a.nome or p.id, ("Arma branca · dano %d · golpe a cada %.2fs"):format(a.dano, a.cadencia), a.preco, Color3.fromRGB(110, 80, 60)
		end
		local extra = if a.projeteis > 1 then (" ×%d"):format(a.projeteis) else ""
		return "🔫", a.nome or p.id, ("Dano %d%s · pente %d · %s%s"):format(
			a.dano, extra, a.pente, Config.Itens[a.municao].nome, if a.automatica then " · automática" else ""
		), a.preco, Color3.fromRGB(150, 60, 60)
	elseif p.tipo == "item" then
		local i = Config.Itens[p.id]
		local qtd = i.pacote or 1
		local desc = if i.tipo == "municao" then ("Pacote com %d balas"):format(qtd)
			elseif i.cura then ("+%d de vida (use pelo inventário)"):format(i.cura)
			elseif i.energia then "Enche a energia (use pelo inventário)"
			elseif i.tipo == "contrabando" then ("Pacote com %d · vale ~%s cada no comprador · carrega até %d"):format(qtd, UI.dinheiro(i.valor), i.max or 0)
			else i.descricao or ""
		return i.emoji, i.nome, desc, i.preco, if i.tipo == "municao" then Color3.fromRGB(150, 120, 50) else Color3.fromRGB(50, 130, 90)
	elseif p.tipo == "veiculo" then
		local v = Config.Veiculos[p.id]
		local emoji = if v.tipo == "moto" then "🏍" elseif v.tipo == "bike" then "🚲" else "🚗"
		return emoji, v.nome, ("Vel. máx %d km/h · fica salvo na Garagem"):format(v.velocidade), v.preco, Color3.fromRGB(110, 60, 170)
	elseif p.tipo == "conserto" then
		-- uma linha por arma do jogador (montada no `montar`): durabilidade e consertos
		local a = p.id and Config.Armas[p.id]
		if not a then
			return "🔧", "Conserto de armas", "Conserte as suas armas gastas.", 0, Color3.fromRGB(90, 90, 100)
		end
		local u = InventarioUI.dados.uso and InventarioUI.dados.uso[p.id]
		local max = Config.durabilidadeMax(p.id)
		local frac = math.clamp(1 - (if u then u.g else 0) / max, 0, 1)
		local consertos = if u then u.c else 0
		return "🔧", a.nome or p.id, ("Durabilidade %d%% · consertos %d de %d%s"):format(math.ceil(frac * 100), consertos,
			Config.Durabilidade.maxConsertos, if frac <= 0 then " · QUEBRADA" else ""), Config.precoConserto(p.id), Color3.fromRGB(90, 90, 100)
	elseif p.tipo == "caixa" then
		local cx = Config.CaixasArmas[p.id]
		return cx.emoji, cx.nome, ("%d%% arma branca · %d%% arma de fogo · %s"):format(100 - cx.fogo, cx.fogo, cx.desc),
			cx.preco, Color3.fromRGB(170, 120, 40)
	elseif p.tipo == "capacete" then
		local C = Config.Capacete
		return "⛑", "Capacete tático", ("Protege a CABEÇA: %d pontos (comum) até %d (lendário). Some ao morrer."):format(
			C.protecao, math.floor(C.protecao * Config.Raridades.lendario.protecao + 0.5)), C.preco, Color3.fromRGB(70, 90, 60)
	else
		local C = Config.Colete
		return "🦺", "Colete à prova de balas", ("Protege o corpo: %d pontos (comum) até %d (lendário). Some ao morrer."):format(
			C.protecao, math.floor(C.protecao * Config.Raridades.lendario.protecao + 0.5)), C.preco, Color3.fromRGB(50, 100, 170)
	end
end

-- ABAS da loja (Felipe, 08/12/2026: "coloca na ordem de estilo do item na hora de comprar na loja de armas")
local ABAS = {
	{ id = "pistolas", nome = "🔫 Pistolas" },
	{ id = "automaticas", nome = "💥 Automáticas" },
	{ id = "escopetas", nome = "🧨 Escopetas" },
	{ id = "snipers", nome = "🎯 Snipers" },
	{ id = "brancas", nome = "🔪 Brancas" },
	{ id = "caixas", nome = "🎁 Caixas" },
	{ id = "municao", nome = "🔶 Munição" },
	{ id = "equipamento", nome = "🦺 Equipamento" },
	{ id = "conserto", nome = "🔧 Consertar" },
	{ id = "outros", nome = "🛒 Produtos" },
}

local function categoria(p): string
	if p.tipo == "arma" then
		return Config.categoriaArma(p.id)
	elseif p.tipo == "conserto" then
		return "conserto"
	elseif p.tipo == "caixa" then
		return "caixas"
	elseif p.tipo == "colete" or p.tipo == "capacete" then
		return "equipamento"
	elseif p.tipo == "item" then
		local t = Config.Itens[p.id] and Config.Itens[p.id].tipo
		if t == "municao" then
			return "municao"
		elseif t == "acessorio" or t == "utilitario" then
			return "equipamento"
		end
	end
	return "outros"
end

-- produtos que SORTEIAM raridade na compra
local function sorteiaRaridade(p): boolean
	return p.tipo == "caixa" or p.tipo == "arma" or p.tipo == "colete" or p.tipo == "capacete"
		or (p.tipo == "item" and Config.Itens[p.id] and Config.Itens[p.id].tipo == "acessorio")
end

-- raridade que o jogador já tem desse produto (nil = não tem)
local function raridadeAtual(p): string?
	local d = InventarioUI.dados
	if p.tipo == "arma" then
		return if table.find(d.armas, p.id) then (d.raridades and d.raridades[p.id]) or "comum" else nil
	elseif p.tipo == "colete" or p.tipo == "capacete" then
		local chave = if p.tipo == "colete" then "Colete" else "Capacete"
		return if (player:GetAttribute(chave) or 0) > 0 then player:GetAttribute(chave .. "Raridade") else nil
	elseif p.tipo == "item" and (d.itens[p.id] or 0) > 0 then
		return (d.raridades and d.raridades[p.id]) or "comum"
	end
	return nil
end

-- cor e ícone do cabeçalho de cada loja
local function estiloLoja(lojaId: string): (Color3, string)
	if lojaId == "BalcaoConcessionaria" then
		return Color3.fromRGB(130, 70, 200), "garagem"
	elseif lojaId == "BalcaoLoja" then
		return Color3.fromRGB(190, 55, 55), "alvo"
	elseif lojaId == "BalcaoRestaurante" then
		return Color3.fromRGB(220, 120, 40), "carrinho"
	elseif Config.Lojas[lojaId] and Config.Lojas[lojaId].soSujo then
		return Color3.fromRGB(60, 60, 66), "alvo" -- mercado negro das comunidades
	elseif Config.Lojas[lojaId] and Config.Lojas[lojaId].pagaSujo then
		return Color3.fromRGB(150, 100, 40), "carrinho" -- banca de contrabando das comunidades
	end
	return Color3.fromRGB(40, 150, 90), "carrinho"
end

local function jaTemVeiculo(id: string): boolean
	return table.find(string.split(player:GetAttribute("VeiculosComprados") or "", ","), id) ~= nil
end

function LojaUI.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local C = UI.CORES
	local janela, conteudo, fechar, titulo, subtitulo = UI.janela({
		nome = "Loja", titulo = "", subtitulo = "Paga com o dinheiro do banco", tamanho = Vector2.new(540, 480), Parent = gui,
	})
	local cabecalho = titulo.Parent
	titulo.Size = UDim2.new(1, -290, 0, 26) -- deixa espaço para o saldo
	subtitulo.Size = UDim2.new(1, -290, 0, 16)
	fechar.Modal = true -- solta o mouse enquanto a loja está aberta
	-- saldo no canto do cabeçalho
	local saldo = UI.texto({
		Size = UDim2.fromOffset(220, 18), Position = UDim2.new(1, -280, 0, 23), Text = "", TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(170, 255, 190), TextXAlignment = Enum.TextXAlignment.Right, Parent = cabecalho,
	})
	local lojaAtual = nil
	local function atualizarSaldo()
		local ls = player:FindFirstChild("leaderstats")
		local banco = ls and ls:FindFirstChild("Banco")
		local texto = "Banco " .. UI.dinheiro(banco and banco.Value or 0)
		local loja = lojaAtual and Config.Lojas[lojaAtual]
		if loja and loja.soSujo then
			texto = "Sujo " .. UI.dinheiro(player:GetAttribute("Bolsa") or 0)
		elseif loja and loja.pagaSujo then
			texto = ("Sujo %s · %s"):format(UI.dinheiro(player:GetAttribute("Bolsa") or 0), texto)
		end
		saldo.Text = texto
		subtitulo.Text = if loja and loja.soSujo then ("Só aceita dinheiro SUJO · %d%% mais caro que a loja de armas"):format(math.round(((loja.multiplicador or 1) - 1) * 100))
			elseif loja and loja.pagaSujo then "Paga com o dinheiro sujo (o que faltar sai do banco)" else "Paga com o dinheiro do banco"
	end

	-- barra de abas (só aparece quando a loja tem mais de um tipo de produto)
	local barraAbas = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
		ScrollBarImageColor3 = C.borda, Visible = false, Parent = conteudo,
	})
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = barraAbas,
	})
	local abaAtual = nil
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.borda, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = conteudo,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	UI.novo("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), Parent = lista })
	local status = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -28), Text = "", TextScaled = false, TextSize = 16, Parent = conteudo,
	})

	-- quadro com TODAS as chances de uma caixa de armas
	local quadroCaixa = UI.novo("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.fundo or Color3.fromRGB(20, 22, 30), BorderSizePixel = 0,
		Visible = false, ZIndex = 20, Parent = conteudo,
	})
	UI.cantos(quadroCaixa, 10)
	local tituloCaixa = UI.texto({
		Size = UDim2.new(1, -130, 0, 26), Position = UDim2.fromOffset(8, 4), Text = "", TextScaled = false, TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Parent = quadroCaixa,
	})
	local voltarCaixa = UI.botao({
		Size = UDim2.fromOffset(110, 30), Position = UDim2.new(1, -116, 0, 2), Text = "Voltar", ZIndex = 21, Parent = quadroCaixa,
	})
	local listaCaixa = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 38), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 21, Parent = quadroCaixa,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listaCaixa })
	voltarCaixa.MouseButton1Click:Connect(function()
		quadroCaixa.Visible = false
	end)
	local function mostrarChances(caixaId: string)
		for _, c in listaCaixa:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local cx = Config.CaixasArmas[caixaId]
		tituloCaixa.Text = ("%s %s · chances"):format(cx.emoji, cx.nome)
		for i, e in Config.chancesCaixa(caixaId) do
			local a = Config.Armas[e.arma]
			local fogo = a.tipo ~= "branca"
			local txt = if e.chance >= 1 then ("%.1f%%"):format(e.chance) elseif e.chance >= 0.1 then ("%.2f%%"):format(e.chance)
				else ("%.3f%%"):format(e.chance)
			local l = UI.texto({
				Size = UDim2.new(1, -12, 0, 22), Text = ("%s %s  —  %s"):format(if fogo then "🔫" else "🔪", a.nome or e.arma, txt:gsub("%.", ",")),
				TextScaled = false, TextSize = 14, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = if fogo then Color3.fromRGB(255, 200, 90) else C.texto, LayoutOrder = i, ZIndex = 21, Parent = listaCaixa,
			})
			UI.novo("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = l })
		end
		UI.texto({
			Size = UDim2.new(1, -12, 0, 34), Text = "Depois da arma, a raridade é sorteada como numa compra normal. Se já tiver a arma, fica a melhor.",
			TextScaled = false, TextSize = 12, Font = Enum.Font.GothamMedium, TextWrapped = true, TextColor3 = C.cinza,
			LayoutOrder = 999, ZIndex = 21, Parent = listaCaixa,
		})
		quadroCaixa.Visible = true
	end

	local function montar(lojaId: string)
		for _, c in lista:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local loja = Config.Lojas[lojaId]
		local cor, icone = estiloLoja(lojaId)
		titulo.Text = loja.titulo
		cabecalho.BackgroundColor3 = cor
		for _, f in cabecalho:GetChildren() do
			if f:IsA("Frame") and f.Size.Y.Offset == 16 then
				f.BackgroundColor3 = cor -- o "tapa" dos cantos de baixo
			elseif f:IsA("Frame") and f.Size.X.Offset == 40 then
				local img = f:FindFirstChildOfClass("ImageLabel")
				if img then
					UI.mudarIcone(img, icone)
				end
			end
		end
		atualizarSaldo()
		quadroCaixa.Visible = false
		-- abas: só os tipos que esta loja vende; produtos da aba atual em ordem de preço
		local temCat = {}
		local nCat = 0
		for _, p in loja.produtos do
			local c = categoria(p)
			if not temCat[c] then
				temCat[c] = true
				nCat += 1
			end
		end
		for _, b in barraAbas:GetChildren() do
			if b:IsA("GuiObject") then
				b:Destroy()
			end
		end
		local comAbas = nCat > 1
		barraAbas.Visible = comAbas
		lista.Position = UDim2.fromOffset(0, if comAbas then 40 else 0)
		lista.Size = UDim2.new(1, 0, 1, if comAbas then -80 else -40)
		if comAbas and (not abaAtual or not temCat[abaAtual]) then
			for _, a in ABAS do
				if temCat[a.id] then
					abaAtual = a.id
					break
				end
			end
		end
		if comAbas then
			for i, a in ABAS do
				if temCat[a.id] then
					local b = UI.botao({
						Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Text = a.nome, LayoutOrder = i,
						BackgroundColor3 = if a.id == abaAtual then cor else C.linha, Parent = barraAbas,
					})
					UI.novo("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = b })
					UI.novo("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 14, Parent = b })
					b.TextScaled = false
					b.TextSize = 14
					b.MouseButton1Click:Connect(function()
						abaAtual = a.id
						montar(lojaId)
					end)
				end
			end
		end
		local produtos = {}
		for _, p in loja.produtos do
			if p.tipo == "conserto" and not p.id then
				-- aba Consertar: uma linha por arma do jogador que gasta
				if not comAbas or abaAtual == "conserto" then
					for _, arma in InventarioUI.dados.armas or {} do
						if not Config.armaInquebravel(arma) then
							table.insert(produtos, { tipo = "conserto", id = arma })
						end
					end
				end
			elseif not comAbas or categoria(p) == abaAtual then
				table.insert(produtos, p)
			end
		end
		if comAbas and abaAtual == "conserto" then
			-- Consertar: as mais gastas primeiro
			local function gasto(p)
				local u = InventarioUI.dados.uso and InventarioUI.dados.uso[p.id]
				return (if u then u.g else 0) / Config.durabilidadeMax(p.id)
			end
			table.sort(produtos, function(x, y)
				return gasto(x) > gasto(y)
			end)
		elseif comAbas then
			table.sort(produtos, function(x, y)
				local _, _, _, px = descreverProduto(x)
				local _, _, _, py = descreverProduto(y)
				return px < py
			end)
		end
		-- quadro das CHANCES de raridade (a Roblox exige mostrar as chances de sorteio)
		local temSorteio = false
		for _, p in produtos do
			temSorteio = temSorteio or sorteiaRaridade(p)
		end
		if temSorteio then
			local quadroChances = UI.painel({
				Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.linha, BackgroundTransparency = 0, LayoutOrder = 0, Parent = lista,
			})
			UI.texto({
				Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 5), TextScaled = false, TextSize = 13,
				Text = "🎲 RARIDADE sorteada na compra (mais dano / proteção):",
				TextXAlignment = Enum.TextXAlignment.Left, Parent = quadroChances,
			})
			local partes = {}
			for _, e in Config.RaridadeCompra do
				local R = Config.Raridades[e.id]
				local cor = R.cor
				table.insert(partes, ('<font color="#%02X%02X%02X"><b>%s %s%%</b></font>'):format(
					math.floor(cor.R * 255), math.floor(cor.G * 255), math.floor(cor.B * 255), R.nome, (tostring(e.chance):gsub("%.", ","))))
			end
			UI.texto({
				Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 26), TextScaled = false, TextSize = 13, RichText = true,
				Text = table.concat(partes, "  ·  "),
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = quadroChances,
			})
			UI.texto({
				Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 46), TextScaled = false, TextSize = 11,
				Font = Enum.Font.GothamMedium, TextColor3 = C.cinza, Text = "Comprar de novo sorteia outra vez e você fica com a melhor.",
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = quadroChances,
			})
		end
		for i, p in produtos do
			local emoji, nome, desc, preco, corItem = descreverProduto(p)
			preco = Config.precoLoja(lojaId, preco) -- mercado negro: mais caro
			local atual = if sorteiaRaridade(p) then raridadeAtual(p) else nil
			local Ratual = atual and Config.Raridades[atual]
			if Ratual then
				desc = ("Sua: %s · %s"):format(Ratual.nome, desc)
			end
			local linha = UI.painel({
				Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.linha, BackgroundTransparency = 0, LayoutOrder = i, Parent = lista,
			})
			local quadro = UI.novo("Frame", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = corItem, Parent = linha })
			UI.cantos(quadro, 12)
			UI.brilho(quadro, 0.7)
			-- desenho do item (folha IconesItens); sem desenho (carro) fica o emoji
			local idIcone = if p.tipo == "capacete" then "Capacete" elseif p.tipo == "colete" or p.tipo == nil then "Colete" else p.id
			local img = UI.novo("ImageLabel", {
				Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), BackgroundTransparency = 1, Parent = quadro,
			})
			if not IconesItens.aplicar(img, idIcone) then
				img:Destroy()
				UI.texto({ Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), Text = emoji, Parent = quadro })
			end
			local larg = if p.tipo == "caixa" then -276 else -200 -- a caixa tem o botão "Chances" a mais
			local rotuloNome = UI.texto({
				Size = UDim2.new(1, larg, 0, 22), Position = UDim2.fromOffset(68, 10), Text = nome, TextScaled = false, TextSize = 17,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = linha,
			})
			if Ratual and atual ~= "comum" then
				rotuloNome.TextColor3 = Ratual.cor
			end
			UI.texto({
				Size = UDim2.new(1, larg, 0, 28), Position = UDim2.fromOffset(68, 33), Text = desc, Font = Enum.Font.GothamMedium,
				TextScaled = false, TextSize = 12, TextWrapped = true, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Parent = linha,
			})
			-- arma que já tem: dá para comprar de novo (sorteia outra raridade); lendária não precisa
			local jaTem = (p.tipo == "veiculo" and jaTemVeiculo(p.id)) or (p.tipo == "arma" and atual == "lendario")
			local rotuloFeito = if p.tipo == "arma" then "Lendária" else "Já tem"
			if p.tipo == "conserto" then
				local u = InventarioUI.dados.uso and InventarioUI.dados.uso[p.id]
				if not u or u.g <= 0 then
					jaTem, rotuloFeito = true, "Nova"
				elseif u.c >= Config.Durabilidade.maxConsertos then
					jaTem, rotuloFeito = true, "Sem conserto"
				end
			end
			local deNovo = p.tipo == "arma" and atual ~= nil and not jaTem
			local comprar = UI.botao({
				Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0.5, -20),
				BackgroundColor3 = if jaTem then Color3.fromRGB(70, 74, 92) elseif deNovo then Color3.fromRGB(120, 70, 190) else C.verde,
				Text = if jaTem then rotuloFeito elseif deNovo then "🎲 " .. UI.dinheiro(preco) else UI.dinheiro(preco),
				Parent = linha,
			})
			UI.novo("UITextSizeConstraint", { MaxTextSize = 18, Parent = comprar })
			if p.tipo == "caixa" then
				local ver = UI.botao({
					Size = UDim2.fromOffset(70, 40), Position = UDim2.new(1, -202, 0.5, -20), BackgroundColor3 = Color3.fromRGB(70, 74, 92),
					Text = "Chances", Parent = linha,
				})
				UI.novo("UITextSizeConstraint", { MaxTextSize = 14, Parent = ver })
				ver.MouseButton1Click:Connect(function()
					mostrarChances(p.id)
				end)
			end
			comprar.MouseButton1Click:Connect(function()
				local ok, msg = remotes.Comprar:InvokeServer(lojaId, p.tipo, p.id)
				status.Text = msg or ""
				status.TextColor3 = if ok then Color3.fromRGB(110, 230, 120) else Color3.fromRGB(255, 85, 85)
				atualizarSaldo()
				if ok then
					SonsJogo.tocar("compra")
					task.wait(0.2)
					if janela.Visible and lojaAtual == lojaId then
						montar(lojaId)
					end
				end
			end)
		end
	end

	remotes:WaitForChild("AbrirLoja").OnClientEvent:Connect(function(lojaId)
		if not Config.Lojas[lojaId] then
			return
		end
		lojaAtual = lojaId
		status.Text = ""
		montar(lojaId)
		janela.Visible = true
		UI.janelaAberta("Loja", true)
	end)
	fechar.MouseButton1Click:Connect(function()
		janela.Visible = false
		UI.janelaAberta("Loja", false)
	end)
	-- longe do balcão, fecha sozinha
	task.spawn(function()
		while true do
			task.wait(0.5)
			if janela.Visible and lojaAtual then
				local balcao = workspace:FindFirstChild(lojaAtual, true)
				local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not balcao or not raiz or (raiz.Position - balcao.Position).Magnitude > 25 then
					janela.Visible = false
					UI.janelaAberta("Loja", false)
				end
			end
		end
	end)
end

return LojaUI
