--[[
	VEÍCULOS: concessionária, garagem (app do celular) e direção.
	- Os modelos 3D ficam em ServerStorage > VeiculosCompraveis; preço e velocidade em Config.Veiculos.
	- Cada veículo é montado na hora:
	    chassi invisível (é ele que bate nas coisas) + 4 rodas físicas com dobradiças
	    (motor nas 4 rodas; as da frente viram girando o encaixe) + o modelo 3D por cima, sem colisão.
	  Nos carros que têm as rodas separadas no modelo, as rodas do modelo giram junto.
	  Motos e bicicletas usam 4 rodas invisíveis (mais estável) e uma força que as mantém em pé.
	- CADEADO: o veículo chega TRANCADO (só o dono dirige; quem sentar é tirado). Destrancado, qualquer um
	  pode dirigir (emprestar para um amigo). Trancar/destrancar: tecla L (VeiculosCliente) ou botão no app
	  Garagem → remote Veiculo("trancar"). Trancar com outra pessoa dirigindo tira ela do banco.
	- E perto do veículo para entrar. Um veículo por jogador: some ao chamar outro,
	  ao guardar pelo celular ou ao sair do jogo.
	- Compras ficam salvas (Dados.registrar "Veiculos").
	- ALUGADOS (loja de Robux): o prazo fica gravado no próprio carro (`vence[id]` = os.time() do servidor, salvo
	  junto). Carro vencido não carrega, não é chamado e sai da garagem — online ou offline, em qualquer ordem.
	  Atributo "VeiculosVence" (JSON { id = fim }) para a Garagem mostrar a contagem.
]]
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local Veiculos = {}

local donos = {} -- [Player] = { ids comprados }
local vence = {} -- [Player] = { [id] = os.time() do fim } (só carro alugado; sem entrada = para sempre)
local corNeon = {} -- [Player] = índice em Config.Neon.cores (0 = desligado)
local ativos = {} -- [Player] = dados do veículo na rua
local ultimaChamada = {} -- [Player] = os.clock()
local ultimaBuzina = {} -- [Player] = os.clock()

local pastaRua: Folder? = nil -- Workspace > Veiculos

-- boneco R15 sentado: do meio do banco até o alto da cabeça (3,8) + cabelo/chapéu (~0,6) + folga até o teto;
-- o banco não desce abaixo de BANCO_MINIMO. Com 4,05 o cabelo ainda furava o teto do Muscle 67 (04/12).
local CABECA_SENTADO = 4.55
local BANCO_MINIMO = -0.3 -- pode descer (hipercarro): quem está sentado fica sem colisão (ver corpoSemColisao)
local GRUPO_SENTADO = "Sentado"
PhysicsService:RegisterCollisionGroup(GRUPO_SENTADO)
PhysicsService:CollisionGroupSetCollidable(GRUPO_SENTADO, "Default", false)
PhysicsService:CollisionGroupSetCollidable(GRUPO_SENTADO, GRUPO_SENTADO, false)

---------------------------------------------------------------------------
-- DONOS (compras)
---------------------------------------------------------------------------
local function publicarLista(player: Player)
	player:SetAttribute("VeiculosComprados", table.concat(donos[player] or {}, ","))
	local v = vence[player]
	player:SetAttribute("VeiculosVence", if v and next(v) then HttpService:JSONEncode(v) else nil)
end

local function vencido(player: Player, id: string): boolean
	local fim = vence[player] and vence[player][id]
	return fim ~= nil and fim <= os.time()
end

function Veiculos.carregar(player: Player, salvo)
	local lista = {}
	-- formato novo: { lista = {ids}, neon = n }; o antigo era só a lista
	local neon = 1
	if typeof(salvo) == "table" and typeof(salvo.lista) == "table" then
		if typeof(salvo.neon) == "number" and salvo.neon >= 0 and salvo.neon <= #Config.Neon.cores then
			neon = math.floor(salvo.neon)
		end
	end
	local prazos = {}
	local agora = os.time()
	if typeof(salvo) == "table" and typeof(salvo.vence) == "table" then
		for id, fim in salvo.vence do
			if typeof(id) == "string" and typeof(fim) == "number" then
				prazos[id] = fim
			end
		end
	end
	if typeof(salvo) == "table" and typeof(salvo.lista) == "table" then
		salvo = salvo.lista
	end
	corNeon[player] = neon
	player:SetAttribute("CorNeon", neon)
	if typeof(salvo) == "table" then
		for _, id in salvo do
			-- aluguel vencido (mesmo com o jogador fora do jogo) nem volta para a garagem
			if typeof(id) == "string" and Config.Veiculos[id] and not table.find(lista, id) and not (prazos[id] and prazos[id] <= agora) then
				table.insert(lista, id)
			end
		end
	end
	for id in prazos do
		if not table.find(lista, id) then
			prazos[id] = nil
		end
	end
	vence[player] = prazos
	donos[player] = lista
	publicarLista(player)
	player:SetAttribute("VeiculoAtivo", "")
end

function Veiculos.tem(player: Player, id: string): boolean
	return donos[player] ~= nil and table.find(donos[player], id) ~= nil and not vencido(player, id)
end

-- ate = os.time() do fim do aluguel; nil = para sempre (comprado). Só a loja de Robux passa ate.
function Veiculos.adicionar(player: Player, id: string, ate: number?)
	if not donos[player] or not Config.Veiculos[id] then
		return
	end
	if not table.find(donos[player], id) then
		table.insert(donos[player], id)
	end
	vence[player] = vence[player] or {}
	vence[player][id] = ate
	publicarLista(player)
end

-- fim do aluguel do carro (nil = para sempre ou não tem)
function Veiculos.venceEm(player: Player, id: string): number?
	return vence[player] and vence[player][id]
end

-- tira da garagem os carros com aluguel vencido; devolve os ids tirados
function Veiculos.limparVencidos(player: Player): { string }
	local tirados = {}
	for _, id in table.clone(donos[player] or {}) do
		if vencido(player, id) then
			Veiculos.remover(player, id)
			table.insert(tirados, id)
		end
	end
	return tirados
end

-- tira um veículo da garagem do jogador (aluguel da loja de Robux que acabou); guarda se estiver na rua
function Veiculos.remover(player: Player, id: string)
	local lista = donos[player]
	local i = lista and table.find(lista, id)
	if not i then
		return
	end
	if player:GetAttribute("VeiculoAtivo") == id then
		Veiculos.guardar(player)
	end
	table.remove(lista, i)
	if vence[player] then
		vence[player][id] = nil
	end
	publicarLista(player)
end

---------------------------------------------------------------------------
-- MODELO 3D: clona, deixa o comprimento no eixo Z (frente para -Z), escala e
-- encosta a base no chão (y = 0), centralizado em x/z = 0
---------------------------------------------------------------------------
local function caixa(objeto: Instance): (Vector3, Vector3)
	local mn = Vector3.one * math.huge
	local mx = -Vector3.one * math.huge
	local partes = if objeto:IsA("BasePart") then { objeto } else objeto:GetDescendants()
	for _, p in partes do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for _, s in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1),
				Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1) } do
				local w = p.CFrame:PointToWorldSpace(h * s)
				mn = mn:Min(w)
				mx = mx:Max(w)
			end
		end
	end
	return mn, mx
end

-- o que não pode ficar no modelo 3D (é só casca): scripts, sons, bancos, juntas e forças antigas
local function lixoDoModelo(d: Instance): boolean
	return d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Seat") or d:IsA("VehicleSeat")
		or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("BodyMover")
		or d:IsA("Humanoid") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Tool")
end

local function prepararVisual(id: string): Model?
	local info = Config.Veiculos[id]
	local pasta = ServerStorage:FindFirstChild("VeiculosCompraveis")
	local molde = pasta and info and pasta:FindFirstChild(info.modelo or id)
	if not info or not molde or not molde:IsA("Model") then
		warn("[Veiculos] Modelo não encontrado em ServerStorage > VeiculosCompraveis:", id)
		return nil
	end
	local visual = molde:Clone()
	for _, d in visual:GetDescendants() do
		if lixoDoModelo(d) then
			d:Destroy()
		end
	end
	for _, d in visual:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		end
	end
	visual:PivotTo(CFrame.new())
	local mn, mx = caixa(visual)
	local tam = mx - mn
	local giro = info.giro or 0
	if tam.X > tam.Z then
		giro += 90 -- modelo deitado no eixo X: gira para o comprimento ficar em Z
	end
	visual:PivotTo(CFrame.Angles(0, math.rad(giro), 0) * visual:GetPivot())
	mn, mx = caixa(visual)
	tam = mx - mn
	if tam.Z > 0 then
		visual:ScaleTo(visual:GetScale() * info.comprimento / tam.Z)
	end
	mn, mx = caixa(visual)
	local centro = (mn + mx) / 2
	visual:PivotTo(visual:GetPivot() + Vector3.new(-centro.X, -mn.Y, -centro.Z))
	visual.Name = "Modelo"
	return visual
end

---------------------------------------------------------------------------
-- MONTAGEM do veículo que anda (tudo ancorado na origem; quem chama posiciona e solta)
---------------------------------------------------------------------------
local function novaParte(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function anexo(pai: BasePart, posMundo: Vector3, orientacao: Vector3?): Attachment
	local a = Instance.new("Attachment")
	a.Position = pai.CFrame:PointToObjectSpace(posMundo)
	if orientacao then
		a.Orientation = orientacao
	end
	a.Parent = pai
	return a
end

local function montar(player: Player, id: string)
	local info = Config.Veiculos[id]
	local visual = prepararVisual(id)
	if not visual then
		return nil
	end
	local mn, mx = caixa(visual)
	local tam = mx - mn
	local duasRodas = info.tipo == "moto" or info.tipo == "bike"

	local modelo = Instance.new("Model")
	modelo.Name = "Veiculo_" .. player.Name
	modelo:SetAttribute("Dono", player.UserId)
	modelo:SetAttribute("VeiculoId", id)

	-- RODAS: usa as rodas do modelo quando existem (carros da rgsdev), senão calcula
	-- roda do modelo = peça OU grupo (Model/Folder) com "wheel" no nome (o grupo inteiro gira junto)
	local rodasModelo = {} -- { partes, pos, raio, largura }
	local function dentroDeRoda(d: Instance): boolean
		local pai = d.Parent
		while pai and pai ~= visual do
			if pai.Name:lower():find("wheel") then
				return true
			end
			pai = pai.Parent
		end
		return false
	end
	for _, p in visual:GetDescendants() do
		if (p:IsA("BasePart") or p:IsA("Model") or p:IsA("Folder")) and p.Name:lower():find("wheel") and not dentroDeRoda(p) then
			local partes = if p:IsA("BasePart") then { p } else {}
			for _, d in p:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(partes, d)
				end
			end
			if #partes > 0 then
				local a, b = caixa(p)
				local t = b - a
				table.insert(rodasModelo, { partes = partes, pos = (a + b) / 2, raio = math.max(t.Y, t.Z) / 2, largura = t.X })
			end
		end
	end
	local rodas = {} -- { pos, raio, largura, frente, visual = { partes } }
	if #rodasModelo == 4 then
		for _, r in rodasModelo do
			table.insert(rodas, { pos = r.pos, raio = r.raio, largura = math.max(r.largura, 0.6), frente = r.pos.Z < 0, visual = r.partes })
		end
	else
		local raio = if duasRodas then math.clamp(tam.Z * 0.16, 0.7, 1.6) else math.clamp(tam.Y * 0.22, 0.9, 2.2)
		local meiaBitola = if duasRodas then 1.3 else math.max(tam.X / 2 - 0.5, 1.2)
		local meioEixo = tam.Z / 2 - raio * 1.1
		for _, z in { -meioEixo, meioEixo } do
			for _, x in { -meiaBitola, meiaBitola } do
				table.insert(rodas, { pos = Vector3.new(x, raio, z), raio = raio, largura = 0.8, frente = z < 0 })
			end
		end
	end
	local raio = rodas[1].raio

	-- CHASSI = casco de colisão (bem acima do chão: quem encosta no meio-fio é a mola, não o casco)
	local base = math.max(raio * 1.05, 0.9)
	local topo = math.max(base + 1, tam.Y * (if duasRodas then 0.55 else 0.75))
	local chassi = novaParte({
		Name = "Chassi", Size = Vector3.new(math.max(tam.X * 0.92, 2), topo - base, tam.Z * 0.94),
		CFrame = CFrame.new(0, (base + topo) / 2, 0), Transparency = 1, CanCollide = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.3, 0, 1, 1), Parent = modelo,
	})
	modelo.PrimaryPart = chassi

	-- BANCO do motorista
	local xBanco = if duasRodas then 0 else -tam.X * 0.18
	local zBanco = if duasRodas then tam.Z * 0.08 else tam.Z * 0.02
	local yBanco = if duasRodas then tam.Y * 0.42 else base + 0.4
	if not duasRodas then
		-- carro baixo: desce o banco até a cabeça ficar embaixo do teto (a cabeça saía pelo teto dos esportivos).
		-- teto = ponto mais alto das peças do modelo que ficam em cima do lugar do motorista
		local teto = 0
		for _, p in visual:GetDescendants() do
			if p:IsA("BasePart") and p.Size.Magnitude > 0.3 then
				local a, b = caixa(p)
				if xBanco >= a.X and xBanco <= b.X and zBanco >= a.Z and zBanco <= b.Z then
					teto = math.max(teto, b.Y)
				end
			end
		end
		if teto > 0 then
			yBanco = math.clamp(teto - CABECA_SENTADO, BANCO_MINIMO, yBanco)
		end
	end
	local banco = Instance.new("VehicleSeat")
	banco.Name = "Banco"
	banco.Size = Vector3.new(1.6, 0.4, 1.6)
	banco.CFrame = CFrame.new(xBanco, yBanco, zBanco)
	banco.Transparency = 1
	banco.CanCollide = false
	banco.Anchored = true
	banco.Massless = true
	banco.MaxSpeed = 0 -- quem move o veículo é este script, não o banco
	banco.Torque = 0
	banco.HeadsUpDisplay = false
	banco:SetAttribute("DistanciaCamera", math.max(14, tam.Z * 1.15))
	banco:SetAttribute("Pose", info.tipo) -- pose de quem dirige (Poses.lua / Config.PosePilotar)
	banco.Parent = modelo
	local soldaBanco = Instance.new("WeldConstraint")
	soldaBanco.Part0 = chassi
	soldaBanco.Part1 = banco
	soldaBanco.Parent = banco

	-- MODELO 3D soldado no chassi (as rodas do modelo vão soldadas nas rodas físicas, mais abaixo)
	visual.Parent = modelo
	local ehRodaVisual = {}
	for _, r in rodas do
		for _, p in r.visual or {} do
			ehRodaVisual[p] = true
		end
	end
	for _, p in visual:GetDescendants() do
		if p:IsA("BasePart") and not ehRodaVisual[p] then
			local w = Instance.new("WeldConstraint")
			w.Part0 = chassi
			w.Part1 = p
			w.Parent = p
		end
	end

	-- RODAS = PONTOS DE SUSPENSÃO (física de jogo, 04/12/2026). Não há roda física: cada "RodaN" é uma peça
	-- invisível SEM colisão presa no chassi por um Motor6D ("Eixo"). Quem dirige (VeiculosCliente) lança uma
	-- esfera para baixo de cada roda e empurra o chassi como uma mola; degrau, meio-fio e morro só comprimem a
	-- mola (antes a roda cilíndrica batia na quina e o carro empacava). O Transform do Eixo (local, em todo
	-- cliente) desce/sobe, vira e gira a roda do modelo, que vai soldada na RodaN.
	local zMin, zMax = math.huge, -math.huge
	for i, r in rodas do
		zMin = math.min(zMin, r.pos.Z)
		zMax = math.max(zMax, r.pos.Z)
		local roda = novaParte({
			Name = "Roda" .. i, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(r.pos), Transparency = 1,
			CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, Parent = modelo,
		})
		roda:SetAttribute("Raio", r.raio)
		roda:SetAttribute("Frente", r.frente)
		local eixo = Instance.new("Motor6D")
		eixo.Name = "Eixo"
		eixo.Part0 = chassi
		eixo.Part1 = roda
		eixo.C0 = chassi.CFrame:ToObjectSpace(CFrame.new(r.pos))
		eixo.Parent = roda
		for _, p in r.visual or {} do
			local w = Instance.new("WeldConstraint")
			w.Part0 = roda
			w.Part1 = p
			w.Parent = p
		end
	end
	modelo:SetAttribute("EntreEixos", math.max(zMax - zMin, 2))
	modelo:SetAttribute("Simulador", 0) -- UserId de quem simula a física (dono da rede); 0 = ninguém ainda
	-- forças da suspensão (o cliente que simula escreve nelas a cada quadro)
	local centro = anexo(chassi, chassi.Position)
	centro.Name = "Centro"
	local mola = Instance.new("VectorForce")
	mola.Name = "Suspensao"
	mola.Attachment0 = centro
	mola.RelativeTo = Enum.ActuatorRelativeTo.World
	mola.ApplyAtCenterOfMass = true
	mola.Force = Vector3.zero
	mola.Parent = chassi
	local torque = Instance.new("Torque")
	torque.Name = "SuspensaoGiro"
	torque.Attachment0 = centro
	torque.RelativeTo = Enum.ActuatorRelativeTo.World
	torque.Torque = Vector3.zero
	torque.Parent = chassi
	local partesFisicas = { chassi }

	-- NEON EMBAIXO (esportivos): faixa de neon sob o chassi + luz colorida no chão
	local neon = nil
	if info.neon then
		local folga = math.min(0.9, raio * 0.5)
		local faixa = novaParte({
			-- moto/bike: faixa fina embaixo do quadro (a placa larga do carro aparecia de lado como um tapete)
			Name = "Neon", Size = if info.tipo == "carro" then Vector3.new(math.max(tam.X * 0.8, 1.5), 0.15, tam.Z * 0.82)
				else Vector3.new(0.35, 0.12, tam.Z * 0.5),
			CFrame = CFrame.new(0, folga, 0), Material = Enum.Material.Neon, Transparency = 0.15,
			CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false, Parent = modelo,
		})
		local luzChao = Instance.new("SurfaceLight")
		luzChao.Face = Enum.NormalId.Bottom
		luzChao.Angle = 120
		luzChao.Range = Config.Neon.alcance
		luzChao.Brightness = Config.Neon.brilho
		luzChao.Parent = faixa
		local luzes = { luzChao }
		for _, z in { -tam.Z * 0.3, tam.Z * 0.3 } do
			local a = anexo(faixa, Vector3.new(0, folga - 0.2, z))
			local ponto = Instance.new("PointLight")
			ponto.Range = Config.Neon.alcance * 0.8
			ponto.Brightness = Config.Neon.brilho * 0.6
			ponto.Shadows = false
			ponto.Parent = a
			table.insert(luzes, ponto)
		end
		local w = Instance.new("WeldConstraint")
		w.Part0 = chassi
		w.Part1 = faixa
		w.Parent = faixa
		neon = { faixa = faixa, luzes = luzes }
	end

	-- MANTER EM PÉ: não deixa capotar (e segura motos e bicicletas de pé)
	local alinhar = Instance.new("AlignOrientation")
	alinhar.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alinhar.AlignType = Enum.AlignType.PrimaryAxisParallel
	alinhar.PrimaryAxis = Vector3.yAxis
	alinhar.Attachment0 = anexo(chassi, chassi.Position, Vector3.new(0, 0, 90))
	alinhar.Responsiveness = 12
	alinhar.Parent = chassi

	-- PROMPT para entrar
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Dirigir"
	prompt.ObjectText = info.nome
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = math.max(10, tam.X)
	prompt.RequiresLineOfSight = false
	prompt.Parent = banco

	return {
		modelo = modelo, info = info, id = id, banco = banco, chassi = chassi, prompt = prompt,
		raio = raio, partes = partesFisicas, alinhar = alinhar, neon = neon,
		tamanho = Vector3.new(chassi.Size.X, topo, tam.Z),
	}
end

---------------------------------------------------------------------------
-- RUA: chamar / guardar / trancar
---------------------------------------------------------------------------
-- tira alguém do banco: só Sit = false no mesmo instante em que sentou não funciona (a solda ainda
-- está sendo criada), então espera um quadro, desliga o Sit e apaga a solda do banco
local function tirarDoBanco(banco: VehicleSeat, ocupante: Humanoid)
	task.defer(function()
		if banco.Occupant ~= ocupante then
			return
		end
		ocupante.Sit = false
		ocupante.Jump = true
		local solda = banco:FindFirstChild("SeatWeld")
		if solda then
			solda:Destroy()
		end
	end)
end

local function mostrarCadeado(player: Player, v)
	v.prompt.ObjectText = (if v.trancado then "🔒 " else "🔓 ") .. v.info.nome
	v.modelo:SetAttribute("Trancado", v.trancado)
	player:SetAttribute("VeiculoTrancado", v.trancado)
end

-- pinta o neon com a cor escolhida pelo dono (0 = desligado)
local function pintarNeon(player: Player, v)
	if not v.neon then
		return
	end
	local n = corNeon[player] or 1
	local cor = Config.Neon.cores[n]
	v.neon.faixa.Transparency = if cor then 0.15 else 1
	if cor then
		v.neon.faixa.Color = cor.cor
	end
	for _, luz in v.neon.luzes do
		luz.Enabled = cor ~= nil
		if cor then
			luz.Color = cor.cor
		end
	end
end

-- N (ou o app) troca a cor do neon: passa para a próxima e depois desliga
function Veiculos.trocarNeon(player: Player): (boolean, string)
	local n = ((corNeon[player] or 1) + 1) % (#Config.Neon.cores + 1)
	corNeon[player] = n
	player:SetAttribute("CorNeon", n)
	local v = ativos[player]
	if v then
		pintarNeon(player, v)
	end
	local cor = Config.Neon.cores[n]
	if v and not v.neon then
		return true, "Esse veículo não tem neon (só os esportivos). Cor guardada: " .. (if cor then cor.nome else "desligado") .. "."
	end
	return true, if cor then "💡 Neon " .. cor.nome .. "." else "💡 Neon desligado."
end

-- trancar = true/false; nil inverte
function Veiculos.trancar(player: Player, trancar: boolean?): (boolean, string)
	local v = ativos[player]
	if not v then
		return false, "Você não tem veículo na rua."
	end
	if trancar == nil then
		trancar = not v.trancado
	end
	v.trancado = trancar
	mostrarCadeado(player, v)
	if trancar then
		local ocupante = v.banco.Occupant
		local quem = ocupante and Players:GetPlayerFromCharacter(ocupante.Parent)
		if ocupante and quem ~= player then
			tirarDoBanco(v.banco, ocupante)
			if quem then
				Remotes.notificar(quem, "🔒 O dono trancou o veículo.", Remotes.Cores.Vermelho)
			end
		end
		return true, "🔒 " .. v.info.nome .. " trancado: só você dirige."
	end
	return true, "🔓 " .. v.info.nome .. " destrancado: qualquer um pode dirigir."
end

function Veiculos.guardar(player: Player)
	local v = ativos[player]
	ativos[player] = nil
	if v and v.modelo then
		v.modelo:Destroy()
	end
	if player.Parent then
		player:SetAttribute("VeiculoAtivo", "")
	end
end

-- procura um lugar livre no chão perto do jogador
local function lugarLivre(raiz: BasePart, tamanho: Vector3, ignorar: { Instance }): CFrame?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorar
	local sobrep = OverlapParams.new()
	sobrep.FilterType = Enum.RaycastFilterType.Exclude
	sobrep.FilterDescendantsInstances = ignorar

	local olhar = raiz.CFrame.LookVector
	local frente = Vector3.new(olhar.X, 0, olhar.Z)
	frente = if frente.Magnitude > 0.01 then frente.Unit else Vector3.new(0, 0, -1)
	local direita = frente:Cross(Vector3.yAxis)
	local dist = tamanho.X / 2 + 5
	for _, desloc in { direita * dist, -direita * dist, frente * (tamanho.Z / 2 + 5), -frente * (tamanho.Z / 2 + 5) } do
		local alvo = raiz.Position + desloc
		local bateu = workspace:Raycast(alvo + Vector3.new(0, 15, 0), Vector3.new(0, -60, 0), params)
		if bateu and bateu.Normal.Y > 0.85 then
			local cf = CFrame.lookAt(bateu.Position, bateu.Position + frente)
			local centro = cf * CFrame.new(0, tamanho.Y / 2 + 0.6, 0)
			if #workspace:GetPartBoundsInBox(centro, tamanho, sobrep) == 0 then
				return cf + Vector3.new(0, 0.3, 0)
			end
		end
	end
	return nil
end

function Veiculos.chamar(player: Player, id: string): (boolean, string)
	if not Veiculos.tem(player, id) then
		return false, "Você não tem esse veículo."
	end
	local espera = Config.Concessionaria.esperaChamar
	if os.clock() - (ultimaChamada[player] or 0) < espera then
		return false, "Espere um pouco para chamar de novo."
	end
	local personagem = player.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 then
		return false, "Você precisa estar vivo."
	end
	if hum.SeatPart then
		return false, "Saia do veículo primeiro."
	end
	ultimaChamada[player] = os.clock()
	Veiculos.guardar(player)

	local v = montar(player, id)
	if not v then
		return false, "Esse modelo não está no jogo (ServerStorage > VeiculosCompraveis)."
	end
	local ignorar = { pastaRua :: Instance }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignorar, p.Character)
		end
	end
	local cf = lugarLivre(raiz :: BasePart, v.tamanho, ignorar)
	if not cf then
		v.modelo:Destroy()
		return false, "Sem espaço aqui. Vá para a rua e tente de novo."
	end
	v.modelo:PivotTo(cf)
	v.modelo.Parent = pastaRua
	for _, d in v.modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	local massa = 0
	for _, d in v.modelo:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then
			massa += d:GetMass()
		end
	end
	v.massa = massa
	v.alinhar.MaxTorque = massa * (if v.info.tipo == "carro" then 300 else 600)
	for _, p in v.partes do
		pcall(function()
			p:SetNetworkOwner(player) -- o dono simula a física: direção sem atraso
		end)
	end
	v.modelo:SetAttribute("Simulador", player.UserId) -- o cliente dele roda as molas (VeiculosCliente)

	-- trancado (padrão): só o dono senta
	v.trancado = true
	mostrarCadeado(player, v)
	pintarNeon(player, v)
	local function definirDonoRede(alvo: Player)
		for _, p in v.partes do
			pcall(function()
				p:SetNetworkOwner(alvo)
			end)
		end
		v.modelo:SetAttribute("Simulador", alvo.UserId)
	end
	v.prompt.Triggered:Connect(function(quem)
		local h = quem.Character and quem.Character:FindFirstChildOfClass("Humanoid")
		if quem ~= player and v.trancado then
			Remotes.notificar(quem, "🔒 Trancado: esse veículo é de " .. NomeJogador.de(player) .. ".", Remotes.Cores.Vermelho)
			return
		end
		if h and h.Health > 0 and not h.SeatPart and not v.banco.Occupant then
			v.banco:Sit(h)
		end
	end)
	-- quem está sentado fica sem colisão (o banco dos esportivos é baixo: o tronco raspava no chão e travava o carro).
	-- Grupo de colisão "Sentado" (o Humanoid volta o CanCollide do tronco para true sozinho; o grupo ele não mexe)
	local semColisao = {} -- [parte] = grupo de antes
	local function corpoSemColisao(ocupante: Humanoid?)
		for parte, grupo in semColisao do
			if parte.Parent then
				parte.CollisionGroup = grupo
			end
		end
		table.clear(semColisao)
		if ocupante and ocupante.Parent then
			for _, d in ocupante.Parent:GetDescendants() do
				if d:IsA("BasePart") then
					semColisao[d] = d.CollisionGroup
					d.CollisionGroup = GRUPO_SENTADO
				end
			end
		end
	end
	v.modelo.Destroying:Connect(function()
		corpoSemColisao(nil) -- guardou o veículo com alguém dentro: devolve a colisão do corpo
	end)
	v.banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		local ocupante = v.banco.Occupant
		corpoSemColisao(ocupante)
		v.prompt.Enabled = ocupante == nil
		local quem = ocupante and Players:GetPlayerFromCharacter(ocupante.Parent)
		if ocupante and quem ~= player and v.trancado then
			tirarDoBanco(v.banco, ocupante) -- trancado: encostou e sentou sem ser o dono, tira
			if quem then
				Remotes.notificar(quem, "🔒 Trancado: esse veículo é de " .. NomeJogador.de(player) .. ".", Remotes.Cores.Vermelho)
			end
			return
		end
		-- quem dirige simula a física (sem atraso na direção); vazio volta para o dono
		if player.Parent then
			definirDonoRede(if quem and quem.Parent then quem else player)
		end
	end)

	ativos[player] = v
	player:SetAttribute("VeiculoAtivo", id)
	return true, v.info.nome .. " chegou! Aperte E perto dele para dirigir."
end

---------------------------------------------------------------------------
-- DIREÇÃO: quem move o veículo é o cliente que simula (VeiculosCliente.lua, física de jogo com molas).
-- Aqui só guarda o veículo que caiu do mapa.
---------------------------------------------------------------------------
local function dirigir(_dt: number)
	for player, v in ativos do
		if not v.modelo.Parent or v.chassi.Position.Y < workspace.FallenPartsDestroyHeight + 50 then
			Veiculos.guardar(player)
		end
	end
end

---------------------------------------------------------------------------
-- CONCESSIONÁRIA (prédio montado por código, no lote reservado em gerar_cidade.py)
---------------------------------------------------------------------------
local function criarConcessionaria()
	if workspace:FindFirstChild("Concessionaria") then
		return
	end
	local c = Config.Concessionaria
	local base = CFrame.new(c.posicao) * CFrame.Angles(0, math.rad(c.giro), 0)
	local predio = Instance.new("Model")
	predio.Name = "Concessionaria"

	local LARG, PROF, ALT = 40, 36, 12 -- frente (-Z local) virada para a avenida
	local function bloco(nome, tamanho, pos, cor, material, transp)
		return novaParte({
			Name = nome, Size = tamanho, CFrame = base * CFrame.new(pos), Color = cor,
			Material = material or Enum.Material.SmoothPlastic, Transparency = transp or 0, Parent = predio,
		})
	end
	bloco("Piso", Vector3.new(LARG, 0.4, PROF), Vector3.new(0, 0.2, 0), Color3.fromRGB(225, 225, 230), Enum.Material.Marble)
	bloco("Fundo", Vector3.new(LARG, ALT, 0.6), Vector3.new(0, ALT / 2, PROF / 2), Color3.fromRGB(245, 245, 245))
	bloco("LadoEsq", Vector3.new(0.6, ALT, PROF), Vector3.new(-LARG / 2, ALT / 2, 0), Color3.fromRGB(245, 245, 245))
	bloco("LadoDir", Vector3.new(0.6, ALT, PROF), Vector3.new(LARG / 2, ALT / 2, 0), Color3.fromRGB(245, 245, 245))
	bloco("Teto", Vector3.new(LARG + 2, 0.6, PROF + 2), Vector3.new(0, ALT + 0.3, 0), Color3.fromRGB(40, 40, 48))
	bloco("Vidro", Vector3.new(LARG, ALT - 4, 0.3), Vector3.new(0, ALT / 2 + 2, -PROF / 2), Color3.fromRGB(150, 210, 255), Enum.Material.Glass, 0.6).CanCollide = false
	for _, x in { -LARG / 2, LARG / 2 } do
		bloco("Coluna", Vector3.new(1.2, ALT, 1.2), Vector3.new(x, ALT / 2, -PROF / 2), Color3.fromRGB(40, 40, 48))
	end

	-- balcão (a Loja coloca o "E Comprar" nele)
	local balcao = bloco("BalcaoConcessionaria", Vector3.new(8, 3.4, 2.4), Vector3.new(0, 1.9, PROF / 2 - 4), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)

	-- letreiro
	local letreiro = bloco("Letreiro", Vector3.new(26, 3.6, 0.4), Vector3.new(0, ALT + 2.4, -PROF / 2 - 0.6), Color3.fromRGB(20, 20, 26))
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.Parent = letreiro
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "🏎 CONCESSIONÁRIA"
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(255, 205, 70)
		t.Parent = sg
	end

	-- vitrine: modelos parados no salão
	local n = #c.vitrine
	for i, id in c.vitrine do
		local enfeite = prepararVisual(id)
		if enfeite then
			for _, d in enfeite:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanCollide = true
					d.CanQuery = true
				end
			end
			local pos = c.vitrinePos and c.vitrinePos[i]
			if pos then
				enfeite:PivotTo(base * CFrame.new(pos[1], 0.4, pos[2]) * CFrame.Angles(0, math.rad(pos[3]), 0) * enfeite:GetPivot())
			else
				local x = -LARG / 2 + LARG * (i - 0.5) / n
				enfeite:PivotTo(base * CFrame.new(x, 0.4, -2) * CFrame.Angles(0, math.rad(-30), 0) * enfeite:GetPivot())
			end
			enfeite.Name = "Vitrine_" .. id
			enfeite.Parent = predio
		end
	end

	-- PRÉDIO DE VERDADE: se existir ServerStorage > PrediosNovos > Predio_Concessionaria (modelo grátis da
	-- Creator Store), ele vira a casca do prédio; as paredes simples acima ficam invisíveis (o balcão e os
	-- carros da vitrine continuam). Giro e tamanho em Config.Concessionaria.modeloGiro / modeloTamanho.
	local pasta = game:GetService("ServerStorage"):FindFirstChild("PrediosNovos")
	local molde = pasta and pasta:FindFirstChild("Predio_Concessionaria")
	if molde then
		for _, nome in { "Fundo", "LadoEsq", "LadoDir", "Teto", "Vidro", "Coluna", "Letreiro" } do
			for _, p in predio:GetChildren() do
				if p.Name == nome and p:IsA("BasePart") then
					p.Transparency = 1
					p.CanCollide = false
					p.CanQuery = false
					for _, g in p:GetChildren() do
						if g:IsA("SurfaceGui") then
							g.Enabled = false
						end
					end
				end
			end
		end
		local visual = molde:Clone()
		for _, d in visual:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		-- medidas "de frente" (antes de girar junto com o lote)
		visual:PivotTo(CFrame.Angles(0, math.rad(c.modeloGiro or 0), 0) * visual:GetPivot())
		local _, tam = visual:GetBoundingBox()
		local cabe = c.modeloTamanho or Vector2.new(52, 60)
		local escala = math.min(1, cabe.X / tam.X, cabe.Y / tam.Z)
		visual:ScaleTo(visual:GetScale() * escala)
		local alto, fundo = tam.Y * escala, tam.Z * escala
		-- gira junto com o lote e põe a fachada na frente do lote (lado -Z local); cresce para trás
		visual:PivotTo(base.Rotation * visual:GetPivot())
		local cf = visual:GetBoundingBox()
		local alvo = base * CFrame.new(0, alto / 2 + 0.05, -PROF / 2 + fundo / 2 - 1)
		visual:PivotTo(CFrame.new(alvo.Position - cf.Position) * visual:GetPivot())
		visual.Name = "Visual"
		visual.Parent = predio
	end

	predio.Parent = workspace
	return balcao
end

---------------------------------------------------------------------------
function Veiculos.iniciar()
	pastaRua = workspace:FindFirstChild("Veiculos") or Instance.new("Folder")
	pastaRua.Name = "Veiculos"
	pastaRua.Parent = workspace

	criarConcessionaria()

	Dados.registrar("Veiculos", function(player)
		return { lista = donos[player] or {}, neon = corNeon[player] or 1, vence = vence[player] or {} }
	end)

	Remotes.Veiculo.OnServerEvent:Connect(function(player, acao, id)
		if acao == "chamar" and typeof(id) == "string" then
			local ok, msg = Veiculos.chamar(player, id)
			Remotes.notificar(player, msg, if ok then Remotes.Cores.Verde else Remotes.Cores.Vermelho)
		elseif acao == "trancar" then
			local ok, msg = Veiculos.trancar(player, if typeof(id) == "boolean" then id else nil)
			Remotes.notificar(player, msg, if ok then Remotes.Cores.Azul else Remotes.Cores.Vermelho)
		elseif acao == "neon" then
			local _, msg = Veiculos.trocarNeon(player)
			Remotes.notificar(player, msg, Remotes.Cores.Azul)
		elseif acao == "buzina" then
			-- só quem está no banco do motorista de um veículo da rua; todos os clientes tocam (Cliente/SonsVeiculos.lua)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local banco = hum and hum.SeatPart
			local modelo = banco and banco.Name == "Banco" and banco.Parent
			local agora = os.clock()
			if modelo and modelo.Parent == pastaRua and agora - (ultimaBuzina[player] or 0) >= Config.SonsVeiculos.esperaBuzina then
				ultimaBuzina[player] = agora
				Remotes.Buzina:FireAllClients(modelo)
			end
		elseif acao == "guardar" then
			if ativos[player] then
				Veiculos.guardar(player)
				Remotes.notificar(player, "Veículo guardado na garagem.", Remotes.Cores.Azul)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		Veiculos.guardar(player)
		ultimaChamada[player] = nil
		ultimaBuzina[player] = nil
		-- o salvamento (Dados) roda no mesmo evento; espera ele ler a lista antes de apagar
		task.delay(10, function()
			donos[player] = nil
			vence[player] = nil
			corNeon[player] = nil
		end)
	end)

	RunService.Heartbeat:Connect(dirigir)
end

return Veiculos
