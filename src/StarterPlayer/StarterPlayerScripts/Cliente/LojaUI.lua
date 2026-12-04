-- Janela das lojas: cada balcão (armas, conveniência, restaurante, concessionária) mostra os produtos dele
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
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
			else i.descricao or ""
		return i.emoji, i.nome, desc, i.preco, if i.tipo == "municao" then Color3.fromRGB(150, 120, 50) else Color3.fromRGB(50, 130, 90)
	elseif p.tipo == "veiculo" then
		local v = Config.Veiculos[p.id]
		local emoji = if v.tipo == "moto" then "🏍" elseif v.tipo == "bike" then "🚲" else "🚗"
		return emoji, v.nome, ("Vel. máx %d km/h · fica salvo na Garagem"):format(v.velocidade), v.preco, Color3.fromRGB(110, 60, 170)
	else
		return "🦺", "Colete à prova de balas", "Absorve parte dos tiros. Perde ao morrer.", Config.Colete.preco, Color3.fromRGB(50, 100, 170)
	end
end

-- cor e ícone do cabeçalho de cada loja
local function estiloLoja(lojaId: string): (Color3, string)
	if lojaId == "BalcaoConcessionaria" then
		return Color3.fromRGB(130, 70, 200), "garagem"
	elseif lojaId == "BalcaoLoja" then
		return Color3.fromRGB(190, 55, 55), "alvo"
	elseif lojaId == "BalcaoRestaurante" then
		return Color3.fromRGB(220, 120, 40), "carrinho"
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
		Size = UDim2.fromOffset(150, 18), Position = UDim2.new(1, -210, 0, 23), Text = "", TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(170, 255, 190), TextXAlignment = Enum.TextXAlignment.Right, Parent = cabecalho,
	})
	local function atualizarSaldo()
		local ls = player:FindFirstChild("leaderstats")
		local banco = ls and ls:FindFirstChild("Banco")
		saldo.Text = "Banco " .. UI.dinheiro(banco and banco.Value or 0)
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

	local lojaAtual = nil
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
		for i, p in loja.produtos do
			local emoji, nome, desc, preco, corItem = descreverProduto(p)
			local linha = UI.painel({
				Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.linha, BackgroundTransparency = 0, LayoutOrder = i, Parent = lista,
			})
			local quadro = UI.novo("Frame", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = corItem, Parent = linha })
			UI.cantos(quadro, 12)
			UI.brilho(quadro, 0.7)
			UI.texto({ Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), Text = emoji, Parent = quadro })
			UI.texto({
				Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(68, 10), Text = nome, TextScaled = false, TextSize = 17,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = linha,
			})
			UI.texto({
				Size = UDim2.new(1, -200, 0, 28), Position = UDim2.fromOffset(68, 33), Text = desc, Font = Enum.Font.GothamMedium,
				TextScaled = false, TextSize = 12, TextWrapped = true, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Parent = linha,
			})
			local jaTem = (p.tipo == "arma" and table.find(InventarioUI.dados.armas, p.id) ~= nil)
				or (p.tipo == "veiculo" and jaTemVeiculo(p.id))
			local comprar = UI.botao({
				Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0.5, -20),
				BackgroundColor3 = if jaTem then Color3.fromRGB(70, 74, 92) else C.verde,
				Text = if jaTem then "Já tem" else UI.dinheiro(preco), Parent = linha,
			})
			UI.novo("UITextSizeConstraint", { MaxTextSize = 18, Parent = comprar })
			comprar.MouseButton1Click:Connect(function()
				local ok, msg = remotes.Comprar:InvokeServer(lojaId, p.tipo, p.id)
				status.Text = msg or ""
				status.TextColor3 = if ok then Color3.fromRGB(110, 230, 120) else Color3.fromRGB(255, 85, 85)
				atualizarSaldo()
				if ok then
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
