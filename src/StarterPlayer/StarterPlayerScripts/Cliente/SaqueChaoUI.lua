--[[
	JANELA DA MOCHILA NO CHÃO (Felipe, 04/12/2026: "clicar uma vez E e poder abrir a mochila e pegar só o que
	quiser clicando, ou segurando E pega tudo").
	- TOQUE no E (soltar antes de a barra encher) abre esta janela com o que tem dentro; cada linha tem PEGAR.
	- SEGURAR o E até o fim pega tudo (Itens.lua, prompt.Triggered), como antes.
	- Servidor: RemoteFunction "SaqueChao" ("ver" | "pegar", tipo, id | "tudo") em Sistemas/Itens.lua; ele confere
	  distância, bolsa cheia e arma repetida e devolve a lista nova. A janela fecha sozinha se a mochila sumir
	  ou se a pessoa se afastar.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local C = UI.CORES

local SaqueChaoUI = {}

local remote: RemoteFunction
local janela, conteudo, fecharBotao, tituloTexto, subtituloTexto
local lista: ScrollingFrame
local tudoBotao: TextButton
local mochilaAberta: Model? = nil
local ocupado = false
local SUBTITULO = "Clique no que quer pegar · segure E para pegar tudo"

local function mochilaDoPrompt(prompt: ProximityPrompt): Model?
	if prompt.Name ~= "Pegar" then
		return nil
	end
	local m = prompt:FindFirstAncestorOfClass("Model")
	return if m and m.Name == "Saque" and m.Parent == workspace then m else nil
end

local function fechar()
	mochilaAberta = nil
	if janela then
		janela.Visible = false
	end
	UI.janelaAberta("SaqueChao", false)
end

local function aviso(texto: string, cor: Color3?)
	subtituloTexto.Text = texto
	subtituloTexto.TextColor3 = cor or Color3.fromRGB(225, 230, 245)
	task.delay(2.5, function()
		if subtituloTexto.Text == texto then
			subtituloTexto.Text = SUBTITULO
			subtituloTexto.TextColor3 = Color3.fromRGB(225, 230, 245)
		end
	end)
end

local desenhar -- (definida abaixo)

local function pedir(acao: string, tipo: string?, id: string?)
	if ocupado or not mochilaAberta then
		return
	end
	ocupado = true
	local ok, resposta = remote:InvokeServer(acao, mochilaAberta, tipo, id)
	ocupado = false
	if not ok then
		aviso(tostring(resposta), C.vermelho)
		return
	end
	if typeof(resposta) ~= "table" or #resposta == 0 then
		fechar() -- esvaziou (a mochila some)
		return
	end
	desenhar(resposta)
end

local function linha(entrada, ordem: number)
	local r = entrada.raridade and Config.Raridades[entrada.raridade]
	local cor = if r then r.cor else C.texto
	local f = UI.novo("Frame", {
		Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = C.linha, BorderSizePixel = 0, LayoutOrder = ordem, Parent = lista,
	})
	UI.cantos(f, 10)
	UI.borda(f, cor, 0.55)
	-- faixinha na cor da raridade
	local faixa = UI.novo("Frame", { Size = UDim2.new(0, 5, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = cor, BorderSizePixel = 0, Parent = f })
	UI.cantos(faixa, 3)
	local emoji = if entrada.tipo == "sujo" then "💵" elseif entrada.tipo == "arma" then "🔫" else (entrada.emoji or "📦")
	UI.texto({ Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(18, 9), Text = emoji, Parent = f })
	local nome = entrada.nome
	if r and entrada.tipo ~= "sujo" then
		nome ..= "  ·  " .. r.nome
	end
	UI.texto({
		Size = UDim2.new(1, -170, 0, 20), Position = UDim2.fromOffset(60, 7), Text = nome, TextScaled = false, TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = cor, Parent = f,
	})
	local detalhe = if entrada.tipo == "sujo" then UI.dinheiro(entrada.qtd)
		elseif entrada.tipo == "arma" then "Arma"
		else ("x%d"):format(entrada.qtd or 1)
	UI.texto({
		Size = UDim2.new(1, -170, 0, 16), Position = UDim2.fromOffset(60, 28), Text = detalhe, TextScaled = false, TextSize = 13,
		Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cinza, Parent = f,
	})
	local b = UI.botao({
		Size = UDim2.fromOffset(92, 36), Position = UDim2.new(1, -100, 0.5, -18), Text = "PEGAR", BackgroundColor3 = C.verde,
		TextScaled = false, TextSize = 15, Parent = f,
	})
	b.Activated:Connect(function()
		pedir("pegar", entrada.tipo, entrada.id)
	end)
end

function desenhar(entradas)
	for _, filho in lista:GetChildren() do
		if filho:IsA("Frame") then
			filho:Destroy()
		end
	end
	for i, e in entradas do
		linha(e, i)
	end
	tituloTexto.Text = ("MOCHILA NO CHÃO · %d"):format(#entradas)
end

local function abrir(mochila: Model)
	if mochilaAberta == mochila and janela.Visible then
		return
	end
	local ok, resposta = remote:InvokeServer("ver", mochila)
	if not ok or typeof(resposta) ~= "table" then
		return
	end
	mochilaAberta = mochila
	subtituloTexto.Text = SUBTITULO
	desenhar(resposta)
	janela.Visible = true
	UI.janelaAberta("SaqueChao", true)
end

function SaqueChaoUI.iniciar(gui: ScreenGui)
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SaqueChao")
	janela, conteudo, fecharBotao, tituloTexto, subtituloTexto = UI.janela({
		nome = "SaqueChao", titulo = "MOCHILA NO CHÃO", subtitulo = SUBTITULO, icone = "mochila",
		cor = Color3.fromRGB(150, 95, 45), tamanho = Vector2.new(440, 470), Parent = gui, ZIndex = 20,
	})
	lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = conteudo,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	tudoBotao = UI.botao({
		Size = UDim2.new(1, 0, 0, 46), Position = UDim2.new(0, 0, 1, -48), Text = "🎒  PEGAR TUDO", BackgroundColor3 = C.laranja,
		Font = Enum.Font.GothamBlack, TextScaled = false, TextSize = 18, Parent = conteudo,
	})
	tudoBotao.Activated:Connect(function()
		pedir("tudo")
	end)
	fecharBotao.Activated:Connect(fechar)

	-- TOQUE no E = abrir; SEGURAR até o fim = pegar tudo (o servidor faz no Triggered)
	local inicio, disparou = {}, {}
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		if mochilaDoPrompt(prompt) then
			inicio[prompt] = os.clock()
			disparou[prompt] = false
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if mochilaDoPrompt(prompt) then
			disparou[prompt] = true
			if mochilaAberta == mochilaDoPrompt(prompt) then
				task.delay(0.3, function() -- pegou tudo: a janela some com a mochila ou mostra o que sobrou
					if mochilaAberta and mochilaAberta.Parent then
						pedir("ver")
					end
				end)
			end
		end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		local m = mochilaDoPrompt(prompt)
		local t0 = inicio[prompt]
		inicio[prompt] = nil
		if m and t0 and not disparou[prompt] and os.clock() - t0 < prompt.HoldDuration then
			abrir(m)
		end
		disparou[prompt] = nil
	end)

	-- fecha se a mochila sumiu, se morreu ou se se afastou
	RunService.Heartbeat:Connect(function()
		if not mochilaAberta then
			return
		end
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not mochilaAberta.Parent or not raiz
			or (raiz.Position - mochilaAberta:GetPivot().Position).Magnitude > Config.Saque.distanciaMexer + 2 then
			fechar()
		end
	end)
end

return SaqueChaoUI
