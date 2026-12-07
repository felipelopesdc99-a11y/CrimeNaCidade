--[[
	BARRA DE AÇÃO (Felipe, 07/12/2026: "Quando estiver fazendo uma ação, mostra uma barra horizontal que carrega de
	acordo com o tempo, em vez da barra vertical tradicional do roblox").
	UMA barra só, no meio da tela um pouco abaixo do centro: nome da ação à esquerda, segundos que faltam à direita e a
	barra enchendo da esquerda para a direita na cor da ação. Ao terminar ela pisca e some; soltou antes, some na hora.

	Quem usa:
	- Prompts.lua: segurar E/F em qualquer ProximityPrompt com HoldDuration (trabalho, vitrine, cofre, caixa, saque...)
	- UtilitariosCliente.lua: bandagem e blindagem (atributos UsandoUtil / UsandoAte)
	- o SERVIDOR, por atributos no jogador (ex.: Pesca quando a boia afunda):
	    AcaoTexto (texto), AcaoAte (fim em workspace:GetServerTimeNow()), AcaoTotal (segundos), AcaoCor (Color3, opcional)
	  Para tirar: AcaoTexto = nil.

	API: BarraAcao.comecar(dono, texto, duracao, cor?) · BarraAcao.ate(dono, texto, fimServidor, total, cor?)
	     BarraAcao.parar(dono, concluiu?) — só para se `dono` ainda for o da barra (a mais nova sempre vale).
	Números em Config.BarraAcao.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local C = UI.CORES
local B = Config.BarraAcao

local BarraAcao = {}

local caixa, rotulo, segundos, trilho, enche, escala
local atual = nil -- { dono, texto, inicio, fim (os.clock), cor }
local sumindo = nil

local function formatarSegundos(s: number): string
	local t = ("%.1f s"):format(math.max(0, s))
	return (t:gsub("%.", ","))
end

-- some (concluiu = enche, pisca branco e some um pouco depois; senão some na hora)
local function esconder(concluiu: boolean, cor: Color3)
	if concluiu then
		enche.Size = UDim2.fromScale(1, 1)
		segundos.Text = "✔"
		enche.BackgroundColor3 = Color3.new(1, 1, 1)
		TweenService:Create(enche, TweenInfo.new(0.2), { BackgroundColor3 = cor }):Play()
		TweenService:Create(escala, TweenInfo.new(0.08), { Scale = 1.04 }):Play()
		task.delay(0.08, function()
			TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end)
	end
	local meu = {}
	sumindo = meu
	task.delay(if concluiu then B.tempoConcluido else 0, function()
		if sumindo == meu and not atual then
			caixa.Visible = false
			sumindo = nil
		end
	end)
end

local function mostrar(dono, texto: string, inicio: number, fim: number, cor: Color3?)
	if not caixa then
		return
	end
	sumindo = nil
	atual = { dono = dono, texto = texto, inicio = inicio, fim = fim, cor = cor or C.azul }
	rotulo.Text = texto
	enche.BackgroundColor3 = atual.cor
	enche.Size = UDim2.fromScale(0, 1)
	caixa.Visible = true
	escala.Scale = 0.9
	TweenService:Create(escala, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- barra de `duracao` segundos a partir de agora
function BarraAcao.comecar(dono, texto: string, duracao: number, cor: Color3?)
	local agora = os.clock()
	mostrar(dono, texto, agora, agora + math.max(duracao, 0.05), cor)
end

-- barra que termina em `fimServidor` (workspace:GetServerTimeNow()) e dura `total` segundos no total
function BarraAcao.ate(dono, texto: string, fimServidor: number, total: number, cor: Color3?)
	local falta = fimServidor - workspace:GetServerTimeNow()
	local agora = os.clock()
	total = math.max(total or falta, 0.05)
	mostrar(dono, texto, agora + falta - total, agora + falta, cor)
end

function BarraAcao.parar(dono, concluiu: boolean?)
	if not caixa or not atual or atual.dono ~= dono then
		return
	end
	local cor = atual.cor
	atual = nil
	esconder(concluiu == true, cor)
end

function BarraAcao.ativa(dono): boolean
	return atual ~= nil and atual.dono == dono
end

function BarraAcao.iniciar(gui: ScreenGui)
	caixa = UI.painel({
		Name = "BarraAcao", Size = UDim2.fromOffset(B.largura, 54), Position = UDim2.fromScale(0.5, B.altura),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.1, Visible = false,
		ZIndex = 40, Parent = gui,
	})
	escala = UI.novo("UIScale", { Parent = caixa })
	rotulo = UI.texto({
		Size = UDim2.new(1, -96, 0, 20), Position = UDim2.fromOffset(14, 7), Text = "", TextScaled = false, TextSize = 16,
		Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 41, Parent = caixa,
	})
	segundos = UI.texto({
		Size = UDim2.fromOffset(76, 20), Position = UDim2.new(1, -14, 0, 7), AnchorPoint = Vector2.new(1, 0), Text = "",
		TextScaled = false, TextSize = 16, Font = Enum.Font.GothamBlack, TextColor3 = C.amarelo,
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 41, Parent = caixa,
	})
	trilho = UI.novo("Frame", {
		Size = UDim2.new(1, -28, 0, 12), Position = UDim2.fromOffset(14, 32), BackgroundColor3 = Color3.fromRGB(40, 43, 58),
		BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 41, Parent = caixa,
	})
	UI.cantos(trilho, 6)
	enche = UI.novo("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.azul, BorderSizePixel = 0, ZIndex = 42, Parent = trilho,
	})
	UI.cantos(enche, 6)
	UI.brilho(enche, 0.7)

	RunService.RenderStepped:Connect(function()
		if not atual then
			return
		end
		local agora = os.clock()
		local total = atual.fim - atual.inicio
		local p = math.clamp((agora - atual.inicio) / total, 0, 1)
		enche.Size = UDim2.fromScale(p, 1)
		segundos.Text = formatarSegundos(atual.fim - agora)
		if agora > atual.fim + B.esperaAposFim then
			-- ninguém avisou que acabou (ex.: o servidor demorou): some sozinha
			BarraAcao.parar(atual.dono, false)
		end
	end)

	-- ações do SERVIDOR por atributo (ex.: pesca)
	local DONO_SERVIDOR = "servidor"
	local function lerServidor()
		local texto = player:GetAttribute("AcaoTexto")
		local fim = player:GetAttribute("AcaoAte")
		if typeof(texto) == "string" and typeof(fim) == "number" then
			local cor = player:GetAttribute("AcaoCor")
			BarraAcao.ate(DONO_SERVIDOR, texto, fim, player:GetAttribute("AcaoTotal") or (fim - workspace:GetServerTimeNow()),
				if typeof(cor) == "Color3" then cor else C.verde)
		else
			BarraAcao.parar(DONO_SERVIDOR, false)
		end
	end
	player:GetAttributeChangedSignal("AcaoTexto"):Connect(lerServidor)
	player:GetAttributeChangedSignal("AcaoAte"):Connect(lerServidor)
	lerServidor()
end

return BarraAcao
