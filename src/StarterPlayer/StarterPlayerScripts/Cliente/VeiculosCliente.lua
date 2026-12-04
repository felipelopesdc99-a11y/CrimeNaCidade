-- VELOCÍMETRO: aparece embaixo, no meio da tela, enquanto você dirige
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local VeiculosCliente = {}

function VeiculosCliente.iniciar(gui: ScreenGui)
	local painel = UI.painel({
		Name = "Velocimetro", Size = UDim2.fromOffset(220, 64), Position = UDim2.new(0.5, 0, 1, -24),
		AnchorPoint = Vector2.new(0.5, 1), Visible = false, Parent = gui,
	})
	local numero = UI.texto({
		Size = UDim2.new(1, -16, 0, 36), Position = UDim2.fromOffset(8, 4), Text = "0 km/h",
		Font = Enum.Font.GothamBlack, Parent = painel,
	})
	UI.texto({
		Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 42), Text = "W/S acelera · A/D vira · Espaço sai · N neon",
		TextScaled = false, TextSize = 11, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(170, 170, 185), Parent = painel,
	})

	-- L = tranca/destranca o seu veículo que está na rua (cadeado) · N = troca a cor do neon
	local evento = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Veiculo")
	local ultimoL = 0
	UserInputService.InputBegan:Connect(function(input, processado)
		local acao = if input.KeyCode == Enum.KeyCode.L then "trancar" elseif input.KeyCode == Enum.KeyCode.N then "neon" else nil
		if processado or not acao then
			return
		end
		if (player:GetAttribute("VeiculoAtivo") or "") == "" or os.clock() - ultimoL < 0.4 then
			return
		end
		ultimoL = os.clock()
		evento:FireServer(acao)
	end)

	RunService.RenderStepped:Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local assento = hum and hum.SeatPart
		if assento and assento:IsA("VehicleSeat") and hum.Health > 0 then
			painel.Visible = true
			-- 1 stud/s ≈ 1 km/h (1 stud = 0,28 m)
			local v = assento.AssemblyLinearVelocity
			numero.Text = ("%d km/h"):format(math.floor(Vector3.new(v.X, 0, v.Z).Magnitude + 0.5))
		else
			painel.Visible = false
		end
	end)
end

return VeiculosCliente
