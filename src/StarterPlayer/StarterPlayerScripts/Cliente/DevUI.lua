-- MENU DE DEV: botão "🛠 DEV" no canto esquerdo (ou F2). Só aparece se o servidor marcar o jogador como Dev.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local DevUI = {}

local BOTOES = {
	{ acao = "dinheiro", texto = "💰 +$1.000.000", cor = Color3.fromRGB(40, 160, 80) },
	{ acao = "infinito", texto = "♾ Dinheiro infinito", cor = Color3.fromRGB(40, 160, 80) },
	{ acao = "sujo", texto = "💵 Bolsa cheia (sujo)", cor = Color3.fromRGB(120, 140, 60) },
	{ acao = "armas", texto = "🔫 Todas as armas", cor = Color3.fromRGB(170, 60, 60) },
	{ acao = "itens", texto = "🎒 5 de cada item", cor = Color3.fromRGB(200, 120, 50) },
	{ acao = "veiculos", texto = "🚗 Todos os veículos", cor = Color3.fromRGB(150, 70, 200) },
	{ acao = "nivelMais", texto = "⭐ +10 níveis", cor = Color3.fromRGB(210, 170, 40) },
	{ acao = "nivelMax", texto = "⭐ Nível máximo", cor = Color3.fromRGB(210, 170, 40) },
	{ acao = "nivel1", texto = "⭐ Voltar ao nível 1", cor = Color3.fromRGB(110, 110, 120) },
	{ acao = "curar", texto = "❤ Curar + energia", cor = Color3.fromRGB(60, 140, 220) },
}

function DevUI.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local abrirBotao = UI.botao({
		Name = "BotaoDev", Size = UDim2.fromOffset(96, 34), Position = UDim2.new(0, 12, 0, 240),
		BackgroundColor3 = Color3.fromRGB(70, 70, 90), Text = "🛠 DEV (F2)", Visible = false, Parent = gui,
	})
	local janela = UI.painel({
		Name = "MenuDev", Size = UDim2.fromOffset(420, 330), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 6, Parent = gui,
	})
	UI.texto({
		Size = UDim2.new(1, -80, 0, 30), Position = UDim2.fromOffset(16, 10), Text = "🛠 MENU DE DEV (só você vê)",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Parent = janela,
	})
	local fechar = UI.botao({
		Size = UDim2.fromOffset(40, 32), Position = UDim2.new(1, -52, 0, 10),
		BackgroundColor3 = Color3.fromRGB(200, 50, 50), Text = "X", Parent = janela,
	})
	fechar.Modal = true -- solta o mouse enquanto o menu está aberto
	local grade = UI.novo("Frame", { Size = UDim2.new(1, -24, 1, -56), Position = UDim2.fromOffset(12, 50), BackgroundTransparency = 1, Parent = janela })
	UI.novo("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 44), CellPadding = UDim2.fromOffset(12, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grade })

	local evento = remotes:WaitForChild("Dev")
	local botaoInfinito: TextButton? = nil
	for i, b in BOTOES do
		local botao = UI.botao({ BackgroundColor3 = b.cor, Text = b.texto, LayoutOrder = i, Parent = grade })
		botao.MouseButton1Click:Connect(function()
			evento:FireServer(b.acao)
		end)
		if b.acao == "infinito" then
			botaoInfinito = botao
		end
	end
	player:GetAttributeChangedSignal("DevInfinito"):Connect(function()
		if botaoInfinito then
			botaoInfinito.Text = if player:GetAttribute("DevInfinito") then "♾ Infinito: LIGADO" else "♾ Dinheiro infinito"
		end
	end)

	local function abrir(valor: boolean)
		janela.Visible = valor
		UI.janelaAberta("Dev", valor)
	end
	abrirBotao.MouseButton1Click:Connect(function()
		abrir(not janela.Visible)
	end)
	fechar.MouseButton1Click:Connect(function()
		abrir(false)
	end)
	UserInputService.InputBegan:Connect(function(input, processado)
		if not processado and input.KeyCode == Enum.KeyCode.F2 and player:GetAttribute("Dev") then
			abrir(not janela.Visible)
		end
	end)

	local function atualizar()
		local dev = player:GetAttribute("Dev") == true
		abrirBotao.Visible = dev
		if not dev then
			abrir(false)
		end
	end
	player:GetAttributeChangedSignal("Dev"):Connect(atualizar)
	atualizar()
end

return DevUI
