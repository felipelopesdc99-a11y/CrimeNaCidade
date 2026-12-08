--[[
	JANELA DA MOCHILA NO CHÃO (Felipe, 04/12/2026: "clicar uma vez E e poder abrir a mochila e pegar só o que
	quiser clicando, ou segurando E pega tudo").
	- TOQUE no E (soltar antes de a barra encher) abre esta janela: a mesma GRADE de quadradinhos da mochila do
	  celular (Cliente/GradeItens); clicar num quadrado pega aquilo (pilha de sujo = só aquela pilha).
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
local GradeItens = require(script.Parent.GradeItens)

local player = Players.LocalPlayer
local C = UI.CORES

local SaqueChaoUI = {}

local remote: RemoteFunction
local janela, conteudo, fecharBotao, tituloTexto, subtituloTexto
local lista: ScrollingFrame
local nomeTexto: TextLabel
local tudoBotao: TextButton
local mochilaAberta: Model? = nil
local ocupado = false
local SUBTITULO = "Clique para pegar · segure E = pegar tudo"
local DICA = "Passe o mouse num quadrado para ver o que é"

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

local avisoAtual = nil
local function aviso(texto: string, cor: Color3?)
	avisoAtual = texto -- o texto na tela pode estar traduzido: compara com este
	subtituloTexto.Text = texto
	subtituloTexto.TextColor3 = cor or Color3.fromRGB(225, 230, 245)
	task.delay(2.5, function()
		if avisoAtual == texto then
			avisoAtual = nil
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
	if typeof(resposta) ~= "table" then
		fechar() -- esvaziou (a mochila some)
		return
	end
	desenhar(resposta)
end

local function textoSlot(slot): string
	local r = slot.raridade and Config.Raridades[slot.raridade]
	local t = slot.nome
	if slot.tipo == "sujo" then
		t ..= " · " .. UI.dinheiro(slot.valor)
	elseif slot.qtd and slot.qtd > 1 then
		t ..= (" x%d"):format(slot.qtd)
	end
	if r and slot.tipo ~= "sujo" then
		t ..= " · " .. r.nome
	end
	return t
end

-- conteudo = { sujo, itens, armas, raridades } (o mesmo formato do inventário)
function desenhar(conteudo)
	for _, filho in lista:GetChildren() do
		if filho:IsA("GuiObject") then
			filho:Destroy()
		end
	end
	local slots = GradeItens.slotsDoInventario(conteudo, conteudo.sujo)
	local porChave = {}
	for _, s in slots do
		porChave[s.chave] = s
	end
	local grade = GradeItens.criar(lista, slots, {
		colunas = 6, minimo = 12,
		aoTocar = function(slot)
			if slot.tipo == "sujo" then
				pedir("pegar", "sujo", tostring(slot.valor))
			else
				pedir("pegar", slot.tipo, slot.id)
			end
		end,
	})
	for _, q in grade:GetChildren() do
		local s = porChave[q.Name]
		if s and q:IsA("GuiButton") then
			-- arma no chão não é do jogador (sem foto 3D): o nome vai escrito no quadrado
			if s.tipo == "arma" then
				UI.texto({
					Size = UDim2.new(1, -4, 0, 13), Position = UDim2.fromOffset(2, 2), Text = s.nome, TextScaled = false,
					TextSize = 10, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, ZIndex = 3,
					TextColor3 = GradeItens.corRaridade(s.raridade) or C.texto, Parent = q,
				})
			end
			q.MouseEnter:Connect(function()
				nomeTexto.Text = textoSlot(s)
				nomeTexto.TextColor3 = (s.tipo ~= "sujo" and GradeItens.corRaridade(s.raridade)) or C.texto
			end)
			q.MouseLeave:Connect(function()
				nomeTexto.Text = DICA
				nomeTexto.TextColor3 = C.cinza
			end)
		end
	end
	nomeTexto.Text = DICA
	nomeTexto.TextColor3 = C.cinza
	tituloTexto.Text = ("MOCHILA NO CHÃO · %d"):format(#slots)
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
		cor = Color3.fromRGB(150, 95, 45), tamanho = Vector2.new(440, 400), Parent = gui, ZIndex = 20,
	})
	lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -88), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = conteudo,
	})
	UI.novo("UIPadding", { PaddingTop = UDim.new(0, 4), Parent = lista })
	-- nome do quadrado embaixo do mouse
	nomeTexto = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -80), Text = DICA, TextScaled = false, TextSize = 15,
		TextColor3 = C.cinza, Parent = conteudo,
	})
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
