--[[
	LOJA DE ROBUX — tela (servidor: Sistemas/LojaRobux.lua, lista em Config.LojaRobux).
	Botão dourado "💎 LOJA" na esquerda da tela. Abas: Exclusivos (passes), Dinheiro, Boosts, Pacotes.
	Cada cartão mostra o preço em Robux; clicar pede ao servidor, que abre a janela de compra da Roblox
	(ou, no Studio com id 0, entrega na hora para testar).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local LojaRobuxUI = {}

local L = Config.LojaRobux
local ROBUX = utf8.char(0xE002) -- ícone do Robux nas fontes do Roblox
local OURO = Color3.fromRGB(255, 196, 40)
local ABAS = {
	{ id = "exclusivos", nome = "💎 Exclusivos" },
	{ id = "dinheiro", nome = "💵 Dinheiro" },
	{ id = "boosts", nome = "⚡ Boosts" },
	{ id = "pacotes", nome = "🔫 Pacotes" },
}

local abrirFn = nil
local EH_PASSE = {} -- [chave] = true para os game passes (compra única)
for _, p in L.passes do
	EH_PASSE[p.chave] = true
end

function LojaRobuxUI.abrir()
	if abrirFn then
		abrirFn()
	end
end

function LojaRobuxUI.iniciar(gui: ScreenGui)
	local player = Players.LocalPlayer
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LojaRobux") :: RemoteFunction
	local C = UI.CORES

	-- botão na tela
	local botao = UI.novo("TextButton", {
		Name = "BotaoLojaRobux", Size = UDim2.fromOffset(118, 38), Position = UDim2.new(0, 12, 0, 292),
		BackgroundColor3 = OURO, Text = "", AutoButtonColor = true, Parent = gui,
	})
	UI.cantos(botao, 10)
	UI.borda(botao, Color3.fromRGB(255, 240, 180), 0.1, 2)
	local brilho = UI.novo("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 170, 20)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 240, 150)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 170, 20)),
		}),
		Parent = botao,
	})
	TweenService:Create(brilho, TweenInfo.new(2.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()
	brilho.Offset = Vector2.new(-1, 0)
	UI.texto({
		Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 5), Text = "💎 LOJA",
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(60, 34, 0), Parent = botao,
	})

	local jan, conteudo, fechar, _, subtitulo = UI.janela({
		nome = "LojaRobux", titulo = "LOJA VIP", subtitulo = "Itens exclusivos e melhorias com Robux", icone = "carrinho",
		cor = Color3.fromRGB(200, 140, 10), tamanho = Vector2.new(660, 470), ZIndex = 7, Parent = gui,
	})
	fechar.Modal = true -- solta o mouse enquanto a loja está aberta

	-- abas
	local barra = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = conteudo })
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = barra })
	local botoesAba = {}
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -44), Position = UDim2.fromOffset(0, 44), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = conteudo,
	})
	UI.novo("UIGridLayout", {
		CellSize = UDim2.new(0.5, -6, 0, 132), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista,
	})

	local abaAtual = "exclusivos"
	local info = nil
	local ocupado = false

	local function itensDaAba(aba: string)
		local t = {}
		for _, p in L.passes do
			if p.aba == aba then
				table.insert(t, p)
			end
		end
		for _, p in L.produtos do
			if p.aba == aba then
				table.insert(t, p)
			end
		end
		return t
	end

	local function minutos(ate: number?): number
		if not info or not ate then
			return 0
		end
		return math.max(0, math.floor((ate - info.agora) / 60))
	end

	local desenhar

	local function comprar(item)
		if ocupado then
			return
		end
		ocupado = true
		local ok, resp = pcall(function()
			return remote:InvokeServer("comprar", item.chave)
		end)
		ocupado = false
		if ok then
			task.delay(1, function()
				local ok2, okInfo, dados = pcall(function()
					return remote:InvokeServer("info")
				end)
				if ok2 and okInfo then
					info = dados
					desenhar()
				end
			end)
		end
		return resp
	end

	local function cartao(item, ordem: number)
		local tem = EH_PASSE[item.chave] and info and info.possui and info.possui[item.chave]
		local f = UI.novo("Frame", { BackgroundColor3 = C.linha, BorderSizePixel = 0, LayoutOrder = ordem, Parent = lista })
		UI.cantos(f, 12)
		UI.borda(f, if item.aba == "exclusivos" then OURO else C.borda, if item.aba == "exclusivos" then 0.3 else 0.5, 1.5)
		UI.texto({ Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(10, 10), Text = item.emoji or "💎", Parent = f })
		UI.texto({
			Size = UDim2.new(1, -70, 0, 22), Position = UDim2.fromOffset(62, 10), Text = item.nome, TextScaled = false, TextSize = 17,
			Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = if item.aba == "exclusivos" then OURO else C.texto, Parent = f,
		})
		local desc = item.desc or ""
		if item.efeito == "xpTempo" and minutos(info and info.xpAte) > 0 then
			desc = ("Ativo: %d min restantes. "):format(minutos(info.xpAte)) .. desc
		elseif item.efeito == "protecaoTempo" and minutos(info and info.protecaoAte) > 0 then
			desc = ("Ativo: %d min restantes. "):format(minutos(info.protecaoAte)) .. desc
		elseif item.efeito == "dinheiro" then
			desc = "Vai direto para o seu BANCO (dinheiro limpo)."
		end
		UI.texto({
			Size = UDim2.new(1, -72, 0, 56), Position = UDim2.fromOffset(62, 34), Text = desc, TextScaled = false, TextSize = 13,
			Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.cinza, Parent = f,
		})
		if item.selo then
			local s = UI.novo("Frame", {
				Size = UDim2.fromOffset(110, 20), Position = UDim2.new(1, -118, 0, 10), BackgroundColor3 = C.vermelho, BorderSizePixel = 0, Parent = f,
			})
			UI.cantos(s, 6)
			UI.texto({ Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = item.selo, Parent = s })
		end
		local emBreve = (not item.id or item.id <= 0) and not (info and info.teste)
		local texto, cor = (ROBUX .. " " .. tostring(item.robux)), C.verde
		if tem then
			texto, cor = "✔ VOCÊ TEM", C.borda
		elseif emBreve then
			texto, cor = "EM BREVE", C.borda
		end
		local b = UI.botao({
			Size = UDim2.new(1, -20, 0, 32), Position = UDim2.new(0, 10, 1, -40), BackgroundColor3 = cor, Text = texto,
			AutoButtonColor = not tem and not emBreve, Parent = f,
		})
		if not tem and not emBreve then
			b.MouseButton1Click:Connect(function()
				b.Text = "..."
				comprar(item)
				task.delay(1.5, function()
					if b.Parent then
						b.Text = texto
					end
				end)
			end)
		end
	end

	function desenhar()
		for _, c in lista:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for id, b in botoesAba do
			b.BackgroundColor3 = if id == abaAtual then OURO else C.linha
			b.TextColor3 = if id == abaAtual then Color3.fromRGB(50, 30, 0) else C.texto
		end
		for i, item in itensDaAba(abaAtual) do
			cartao(item, i)
		end
		local partes = {}
		if info and minutos(info.xpAte) > 0 then
			table.insert(partes, ("⭐ XP 2×: %d min"):format(minutos(info.xpAte)))
		end
		if info and minutos(info.protecaoAte) > 0 then
			table.insert(partes, ("🛡 Protegido: %d min"):format(minutos(info.protecaoAte)))
		end
		subtitulo.Text = if #partes > 0 then table.concat(partes, "  ·  ") else "Itens exclusivos e melhorias com Robux"
	end

	for i, a in ABAS do
		local b = UI.botao({
			Size = UDim2.new(0.25, -6, 1, 0), BackgroundColor3 = C.linha, Text = a.nome, LayoutOrder = i, Parent = barra,
		})
		botoesAba[a.id] = b
		b.MouseButton1Click:Connect(function()
			abaAtual = a.id
			lista.CanvasPosition = Vector2.zero
			desenhar()
		end)
	end

	local function abrir()
		jan.Visible = true
		UI.janelaAberta("LojaRobux", true)
		lista.CanvasPosition = Vector2.zero
		desenhar()
		task.spawn(function()
			local ok, okInfo, dados = pcall(function()
				return remote:InvokeServer("info")
			end)
			if ok and okInfo then
				info = dados
				if jan.Visible then
					desenhar()
				end
			end
		end)
	end
	abrirFn = abrir
	local function fecharJanela()
		jan.Visible = false
		UI.janelaAberta("LojaRobux", false)
	end
	botao.MouseButton1Click:Connect(function()
		if jan.Visible then
			fecharJanela()
		else
			abrir()
		end
	end)
	fechar.MouseButton1Click:Connect(fecharJanela)
	-- o botão só aparece depois de entrar no jogo (a tela inicial fica limpa)
	local function verBotao()
		botao.Visible = player.Character ~= nil
	end
	player.CharacterAdded:Connect(verBotao)
	verBotao()
end

return LojaRobuxUI
