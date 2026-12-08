--[[
	CONTRABANDO (pedido do Felipe, 05/12/2026: "lugar para comprar e poder revender em bairros nobres, NPC de compra no
	bairro pobre e NPC de venda no bairro nobre/centro").
	- FORNECEDORES: um em cada comunidade (ServerStorage/Favela.lua monta a banca, peça "Fornecedor<id>" com a tag
	  "BancaFornecedor"). O "E" abre a loja (Config.Lojas.Fornecedor<id>, pagaSujo: primeiro o dinheiro sujo da bolsa,
	  o que faltar sai do banco). Mercadorias = itens tipo "contrabando" (Config.Itens; caem ao morrer).
	- COMPRADORES (Config.Contrabando.compradores): no Centro e no Bairro Nobre. Segurar E vende TODA a mercadoria
	  que você carrega e paga em DINHEIRO SUJO (precisa lavar). Preço = valor × multiplicador do comprador × variação
	  do dia (sorteada a cada Config.Contrabando.intervaloPreco, igual para o servidor todo). A tabela de preços aparece
	  em cima da cabeça do comprador, de perto.
	(Mercadoria pirata/falsificada e não droga: as regras da Roblox proíbem mostrar compra e venda de drogas.)
	- MERCADO NEGRO (Config.MercadoNegro): vendedor escondido num barraco de cada comunidade (balcão
	  "MercadoNegro<id>", tag "MercadoNegro"); vende tudo da loja de armas SÓ por dinheiro sujo, mais caro.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Loja = require(ServerScriptService.Sistemas.Loja)

local Contrabando = {}
local C = Config.Contrabando

local variacao = {} -- [id da mercadoria] = multiplicador do momento
local quadros = {} -- { { texto: TextLabel, mult: number } } (tabela de preços em cima dos compradores)

local function precoUnidade(id: string, mult: number): number
	return math.floor(Config.Itens[id].valor * mult * (variacao[id] or 1) + 0.5)
end

local function sortearPrecos()
	local rng = Random.new()
	for _, id in C.mercadorias do
		variacao[id] = rng:NextNumber(C.variacao[1], C.variacao[2])
	end
	for _, q in quadros do
		local linhas = {}
		for _, id in C.mercadorias do
			local v = variacao[id]
			local seta = if v >= 1.15 then " ▲" elseif v <= 0.9 then " ▼" else ""
			table.insert(linhas, ("%s %s $%d%s"):format(Config.Itens[id].emoji, Config.Itens[id].nome, precoUnidade(id, q.mult), seta))
		end
		q.texto.Text = table.concat(linhas, "\n")
	end
end

-- boneco R15 parado (não leva dano), com nome e subtítulo de perto
local function criarBoneco(info, pasta: Instance, pos: Vector3, frente: Vector3, subtitulo: string): (Model?, BasePart?)
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = info.pele
	desc.LeftArmColor = info.pele
	desc.RightArmColor = info.pele
	desc.TorsoColor = info.camisa
	desc.LeftLegColor = info.calca
	desc.RightLegColor = info.calca
	local ok, npc = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not npc then
		warn("[Contrabando] Não consegui criar o NPC", info.nome, npc)
		return nil, nil
	end
	npc.Name = "NPC_" .. info.nome
	local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	local raiz = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	hum:SetAttribute("NPC", true) -- não leva dano (Armas ignora)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	raiz.Anchored = true
	-- pés no chão: distância do pivô (HumanoidRootPart) até a parte mais baixa do boneco
	local caixa, tam = npc:GetBoundingBox()
	local p = Vector3.new(pos.X, pos.Y + (npc:GetPivot().Position.Y - (caixa.Position.Y - tam.Y / 2)), pos.Z)
	npc:PivotTo(CFrame.lookAt(p, p + Vector3.new(frente.X, 0, frente.Z)))
	npc.Parent = pasta
	local cabeca = npc:FindFirstChild("Head") :: BasePart?
	if cabeca then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(190, 40)
		bb.StudsOffset = Vector3.new(0, 2.4, 0)
		bb.MaxDistance = C.distanciaNome
		bb.Parent = cabeca
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 0.6)
		t.BackgroundTransparency = 1
		t.Text = info.nome
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(255, 205, 70)
		t.TextStrokeTransparency = 0.4
		t.Parent = bb
		local s = t:Clone()
		s.Size = UDim2.fromScale(1, 0.4)
		s.Position = UDim2.fromScale(0, 0.6)
		s.Text = subtitulo
		s.Font = Enum.Font.GothamMedium
		s.TextColor3 = Color3.fromRGB(230, 230, 235)
		s.Parent = bb
	end
	pcall(function()
		local animador = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://507766388" -- parado, mexendo de leve
		local trilha = (animador :: Animator):LoadAnimation(a)
		trilha.Looped = true
		trilha:Play()
	end)
	return npc, raiz
end

------------------------------------------------------------------------ fornecedores
local function ligarBanca(mesa: Instance, pasta: Folder)
	if not mesa:IsA("BasePart") then
		return
	end
	local id = mesa:GetAttribute("Favela")
	local lojaId = "Fornecedor" .. tostring(id)
	local info = C.fornecedores[id]
	if not Config.Lojas[lojaId] or not info then
		warn("[Contrabando] Banca sem loja/fornecedor no Config: " .. lojaId)
		return
	end
	-- o NPC fica atrás da mesa, olhando para o beco
	local lado = mesa:GetAttribute("Lado") or -1
	local paraBeco = Vector3.new(0, 0, -lado)
	local pos = Vector3.new(mesa.Position.X, mesa.Position.Y - mesa.Size.Y / 2, mesa.Position.Z) - paraBeco * 2.3
	criarBoneco(info, pasta, pos, paraBeco, "Fornecedor · mercadoria")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Comprar mercadoria"
	prompt.ObjectText = info.nome
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = mesa
	Loja.registrarBalcao(lojaId, mesa, prompt)
end

-- mercado negro: o vendedor fica entre o balcão e a parede do fundo, olhando para a porta
local function ligarMercado(balcao: Instance, pasta: Folder)
	if not balcao:IsA("BasePart") then
		return
	end
	local id = balcao:GetAttribute("Favela")
	local lojaId = "MercadoNegro" .. tostring(id)
	local info = Config.MercadoNegro and Config.MercadoNegro.vendedores[id]
	if not Config.Lojas[lojaId] or not info then
		warn("[Contrabando] Mercado negro sem loja/vendedor no Config: " .. lojaId)
		return
	end
	local frente = balcao:GetAttribute("Frente") or Vector3.new(0, 0, -1)
	local base = Vector3.new(balcao.Position.X, balcao.Position.Y - balcao.Size.Y / 2, balcao.Position.Z)
	criarBoneco(info, pasta, base - frente * (balcao.Size.Z / 2 + 1.1), frente, "Mercado negro · só dinheiro sujo")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mercado negro"
	prompt.ObjectText = info.nome
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = balcao
	Loja.registrarBalcao(lojaId, balcao, prompt)
end

------------------------------------------------------------------------ compradores
local function vender(player: Player, info, posicao: Vector3)
	if Estado.time(player) ~= "Ladroes" then
		return
	end
	local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
	local total, vendidas, sobrou, tinha = 0, 0, false, false
	-- vende primeiro o que vale mais
	local ids = table.clone(C.mercadorias)
	table.sort(ids, function(a, b)
		return precoUnidade(a, info.multiplicador) > precoUnidade(b, info.multiplicador)
	end)
	for _, id in ids do
		local qtd = Inventario.qtd(player, id)
		if qtd > 0 then
			tinha = true
			local preco = Config.ganhoVip(player, precoUnidade(id, info.multiplicador)) -- VIP ganha 50% a mais
			local cabe = math.min(qtd, (espaco - total) // math.max(1, preco))
			if cabe > 0 then
				local tirou = Inventario.tirar(player, id, cabe)
				total += tirou * preco
				vendidas += tirou
			end
			if Inventario.qtd(player, id) > 0 then
				sobrou = true
			end
		end
	end
	if not tinha then
		Remotes.notificar(player, ("%s só compra mercadoria (celular paraguaio, tênis réplica, relógio...). O fornecedor fica nas comunidades."):format(info.nome), Remotes.Cores.Amarelo)
		return
	end
	if total <= 0 then
		Remotes.notificar(player, "Sua bolsa está cheia de dinheiro sujo. Guarde ou lave antes de vender.", Remotes.Cores.Vermelho)
		return
	end
	Estado.setBolsa(player, Estado.getBolsa(player) + total)
	Ranking.ganho(player, total)
	Ranking.crime(player, posicao, "outro") -- influência da facção no bairro (Territorios)
	Personagem.ganhar(player, (total // 100) * (C.xpPor100 or 0))
	Missoes.registrar(player, "venda", 1)
	task.spawn(Dados.salvar, player)
	local aviso = ("💵 %s comprou %d mercadorias: +$%d SUJOS na bolsa. Lave para ir ao banco."):format(info.nome, vendidas, total)
	if sobrou then
		aviso ..= " (Não coube tudo na bolsa: o resto ficou com você.)"
	end
	Remotes.notificar(player, aviso, Remotes.Cores.Amarelo)
end

local function criarComprador(info, pasta: Folder)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pasta }
	local base = info.pos
	-- o Bairro Nobre é montado depois (Imoveis.iniciar): espera ter chão embaixo
	local chao = nil
	for _ = 1, 30 do
		chao = workspace:Raycast(base + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
		if chao then
			break
		end
		task.wait(1)
	end
	local y = if chao then chao.Position.Y else base.Y
	-- olha para onde tem mais espaço
	local olho = Vector3.new(base.X, y + 3, base.Z)
	local melhor, frente = -1, Vector3.new(0, 0, -1)
	for i = 0, 15 do
		local a = i * math.pi / 8
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local h = workspace:Raycast(olho, d * 60, params)
		local livre = if h then h.Distance else 60
		if livre > melhor then
			melhor, frente = livre, d
		end
	end
	local npc, raiz = criarBoneco(info, pasta, Vector3.new(base.X, y, base.Z), frente, "Compra mercadoria · " .. info.lugar)
	if not npc or not raiz then
		return
	end
	-- tabela de preços em cima da cabeça (de perto)
	local cabeca = npc:FindFirstChild("Head")
	if cabeca then
		local bb = Instance.new("BillboardGui")
		bb.Name = "Precos"
		bb.Size = UDim2.fromOffset(240, 112)
		bb.StudsOffset = Vector3.new(0, 5.6, 0)
		bb.MaxDistance = C.distanciaNome
		bb.Parent = cabeca
		local fundo = Instance.new("Frame")
		fundo.Size = UDim2.fromScale(1, 1)
		fundo.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
		fundo.BackgroundTransparency = 0.25
		fundo.Parent = bb
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 8)
		canto.Parent = fundo
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -12, 1, -8)
		t.Position = UDim2.fromOffset(6, 4)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamMedium
		t.TextScaled = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextColor3 = Color3.fromRGB(235, 235, 240)
		t.Text = ""
		t.Parent = fundo
		table.insert(quadros, { texto = t, mult = info.multiplicador })
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vender mercadoria"
	prompt.ObjectText = info.nome
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = raiz
	prompt.Triggered:Connect(function(player)
		vender(player, info, raiz.Position)
	end)
end

function Contrabando.iniciar()
	if not C then
		return
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Contrabando"
	pasta.Parent = workspace
	for _, info in C.compradores do
		task.spawn(criarComprador, info, pasta)
	end
	task.spawn(function()
		task.wait(1) -- os compradores entram na lista de quadros
		while true do
			sortearPrecos()
			task.wait(C.intervaloPreco)
		end
	end)
	-- as bancas são montadas pelo Favela.lua (depois da cidade): liga quando aparecerem
	CollectionService:GetInstanceAddedSignal("BancaFornecedor"):Connect(function(mesa)
		ligarBanca(mesa, pasta)
	end)
	for _, mesa in CollectionService:GetTagged("BancaFornecedor") do
		ligarBanca(mesa, pasta)
	end
	CollectionService:GetInstanceAddedSignal("MercadoNegro"):Connect(function(balcao)
		ligarMercado(balcao, pasta)
	end)
	for _, balcao in CollectionService:GetTagged("MercadoNegro") do
		ligarMercado(balcao, pasta)
	end
end

return Contrabando
