--[[
	ALERTAS DE ASSALTO (tela)
	- Faixa vermelha piscando no topo: "🚨 ALARME: JOALHERIA".
	- Marcador 🚨 no local do crime, visível através das paredes, com a distância em metros,
	  durante 1 minuto — dá para correr até lá e emboscar quem está roubando.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local AlertasCliente = {}

local STUDS_POR_METRO = 3.57 -- escala aproximada do Roblox

local function criarMarcador(info)
	local ancora = Instance.new("Part")
	ancora.Name = "MarcadorAlerta"
	ancora.Anchored = true
	ancora.CanCollide = false
	ancora.CanQuery = false
	ancora.CanTouch = false
	ancora.Transparency = 1
	ancora.Size = Vector3.new(1, 1, 1)
	ancora.Position = info.posicao + Vector3.new(0, 12, 0)
	ancora.Parent = workspace.CurrentCamera

	local marca = Instance.new("BillboardGui")
	marca.Size = UDim2.fromOffset(170, 54)
	marca.AlwaysOnTop = true
	marca.LightInfluence = 0
	marca.MaxDistance = math.huge
	marca.Adornee = ancora
	marca.Parent = player:WaitForChild("PlayerGui")

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.fromRGB(170, 20, 20)
	fundo.BackgroundTransparency = 0.15
	fundo.BorderSizePixel = 0
	fundo.Parent = marca
	UI.cantos(fundo, 10)
	local titulo = Instance.new("TextLabel")
	titulo.Size = UDim2.new(1, -8, 0.58, 0)
	titulo.Position = UDim2.fromOffset(4, 2)
	titulo.BackgroundTransparency = 1
	titulo.Font = Enum.Font.GothamBlack
	titulo.TextScaled = true
	titulo.TextColor3 = Color3.new(1, 1, 1)
	titulo.Text = "🚨 " .. info.titulo
	titulo.Parent = fundo
	local distancia = Instance.new("TextLabel")
	distancia.Size = UDim2.new(1, -8, 0.38, 0)
	distancia.Position = UDim2.new(0, 4, 0.6, 0)
	distancia.BackgroundTransparency = 1
	distancia.Font = Enum.Font.GothamBold
	distancia.TextScaled = true
	distancia.TextColor3 = Color3.fromRGB(255, 220, 220)
	distancia.Text = ""
	distancia.Parent = fundo

	local fim = os.clock() + (info.duracao or 60)
	task.spawn(function()
		while os.clock() < fim and ancora.Parent do
			local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if raiz then
				local metros = (raiz.Position - info.posicao).Magnitude / STUDS_POR_METRO
				distancia.Text = ("%d m · %ds"):format(math.floor(metros), math.ceil(fim - os.clock()))
			end
			task.wait(0.5)
		end
		marca:Destroy()
		ancora:Destroy()
	end)
end

function AlertasCliente.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	-- faixa no topo da tela
	local faixa = UI.novo("Frame", {
		Name = "FaixaAlerta", Size = UDim2.fromOffset(480, 66), Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(190, 25, 25), BorderSizePixel = 0,
		Visible = false, ZIndex = 9, Parent = gui,
	})
	UI.cantos(faixa, 12)
	UI.novo("UIStroke", { Color = Color3.fromRGB(255, 120, 120), Thickness = 2, Parent = faixa })
	local tituloFaixa = UI.texto({ Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 4), Text = "", Font = Enum.Font.GothamBlack, Parent = faixa })
	local textoFaixa = UI.texto({
		Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 40), Text = "", Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(255, 225, 225), Parent = faixa,
	})

	local contador = 0
	remotes:WaitForChild("Alerta").OnClientEvent:Connect(function(info)
		if typeof(info) ~= "table" or typeof(info.posicao) ~= "Vector3" then
			return
		end
		contador += 1
		local meu = contador
		tituloFaixa.Text = "🚨 ALARME: " .. tostring(info.titulo)
		textoFaixa.Text = tostring(info.texto) .. " · siga o marcador vermelho"
		faixa.Visible = true
		-- pisca algumas vezes
		task.spawn(function()
			for _ = 1, 6 do
				if meu ~= contador then
					return
				end
				TweenService:Create(faixa, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()
				task.wait(0.3)
				TweenService:Create(faixa, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
				task.wait(0.3)
			end
			task.wait(3)
			if meu == contador then
				faixa.Visible = false
			end
		end)
		criarMarcador(info)
	end)
end

return AlertasCliente
