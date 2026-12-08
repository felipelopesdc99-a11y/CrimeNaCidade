--[[
	GRADE DE ITENS estilo "inventário de quadradinhos" (pedido do Felipe, 04/12/2026: "igual um inventário tipo
	minecraft, onde aparece os quadrados e o ícone do item, dinheiro sujo aparece também, stackado de 5 em 5 mil").
	Usada pelo app 🎒 Mochila do celular (InventarioUI) e pode ser usada por outras janelas (mochila do chão).

	GradeItens.slotsDoInventario(dados, sujo) → lista de quadrados, na ordem: sujo, armas, munição, utilitários,
	  consumíveis, roubados, peixes, ferramentas, acessórios. `dados` = o que o remote "Inventario" manda
	  ({ itens, armas, raridades, vence }); `sujo` = dinheiro sujo (vira pilhas de Config.Mochila.pilhaSujo).
	  Cada quadrado: { chave, tipo = "sujo"|"arma"|"item", id, qtd, valor, raridade, nome, emoji, canto, vence }
	GradeItens.criar(pai, slots, op) → Frame com a grade. op = { colunas, tamanho, espaco, minimo, selecionado,
	  aoTocar = function(slot), LayoutOrder, Size, Position }. Completa a última fileira com quadrados vazios.
	GradeItens.icone(slot, pai, tamanho) → ícone do item (desenho da folha IconesItens; sem desenho: foto 3D da arma ou emoji).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local IconesItens = require(ReplicatedStorage:WaitForChild("IconesItens"))

local player = Players.LocalPlayer
local C = UI.CORES
local M = Config.Mochila

local GradeItens = {}

-- ordem dos grupos na grade (o que não estiver aqui vai para o fim)
local ORDEM_TIPO = { municao = 1, utilitario = 2, consumivel = 3, roubado = 4, peixe = 5, ferramenta = 6, acessorio = 7 }

-- "$5 mil", "$2.300", "$12,5 mil" (curto para caber no canto do quadrado)
function GradeItens.dinheiroCurto(n: number): string
	if n >= 1000 and n % 1000 == 0 then
		return ("$%d mil"):format(n // 1000)
	elseif n >= 10000 then
		return ("$%s mil"):format((("%.1f"):format(n / 1000)):gsub("%.", ","))
	end
	return UI.dinheiro(n)
end

function GradeItens.slotsDoInventario(dados, sujo: number?)
	dados = dados or {}
	local itens, raridades = dados.itens or {}, dados.raridades or {}
	local slots = {}
	-- DINHEIRO SUJO em pilhas
	local resto = math.floor(sujo or 0)
	local n = 0
	while resto > 0 do
		n += 1
		local valor = math.min(resto, M.pilhaSujo)
		resto -= valor
		table.insert(slots, {
			chave = "sujo" .. n, tipo = "sujo", id = "sujo", qtd = 1, valor = valor, indice = n,
			nome = "Dinheiro sujo", emoji = "💵", canto = GradeItens.dinheiroCurto(valor),
		})
	end
	for _, s in slots do
		s.pilhas = n
	end
	-- ARMAS
	local armas = table.clone(dados.armas or {})
	table.sort(armas, function(a, b)
		return (Config.Armas[a] and Config.Armas[a].ordem or 99) < (Config.Armas[b] and Config.Armas[b].ordem or 99)
	end)
	for _, nome in armas do
		local info = Config.Armas[nome]
		if info then
			table.insert(slots, {
				chave = "arma:" .. nome, tipo = "arma", id = nome, qtd = 1, raridade = raridades[nome] or "comum",
				nome = info.nome or nome, emoji = if info.tipo == "branca" then "🔪" else "🔫",
				vence = dados.vence and dados.vence[nome],
			})
		end
	end
	-- ITENS (um quadrado por tipo de item, com a quantidade no canto)
	local ids = {}
	for id, q in itens do
		if Config.Itens[id] and q > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local ia, ib = Config.Itens[a], Config.Itens[b]
		local ta, tb = ORDEM_TIPO[ia.tipo] or 99, ORDEM_TIPO[ib.tipo] or 99
		if ta ~= tb then
			return ta < tb
		end
		return (ia.ordem or 0) < (ib.ordem or 0)
	end)
	for _, id in ids do
		local info, q = Config.Itens[id], itens[id]
		table.insert(slots, {
			chave = "item:" .. id, tipo = "item", id = id, qtd = q, raridade = raridades[id] or info.raridade or "comum",
			nome = info.nome, emoji = info.emoji or "📦", canto = if q > 1 then "x" .. q else nil, itemTipo = info.tipo,
		})
	end
	return slots
end

-- FOTO DA ARMA (cópia do modelo da ferramenta, de lado, cano para a direita), igual à barra de armas.
-- Guarda o molde na 1ª vez: na mochila o Roblox nem sempre mantém as peças soldadas no lugar.
local moldes: { [string]: Model } = {}
local function acharFerramenta(nome: string): Tool?
	for _, pasta in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		local t = pasta and pasta:FindFirstChild(nome)
		if t and t:IsA("Tool") then
			return t
		end
	end
	return nil
end
local function molde(nome: string): Model?
	local tool = acharFerramenta(nome)
	local naMao = tool ~= nil and tool.Parent == player.Character
	if moldes[nome] and not naMao then
		return moldes[nome]
	end
	local handle = tool and tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		return moldes[nome]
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
	por(if modelo and modelo:IsA("BasePart") then modelo else handle)
	for _, pasta in { "PecasModelo", "Acessorios" } do
		local f = tool:FindFirstChild(pasta)
		for _, p in (if f then f:GetChildren() else {}) do
			if p:IsA("BasePart") then
				por(p)
			end
		end
	end
	if #m:GetChildren() > 0 then
		moldes[nome] = m
	end
	return moldes[nome]
end
local function fotoArma(nome: string, tamanho: number, pai: Instance): ViewportFrame?
	local m = molde(nome)
	if not m then
		return nil
	end
	local vp = UI.novo("ViewportFrame", {
		Size = UDim2.fromOffset(tamanho, tamanho), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Ambient = Color3.fromRGB(175, 178, 190), LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, -0.3), Parent = pai,
	})
	local copia = m:Clone()
	copia.Parent = vp
	local cf, tam = copia:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 20
	local tv = math.tan(math.rad(cam.FieldOfView / 2))
	local caixa = cf:VectorToWorldSpace(tam)
	local L, H = math.max(math.abs(caixa.Z), 0.1), math.max(math.abs(caixa.Y), 0.1)
	-- a arma de lado, em diagonal no quadrado (como nos inventários de jogo)
	local dist = math.max(L / 2, H / 2) / tv * 1.05 + math.abs(caixa.X) / 2
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(dist, 0, 0), cf.Position) * CFrame.Angles(0, 0, math.rad(-35))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

function GradeItens.icone(slot, pai: Instance, tamanho: number)
	-- arma: foto 3D do modelo de verdade (08/12/2026, armas realistas novas); senão o desenho da folha de ícones
	-- (Felipe, 05/12: "melhora os ícones dos itens") ou o emoji
	if slot.tipo == "arma" and fotoArma(slot.id, tamanho, pai) then
		return
	end
	local img = UI.novo("ImageLabel", {
		Size = UDim2.fromOffset(tamanho, tamanho), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Parent = pai,
	})
	if IconesItens.aplicar(img, slot.id) then
		return
	end
	img:Destroy()
	UI.texto({
		Size = UDim2.fromOffset(tamanho, tamanho), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Text = slot.emoji or "📦", TextScaled = false, TextSize = math.floor(tamanho * 0.6), Parent = pai,
	})
end

function GradeItens.corRaridade(r: string?): Color3?
	local info = r and Config.Raridades[r]
	return info and info.cor
end

function GradeItens.criar(pai: Instance, slots, op)
	op = op or {}
	local colunas = op.colunas or M.colunas
	local tam = op.tamanho or M.tamanho
	local espaco = op.espaco or M.espaco
	local grade = UI.novo("Frame", {
		Name = "GradeItens", Size = op.Size or UDim2.new(1, -6, 0, 0), Position = op.Position or UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = op.LayoutOrder or 0, Parent = pai,
	})
	UI.novo("UIGridLayout", {
		CellSize = UDim2.fromOffset(tam, tam), CellPadding = UDim2.fromOffset(espaco, espaco),
		FillDirectionMaxCells = colunas, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = grade,
	})
	local total = math.max(#slots, op.minimo or M.minimo)
	total = math.ceil(total / colunas) * colunas -- completa a fileira
	for i = 1, total do
		local s = slots[i]
		local cor = s and GradeItens.corRaridade(s.raridade)
		local escolhido = s ~= nil and s.chave == op.selecionado
		local q = UI.novo(if s then "TextButton" else "Frame", {
			Name = if s then s.chave else "Vazio", BackgroundColor3 = if escolhido then Color3.fromRGB(70, 74, 100) else C.linha,
			BackgroundTransparency = if s then 0.05 else 0.55, BorderSizePixel = 0, LayoutOrder = i, Parent = grade,
		})
		if s then
			(q :: TextButton).Text = ""
			;(q :: TextButton).AutoButtonColor = true
		end
		UI.cantos(q, 9)
		UI.novo("UIStroke", {
			Color = if escolhido then C.amarelo elseif s and s.tipo == "sujo" then Color3.fromRGB(120, 200, 110) else (cor or C.borda),
			Thickness = if escolhido then 2.5 else if cor then 1.6 else 1, Transparency = if s then 0.1 else 0.6,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = q,
		})
		if not s then
			continue
		end
		if cor then -- brilho da raridade vindo de baixo
			local tinta = UI.novo("Frame", {
				Size = UDim2.fromScale(1, 0.55), Position = UDim2.fromScale(0, 0.45), BackgroundColor3 = cor,
				BackgroundTransparency = 0.72, BorderSizePixel = 0, Parent = q,
			})
			UI.cantos(tinta, 9)
			UI.novo("UIGradient", {
				Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = tinta,
			})
		end
		GradeItens.icone(s, q, math.floor(tam * 0.8))
		if s.canto then -- quantidade no canto de baixo
			UI.texto({
				Size = UDim2.new(1, -6, 0, 15), Position = UDim2.new(0, 3, 1, -16), Text = s.canto, TextScaled = false,
				TextSize = if #s.canto > 6 then 11 else 13, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2,
				TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = q,
			})
		end
		if s.vence then -- alugada (loja de Robux)
			UI.texto({
				Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 2), Text = "⏳", TextScaled = false, TextSize = 13,
				ZIndex = 3, Parent = q,
			})
		end
		if s.instalado then -- acessório que está numa arma
			UI.texto({
				Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -20, 0, 2), Text = "✔", TextScaled = false, TextSize = 13,
				TextColor3 = C.verde, ZIndex = 3, Parent = q,
			})
		end
		if op.aoTocar then
			(q :: TextButton).MouseButton1Click:Connect(function()
				op.aoTocar(s)
			end)
		end
	end
	return grade
end

return GradeItens
