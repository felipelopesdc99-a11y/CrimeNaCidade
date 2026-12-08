--[[
	VISUAL DO PERSONAGEM (Config.Visual)
	- O jogador escolhe no menu inicial (ou no app 👕 Estilo): corpo, tom de pele, cabelo, rosto,
	  camisa (ou tatuagem) e calça, e na aba Estilo: casaco/moletom, boné/gorro/durag/capuz/máscara,
	  óculos/bandana e corrente — ou "usar meu avatar do Roblox".
	- A escolha é salva (Dados "Visual") e o boneco nasce com ela (Visual.carregarPersonagem, usado pelo Times).
	- Prévia: o servidor monta o boneco e coloca em PlayerGui > PreviaVisual (só aquele jogador vê); o menu
	  copia para a ViewportFrame. (ApplyDescription e CreateHumanoidModelFromDescription só rodam no servidor.)
	RemoteFunction "Visual": ("pegar") · ("previa", escolha) · ("salvar", escolha) · ("cortar", escolha)
	  · ("comprar", { loja = id, escolha = escolha })
- LOJAS (Config.LojasVisual, Sistemas/LojasVisual.lua preenche Visual.loja): itens com `preco` são comprados
  (banco) na loja do campo e ficam do jogador para sempre (`comprados`, salvo junto do visual, chave "campo:id").
  Fora da loja o "salvar" só aceita o que é grátis ou já é do jogador.
- CABELO: quem já tem visual salvo só troca o cabelo na BARBEARIA (Sistemas/Barbearia.lua preenche Visual.corte);
  o "salvar" mantém o cabelo antigo. Na primeira vez (personagem novo) o cabelo é livre.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local V = Config.Visual
local Visual = {}

-- preenchido pela Barbearia: { preco = n, pode = function(player) -> (ok, motivo), feito = function(player) }
Visual.corte = nil
-- preenchido pelas LojasVisual: { pode = function(player, lojaId) -> (ok, motivo), feito = function(player, lojaId) }
Visual.loja = nil

local comprados = {} -- [Player] = { ["campo:id"] = true } (roupas/tatuagens/joias que o jogador comprou)

local function itemDe(campo: string, indice: number?)
	local lista = V[V.campos[campo]]
	return lista and lista[indice or 1]
end

-- item grátis (roupa inicial) ou "nenhum"
local function livre(item): boolean
	return item == nil or item.id == 0 or not item.preco or item.preco <= 0
end

local function chave(campo: string, item): string
	return campo .. ":" .. tostring(item.id)
end

local function possui(player: Player, campo: string, item): boolean
	return livre(item) or (comprados[player] ~= nil and comprados[player][chave(campo, item)] == true)
end

local function listaComprados(player: Player): { string }
	local t = {}
	for k in comprados[player] or {} do
		table.insert(t, k)
	end
	return t
end

local escolhas = {} -- [Player] = escolha validada
local versaoPrevia = {} -- [Player] = número do último pedido de prévia (pedidos velhos são descartados)
local avatares = {} -- [userId] = HumanoidDescription do avatar do Roblox (cache)

-- confere a escolha que veio do cliente (nunca confie no cliente): devolve uma cópia limpa ou nil
local function validar(e)
	if typeof(e) ~= "table" then
		return nil
	end
	local function indice(valor, lista)
		return if typeof(valor) == "number" and lista[math.floor(valor)] ~= nil then math.floor(valor) else 1
	end
	local function numero(v)
		return if typeof(v) == "number" then math.floor(v) else nil
	end
	-- saves de antes das lojas (07/12/2026): as tatuagens ficavam no fim da lista de camisas (12..21) e as
	-- bandanas do rosto no fim da lista de óculos (8..11)
	local camisa, tatuagem = numero(e.camisa), numero(e.tatuagem)
	if tatuagem == nil and camisa and camisa > #V.camisas then
		tatuagem = camisa - #V.camisas + 1
		camisa = 1
	end
	local face, bandana = numero(e.face), numero(e.bandana)
	if bandana == nil and face and face > #V.faces then
		bandana = face - #V.faces + 1
		face = 1
	end
	local c = {
		genero = if typeof(e.genero) == "string" and V.corpos[e.genero] then e.genero else "Homem",
		pele = indice(e.pele, V.peles),
		cabelo = indice(e.cabelo, V.cabelos),
		rosto = indice(e.rosto, V.rostos),
		avatar = e.avatar == true,
	}
	local fontes = { camisa = camisa, tatuagem = tatuagem, face = face, bandana = bandana }
	for campo, nomeLista in V.campos do
		local valor = fontes[campo]
		if valor == nil then
			valor = e[campo]
		end
		c[campo] = indice(valor, V[nomeLista])
	end
	return c
end

local function avatarDoRoblox(player: Player): HumanoidDescription?
	if avatares[player.UserId] == nil then
		local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, player.UserId)
		avatares[player.UserId] = if ok then d else false
	end
	local d = avatares[player.UserId]
	return if d then d:Clone() else nil
end

function Visual.descricao(player: Player, e): HumanoidDescription
	if e.avatar then
		local d = avatarDoRoblox(player)
		if d then
			return d
		end
	end
	local d = Instance.new("HumanoidDescription")
	local function id(campo: string): number
		local item = itemDe(campo, e[campo])
		return if item then item.id else 0
	end
	local function juntar(...: string): string
		local t = {}
		for _, campo in { ... } do
			if id(campo) > 0 then
				table.insert(t, tostring(id(campo)))
			end
		end
		return table.concat(t, ",")
	end
	local corpo = V.corpos[e.genero]
	d.Torso, d.RightArm, d.LeftArm = corpo.Torso, corpo.RightArm, corpo.LeftArm
	d.LeftLeg, d.RightLeg = corpo.LeftLeg, corpo.RightLeg
	local pele = V.peles[e.pele]
	d.HeadColor, d.TorsoColor = pele, pele
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = pele, pele, pele, pele
	local chapeu = itemDe("chapeu", e.chapeu)
	local casaco = itemDe("casaco", e.casaco)
	local cabelo = V.cabelos[e.cabelo].id
	if chapeu.escondeCabelo or casaco.escondeCabelo then
		cabelo = 0 -- capuz, máscara e durag: o cabelo atravessava
	end
	d.HairAccessory = if cabelo > 0 then tostring(cabelo) else ""
	d.HatAccessory = juntar("chapeu", "orelha") -- boné/gorro + brincos
	d.FaceAccessory = juntar("face", "bandana", "dente") -- óculos + bandana + grillz
	d.NeckAccessory = juntar("pescoco")
	d.ShouldersAccessory = juntar("pulso") -- relógio
	d.Head = V.rostos[e.rosto].id -- cabeça já com rosto
	-- a tatuagem é uma camisa 2D transparente: fica no lugar da camisa 2D (a camiseta 3D vai por cima)
	d.Shirt = if id("tatuagem") > 0 then id("tatuagem") else id("camisa")
	d.Pants = id("calca")
	-- roupas 3D (layered): calça embaixo, camiseta, casaco por cima
	local camadas = {}
	for _, x in { { "calca3d", 2 }, { "blusa", 3 }, { "casaco", 5 } } do
		local item = itemDe(x[1], e[x[1]])
		if item and item.id > 0 and item.tipo then
			table.insert(camadas, { AssetId = item.id, AccessoryType = Enum.AccessoryType[item.tipo], IsLayered = true, Order = x[2] })
		end
	end
	if #camadas > 0 then
		d:SetAccessories(camadas, false)
	end
	return d
end

-- faz o boneco nascer com o visual escolhido (no lugar de player:LoadCharacter())
function Visual.carregarPersonagem(player: Player)
	local e = escolhas[player]
	if e then
		local ok, erro = pcall(function()
			player:LoadCharacterWithHumanoidDescription(Visual.descricao(player, e))
		end)
		if ok then
			return
		end
		warn("[Visual] Não consegui aplicar o visual, usando o avatar:", erro)
	end
	player:LoadCharacter()
end

function Visual.carregar(player: Player, salvo)
	escolhas[player] = validar(salvo)
	local meus = {}
	if typeof(salvo) == "table" and typeof(salvo.comprados) == "table" then
		for _, k in salvo.comprados do
			if typeof(k) == "string" then
				meus[k] = true
			end
		end
	elseif escolhas[player] then
		-- save de antes das lojas: o que ele já vestia passa a ser dele
		for campo in V.campos do
			local item = itemDe(campo, escolhas[player][campo])
			if not livre(item) then
				meus[chave(campo, item)] = true
			end
		end
	end
	comprados[player] = meus
	player:SetAttribute("TemVisual", escolhas[player] ~= nil)
	task.spawn(function()
		local pasta = Instance.new("Folder")
		pasta.Name = "PreviaVisual"
		pasta.Parent = player:WaitForChild("PlayerGui")
	end)
end

-- Onde a prévia é montada por um instante: longe da cidade, no alto (ninguém vê).
-- Cabelos 3D (com WrapLayer) e roupas 3D só se encaixam no corpo quando o boneco está no Workspace;
-- montado fora dele, o cabelo ficava ~2 studs abaixo da cabeça na prévia.
local LUGAR_PREVIA = CFrame.new(0, 3000, 0)

local ACOES = {}

function ACOES.pegar(player: Player)
	local e = escolhas[player]
	return true, if e then table.clone(e) else table.clone(V.padrao), listaComprados(player)
end

function ACOES.previa(player: Player, e)
	e = validar(e)
	if not e then
		return false
	end
	versaoPrevia[player] = (versaoPrevia[player] or 0) + 1
	local minha = versaoPrevia[player]
	local ok, modelo = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Visual.descricao(player, e), Enum.HumanoidRigType.R15)
	end)
	if not ok or not modelo then
		return false
	end
	if minha ~= versaoPrevia[player] or not player.Parent then
		modelo:Destroy() -- já chegou um pedido mais novo
		return false
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy() -- sem scripts (o modelo vai para a PlayerGui)
		end
	end
	local raiz = modelo:FindFirstChild("HumanoidRootPart")
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum then
		modelo:Destroy()
		return false
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	raiz.Anchored = true
	modelo:PivotTo(LUGAR_PREVIA)
	modelo.Parent = workspace -- a Roblox encaixa cabelo e acessórios no corpo
	for _ = 1, 6 do
		RunService.Heartbeat:Wait()
	end
	if minha ~= versaoPrevia[player] or not player.Parent then
		modelo:Destroy()
		return false
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true -- congela do jeito que ficou encaixado
		end
	end
	modelo:PivotTo(CFrame.new(0, 0, 0))
	modelo.Name = "Previa"
	local pasta = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("PreviaVisual")
	if not pasta then
		modelo:Destroy()
		return false
	end
	pasta:ClearAllChildren()
	modelo.Parent = pasta
	return true
end

-- guarda a escolha e, se já está jogando, troca o visual na hora
local function aplicar(player: Player, e)
	escolhas[player] = e
	player:SetAttribute("TemVisual", true)
	-- já está jogando: troca o visual na hora
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		-- arma na mão: guarda antes e pega de volta depois. Trocar de corpo troca a MÃO do boneco e a solda que
		-- prende a arma se perde: a arma caía no chão e sumia (achado na sessão de armas, 04/12/2026)
		local naMao = player.Character:FindFirstChildOfClass("Tool")
		if naMao then
			hum:UnequipTools()
		end
		pcall(function()
			hum:ApplyDescription(Visual.descricao(player, e))
		end)
		if naMao and naMao.Parent == player:FindFirstChildOfClass("Backpack") and hum.Health > 0 then
			hum:EquipTool(naMao)
		end
	end
	task.spawn(Dados.salvar, player)
end

function ACOES.salvar(player: Player, e)
	e = validar(e)
	if not e then
		return false
	end
	local antigo = escolhas[player]
	if antigo then
		e.cabelo = antigo.cabelo -- cabelo só muda na barbearia
	end
	-- fora da loja só veste o que é grátis ou já é do jogador
	for campo in V.campos do
		if not possui(player, campo, itemDe(campo, e[campo])) then
			local volta = antigo and antigo[campo]
			e[campo] = if volta and possui(player, campo, itemDe(campo, volta)) then volta else V.padrao[campo]
		end
	end
	aplicar(player, e)
	return true
end

-- LOJAS DE VISUAL: veste o que escolheu nos campos daquela loja e cobra do banco o que ainda não é dele
function ACOES.comprar(player: Player, arg)
	local hook = Visual.loja
	local LV = Config.LojasVisual
	if not hook or typeof(arg) ~= "table" or typeof(arg.loja) ~= "string" or not LV.lojas[arg.loja] then
		return false, "A loja está fechada"
	end
	local lojaId = arg.loja
	local novo = validar(arg.escolha)
	if not novo then
		return false, "Escolha alguma coisa"
	end
	local ok, motivo = hook.pode(player, lojaId)
	if not ok then
		return false, motivo
	end
	local atual = table.clone(escolhas[player] or V.padrao)
	local custo, novos = 0, {}
	for campo, dono in LV.campos do
		if dono == lojaId then
			local item = itemDe(campo, novo[campo])
			if not possui(player, campo, item) then
				custo += item.preco
				table.insert(novos, chave(campo, item))
			end
			atual[campo] = novo[campo]
		end
	end
	if custo > 0 and Dados.getDinheiro(player) < custo then
		return false, ("Você precisa de $%d no banco"):format(custo)
	end
	if custo > 0 then
		Dados.addDinheiro(player, -custo)
	end
	comprados[player] = comprados[player] or {}
	for _, k in novos do
		comprados[player][k] = true
	end
	atual.avatar = false -- a roupa da loja usa o visual do jogo (sai do avatar do Roblox)
	aplicar(player, atual)
	hook.feito(player, lojaId)
	local msg = if custo > 0 then ("Comprado! -$%d do banco"):format(custo) else "Visual trocado"
	Remotes.notificar(player, LV.lojas[lojaId].emoji .. " " .. msg, Remotes.Cores.Verde)
	return true, msg, listaComprados(player)
end

-- BARBEARIA: troca só o cabelo, cobrando do banco (o mesmo cabelo não cobra)
function ACOES.cortar(player: Player, e)
	local corte = Visual.corte
	if not corte then
		return false, "A barbearia está fechada"
	end
	local novo = validar(e)
	if not novo then
		return false, "Escolha um cabelo"
	end
	local ok, motivo = corte.pode(player)
	if not ok then
		return false, motivo
	end
	local atual = table.clone(escolhas[player] or V.padrao)
	if atual.cabelo == novo.cabelo and not atual.avatar then
		corte.feito(player)
		return true, "Cabelo igual: não cobrou nada"
	end
	if Dados.getDinheiro(player) < corte.preco then
		return false, ("Você precisa de $%d no banco"):format(corte.preco)
	end
	Dados.addDinheiro(player, -corte.preco)
	atual.cabelo = novo.cabelo
	atual.avatar = false -- o corte usa o visual do jogo (sai do avatar do Roblox)
	aplicar(player, atual)
	corte.feito(player)
	local msg = ("Corte novo! -$%d do banco"):format(corte.preco)
	Remotes.notificar(player, "💈 " .. msg, Remotes.Cores.Verde)
	return true, msg
end

-- RELÓGIO NO PULSO (Felipe, 08/12/2026: "relógio está bugando no braço"): o relógio do catálogo é acessório de
-- OMBRO, preso no tronco. Quando o braço mexe (arma, soco, poses) ele ficava parado no ar onde o pulso estava.
-- Aqui todo acessório pequeno que fica no antebraço/mão com o boneco em pé é soldado na peça do braço.
local PECAS_PULSO = { "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm" }

local function relacaoJunta(j: Instance): CFrame?
	-- onde a Part1 fica em relação à Part0, sem a animação (Transform)
	if j:IsA("Motor6D") then
		return j.C0 * j.C1:Inverse()
	elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
		return j.Attachment0.CFrame * j.Attachment1.CFrame:Inverse()
	end
	return nil
end

-- CFrame de repouso de cada peça em relação ao UpperTorso (subindo pelas juntas até ele)
local function repousoNoTronco(personagem: Model, peca: BasePart): CFrame?
	local tronco = personagem:FindFirstChild("UpperTorso")
	local cf = CFrame.identity
	local atual = peca
	for _ = 1, 6 do
		if atual == tronco then
			return cf
		end
		local junta
		for _, j in personagem:GetDescendants() do
			if (j:IsA("Motor6D") and j.Part1 == atual)
				or (j:IsA("AnimationConstraint") and j.Attachment1 and j.Attachment1.Parent == atual
					and j.Attachment0 and j.Attachment0.Parent and j.Attachment0.Parent:IsA("BasePart")) then
				junta = j
				break
			end
		end
		if not junta then
			return nil
		end
		local rel = relacaoJunta(junta)
		local pai = if junta:IsA("Motor6D") then junta.Part0 else junta.Attachment0.Parent
		if not rel or not pai then
			return nil
		end
		cf = rel * cf
		atual = pai
	end
	return nil
end

local function prenderNoPulso(personagem: Model, acessorio: Accessory)
	local alca = acessorio:FindFirstChild("Handle")
	if not (alca and alca:IsA("BasePart")) then
		return
	end
	if acessorio.AccessoryType == Enum.AccessoryType.Hat or acessorio.AccessoryType == Enum.AccessoryType.Hair
		or acessorio.AccessoryType == Enum.AccessoryType.Face then
		return
	end
	if alca.Size.Magnitude > 3 then
		return -- grande demais para ser relógio/pulseira
	end
	-- o Roblox prende o acessório com "AccessoryRigidConstraint" (RigidConstraint entre 2 Attachments) ou,
	-- no jeito antigo, com o Weld "AccessoryWeld"
	local solda
	local t0 = os.clock()
	while os.clock() - t0 < 5 and acessorio.Parent == personagem do
		solda = alca:FindFirstChild("AccessoryRigidConstraint") or alca:FindFirstChild("AccessoryWeld")
		if solda then
			break
		end
		task.wait(0.1)
	end
	if not solda or acessorio.Parent ~= personagem then
		return
	end
	local base, attCorpo -- peça do corpo onde está preso e (rígido) o Attachment do lado do corpo
	if solda:IsA("RigidConstraint") then
		local a0, a1 = solda.Attachment0, solda.Attachment1
		if not (a0 and a1) then
			return
		end
		attCorpo = if a0.Parent == alca then a1 else a0
		base = attCorpo.Parent
	elseif solda:IsA("Weld") then
		base = solda.Part1
	end
	if not (base and base:IsA("BasePart")) then
		return
	end
	local baseNoTronco = repousoNoTronco(personagem, base)
	if not baseNoTronco then
		return
	end
	local alcaNoTronco
	if attCorpo then
		local attAlca = if solda.Attachment0 == attCorpo then solda.Attachment1 else solda.Attachment0
		alcaNoTronco = baseNoTronco * attCorpo.CFrame * attAlca.CFrame:Inverse()
	else
		-- Part0.CFrame * C0 = Part1.CFrame * C1  →  alça = base * C1 * C0⁻¹
		alcaNoTronco = baseNoTronco * solda.C1 * solda.C0:Inverse()
	end
	local melhor, melhorCF, melhorD = nil, nil, math.huge
	for _, nome in PECAS_PULSO do
		local peca = personagem:FindFirstChild(nome)
		if peca and peca:IsA("BasePart") and peca ~= base then
			local cf = repousoNoTronco(personagem, peca)
			if cf then
				local local_ = cf:PointToObjectSpace(alcaNoTronco.Position)
				local folga = peca.Size / 2 + Vector3.new(0.6, 0.6, 0.6)
				if math.abs(local_.X) <= folga.X and math.abs(local_.Y) <= folga.Y and math.abs(local_.Z) <= folga.Z
					and local_.Magnitude < melhorD then
					melhor, melhorCF, melhorD = peca, cf, local_.Magnitude
				end
			end
		end
	end
	if not melhor then
		return
	end
	if attCorpo then
		-- Attachment novo no braço, no mesmo lugar (em repouso) do Attachment do tronco
		local novo = Instance.new("Attachment")
		novo.Name = "PulsoAcessorio"
		novo.CFrame = melhorCF:Inverse() * baseNoTronco * attCorpo.CFrame
		novo.Parent = melhor
		if solda.Attachment0 == attCorpo then
			solda.Attachment0 = novo
		else
			solda.Attachment1 = novo
		end
	else
		local w = Instance.new("Weld")
		w.Name = "SoldaPulso"
		w.Part0 = melhor
		w.Part1 = alca
		w.C0 = melhorCF:Inverse() * alcaNoTronco
		w.Parent = alca
		solda:Destroy()
	end
	acessorio:SetAttribute("NoPulso", melhor.Name)
end

local function vigiarPulso(personagem: Model)
	local function ver(filho)
		if filho:IsA("Accessory") then
			task.spawn(prenderNoPulso, personagem, filho)
		end
	end
	for _, f in personagem:GetChildren() do
		ver(f)
	end
	personagem.ChildAdded:Connect(ver)
end

function Visual.iniciar()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(vigiarPulso)
		if player.Character then
			vigiarPulso(player.Character)
		end
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(vigiarPulso)
		if player.Character then
			vigiarPulso(player.Character)
		end
	end
	Dados.registrar("Visual", function(player)
		local e = escolhas[player]
		if not e then
			return nil
		end
		local t = table.clone(e)
		t.comprados = listaComprados(player)
		return t
	end)
	Remotes.Visual.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false
		end
		return f(player, arg)
	end
	Players.PlayerRemoving:Connect(function(player)
		versaoPrevia[player] = nil
		avatares[player.UserId] = nil
		task.delay(10, function() -- espera o salvamento ler a escolha
			escolhas[player] = nil
			comprados[player] = nil
		end)
	end)
end

return Visual
