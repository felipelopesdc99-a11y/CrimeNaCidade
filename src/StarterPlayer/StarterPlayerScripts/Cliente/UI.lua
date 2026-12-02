-- Ajudantes para montar interface com pouco código + o TEMA visual do jogo (cores, painéis, janelas)
local Players = game:GetService("Players")

local UI = {}

-- TEMA: todas as telas usam estas cores (mude aqui para mudar o jogo inteiro)
UI.CORES = {
	fundo = Color3.fromRGB(14, 16, 24),
	painel = Color3.fromRGB(20, 23, 34),
	linha = Color3.fromRGB(32, 36, 52),
	borda = Color3.fromRGB(64, 70, 98),
	texto = Color3.fromRGB(240, 242, 250),
	cinza = Color3.fromRGB(160, 166, 188),
	verde = Color3.fromRGB(46, 184, 100),
	vermelho = Color3.fromRGB(224, 64, 72),
	amarelo = Color3.fromRGB(255, 200, 64),
	azul = Color3.fromRGB(70, 150, 255),
	roxo = Color3.fromRGB(140, 90, 230),
	laranja = Color3.fromRGB(240, 140, 40),
}
local C = UI.CORES

local function mesclar(padrao, props)
	local r = table.clone(padrao)
	for k, v in props do
		r[k] = v
	end
	return r
end

function UI.novo(classe: string, props)
	local obj = Instance.new(classe)
	local pai = nil
	for k, v in props or {} do
		if k == "Parent" then
			pai = v
		else
			obj[k] = v
		end
	end
	if pai then
		obj.Parent = pai
	end
	return obj
end

function UI.cantos(obj: GuiObject, raio: number?)
	UI.novo("UICorner", { CornerRadius = UDim.new(0, raio or 8), Parent = obj })
end

-- contorno fino
function UI.borda(obj: GuiObject, cor: Color3?, transparencia: number?, espessura: number?)
	return UI.novo("UIStroke", {
		Color = cor or C.borda, Transparency = transparencia or 0.35, Thickness = espessura or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj,
	})
end

-- degradê de cima para baixo (claro em cima)
function UI.brilho(obj: GuiObject, escuro: number?)
	local e = escuro or 0.72
	return UI.novo("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(e, e, e)), Rotation = 90, Parent = obj,
	})
end

-- painel de vidro escuro com borda (HUD, linhas, cartões)
function UI.painel(props)
	local f = UI.novo("Frame", mesclar({
		BackgroundColor3 = C.painel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
	}, props))
	UI.cantos(f, 10)
	UI.borda(f, C.borda, 0.55)
	return f
end

function UI.texto(props)
	return UI.novo("TextLabel", mesclar({
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.texto,
		TextScaled = true,
	}, props))
end

function UI.botao(props)
	local b = UI.novo("TextButton", mesclar({
		BackgroundColor3 = C.azul,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}, props))
	UI.cantos(b)
	UI.brilho(b, 0.8)
	UI.novo("UIPadding", {
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
		Parent = b,
	})
	return b
end

-- Ícone da folha do celular (Config.Celular): UI.icone("mapa", { Size = ..., ImageColor3 = ... })
function UI.icone(nome: string, props)
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
	local CC = Config.Celular
	local i = CC.icones[nome] or 0
	return UI.novo("ImageLabel", mesclar({
		BackgroundTransparency = 1,
		Image = CC.folhaIcones,
		ImageRectOffset = Vector2.new((i % CC.colunas) * CC.celula, (i // CC.colunas) * CC.celula),
		ImageRectSize = Vector2.new(CC.celula, CC.celula),
		ScaleType = Enum.ScaleType.Fit,
	}, props))
end

-- troca o desenho de um ícone já criado com UI.icone
function UI.mudarIcone(imagem: ImageLabel, nome: string)
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
	local CC = Config.Celular
	local i = CC.icones[nome] or 0
	imagem.ImageRectOffset = Vector2.new((i % CC.colunas) * CC.celula, (i // CC.colunas) * CC.celula)
end

-- ícone branco dentro de um quadradinho colorido (cabeçalhos, linhas de loja)
function UI.selo(nome: string, cor: Color3, tamanho: number, props)
	local f = UI.novo("Frame", mesclar({ Size = UDim2.fromOffset(tamanho, tamanho), BackgroundColor3 = cor, BorderSizePixel = 0 }, props or {}))
	UI.cantos(f, math.floor(tamanho * 0.28))
	UI.brilho(f, 0.75)
	UI.icone(nome, { Size = UDim2.fromScale(0.64, 0.64), Position = UDim2.fromScale(0.18, 0.18), Parent = f })
	return f
end

--[[
	JANELA padrão (loja, dev...): cabeçalho colorido com ícone, título, subtítulo e botão fechar.
	UI.janela({ nome, titulo, subtitulo, icone, cor, tamanho = Vector2, Parent })
	devolve janela, conteudo (Frame abaixo do cabeçalho), fechar (botão), titulo (TextLabel), subtitulo
]]
function UI.janela(op)
	local janela = UI.novo("Frame", {
		Name = op.nome or "Janela", Size = UDim2.fromOffset(op.tamanho.X, op.tamanho.Y), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.04, BorderSizePixel = 0,
		Visible = false, ZIndex = op.ZIndex or 5, Parent = op.Parent,
	})
	UI.cantos(janela, 16)
	UI.borda(janela, C.borda, 0.2, 1.5)
	local escala = UI.novo("UIScale", { Parent = janela })
	local function ajustar()
		local tela = workspace.CurrentCamera.ViewportSize
		escala.Scale = math.clamp(math.min((tela.Y - 40) / op.tamanho.Y, (tela.X - 20) / op.tamanho.X), 0.5, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	ajustar()

	local cabecalho = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = op.cor or C.azul, BorderSizePixel = 0, Parent = janela,
	})
	UI.cantos(cabecalho, 16)
	local degrade = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.45, 0.45, 0.5))
	UI.novo("UIGradient", { Color = degrade, Rotation = 0, Parent = cabecalho })
	-- tapa os cantos de baixo do cabeçalho (só os de cima ficam redondos)
	local tapa = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16), BackgroundColor3 = op.cor or C.azul,
		BorderSizePixel = 0, ZIndex = 0, Parent = cabecalho,
	})
	UI.novo("UIGradient", { Color = degrade, Rotation = 0, Parent = tapa })
	UI.selo(op.icone or "carrinho", Color3.new(0, 0, 0), 40, {
		Position = UDim2.fromOffset(14, 12), BackgroundTransparency = 0.75, Parent = cabecalho,
	})
	local titulo = UI.texto({
		Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(64, 9), Text = op.titulo or "",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Parent = cabecalho,
	})
	local subtitulo = UI.texto({
		Size = UDim2.new(1, -140, 0, 16), Position = UDim2.fromOffset(64, 37), Text = op.subtitulo or "",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, TextScaled = false, TextSize = 13,
		TextColor3 = Color3.fromRGB(225, 230, 245), Parent = cabecalho,
	})
	local fechar = UI.novo("TextButton", {
		Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -52, 0, 12), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6, Text = "", AutoButtonColor = true, Parent = cabecalho,
	})
	UI.cantos(fechar, 12)
	UI.icone("fechar", { Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.2, 0.2), Parent = fechar })
	local conteudo = UI.novo("Frame", {
		Size = UDim2.new(1, -24, 1, -78), Position = UDim2.fromOffset(12, 72), BackgroundTransparency = 1, Parent = janela,
	})
	return janela, conteudo, fechar, titulo, subtitulo
end

-- 12345 -> "$12.345"
function UI.dinheiro(n: number): string
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if r:sub(1, 1) == "." then
		r = r:sub(2)
	end
	return "$" .. r
end

-- Janelas abertas (loja, inventário): com alguma aberta, o mouse fica livre para clicar
local abertas = {}
function UI.janelaAberta(nome: string, aberta: boolean)
	abertas[nome] = if aberta then true else nil
	Players.LocalPlayer:SetAttribute("UIAberta", next(abertas) ~= nil)
end

function UI.criarTela(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "JogoHUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

return UI
