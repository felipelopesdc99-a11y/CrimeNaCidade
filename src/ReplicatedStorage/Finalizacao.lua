--[[
	POSES DO CAÍDO E DA FINALIZAÇÃO (feitas por código, como o resto das Poses). Config.Caido.
	- CAÍDO (atributo "Caido" no personagem): deitado de bruços, rastejando (braços puxam o corpo, pernas
	  arrastam). O LowerTorso é posto deitado no chão pela junta Root (o HumanoidRootPart continua em pé:
	  o cliente dele abaixa o quadril, Poses.quedaQuadril).
	- FINALIZANDO (atributos "Finalizando" = tipo e "FinalizandoEm" = hora do servidor):
	  pisao = levanta a perna direita e pisa na cabeça de quem está caído;
	  tiro  = inclina e aponta a arma (uma mão) para a cabeça ("FinalizarAlvo"), coice no tiro;
	  golpe = agachado (atributo Agachado) e o tronco inclinado: o golpe normal da arma branca desce até o chão.
	Chamado pelo Poses.aplicar (servidor e todos os clientes), por isso os tiros acertam o corpo deitado.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PoseArma = require(ReplicatedStorage:WaitForChild("PoseArma"))

local Finalizacao = {}
local rad = math.rad

local estado = setmetatable({}, { __mode = "k" })

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function motor(personagem: Model, parte: string, nome: string): any
	local p = personagem:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nome)
	return if m and (m:IsA("AnimationConstraint") or m:IsA("Motor6D")) then m else nil
end

local NOMES = {
	{ "LowerTorso", "Root" }, { "UpperTorso", "Waist" }, { "Head", "Neck" },
	{ "RightUpperArm", "RightShoulder" }, { "RightLowerArm", "RightElbow" }, { "RightHand", "RightWrist" },
	{ "LeftUpperArm", "LeftShoulder" }, { "LeftLowerArm", "LeftElbow" }, { "LeftHand", "LeftWrist" },
	{ "RightUpperLeg", "RightHip" }, { "RightLowerLeg", "RightKnee" }, { "RightFoot", "RightAnkle" },
	{ "LeftUpperLeg", "LeftHip" }, { "LeftLowerLeg", "LeftKnee" }, { "LeftFoot", "LeftAnkle" },
}

-- volta todas as juntas ao normal (quando sai do caído ou acaba a finalização)
local function zerar(personagem: Model)
	for _, n in NOMES do
		local m = motor(personagem, n[1], n[2])
		if m then
			m.Transform = CFrame.identity
		end
	end
end

local function st(personagem: Model)
	local s = estado[personagem]
	if not s then
		s = { caido = false, fin = false, fase = 0, t = os.clock() }
		estado[personagem] = s
	end
	return s
end

-- chão embaixo do boneco (ignora todos os personagens)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function alturaChao(personagem: Model, pos: Vector3): number
	local lista = { personagem }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(lista, p.Character)
		end
	end
	local veiculos = workspace:FindFirstChild("Veiculos")
	if veiculos then
		table.insert(lista, veiculos)
	end
	params.FilterDescendantsInstances = lista
	local r = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), params)
	return if r then r.Position.Y else pos.Y - 3
end

-- junta com rotação de braço/perna (y e z espelhados do lado esquerdo)
local function girar(m: any, x: number, y: number, z: number, s: number)
	if m then
		m.Transform = CFrame.Angles(rad(x), rad(y) * s, rad(z) * s)
	end
end

-- CAÍDO: devolve true se o boneco está caído (o Poses não aplica mais nada nele)
function Finalizacao.aplicarCaido(personagem: Model, agora: number): boolean
	local s = st(personagem)
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local hrp = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	local caido = personagem:GetAttribute("Caido") == true and hum ~= nil and hrp ~= nil
	if caido and hum.Health <= 0 then
		return true -- morreu caído: o corpo continua deitado (não levanta antes de cair)
	end
	if not caido then
		if s.caido then
			s.caido = false
			zerar(personagem)
		end
		return false
	end
	s.caido = true
	local raiz = motor(personagem, "LowerTorso", "Root")
	if not raiz or not hrp then
		return true
	end
	local C = Config.Caido
	-- deitado de bruços: a frente do quadril para o chão, a cabeça para onde o boneco olha
	local chao = alturaChao(personagem, hrp.Position)
	local alvo = CFrame.new(hrp.Position.X, chao + C.alturaCorpo, hrp.Position.Z) * hrp.CFrame.Rotation * CFrame.Angles(rad(-88), 0, 0)
	raiz.Transform = raiz.C0:Inverse() * hrp.CFrame:Inverse() * alvo * raiz.C1

	-- rastejar: braços e pernas alternam conforme a velocidade
	local dt = math.min(os.clock() - s.t, 0.1)
	s.t = os.clock()
	local vel = (hrp.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local k = math.clamp(vel / math.max(C.velocidade, 0.1), 0, 1)
	s.fase += dt * (2 + 5 * k)
	local f = s.fase
	girar(motor(personagem, "UpperTorso", "Waist"), 10, 0, 0, 1) -- peito um pouco levantado
	girar(motor(personagem, "Head", "Neck"), 45, 0, 0, 1) -- olha para a frente (deitado)
	for _, lado in { "Right", "Left" } do
		local sg = if lado == "Right" then 1 else -1
		local fl = f + (if lado == "Right" then 0 else math.pi)
		local onda = math.sin(fl) * k
		girar(motor(personagem, lado .. "UpperArm", lado .. "Shoulder"), 150 + 22 * onda, 0, 22, sg)
		girar(motor(personagem, lado .. "LowerArm", lado .. "Elbow"), 45 + 25 * onda, 0, 0, sg)
		girar(motor(personagem, lado .. "Hand", lado .. "Wrist"), 0, 0, 0, sg)
		girar(motor(personagem, lado .. "UpperLeg", lado .. "Hip"), -6 + 10 * math.sin(fl + math.pi) * k, 0, 6, sg)
		girar(motor(personagem, lado .. "LowerLeg", lado .. "Knee"), -18 - 22 * math.max(0, math.sin(fl)) * k, 0, 0, sg)
		girar(motor(personagem, lado .. "Foot", lado .. "Ankle"), 30, 0, 0, sg)
	end
	return true
end

-- quadros-chave: {t (s), valores...}; devolve os valores no tempo t (suave entre os quadros)
local function quadro(lista, t: number)
	if t <= lista[1][1] then
		return lista[1]
	end
	for i = 1, #lista - 1 do
		local a, b = lista[i], lista[i + 1]
		if t <= b[1] then
			local k = suave((t - a[1]) / (b[1] - a[1]))
			local r = { t }
			for n = 2, #a do
				r[n] = a[n] + (b[n] - a[n]) * k
			end
			return r
		end
	end
	return lista[#lista]
end

-- PISÃO: {t, quadril, joelho, tornozelo, cintura (+ = para trás), braços abertos, cabeça}
local function pisao(personagem: Model, t: number)
	local T = Config.Caido.tipos.pisao
	local i = T.impacto
	local q = quadro({
		{ 0, 0, 0, 0, 0, 0, 0 },
		{ i * 0.65, 105, -115, 25, 10, 35, -30 }, -- joelho lá em cima, tronco para trás
		{ i, 22, -6, -10, -14, 20, -40 }, -- pisa (perna quase esticada na cabeça)
		{ i + 0.3, 24, -8, -10, -10, 18, -35 },
		{ T.duracao, 0, 0, 0, 0, 0, 0 },
	}, t)
	girar(motor(personagem, "RightUpperLeg", "RightHip"), q[2], 0, 0, 1)
	girar(motor(personagem, "RightLowerLeg", "RightKnee"), q[3], 0, 0, 1)
	girar(motor(personagem, "RightFoot", "RightAnkle"), q[4], 0, 0, 1)
	girar(motor(personagem, "LeftLowerLeg", "LeftKnee"), -q[2] * 0.12, 0, 0, 1) -- a perna de apoio dobra um pouco
	girar(motor(personagem, "UpperTorso", "Waist"), q[5], 0, 0, 1)
	girar(motor(personagem, "Head", "Neck"), q[7], 0, 0, 1)
	for _, lado in { "Right", "Left" } do
		local sg = if lado == "Right" then 1 else -1
		girar(motor(personagem, lado .. "UpperArm", lado .. "Shoulder"), 15, 0, q[6], sg)
		girar(motor(personagem, lado .. "LowerArm", lado .. "Elbow"), 20, 0, 0, sg)
	end
end

-- TIRO NA CABEÇA: aponta a arma com uma mão para "FinalizarAlvo" (igual ao tiro da moto, PoseArma.aplicarVeiculo)
local function tiro(personagem: Model, t: number)
	local T = Config.Caido.tipos.tiro
	local alvo = personagem:GetAttribute("FinalizarAlvo")
	local hrp = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	local maoD = personagem:FindFirstChild("RightHand")
	local grip = maoD and maoD:FindFirstChild("RightGrip")
	if typeof(alvo) ~= "Vector3" or not hrp or not grip or not grip:IsA("JointInstance") then
		return
	end
	local j = PoseArma.juntas(personagem)
	if not (j.root and j.waist and j.rs and j.re and j.rw) then
		return
	end
	local k = suave(t / 0.45) * (1 - suave((t - (T.duracao - 0.35)) / 0.35))
	-- coice: logo depois do tiro a arma sobe um pouco e volta
	local coice = if t >= T.impacto then math.max(0, 1 - (t - T.impacto) / 0.18) else 0
	j.waist.Transform = CFrame.Angles(rad(-14) * k, 0, 0)
	if j.neck then
		j.neck.Transform = CFrame.Angles(rad(-28) * k, 0, 0)
	end
	local quadril = hrp.CFrame * j.root.C0 * j.root.Transform * j.root.C1:Inverse()
	local tronco = quadril * j.waist.C0 * j.waist.Transform * j.waist.C1:Inverse()
	local S = (tronco * j.rs.C0).Position
	local dirAlvo = (alvo - S).Unit
	local dir = tronco.LookVector:Lerp(dirAlvo, k)
	dir = (dir + tronco.UpVector * 0.35 * coice).Unit
	local comprimento = (j.re.C0.Position - j.rs.C1.Position).Magnitude + (j.rw.C0.Position - j.re.C1.Position).Magnitude
	local alvoPulso = S + dir * comprimento * 0.92
	local g = grip :: any
	local giroCabo = CFrame.lookAt(Vector3.zero, dir, tronco.UpVector)
	local pulso0 = (giroCabo * g.C1 * g.C0:Inverse()) * j.rw.C1.Position
	local cabo = CFrame.new(alvoPulso - pulso0) * giroCabo
	PoseArma.posicionarBraco(tronco, j.rs, j.re, j.rw, cabo * g.C1 * g.C0:Inverse(), tronco:VectorToWorldSpace(Vector3.new(1, -1, 0.3)))
	-- a outra mão solta (arma com uma mão só)
	for _, nome in { "ls", "le", "lw" } do
		if j[nome] then
			j[nome].Transform = CFrame.identity
		end
	end
end

-- GOLPE (arma branca): o golpe é o normal da arma; aqui só inclina o tronco para ele descer até o chão
local function golpe(personagem: Model, t: number)
	local T = Config.Caido.tipos.golpe
	local k = suave(t / 0.3) * (1 - suave((t - (T.duracao - 0.3)) / 0.3))
	local cintura = motor(personagem, "UpperTorso", "Waist")
	if cintura then
		cintura.Transform = CFrame.Angles(rad(-38) * k, 0, 0) * cintura.Transform
	end
end

-- FINALIZADOR: chamado no fim do Poses.aplicar (por cima da pose da arma e do golpe)
function Finalizacao.aplicarFinalizador(personagem: Model, agora: number)
	local s = st(personagem)
	local tipo = personagem:GetAttribute("Finalizando")
	local inicio = personagem:GetAttribute("FinalizandoEm")
	local T = tipo and Config.Caido.tipos[tipo]
	local t = if T and inicio then agora - inicio else -1
	if not T or t < 0 or t > T.duracao then
		if s.fin then
			s.fin = false
			zerar(personagem)
		end
		return
	end
	s.fin = true
	if tipo == "pisao" then
		pisao(personagem, t)
	elseif tipo == "tiro" then
		tiro(personagem, t)
	elseif tipo == "golpe" then
		golpe(personagem, t)
	end
end

-- quanto o quadril desce caído (Poses.quedaQuadril)
function Finalizacao.quedaQuadril(personagem: Model): number?
	if personagem:GetAttribute("Caido") == true then
		return Config.Caido.quedaQuadril
	end
	return nil
end

return Finalizacao
