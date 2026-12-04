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

	-- SOBE MEIO-FIO: entre o chão dos terrenos (0), o asfalto (0,4) e a calçada (0,6) há degraus que a roda física não
	-- sobe sozinha (o carro travava). Quem dirige simula a física (dono da rede), então é aqui: se a roda da frente
	-- (no sentido em que o carro anda) encosta num degrau baixo, o carro dá um pulinho do tamanho do degrau.
	-- Testado (04/12): Sedã Velho (o de menos força) subiu/desceu a calçada em 8 de 8 trechos; antes travava.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ultimoPulo = 0
	RunService.PreSimulation:Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local assento = hum and hum.SeatPart
		if not (assento and assento:IsA("VehicleSeat")) or os.clock() - ultimoPulo < 0.3 then
			return
		end
		local modelo = assento.Parent
		local chassi = modelo and modelo:FindFirstChild("Chassi")
		-- sentido em que o motor está empurrando (o servidor escreve no motor das rodas; SINAL_MOTOR = −1 no Veiculos.lua)
		local roda1 = modelo and modelo:FindFirstChild("Roda1")
		local motor = roda1 and roda1:FindFirstChildOfClass("HingeConstraint")
		local acel = if motor and math.abs(motor.AngularVelocity) > 0.5 then -math.sign(motor.AngularVelocity) else 0
		if not chassi or acel == 0 then
			return
		end
		local frente = chassi.CFrame.LookVector * Vector3.new(1, 0, 1)
		if frente.Magnitude < 0.5 then
			return
		end
		local dir = frente.Unit * (if acel > 0 then 1 else -1)
		local filtro = { modelo }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(filtro, p.Character)
			end
		end
		params.FilterDescendantsInstances = filtro
		-- todas as rodas: depois que a da frente sobe, a de trás encosta no mesmo degrau
		for i = 1, 4 do
			local roda = modelo:FindFirstChild("Roda" .. i)
			if roda then
				local raio = roda.Size.Y / 2
				local baixo = roda.Position.Y - raio -- onde a roda encosta no chão
				local origem = Vector3.new(roda.Position.X, baixo + 0.12, roda.Position.Z)
				local bate = workspace:Raycast(origem, dir * (raio + 0.7), params)
				if bate and bate.Normal.Y < 0.6 then
					-- altura do degrau: raio de cima, um pouco depois da borda
					local cima = Vector3.new(bate.Position.X, baixo + raio * 2, bate.Position.Z) + dir * 0.3
					local topo = workspace:Raycast(cima, Vector3.new(0, -raio * 2, 0), params)
					local h = if topo then topo.Position.Y - baixo else math.huge
					if h > 0.08 and h < math.min(1.4, raio * 1.1) then
						local v = chassi.AssemblyLinearVelocity
						local vy = math.sqrt(2 * workspace.Gravity * (h + 0.2))
						local horizontal = Vector3.new(v.X, 0, v.Z)
						if horizontal:Dot(dir) < 10 then
							horizontal += dir * (10 - horizontal:Dot(dir))
						end
						chassi.AssemblyLinearVelocity = horizontal + Vector3.new(0, math.max(v.Y, vy), 0)
						ultimoPulo = os.clock()
						break
					end
				end
			end
		end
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
