-- Destaca o objetivo do trabalho (carro a abastecer, mesa a servir) e só mostra o "E" nele.
-- Também mostra o aviso grande de "SUBIU DE NÍVEL" das profissões (atributos Nivel_<Trabalho> do Habilidades.lua).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local TrabalhoCliente = {}

-- AVISO DE SUBIR DE NÍVEL ---------------------------------------------------
local fila = {}
local mostrando = false

local function mostrarAviso(trabalho: string, antes: number, depois: number)
	local H = Config.Habilidades
	local gui = UI.novo("ScreenGui", {
		Name = "AvisoProfissao", ResetOnSpawn = false, DisplayOrder = 30, IgnoreGuiInset = true,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local cartao = UI.painel({
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.fromOffset(420, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.CORES.fundo, BackgroundTransparency = 0.08, Parent = gui,
	})
	UI.borda(cartao, UI.CORES.amarelo, 0.1, 2)
	UI.novo("UIPadding", {
		PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16), Parent = cartao,
	})
	UI.novo("UIListLayout", {
		Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = cartao,
	})
	local escala = UI.novo("UIScale", { Scale = 0.6, Parent = cartao })
	local n = 0
	local function texto(t: string, tam: number, cor: Color3, fonte: Enum.Font?)
		n += 1
		return UI.texto({
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = t, TextScaled = false,
			TextSize = tam, TextWrapped = true, TextColor3 = cor, Font = fonte or Enum.Font.GothamBold, LayoutOrder = n,
			Parent = cartao,
		})
	end
	texto("⭐ SUBIU DE NÍVEL! ⭐", 26, UI.CORES.amarelo, Enum.Font.GothamBlack)
	texto(("%s · nível %d"):format(H.nomes[trabalho] or trabalho, depois), 20, UI.CORES.texto)
	if Niveis.titulo(depois) ~= Niveis.titulo(antes) then
		texto(("🏅 Novo título: %s"):format(string.upper(Niveis.titulo(depois))), 18, UI.CORES.laranja, Enum.Font.GothamBlack)
	end
	local bonus = math.floor((Niveis.bonusPagamento(depois) - 1) * 100 + 0.5)
	local rapido = math.floor((1 - Niveis.fatorTempo(depois)) * 100 + 0.5)
	texto(("💰 +%d%% de pagamento · ⏱ %d%% mais rápido"):format(bonus, rapido), 15, UI.CORES.cinza, Enum.Font.GothamMedium)
	for _, m in Niveis.marcosEntre(trabalho, antes, depois) do
		texto("NOVO BÔNUS: " .. Niveis.textoBonus(m.tipo, m.valor), 16, UI.CORES.verde)
	end
	TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.wait(H.avisoDuracao or 4.5)
	TweenService:Create(escala, TweenInfo.new(0.25), { Scale = 0 }):Play()
	task.wait(0.3)
	gui:Destroy()
end

local function proximoAviso()
	if mostrando then
		return
	end
	mostrando = true
	while #fila > 0 do
		local a = table.remove(fila, 1)
		pcall(mostrarAviso, a.trabalho, a.antes, a.depois)
	end
	mostrando = false
end

function TrabalhoCliente.iniciar()
	local destaque = Instance.new("Highlight")
	destaque.FillColor = Color3.fromRGB(255, 205, 70)
	destaque.FillTransparency = 0.6
	destaque.OutlineColor = Color3.fromRGB(255, 240, 160)
	destaque.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	destaque.Enabled = false
	destaque.Parent = workspace.CurrentCamera

	local seta = Instance.new("BillboardGui")
	seta.Size = UDim2.fromOffset(60, 60)
	seta.StudsOffset = Vector3.new(0, 4, 0)
	seta.AlwaysOnTop = true
	seta.Enabled = false
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = "⬇"
	texto.TextScaled = true
	texto.TextColor3 = Color3.fromRGB(255, 205, 70)
	texto.TextStrokeTransparency = 0.2
	texto.Parent = seta
	seta.Parent = player:WaitForChild("PlayerGui")

	local function atualizar()
		local objetivo = player:GetAttribute("Objetivo")
		local alvo = objetivo and workspace:FindFirstChild(objetivo, true)
		destaque.Adornee = alvo
		destaque.Enabled = alvo ~= nil
		seta.Adornee = alvo
		seta.Enabled = alvo ~= nil
		-- prompts "só do objetivo": aparecem apenas na peça certa
		for _, d in workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") and d:GetAttribute("SoObjetivo") then
				local peca = d.Parent
				if peca and peca:IsA("Attachment") then -- botão no "PontoBotao" (Trabalhos.criarPrompt)
					peca = peca.Parent
				end
				d.Enabled = peca ~= nil and peca.Name == objetivo
			end
		end
	end

	-- quanto maior o nível no trabalho, menos tempo segurando E
	local function ajustarTempos()
		for _, d in workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") and d:GetAttribute("Trabalho") then
				local nivel = player:GetAttribute("Nivel_" .. d:GetAttribute("Trabalho")) or 1
				d.HoldDuration = (d:GetAttribute("TempoBase") or d.HoldDuration) * Niveis.fatorTempo(nivel)
			end
		end
	end
	-- nível de cada profissão que a tela já conhece (o 1º valor, ao carregar o save, não mostra aviso)
	local conhecidos = {}
	for trabalho in Config.Habilidades.nomes do
		conhecidos[trabalho] = player:GetAttribute("Nivel_" .. trabalho)
	end
	player.AttributeChanged:Connect(function(nome)
		if nome:sub(1, 6) == "Nivel_" then
			ajustarTempos()
			local trabalho = nome:sub(7)
			local novo = player:GetAttribute(nome)
			local antes = conhecidos[trabalho]
			conhecidos[trabalho] = novo
			if antes and typeof(novo) == "number" and novo > antes then
				table.insert(fila, { trabalho = trabalho, antes = antes, depois = novo })
				task.spawn(proximoAviso)
			end
		end
	end)
	task.delay(3, ajustarTempos)

	player:GetAttributeChangedSignal("Objetivo"):Connect(atualizar)
	-- os prompts são criados pelo servidor logo no início; confere de novo depois de carregar
	task.delay(3, atualizar)
	atualizar()
end

return TrabalhoCliente
