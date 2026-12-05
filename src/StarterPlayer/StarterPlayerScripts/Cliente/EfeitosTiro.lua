--[[
	EFEITOS DO TIRO (só no cliente) — pedido do Felipe, 05/12/2026: "melhora o brilho que sai da arma quando atira e
	cria as cápsulas dos tiros saindo, igual na vida real, fica no chão durante alguns segundos".

	CLARÃO: bola quente no cano + "estrela" de pontas (gira a cada tiro) + chama para a frente + luz SEM sombra que
	apaga sozinha + faíscas e um pouco de fumaça (ParticleEmitter reaproveitado: nada é criado por tiro além das peças
	do clarão, que somem em ~0,05 s).

	CÁPSULAS: peça ancorada, sem colisão e sem física. O próprio script faz a queda (gravidade), os quiques (raio no
	chão, ignorando os jogadores) e deita a cápsula no chão; depois de `tempoChao` ela apaga e some.
	Limite total (`maximo`) e por atirador (`porAtirador`): passou, a mais velha some. Números em Config.EfeitosTiro.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local EfeitosTiro = {}

-- modo leve do celular (Cliente/Desempenho.lua), se existir
local Desempenho = nil
do
	local m = script.Parent:FindFirstChild("Desempenho")
	if m and m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if ok and type(mod) == "table" and type(mod.leve) == "function" then
			Desempenho = mod
		end
	end
end
local leveCache, leveQuando = false, -100
local function leve(): boolean
	if not Desempenho then
		return false
	end
	if os.clock() - leveQuando > 2 then
		leveQuando = os.clock()
		local ok, r = pcall(Desempenho.leve)
		leveCache = ok and r == true
	end
	return leveCache
end

local function parteEfeito(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	return p
end

-- CLARÃO ---------------------------------------------------------------------------------------------------
local emissor: Attachment? = nil
local faiscas: ParticleEmitter? = nil
local fumaca: ParticleEmitter? = nil

local function particulas()
	if emissor and emissor.Parent then
		return
	end
	emissor = Instance.new("Attachment")
	emissor.Name = "EfeitosTiro"
	local f = Instance.new("ParticleEmitter")
	f.Name = "Faiscas"
	f.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	f.Color = ColorSequence.new(Color3.fromRGB(255, 225, 150), Color3.fromRGB(255, 140, 50))
	f.LightEmission = 1
	f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0) })
	f.Transparency = NumberSequence.new(0)
	f.Lifetime = NumberRange.new(0.08, 0.18)
	f.Speed = NumberRange.new(14, 26)
	f.SpreadAngle = Vector2.new(18, 18)
	f.EmissionDirection = Enum.NormalId.Front -- −Z do Attachment = para onde o cano aponta
	f.Drag = 4
	f.Rate = 0
	f.Enabled = false
	f.Parent = emissor
	faiscas = f
	local s = Instance.new("ParticleEmitter")
	s.Name = "Fumaca"
	s.Texture = "rbxasset://textures/particles/smoke_main.dds"
	s.Color = ColorSequence.new(Color3.fromRGB(200, 200, 200))
	s.LightEmission = 0
	s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
	s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	s.Lifetime = NumberRange.new(0.5, 0.8)
	s.Speed = NumberRange.new(1.5, 3)
	s.SpreadAngle = Vector2.new(20, 20)
	s.EmissionDirection = Enum.NormalId.Front
	s.Acceleration = Vector3.new(0, 2.5, 0)
	s.Drag = 3
	s.RotSpeed = NumberRange.new(-60, 60)
	s.Rotation = NumberRange.new(0, 360)
	s.Rate = 0
	s.Enabled = false
	s.Parent = emissor
	fumaca = s
	emissor.Parent = workspace.Terrain
end

-- cano: CFrame no bico do cano (−Z = para onde atira). escala: tamanho da arma (escopeta maior).
-- opcoes: { mirando = bool, semFumaca = bool }
function EfeitosTiro.clarao(cano: CFrame, escala: number, opcoes)
	local C = Config.EfeitosTiro.clarao
	opcoes = opcoes or {}
	local e = escala * (if opcoes.mirando then C.mirando else 1) * (0.85 + math.random() * 0.3)
	local pasta = workspace.CurrentCamera
	local giro = cano * CFrame.Angles(0, 0, math.random() * math.pi * 2)

	local bola = parteEfeito()
	bola.Shape = Enum.PartType.Ball
	bola.Size = Vector3.one * C.bola * e
	bola.Color = Color3.fromRGB(255, 236, 170)
	bola.CFrame = cano * CFrame.new(0, 0, -0.12 * e)
	bola.Parent = pasta

	local pecas = { bola }
	-- estrela: pontas finas saindo do cano, um pouco inclinadas para a frente
	for i = 1, C.petalas do
		local p = parteEfeito()
		local L = C.petala * e * (0.7 + math.random() * 0.6)
		p.Size = Vector3.new(0.07 * e, L, 0.07 * e)
		p.Color = Color3.fromRGB(255, 190, 90)
		p.Transparency = 0.15 + math.random() * 0.2
		p.CFrame = giro * CFrame.Angles(0, 0, (i - 1) / C.petalas * math.pi * 2) * CFrame.Angles(math.rad(-40), 0, 0)
			* CFrame.new(0, L / 2, 0)
		p.Parent = pasta
		table.insert(pecas, p)
	end
	-- chama para a frente: miolo amarelo comprido + capa laranja mais larga e mais curta
	local Lc = C.chama * e * (0.75 + math.random() * 0.5)
	local miolo = parteEfeito()
	miolo.Size = Vector3.new(0.12 * e, 0.12 * e, Lc)
	miolo.Color = Color3.fromRGB(255, 225, 140)
	miolo.CFrame = giro * CFrame.new(0, 0, -Lc / 2)
	miolo.Parent = pasta
	local capa = parteEfeito()
	capa.Size = Vector3.new(0.26 * e, 0.26 * e, Lc * 0.6)
	capa.Color = Color3.fromRGB(255, 140, 50)
	capa.Transparency = 0.35
	capa.CFrame = giro * CFrame.Angles(0, 0, math.pi / 4) * CFrame.new(0, 0, -Lc * 0.3)
	capa.Parent = pasta
	table.insert(pecas, miolo)
	table.insert(pecas, capa)
	for _, p in pecas do
		Debris:AddItem(p, C.duracao)
	end

	-- luz sem sombra (sombra de luz é pesada no celular), apaga sozinha
	local apoio = parteEfeito()
	apoio.Transparency = 1
	apoio.Size = Vector3.one * 0.05
	apoio.CFrame = cano * CFrame.new(0, 0, -0.5)
	apoio.Parent = pasta
	local luz = Instance.new("PointLight")
	luz.Color = C.luz.cor
	luz.Brightness = C.luz.brilho
	luz.Range = C.luz.alcance * math.min(escala, 1.5)
	luz.Shadows = false
	luz.Parent = apoio
	Debris:AddItem(apoio, C.luz.duracao)

	-- faíscas e fumaça (não no modo leve)
	if not leve() then
		particulas()
		if emissor then
			emissor.WorldCFrame = cano
			if faiscas and C.faiscas > 0 then
				faiscas:Emit(C.faiscas)
			end
			if fumaca and C.fumaca > 0 and not opcoes.semFumaca then
				fumaca:Emit(C.fumaca)
			end
		end
	end
end

-- CÁPSULAS -------------------------------------------------------------------------------------------------
type Capsula = {
	parte: Part,
	pos: Vector3,
	vel: Vector3,
	giro: CFrame, -- orientação atual
	eixo: Vector3,
	rapidez: number,
	quiques: number,
	parada: boolean,
	nasceu: number,
	ate: number, -- quando começa a sumir (só depois de parar)
	dono: any,
}
local lista: { Capsula } = {}
local laco: RBXScriptConnection? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false
local ultimoFiltro = -100

local function atualizarFiltro()
	if os.clock() - ultimoFiltro < 1 then
		return
	end
	ultimoFiltro = os.clock()
	local ignorar = { workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignorar, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignorar
end

local function remover(i: number)
	local c = lista[i]
	table.remove(lista, i)
	if c and c.parte then
		c.parte:Destroy()
	end
end

local function passo(dt: number)
	if #lista == 0 then
		if laco then
			laco:Disconnect()
			laco = nil
		end
		return
	end
	local C = Config.EfeitosTiro.capsulas
	local g = workspace.Gravity
	local agora = os.clock()
	atualizarFiltro()
	local i = 1
	while i <= #lista do
		local c = lista[i]
		local raio = c.parte.Size.Y / 2
		if not c.parada then
			c.vel += Vector3.new(0, -g * dt, 0)
			local desloc = c.vel * dt
			local hit = if desloc.Magnitude > 1e-4
				then workspace:Raycast(c.pos, desloc + desloc.Unit * raio, params)
				else nil
			if hit then
				local n = hit.Normal
				local vn = n * c.vel:Dot(n)
				local vt = c.vel - vn
				if c.quiques > 0 and c.vel.Magnitude > 5 then
					-- quica: perde quase toda a força na batida e um pouco de lado
					c.quiques -= 1
					c.vel = vt * 0.55 - vn * 0.32
					c.pos = hit.Position + n * (raio + 0.01)
					c.rapidez *= 0.6
				else
					-- deita no chão com o comprimento (eixo X do cilindro) na direção em que estava indo
					c.parada = true
					c.ate = agora + C.tempoChao
					local dir = if vt.Magnitude > 0.05 then vt.Unit else n:Cross(Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)).Unit
					local deitada = dir:Cross(n)
					if deitada.Magnitude < 0.01 then
						deitada = Vector3.new(1, 0, 0)
					end
					local x = n:Cross(deitada).Unit
					c.pos = hit.Position + n * raio
					c.parte.CFrame = CFrame.fromMatrix(c.pos, x, n)
				end
			else
				c.pos += desloc
			end
			if not c.parada then
				c.giro = CFrame.fromAxisAngle(c.eixo, c.rapidez * dt) * c.giro
				c.parte.CFrame = CFrame.new(c.pos) * c.giro
				-- caiu no buraco do mapa ou ficou presa no ar: some
				if c.pos.Y < -60 or agora - c.nasceu > 4 then
					remover(i)
					continue
				end
			end
		elseif agora >= c.ate then
			local t = (agora - c.ate) / C.sumir
			if t >= 1 then
				remover(i)
				continue
			end
			c.parte.Transparency = t
		end
		i += 1
	end
end

-- onde: CFrame da janela de ejeção (+X = para a direita da arma). dados: Config.Armas[x].
-- velBase: velocidade de quem atirou (a cápsula sai junto com quem está correndo). dono: quem atirou (limite).
function EfeitosTiro.capsula(onde: CFrame, dados, velBase: Vector3?, dono: any)
	if not dados or dados.semCapsula then
		return
	end
	local C = Config.EfeitosTiro.capsulas
	local maximo = if leve() then math.max(1, math.floor(C.maximo / 2)) else C.maximo
	-- limite por atirador e total: a mais velha some
	local doDono = 0
	for _, c in lista do
		if c.dono == dono then
			doDono += 1
		end
	end
	if doDono >= C.porAtirador then
		for i, c in lista do
			if c.dono == dono then
				remover(i)
				break
			end
		end
	end
	while #lista >= maximo do
		remover(1)
	end

	local t = dados.capsula or 1
	local escopeta = (dados.projeteis or 1) > 1
	local p = Instance.new("Part")
	p.Name = "Capsula"
	p.Shape = Enum.PartType.Cylinder -- o comprimento é o eixo X
	p.Size = Vector3.new(C.tamanho[1] * t, C.tamanho[2] * t, C.tamanho[2] * t)
	p.Color = if escopeta then Color3.fromRGB(170, 35, 30) else Color3.fromRGB(214, 170, 70)
	p.Material = if escopeta then Enum.Material.SmoothPlastic else Enum.Material.Metal
	p.Reflectance = if escopeta then 0 else 0.15
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = onde
	p.Parent = workspace.CurrentCamera

	local function sorteio(par)
		return par[1] + math.random() * (par[2] - par[1])
	end
	local vel = onde:VectorToWorldSpace(Vector3.new(sorteio(C.lado), sorteio(C.cima), 0.5 + math.random()))
	if velBase then
		vel += velBase
	end
	local eixo = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	table.insert(lista, {
		parte = p,
		pos = onde.Position,
		vel = vel,
		giro = onde.Rotation,
		eixo = if eixo.Magnitude > 0.01 then eixo.Unit else Vector3.yAxis,
		rapidez = 18 + math.random() * 14,
		quiques = C.quiques,
		parada = false,
		nasceu = os.clock(),
		ate = math.huge,
		dono = dono,
	})
	if not laco then
		laco = RunService.Heartbeat:Connect(passo)
	end
end

-- quantas cápsulas existem agora (teste)
function EfeitosTiro.quantas(): number
	return #lista
end

return EfeitosTiro
