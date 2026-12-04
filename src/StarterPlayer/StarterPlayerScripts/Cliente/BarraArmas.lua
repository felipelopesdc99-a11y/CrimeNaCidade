--[[
	BARRA DE ARMAS (embaixo, no meio da tela) — substitui a barra padrão do Roblox.
	- 1º espaço = PUNHOS (tecla 1): guarda a arma e levanta a guarda para socar (Socos.alternarPunhos).
	- Depois, um espaço por arma, na ordem de Config.Armas (ordem): número, nome e munição (pente | reserva).
	- Teclas 2 a 9 equipam; apertar o número da arma que está na mão guarda. Clicar no espaço também funciona.
	- A arma na mão (ou os punhos com a guarda levantada) fica destacada em amarelo.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)
local Socos = require(script.Parent.Socos)

local player = Players.LocalPlayer
local BarraArmas = {}

local TECLAS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
}
local AMARELO = Color3.fromRGB(255, 205, 70)
-- string.upper não mexe em letra acentuada ("Revólver" virava "REVóLVER")
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
local function maiusculas(s: string): string
	s = string.upper(s)
	for de, para in ACENTOS do
		s = string.gsub(s, de, para)
	end
	return s
end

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
	local naMao = player.Character and player.Character:FindFirstChildOfClass("Tool")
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
	-- no máximo 8 armas (teclas 2 a 9; a 1 é dos punhos). Quem tem mais armas pega as outras pelo app
	-- Mochila; a arma que está na mão sempre aparece (no último espaço, se for uma das de fora)
	if #lista > 8 then
		local visiveis = table.move(lista, 1, 8, 1, {})
		if naMao and not table.find(visiveis, naMao) then
			visiveis[8] = naMao
		end
		return visiveis
	end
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
		if info.tipo == "branca" then
			return "corpo a corpo"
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
		barra.Visible = not dirigindo

		-- PUNHOS (tecla 1)
		local punhos = Socos.guarda() and not (player.Character and player.Character:FindFirstChildOfClass("Tool"))
		local slotPunhos = UI.novo("TextButton", {
			Size = UDim2.fromOffset(84, 60), BackgroundColor3 = if punhos then Color3.fromRGB(64, 54, 18) else UI.CORES.painel,
			BackgroundTransparency = if punhos then 0.05 else 0.15, Text = "", AutoButtonColor = true, LayoutOrder = 0, Parent = barra,
		})
		UI.cantos(slotPunhos, 12)
		UI.borda(slotPunhos, if punhos then AMARELO else UI.CORES.borda, if punhos then 0 else 0.45, if punhos then 2 else 1)
		if punhos then
			UI.brilho(slotPunhos, 0.6)
		end
		local seloPunhos = UI.novo("Frame", {
			Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(6, 6),
			BackgroundColor3 = if punhos then AMARELO else UI.CORES.linha, Parent = slotPunhos,
		})
		UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seloPunhos })
		UI.texto({
			Size = UDim2.fromScale(1, 1), Text = "1", TextScaled = false, TextSize = 12, Font = Enum.Font.GothamBlack,
			TextColor3 = if punhos then Color3.fromRGB(50, 36, 0) else UI.CORES.cinza, Parent = seloPunhos,
		})
		UI.texto({
			Size = UDim2.new(1, -32, 0, 16), Position = UDim2.fromOffset(30, 8), Text = "PUNHOS", TextScaled = false,
			TextSize = 12, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if punhos then AMARELO else UI.CORES.texto, Parent = slotPunhos,
		})
		UI.texto({
			Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 30), Text = "👊", TextScaled = false, TextSize = 22,
			Font = Enum.Font.GothamBold, Parent = slotPunhos,
		})
		slotPunhos.MouseButton1Click:Connect(Socos.alternarPunhos)

		for i, tool in atuais do
			local naMao = tool.Parent == player.Character
			local r = tool:GetAttribute("Raridade")
			local rar = if r and r ~= "comum" then Config.Raridades[r] else nil
			local slot = UI.novo("TextButton", {
				Size = UDim2.fromOffset(104, 60), BackgroundColor3 = if naMao then Color3.fromRGB(64, 54, 18) else UI.CORES.painel,
				BackgroundTransparency = if naMao then 0.05 else 0.15, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = barra,
			})
			UI.cantos(slot, 12)
			UI.borda(slot, if naMao then AMARELO else UI.CORES.borda, if naMao then 0 else 0.45, if naMao then 2 else 1)
			if naMao then
				UI.brilho(slot, 0.6)
			end
			-- número da tecla num selo redondo
			local numero = UI.novo("Frame", {
				Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(6, 6),
				BackgroundColor3 = if naMao then AMARELO else UI.CORES.linha, Parent = slot,
			})
			UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = numero })
			UI.texto({
				Size = UDim2.fromScale(1, 1), Text = tostring(i + 1), TextScaled = false, TextSize = 12, Font = Enum.Font.GothamBlack,
				TextColor3 = if naMao then Color3.fromRGB(50, 36, 0) else UI.CORES.cinza, Parent = numero,
			})
			UI.texto({
				Size = UDim2.new(1, -32, 0, 16), Position = UDim2.fromOffset(30, 8), Text = maiusculas((Config.Armas[tool:GetAttribute("Arma") or ""] or {}).nome or tool.Name), TextScaled = false,
				TextSize = 12, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = if naMao then AMARELO elseif rar then rar.cor else UI.CORES.texto, Parent = slot,
			})
			if rar then
				-- faixinha da raridade embaixo do espaço (raro azul, épico roxo, lendário dourado)
				local faixa = UI.novo("Frame", {
					Size = UDim2.new(1, -24, 0, 3), Position = UDim2.new(0, 12, 1, -5), BackgroundColor3 = rar.cor, BorderSizePixel = 0, Parent = slot,
				})
				UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = faixa })
			end
			-- arma ALUGADA (loja de Robux): quanto falta, pelo fim que o servidor gravou na arma (atributo VenceEm)
			local fim = tool:GetAttribute("VenceEm")
			if typeof(fim) == "number" then
				local resta = math.max(0, fim - math.floor(workspace:GetServerTimeNow()))
				local curto = if resta >= 86400 then ("⏳%dd"):format(resta // 86400)
					elseif resta >= 3600 then ("⏳%dh"):format(resta // 3600)
					else ("⏳%dm"):format(math.max(1, resta // 60))
				UI.texto({
					Size = UDim2.fromOffset(44, 14), Position = UDim2.new(1, -48, 0, 37), Text = curto, TextScaled = false, TextSize = 11,
					Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = AMARELO, Parent = slot,
				})
			end
			local municao = textoMunicao(tool)
			if municao then
				UI.icone("fogo", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(8, 36), ImageColor3 = UI.CORES.cinza, Parent = slot })
				rotulosMunicao[tool] = UI.texto({
					Size = UDim2.new(1, -30, 0, 16), Position = UDim2.fromOffset(26, 35), Text = municao, TextScaled = false, TextSize = 14,
					Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 204, 220), Parent = slot,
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
		personagem:GetAttributeChangedSignal("Guarda"):Connect(desenhar)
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
		if n == 1 then
			Socos.alternarPunhos()
		elseif n and atuais[n - 1] then
			equiparOuGuardar(atuais[n - 1])
		end
	end)
end

return BarraArmas
