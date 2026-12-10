--[[
	BOTÕES DE INTERAÇÃO (o "E" / "F" que aparece perto de balcões, cofre, vitrines, bombas, pesca...)
	Troca o visual padrão da Roblox (ProximityPrompt) por um cartão no tema do jogo, em TODOS os lugares:
	- tecla numa "tampa" branca (E, F...; no controle mostra o botão; no celular vira um botão de tocar);
	- ação em negrito e o lugar embaixo; cor de destaque conforme a ação (verde = dinheiro/trabalho,
	  vermelho = crime, amarelo = dinheiro sujo, azul = loja/outros);
	- segurando a tecla, a tampa fica na cor da ação e a BARRA DE AÇÃO horizontal (BarraAcao.lua) carrega no meio da
	  tela com o nome e os segundos (Felipe 07/12/2026: "barra horizontal... em vez da barra vertical"); ao terminar, pisca.
	- Vários botões no mesmo lugar (ex.: esconderijo E guardar / F pegar) ficam empilhados.
	- O cartão é desenhado numa tela (ScreenGui "BotoesInteracao"), no ponto da peça, mas preso dentro da margem
	  MARGEM: nunca sai da tela (09/12/2026; antes era um BillboardGui preso no ar e sumia acima da cabeça).
	A lógica continua no servidor: aqui é só a aparência (Style = Custom).
	Cor própria: ponha o atributo "Cor" (Color3) no ProximityPrompt.
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local UI = require(script.Parent.UI)
local BarraAcao = require(script.Parent.BarraAcao)

local player = Players.LocalPlayer
local Prompts = {}
local C = UI.CORES

local LARG, ALT = 250, 62
-- onde o cartão pode ficar: lado = px da borda; cima/baixo = fração da altura da tela (fora do HUD de cima e da barra de armas)
local MARGEM = { lado = 12, cima = 0.36, baixo = 0.8 } -- (cima 0.36: abaixo do painel de dinheiro)

local tela: ScreenGui -- criada no iniciar

-- um toque no E completa sozinho os botões de segurar (ver "UM TOQUE BASTA" no mostrar)
local AUTOMATICO = true
local automatico: { [ProximityPrompt]: boolean } = {}

-- BOTÕES DE TRABALHO SEMPRE NA VISÃO (Felipe 09/12/2026): o Roblox esconde (e não deixa acionar) um botão cujo
-- ponto saiu da tela. Para os botões de trabalho (atributo "Trabalho", ponto "PontoBotao" do Trabalhos.lua), quando o
-- jogador está no alcance mas o ponto saiu da tela, o ponto vai — SÓ NESTE CLIENTE — para a frente do boneco; o
-- cartão continua desenhado na direção do lugar de verdade, na borda da tela. O servidor confere a distância pela
-- posição real (que não muda), então isso não dá alcance a mais.
local seguir: { [Attachment]: { real: Vector3, prompt: ProximityPrompt } } = {}

local function posicaoReal(adornee: Instance): Vector3
	local s = seguir[adornee :: any]
	if s and adornee.Parent and adornee.Parent:IsA("BasePart") then
		return (adornee.Parent :: BasePart).CFrame * s.real
	elseif adornee:IsA("Attachment") then
		return adornee.WorldPosition
	end
	return (adornee :: BasePart).Position
end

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

	-- o cartão fica numa tela própria (não preso no ar): vai para onde a peça aparece na tela, mas NUNCA sai
	-- dela — se a peça está acima da cabeça, atrás ou na borda, o cartão encosta na borda (Felipe 09/12/2026:
	-- "esses botões precisam ficar na visão periférica do jogador sempre").
	-- No celular (ou ClickablePrompt) é um botão de tocar; senão é só um quadro (não rouba o clique do tiro).
	local interativo = tipo == Enum.ProximityPromptInputType.Touch or prompt.ClickablePrompt
	local cartao = UI.novo(if interativo then "TextButton" else "Frame", {
		Name = "BotaoInteracao", Size = UDim2.fromOffset(LARG, ALT), AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.fundo, BackgroundTransparency = 0.12, Position = UDim2.fromOffset(-1000, -1000),
		Parent = tela,
	})
	if cartao:IsA("TextButton") then
		cartao.Text = ""
		cartao.AutoButtonColor = false
	end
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
	-- UM TOQUE BASTA (Felipe 09/12/2026: "clicar uma vez e ir sozinho o comando, sem precisar segurar"):
	-- soltou o E (ou o dedo) antes de terminar → o botão continua sendo segurado sozinho até o fim.
	-- Para se afastando (o botão some). Fica de fora o botão com o atributo "SemAutomatico" (mochila no chão:
	-- lá o toque abre a janela e segurar pega tudo).
	local disparou = false
	local fechou = false
	ligar(prompt.PromptButtonHoldEnded, function()
		tampa.BackgroundColor3 = BRANCO_TAMPA
		letra.TextColor3 = C.fundo
		BarraAcao.parar(prompt, false) -- (se já terminou, o Triggered chegou antes e isto não faz nada)
		if disparou then
			disparou = false
			return
		end
		if AUTOMATICO and prompt.HoldDuration > 0.05 and not prompt:GetAttribute("SemAutomatico") then
			task.defer(function()
				if not fechou and prompt.Enabled and prompt:IsDescendantOf(workspace) then
					automatico[prompt] = true
					prompt:InputHoldBegin()
				end
			end)
		end
	end)
	ligar(prompt.Triggered, function()
		disparou = true
		if automatico[prompt] then -- terminou sozinho: solta o "dedo" que o script estava segurando
			automatico[prompt] = nil
			task.defer(function()
				prompt:InputHoldEnd()
			end)
		end
		BarraAcao.parar(prompt, true)
		borda.Transparency = 0
		TweenService:Create(escala, TweenInfo.new(0.08), { Scale = 1.08 }):Play()
		task.delay(0.1, function()
			TweenService:Create(escala, TweenInfo.new(0.15), { Scale = 1 }):Play()
			borda.Transparency = 0.25
		end)
	end)

	-- posição a cada quadro: o ponto da peça na tela, preso dentro de uma margem
	ligar(RunService.RenderStepped, function()
		local camera = workspace.CurrentCamera
		if not camera or not adornee.Parent then
			return
		end
		local ponto = posicaoReal(adornee) + Vector3.new(0, 1.5, 0)
		local vp = camera.ViewportSize
		local v = camera:WorldToViewportPoint(ponto)
		local x, y = v.X, v.Y
		if v.Z <= 0 then -- atrás da câmera: na borda do lado em que está
			local rel = camera.CFrame:PointToObjectSpace(ponto)
			x, y = if rel.X >= 0 then vp.X else 0, vp.Y * 0.6
		end
		local i = table.find(pilha, prompt) or 1
		x = math.clamp(x, LARG / 2 + MARGEM.lado, vp.X - LARG / 2 - MARGEM.lado)
		y = math.clamp(y, vp.Y * MARGEM.cima + ALT, vp.Y * MARGEM.baixo)
		cartao.Position = UDim2.fromOffset(x, y - (i - 1) * (ALT + 6))
	end)

	-- toque / clique no cartão
	if interativo then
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
	local function fechar()
		if fechou then
			return
		end
		fechou = true
		if automatico[prompt] then -- afastou-se no meio: para de segurar
			automatico[prompt] = nil
			prompt:InputHoldEnd()
		end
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
			cartao:Destroy()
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
	tela = UI.novo("ScreenGui", {
		Name = "BotoesInteracao", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	-- todos os botões (os que já existem e os que forem criados) passam a usar o visual do jogo
	local function personalizar(obj: Instance)
		if obj:IsA("ProximityPrompt") then
			obj.Style = Enum.ProximityPromptStyle.Custom
		end
	end
	-- botões de trabalho que seguem a visão (ver "seguir" lá em cima)
	local function registrarSeguir(obj: Instance)
		if obj:IsA("ProximityPrompt") and obj:GetAttribute("Trabalho") then
			local ponto = obj.Parent
			if ponto and ponto:IsA("Attachment") and ponto.Name == "PontoBotao" and not seguir[ponto] then
				seguir[ponto] = { real = ponto.Position, prompt = obj }
			end
		end
	end
	for _, d in workspace:GetDescendants() do
		personalizar(d)
		registrarSeguir(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		personalizar(d)
		registrarSeguir(d)
	end)
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local personagem = player.Character
		local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		for ponto, s in seguir do
			if not ponto.Parent then
				seguir[ponto] = nil
				continue
			end
			local real = posicaoReal(ponto)
			local trazer = false
			if raiz and camera and s.prompt.Enabled and (raiz.Position - real).Magnitude <= s.prompt.MaxActivationDistance then
				local v = camera:WorldToViewportPoint(real)
				local vp = camera.ViewportSize
				trazer = v.Z <= 0 or v.X < 20 or v.X > vp.X - 20 or v.Y < 20 or v.Y > vp.Y - 20
			end
			if trazer then
				-- no meio da visão, na profundidade do boneco (1ª pessoa: 2 studs à frente; 3ª: perto do boneco);
				-- se ficar longe demais do boneco (câmera muito afastada), em cima dele
				local cam = camera.CFrame
				local q = cam.Position + cam.LookVector * math.max(2, (raiz.Position - cam.Position).Magnitude)
				if (q - raiz.Position).Magnitude > s.prompt.MaxActivationDistance - 1.5 then
					q = raiz.Position + Vector3.new(0, 1, 0)
				end
				ponto.WorldPosition = q
			elseif ponto.Position ~= s.real then
				ponto.Position = s.real
			end
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt, tipo)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			mostrar(prompt, tipo)
		end
	end)
end

return Prompts
