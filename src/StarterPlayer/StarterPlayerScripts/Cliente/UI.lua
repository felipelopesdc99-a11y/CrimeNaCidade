-- Ajudantes para montar interface com pouco código
local Players = game:GetService("Players")

local UI = {}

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

function UI.painel(props)
	local f = UI.novo("Frame", mesclar({
		BackgroundColor3 = Color3.fromRGB(18, 18, 24),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, props))
	UI.cantos(f)
	return f
end

function UI.texto(props)
	return UI.novo("TextLabel", mesclar({
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}, props))
end

function UI.botao(props)
	local b = UI.novo("TextButton", mesclar({
		BackgroundColor3 = Color3.fromRGB(45, 120, 255),
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}, props))
	UI.cantos(b)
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
	local C = Config.Celular
	local i = C.icones[nome] or 0
	return UI.novo("ImageLabel", mesclar({
		BackgroundTransparency = 1,
		Image = C.folhaIcones,
		ImageRectOffset = Vector2.new((i % C.colunas) * C.celula, (i // C.colunas) * C.celula),
		ImageRectSize = Vector2.new(C.celula, C.celula),
		ScaleType = Enum.ScaleType.Fit,
	}, props))
end

-- troca o desenho de um ícone já criado com UI.icone
function UI.mudarIcone(imagem: ImageLabel, nome: string)
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
	local C = Config.Celular
	local i = C.icones[nome] or 0
	imagem.ImageRectOffset = Vector2.new((i % C.colunas) * C.celula, (i // C.colunas) * C.celula)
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
