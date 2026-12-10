--[[
	IMÓVEIS (lado do jogador) — Bairro Nobre (servidor: Sistemas/Imoveis.lua).
	- Placa "À VENDA" (botão E "Ver imóvel"): janela com o preço de compra, o aluguel por dia e o que a casa tem.
	- Portas das casas: o dono (e qualquer um num lote livre, para visitar) atravessa; para os outros é parede.
	  É só no computador de cada jogador (CanCollide local), então cada um vê a porta do seu jeito.
	- MODO DECORAR (app 🏠 Casa > Decorar): catálogo embaixo da tela, o móvel aparece "fantasma" onde o mouse aponta
	  no piso da casa (verde = cabe, vermelho = não cabe). Clique coloca, R gira, botão Tirar remove (devolve metade).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local BairroNobre = require(ReplicatedStorage:WaitForChild("BairroNobre"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local I = Config.Imoveis
local C = UI.CORES
local remoteImovel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Imovel")

local ImoveisCliente = {}
local gui: ScreenGui = nil

local function pastaLotes(): Instance?
	local b = workspace:FindFirstChild("BairroNobre")
	return b and b:FindFirstChild("Lotes")
end

local function meuLote(): Model?
	local id = player:GetAttribute("ImovelLote")
	local lotes = pastaLotes()
	if typeof(id) ~= "string" or id == "" or not lotes then
		return nil
	end
	return lotes:FindFirstChild("Lote_" .. id) :: Model?
end

------------------------------------------------------------------------ janela de comprar/alugar
local janela, conteudo, fechar, titulo, subtitulo
local loteAberto: string? = nil

local function fecharJanela()
	if janela then
		janela.Visible = false
	end
	loteAberto = nil
	UI.janelaAberta("Imovel", false)
end

local function montarJanela()
	janela, conteudo, fechar, titulo, subtitulo = UI.janela({
		nome = "JanelaImovel", titulo = "IMÓVEL", subtitulo = "", icone = "casa", cor = Color3.fromRGB(200, 150, 50),
		tamanho = Vector2.new(440, 430), Parent = gui,
	})
	fechar.MouseButton1Click:Connect(fecharJanela)
end

local function abrirJanela(loteId: string, tipoId: string)
	local tipo = I.tipos[tipoId]
	if not tipo then
		return
	end
	if not janela then
		montarJanela()
	end
	loteAberto = loteId
	for _, c in conteudo:GetChildren() do
		c:Destroy()
	end
	titulo.Text = string.upper(tipo.nome) .. " " .. loteId
	subtitulo.Text = "Bairro Nobre · à venda ou para alugar"
	UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = conteudo })
	local ordem = 0
	local function linha(texto: string, cor: Color3?)
		ordem += 1
		local l = UI.painel({ Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.linha, LayoutOrder = ordem, Parent = conteudo })
		UI.texto({
			Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6), Text = texto, TextColor3 = cor or C.texto,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, Parent = l,
		})
	end
	linha("🛏 Você NASCE aqui toda vez que entrar ou morrer")
	linha(("🔐 Cofre de dinheiro sujo até %s (sem ratos)"):format(UI.dinheiro(tipo.cofre)))
	linha("🚗 Garagem: tire o seu veículo na porta de casa")
	linha(("🛋 Decore com até %d móveis (app 🏠 Casa)"):format(tipo.moveis))
	linha(("💰 Vender devolve %d%% do preço"):format(math.floor(I.venda * 100)), C.cinza)
	ordem += 1
	local botoes = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, LayoutOrder = ordem, Parent = conteudo })
	local jaTem = (player:GetAttribute("ImovelTipo") or "") ~= ""
	local comprar = UI.botao({
		Size = UDim2.new(0.49, 0, 1, 0), BackgroundColor3 = C.verde, Text = "COMPRAR\n" .. UI.dinheiro(tipo.preco), Parent = botoes,
	})
	local alugar = UI.botao({
		Size = UDim2.new(0.49, 0, 1, 0), Position = UDim2.fromScale(0.51, 0), BackgroundColor3 = C.azul,
		Text = "ALUGAR 1 DIA\n" .. UI.dinheiro(tipo.aluguel), Parent = botoes,
	})
	if jaTem then
		ordem += 1
		UI.texto({
			Size = UDim2.new(1, 0, 0, 18), Text = "Você já tem um imóvel: venda ou encerre pelo app 🏠 Casa antes.",
			TextColor3 = C.amarelo, Font = Enum.Font.GothamMedium, LayoutOrder = ordem, Parent = conteudo,
		})
	end
	local ocupado = false
	local function pedir(acao: string)
		if ocupado then
			return
		end
		ocupado = true
		local ok = remoteImovel:InvokeServer(acao, loteId)
		ocupado = false
		if ok then
			fecharJanela()
		end
	end
	comprar.MouseButton1Click:Connect(function()
		pedir("comprar")
	end)
	alugar.MouseButton1Click:Connect(function()
		pedir("alugar")
	end)
	janela.Visible = true
	UI.janelaAberta("Imovel", true)
end

------------------------------------------------------------------------ portas
local function atualizarPortas()
	local lotes = pastaLotes()
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not lotes then
		return
	end
	for _, lote in lotes:GetChildren() do
		local dono = lote:GetAttribute("Dono") or 0
		local passa = dono == 0 or dono == player.UserId
		for _, porta in lote:GetChildren() do
			if porta.Name == "PortaImovel" and porta:IsA("BasePart") then
				porta.CanCollide = not passa
				local perto = raiz ~= nil and (raiz.Position - porta.Position).Magnitude < 9
				porta.Transparency = if passa and perto then 0.75 else 0
			end
		end
	end
end

------------------------------------------------------------------------ modo decorar
local decorando = false
local painel: Frame? = nil
local itemEscolhido: string? = nil
local removendo = false
local giro = 0
local fantasma: Model? = nil
local destaque: Highlight? = nil
local contador: TextLabel? = nil
local dica: TextLabel? = nil
local conexoes = {}

local function areasDoLote(lote: Model)
	local areas = {}
	for nome, v in lote:GetAttributes() do
		local andar = string.match(nome, "^Area(%d+)$")
		if andar and typeof(v) == "string" then
			local n = string.split(v, ",")
			areas[tonumber(andar)] = { lat0 = tonumber(n[1]), lat1 = tonumber(n[2]), p0 = tonumber(n[3]), p1 = tonumber(n[4]) }
		end
	end
	return areas
end

local function cabe(a, molde: Model, x: number, z: number, r: number): boolean
	if not a then
		return false
	end
	local w, d = molde:GetAttribute("Largura") or 2, molde:GetAttribute("Profundidade") or 2
	local rad = math.rad(r)
	local hx = (math.abs(math.cos(rad)) * w + math.abs(math.sin(rad)) * d) / 2
	local hz = (math.abs(math.sin(rad)) * w + math.abs(math.cos(rad)) * d) / 2
	return x - hx >= a.lat0 - 0.01 and x + hx <= a.lat1 + 0.01 and z - hz >= a.p0 - 0.01 and z + hz <= a.p1 + 0.01
end

local function limparFantasma()
	if fantasma then
		fantasma:Destroy()
		fantasma = nil
	end
	if destaque then
		destaque:Destroy()
		destaque = nil
	end
end

local function criarFantasma(id: string)
	limparFantasma()
	local moldes = ReplicatedStorage:FindFirstChild("MoveisImoveis")
	local molde = moldes and moldes:FindFirstChild(id)
	if not molde then
		return
	end
	local m = molde:Clone()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = math.max(p.Transparency, 0.45)
		end
	end
	destaque = Instance.new("Highlight")
	destaque.FillTransparency = 0.6
	destaque.OutlineTransparency = 0
	destaque.Adornee = m
	destaque.Parent = m
	m.Parent = workspace.CurrentCamera
	fantasma = m
end

-- o que o mouse aponta: devolve o resultado do raio (só nas peças pedidas)
local function apontar(incluir: { Instance })
	local camera = workspace.CurrentCamera
	-- celular: mira pelo MEIO da tela (o dedo não tem "mouse parado"); coloca com o botão ✔ Colocar
	local pos = if UI.toque() then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
	local raio = camera:ViewportPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = incluir
	return workspace:Raycast(raio.Origin, raio.Direction * 300, params)
end

local function pisosDo(lote: Model)
	local pisos = {}
	for _, p in lote:GetDescendants() do
		if p.Name == "PisoImovel" and p:IsA("BasePart") then
			table.insert(pisos, p)
		end
	end
	return pisos
end

-- posição do fantasma: { andar, x, z, r, ok, cf }
local function calcular(lote: Model)
	if not itemEscolhido then
		return nil
	end
	local r = apontar(pisosDo(lote))
	if not r then
		return nil
	end
	local def = BairroNobre.porId(lote:GetAttribute("Lote"))
	if not def then
		return nil
	end
	local local_ = def.cf:PointToObjectSpace(r.Position)
	local x = math.floor(local_.X * 2 + 0.5) / 2
	local z = math.floor(-local_.Z * 2 + 0.5) / 2
	local andar = r.Instance:GetAttribute("Andar") or 1
	local topo = r.Instance.Position.Y + r.Instance.Size.Y / 2
	local base = def.cf * CFrame.new(x, 0, -z)
	local cf = CFrame.new(base.Position.X, topo, base.Position.Z) * (def.cf - def.cf.Position) * CFrame.Angles(0, math.rad(giro), 0)
	local moldes = ReplicatedStorage:FindFirstChild("MoveisImoveis")
	local molde = moldes and moldes:FindFirstChild(itemEscolhido)
	local ok = molde ~= nil and cabe(areasDoLote(lote)[andar], molde, x, z, giro)
	return { andar = andar, x = x, z = z, r = giro, ok = ok, cf = cf }
end

local function atualizarContador()
	if contador then
		local tipo = I.tipos[player:GetAttribute("ImovelTipo") or ""]
		contador.Text = ("🛋 %d / %d móveis · 🏦 %s"):format(player:GetAttribute("ImovelMoveis") or 0, tipo and tipo.moveis or 0,
			UI.dinheiro((player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Banco") and player.leaderstats.Banco.Value) or 0))
	end
end

local function atualizarDica()
	if dica then
		dica.Text = if removendo then "🗑 Clique num móvel para TIRAR (volta metade do preço) · Q sai"
			elseif itemEscolhido then "🖱 Clique no piso para colocar · R gira · Q sai"
			else "Escolha um móvel embaixo · Q sai"
	end
end

function ImoveisCliente.sairDecorar()
	if not decorando then
		return
	end
	decorando = false
	itemEscolhido = nil
	removendo = false
	limparFantasma()
	for _, c in conexoes do
		c:Disconnect()
	end
	table.clear(conexoes)
	if painel then
		painel.Visible = false
	end
	UI.janelaAberta("Decorar", false)
end

local function montarPainel()
	painel = UI.painel({
		Name = "Decorar", Size = UDim2.new(0, 760, 0, 190), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.fundo, Visible = false, ZIndex = 4, Parent = gui,
	})
	UI.novo("UISizeConstraint", { MaxSize = Vector2.new(math.huge, 190), Parent = painel })
	UI.texto({
		Size = UDim2.new(0, 160, 0, 22), Position = UDim2.fromOffset(12, 8), Text = "🛋 DECORAR", Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.amarelo, Parent = painel,
	})
	contador = UI.texto({
		Size = UDim2.new(0, 260, 0, 18), Position = UDim2.fromOffset(150, 10), Text = "", Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cinza, Parent = painel,
	})
	dica = UI.texto({
		Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, 12, 1, -22), Text = "", Font = Enum.Font.GothamMedium,
		TextScaled = false, TextSize = 13, TextColor3 = C.texto, TextXAlignment = Enum.TextXAlignment.Left, Parent = painel,
	})
	local tirar = UI.botao({
		Size = UDim2.fromOffset(90, 28), Position = UDim2.new(1, -206, 0, 6), BackgroundColor3 = C.vermelho, Text = "🗑 Tirar", Parent = painel,
	})
	local sair = UI.botao({
		Size = UDim2.fromOffset(100, 28), Position = UDim2.new(1, -110, 0, 6), BackgroundColor3 = Color3.fromRGB(70, 74, 92), Text = "Sair (Q)", Parent = painel,
	})
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -24, 0, 112), Position = UDim2.fromOffset(12, 42), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(), Parent = painel,
	})
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
	local cartoes = {}
	local function marcar()
		for id, c in cartoes do
			c.BackgroundColor3 = if id == itemEscolhido and not removendo then Color3.fromRGB(60, 110, 70) else C.linha
		end
		tirar.BackgroundColor3 = if removendo then Color3.fromRGB(255, 120, 120) else C.vermelho
		atualizarDica()
	end
	for i, item in I.moveis do
		local c = UI.novo("TextButton", {
			Size = UDim2.fromOffset(104, 100), BackgroundColor3 = C.linha, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = lista,
		})
		UI.cantos(c, 10)
		UI.texto({ Size = UDim2.new(1, -8, 0, 12), Position = UDim2.fromOffset(4, 4), Text = string.upper(item.cat), TextColor3 = C.cinza, Font = Enum.Font.GothamMedium, Parent = c })
		-- miniatura 3D do móvel
		local vista = UI.novo("ViewportFrame", {
			Size = UDim2.new(1, -8, 0, 46), Position = UDim2.fromOffset(4, 17), BackgroundTransparency = 1, Parent = c,
		})
		local moldes = ReplicatedStorage:FindFirstChild("MoveisImoveis")
		local molde = moldes and moldes:FindFirstChild(item.id)
		if molde then
			local copia = molde:Clone()
			copia.Parent = vista
			local cam = Instance.new("Camera")
			local _, tam = copia:GetBoundingBox()
			local raio = math.max(tam.X, tam.Y, tam.Z)
			cam.CFrame = CFrame.lookAt(Vector3.new(raio * 0.9, tam.Y / 2 + raio * 0.7, -raio * 1.1), Vector3.new(0, tam.Y / 2, 0))
			cam.FieldOfView = 40
			cam.Parent = vista
			vista.CurrentCamera = cam
		end
		UI.texto({ Size = UDim2.new(1, -8, 0, 15), Position = UDim2.fromOffset(4, 64), Text = item.nome, Parent = c })
		UI.texto({ Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(4, 81), Text = UI.dinheiro(item.preco), TextColor3 = C.verde, Parent = c })
		c.MouseButton1Click:Connect(function()
			removendo = false
			itemEscolhido = item.id
			criarFantasma(item.id)
			marcar()
		end)
		cartoes[item.id] = c
	end
	tirar.MouseButton1Click:Connect(function()
		removendo = not removendo
		itemEscolhido = nil
		limparFantasma()
		marcar()
	end)
	sair.MouseButton1Click:Connect(ImoveisCliente.sairDecorar)
	-- celular: sem R e sem clique no mundo → botões Girar e Colocar (o móvel fica no meio da tela)
	if UI.toque() then
		local girar = UI.botao({
			Size = UDim2.fromOffset(90, 28), Position = UDim2.new(1, -302, 0, 6), BackgroundColor3 = Color3.fromRGB(70, 74, 92),
			Text = "↻ Girar", Parent = painel,
		})
		girar.MouseButton1Click:Connect(function()
			giro = (giro + 45) % 360
		end)
		local colocar = UI.botao({
			Size = UDim2.fromOffset(120, 28), Position = UDim2.new(1, -428, 0, 6), BackgroundColor3 = C.verde,
			Text = "✔ Colocar", Parent = painel,
		})
		colocar.MouseButton1Click:Connect(function()
			if ImoveisCliente.acaoToque then
				ImoveisCliente.acaoToque()
			end
		end)
	end
	painel:SetAttribute("Pronto", true)
	ImoveisCliente._marcar = marcar
end

function ImoveisCliente.decorar()
	local lote = meuLote()
	if not lote then
		return false -- sem casa neste servidor (o app 🏠 Casa explica)
	end
	if decorando then
		return true
	end
	if not painel then
		montarPainel()
	end
	decorando = true
	itemEscolhido = nil
	removendo = false
	giro = 0
	painel.Visible = true
	ImoveisCliente._marcar()
	atualizarContador()
	UI.janelaAberta("Decorar", true)
	local alvoRemover: Model? = nil
	table.insert(conexoes, RunService.RenderStepped:Connect(function()
		local l = meuLote()
		if not l then
			ImoveisCliente.sairDecorar()
			return
		end
		if fantasma and itemEscolhido then
			local p = calcular(l)
			if p then
				fantasma:PivotTo(p.cf)
				destaque.FillColor = if p.ok then Color3.fromRGB(80, 230, 110) else Color3.fromRGB(240, 70, 70)
				destaque.OutlineColor = destaque.FillColor
			else
				fantasma:PivotTo(CFrame.new(0, -500, 0))
			end
		end
		if removendo then
			local pasta = l:FindFirstChild("Moveis")
			local r = pasta and apontar({ pasta })
			local m = r and r.Instance
			while m and m.Parent ~= pasta do
				m = m.Parent
			end
			alvoRemover = m :: Model?
			if alvoRemover then
				if not destaque or destaque.Adornee ~= alvoRemover then
					limparFantasma()
					destaque = Instance.new("Highlight")
					destaque.FillColor = Color3.fromRGB(240, 70, 70)
					destaque.FillTransparency = 0.5
					destaque.Adornee = alvoRemover
					destaque.Parent = workspace.CurrentCamera
				end
			elseif destaque then
				limparFantasma()
			end
		end
	end))
	local ocupado = false
	table.insert(conexoes, UserInputService.InputBegan:Connect(function(input, processado)
		if input.KeyCode == Enum.KeyCode.Q then
			ImoveisCliente.sairDecorar()
			return
		end
		if input.KeyCode == Enum.KeyCode.R and itemEscolhido then
			giro = (giro + 45) % 360
			return
		end
		if processado or input.UserInputType ~= Enum.UserInputType.MouseButton1 or ocupado then
			return
		end
		ImoveisCliente.acaoToque()
	end))
	ImoveisCliente.acaoToque = function()
		if ocupado then
			return
		end
		local l = meuLote()
		if not l then
			return
		end
		if removendo and alvoRemover then
			local uid = alvoRemover:GetAttribute("Uid")
			ocupado = true
			task.spawn(function()
				remoteImovel:InvokeServer("remover", uid)
				ocupado = false
				limparFantasma()
			end)
		elseif itemEscolhido then
			local p = calcular(l)
			if p and p.ok then
				ocupado = true
				task.spawn(function()
					remoteImovel:InvokeServer("colocar", { id = itemEscolhido, a = p.andar, x = p.x, z = p.z, r = p.r })
					ocupado = false
				end)
			end
		end
	end
	table.insert(conexoes, player:GetAttributeChangedSignal("ImovelMoveis"):Connect(atualizarContador))
	return true
end

------------------------------------------------------------------------ início
function ImoveisCliente.iniciar(tela: ScreenGui)
	gui = tela
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name ~= "VerImovel" then
			return
		end
		local lote = prompt:FindFirstAncestorOfClass("Model")
		if lote and lote:GetAttribute("Lote") then
			abrirJanela(lote:GetAttribute("Lote"), lote:GetAttribute("Tipo"))
		end
	end)
	-- fecha a janela de compra se o jogador se afastar da placa
	task.spawn(function()
		while true do
			task.wait(0.3)
			atualizarPortas()
			if loteAberto then
				local lotes = pastaLotes()
				local lote = lotes and lotes:FindFirstChild("Lote_" .. loteAberto)
				local placa = lote and lote:FindFirstChild("Placa", true)
				local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not placa or not raiz or (raiz.Position - placa.Position).Magnitude > I.distanciaCompra then
					fecharJanela()
				end
			end
		end
	end)
end

return ImoveisCliente
