-- MENU DE DEV: botão "🛠 DEV" no canto esquerdo (ou F2). Só aparece se o servidor marcar o jogador como Dev.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local DevUI = {}

local BOTOES = {
	{ acao = "dinheiro", texto = "+$1.000.000", icone = "banco", cor = Color3.fromRGB(40, 160, 80) },
	{ acao = "infinito", texto = "Dinheiro infinito", icone = "dinheiro", cor = Color3.fromRGB(40, 160, 80) },
	{ acao = "sujo", texto = "Bolsa cheia (sujo)", icone = "dinheiro", cor = Color3.fromRGB(150, 130, 40) },
	{ acao = "armas", texto = "Todas as armas", icone = "alvo", cor = Color3.fromRGB(180, 60, 60) },
	{ acao = "itens", texto = "5 de cada item", icone = "mochila", cor = Color3.fromRGB(210, 120, 45) },
	{ acao = "veiculos", texto = "Todos os veículos", icone = "garagem", cor = Color3.fromRGB(140, 70, 200) },
	{ acao = "nivelMais", texto = "+10 níveis", icone = "skills", cor = Color3.fromRGB(210, 160, 30) },
	{ acao = "nivelMax", texto = "Nível máximo", icone = "skills", cor = Color3.fromRGB(210, 160, 30) },
	{ acao = "nivel1", texto = "Voltar ao nível 1", icone = "girar", cor = Color3.fromRGB(100, 104, 124) },
	{ acao = "curar", texto = "Curar + energia", icone = "vida", cor = Color3.fromRGB(60, 140, 220) },
}

function DevUI.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local C = UI.CORES

	local abrirBotao = UI.novo("TextButton", {
		Name = "BotaoDev", Size = UDim2.fromOffset(104, 34), Position = if UI.compacto() then UDim2.fromOffset(272, 12) else UDim2.new(0, 12, 0, 250), -- (celular: ao lado do painel de dinheiro)
		BackgroundColor3 = C.painel, BackgroundTransparency = 0.12, Text = "", AutoButtonColor = true, Visible = false, Parent = gui,
	})
	UI.cantos(abrirBotao, 10)
	UI.borda(abrirBotao, C.roxo, 0.2, 1.5)
	UI.icone("ferramenta", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(10, 8), ImageColor3 = C.roxo, Parent = abrirBotao })
	UI.texto({
		Size = UDim2.new(1, -38, 0, 16), Position = UDim2.fromOffset(34, 9), Text = "DEV (F2)", TextScaled = false, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = abrirBotao,
	})
	local janela, conteudo, fechar = UI.janela({
		nome = "MenuDev", titulo = "MENU DE DEV", subtitulo = "Só você vê (e só no Studio)", icone = "ferramenta",
		cor = C.roxo, tamanho = Vector2.new(460, 380), ZIndex = 6, Parent = gui,
	})
	fechar.Modal = true -- solta o mouse enquanto o menu está aberto
	local grade = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = conteudo })
	UI.novo("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 50), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grade })

	local evento = remotes:WaitForChild("Dev")
	local botaoInfinito: TextLabel? = nil
	for i, b in BOTOES do
		local botao = UI.novo("TextButton", { BackgroundColor3 = C.linha, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = grade })
		UI.cantos(botao, 12)
		UI.borda(botao, C.borda, 0.5)
		UI.selo(b.icone, b.cor, 34, { Position = UDim2.new(0, 8, 0.5, -17), Parent = botao })
		local rotulo = UI.texto({
			Name = "Rotulo", Size = UDim2.new(1, -56, 0, 18), Position = UDim2.new(0, 50, 0.5, -9), Text = b.texto, TextScaled = false,
			TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = botao,
		})
		botao.MouseButton1Click:Connect(function()
			evento:FireServer(b.acao)
		end)
		if b.acao == "infinito" then
			botaoInfinito = rotulo
		end
	end
	player:GetAttributeChangedSignal("DevInfinito"):Connect(function()
		if botaoInfinito then
			botaoInfinito.Text = if player:GetAttribute("DevInfinito") then "Infinito: LIGADO" else "Dinheiro infinito"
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
