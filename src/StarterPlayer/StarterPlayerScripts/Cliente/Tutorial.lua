--[[
	🎓 TUTORIAL GUIADO — o cartão na tela (Config.Tutorial; servidor: Sistemas/Tutorial.lua).
	Lê TutorialPasso / TutorialProgresso do jogador. Mostra "TUTORIAL 3/12", o título, a explicação (PC ou celular),
	o progresso (1/2, ou a distância até o lugar) e os botões. Passo "chegar" liga o GPS sozinho.
	Passos "cliente" são conferidos aqui: correr, abrir o celular, pegar a arma, abrir o app Missões.
	PC: cartão à esquerda, no meio da altura. Celular: no alto, no meio (a esquerda de baixo é do direcional).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local Mapa = require(script.Parent.Mapa)

local player = Players.LocalPlayer
local C = UI.CORES
local T = Config.Tutorial
local Tutorial = {}

local LARG = 310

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

	local cartao = UI.painel({
		Name = "Tutorial", Size = UDim2.fromOffset(LARG, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.fundo, BackgroundTransparency = 0.06, Visible = false, ZIndex = 5, Parent = gui,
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
	local confirmarPular = 0

	local function posicionar()
		if UI.toque() then
			cartao.AnchorPoint = Vector2.new(0.5, 0)
			cartao.Position = UDim2.new(0.5, 0, 0, 44)
		else
			cartao.AnchorPoint = Vector2.new(0, 0.5)
			cartao.Position = UDim2.new(0, 12, 0.5, -20)
		end
	end
	posicionar()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(posicionar)

	local passoAtual = 0
	local gpsMarcado = nil

	local function menuAberto(): boolean
		local tela = gui:FindFirstChild("TelaInicial", true)
		return tela ~= nil and tela:IsA("GuiObject") and tela.Visible
	end

	local function textoDoPasso(passo)
		if UI.toque() and passo.textoToque then
			return passo.textoToque
		end
		return passo.texto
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
			return
		end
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
		btnPularPasso.Visible = passo.tipo ~= "info"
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
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		desenhar()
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
		if cartao.Visible ~= deveVer then
			cartao.Visible = deveVer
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
