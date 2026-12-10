--[[
	CONTROLES DE TOQUE (celular / tablet) — 05/12/2026, pedido do Felipe ("coloca o botão de atirar no celular" e
	"melhorias para o celular em questão de jogabilidade": o celular é a maioria dos jogadores).
	Todos os botões de ação ficam num arco em volta do botão de PULAR do Roblox (posições em Config.Toque.botoes,
	medidas em "pulos"), numa tela própria que NÃO encolhe junto com o HUD (UI.escalaHUD): botão de dedo precisa
	continuar grande.
	- AÇÃO (o maior): com arma de fogo = ATIRAR (segurando atira; automática continua atirando) e mostra a munição;
	  arma branca = golpear; mãos vazias = 👊 soco. ARRASTAR o dedo nele gira a câmera (atira e mira ao mesmo tempo).
	- 🎯 mirar (liga/desliga) e 🔄 recarregar: só com arma de fogo.
	- 🏃 correr (liga/desliga), 🤸 rolar (correndo = deslizar), 🧎 agachar.
	Só aparece quando a tela é de toque (UI.toque) e some com janela aberta, morto ou sentado (na moto armado a
	AÇÃO e o 🎯 ficam).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)
local Movimento = require(script.Parent.Movimento)
local Socos = require(script.Parent.Socos)
local ArmasCliente = require(script.Parent.ArmasCliente)
local VistaArma = require(script.Parent.VistaArma)
local InventarioUI = require(script.Parent.InventarioUI)

local T = Config.Toque
local player = Players.LocalPlayer

local ControlesToque = {}

local COR_FUNDO = Color3.fromRGB(20, 22, 30)
local COR_LIGADO = Color3.fromRGB(230, 180, 40)
local COR_TIRO = Color3.fromRGB(200, 50, 60)

local tela: ScreenGui
local botoes = {} -- [id] = { frame, icone, extra? }

local function circulo(nome: string, icone: string, cor: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = cor or COR_FUNDO
	b.BackgroundTransparency = 0.35
	b.AutoButtonColor = false
	b.Text = ""
	b.Visible = false
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = b
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.new(1, 1, 1)
	borda.Transparency = 0.45
	borda.Thickness = 2
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borda.Parent = b
	local rotulo = Instance.new("TextLabel")
	rotulo.Name = "Icone"
	rotulo.BackgroundTransparency = 1
	rotulo.Size = UDim2.fromScale(0.62, 0.62)
	rotulo.Position = UDim2.fromScale(0.5, 0.5)
	rotulo.AnchorPoint = Vector2.new(0.5, 0.5)
	rotulo.Text = icone
	rotulo.TextScaled = true
	rotulo.Font = Enum.Font.GothamBlack
	rotulo.TextColor3 = Color3.new(1, 1, 1)
	rotulo.Parent = b
	b.Parent = tela
	return b
end

-- o botão de pular do Roblox: posição e tamanho (o "pulo" é a unidade de medida dos nossos botões)
local ultimoPulo = nil
local function pulo(): (Vector2, number)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local touch = pg and pg:FindFirstChild("TouchGui")
	local botao = touch and touch:FindFirstChild("JumpButton", true)
	if botao and botao:IsA("GuiObject") and botao.AbsoluteSize.X > 0 then
		ultimoPulo = { botao.AbsolutePosition + botao.AbsoluteSize / 2, botao.AbsoluteSize.X }
	end
	if ultimoPulo then
		return ultimoPulo[1], ultimoPulo[2]
	end
	-- sem o pulo do Roblox (ainda não apareceu): onde ele costuma ficar
	local tela = workspace.CurrentCamera.ViewportSize
	local u = if math.min(tela.X, tela.Y) > 500 then 120 else 70
	local inset = game:GetService("GuiService"):GetGuiInset()
	return Vector2.new(tela.X - 95 + u / 2 - 35, tela.Y - inset.Y - 90 + u / 2), u
end

local function posicionar()
	local centro, u = pulo()
	u = math.clamp(u, T.unidadeMin, T.unidadeMax)
	for id, b in botoes do
		local p = T.botoes[id]
		if p then
			b.frame.Position = UDim2.fromOffset(centro.X + p[1] * u, centro.Y + p[2] * u)
			b.frame.Size = UDim2.fromOffset(p[3] * u, p[3] * u)
		end
	end
end

local function ferramenta(): Tool?
	local personagem = player.Character
	return personagem and personagem:FindFirstChildOfClass("Tool")
end

local function armaDeFogo(tool: Tool?): boolean
	local nome = tool and tool:GetAttribute("Arma")
	local info = nome and Config.Armas[nome]
	return info ~= nil and info.tipo ~= "branca"
end

-- AÇÃO: segurar = atirar/golpear/socar; arrastar = girar a câmera
local dedoAcao: InputObject? = nil
local toolAtivada: Tool? = nil
local function soltarAcao()
	dedoAcao = nil
	if toolAtivada and toolAtivada.Parent then
		pcall(function()
			toolAtivada:Deactivate()
		end)
	end
	toolAtivada = nil
end

local function apertarAcao(input: InputObject)
	if dedoAcao then
		return
	end
	dedoAcao = input
	local tool = ferramenta()
	if tool then
		toolAtivada = tool
		pcall(function()
			tool:Activate() -- mesmo caminho do clique (ArmasCliente: Activated/Deactivated)
		end)
	else
		task.spawn(function()
			while dedoAcao == input do
				Socos.socar()
				task.wait(T.repetirSoco)
			end
		end)
	end
end

function ControlesToque.iniciar()
	tela = Instance.new("ScreenGui")
	tela.Name = "ControlesToque"
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 2
	tela.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tela.Parent = player:WaitForChild("PlayerGui")

	local acao = circulo("Acao", "👊", COR_TIRO)
	local municao = Instance.new("TextLabel")
	municao.Name = "Municao"
	municao.BackgroundTransparency = 1
	municao.Size = UDim2.fromScale(1, 0.26)
	municao.Position = UDim2.fromScale(0.5, 0.86)
	municao.AnchorPoint = Vector2.new(0.5, 0.5)
	municao.TextScaled = true
	municao.Font = Enum.Font.GothamBlack
	municao.TextColor3 = Color3.new(1, 1, 1)
	municao.TextStrokeTransparency = 0.3
	municao.Text = ""
	municao.Parent = acao
	-- arma de fogo: desenho da pistola da folha de ícones dos lugares (o emoji 🔫 do Roblox é uma pistola d'água)
	local M = Config.Marcadores
	local i = M.icones.armas
	local desenho = Instance.new("ImageLabel")
	desenho.Name = "Arma"
	desenho.BackgroundTransparency = 1
	desenho.Size = UDim2.fromScale(0.56, 0.56)
	desenho.Position = UDim2.fromScale(0.5, 0.4)
	desenho.AnchorPoint = Vector2.new(0.5, 0.5)
	desenho.Image = M.folha
	desenho.ImageRectOffset = Vector2.new((i % M.colunas) * M.celula, (i // M.colunas) * M.celula)
	desenho.ImageRectSize = Vector2.new(M.celula, M.celula)
	desenho.ScaleType = Enum.ScaleType.Fit
	desenho.Visible = false
	desenho.Parent = acao
	botoes.acao = { frame = acao, icone = acao.Icone, desenho = desenho }

	botoes.mirar = { frame = circulo("Mirar", "🎯") }
	botoes.recarregar = { frame = circulo("Recarregar", "🔄") }
	botoes.correr = { frame = circulo("Correr", "🏃") }
	botoes.rolar = { frame = circulo("Rolar", "🤸") }
	botoes.agachar = { frame = circulo("Agachar", "🧎") }
	-- dirigindo (no PC: H buzina, L cadeado, N neon)
	botoes.buzina = { frame = circulo("Buzina", "📯") }
	botoes.trancar = { frame = circulo("Trancar", "🔒") }
	botoes.neon = { frame = circulo("Neon", "🌈") }
	local remoteVeiculo = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Veiculo")
	local ultimoVeiculo = 0
	local function pedirVeiculo(acao: string)
		if os.clock() - ultimoVeiculo < 0.4 then
			return
		end
		ultimoVeiculo = os.clock()
		remoteVeiculo:FireServer(acao)
	end
	botoes.buzina.frame.Activated:Connect(function()
		pedirVeiculo("buzina")
	end)
	botoes.trancar.frame.Activated:Connect(function()
		pedirVeiculo("trancar")
	end)
	botoes.neon.frame.Activated:Connect(function()
		pedirVeiculo("neon")
	end)

	-- AÇÃO
	acao.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			apertarAcao(input)
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == dedoAcao then
			Camera.girarToque(Vector2.new(input.Delta.X, input.Delta.Y), T.sensibilidade)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == dedoAcao then
			soltarAcao()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dedoAcao then
			soltarAcao()
		end
	end)

	botoes.mirar.frame.Activated:Connect(function()
		VistaArma.alternarMiraToque()
	end)
	botoes.recarregar.frame.Activated:Connect(ArmasCliente.recarregar)
	botoes.correr.frame.Activated:Connect(function()
		Movimento.alternarCorrida()
	end)
	botoes.rolar.frame.Activated:Connect(function()
		Movimento.rolar()
	end)
	botoes.agachar.frame.Activated:Connect(Movimento.alternarAgachar)

	local function quadro()
		local ligado = UI.toque()
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local vivo = hum ~= nil and hum.Health > 0
		local janela = player:GetAttribute("UIAberta") == true or player:GetAttribute("CelularAberto") == true
		local sentado = hum ~= nil and hum.SeatPart ~= nil
		local armadoMoto = sentado and Camera.armadoNoVeiculo()
		local banco = hum and hum.SeatPart
		local dirigindo = banco ~= nil and banco:IsA("VehicleSeat") and banco.Name == "Banco"
		local mostrar = ligado and vivo and not janela and (not sentado or armadoMoto or dirigindo)
		tela.Enabled = mostrar
		-- janela aberta no celular: o direcional e o pulo do Roblox também somem (o pulo ficava em cima dos apps)
		local controlesRoblox = not (ligado and janela)
		if GuiService.TouchControlsEnabled ~= controlesRoblox then
			GuiService.TouchControlsEnabled = controlesRoblox
		end
		if not mostrar then
			if dedoAcao then
				soltarAcao()
			end
			return
		end
		posicionar()

		-- botões do veículo: só dirigindo sem arma na mão
		local soVeiculo = dirigindo and not armadoMoto
		botoes.buzina.frame.Visible = soVeiculo
		botoes.trancar.frame.Visible = soVeiculo and (player:GetAttribute("VeiculoAtivo") or "") ~= ""
		botoes.neon.frame.Visible = soVeiculo and (player:GetAttribute("VeiculoAtivo") or "") ~= ""
		botoes.trancar.frame.Icone.Text = if player:GetAttribute("VeiculoTrancado") == true then "🔒" else "🔓"
		if soVeiculo then
			for _, id in { "acao", "mirar", "recarregar", "correr", "rolar", "agachar" } do
				botoes[id].frame.Visible = false
			end
			if dedoAcao then
				soltarAcao()
			end
			return
		end

		local tool = ferramenta()
		local fogo = armaDeFogo(tool)
		local a = botoes.acao
		a.frame.Visible = true
		a.desenho.Visible = fogo
		a.icone.Visible = not fogo
		if fogo then
			local nome = tool:GetAttribute("Arma")
			local reserva = InventarioUI.dados.itens[Config.Armas[nome].municao] or 0
			if tool:GetAttribute("Recarregando") then
				municao.Text = "..."
			else
				municao.Text = ("%d/%d"):format(tool:GetAttribute("Municao") or 0, reserva)
			end
		else
			a.icone.Text = if not tool then "👊" elseif tool:GetAttribute("Arma") then "🔪" elseif tool.Name:find("Vara") then "🎣" else "✋"
			municao.Text = ""
		end
		a.frame.BackgroundTransparency = if dedoAcao then 0.1 else 0.35

		botoes.mirar.frame.Visible = fogo
		botoes.mirar.frame.BackgroundColor3 = if VistaArma.mirandoToque() then COR_LIGADO else COR_FUNDO
		botoes.recarregar.frame.Visible = fogo and not sentado
		for _, id in { "correr", "rolar", "agachar" } do
			botoes[id].frame.Visible = not sentado
		end
		botoes.correr.frame.BackgroundColor3 = if Movimento.correndoToque() then COR_LIGADO else COR_FUNDO
		botoes.agachar.frame.BackgroundColor3 = if player:GetAttribute("Agachado") == true then COR_LIGADO else COR_FUNDO
	end
	RunService.RenderStepped:Connect(quadro)
end

return ControlesToque
