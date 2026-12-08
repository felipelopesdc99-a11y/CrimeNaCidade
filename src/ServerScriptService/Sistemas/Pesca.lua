--[[
	PESCA (trabalho honesto, Config.Trabalhos.Pesca) — no lago do pesqueiro (Sistemas/Pesqueiro.lua monta o lugar).
	- VARA DE PESCAR: item "VaraDePesca" (tipo ferramenta, salvo na mochila). Compra no expositor da peixaria
	  (Config.Pesqueiro.precoVara). Quem tem o item recebe a ferramenta (Tool) na barra; se perder o item
	  (morreu e a mochila caiu), a vara some da barra.
	- Com a vara na mão, CLIQUE perto da água: a boia cai na água na sua frente. Depois de alguns segundos
	  (menos quanto maior o nível de 🎣 Pescador) a boia afunda: clique de novo rápido para puxar o peixe.
	  Clicar antes da hora recolhe a linha; andar para longe solta a linha.
	- O peixe vai para a mochila (Config.Itens, tipo "peixe"). Peixaria (BalcaoPeixaria, NPC Seu Bené): vende
	  todos os peixes; o dinheiro vai LIMPO para o banco, com o bônus de nível de Pescador.
	Chame depois de Pesqueiro.iniciar() e antes de NPCs.iniciar().
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local Pesca = {}

local ITEM = "VaraDePesca"
local NOME_TOOL = "Vara de pescar" -- nome que aparece na barra
-- [Player] = { estado = "esperando" | "mordendo", lance = número, boia = Part, origem = Vector3 }
local linhas = {}

-- bônus "raro" do Pescador: a chance dos peixes raros é multiplicada por (1 + bônus)
local function sortearPeixe(player: Player): string
	local peixes = Config.Trabalhos.Pesca.peixes
	local extra = 1 + Niveis.bonusProfissao("Pesca", "raro", Habilidades.nivel(player, "Pesca"))
	local total = 0
	for _, p in peixes do
		total += p.chance * (if p.raro then extra else 1)
	end
	local r, soma = math.random() * total, 0
	for _, p in peixes do
		soma += p.chance * (if p.raro then extra else 1)
		if r <= soma then
			return p.id
		end
	end
	return peixes[1].id
end

local function raiz(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function recolher(player: Player)
	local l = linhas[player]
	linhas[player] = nil
	if l and l.boia then
		l.boia:Destroy()
	end
	if player.Parent then
		player:SetAttribute("ObjetivoTexto", nil)
		player:SetAttribute("AcaoTexto", nil) -- tira a barra de ação (Cliente/BarraAcao.lua)
	end
end

-- acha um ponto de água na frente do jogador (raio de cima para baixo, só o terreno conta)
local function acharAgua(r: BasePart): Vector3?
	local cfg = Config.Trabalhos.Pesca
	local frente = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	if frente.Magnitude < 0.1 then
		return nil
	end
	frente = frente.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = false
	local d = cfg.alcance[2]
	while d >= cfg.alcance[1] do
		local origem = r.Position + frente * d + Vector3.new(0, 20, 0)
		local hit = workspace:Raycast(origem, Vector3.new(0, -40, 0), params)
		if hit and hit.Material == Enum.Material.Water then
			return hit.Position
		end
		d -= 2
	end
	return nil
end

local function pescar(player: Player, peixeId: string)
	local info = Config.Itens[peixeId]
	-- bônus "dobro" do Pescador: às vezes vêm 2 peixes
	local dobro = Niveis.bonusProfissao("Pesca", "dobro", Habilidades.nivel(player, "Pesca"))
	local n = if dobro > 0 and math.random() < dobro then 2 else 1
	Inventario.adicionar(player, peixeId, n)
	Personagem.ganhar(player, math.max(1, Config.Personagem.xp.trabalho // 2))
	Habilidades.ganhar(player, "Pesca", Config.Habilidades.xpPorTarefa) -- subir de nível: aviso no TrabalhoCliente
	if n > 1 then
		Remotes.notificar(player, ("%s Pegou DOIS %s! Vende na peixaria (vale ~$%d cada)"):format(info.emoji, info.nome, info.valor), Remotes.Cores.Verde)
	else
		Remotes.notificar(player, ("%s Pegou um %s! Vende na peixaria (vale ~$%d)"):format(info.emoji, info.nome, info.valor), Remotes.Cores.Verde)
	end
end

local function boiaNova(pos: Vector3, tool: Tool): Part
	local boia = Instance.new("Part")
	boia.Name = "Boia"
	boia.Shape = Enum.PartType.Ball
	boia.Size = Vector3.new(0.7, 0.7, 0.7)
	boia.Color = Color3.fromRGB(230, 50, 40)
	boia.Material = Enum.Material.SmoothPlastic
	boia.Anchored = true
	boia.CanCollide = false
	boia.CanQuery = false
	boia.CanTouch = false
	boia.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0))
	local topo = Instance.new("Part")
	topo.Name = "Topo"
	topo.Shape = Enum.PartType.Ball
	topo.Size = Vector3.new(0.45, 0.45, 0.45)
	topo.Color = Color3.fromRGB(245, 245, 240)
	topo.Anchored = true
	topo.CanCollide = false
	topo.CanQuery = false
	topo.CFrame = boia.CFrame + Vector3.new(0, 0.35, 0)
	topo.Parent = boia
	-- linha: da ponta da vara até a boia
	local a0 = tool:FindFirstChild("PontaLinha", true)
	local a1 = Instance.new("Attachment")
	a1.Parent = boia
	if a0 and a0:IsA("Attachment") then
		local linha = Instance.new("Beam")
		linha.Attachment0 = a0
		linha.Attachment1 = a1
		linha.Width0 = 0.05
		linha.Width1 = 0.05
		linha.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
		linha.Transparency = NumberSequence.new(0.2)
		linha.CurveSize0 = -2
		linha.FaceCamera = true
		linha.Segments = 12
		linha.Parent = boia
	end
	-- respingo quando cai e quando o peixe morde
	local respingo = Instance.new("ParticleEmitter")
	respingo.Name = "Respingo"
	respingo.Enabled = false
	respingo.Speed = NumberRange.new(4, 7)
	respingo.SpreadAngle = Vector2.new(40, 40)
	respingo.Acceleration = Vector3.new(0, -25, 0)
	respingo.Lifetime = NumberRange.new(0.4, 0.7)
	respingo.Size = NumberSequence.new(0.35, 0.1)
	respingo.Transparency = NumberSequence.new(0.2, 1)
	respingo.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	respingo.EmissionDirection = Enum.NormalId.Top
	respingo.Parent = a1
	boia.Parent = workspace
	respingo:Emit(14)
	return boia
end

local function aoClicar(player: Player, tool: Tool)
	local cfg = Config.Trabalhos.Pesca
	local l = linhas[player]
	if l and l.estado == "mordendo" then
		-- PUXOU A TEMPO
		local peixe = l.peixe
		recolher(player)
		pescar(player, peixe)
		return
	elseif l then
		recolher(player)
		Remotes.notificar(player, "🎣 Você recolheu a linha.", Remotes.Cores.Amarelo)
		return
	end
	local r = raiz(player)
	if not r then
		return
	end
	local agua = acharAgua(r)
	if not agua then
		Remotes.notificar(player, "🎣 Chegue na beira do lago (ou num píer) e olhe para a água para jogar a linha.", Remotes.Cores.Amarelo)
		return
	end
	local lance = os.clock()
	local boia = boiaNova(agua, tool)
	linhas[player] = { estado = "esperando", lance = lance, boia = boia, origem = r.Position }
	player:SetAttribute("ObjetivoTexto", "🎣 Linha na água... quando a boia afundar, CLIQUE!")
	local nivel = Habilidades.nivel(player, "Pesca")
	local espera = (cfg.espera[1] + math.random() * (cfg.espera[2] - cfg.espera[1])) * Niveis.fatorTempo(nivel)
	task.delay(espera, function()
		local atual = linhas[player]
		if not atual or atual.lance ~= lance then
			return
		end
		-- A BOIA AFUNDA: tem "mordida" segundos para clicar
		atual.estado = "mordendo"
		atual.peixe = sortearPeixe(player)
		player:SetAttribute("ObjetivoTexto", "🐟 MORDEU! CLIQUE AGORA!")
		local emissor = boia:FindFirstChild("Respingo", true)
		if emissor then
			emissor:Emit(20)
		end
		local base = boia.CFrame
		TweenService:Create(boia, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = base - Vector3.new(0, 0.6, 0) }):Play()
		local topo = boia:FindFirstChild("Topo")
		if topo then
			TweenService:Create(topo, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = topo.CFrame - Vector3.new(0, 0.6, 0) }):Play()
		end
		-- bônus "mordida" do Pescador: mais tempo para puxar
		local janela = cfg.mordida + Niveis.bonusProfissao("Pesca", "mordida", nivel)
		-- barra horizontal no meio da tela com o tempo que falta para puxar (Cliente/BarraAcao.lua)
		player:SetAttribute("AcaoTotal", janela)
		player:SetAttribute("AcaoAte", workspace:GetServerTimeNow() + janela)
		player:SetAttribute("AcaoTexto", "🐟 MORDEU! Clique para puxar")
		task.delay(janela, function()
			local ainda = linhas[player]
			if ainda and ainda.lance == lance and ainda.estado == "mordendo" then
				recolher(player)
				Remotes.notificar(player, "💨 O peixe escapou! Clique mais rápido quando a boia afundar.", Remotes.Cores.Vermelho)
			end
		end)
	end)
end

-- cria a vara (Tool). A ponta tem o Attachment "PontaLinha" (a linha sai dali).
local function criarVara(): Tool
	local tool = Instance.new("Tool")
	tool.Name = NOME_TOOL
	tool.ToolTip = "Vara de pescar"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Ferramenta", "Pesca")
	local cabo = Instance.new("Part")
	cabo.Name = "Handle"
	cabo.Size = Vector3.new(0.35, 0.35, 1.8)
	cabo.Color = Color3.fromRGB(150, 110, 70)
	cabo.Material = Enum.Material.Wood
	cabo.CanCollide = false
	cabo.Massless = true
	cabo.Parent = tool
	local function peca(nome: string, tam: Vector3, off: CFrame, cor: Color3, mat: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.CFrame = cabo.CFrame * off
		p.Color = cor
		p.Material = mat
		p.CanCollide = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = cabo
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
		return p
	end
	-- a vara sai para a frente (-Z do cabo), o molinete fica embaixo
	local vara = peca("Vara", Vector3.new(0.16, 0.16, 7.5), CFrame.new(0, 0, -4.6), Color3.fromRGB(30, 30, 34), Enum.Material.Metal)
	peca("Molinete", Vector3.new(0.5, 0.6, 0.6), CFrame.new(0, -0.45, -0.3), Color3.fromRGB(190, 190, 200), Enum.Material.Metal)
	local ponta = Instance.new("Attachment")
	ponta.Name = "PontaLinha"
	ponta.Position = Vector3.new(0, 0, -3.75)
	ponta.Parent = vara
	-- segura o cabo e aponta a vara para a frente e para cima
	tool.Grip = CFrame.new(0, 0, 0.4) * CFrame.Angles(math.rad(-40), 0, 0) -- (conferido no Play: a vara sobe ~38°)
	tool.Activated:Connect(function()
		local player = Players:GetPlayerFromCharacter(tool.Parent)
		if player then
			aoClicar(player, tool)
		end
	end)
	tool.Unequipped:Connect(function()
		local player = tool.Parent and tool.Parent.Parent -- (ao guardar, a vara vai para a Backpack do jogador)
		if player and player:IsA("Player") and linhas[player] then
			recolher(player)
		end
	end)
	return tool
end

local function temVaraTool(player: Player): Tool?
	for _, lugar in { player:FindFirstChild("Backpack"), player.Character } do
		if lugar then
			local t = lugar:FindFirstChild(NOME_TOOL)
			if t and t:IsA("Tool") then
				return t
			end
		end
	end
	return nil
end

-- deixa a ferramenta da vara de acordo com o item na mochila
local function sincronizarVara(player: Player)
	local tool = temVaraTool(player)
	local tem = Inventario.qtd(player, ITEM) > 0
	if tem and not tool then
		local mochila = player:FindFirstChild("Backpack")
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if mochila and hum and hum.Health > 0 then
			criarVara().Parent = mochila
		end
	elseif not tem and tool then
		recolher(player)
		tool:Destroy()
	end
end

local function vender(player: Player)
	local nivel = Habilidades.nivel(player, "Pesca")
	local bonus = Niveis.bonusPagamento(nivel)
	local total, quantos = 0, 0
	for id, info in Config.Itens do
		if info.tipo == "peixe" then
			local n = Inventario.qtd(player, id)
			if n > 0 then
				local tirados = Inventario.tirar(player, id, n)
				total += math.floor(tirados * info.valor * bonus + 0.5)
				quantos += tirados
			end
		end
	end
	if quantos == 0 then
		Remotes.notificar(player, "🐟 Você não tem peixe. Pegue a vara de pescar e clique perto da água do lago.", Remotes.Cores.Amarelo)
		return
	end
	total = Config.ganhoVip(player, total) -- VIP ganha 50% a mais
	Dados.addDinheiro(player, total)
	Ranking.ganho(player, total)
	Missoes.registrar(player, "trabalho", 1)
	Remotes.notificar(player, ("🐟 Vendeu %d peixe(s): +$%d no banco"):format(quantos, total), Remotes.Cores.Verde)
end

local function comprarVara(player: Player)
	local preco = Config.Pesqueiro.precoVara
	if Inventario.qtd(player, ITEM) > 0 then
		Remotes.notificar(player, "🎣 Você já tem uma vara de pescar (está na sua barra).", Remotes.Cores.Amarelo)
		sincronizarVara(player)
		return
	end
	if Dados.getDinheiro(player) < preco then
		Remotes.notificar(player, ("🎣 A vara custa $%d no banco. Falta dinheiro."):format(preco), Remotes.Cores.Vermelho)
		return
	end
	Dados.addDinheiro(player, -preco)
	Inventario.adicionar(player, ITEM, 1)
	sincronizarVara(player)
	task.spawn(Dados.salvar, player)
	Remotes.notificar(player, "🎣 Vara de pescar comprada! Pegue na barra, vá para a beira do lago e clique perto da água.", Remotes.Cores.Verde)
end

function Pesca.iniciar()
	local pesqueiro = workspace:FindFirstChild("Pesqueiro")
	if not pesqueiro then
		warn("[Pesca] Pesqueiro não encontrado (Pesqueiro.iniciar precisa rodar antes)")
		return
	end
	local balcao = pesqueiro:FindFirstChild("BalcaoPeixaria", true)
	if balcao then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Vender peixes"
		prompt.ObjectText = "Peixaria"
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = balcao
		prompt.Triggered:Connect(vender)
	end
	local expositor = pesqueiro:FindFirstChild("ExpositorVaras", true)
	if expositor then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = ("Comprar vara ($%d)"):format(Config.Pesqueiro.precoVara)
		prompt.ObjectText = "Vara de pescar"
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = expositor
		prompt.Triggered:Connect(comprarVara)
	end
	-- a vara acompanha o item da mochila (comprou, morreu e perdeu, pegou do chão...)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(1)
			sincronizarVara(player)
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(3)
			for _, player in Players:GetPlayers() do
				sincronizarVara(player)
				-- andou para longe: a linha solta
				local l = linhas[player]
				local r = raiz(player)
				if l and (not r or (r.Position - l.origem).Magnitude > Config.Trabalhos.Pesca.distanciaMax) then
					recolher(player)
					Remotes.notificar(player, "A linha soltou: você se afastou de onde jogou.", Remotes.Cores.Vermelho)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(recolher)
end

return Pesca
