--[[
	UTILITÁRIOS (04/12/2026, números em Config.Utilitarios; itens em Config.Itens tipo "utilitario")
	Pedido do Felipe: "coquetel molotov que queima uma área no chão por um tempo, bandagem que cura, granada que
	explode uma área e dá dano, blindagem que regenera uma porcentagem do colete" — guerra de gangues na cidade.

	Remote "Utilitario" (cliente → servidor):
	  ("usar", id, direcao)  id = Granada | Molotov | Bandagem | Blindagem; direcao = para onde a mira aponta
	  ("cancelar")           para de usar bandagem/blindagem (o item não é gasto)
	Remote "Explosao" (servidor → todos): (posicao, raio, tremor) → a câmera treme e quem está perto é empurrado.

	- GRANADA: peça com física (quica), explode depois do pavio. Dano cai com a distância e parede no meio protege.
	- MOLOTOV: garrafa que quebra ao bater (ou depois de quebraEm s) e deixa o chão pegando fogo por `duracao` s;
	  quem estiver dentro leva `dano` a cada `intervalo` s.
	- BANDAGEM / BLINDAGEM: "canal" de `tempo` s (atributos UsandoUtil / UsandoAte no jogador; o cliente mostra a
	  barra e anda devagar). O item só é gasto no fim. Morrer ou cancelar não gasta.
	O dano passa por Armas.aplicarDano (zona segura, proteção inicial, colete, lista de abates, tela de morte).
]]
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Estado = require(ServerScriptService.Servicos.Estado)
local Armas = require(ServerScriptService.Sistemas.Armas)
local AntiCheat = require(ServerScriptService.Servicos.AntiCheat)

local Utilitarios = {}

local U = Config.Utilitarios
local ultimoLance: { [Player]: number } = {}
local canal: { [Player]: {} } = {} -- bandagem/blindagem em andamento (token)

local function pasta(): Folder
	local f = workspace:FindFirstChild("Utilitarios")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Utilitarios"
		f.Parent = workspace
	end
	return f
end

-- som 3D num ponto (peça invisível que some depois)
local function somEm(pos: Vector3, id: string, volume: number, duracao: number, loop: boolean?): (Sound, BasePart)
	local p = Instance.new("Part")
	p.Name = "Som"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Position = pos
	p.Parent = pasta()
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.Looped = loop == true
	s.RollOffMinDistance = 18
	s.RollOffMaxDistance = 450
	s.Parent = p
	s:Play()
	Debris:AddItem(p, duracao)
	return s, p
end

-- todos os bonecos (jogadores, bonecos de treino) com alguma parte dentro do raio
local function humanoidesPerto(pos: Vector3, raio: number): { [Humanoid]: Model }
	local achados = {}
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pasta() }
	for _, parte in workspace:GetPartBoundsInRadius(pos, raio, params) do
		local modelo = parte:FindFirstAncestorOfClass("Model")
		local hum = modelo and modelo:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not achados[hum] then
			achados[hum] = modelo
		end
	end
	return achados
end

-- parede/chão sólido entre a explosão e o alvo?
local function bloqueado(de: Vector3, ate: Vector3, alvo: Model): boolean
	local filtro = { pasta() }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filtro, p.Character)
		end
	end
	table.insert(filtro, alvo)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = filtro
	params.RespectCanCollide = true
	local r = workspace:Raycast(de, ate - de, params)
	return r ~= nil and r.Instance.Transparency < 0.9
end

---------------------------------------------------------------------------
-- GRANADA
---------------------------------------------------------------------------
local function explodir(dono: Player, pos: Vector3)
	local G = U.Granada
	local e = Instance.new("Explosion")
	e.BlastPressure = 0 -- o empurrão é nosso (cliente); não quebra nada do mapa
	e.BlastRadius = G.raio
	e.DestroyJointRadiusPercent = 0
	e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Position = pos
	e.Parent = pasta()
	somEm(pos, G.somExplosao, G.volumeExplosao, 6)
	-- clarão
	local luz = Instance.new("Part")
	luz.Anchored, luz.CanCollide, luz.CanQuery, luz.CanTouch = true, false, false, false
	luz.Transparency = 1
	luz.Position = pos
	luz.Parent = pasta()
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 170, 80)
	pl.Range = 40
	pl.Brightness = 8
	pl.Parent = luz
	Debris:AddItem(luz, 0.25)
	Remotes.Explosao:FireAllClients(pos, G.raio, G.tremor)
	for _, p in Players:GetPlayers() do -- quem a explosão empurra pode voar longe: o antitrapaça não puxa de volta
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if raiz and (raiz.Position - pos).Magnitude < G.raio then
			AntiCheat.liberar(p, 2)
		end
	end

	if not dono.Parent then
		return -- quem jogou saiu do jogo: só o efeito
	end
	local centro = pos + Vector3.new(0, 0.6, 0)
	for hum, modelo in humanoidesPerto(pos, G.raio + 2) do
		local alvo = Players:GetPlayerFromCharacter(modelo)
		local raiz = (modelo:FindFirstChild("HumanoidRootPart") or modelo.PrimaryPart) :: BasePart?
		if alvo ~= dono and raiz then
			local d = (raiz.Position - pos).Magnitude
			if d <= G.raio and not bloqueado(centro, raiz.Position, modelo) then
				local dano = G.dano - (G.dano - G.danoMin) * (d / G.raio)
				Armas.aplicarDano(dono, hum, math.floor(dano + 0.5), "Granada")
			end
		end
	end
end

local function lancarGranada(player: Player, origem: Vector3, velocidade: Vector3)
	local g = Instance.new("Part")
	g.Name = "Granada"
	g.Shape = Enum.PartType.Ball
	g.Size = Vector3.one * 0.85
	g.Color = Color3.fromRGB(62, 74, 46)
	g.Material = Enum.Material.Metal
	g.CustomPhysicalProperties = PhysicalProperties.new(2, 0.7, 0.25, 1, 1)
	g.CFrame = CFrame.new(origem)
	local alavanca = Instance.new("Part")
	alavanca.Name = "Alavanca"
	alavanca.Size = Vector3.new(0.18, 0.55, 0.12)
	alavanca.Color = Color3.fromRGB(150, 150, 140)
	alavanca.Material = Enum.Material.Metal
	alavanca.CanCollide, alavanca.CanQuery, alavanca.CanTouch, alavanca.Massless = false, false, false, true
	alavanca.CFrame = g.CFrame * CFrame.new(0.38, 0.2, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = g, alavanca
	w.Parent = g
	alavanca.Parent = g
	g.Parent = pasta()
	g:SetNetworkOwner(nil) -- o servidor simula: todo mundo vê a granada no mesmo lugar
	g.AssemblyLinearVelocity = velocidade
	g.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
	task.delay(U.Granada.pavio, function()
		if g.Parent then
			local pos = g.Position
			g:Destroy()
			explodir(player, pos)
		end
	end)
	Debris:AddItem(g, U.Granada.pavio + 1)
end

---------------------------------------------------------------------------
-- MOLOTOV
---------------------------------------------------------------------------
local function fogoNoChao(dono: Player, pos: Vector3)
	local M = U.Molotov
	-- chão embaixo do ponto onde quebrou
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filtro = { pasta() }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filtro, p.Character)
		end
	end
	params.FilterDescendantsInstances = filtro
	params.RespectCanCollide = true
	local r = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -25, 0), params)
	local chao = if r then r.Position else pos

	local zona = Instance.new("Model")
	zona.Name = "FogoMolotov"
	local mancha = Instance.new("Part")
	mancha.Name = "Mancha"
	mancha.Shape = Enum.PartType.Cylinder
	mancha.Size = Vector3.new(0.12, M.raio * 2, M.raio * 2)
	mancha.CFrame = CFrame.new(chao + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
	mancha.Anchored, mancha.CanCollide, mancha.CanQuery, mancha.CanTouch = true, false, false, false
	mancha.Material = Enum.Material.Neon
	mancha.Color = Color3.fromRGB(255, 110, 30)
	mancha.Transparency = 0.72
	mancha.Parent = zona
	-- chamas espalhadas pela área (um no meio + anel)
	local pontos = { Vector3.zero }
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + math.random() * 0.4
		local d = M.raio * (0.45 + math.random() * 0.35)
		table.insert(pontos, Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
	end
	for i, off in pontos do
		local p = Instance.new("Part")
		p.Name = "Chama"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one * 0.5
		p.Position = chao + off + Vector3.new(0, 0.3, 0)
		local f = Instance.new("Fire")
		f.Size = if i == 1 then 9 else 6 + math.random() * 2
		f.Heat = 14
		f.Color = Color3.fromRGB(255, 120, 30)
		f.SecondaryColor = Color3.fromRGB(255, 200, 60)
		f.Parent = p
		p.Parent = zona
	end
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 140, 50)
	luz.Range = M.raio * 2.4
	luz.Brightness = 3
	luz.Shadows = true
	luz.Parent = mancha
	zona.Parent = pasta()
	local som = somEm(chao + Vector3.new(0, 1, 0), M.somFogo, 0.9, M.duracao + 1, true)

	local fim = os.clock() + M.duracao
	task.spawn(function()
		while os.clock() < fim and zona.Parent do
			if dono.Parent then
				for hum, modelo in humanoidesPerto(chao + Vector3.new(0, 3, 0), M.raio + 3) do
					local raiz = (modelo:FindFirstChild("HumanoidRootPart") or modelo.PrimaryPart) :: BasePart?
					if raiz then
						local dx = Vector3.new(raiz.Position.X - chao.X, 0, raiz.Position.Z - chao.Z).Magnitude
						local dy = raiz.Position.Y - chao.Y
						if dx <= M.raio and dy > -2 and dy < 7 then
							-- quem jogou também se queima no próprio fogo (sem lista de abates estranha: só se não for ele)
							if Players:GetPlayerFromCharacter(modelo) ~= dono then
								Armas.aplicarDano(dono, hum, M.dano, "Molotov")
							else
								hum:TakeDamage(M.dano * 0.5)
							end
							-- fogo no corpo por um instante
							if not raiz:FindFirstChild("Queimando") then
								local f = Instance.new("Fire")
								f.Name = "Queimando"
								f.Size = 4
								f.Heat = 8
								f.Parent = raiz
								Debris:AddItem(f, 1.2)
							end
						end
					end
				end
			end
			task.wait(M.intervalo)
		end
		-- apaga devagar
		som.Volume = 0.3
		for _, d in zona:GetDescendants() do
			if d:IsA("Fire") then
				d.Enabled = false
			end
		end
		mancha.Color = Color3.fromRGB(30, 26, 24) -- chão queimado
		mancha.Material = Enum.Material.SmoothPlastic
		mancha.Transparency = 0.45
		luz.Enabled = false
		Debris:AddItem(zona, 6)
	end)
end

local function lancarMolotov(player: Player, origem: Vector3, velocidade: Vector3)
	local M = U.Molotov
	local b = Instance.new("Part")
	b.Name = "Molotov"
	b.Size = Vector3.new(0.45, 1.1, 0.45)
	b.Color = Color3.fromRGB(70, 120, 60)
	b.Material = Enum.Material.Glass
	b.Transparency = 0.25
	b.CFrame = CFrame.new(origem)
	b.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0.5, 0.1, 1, 1)
	local pano = Instance.new("Part")
	pano.Name = "Pano"
	pano.Size = Vector3.new(0.22, 0.4, 0.22)
	pano.Color = Color3.fromRGB(200, 190, 160)
	pano.Material = Enum.Material.Fabric
	pano.CanCollide, pano.CanQuery, pano.CanTouch, pano.Massless = false, false, false, true
	pano.CFrame = b.CFrame * CFrame.new(0, 0.7, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = b, pano
	w.Parent = b
	local chama = Instance.new("Fire")
	chama.Size = 2
	chama.Heat = 6
	chama.Parent = pano
	pano.Parent = b
	b.Parent = pasta()
	b:SetNetworkOwner(nil)
	b.AssemblyLinearVelocity = velocidade
	b.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))

	local quebrou = false
	local function quebrar()
		if quebrou or not b.Parent then
			return
		end
		quebrou = true
		local pos = b.Position
		b:Destroy()
		somEm(pos, M.somVidro, 1, 3)
		fogoNoChao(player, pos)
	end
	local inicio = os.clock()
	b.Touched:Connect(function(hit)
		if os.clock() - inicio < 0.08 then
			return -- ainda saindo da mão
		end
		if player.Character and hit:IsDescendantOf(player.Character) then
			return
		end
		if hit.CanCollide or hit.Parent:FindFirstChildOfClass("Humanoid") then
			quebrar()
		end
	end)
	task.delay(M.quebraEm, quebrar)
end

---------------------------------------------------------------------------
-- BANDAGEM / BLINDAGEM (canal)
---------------------------------------------------------------------------
local function pararCanal(player: Player)
	canal[player] = nil
	player:SetAttribute("UsandoUtil", nil)
	player:SetAttribute("UsandoAte", nil)
end

local function usarCanal(player: Player, id: string, hum: Humanoid)
	local C = U[id]
	if canal[player] then
		return
	end
	if id == "Bandagem" and hum.Health >= hum.MaxHealth then
		Remotes.notificar(player, "🩹 Sua vida já está cheia.", Remotes.Cores.Amarelo)
		return
	end
	if id == "Blindagem" then
		local max = player:GetAttribute("ColeteMax") or 0
		if max <= 0 then
			Remotes.notificar(player, "🛡 Você precisa estar de colete (compre na loja de armas).", Remotes.Cores.Amarelo)
			return
		end
		if Estado.getColete(player) >= max then
			Remotes.notificar(player, "🛡 Seu colete já está inteiro.", Remotes.Cores.Amarelo)
			return
		end
	end
	local token = {}
	canal[player] = token
	player:SetAttribute("UsandoUtil", id)
	player:SetAttribute("UsandoAte", workspace:GetServerTimeNow() + C.tempo)
	local raiz = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
	local som
	if raiz then
		som = Instance.new("Sound")
		som.Name = "SomUtil"
		som.SoundId = C.som
		som.Volume = 0.9
		som.RollOffMaxDistance = 60
		som.Parent = raiz
		som:Play()
		Debris:AddItem(som, C.tempo + 1)
	end
	task.delay(C.tempo, function()
		if canal[player] ~= token then
			if som then
				som:Destroy()
			end
			return -- cancelado ou morreu
		end
		pararCanal(player)
		if hum.Health <= 0 or not hum.Parent or Inventario.tirar(player, id, 1) < 1 then
			return
		end
		if id == "Bandagem" then
			hum.Health = math.min(hum.MaxHealth, hum.Health + C.cura)
			Remotes.notificar(player, ("🩹 +%d de vida"):format(C.cura), Remotes.Cores.Verde)
		else
			local max = player:GetAttribute("ColeteMax") or 0
			if max > 0 then
				Estado.setColete(player, math.min(max, Estado.getColete(player) + max * C.porcento))
				Remotes.notificar(player, ("🛡 Colete +%d%%"):format(math.floor(C.porcento * 100)), Remotes.Cores.Azul)
			end
		end
	end)
end

---------------------------------------------------------------------------
function Utilitarios.iniciar()
	Remotes.Utilitario.OnServerEvent:Connect(function(player, acao, id, direcao)
		if acao == "cancelar" then
			pararCanal(player)
			return
		end
		if acao ~= "usar" or typeof(id) ~= "string" or not U[id] then
			return
		end
		local info = Config.Itens[id]
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local cabeca = personagem and personagem:FindFirstChild("Head") :: BasePart?
		if not info or not hum or hum.Health <= 0 or not cabeca or hum.SeatPart or personagem:GetAttribute("Caido") then
			return -- (caído não usa nada: Config.Caido)
		end
		if Inventario.qtd(player, id) < 1 then
			Remotes.notificar(player, ("Você não tem %s (loja de armas)."):format(info.nome), Remotes.Cores.Vermelho)
			return
		end
		if id == "Bandagem" or id == "Blindagem" then
			usarCanal(player, id, hum)
			return
		end

		-- ARREMESSO
		if typeof(direcao) ~= "Vector3" or direcao.Magnitude < 0.5 or direcao.Magnitude ~= direcao.Magnitude then
			return
		end
		if os.clock() - (ultimoLance[player] or 0) < U.espera then
			return
		end
		if player:GetAttribute("ZonaSegura") then
			Remotes.notificar(player, "Zona segura: aqui não dá para jogar isso.", Remotes.Cores.Amarelo)
			return
		end
		if Inventario.tirar(player, id, 1) < 1 then
			return
		end
		ultimoLance[player] = os.clock()
		Estado.encerrarProtecao(player) -- atacar acaba a proteção de quem acabou de nascer
		local dir = direcao.Unit
		-- sai da frente da cabeça; se tiver parede colada, sai antes dela
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { personagem }
		local origem = cabeca.Position + Vector3.new(0, 0.2, 0)
		local frente = workspace:Raycast(origem, dir * 2.2, params)
		origem = if frente then frente.Position - dir * 0.6 else origem + dir * 2.2
		local raiz = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		local herda = if raiz then raiz.AssemblyLinearVelocity * Vector3.new(0.5, 0, 0.5) else Vector3.zero
		local vel = dir * U.arremesso.velocidade + Vector3.new(0, U.arremesso.subida, 0) + herda
		if id == "Granada" then
			somEm(origem, U.Granada.somPino, 0.8, 2)
			lancarGranada(player, origem, vel)
		else
			lancarMolotov(player, origem, vel)
		end
	end)

	local function aoPersonagem(player: Player, personagem: Model)
		pararCanal(player)
		local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(function()
				pararCanal(player)
			end)
		end
	end
	local function aoEntrar(player: Player)
		player.CharacterAdded:Connect(function(c)
			aoPersonagem(player, c)
		end)
	end
	for _, p in Players:GetPlayers() do
		aoEntrar(p)
	end
	Players.PlayerAdded:Connect(aoEntrar)
	Players.PlayerRemoving:Connect(function(p)
		canal[p] = nil
		ultimoLance[p] = nil
	end)
end

return Utilitarios
