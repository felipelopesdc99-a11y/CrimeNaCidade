--[[
	🎓 TUTORIAL GUIADO — o cartão na tela (Config.Tutorial; servidor: Sistemas/Tutorial.lua).
	Lê TutorialPasso / TutorialProgresso do jogador. Mostra "TUTORIAL 3/12", o título, a explicação (PC ou celular),
	o progresso (1/2, ou a distância até o lugar) e os botões. Passo "chegar" liga o GPS sozinho.
	Passos "cliente" são conferidos aqui: correr, abrir o celular, pegar a arma, abrir o app Missões.
	PC: cartão à esquerda, no meio da altura. Celular: no alto, no meio (a esquerda de baixo é do direcional).
	MEIO OBRIGATÓRIO (07/12/2026): passos "info" viram uma TELA no meio (ScreenGui "TutorialTela") com o boneco
	parado (raiz ancorada só no cliente) e o botão enchendo enquanto ele lê; na 1ª vez (atributo
	EmTutorial) não há "Pular tutorial" e o "Pular este passo" só aparece em TutorialPularEm (hora do servidor).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local Mapa = require(script.Parent.Mapa)

local player = Players.LocalPlayer
local C = UI.CORES
local T = Config.Tutorial
local Tutorial = {}

local LARG = 310
local LARG_COMPACTO = 240 -- celular / tela baixa (em "pixels do cartão": a tela própria dele tem UIScale)

-- passo "info" na tela do meio (boneco parado) só com Config.Tutorial.telaCheia; senão é o cartão com botão
local function telaCheia(passo): boolean
	return passo.tipo == "info" and T.telaCheia == true
end

local function textoDoPasso(passo)
	if UI.toque() and passo.textoToque then
		return passo.textoToque
	end
	return passo.texto
end

local function lugarPorId(id: string)
	for _, l in Config.Mapa.lugares do
		if l.id == id then
			return l
		end
	end
	return nil
end

function Tutorial.iniciar(gui: ScreenGui)
	local remoto = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Tutorial")

	-- CELULAR (09/12/2026): o cartão ficava dentro do HUD encolhido (escala 0,5 = letra de ~7 px, ilegível) e o texto
	-- era CORTADO (AutomaticSize com quebra de linha não cresce debaixo de UIScale). Agora, na tela compacta, ele tem
	-- uma tela própria com escala maior (escalaCartao) e a altura do texto é calculada (ajustarTexto).
	local compacto = UI.compacto()
	local telaCartao: ScreenGui? = nil
	local escalaCartao: UIScale? = nil
	if compacto then
		telaCartao = UI.novo("ScreenGui", {
			Name = "TutorialCartao", ResetOnSpawn = false, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = player:WaitForChild("PlayerGui"),
		})
		escalaCartao = UI.novo("UIScale", { Parent = telaCartao })
		-- mesma origem do HUD (as posições do painel de dinheiro e da pílula são lidas dele)
		telaCartao.IgnoreGuiInset = gui.IgnoreGuiInset
		telaCartao.ScreenInsets = gui.ScreenInsets
	end
	local cartao = UI.painel({
		Name = "Tutorial", Size = UDim2.fromOffset(LARG, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.fundo, BackgroundTransparency = 0.06, Visible = false, ZIndex = 5, Parent = telaCartao or gui,
	})
	UI.borda(cartao, C.amarelo, 0.25, 2)
	UI.novo("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12),
		Parent = cartao,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cartao })

	-- cabeçalho: TUTORIAL 3/12 ........ Pular tutorial
	local topo = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Parent = cartao })
	local lblNumero = UI.texto({
		Size = UDim2.new(0.6, 0, 1, 0), TextScaled = false, TextSize = 13, Font = Enum.Font.GothamBlack,
		TextColor3 = C.amarelo, TextXAlignment = Enum.TextXAlignment.Left, Text = "🎓 TUTORIAL", Parent = topo,
	})
	local btnPular = UI.novo("TextButton", {
		Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.fromScale(0.6, 0), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Right,
		Text = "Pular tutorial", Parent = topo,
	})
	local barraFundo = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = C.linha, BorderSizePixel = 0, LayoutOrder = 2, Parent = cartao,
	})
	UI.cantos(barraFundo, 2)
	local barraPassos = UI.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.amarelo, BorderSizePixel = 0, Parent = barraFundo })
	UI.cantos(barraPassos, 2)

	local lblTitulo = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), TextScaled = false, TextSize = 18, Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = cartao,
	})
	local lblTexto = UI.texto({
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamMedium, TextWrapped = true, TextColor3 = Color3.fromRGB(220, 224, 238),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 4, Parent = cartao,
	})
	-- altura do texto calculada (vale para qualquer idioma: o Idioma.lua troca o Text e isto roda de novo)
	lblTexto.AutomaticSize = Enum.AutomaticSize.None
	local TextService = game:GetService("TextService")
	local function ajustarTexto()
		local largura = (if compacto then LARG_COMPACTO else LARG) - 24
		local ok, tam = pcall(function()
			return TextService:GetTextSize(lblTexto.Text, lblTexto.TextSize, lblTexto.Font, Vector2.new(largura, 10000))
		end)
		local altura = if ok then tam.Y else 60
		lblTexto.Size = UDim2.new(1, 0, 0, altura + 4)
	end
	lblTexto:GetPropertyChangedSignal("Text"):Connect(ajustarTexto)
	local lblProgresso = UI.texto({
		Size = UDim2.new(1, 0, 0, 20), TextScaled = false, TextSize = 15, Font = Enum.Font.GothamBold,
		TextColor3 = C.verde, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 5, Parent = cartao,
	})
	local linhaBotoes = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 6, Parent = cartao })
	local btnOk = UI.botao({
		Size = UDim2.new(0.55, 0, 1, 0), BackgroundColor3 = C.verde, TextScaled = false, TextSize = 16, Text = "OK", Parent = linhaBotoes,
	})
	local btnPularPasso = UI.novo("TextButton", {
		Size = UDim2.new(0.42, 0, 1, 0), Position = UDim2.fromScale(0.58, 0), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.cinza, Text = "Pular este passo ›", Parent = linhaBotoes,
	})
	if compacto then
		-- dedo: botão de ~44 px na tela (o cartão do celular tem escala ~0,8)
		linhaBotoes.Size = UDim2.new(1, 0, 0, 52)
		btnOk.TextSize = 18
		btnPularPasso.TextSize = 14
		topo.Size = UDim2.new(1, 0, 0, 28) -- "Pular tutorial" também precisa de espaço para o dedo
		btnPular.TextSize = 14
	end
	local confirmarPular = 0

	-- TELA DAS EXPLICAÇÕES (passos "info"): no meio da tela, fundo escuro, boneco parado ------------------
	local tela = UI.novo("ScreenGui", {
		Name = "TutorialTela", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	UI.novo("Frame", {
		Name = "Fundo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
		BorderSizePixel = 0, Active = true, Parent = tela,
	})
	local janela = UI.painel({
		Name = "Janela", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(540, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.fundo, BackgroundTransparency = 0.02, Parent = tela,
	})
	UI.borda(janela, C.amarelo, 0.15, 2)
	local escalaJanela = UI.novo("UIScale", { Parent = janela })
	UI.novo("UIPadding", {
		PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26), PaddingTop = UDim.new(0, 20), PaddingBottom = UDim.new(0, 22),
		Parent = janela,
	})
	UI.novo("UIListLayout", {
		Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = janela,
	})
	local tNumero = UI.texto({
		Size = UDim2.new(1, 0, 0, 16), TextScaled = false, TextSize = 13, Font = Enum.Font.GothamBlack,
		TextColor3 = C.amarelo, LayoutOrder = 1, Parent = janela,
	})
	local tIcone = UI.texto({ Size = UDim2.new(1, 0, 0, 56), TextScaled = false, TextSize = 50, LayoutOrder = 2, Parent = janela })
	local tTitulo = UI.texto({
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextScaled = false, TextSize = 28,
		TextWrapped = true, Font = Enum.Font.GothamBlack, LayoutOrder = 3, Parent = janela,
	})
	local tTexto = UI.texto({
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextScaled = false, TextSize = 19,
		Font = Enum.Font.GothamMedium, TextWrapped = true, TextColor3 = Color3.fromRGB(225, 229, 242), LineHeight = 1.12,
		LayoutOrder = 4, Parent = janela,
	})
	local tEspaco = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundTransparency = 1, LayoutOrder = 5, Parent = janela })
	local tBotao = UI.botao({
		Size = UDim2.fromOffset(240, 50), BackgroundColor3 = Color3.fromRGB(70, 74, 88), AutoButtonColor = false,
		TextScaled = false, TextSize = 20, Font = Enum.Font.GothamBlack, Text = "OK", LayoutOrder = 6, ClipsDescendants = true,
		Parent = janela,
	})
	-- linha embaixo do botão que enche enquanto ele lê
	local tEnche = UI.novo("Frame", {
		Size = UDim2.new(0, 0, 0, 5), Position = UDim2.new(0, 0, 1, -5), BackgroundColor3 = C.amarelo, BorderSizePixel = 0,
		ZIndex = 3, Parent = tBotao,
	})
	local _ = tEspaco
	local prontoEm = math.huge -- os.clock() em que o botão libera
	local enviado = false

	-- boneco parado enquanto lê: a raiz fica ANCORADA só neste cliente (ele é o dono da física do próprio boneco,
	-- então para em todo lugar; vale para teclado, celular e controle). Desligar o PlayerModule não segurava.
	local raizTravada: BasePart? = nil
	local function travarControles(sim: boolean)
		local char = player.Character
		local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if sim and raiz then
			if raizTravada ~= raiz then
				if raizTravada then
					raizTravada.Anchored = false
				end
				raiz.AssemblyLinearVelocity = Vector3.zero
				raiz.Anchored = true
				raizTravada = raiz
			end
		elseif not sim and raizTravada then
			raizTravada.Anchored = false
			raizTravada = nil
		end
	end

	local function ajustarJanela()
		local vp = workspace.CurrentCamera.ViewportSize
		escalaJanela.Scale = math.clamp(math.min(vp.X * 0.92 / 540, vp.Y * 0.9 / 420), 0.55, 1.15)
	end
	ajustarJanela()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarJanela)

	local telaPasso = nil -- passo cuja leitura está contando (esconder e mostrar de novo recomeça)
	local function mostrarTela(passo, n: number?)
		local ver = passo ~= nil
		local mudou = ver and n ~= telaPasso
		telaPasso = if ver then n else nil
		if ver and n then
			tNumero.Text = ("🎓 TUTORIAL  %d/%d"):format(n, #T.passos)
			tIcone.Text = passo.icone or "🎓"
			tTitulo.Text = passo.titulo
			tTexto.Text = textoDoPasso(passo)
			tBotao.Text = passo.botao or "OK"
			if mudou then
				enviado = false
				local letras = utf8.len(textoDoPasso(passo)) or 100
				-- quem refaz pelo Guia não espera
				local espera = if player:GetAttribute("EmTutorial")
					then math.clamp(letras / (T.letrasPorSegundo or 32), T.leituraMin or 2, T.leituraMax or 7)
					else 0.3
				prontoEm = os.clock() + espera
				tEnche.Size = UDim2.new(0, 0, 0, 5)
				TweenService:Create(tEnche, TweenInfo.new(espera, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 0, 5) }):Play()
				tBotao.BackgroundColor3 = Color3.fromRGB(70, 74, 88)
				escalaJanela.Scale *= 0.9
				TweenService:Create(escalaJanela, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Scale = escalaJanela.Scale / 0.9,
				}):Play()
			end
		end
		tela.Enabled = ver
		UI.janelaAberta("Tutorial", ver)
		travarControles(ver)
	end

	local function confirmarTela()
		if tela.Enabled and not enviado and os.clock() >= prontoEm then
			enviado = true
			remoto:FireServer("ok")
		end
	end
	tBotao.MouseButton1Click:Connect(confirmarTela)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
			confirmarTela()
		end
	end)

	local function posicionar()
		if compacto and escalaCartao then
			-- celular: ao lado do painel de dinheiro (embaixo dele fica o direcional; o meio da tela, livre).
			-- Tela própria com escala maior que a do HUD para a letra dar para ler.
			local vp = workspace.CurrentCamera.ViewportSize
			local esc = math.clamp(vp.Y / 420, 0.72, 1)
			escalaCartao.Scale = esc
			local status = gui:FindFirstChild("Status")
			local x = if status then status.AbsolutePosition.X + status.AbsoluteSize.X + 8 else 120
			cartao.AnchorPoint = Vector2.new(0, 0)
			-- logo abaixo da pílula do bairro (que fica no alto, no meio)
			local y = 16
			local pilula = gui:FindFirstChild("Bairro")
			if pilula and pilula:IsA("GuiObject") and pilula.Visible then
				y = math.max(y, pilula.AbsolutePosition.Y + pilula.AbsoluteSize.Y - gui.AbsolutePosition.Y + 6)
			end
			cartao.Position = UDim2.fromOffset(x / esc, y / esc)
			cartao.Size = UDim2.fromOffset(LARG_COMPACTO, 0)
		else
			cartao.Size = UDim2.fromOffset(LARG, 0)
			cartao.AnchorPoint = Vector2.new(0, 0.5)
			cartao.Position = UDim2.new(0, 12, 0.5, -20)
		end
	end
	posicionar()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(posicionar)
	task.spawn(function()
		local pilula = gui:WaitForChild("Bairro", 15)
		if pilula then
			pilula:GetPropertyChangedSignal("Visible"):Connect(posicionar)
			pilula:GetPropertyChangedSignal("AbsoluteSize"):Connect(posicionar)
		end
	end)
	task.spawn(function()
		local barras = gui:WaitForChild("Barras", 10)
		if barras then
			barras:GetPropertyChangedSignal("AbsolutePosition"):Connect(posicionar)
			barras:GetPropertyChangedSignal("AbsoluteSize"):Connect(posicionar)
			posicionar()
		end
	end)

	local passoAtual = 0
	local gpsMarcado = nil

	local function menuAberto(): boolean
		local tela = gui:FindFirstChild("TelaInicial", true)
		return tela ~= nil and tela:IsA("GuiObject") and tela.Visible
	end

	local function atualizarProgresso()
		local passo = T.passos[passoAtual]
		if not passo then
			return
		end
		if passo.tipo == "evento" then
			lblProgresso.Text = ("✔ %d / %d"):format(player:GetAttribute("TutorialProgresso") or 0, passo.meta)
			lblProgresso.Visible = true
		elseif passo.tipo == "chegar" then
			local l = lugarPorId(passo.lugar)
			local d = l and Mapa.distancia(l)
			lblProgresso.Text = if d then ("📍 %s · %d m"):format(l.nome, d) else "📍 Siga o GPS"
			lblProgresso.Visible = true
		else
			lblProgresso.Visible = false
		end
	end

	local function desenhar()
		local n = player:GetAttribute("TutorialPasso") or 0
		local passo = T.passos[n]
		-- GPS: liga no passo "chegar"; ao sair dele, desliga se ainda for o nosso
		if gpsMarcado and (not passo or passo.tipo ~= "chegar" or passo.lugar ~= gpsMarcado) then
			if Mapa.destino and Mapa.destino.id == gpsMarcado then
				Mapa.marcar(nil)
			end
			gpsMarcado = nil
		end
		local mudou = n ~= passoAtual
		passoAtual = n
		if not passo then
			cartao.Visible = false
			mostrarTela(nil)
			return
		end
		if telaCheia(passo) then
			cartao.Visible = false
			mostrarTela(if player.Character ~= nil and not menuAberto() then passo else nil, n)
			return
		end
		mostrarTela(nil)
		if passo.tipo == "chegar" and gpsMarcado ~= passo.lugar then
			local l = lugarPorId(passo.lugar)
			if l and not (Mapa.destino and Mapa.destino.id == l.id) then
				Mapa.marcar(l)
			end
			gpsMarcado = passo.lugar
		end
		lblNumero.Text = ("🎓 TUTORIAL  %d/%d"):format(n, #T.passos)
		barraPassos.Size = UDim2.fromScale((n - 1) / #T.passos, 1)
		lblTitulo.Text = passo.titulo
		lblTexto.Text = textoDoPasso(passo)
		btnOk.Visible = passo.tipo == "info"
		btnOk.Text = passo.botao or "OK"
		btnPular.Visible = T.podePular or not player:GetAttribute("EmTutorial")
		btnPularPasso.Visible = passo.tipo ~= "info" and workspace:GetServerTimeNow() >= (player:GetAttribute("TutorialPularEm") or 0)
		btnPularPasso.Text = "Pular este passo ›"
		btnPularPasso.Position = if passo.tipo == "info" then UDim2.fromScale(0.58, 0) else UDim2.fromScale(0, 0)
		confirmarPular = 0
		atualizarProgresso()
		cartao.Visible = player.Character ~= nil and not menuAberto()
		if mudou and cartao.Visible then
			local escala = cartao:FindFirstChild("Entrada") or UI.novo("UIScale", { Name = "Entrada", Parent = cartao })
			escala.Scale = 0.85
			TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end

	btnOk.MouseButton1Click:Connect(function()
		remoto:FireServer("ok")
	end)
	btnPularPasso.MouseButton1Click:Connect(function()
		remoto:FireServer("pularPasso")
	end)
	btnPular.MouseButton1Click:Connect(function()
		if os.clock() - confirmarPular < 4 then
			remoto:FireServer("pular")
			confirmarPular = 0
			btnPular.Text = "Pular tutorial"
		else
			confirmarPular = os.clock()
			btnPular.Text = "Certeza? Toque de novo"
			task.delay(4, function()
				btnPular.Text = "Pular tutorial"
			end)
		end
	end)

	player:GetAttributeChangedSignal("TutorialPasso"):Connect(desenhar)
	player:GetAttributeChangedSignal("TutorialProgresso"):Connect(atualizarProgresso)
	player:GetAttributeChangedSignal("EmTutorial"):Connect(desenhar)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		desenhar()
	end)

	-- SETA NO CELULAR (08/12/2026, Felipe: "TUTORIAL no celular também para entenderem o jogo"): na tela de toque um
	-- anel amarelo piscando + 👇 em cima do botão que o passo pede (🏃, ícone do celular, Glock na barra, ATIRAR, app
	-- Missões). Fica numa tela própria por cima de tudo e acompanha o botão a cada quadro.
	local pg = player:WaitForChild("PlayerGui")
	local telaSeta = UI.novo("ScreenGui", { Name = "SetaTutorial", ResetOnSpawn = false, DisplayOrder = 60, Enabled = false, Parent = pg })
	local anel = UI.novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = telaSeta })
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = anel })
	local anelBorda = UI.novo("UIStroke", { Color = Color3.fromRGB(255, 215, 40), Thickness = 4, Parent = anel })
	local dedo = UI.texto({
		Size = UDim2.fromOffset(54, 54), AnchorPoint = Vector2.new(0.5, 1), Text = "👇", TextScaled = false, TextSize = 44,
		Font = Enum.Font.GothamBlack, Parent = telaSeta,
	})
	local function achar(nome: string): GuiObject?
		local o = pg:FindFirstChild(nome, true)
		return if o and o:IsA("GuiObject") then o else nil
	end
	local function visivel(o: GuiObject?): boolean
		if not o or o.AbsoluteSize.X < 4 then
			return false
		end
		local a: Instance? = o
		while a and a ~= pg do
			if a:IsA("GuiObject") and not a.Visible then
				return false
			elseif a:IsA("LayerCollector") and not a.Enabled then
				return false
			end
			a = a.Parent
		end
		return true
	end
	local function alvoDaSeta(): GuiObject?
		local passo = T.passos[passoAtual]
		if not passo or not UI.toque() or not cartao.Visible then
			return nil
		end
		local celularAberto = player:GetAttribute("CelularAberto") == true
		local temArma = player.Character ~= nil and player.Character:FindFirstChildOfClass("Tool") ~= nil
		local alvo = nil
		if passo.id == "andar" then
			alvo = achar("Correr")
		elseif passo.id == "celular" then
			alvo = achar("IconeCelular")
		elseif passo.id == "equipar" then
			alvo = achar("Slot_Pistola")
		elseif passo.id == "treino" then
			alvo = if temArma then achar("Acao") else achar("Slot_Pistola")
		elseif passo.id == "missoes" then
			alvo = if celularAberto then achar("App_Missoes") else achar("IconeCelular")
		end
		return if visivel(alvo) then alvo else nil
	end
	game:GetService("RunService").RenderStepped:Connect(function()
		local alvo = alvoDaSeta()
		if not alvo then
			telaSeta.Enabled = false
			return
		end
		local guiAlvo = alvo:FindFirstAncestorWhichIsA("LayerCollector") :: ScreenGui
		if guiAlvo and guiAlvo:IsA("ScreenGui") then
			telaSeta.IgnoreGuiInset = guiAlvo.IgnoreGuiInset
			pcall(function()
				telaSeta.ScreenInsets = guiAlvo.ScreenInsets
			end)
		end
		local centro = alvo.AbsolutePosition + alvo.AbsoluteSize / 2
		local tam = math.max(alvo.AbsoluteSize.X, alvo.AbsoluteSize.Y) + 16
		local pulso = (math.sin(os.clock() * 6) + 1) / 2
		anel.Size = UDim2.fromOffset(tam + pulso * 10, tam + pulso * 10)
		anel.Position = UDim2.fromOffset(centro.X, centro.Y)
		anelBorda.Transparency = 0.1 + pulso * 0.4
		dedo.Position = UDim2.fromOffset(centro.X, centro.Y - tam / 2 - 2 - pulso * 10)
		telaSeta.Enabled = true
	end)

	-- passos "cliente": quem confere é o jogo do próprio jogador
	local correndoPor = 0
	local avisado = {}
	local function cumprir(id: string)
		if not avisado[id] or os.clock() - avisado[id] > 2 then
			avisado[id] = os.clock()
			remoto:FireServer("cliente", id)
		end
	end
	local antes = os.clock()
	while true do
		task.wait(0.2)
		local dt = os.clock() - antes
		antes = os.clock()
		local passo = T.passos[passoAtual]
		-- o menu inicial fecha / a câmera muda: mostra ou esconde o cartão
		local deveVer = passo ~= nil and player.Character ~= nil and not menuAberto()
		local info = passo ~= nil and telaCheia(passo)
		if cartao.Visible ~= (deveVer and not info) then
			cartao.Visible = deveVer and not info
		end
		if tela.Enabled ~= (deveVer and info) then
			mostrarTela(if deveVer and info then passo else nil, passoAtual)
		end
		if tela.Enabled and os.clock() >= prontoEm then
			tBotao.BackgroundColor3 = C.verde
			tBotao.AutoButtonColor = true
		elseif tela.Enabled then
			tBotao.AutoButtonColor = false
		end
		if passo and passo.tipo ~= "info" and not btnPularPasso.Visible
			and workspace:GetServerTimeNow() >= (player:GetAttribute("TutorialPularEm") or 0) then
			btnPularPasso.Visible = true
		end
		if passo and deveVer then
			if passo.tipo == "chegar" then
				atualizarProgresso()
			elseif passo.tipo == "cliente" then
				local char = player.Character
				local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if passo.id == "andar" and raiz then
					local v = raiz.AssemblyLinearVelocity
					if Vector3.new(v.X, 0, v.Z).Magnitude > 22 then
						correndoPor += dt
					end
					if correndoPor >= 1.2 then
						cumprir("andar")
					end
				elseif passo.id == "celular" then
					if player:GetAttribute("CelularAberto") then
						cumprir("celular")
					end
				elseif passo.id == "equipar" then
					if char and char:FindFirstChildOfClass("Tool") then
						cumprir("equipar")
					end
				elseif passo.id == "missoes" then
					if player:GetAttribute("CelularAberto") and player:GetAttribute("CelularApp") == "Missoes" then
						cumprir("missoes")
					end
				end
			end
		end
	end
end

return Tutorial
