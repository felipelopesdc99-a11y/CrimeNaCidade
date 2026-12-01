-- Tela inicial: por enquanto todo mundo é criminoso, então é só um botão "Jogar".
-- (Quando a polícia NPC entrar, nada muda aqui: policiais serão NPCs, não jogadores.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local Menu = {}

-- posição da câmera enquanto o jogador está na tela inicial (vista da cidade)
local CAMERA_MENU = CFrame.lookAt(Vector3.new(140, 110, 170), Vector3.new(0, 0, -30))

function Menu.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local entrar = remotes:WaitForChild("EscolherTime")

	local fundo = UI.novo("Frame", {
		Name = "TelaInicial", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4, ZIndex = 10, Parent = gui,
	})
	local caixa = UI.painel({
		Size = UDim2.fromOffset(480, 300), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Parent = fundo,
	})
	UI.texto({ Size = UDim2.new(1, -40, 0, 46), Position = UDim2.fromOffset(20, 20), Text = "BEM-VINDO À CIDADE", Font = Enum.Font.GothamBlack, Parent = caixa })
	UI.texto({
		Size = UDim2.new(1, -40, 0, 66), Position = UDim2.fromOffset(20, 74), Font = Enum.Font.Gotham,
		TextScaled = false, TextSize = 17, TextWrapped = true, TextColor3 = Color3.fromRGB(200, 200, 210),
		Text = ("Aqui todo mundo é criminoso. Você entra com %d minutos de proteção; depois disso, tudo que carrega pode ser roubado.")
			:format(Config.Protecao.duracao // 60),
		Parent = caixa,
	})
	local jogar = UI.botao({
		Size = UDim2.new(1, -80, 0, 80), Position = UDim2.new(0, 40, 0, 170),
		BackgroundColor3 = Color3.fromRGB(200, 45, 45), Text = "🦹 JOGAR", Parent = caixa,
	})

	local camera = workspace.CurrentCamera
	if not player.Character then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CAMERA_MENU
	end

	player.CharacterAdded:Connect(function(personagem)
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = personagem:WaitForChild("Humanoid")
	end)

	jogar.MouseButton1Click:Connect(function()
		entrar:FireServer()
	end)
	entrar.OnClientEvent:Connect(function(ok)
		if ok then
			fundo.Visible = false
		end
	end)
end

return Menu
