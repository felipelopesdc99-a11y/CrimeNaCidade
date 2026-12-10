--[[
	BOTÕES DE INTERAÇÃO (o "E" / "F" que aparece perto de balcões, cofre, vitrines, bombas, pesca...)
	Troca o visual padrão da Roblox (ProximityPrompt) por um cartão no tema do jogo, em TODOS os lugares:
	- tecla numa "tampa" branca (E, F...; no controle mostra o botão; no celular vira um botão de tocar);
	- ação em negrito e o lugar embaixo; cor de destaque conforme a ação (verde = dinheiro/trabalho,
	  vermelho = crime, amarelo = dinheiro sujo, azul = loja/outros);
	- segurando a tecla, a tampa fica na cor da ação e a BARRA DE AÇÃO horizontal (BarraAcao.lua) carrega no meio da
	  tela com o nome e os segundos (Felipe 07/12/2026: "barra horizontal... em vez da barra vertical"); ao terminar, pisca.
	- Vários botões no mesmo lugar (ex.: esconderijo E guardar / F pegar) ficam empilhados.
	A lógica continua no servidor: aqui é só a aparência (Style = Custom).
	Cor própria: ponha o atributo "Cor" (Color3) no ProximityPrompt.
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local BarraAcao = require(script.Parent.BarraAcao)

local player = Players.LocalPlayer
local Prompts = {}
local C = UI.CORES

local LARG, ALT = 250, 62

-- cor de destaque pela ação
local function corDa(prompt: ProximityPrompt): Color3
	local propria = prompt:GetAttribute("Cor")
	if typeof(propria) == "Color3" then
		return propria
	end
	local t = string.lower(prompt.ActionText .. " " .. prompt.ObjectText)
	if t:find("quebrar") or t:find("roubar") or t:find("assalt") or t:find("cofre") or t:find("arrombar") then
		return C.vermelho
	elseif t:find("sujo") or t:find("lavar") or t:find("guardar") or t:find("pegar dinheiro") or t:find("receptador") then
		return C.amarelo
	elseif t:find("vender") or t:find("abastecer") or t:find("cozinhar") or t:find("servir") or t:find("pescar")
		or t:find("linha") or t:find("mangueira") or t:find("trabalh") then
		return C.verde
	elseif t:find("dirigir") or t:find("saque") then
		return C.roxo
	end
	return C.azul
end

-- texto da tecla conforme o aparelho
local function tecla(prompt: ProximityPrompt, tipo: Enum.ProximityPromptInputType): string
	if tipo == Enum.ProximityPromptInputType.Touch then
		return "👆"
	elseif tipo == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local nome = prompt.KeyboardKeyCode.Name
	return if #nome <= 2 then nome else nome:sub(1, 3)
end

local abertos = {} -- [adornee] = { prompt, ... } (para empilhar)

local function adorneDo(prompt: ProximityPrompt): Instance?
	local pai = prompt.Parent
	if pai and (pai:IsA("BasePart") or pai:IsA("Attachment")) then
		return pai
	elseif pai and pai:IsA("Model") then
		return pai.PrimaryPart or pai:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function mostrar(prompt: ProximityPrompt, tipo: Enum.ProximityPromptInputType)
	local adornee = adorneDo(prompt)
	if not adornee then
		return
	end
	local cor = corDa(prompt)
	local pilha = abertos[adornee] or {}
	abertos[adornee] = pilha
	table.insert(pilha, prompt)
	local indice = #pilha - 1

	local bb = UI.novo("BillboardGui", {
		Name = "BotaoInteracao", Size = UDim2.fromOffset(LARG, ALT), AlwaysOnTop = true, LightInfluence = 0,
		MaxDistance = prompt.MaxActivationDistance + 12, Adornee = adornee, ResetOnSpawn = false,
		SizeOffset = Vector2.new(0, indice * 1.15), StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0),
		Parent = player:WaitForChild("PlayerGui"),
	})
	-- o cartão é um botão: no celular toca-se nele; com mouse solto (ALT) também dá para clicar
	local cartao = UI.novo("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.12, Text = "",
		AutoButtonColor = false, Parent = bb,
	})
	UI.cantos(cartao, 14)
	local borda = UI.borda(cartao, cor, 0.25, 2)
	local escala = UI.novo("UIScale", { Scale = 0.6, Parent = cartao })

	-- tampa da tecla (fica na cor da ação enquanto segura; o tempo aparece na BarraAcao)
	local BRANCO_TAMPA = Color3.fromRGB(245, 246, 250)
	local tampa = UI.novo("Frame", {
		Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = BRANCO_TAMPA,
		ClipsDescendants = true, Parent = cartao,
	})
	UI.cantos(tampa, 11)
	local letra = UI.texto({
		Size = UDim2.fromScale(1, 1), Text = tecla(prompt, tipo), Font = Enum.Font.GothamBlack,
		TextColor3 = C.fundo, TextScaled = false, TextSize = 24, ZIndex = 2, Parent = tampa,
	})
	-- sombra da tampa (dá cara de tecla)
	local sombra = UI.novo("Frame", {
		Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(8, 11), BackgroundColor3 = Color3.fromRGB(120, 124, 140),
		ZIndex = 0, Parent = cartao,
	})
	UI.cantos(sombra, 11)

	local acao = UI.texto({
		Size = UDim2.new(1, -72, 0, 22), Position = UDim2.fromOffset(64, 9), Text = prompt.ActionText, TextScaled = false,
		TextSize = 18, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = cartao,
	})
	local objeto = UI.texto({
		Size = UDim2.new(1, -72, 0, 16), Position = UDim2.fromOffset(64, 33), Text = prompt.ObjectText, TextScaled = false,
		TextSize = 13, Font = Enum.Font.GothamMedium, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = cartao,
	})
	-- faixinha de cor embaixo
	local faixa = UI.novo("Frame", {
		Size = UDim2.new(1, -28, 0, 3), Position = UDim2.new(0, 14, 1, -4), BackgroundColor3 = cor, BorderSizePixel = 0, Parent = cartao,
	})
	UI.cantos(faixa, 2)

	TweenService:Create(escala, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local conexoes = {}
	local function ligar(sinal, f)
		table.insert(conexoes, sinal:Connect(f))
	end
	-- textos podem mudar enquanto está aberto (ex.: o NPC muda o ObjectText)
	ligar(prompt:GetPropertyChangedSignal("ActionText"), function()
		acao.Text = prompt.ActionText
	end)
	ligar(prompt:GetPropertyChangedSignal("ObjectText"), function()
		objeto.Text = prompt.ObjectText
	end)

	-- segurar: barra horizontal com o tempo do HoldDuration (BarraAcao) e a tampa na cor da ação
	ligar(prompt.PromptButtonHoldBegan, function()
		tampa.BackgroundColor3 = cor
		letra.TextColor3 = Color3.new(1, 1, 1)
		if prompt.HoldDuration > 0.05 then
			BarraAcao.comecar(prompt, prompt.ActionText, prompt.HoldDuration, cor)
		end
	end)
	ligar(prompt.PromptButtonHoldEnded, function()
		tampa.BackgroundColor3 = BRANCO_TAMPA
		letra.TextColor3 = C.fundo
		BarraAcao.parar(prompt, false) -- (se já terminou, o Triggered chegou antes e isto não faz nada)
	end)
	ligar(prompt.Triggered, function()
		BarraAcao.parar(prompt, true)
		borda.Transparency = 0
		TweenService:Create(escala, TweenInfo.new(0.08), { Scale = 1.08 }):Play()
		task.delay(0.1, function()
			TweenService:Create(escala, TweenInfo.new(0.15), { Scale = 1 }):Play()
			borda.Transparency = 0.25
		end)
	end)

	-- toque / clique no cartão
	-- IMPORTANTE: sem Active = true o BillboardGui NÃO recebe toque (no celular nenhum botão E funcionava)
	if tipo == Enum.ProximityPromptInputType.Touch or prompt.ClickablePrompt then
		bb.Active = true
		ligar(cartao.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldBegin()
			end
		end)
		ligar(cartao.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldEnd()
			end
		end)
	end

	-- some quando o Roblox esconder o botão
	local fechou = false
	local function fechar()
		if fechou then
			return
		end
		fechou = true
		for _, c in conexoes do
			c:Disconnect()
		end
		local i = table.find(pilha, prompt)
		if i then
			table.remove(pilha, i)
		end
		if #pilha == 0 then
			abertos[adornee] = nil
		end
		local t = TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 0.6 })
		t:Play()
		t.Completed:Connect(function()
			bb:Destroy()
		end)
	end
	ligar(prompt.PromptHidden, function()
		BarraAcao.parar(prompt, false)
		fechar()
	end)
	ligar(prompt.AncestryChanged, function()
		if not prompt:IsDescendantOf(workspace) then
			fechar()
		end
	end)
end

function Prompts.iniciar()
	-- todos os botões (os que já existem e os que forem criados) passam a usar o visual do jogo
	local function personalizar(obj: Instance)
		if obj:IsA("ProximityPrompt") then
			obj.Style = Enum.ProximityPromptStyle.Custom
		end
	end
	for _, d in workspace:GetDescendants() do
		personalizar(d)
	end
	workspace.DescendantAdded:Connect(personalizar)
	ProximityPromptService.PromptShown:Connect(function(prompt, tipo)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			mostrar(prompt, tipo)
		end
	end)
end

return Prompts
