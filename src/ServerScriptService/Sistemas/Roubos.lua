--[[
	JOALHERIA E RECEPTADOR
	- Joalheria: quebre as vitrines segurando uma ARMA DE FOGO na mão.
	  Cada vitrine dá joias/relógios/colares (itens roubados, vão para o inventário).
	  O alarme avisa o servidor inteiro. As vitrines voltam depois de um tempo.
	- RECEPTADORES (04/12/2026, pedido do Felipe): 4 personagens ESCONDIDOS pela cidade (3 em becos e 1 na praça
	  do parque), sem ícone no mapa: o jogador precisa achar. Compram os itens roubados e pagam em DINHEIRO SUJO
	  (precisa lavar). Lugares e roupas em Config.Receptadores. (A van antiga no meio da rua foi apagada.)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Alertas = require(ServerScriptService.Servicos.Alertas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local Roubos = {}

-- sorteia a raridade pela chance e depois um item dessa raridade: { item, quantidade, raridade }
local function sortearPremio()
	local r = math.random()
	local soma = 0
	local faixa = Config.Joalheria.premios[1]
	for _, p in Config.Joalheria.premios do
		soma += p.chance
		if r <= soma then
			faixa = p
			break
		end
	end
	local escolhido = faixa.itens[math.random(1, #faixa.itens)]
	return { item = escolhido.item, quantidade = escolhido.quantidade, raridade = faixa.raridade }
end

local function iniciarVitrine(vitrine: BasePart)
	local transparenciaOriginal = vitrine.Transparency
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Quebrar vitrine"
	prompt.ObjectText = "Joalheria"
	prompt.HoldDuration = Config.Joalheria.tempoQuebrar
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = vitrine

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" or vitrine:GetAttribute("Quebrada") then
			return
		end
		if not Armas.armaNaMao(player) then
			Remotes.notificar(player, "🔫 Você precisa estar SEGURANDO uma arma de fogo para roubar a joalheria.", Remotes.Cores.Vermelho)
			return
		end

		vitrine:SetAttribute("Quebrada", true)
		vitrine.Transparency = 0.9
		prompt.Enabled = false
		Estado.encerrarProtecao(player)
		Estado.marcarProcurado(player)

		Personagem.ganhar(player, Config.Personagem.xp.vitrine)
		Missoes.registrar(player, "vitrine", 1)
		local premio = sortearPremio()
		Inventario.adicionar(player, premio.item, premio.quantidade)
		local info = Config.Itens[premio.item]
		local rar = Config.Raridades[premio.raridade] or Config.Raridades.comum
		Remotes.notificar(player, ("%s [%s] +%d %s (venda no receptador)"):format(info.emoji, string.upper(rar.nome), premio.quantidade, info.nome), rar.cor)

		-- o alarme avisa o SERVIDOR INTEIRO (faixa vermelha + marcador no mapa)
		Alertas.disparar("Joalheria", "JOALHERIA", "Alguém está quebrando as vitrines!", vitrine.Position)
		Ranking.crime(player, vitrine.Position, "vitrine")

		task.delay(Config.Joalheria.reposicao, function()
			vitrine:SetAttribute("Quebrada", false)
			vitrine.Transparency = transparenciaOriginal
			prompt.Enabled = true
		end)
	end)
end

local function iniciarReceptador(van: BasePart, nome: string?)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vender itens roubados"
	prompt.ObjectText = nome or "Receptador"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = van

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" then
			return
		end
		-- paga em DINHEIRO SUJO (vai para a bolsa, cai se morrer, precisa lavar)
		local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
		local total, sobrou = 0, false
		local ids = {}
		for id, info in Config.Itens do
			if info.tipo == "roubado" and Inventario.qtd(player, id) > 0 then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(a, b)
			return Config.Itens[a].valor > Config.Itens[b].valor
		end)
		for _, id in ids do
			local valor = Config.ganhoVip(player, Config.Itens[id].valor) -- VIP ganha 50% a mais
			local cabe = math.min(Inventario.qtd(player, id), (espaco - total) // valor)
			if cabe > 0 then
				total += Inventario.tirar(player, id, cabe) * valor
			end
			if Inventario.qtd(player, id) > 0 then
				sobrou = true
			end
		end
		if #ids == 0 then
			Remotes.notificar(player, "O receptador só compra itens roubados (joias, relógios...).", Remotes.Cores.Amarelo)
			return
		end
		if total <= 0 then
			Remotes.notificar(player, "Sua bolsa está cheia de dinheiro sujo. Guarde ou lave antes de vender.", Remotes.Cores.Vermelho)
			return
		end
		Estado.setBolsa(player, Estado.getBolsa(player) + total)
		Ranking.ganho(player, total)
		Personagem.ganhar(player, (total // 100) * Config.Personagem.xp.vendaPor100)
		Missoes.registrar(player, "venda", 1)
		local aviso = ("💵 +$%d SUJOS na bolsa. Lave no lava-jato, lavanderia ou clube para ir ao banco."):format(total)
		if sobrou then
			aviso ..= " (Não coube tudo: alguns itens ficaram com você.)"
		end
		Remotes.notificar(player, aviso, Remotes.Cores.Amarelo)
	end)
end

-- RECEPTADOR ESCONDIDO: boneco R15 de capuz, de frente para o lado mais aberto do beco
local function criarReceptador(info, pasta: Folder)
	local R = Config.Receptadores
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pasta }
	local base = info.pos
	local chao = workspace:Raycast(base + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
	local y = if chao then chao.Position.Y else base.Y
	-- olha para onde tem mais espaço (a saída do beco)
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
		warn("[Roubos] Não consegui criar o receptador", info.nome, npc)
		return
	end
	npc.Name = "Receptador_" .. info.nome
	local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	local raiz = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	hum:SetAttribute("NPC", true) -- não leva dano (Armas ignora)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	raiz.Anchored = true
	-- capuz escuro por cima da cabeça
	local cabeca = npc:FindFirstChild("Head") :: BasePart?
	if cabeca then
		local capuz = Instance.new("Part")
		capuz.Name = "Capuz"
		capuz.Shape = Enum.PartType.Ball
		capuz.Size = Vector3.new(1.45, 1.45, 1.5)
		capuz.Color = info.camisa
		capuz.Material = Enum.Material.Fabric
		capuz.CanCollide = false
		capuz.CanQuery = false
		capuz.Massless = true
		capuz.CFrame = cabeca.CFrame * CFrame.new(0, 0.12, 0.12)
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = cabeca
		solda.Part1 = capuz
		solda.Parent = capuz
		capuz.Parent = npc
	end
	local _, tam = npc:GetBoundingBox()
	local pos = Vector3.new(base.X, y + tam.Y / 2, base.Z)
	npc:PivotTo(CFrame.lookAt(pos, pos + frente))
	npc.Parent = pasta
	-- nome só de pertinho (quem acha, sabe)
	if cabeca then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(170, 40)
		bb.StudsOffset = Vector3.new(0, 2.4, 0)
		bb.MaxDistance = R.distanciaNome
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
		local p = t:Clone()
		p.Size = UDim2.fromScale(1, 0.4)
		p.Position = UDim2.fromScale(0, 0.6)
		p.Text = "Receptador · compra roubados"
		p.Font = Enum.Font.GothamMedium
		p.TextColor3 = Color3.fromRGB(230, 230, 235)
		p.Parent = bb
	end
	-- parado, mexendo de leve
	pcall(function()
		local animador = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://507766388"
		local trilha = (animador :: Animator):LoadAnimation(a)
		trilha.Looped = true
		trilha:Play()
	end)
	iniciarReceptador(raiz, info.nome .. " · Receptador")
end

function Roubos.iniciar()
	for i = 1, 6 do
		local v = workspace:FindFirstChild("Vitrine" .. i, true)
		if v and v:IsA("BasePart") then
			iniciarVitrine(v)
		end
	end
	-- a van antiga (se ainda estiver no mapa) sai do meio da rua
	for _, nome in { "Receptador", "Placa_RECEPTADOR" } do
		local velha = workspace:FindFirstChild(nome)
		if velha then
			velha:Destroy()
		end
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Receptadores"
	pasta.Parent = workspace
	for _, info in Config.Receptadores.lugares do
		task.spawn(criarReceptador, info, pasta)
	end
end

return Roubos
