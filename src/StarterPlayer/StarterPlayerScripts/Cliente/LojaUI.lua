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

-- produtos que SORTEIAM raridade na compra
local function sorteiaRaridade(p): boolean
	return p.tipo == "arma" or p.tipo == "colete" or p.tipo == "capacete"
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

	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.borda, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = conteudo,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	UI.novo("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), Parent = lista })
	local status = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -28), Text = "", TextScaled = false, TextSize = 16, Parent = conteudo,
	})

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
		-- quadro das CHANCES de raridade (a Roblox exige mostrar as chances de sorteio)
		local temSorteio = false
		for _, p in loja.produtos do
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
		for i, p in loja.produtos do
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
			local rotuloNome = UI.texto({
				Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(68, 10), Text = nome, TextScaled = false, TextSize = 17,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = linha,
			})
			if Ratual and atual ~= "comum" then
				rotuloNome.TextColor3 = Ratual.cor
			end
			UI.texto({
				Size = UDim2.new(1, -200, 0, 28), Position = UDim2.fromOffset(68, 33), Text = desc, Font = Enum.Font.GothamMedium,
				TextScaled = false, TextSize = 12, TextWrapped = true, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Parent = linha,
			})
			-- arma que já tem: dá para comprar de novo (sorteia outra raridade); lendária não precisa
			local jaTem = (p.tipo == "veiculo" and jaTemVeiculo(p.id)) or (p.tipo == "arma" and atual == "lendario")
			local deNovo = p.tipo == "arma" and atual ~= nil and not jaTem
			local comprar = UI.botao({
				Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0.5, -20),
				BackgroundColor3 = if jaTem then Color3.fromRGB(70, 74, 92) elseif deNovo then Color3.fromRGB(120, 70, 190) else C.verde,
				Text = if jaTem then (if p.tipo == "arma" then "Lendária" else "Já tem") elseif deNovo then "🎲 " .. UI.dinheiro(preco) else UI.dinheiro(preco),
				Parent = linha,
			})
			UI.novo("UITextSizeConstraint", { MaxTextSize = 18, Parent = comprar })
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
