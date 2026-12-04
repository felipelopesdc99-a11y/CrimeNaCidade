--[[
	DICA "MIRE PARA ACERTAR MAIS" (Config.Dicas.mira + Sistemas/Dicas.lua)
	Quem atira várias vezes SEM mirar (sem o botão direito) vê um cartão meio transparente dizendo que mirando o
	tiro é mais preciso. Só no primeiro dia de jogo e no máximo algumas vezes (o servidor liga o atributo
	"Dica_mira"); "Não mostrar mais" desliga para sempre (segure ALT para soltar o mouse e clicar).
	Só lê o clique do mouse: não mexe no tiro (ArmasCliente).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local C = UI.CORES
local D = Config.Dicas.mira

local DicaMira = {}

function DicaMira.iniciar(gui: ScreenGui)
	local remoto = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Dica")

	-- CARTÃO ------------------------------------------------------------------
	local cartao = UI.novo("CanvasGroup", {
		Name = "DicaMira", Size = UDim2.fromOffset(430, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(0.5, 0, 0.68, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.fundo,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 20, Parent = gui,
	})
	UI.cantos(cartao, 14)
	UI.borda(cartao, C.amarelo, 0.45, 1.5)
	UI.novo("UIPadding", {
		PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
		Parent = cartao,
	})
	UI.texto({
		Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 2), Text = "🎯", Parent = cartao,
	})
	local col = UI.novo("Frame", {
		Size = UDim2.new(1, -56, 0, 0), Position = UDim2.fromOffset(56, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Parent = cartao,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
	UI.texto({
		Size = UDim2.new(1, 0, 0, 20), Text = "MIRE PARA ACERTAR MAIS", TextScaled = false, TextSize = 17,
		Font = Enum.Font.GothamBlack, TextColor3 = C.amarelo, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = col,
	})
	UI.texto({
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextScaled = false, TextSize = 14, TextWrapped = true,
		Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2,
		Text = "Segure o BOTÃO DIREITO do mouse para mirar: o tiro fica bem mais preciso e com menos recuo. Atirando sem mirar as balas se espalham.",
		Parent = col,
	})
	local rodape = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 3, Parent = col })
	UI.texto({
		Size = UDim2.new(1, -150, 1, 0), TextScaled = false, TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = C.cinza,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "Segure ALT para clicar", Parent = rodape,
	})
	local naoMostrar = UI.novo("TextButton", {
		Size = UDim2.fromOffset(140, 30), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.linha, BackgroundTransparency = 0.2, Text = "Não mostrar mais", Font = Enum.Font.GothamBold,
		TextSize = 13, TextColor3 = C.texto, AutoButtonColor = true, Parent = rodape,
	})
	UI.cantos(naoMostrar, 8)

	local aberto = false
	local ultimaVez = -math.huge
	local function fechar()
		if not aberto then
			return
		end
		aberto = false
		local t = TweenService:Create(cartao, TweenInfo.new(0.35), { GroupTransparency = 1 })
		t:Play()
		t.Completed:Connect(function()
			if not aberto then
				cartao.Visible = false
			end
		end)
	end
	local function mostrar()
		aberto = true
		ultimaVez = os.clock()
		remoto:FireServer("vista", "mira")
		cartao.Visible = true
		cartao.GroupTransparency = 1
		TweenService:Create(cartao, TweenInfo.new(0.3), { GroupTransparency = 0 }):Play()
		local minha = ultimaVez
		task.delay(D.duracao, function()
			if ultimaVez == minha then
				fechar()
			end
		end)
	end
	naoMostrar.MouseButton1Click:Connect(function()
		remoto:FireServer("desligar", "mira")
		fechar()
	end)

	-- TIROS SEM MIRAR -----------------------------------------------------------
	local tiros = {}
	local function armaDeFogo(): boolean
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		if not tool or tool:GetAttribute("Branca") then
			return false
		end
		local info = Config.Armas[tool:GetAttribute("Arma")]
		return info ~= nil and info.tipo ~= "branca"
	end
	UserInputService.InputBegan:Connect(function(input, processado)
		if processado or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if player:GetAttribute("Dica_mira") ~= true or aberto or player:GetAttribute("UIAberta") then
			return
		end
		if player:GetAttribute("Mirando") == true or not armaDeFogo() then
			return
		end
		local agora = os.clock()
		table.insert(tiros, agora)
		while tiros[1] and agora - tiros[1] > D.janela do
			table.remove(tiros, 1)
		end
		if #tiros >= D.tiros and agora - ultimaVez > D.intervalo then
			table.clear(tiros)
			mostrar()
		end
	end)
end

return DicaMira
