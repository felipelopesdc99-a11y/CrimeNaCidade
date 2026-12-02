--[[
	BARRA DE ARMAS (embaixo, no meio da tela) — substitui a barra padrão do Roblox.
	- Um espaço por arma, na ordem de Config.Armas (ordem): número, nome e munição (pente | reserva).
	- Teclas 1 a 9 equipam; apertar o número da arma que está na mão guarda. Clicar no espaço também funciona.
	- A arma na mão fica destacada em amarelo.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local BarraArmas = {}

local TECLAS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
}
local AMARELO = Color3.fromRGB(255, 205, 70)

-- ferramentas do jogador (mochila + a que está na mão), em ordem
local function ferramentas(): { Tool }
	local lista = {}
	local function juntar(pai: Instance?)
		if not pai then
			return
		end
		for _, t in pai:GetChildren() do
			if t:IsA("Tool") then
				table.insert(lista, t)
			end
		end
	end
	juntar(player:FindFirstChild("Backpack"))
	juntar(player.Character)
	table.sort(lista, function(a, b)
		local ia = Config.Armas[a:GetAttribute("Arma") or ""]
		local ib = Config.Armas[b:GetAttribute("Arma") or ""]
		local oa = if ia then ia.ordem else 99
		local ob = if ib then ib.ordem else 99
		if oa ~= ob then
			return oa < ob
		end
		return a.Name < b.Name
	end)
	return lista
end

local function equiparOuGuardar(tool: Tool?)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not tool then
		return
	end
	if tool.Parent == player.Character then
		hum:UnequipTools()
	else
		hum:EquipTool(tool)
	end
end

function BarraArmas.iniciar(gui: ScreenGui)
	-- esconde a barra padrão do Roblox (as teclas agora são tratadas aqui)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)

	local barra = UI.novo("Frame", {
		Name = "BarraArmas", Size = UDim2.fromOffset(0, 62), Position = UDim2.new(0.5, 0, 1, -14),
		AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Parent = gui,
	})
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = barra,
	})

	local atuais: { Tool } = {}
	local rotulosMunicao = {} -- [Tool] = TextLabel
	local function textoMunicao(tool: Tool): string?
		local info = Config.Armas[tool:GetAttribute("Arma") or ""]
		if not info then
			return nil
		end
		local reserva = (InventarioUI.dados.itens or {})[info.municao] or 0
		return ("%d | %d"):format(tool:GetAttribute("Municao") or 0, reserva)
	end
	local function desenhar()
		table.clear(rotulosMunicao)
		for _, c in barra:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		atuais = ferramentas()
		local dirigindo = false
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
			dirigindo = true
		end
		barra.Visible = #atuais > 0 and not dirigindo
		for i, tool in atuais do
			local naMao = tool.Parent == player.Character
			local slot = UI.novo("TextButton", {
				Size = UDim2.fromOffset(96, 58), BackgroundColor3 = if naMao then Color3.fromRGB(70, 60, 20) else Color3.fromRGB(18, 18, 24),
				BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = barra,
			})
			UI.cantos(slot, 8)
			UI.novo("UIStroke", { Color = if naMao then AMARELO else Color3.fromRGB(80, 80, 95), Thickness = if naMao then 2 else 1, Parent = slot })
			UI.texto({
				Size = UDim2.fromOffset(18, 16), Position = UDim2.fromOffset(5, 3), Text = tostring(i),
				TextColor3 = AMARELO, TextXAlignment = Enum.TextXAlignment.Left, Parent = slot,
			})
			UI.texto({ Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 18), Text = tool.Name, Parent = slot })
			local municao = textoMunicao(tool)
			if municao then
				rotulosMunicao[tool] = UI.texto({
					Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(4, 39), Text = municao,
					Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(190, 190, 200), Parent = slot,
				})
			end
			slot.MouseButton1Click:Connect(function()
				equiparOuGuardar(tool)
			end)
		end
	end

	-- redesenha quando algo muda (arma entra/sai da mochila ou da mão, munição, inventário)
	local ligados = {}
	local function vigiar(pai: Instance?)
		if not pai or ligados[pai] then
			return
		end
		ligados[pai] = true
		pai.ChildAdded:Connect(desenhar)
		pai.ChildRemoved:Connect(desenhar)
	end
	local function aoPersonagem(personagem: Model)
		vigiar(player:WaitForChild("Backpack"))
		vigiar(personagem)
		local hum = personagem:WaitForChild("Humanoid") :: Humanoid
		hum:GetPropertyChangedSignal("SeatPart"):Connect(desenhar)
		task.defer(desenhar)
	end
	player.CharacterAdded:Connect(aoPersonagem)
	if player.Character then
		task.spawn(aoPersonagem, player.Character)
	end
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Inventario").OnClientEvent:Connect(function()
		task.defer(desenhar)
	end)
	task.spawn(function()
		while true do
			task.wait(0.25) -- a munição do pente muda a cada tiro
			for tool, rotulo in rotulosMunicao do
				rotulo.Text = textoMunicao(tool) or ""
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processado)
		if processado or UserInputService:GetFocusedTextBox() then
			return
		end
		local n = TECLAS[input.KeyCode]
		if n and atuais[n] then
			equiparOuGuardar(atuais[n])
		end
	end)
end

return BarraArmas
