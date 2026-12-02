-- HUD: dinheiro, bolsa, procurado, vida, colete, munição, avisos e cadeia
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local HUD = {}

local ESQ = Enum.TextXAlignment.Left
local DIR = Enum.TextXAlignment.Right

function HUD.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	-- STATUS (canto superior esquerdo)
	local status = UI.painel({
		Name = "Status", Size = UDim2.fromOffset(240, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(12, 12), Parent = gui,
	})
	UI.novo("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = status,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = status })
	local lblDinheiro = UI.texto({
		Size = UDim2.new(1, 0, 0, 28), Text = "🏦 Banco: $0", TextColor3 = Color3.fromRGB(120, 230, 120),
		TextXAlignment = ESQ, LayoutOrder = 1, Parent = status,
	})
	local lblBolsa = UI.texto({ Size = UDim2.new(1, 0, 0, 22), Text = "💵 Sujo: $0", TextXAlignment = ESQ, LayoutOrder = 2, Parent = status })
	UI.texto({
		Size = UDim2.new(1, 0, 0, 16), Text = "[I] ou [M] celular · ALT solta o mouse", Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(160, 160, 175),
		TextXAlignment = ESQ, LayoutOrder = 9, Parent = status,
	})
	local lblProtecao = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Text = "", TextColor3 = Color3.fromRGB(110, 200, 255),
		TextXAlignment = ESQ, LayoutOrder = 4, Visible = false, Parent = status,
	})

	task.spawn(function()
		local valor = player:WaitForChild("leaderstats"):WaitForChild("Banco")
		local function atualizar()
			lblDinheiro.Text = "🏦 Banco: " .. UI.dinheiro(valor.Value)
		end
		valor.Changed:Connect(atualizar)
		atualizar()
	end)

	local function atualizarAtributos()
		lblBolsa.Text = ("💵 Sujo: %s / %s"):format(
			UI.dinheiro(player:GetAttribute("Bolsa") or 0),
			UI.dinheiro(player:GetAttribute("MaxBolsa") or Config.Assalto.maxBolsa)
		)
	end
	player:GetAttributeChangedSignal("Bolsa"):Connect(atualizarAtributos)
	player:GetAttributeChangedSignal("MaxBolsa"):Connect(atualizarAtributos)

	-- MISSÃO ATUAL (resumo no painel; detalhes no celular)
	local lblMissao = UI.texto({
		Size = UDim2.new(1, 0, 0, 18), Text = "", Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(140, 190, 255),
		TextXAlignment = ESQ, LayoutOrder = 8, Parent = status,
	})
	local function atualizarMissao()
		local m = Config.Missoes[player:GetAttribute("MissaoIndice") or 1]
		local p = player:GetAttribute("MissaoProgresso") or 0
		lblMissao.Visible = m ~= nil
		if m then
			local prog = if m.meta >= 100 then ("$%d/$%d"):format(p, m.meta) else ("%d/%d"):format(p, m.meta)
			lblMissao.Text = ("📋 %s (%s)"):format(m.titulo, prog)
		end
	end
	player:GetAttributeChangedSignal("MissaoIndice"):Connect(atualizarMissao)
	player:GetAttributeChangedSignal("MissaoProgresso"):Connect(atualizarMissao)
	atualizarMissao()

	-- NÍVEL DO PERSONAGEM (no topo do painel)
	local lblNivel = UI.texto({
		Size = UDim2.new(1, 0, 0, 22), Text = "", TextColor3 = Color3.fromRGB(255, 205, 70),
		TextXAlignment = ESQ, LayoutOrder = -2, Parent = status,
	})
	local fundoXP = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0,
		LayoutOrder = -1, Parent = status,
	})
	local barraXP = UI.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 205, 70), BorderSizePixel = 0, Parent = fundoXP })
	local function atualizarNivel()
		local nivel = player:GetAttribute("NivelPersonagem") or 1
		local xp = player:GetAttribute("XPPersonagem") or 0
		local prox = player:GetAttribute("XPProxPersonagem") or 0
		local pct = math.floor(Niveis.bonusNivel(nivel, "vida") * 100 + 0.5)
		lblNivel.Text = ("⭐ Nível %d%s"):format(nivel, if pct > 0 then ("  ·  +%d%% vida/energia"):format(pct) else "")
		barraXP.Size = UDim2.fromScale(if prox > 0 then math.clamp(xp / prox, 0, 1) else 1, 1)
	end
	for _, nome in { "NivelPersonagem", "XPPersonagem", "XPProxPersonagem" } do
		player:GetAttributeChangedSignal(nome):Connect(atualizarNivel)
	end
	atualizarNivel()
	atualizarAtributos()

	-- VIDA E COLETE (canto inferior esquerdo)
	local barras = UI.painel({ Size = UDim2.fromOffset(260, 76), Position = UDim2.new(0, 12, 1, -88), Parent = gui })
	local function barra(y: number, cor: Color3)
		local fundo = UI.novo("Frame", {
			Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, y),
			BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0, Parent = barras,
		})
		UI.cantos(fundo, 6)
		local cheio = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = cor, BorderSizePixel = 0, Parent = fundo })
		UI.cantos(cheio, 6)
		local txt = UI.texto({ Size = UDim2.fromScale(1, 1), Text = "", Parent = fundo })
		return cheio, txt
	end
	local vidaCheia, vidaTxt = barra(7, Color3.fromRGB(220, 60, 60))
	local coleteCheio, coleteTxt = barra(29, Color3.fromRGB(80, 150, 255))
	local COR_ENERGIA, COR_CANSADO = Color3.fromRGB(240, 200, 50), Color3.fromRGB(200, 90, 40)
	local energiaCheia, energiaTxt = barra(51, COR_ENERGIA)

	-- MUNIÇÃO (canto inferior direito)
	local painelMunicao = UI.painel({ Size = UDim2.fromOffset(200, 70), Position = UDim2.new(1, -212, 1, -82), Visible = false, Parent = gui })
	local lblArma = UI.texto({
		Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 6), TextXAlignment = DIR,
		TextColor3 = Color3.fromRGB(180, 180, 190), Parent = painelMunicao,
	})
	local lblMunicao = UI.texto({ Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 30), TextXAlignment = DIR, Parent = painelMunicao })

	-- CADEIA (topo, centro)
	local lblObjetivo = UI.texto({
		Size = UDim2.fromOffset(420, 30), Position = UDim2.new(0.5, -210, 1, -130), Visible = false,
		TextColor3 = Color3.fromRGB(255, 220, 120), TextStrokeTransparency = 0.3, Parent = gui,
	})
	local function atualizarObjetivo()
		local t = player:GetAttribute("ObjetivoTexto")
		lblObjetivo.Visible = t ~= nil
		lblObjetivo.Text = t or ""
	end
	player:GetAttributeChangedSignal("ObjetivoTexto"):Connect(atualizarObjetivo)
	atualizarObjetivo()

	local lblCadeia = UI.texto({
		Size = UDim2.fromOffset(360, 40), Position = UDim2.new(0.5, -180, 0, 12), Visible = false,
		TextColor3 = Color3.fromRGB(255, 170, 60), TextStrokeTransparency = 0.3, Parent = gui,
	})

	RunService.RenderStepped:Connect(function()
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if hum then
			vidaCheia.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
			vidaTxt.Text = ("❤ %d"):format(math.max(0, math.ceil(hum.Health)))
		end
		local colete = player:GetAttribute("Colete") or 0
		coleteCheio.Size = UDim2.fromScale(math.clamp(colete / Config.Colete.protecao, 0, 1), 1)
		coleteTxt.Text = ("🛡 %d"):format(math.ceil(colete))

		local tool = personagem and personagem:FindFirstChildOfClass("Tool")
		local nome = tool and tool:GetAttribute("Arma")
		if nome and Config.Armas[nome] then
			painelMunicao.Visible = true
			lblArma.Text = nome
			if tool:GetAttribute("Recarregando") then
				lblMunicao.Text = "RECARREGANDO..."
				lblMunicao.TextColor3 = Color3.fromRGB(255, 205, 70)
			else
				local m = tool:GetAttribute("Municao") or 0
				local reserva = InventarioUI.dados.itens[Config.Armas[nome].municao] or 0
				lblMunicao.Text = ("%d | %d"):format(m, reserva) -- no pente | no inventário
				lblMunicao.TextColor3 = if m == 0 then Color3.fromRGB(255, 85, 85) else Color3.new(1, 1, 1)
			end
		else
			painelMunicao.Visible = false
		end

		local energia = player:GetAttribute("Energia") or Config.Movimento.energiaMax
		local energiaMax = player:GetAttribute("EnergiaMax") or Config.Movimento.energiaMax
		energiaCheia.Size = UDim2.fromScale(math.clamp(energia / energiaMax, 0, 1), 1)
		local piscar = os.clock() - (player:GetAttribute("SemEnergia") or 0) < 0.4
		energiaCheia.BackgroundColor3 = if player:GetAttribute("Cansado") or piscar then COR_CANSADO else COR_ENERGIA
		energiaTxt.Text = ("⚡ %d"):format(math.floor(energia))

		local protegidoAte = player:GetAttribute("ProtegidoAte")
		local restante = protegidoAte and protegidoAte - workspace:GetServerTimeNow()
		if restante and restante > 0 then
			lblProtecao.Visible = true
			lblProtecao.Text = ("🛡 Proteção: %d:%02d"):format(math.floor(restante / 60), math.floor(restante % 60))
		else
			lblProtecao.Visible = false
		end

		local soltura = player:GetAttribute("SolturaEm")
		if soltura then
			lblCadeia.Visible = true
			lblCadeia.Text = ("🔒 Você sai da cadeia em %ds"):format(math.max(0, math.ceil(soltura - workspace:GetServerTimeNow())))
		else
			lblCadeia.Visible = false
		end
	end)

	-- AVISOS (topo, centro)
	local avisos = UI.novo("Frame", {
		Size = UDim2.new(0, 440, 0, 220), Position = UDim2.new(0.5, -220, 0, 84), BackgroundTransparency = 1, Parent = gui,
	})
	UI.novo("UIListLayout", {
		Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = avisos,
	})
	local contador = 0
	remotes:WaitForChild("Notificar").OnClientEvent:Connect(function(texto, cor)
		contador += 1
		local aviso = UI.painel({ Size = UDim2.new(1, 0, 0, 36), LayoutOrder = contador, Parent = avisos })
		UI.texto({
			Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5),
			Text = texto, TextColor3 = cor or Color3.new(1, 1, 1), Parent = aviso,
		})
		task.delay(4, function()
			aviso:Destroy()
		end)
		local lista = {}
		for _, c in avisos:GetChildren() do
			if c:IsA("Frame") then
				table.insert(lista, c)
			end
		end
		if #lista > 4 then
			table.sort(lista, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)
			lista[1]:Destroy()
		end
	end)
end

return HUD
