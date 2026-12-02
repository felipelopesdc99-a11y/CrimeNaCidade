-- Janela das lojas: cada balcão (armas, conveniência, restaurante, concessionária) mostra os produtos dele
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local LojaUI = {}

local function descreverProduto(p)
	if p.tipo == "arma" then
		local a = Config.Armas[p.id]
		local extra = if a.projeteis > 1 then (" ×%d"):format(a.projeteis) else ""
		return "🔫 " .. p.id, ("Dano %d%s · pente %d · %s%s"):format(
			a.dano, extra, a.pente, Config.Itens[a.municao].nome, if a.automatica then " · automática" else ""
		), a.preco
	elseif p.tipo == "item" then
		local i = Config.Itens[p.id]
		local qtd = i.pacote or 1
		local desc = if i.tipo == "municao" then ("Pacote com %d balas"):format(qtd)
			elseif i.cura then ("+%d de vida (use pelo inventário)"):format(i.cura)
			elseif i.energia then "Enche a energia (use pelo inventário)"
			else ""
		return ("%s %s"):format(i.emoji, i.nome), desc, i.preco
	elseif p.tipo == "veiculo" then
		local v = Config.Veiculos[p.id]
		local emoji = if v.tipo == "moto" then "🏍" elseif v.tipo == "bike" then "🚲" else "🚗"
		return ("%s %s"):format(emoji, v.nome), ("Vel. máx %d km/h · fica salvo na Garagem"):format(v.velocidade), v.preco
	else
		return "🦺 Colete à prova de balas", "Absorve parte dos tiros. Perde ao morrer.", Config.Colete.preco
	end
end

local function jaTemVeiculo(id: string): boolean
	return table.find(string.split(player:GetAttribute("VeiculosComprados") or "", ","), id) ~= nil
end

function LojaUI.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local janela = UI.painel({
		Name = "Loja", Size = UDim2.fromOffset(500, 440), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 5, Parent = gui,
	})
	local titulo = UI.texto({
		Size = UDim2.new(1, -80, 0, 36), Position = UDim2.fromOffset(16, 12), Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Parent = janela,
	})
	local fechar = UI.botao({
		Size = UDim2.fromOffset(40, 36), Position = UDim2.new(1, -52, 0, 12),
		BackgroundColor3 = Color3.fromRGB(200, 50, 50), Text = "X", Parent = janela,
	})
	fechar.Modal = true -- solta o mouse enquanto a loja está aberta
	UI.texto({
		Size = UDim2.new(1, -32, 0, 18), Position = UDim2.fromOffset(16, 50), Font = Enum.Font.Gotham,
		TextColor3 = Color3.fromRGB(170, 170, 185), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Paga com o dinheiro do banco.", Parent = janela,
	})

	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -124), Position = UDim2.fromOffset(12, 76),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = janela,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	local status = UI.texto({ Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0, 12, 1, -40), Text = "", Parent = janela })

	local lojaAtual = nil
	local function montar(lojaId: string)
		for _, c in lista:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local loja = Config.Lojas[lojaId]
		titulo.Text = loja.titulo
		for i, p in loja.produtos do
			local nome, desc, preco = descreverProduto(p)
			local linha = UI.painel({
				Size = UDim2.new(1, -8, 0, 60), BackgroundColor3 = Color3.fromRGB(36, 36, 46),
				BackgroundTransparency = 0, LayoutOrder = i, Parent = lista,
			})
			UI.texto({ Size = UDim2.new(0.64, 0, 0, 26), Position = UDim2.fromOffset(12, 5), Text = nome, TextXAlignment = Enum.TextXAlignment.Left, Parent = linha })
			UI.texto({
				Size = UDim2.new(0.64, 0, 0, 18), Position = UDim2.fromOffset(12, 34), Text = desc, Font = Enum.Font.Gotham,
				TextColor3 = Color3.fromRGB(170, 170, 185), TextXAlignment = Enum.TextXAlignment.Left, Parent = linha,
			})
			local jaTem = (p.tipo == "arma" and table.find(InventarioUI.dados.armas, p.id) ~= nil)
				or (p.tipo == "veiculo" and jaTemVeiculo(p.id))
			local comprar = UI.botao({
				Size = UDim2.new(0.28, 0, 0, 42), Position = UDim2.new(0.7, 0, 0, 9),
				BackgroundColor3 = if jaTem then Color3.fromRGB(70, 70, 80) else Color3.fromRGB(40, 160, 80),
				Text = if jaTem then "Já tem" else UI.dinheiro(preco), Parent = linha,
			})
			comprar.MouseButton1Click:Connect(function()
				local ok, msg = remotes.Comprar:InvokeServer(lojaId, p.tipo, p.id)
				status.Text = msg or ""
				status.TextColor3 = if ok then Color3.fromRGB(110, 230, 120) else Color3.fromRGB(255, 85, 85)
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
