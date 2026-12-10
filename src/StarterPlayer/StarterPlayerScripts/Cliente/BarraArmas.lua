--[[
	BARRA DE ARMAS (embaixo, no meio da tela) — substitui a barra padrão do Roblox.
	- 1º espaço = PUNHOS (tecla 1): guarda a arma e levanta a guarda para socar (Socos.alternarPunhos).
	- Depois, um espaço por arma, na ordem de Config.Armas (ordem): número, nome, FOTO da arma e munição (pente | reserva).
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

-- FOTO DA ARMA no espaço (ViewportFrame com a cópia do modelo, de lado, cano para a direita).
-- O molde de cada arma é guardado na 1ª vez que ela aparece e refeito quando ela vai para a mão: na mochila o Roblox
-- não atualiza as peças soldadas, então uma arma que já foi sacada pode estar "desmontada" ali (por isso o cache).
local moldes: { [string]: Model } = {}
local function montarMolde(tool: Tool): Model?
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		return nil
	end
	local m = Instance.new("Model")
	local function por(p: BasePart)
		if p.Transparency >= 1 then
			return
		end
		local c = p:Clone()
		for _, d in c:GetDescendants() do
			if not (d:IsA("SpecialMesh") or d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture")) then
				d:Destroy()
			end
		end
		c.Anchored = true
		c.CFrame = handle.CFrame:ToObjectSpace(p.CFrame)
		c.Parent = m
	end
	local modelo = tool:FindFirstChild("Modelo")
	if modelo and modelo:IsA("BasePart") then
		por(modelo)
	else
		por(handle)
	end
	for _, nome in { "PecasModelo", "Acessorios" } do
		local pasta = tool:FindFirstChild(nome)
		for _, p in (if pasta then pasta:GetChildren() else {}) do
			if p:IsA("BasePart") then
				por(p)
			end
		end
	end
	return if #m:GetChildren() > 0 then m else nil
end
local function molde(tool: Tool): Model?
	local id = tool:GetAttribute("Arma") or tool.Name
	local naMao = player.Character ~= nil and tool.Parent == player.Character
	if naMao or not moldes[id] then
		local novo = montarMolde(tool)
		if novo then
			moldes[id] = novo
		end
	end
	return moldes[id]
end
local function fotoArma(tool: Tool, largura: number, altura: number, props): ViewportFrame?
	local m = molde(tool)
	if not m then
		return nil
	end
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(175, 178, 190)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.3)
	vp.Size = UDim2.fromOffset(largura, altura)
	for k, v in props do
		(vp :: any)[k] = v
	end
	local copia = m:Clone()
	copia.Parent = vp
	local cf, tam = copia:GetBoundingBox()
	-- de lado: câmera no +X olhando para −X (o −Z do Handle, onde fica o cano, aparece à direita)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 20
	local tv = math.tan(math.rad(cam.FieldOfView / 2))
	local caixa = cf:VectorToWorldSpace(tam)
	local L, H = math.max(math.abs(caixa.Z), 0.1), math.max(math.abs(caixa.Y), 0.1)
	local dist = math.max((L / 2) / (tv * largura / altura), (H / 2) / tv) * 1.12 + math.abs(caixa.X) / 2
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(dist, 0, 0), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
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
		Name = "BarraArmas", Size = UDim2.fromOffset(0, 76), Position = UDim2.new(if UI.compacto() then 0.4 else 0.5, 0, 1, -14), -- (celular: mais à esquerda, longe dos botões de toque)
		AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Parent = gui,
	})
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5),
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
			-- na moto/bicicleta a barra continua: dá para sacar a arma e atirar pilotando (Config.TiroVeiculo)
			dirigindo = not Config.TiroVeiculo.tipos[hum.SeatPart:GetAttribute("Pose") or ""]
		end
		barra.Visible = not dirigindo

		-- PUNHOS (tecla 1)
		local punhos = Socos.guarda() and not (player.Character and player.Character:FindFirstChildOfClass("Tool"))
		local slotPunhos = UI.novo("TextButton", {
			Size = UDim2.fromOffset(70, 74), BackgroundColor3 = if punhos then Color3.fromRGB(64, 54, 18) else UI.CORES.painel,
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
			Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(4, 56), Text = "PUNHOS", TextScaled = false,
			TextSize = 11, Font = Enum.Font.GothamBlack,
			TextColor3 = if punhos then AMARELO else UI.CORES.texto, Parent = slotPunhos,
		})
		UI.texto({
			Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 24), Text = "👊", TextScaled = false, TextSize = 26,
			Font = Enum.Font.GothamBold, Parent = slotPunhos,
		})
		slotPunhos.MouseButton1Click:Connect(Socos.alternarPunhos)

		for i, tool in atuais do
			local naMao = tool.Parent == player.Character
			-- COR DA RARIDADE no espaço inteiro (comum verde, raro azul, épico roxo, lendário laranja): fundo puxado para a
			-- cor, borda e brilho atrás da foto. Na mão: borda amarela grossa.
			local rar = Config.Raridades[tool:GetAttribute("Raridade") or "comum"] or Config.Raridades.comum
			local slot = UI.novo("TextButton", {
				Name = "Slot_" .. tostring(tool:GetAttribute("Arma") or tool.Name), -- (a seta do tutorial procura pelo nome)
				Size = UDim2.fromOffset(100, 74), BackgroundColor3 = UI.CORES.painel:Lerp(rar.cor, if naMao then 0.42 else 0.28),
				BackgroundTransparency = if naMao then 0.02 else 0.12, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = barra,
			})
			UI.cantos(slot, 12)
			UI.borda(slot, if naMao then AMARELO else rar.cor, if naMao then 0 else 0.25, if naMao then 3 else 1.5)
			local fundoFoto = UI.novo("Frame", {
				Size = UDim2.new(1, -8, 0, 40), Position = UDim2.fromOffset(4, 24), BackgroundColor3 = rar.cor,
				BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = slot,
			})
			UI.cantos(fundoFoto, 8)
			UI.novo("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1),
				}),
				Parent = fundoFoto,
			})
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
				TextColor3 = if naMao then AMARELO else UI.CORES.texto, Parent = slot,
			})
			-- arma ALUGADA (loja de Robux): quanto falta, pelo fim que o servidor gravou na arma (atributo VenceEm)
			local fim = tool:GetAttribute("VenceEm")
			if typeof(fim) == "number" then
				local resta = math.max(0, fim - math.floor(workspace:GetServerTimeNow()))
				local curto = if resta >= 86400 then ("⏳%dd"):format(resta // 86400)
					elseif resta >= 3600 then ("⏳%dh"):format(resta // 3600)
					else ("⏳%dm"):format(math.max(1, resta // 60))
				UI.texto({
					Size = UDim2.fromOffset(44, 14), Position = UDim2.new(1, -48, 0, 57), Text = curto, TextScaled = false, TextSize = 11,
					Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = AMARELO, Parent = slot,
				})
			end
			-- foto da arma no meio do espaço
			fotoArma(tool, 92, 32, { Position = UDim2.fromOffset(4, 25), ZIndex = 2, Parent = slot })
			local municao = textoMunicao(tool)
			if municao then
				UI.icone("fogo", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(8, 58), ImageColor3 = UI.CORES.cinza, Parent = slot })
				rotulosMunicao[tool] = UI.texto({
					Size = UDim2.new(1, -30, 0, 14), Position = UDim2.fromOffset(24, 57), Text = municao, TextScaled = false, TextSize = 12,
					Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 204, 220), Parent = slot,
				})
			end
			-- DURABILIDADE (Config.Durabilidade): barrinha embaixo do espaço; vermelha quando está acabando ou quebrada
			if tool:GetAttribute("Durabilidade") ~= nil then
				local fundoDur = UI.novo("Frame", {
					Size = UDim2.new(1, -16, 0, 3), Position = UDim2.new(0, 8, 1, -4), BackgroundColor3 = Color3.fromRGB(20, 20, 26),
					BorderSizePixel = 0, ZIndex = 3, Parent = slot,
				})
				local barraDur = UI.novo("Frame", { BorderSizePixel = 0, ZIndex = 3, Parent = fundoDur })
				local quebrada = UI.texto({
					Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 32), Text = "🔧 QUEBRADA", TextScaled = false,
					TextSize = 12, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 90, 90), ZIndex = 4, Parent = slot,
				})
				local function atualizarDur()
					local f = math.clamp(tool:GetAttribute("Durabilidade") or 1, 0, 1)
					barraDur.Size = UDim2.fromScale(f, 1)
					barraDur.BackgroundColor3 = if f <= Config.Durabilidade.aviso then Color3.fromRGB(235, 70, 60)
						elseif f <= 0.5 then Color3.fromRGB(240, 190, 60) else Color3.fromRGB(110, 220, 120)
					quebrada.Visible = tool:GetAttribute("Quebrada") == true
				end
				atualizarDur()
				local con = tool:GetAttributeChangedSignal("Durabilidade"):Connect(atualizarDur)
				slot.Destroying:Connect(function()
					con:Disconnect()
				end)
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
