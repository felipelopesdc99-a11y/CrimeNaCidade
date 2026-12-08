--[[
	TELA INICIAL + PERSONALIZAR PERSONAGEM
	- Esquerda: abas Corpo (7 corpos, tom de pele) · Cabelo · Rosto · Roupa (3D, 2D, casaco, boné/capuz/máscara, bandana) ·
	  Tattoo · Joias (óculos, corrente, brinco, grillz, relógio), com as fotos
	  dos itens do catálogo; "Usar meu avatar do Roblox"; botão JOGAR.
	- Direita: prévia 3D do boneco girando (arraste para girar). O servidor monta o boneco (Sistemas/Visual.lua).
	- Menu.personalizar() abre a mesma tela no meio do jogo (app 👕 Estilo do celular), com SALVAR.
	- BARBEARIA (modo "barbeiro"): o servidor manda o remote "Barbearia" quando o jogador fala com o barbeiro;
	  a tela abre só com a aba Cabelo e o botão CORTAR · $preço (Visual "cortar"). Quem já tem visual salvo
	  não troca o cabelo nas outras telas (a aba Cabelo mostra o aviso da barbearia).
	- LOJAS (modo "loja", Config.LojasVisual): o remote "LojaVisual" abre a tela só com a aba daquela loja; o que não
	  é do jogador mostra o preço e o botão vira COMPRAR · $total (Visual "comprar"). Fora da loja, item pago que o
	  jogador não tem aparece com cadeado e não dá para escolher.
	Os itens estão em Config.Visual.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local NomeJogador = require(ReplicatedStorage:WaitForChild("NomeJogador"))
-- nome do jogo (em português: o Cliente/Idioma.lua troca para "KINGS OF THE CITY" / "REYES DE LA CIUDAD")
local NOME_JOGO = Config.NomeJogo.pt
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local Menu = {}
local V = Config.Visual
local C = UI.CORES

-- posição da câmera enquanto o jogador está na tela inicial (vista da cidade)
local CAMERA_MENU = CFrame.lookAt(Vector3.new(140, 110, 170), Vector3.new(0, 0, -30))
local LARG, ALT = 1040, 600

local abrirTela -- definida em iniciar (Menu.personalizar usa)

function Menu.personalizar()
	if abrirTela then
		abrirTela("editar")
	end
end

function Menu.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local entrar = remotes:WaitForChild("EscolherTime")
	local funcVisual = remotes:WaitForChild("Visual")
	local funcNome = remotes:WaitForChild("Nome") -- nome no jogo (Sistemas/NomeRP.lua)

	local escolha = table.clone(V.padrao)
	local modo = "entrar"
	local abaAtual = "Corpo"
	local precoCorte = 0
	local LV = Config.LojasVisual
	local lojaAtual: string? = nil -- id da loja (modo "loja")
	local comprados = {} -- ["campo:id"] = true

	local function livre(item): boolean
		return item == nil or item.id == 0 or not item.preco or item.preco <= 0
	end
	local function meu(campo: string, item): boolean
		return livre(item) or comprados[campo .. ":" .. tostring(item.id)] == true
	end
	-- quanto custa o que está escolhido nos campos da loja aberta e ainda não é do jogador
	local function custoLoja(): number
		local total = 0
		if lojaAtual then
			for campo, dono in LV.campos do
				local item = V[V.campos[campo]][escolha[campo] or 1]
				if dono == lojaAtual and not meu(campo, item) then
					total += item.preco
				end
			end
		end
		return total
	end

	-- FUNDO escuro + desfoque da cidade
	local fundo = UI.novo("Frame", {
		Name = "TelaInicial", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.fundo,
		BackgroundTransparency = 0.35, ZIndex = 10, Parent = gui,
	})
	UI.novo("UIGradient", {
		Transparency = NumberSequence.new(0.1, 0.6), Rotation = 0, Parent = fundo,
	})
	local desfoque = UI.novo("BlurEffect", { Name = "DesfoqueMenu", Size = 14, Parent = Lighting })
	local area = UI.novo("Frame", {
		Size = UDim2.fromOffset(LARG, ALT), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Parent = fundo,
	})
	local escala = UI.novo("UIScale", { Parent = area })
	local function ajustar()
		local tela = UI.tamanhoTela() -- (no celular o HUD já encolhe: ver UI.escalaHUD)
		escala.Scale = math.clamp(math.min((tela.Y - (if UI.compacto() then 16 else 90)) / ALT, (tela.X - 20) / LARG), 0.45, 1.25) -- 90: barra do Roblox no topo
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	ajustar()

	-- CARTÃO DA ESQUERDA -----------------------------------------------------
	local cartao = UI.painel({ Size = UDim2.fromOffset(460, ALT), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.05, Parent = area })
	local titulo = UI.texto({
		Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 16), Text = NOME_JOGO,
		Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})
	local subtitulo = UI.texto({
		Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(20, 58), TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamMedium, TextColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Monte seu criminoso e entre na cidade", Parent = cartao,
	})

	-- abas
	local ABAS = {
		{ id = "Corpo", icone = "pessoa" },
		{ id = "Cabelo", icone = "cabelo" },
		{ id = "Rosto", icone = "rosto" },
		{ id = "Roupa", icone = "roupa" }, -- roupa 3D e 2D, casaco, boné/capuz/máscara, bandana
		{ id = "Tattoo", icone = "paleta" },
		{ id = "Joias", icone = "fogo" }, -- óculos, corrente, brinco, grillz, relógio
	}
	local barraAbas = UI.novo("Frame", { Size = UDim2.new(1, -32, 0, 46), Position = UDim2.fromOffset(16, 90), BackgroundTransparency = 1, Parent = cartao })
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = barraAbas })
	local botoesAbas = {}
	local desenharAba -- definida abaixo
	for _, a in ABAS do
		local b = UI.novo("TextButton", {
			Size = UDim2.new(1 / #ABAS, -5, 1, 0), BackgroundColor3 = C.linha, Text = "", AutoButtonColor = true, Parent = barraAbas,
		})
		UI.cantos(b, 10)
		local ic = UI.icone(a.icone, { Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 5, 0.5, -9), ImageColor3 = C.cinza, Parent = b })
		local tx = UI.texto({
			Size = UDim2.new(1, -27, 0, 18), Position = UDim2.new(0, 25, 0.5, -9), Text = a.id, TextScaled = false, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cinza, Parent = b,
		})
		botoesAbas[a.id] = { botao = b, icone = ic, texto = tx }
		b.MouseButton1Click:Connect(function()
			abaAtual = a.id
			desenharAba()
		end)
	end

	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -32, 0, 318), Position = UDim2.fromOffset(16, 146), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, ScrollBarImageColor3 = C.borda, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		Parent = cartao,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	local tampa = UI.novo("TextLabel", { -- aparece por cima quando "usar meu avatar" está ligado
		Size = UDim2.new(1, -32, 0, 318), Position = UDim2.fromOffset(16, 146), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.25,
		Text = "Usando seu avatar do Roblox", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = C.texto, Visible = false,
		ZIndex = 5, Parent = cartao,
	})
	UI.cantos(tampa, 12)

	-- "usar meu avatar"
	local botaoAvatar = UI.novo("TextButton", {
		Size = UDim2.new(1, -32, 0, 40), Position = UDim2.fromOffset(16, 472), BackgroundColor3 = C.linha, Text = "",
		AutoButtonColor = true, Parent = cartao,
	})
	UI.cantos(botaoAvatar, 10)
	local caixinha = UI.novo("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(0, 10, 0.5, -11), BackgroundColor3 = C.fundo, Parent = botaoAvatar })
	UI.cantos(caixinha, 6)
	UI.borda(caixinha, C.cinza, 0.2, 1.5)
	local marcado = UI.novo("Frame", { Size = UDim2.fromScale(0.64, 0.64), Position = UDim2.fromScale(0.18, 0.18), BackgroundColor3 = C.verde, Visible = false, Parent = caixinha })
	UI.cantos(marcado, 4)
	UI.texto({
		Size = UDim2.new(1, -50, 0, 18), Position = UDim2.new(0, 42, 0.5, -9), Text = "Usar meu avatar do Roblox", TextScaled = false,
		TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Parent = botaoAvatar,
	})

	local aviso = UI.texto({
		Size = UDim2.new(1, -32, 0, 14), Position = UDim2.fromOffset(16, 518), TextScaled = false, TextSize = 12,
		Font = Enum.Font.GothamMedium, TextColor3 = C.cinza,
		Text = ("Você entra com %d minutos de proteção. Depois, tudo que carrega pode ser roubado."):format(Config.Protecao.duracao // 60),
		Parent = cartao,
	})
	local principal = UI.novo("TextButton", {
		Size = UDim2.new(1, -32, 0, 50), Position = UDim2.fromOffset(16, 538), BackgroundColor3 = C.vermelho, Text = "",
		AutoButtonColor = true, Modal = true, Parent = cartao,
	})
	UI.cantos(principal, 12)
	UI.brilho(principal, 0.7)
	local textoPrincipal = UI.texto({
		Size = UDim2.new(1, -20, 0, 28), Position = UDim2.new(0, 10, 0.5, -14), Text = "JOGAR", Font = Enum.Font.GothamBlack, Parent = principal,
	})
	local cancelar = UI.novo("TextButton", {
		Size = UDim2.fromOffset(110, 50), Position = UDim2.new(1, -126, 0, 538), BackgroundColor3 = C.linha, Text = "Cancelar",
		Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.texto, Visible = false, Parent = cartao,
	})
	UI.cantos(cancelar, 12)

	-- PALCO (prévia 3D) ------------------------------------------------------
	local palco = UI.painel({ Size = UDim2.fromOffset(LARG - 480, ALT), Position = UDim2.fromOffset(480, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Parent = area })
	UI.novo("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(64, 44, 120)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(26, 26, 54)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 12, 22)),
		}), Rotation = 90, Parent = palco,
	})
	local chao = UI.novo("Frame", {
		Size = UDim2.fromOffset(300, 46), Position = UDim2.new(0.5, 0, 1, -78), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(120, 90, 220), BackgroundTransparency = 0.6, Parent = palco,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = chao })
	local vp = UI.novo("ViewportFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 170),
		LightColor = Color3.fromRGB(255, 245, 235), LightDirection = Vector3.new(-0.4, -1, 0.6), Parent = palco,
	})
	local mundoVp = UI.novo("WorldModel", { Parent = vp })
	local cameraVp = UI.novo("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(0, 0.6, -16), Vector3.new(0, -0.2, 0)), Parent = vp })
	vp.CurrentCamera = cameraVp
	-- NOME NO JOGO: campo em cima da prévia (vale ao apertar JOGAR / SALVAR; o servidor filtra)
	local caixaNome = UI.novo("Frame", {
		Size = UDim2.new(1, -40, 0, 36), Position = UDim2.fromOffset(20, 14), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55, Parent = palco,
	})
	UI.cantos(caixaNome, 10)
	UI.texto({
		Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -32, 0, 5), Text = "✏", TextColor3 = C.cinza, Parent = caixaNome,
	})
	local campoNome = UI.novo("TextBox", {
		Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
		Text = NomeJogador.de(player), PlaceholderText = "Escolha seu nome", ClearTextOnFocus = false,
		Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = C.cinza, TextXAlignment = Enum.TextXAlignment.Left, Parent = caixaNome,
	})
	campoNome:SetAttribute("SemTraducao", true)
	player:GetAttributeChangedSignal("NomeRP"):Connect(function()
		if not campoNome:IsFocused() then
			campoNome.Text = NomeJogador.de(player)
		end
	end)
	local carregando = UI.texto({
		Size = UDim2.fromOffset(200, 20), Position = UDim2.new(0.5, -100, 0.5, -10), Text = "Carregando...", TextScaled = false,
		TextSize = 16, TextColor3 = C.cinza, Parent = palco,
	})
	local dica = UI.novo("Frame", { Size = UDim2.fromOffset(190, 30), Position = UDim2.new(0.5, -95, 1, -42), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Parent = palco })
	UI.cantos(dica, 15)
	UI.icone("girar", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(12, 6), Parent = dica })
	UI.texto({ Size = UDim2.new(1, -44, 0, 16), Position = UDim2.fromOffset(36, 7), Text = "Arraste para girar", TextScaled = false, TextSize = 13, Font = Enum.Font.GothamMedium, Parent = dica })

	-- PRÉVIA: o servidor monta o boneco em PlayerGui > PreviaVisual; copiamos para a ViewportFrame
	local modeloVp: Model? = nil
	local giro = 180
	local pedidos = 0
	local function pedirPrevia()
		pedidos += 1
		local meu = pedidos
		carregando.Visible = true
		task.delay(0.15, function()
			if meu == pedidos then
				local enviar = escolha
				if modo == "barbeiro" then
					-- na barbearia a prévia tira o que esconde o cabelo (boné, capuz, máscara)
					enviar = table.clone(escolha)
					enviar.chapeu = 1
					local casaco = V.casacos[enviar.casaco or 1]
					if casaco and casaco.escondeCabelo then
						enviar.casaco = 1
					end
				end
				funcVisual:InvokeServer("previa", enviar)
			end
		end)
	end
	task.spawn(function()
		local pasta = player:WaitForChild("PlayerGui"):WaitForChild("PreviaVisual", 60)
		if not pasta then
			return
		end
		local function receber(m)
			if not m:IsA("Model") then
				return
			end
			task.wait() -- deixa as peças chegarem
			local copia = m:Clone()
			if modeloVp then
				modeloVp:Destroy()
			end
			modeloVp = copia
			copia.Parent = mundoVp
			carregando.Visible = false
		end
		pasta.ChildAdded:Connect(receber)
		for _, m in pasta:GetChildren() do
			receber(m)
		end
	end)

	-- girar: sozinho devagar, ou arrastando
	local arrastando, ultimoX = false, 0
	palco.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			arrastando, ultimoX = true, input.Position.X
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if arrastando and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			giro += (input.Position.X - ultimoX) * 0.6
			ultimoX = input.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			arrastando = false
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not fundo.Visible or not modeloVp then
			return
		end
		if not arrastando then
			giro += dt * 22
		end
		modeloVp:PivotTo(CFrame.Angles(0, math.rad(giro), 0))
	end)

	-- CONTEÚDO DAS ABAS -------------------------------------------------------
	local ordem = 0
	local function secao(titulo: string)
		ordem += 1
		UI.texto({
			Size = UDim2.new(1, -8, 0, 20), Text = titulo, TextScaled = false, TextSize = 13, TextColor3 = C.amarelo,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = ordem, Parent = lista,
		})
	end
	local function grade(celula: Vector2)
		ordem += 1
		local g = UI.novo("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = ordem, Parent = lista })
		UI.novo("UIGridLayout", { CellSize = UDim2.fromOffset(celula.X, celula.Y), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
		return g
	end
	local function destacar(botao: GuiObject, sim: boolean)
		local s = UI.borda(botao, if sim then C.amarelo else C.borda, if sim then 0 else 0.6, if sim then 3 else 1)
		botao.BackgroundColor3 = if sim then Color3.fromRGB(58, 52, 30) else C.linha
		return s
	end
	local textoBotao -- definida abaixo
	local function escolher(campo: string, valor)
		escolha[campo] = valor
		desenharAba()
		pedirPrevia()
		if modo == "loja" then
			textoPrincipal.Text = textoBotao()
		end
	end
	-- grade de itens do catálogo, com a foto de cada um (filtro: só os itens que passam; o "nenhum" sempre entra)
	local function itens(listaItens, campo: string, filtro: ((any) -> boolean)?)
		local g = grade(Vector2.new(96, 116))
		for i, item in listaItens do
			if filtro and item.id > 0 and not filtro(item) then
				continue
			end
			local b = UI.novo("TextButton", { Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = g })
			UI.cantos(b, 12)
			destacar(b, escolha[campo] == i)
			if item.id > 0 then
				UI.novo("ImageLabel", {
					Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1,
					Image = ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(item.id), Parent = b,
				})
			else
				UI.icone("fechar", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(26, 24), ImageColor3 = C.cinza, Parent = b })
			end
			UI.texto({
				Size = UDim2.new(1, -8, 0, 16), Position = UDim2.new(0, 4, 1, -22), Text = item.nome, TextScaled = false, TextSize = 12,
				Font = Enum.Font.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd, Parent = b,
			})
			-- preço / cadeado (itens pagos de Config.Visual; só nos campos com loja)
			local lojaDoCampo = LV.campos[campo]
			local bloqueado = false
			if lojaDoCampo and not livre(item) then
				local naLoja = modo == "loja" and lojaDoCampo == lojaAtual
				if meu(campo, item) then
					UI.texto({
						Size = UDim2.fromOffset(22, 18), Position = UDim2.new(1, -24, 0, 4), Text = "✔", TextScaled = false, TextSize = 14,
						TextColor3 = C.verde, Font = Enum.Font.GothamBlack, Parent = b,
					})
				else
					bloqueado = not naLoja
					local etiqueta = UI.novo("Frame", {
						Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 66), BackgroundColor3 = Color3.new(0, 0, 0),
						BackgroundTransparency = 0.3, Parent = b,
					})
					UI.cantos(etiqueta, 6)
					UI.texto({
						Size = UDim2.new(1, -4, 1, 0), Position = UDim2.fromOffset(2, 0), Text = (if bloqueado then "🔒 " else "") .. UI.dinheiro(item.preco),
						TextScaled = false, TextSize = 12, TextColor3 = C.amarelo, Font = Enum.Font.GothamBold, Parent = etiqueta,
					})
				end
			end
			b.MouseButton1Click:Connect(function()
				if bloqueado then
					local loja = LV.lojas[lojaDoCampo]
					subtitulo.Text = ("🔒 %s: à venda na %s (%s no mapa)"):format(item.nome, string.lower(loja.titulo), loja.emoji)
					subtitulo.TextColor3 = C.amarelo
					return
				end
				escolher(campo, i)
			end)
		end
	end

	function desenharAba()
		for id, a in botoesAbas do
			local ativo = id == abaAtual
			a.botao.BackgroundColor3 = if ativo then C.roxo else C.linha
			a.icone.ImageColor3 = if ativo then Color3.new(1, 1, 1) else C.cinza
			a.texto.TextColor3 = if ativo then Color3.new(1, 1, 1) else C.cinza
		end
		for _, c in lista:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		ordem = 0
		tampa.Visible = escolha.avatar
		marcado.Visible = escolha.avatar
		if abaAtual == "Corpo" then
			secao("CORPO")
			local g = grade(Vector2.new(96, 116))
			for i, corpo in V.listaCorpos do
				local b = UI.novo("TextButton", { Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = g })
				UI.cantos(b, 12)
				destacar(b, escolha.genero == corpo.id)
				UI.novo("ImageLabel", {
					Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1,
					Image = ("rbxthumb://type=BundleThumbnail&id=%d&w=150&h=150"):format(corpo.pacote), Parent = b,
				})
				UI.texto({
					Size = UDim2.new(1, -8, 0, 16), Position = UDim2.new(0, 4, 1, -22), Text = corpo.nome, TextScaled = false, TextSize = 12,
					Font = Enum.Font.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd, Parent = b,
				})
				UI.selo(if corpo.mulher then "mulher" else "homem", if corpo.mulher then Color3.fromRGB(230, 80, 150) else C.azul, 20, {
					Position = UDim2.fromOffset(4, 4), Parent = b,
				})
				b.MouseButton1Click:Connect(function()
					-- se o rosto ainda é o padrão de homem/mulher, troca junto
					if escolha.rosto == 1 or escolha.rosto == 2 then
						escolha.rosto = if corpo.mulher then 2 else 1
					end
					escolher("genero", corpo.id)
				end)
			end
			secao("TOM DE PELE")
			local gp = grade(Vector2.new(42, 42))
			for i, cor in V.peles do
				local b = UI.novo("TextButton", { Text = "", BackgroundColor3 = cor, AutoButtonColor = true, LayoutOrder = i, Parent = gp })
				UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = b })
				UI.borda(b, if escolha.pele == i then C.amarelo else Color3.new(0, 0, 0), if escolha.pele == i then 0 else 0.6, if escolha.pele == i then 3 else 1)
				b.MouseButton1Click:Connect(function()
					escolher("pele", i)
				end)
			end
		elseif abaAtual == "Cabelo" then
			if modo ~= "barbeiro" and player:GetAttribute("TemVisual") then
				-- cabelo de quem já tem personagem só muda na barbearia
				secao("CABELO")
				ordem += 1
				local caixa = UI.novo("Frame", { Size = UDim2.new(1, -8, 0, 96), BackgroundColor3 = C.linha, LayoutOrder = ordem, Parent = lista })
				UI.cantos(caixa, 12)
				local atual = V.cabelos[escolha.cabelo]
				if atual and atual.id > 0 then
					UI.novo("ImageLabel", {
						Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1,
						Image = ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(atual.id), Parent = caixa,
					})
				end
				UI.texto({
					Size = UDim2.new(1, -110, 0, 64), Position = UDim2.fromOffset(100, 16), TextScaled = false, TextSize = 15,
					TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium,
					Text = "Para mudar o cabelo, vá à BARBEARIA (ícone da tesoura no mapa) e fale com o barbeiro.", Parent = caixa,
				})
			else
				secao(if modo == "barbeiro" then ("CORTES · $%d (o mesmo cabelo é grátis)"):format(precoCorte) else "CABELO")
				itens(V.cabelos, "cabelo")
			end
		elseif abaAtual == "Rosto" then
			secao("ROSTO")
			itens(V.rostos, "rosto")
		elseif abaAtual == "Roupa" then
			secao("CAMISETA E CAMISA 3D")
			itens(V.blusas, "blusa")
			secao("CASACO E MOLETOM (por cima)")
			itens(V.casacos, "casaco")
			secao("CALÇA E BERMUDA 3D")
			itens(V.calcas3d, "calca3d")
			secao("CAMISA BÁSICA")
			itens(V.camisas, "camisa")
			secao("CALÇA BÁSICA")
			itens(V.calcas, "calca")
			secao("CABEÇA: BONÉ, GORRO, DURAG, CAPUZ, MÁSCARA")
			itens(V.chapeus, "chapeu")
			secao("BANDANA NO ROSTO")
			itens(V.bandanas, "bandana")
		elseif abaAtual == "Tattoo" then
			secao("TATUAGEM (no lugar da camisa básica; o 3D vai por cima)")
			itens(V.tatuagens, "tatuagem")
		else
			secao("ÓCULOS")
			itens(V.faces, "face")
			secao("CORRENTE")
			itens(V.pescocos, "pescoco")
			secao("BRINCO")
			itens(V.brincos, "orelha")
			secao("GRILLZ (DENTES)")
			itens(V.grillz, "dente")
			secao("RELÓGIO")
			itens(V.relogios, "pulso")
		end
	end

	botaoAvatar.MouseButton1Click:Connect(function()
		escolher("avatar", not escolha.avatar)
	end)

	-- ABRIR / FECHAR ---------------------------------------------------------
	local camera = workspace.CurrentCamera

	-- música da tela de entrada (Config.MusicaMenu): só no modo "entrar"
	local M = Config.MusicaMenu
	local musica: Sound? = nil
	local function tocarMusica()
		if not M or musica then
			return
		end
		-- a tela de carregamento (ReplicatedFirst) já começou a música: continua com ela, sem cortar
		local som = SoundService:FindFirstChild("MusicaMenu")
		if not (som and som:IsA("Sound")) then
			som = Instance.new("Sound")
			som.Name = "MusicaMenu"
			som.SoundId = "rbxassetid://" .. tostring(M.id)
			som.Looped = true
			som.Volume = 0
			som.Parent = SoundService
		end
		som:SetAttribute("Menu", true)
		if not som.IsPlaying then
			som:Play()
		end
		TweenService:Create(som, TweenInfo.new(M.entrada or 2), { Volume = M.volume or 0.45 }):Play()
		musica = som
	end
	local function pararMusica()
		local som = musica
		if not som then
			return
		end
		musica = nil
		local t = TweenService:Create(som, TweenInfo.new(M.saida or 1.5), { Volume = 0 })
		t.Completed:Connect(function()
			som:Destroy()
		end)
		t:Play()
	end

	local function fecharTela()
		pararMusica()
		fundo.Visible = false
		desfoque.Enabled = false
		UI.janelaAberta("Menu", false)
	end
	function textoBotao(): string
		if modo == "entrar" then
			return "JOGAR"
		elseif modo == "barbeiro" then
			return ("CORTAR · $%d"):format(precoCorte)
		elseif modo == "loja" then
			local custo = custoLoja()
			return if custo > 0 then "COMPRAR · " .. UI.dinheiro(custo) else "VESTIR"
		end
		return "SALVAR"
	end
	function abrirTela(novoModo: string, loja: string?)
		modo = novoModo
		lojaAtual = if modo == "loja" then loja else nil
		local infoLoja = lojaAtual and LV.lojas[lojaAtual]
		if modo == "entrar" then
			tocarMusica()
		end
		local barbeiro = modo == "barbeiro"
		local soUmaAba = if barbeiro then "Cabelo" elseif infoLoja then infoLoja.aba else nil
		fundo.Visible = true
		desfoque.Enabled = true
		UI.janelaAberta("Menu", true)
		titulo.Text = if barbeiro then "BARBEARIA" elseif infoLoja then infoLoja.titulo else NOME_JOGO
		textoPrincipal.Text = textoBotao()
		principal.BackgroundColor3 = if barbeiro or infoLoja then C.verde else C.vermelho
		principal.Size = if modo == "entrar" then UDim2.new(1, -32, 0, 50) else UDim2.new(1, -158, 0, 50)
		cancelar.Visible = modo ~= "entrar"
		subtitulo.TextColor3 = C.cinza
		subtitulo.Text = if modo == "entrar"
			then "Monte seu criminoso e entre na cidade"
			elseif barbeiro then "Escolha o corte e veja na prévia"
			elseif infoLoja then infoLoja.subtitulo
			else "Mude o visual do seu personagem"
		aviso.Visible = modo == "entrar"
		caixaNome.Visible = not barbeiro and infoLoja == nil -- o nome só muda na entrada e no 👕 Estilo
		campoNome.Text = NomeJogador.de(player)
		botaoAvatar.Visible = soUmaAba == nil
		-- na barbearia só aparece a aba Cabelo; numa loja, só a aba dela
		for id, a in botoesAbas do
			a.botao.Visible = soUmaAba == nil or id == soUmaAba
		end
		if soUmaAba then
			abaAtual = soUmaAba
		elseif abaAtual == "Cabelo" and player:GetAttribute("TemVisual") then
			abaAtual = "Corpo"
		end
		task.spawn(function()
			local ok, e, lista = funcVisual:InvokeServer("pegar")
			if ok and typeof(e) == "table" then
				escolha = e
			end
			comprados = {}
			if typeof(lista) == "table" then
				for _, k in lista do
					comprados[k] = true
				end
			end
			if soUmaAba then
				escolha.avatar = false -- o corte e a loja usam o visual do jogo
			end
			textoPrincipal.Text = textoBotao()
			desenharAba()
			pedirPrevia()
		end)
	end

	local ocupado = false
	principal.MouseButton1Click:Connect(function()
		if ocupado then
			return
		end
		ocupado = true
		textoPrincipal.Text = if modo == "entrar" then "ENTRANDO..." elseif modo == "barbeiro" then "CORTANDO..."
			elseif modo == "loja" then "COMPRANDO..." else "SALVANDO..."
		task.spawn(function()
			if modo == "loja" then
				local ok, msg = funcVisual:InvokeServer("comprar", { loja = lojaAtual, escolha = escolha })
				if ok then
					fecharTela()
				else
					subtitulo.Text = tostring(msg or "Não deu para comprar")
					subtitulo.TextColor3 = C.vermelho
					textoPrincipal.Text = textoBotao()
				end
				ocupado = false
				return
			end
			if modo == "barbeiro" then
				local ok, msg = funcVisual:InvokeServer("cortar", escolha)
				if ok then
					fecharTela()
				else
					subtitulo.Text = tostring(msg or "Não deu para cortar")
					subtitulo.TextColor3 = C.vermelho
					textoPrincipal.Text = textoBotao()
				end
				ocupado = false
				return
			end
			-- nome novo? o servidor confere e filtra antes de entrar
			local nome = campoNome.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if nome ~= NomeJogador.de(player) then
				local ok, msg = funcNome:InvokeServer("trocar", nome)
				if not ok then
					subtitulo.Text = "✏ " .. tostring(msg or "Esse nome não serve")
					subtitulo.TextColor3 = C.vermelho
					textoPrincipal.Text = textoBotao()
					ocupado = false
					return
				end
			end
			funcVisual:InvokeServer("salvar", escolha)
			ocupado = false
			if modo == "entrar" then
				entrar:FireServer()
			else
				fecharTela()
			end
		end)
	end)
	task.spawn(function()
		remotes:WaitForChild("Barbearia").OnClientEvent:Connect(function(preco)
			precoCorte = tonumber(preco) or 0
			abrirTela("barbeiro")
		end)
	end)
	task.spawn(function()
		remotes:WaitForChild("LojaVisual").OnClientEvent:Connect(function(loja)
			if typeof(loja) == "string" and LV.lojas[loja] then
				abrirTela("loja", loja)
			end
		end)
	end)
	cancelar.MouseButton1Click:Connect(fecharTela)

	if not player.Character then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CAMERA_MENU
	end
	player.CharacterAdded:Connect(function(personagem)
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = personagem:WaitForChild("Humanoid")
	end)
	entrar.OnClientEvent:Connect(function(ok)
		if ok then
			fecharTela()
		end
	end)

	desenharAba()
	if player.Character then
		fecharTela()
	else
		abrirTela("entrar")
	end
end

return Menu
