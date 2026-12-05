--[[
	POSE DE SEGURAR ARMA (duas mãos), feita por código com "IK de dois ossos":
	- A arma é colocada na frente do peito (Config.Armas[x].mundo) e inclinada para onde o jogador mira
	  (atributo "MiraPitch" no personagem, enviado pelo cliente).
	- O braço DIREITO vai até o cabo; o braço ESQUERDO vai até o "Apoio" (Attachment na frente da arma).
	- O tronco e a cabeça inclinam junto com a mira (cintura + pescoço).
	- "Meio de lado" (04/12/2026, pedido do Felipe): o tronco gira para a direita (ombro esquerdo para a frente,
	  como quem segura arma de verdade) e a cabeça volta para a frente; a arma continua apontando para a mira.
	  Graus e ajuste do cabo em Config.Mira.lado (fuzil = armas de duas mãos, pistola) ou `lado` na própria arma.
	Roda em todos os clientes (para ver os outros) e no servidor (o tiro acerta o corpo na pose certa).
	O mesmo cálculo de braço (PoseArma.braco) é usado pela visão em 1ª pessoa (Cliente/VistaArma).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local PoseArma = {}

-- cliente: o meu personagem usa a mira ao vivo da câmera e some em 1ª pessoa (a VistaArma desenha os braços)
PoseArma.personagemLocal = nil :: Model?
PoseArma.pitchLocal = nil :: number?
PoseArma.yawLocal = nil :: number? -- para os lados em relação ao corpo (pilotando: PoseArma.aplicarVeiculo)
PoseArma.ocultarLocal = false

local estado = setmetatable({}, { __mode = "k" })

-- rotação que leva a direção u até a direção v (as duas unitárias)
local function rotEntre(u: Vector3, v: Vector3): CFrame
	local eixo = u:Cross(v)
	local cos = math.clamp(u:Dot(v), -1, 1)
	if eixo.Magnitude < 1e-5 then
		if cos > 0 then
			return CFrame.identity
		end
		local outro = if math.abs(u.X) < 0.9 then Vector3.xAxis else Vector3.yAxis
		return CFrame.fromAxisAngle(u:Cross(outro).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(eixo.Unit, math.acos(cos))
end

-- posição do cotovelo: ombro S, pulso W, comprimentos a (braço) e b (antebraço), polo = para onde o cotovelo aponta
local function cotovelo(S: Vector3, W: Vector3, a: number, b: number, polo: Vector3): Vector3
	local v = W - S
	local u = if v.Magnitude > 1e-4 then v.Unit else Vector3.new(0, -1, 0)
	local d = math.clamp(v.Magnitude, math.abs(a - b) + 1e-3, a + b - 1e-3)
	local x = (a * a - b * b + d * d) / (2 * d)
	local h = math.sqrt(math.max(0, a * a - x * x))
	local p = polo - u * polo:Dot(u)
	if p.Magnitude < 1e-4 then
		p = Vector3.new(0, -1, 0) - u * -u.Y
	end
	if p.Magnitude < 1e-4 then
		p = Vector3.xAxis
	end
	return S + u * x + p.Unit * h
end

--[[
	Calcula onde ficam o braço e o antebraço.
	g = { aS, aE (ombro e cotovelo no BRAÇO), bE, bW (cotovelo e pulso no ANTEBRAÇO) } em coordenadas da peça.
	S = ombro no mundo, W = pulso no mundo, ref = rotação de referência (tronco ou câmera).
]]
function PoseArma.braco(S: Vector3, W: Vector3, g, polo: Vector3, ref: CFrame): (CFrame, CFrame)
	local a = (g.aE - g.aS).Magnitude
	local b = (g.bW - g.bE).Magnitude
	local E = cotovelo(S, W, a, b, polo)
	local r1 = rotEntre(ref:VectorToWorldSpace(g.aE - g.aS).Unit, (E - S).Unit) * ref.Rotation
	local braco = CFrame.new(S) * r1 * CFrame.new(-g.aS)
	local r2 = rotEntre(r1:VectorToWorldSpace(g.bW - g.bE).Unit, (W - E).Unit) * r1
	local antebraco = CFrame.new(E) * r2 * CFrame.new(-g.bE)
	return braco, antebraco
end

-- onde a mão esquerda segura (Attachment "Apoio" no Handle); sem ele, um pouco à frente do cabo
function PoseArma.apoio(tool: Tool, info): CFrame
	local handle = tool:FindFirstChild("Handle")
	local a = handle and handle:FindFirstChild("Apoio")
	if a and a:IsA("Attachment") then
		return a.CFrame
	end
	return CFrame.new(0, -0.1, -(info.comprimento or 2) * (info.apoio or 0.35))
end

-- junta: Motor6D (rig antigo) ou AnimationConstraint (rig novo do Roblox); mesma conta com C0/C1/Transform
local function motor(personagem: Model, parte: string, nome: string): any
	local p = personagem:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nome)
	return if m and (m:IsA("AnimationConstraint") or m:IsA("Motor6D")) then m else nil
end

local function juntas(personagem: Model)
	return {
		root = motor(personagem, "LowerTorso", "Root"),
		waist = motor(personagem, "UpperTorso", "Waist"),
		neck = motor(personagem, "Head", "Neck"),
		rs = motor(personagem, "RightUpperArm", "RightShoulder"),
		re = motor(personagem, "RightLowerArm", "RightElbow"),
		rw = motor(personagem, "RightHand", "RightWrist"),
		ls = motor(personagem, "LeftUpperArm", "LeftShoulder"),
		le = motor(personagem, "LeftLowerArm", "LeftElbow"),
		lw = motor(personagem, "LeftHand", "LeftWrist"),
	}
end

local function geo(ombro: any, cot: any, pulso: any)
	return { aS = ombro.C1.Position, aE = cot.C0.Position, bE = cot.C1.Position, bW = pulso.C0.Position }
end

-- coloca um braço (3 juntas) para a mão terminar em "mao" (CFrame da mão no mundo)
local function posicionarBraco(tronco: CFrame, ombro: any, cot: any, pulso: any, mao: CFrame, polo: Vector3)
	local S = (tronco * ombro.C0).Position
	local W = mao * pulso.C1.Position
	local braco, antebraco = PoseArma.braco(S, W, geo(ombro, cot, pulso), polo, tronco)
	ombro.Transform = ombro.C0:Inverse() * tronco:Inverse() * braco * ombro.C1
	cot.Transform = cot.C0:Inverse() * braco:Inverse() * antebraco * cot.C1
	pulso.Transform = pulso.C0:Inverse() * antebraco:Inverse() * mao * pulso.C1
end

-- usados também pelo golpe das armas brancas (GolpeBranco.lua)
PoseArma.juntas = juntas
PoseArma.posicionarBraco = posicionarBraco

-- PILOTANDO COM ARMA (Config.TiroVeiculo; chamado pelo Poses.aplicar DEPOIS da pose de pilotar): a cintura gira um
-- pouco para a mira e o braço direito aponta a arma com uma mão só; o esquerdo continua no guidão.
-- A mira vem de "MiraPitch"/"MiraYaw" (o meu boneco usa a câmera ao vivo). Devolve true se aplicou.
function PoseArma.aplicarVeiculo(personagem: Model): boolean
	local TV = Config.TiroVeiculo
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local banco = hum and hum.SeatPart
	if not TV or not banco or not banco:IsA("VehicleSeat") or not TV.tipos[banco:GetAttribute("Pose") or ""] then
		return false
	end
	local tool = personagem:FindFirstChildOfClass("Tool")
	local info = tool and Config.Armas[tool:GetAttribute("Arma") or ""]
	local hrp = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	local maoD = personagem:FindFirstChild("RightHand")
	local grip = maoD and maoD:FindFirstChild("RightGrip")
	if not info or info.tipo == "branca" or not hrp or not grip or not grip:IsA("JointInstance") or hum.Health <= 0 then
		return false
	end
	local j = juntas(personagem)
	if not (j.root and j.waist and j.rs and j.re and j.rw) then
		return false
	end
	local ehLocal = personagem == PoseArma.personagemLocal
	local pitch = if ehLocal and PoseArma.pitchLocal then PoseArma.pitchLocal else (personagem:GetAttribute("MiraPitch") or 0)
	local yaw = if ehLocal and PoseArma.yawLocal then PoseArma.yawLocal else (personagem:GetAttribute("MiraYaw") or 0)
	pitch = math.clamp(pitch, -1.3, 1.3)

	-- cintura e cabeça viram para a mira (por cima da pose de pilotar)
	local maxC = math.rad(TV.cinturaMax)
	local yawC = math.clamp(yaw * TV.giroCintura, -maxC, maxC)
	j.waist.Transform = CFrame.Angles(0, yawC, 0) * j.waist.Transform
	if j.neck then
		j.neck.Transform = CFrame.Angles(0, math.clamp(yaw - yawC, -1, 1), 0) * j.neck.Transform
	end
	local quadril = hrp.CFrame * j.root.C0 * j.root.Transform * j.root.C1:Inverse()
	local tronco = quadril * j.waist.C0 * j.waist.Transform * j.waist.C1:Inverse()

	-- braço direito esticado na direção da mira, com o cano apontando para lá
	local dir = hrp.CFrame:VectorToWorldSpace((CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector)
	local S = (tronco * j.rs.C0).Position
	local comprimento = (j.re.C0.Position - j.rs.C1.Position).Magnitude + (j.rw.C0.Position - j.re.C1.Position).Magnitude
	local alvoPulso = S + dir * comprimento * 0.9
	local g = grip :: any
	local giroCabo = CFrame.lookAt(Vector3.zero, dir, tronco.UpVector)
	local pulso0 = (giroCabo * g.C1 * g.C0:Inverse()) * j.rw.C1.Position -- onde o pulso fica com o cabo na origem
	local cabo = CFrame.new(alvoPulso - pulso0) * giroCabo
	posicionarBraco(tronco, j.rs, j.re, j.rw, cabo * g.C1 * g.C0:Inverse(), tronco:VectorToWorldSpace(Vector3.new(1, -1, 0.3)))
	return true
end

local function desligar(j)
	for _, nome in { "waist", "neck", "rs", "re", "rw", "ls", "le", "lw" } do
		if j[nome] then
			j[nome].Transform = CFrame.identity
		end
	end
end

-- chamado a cada quadro (Stepped), DEPOIS das animações e das poses de agachar
function PoseArma.aplicar(personagem: Model, rolando: boolean)
	local st = estado[personagem]
	if not st then
		st = { pitch = 0, t = os.clock(), ativo = false }
		estado[personagem] = st
	end
	local agora = os.clock()
	local dt = math.min(agora - st.t, 0.1)
	st.t = agora

	local tool = personagem:FindFirstChildOfClass("Tool")
	local nome = tool and tool:GetAttribute("Arma")
	local info = nome and Config.Armas[nome]
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local hrp = personagem:FindFirstChild("HumanoidRootPart")
	local maoD = personagem:FindFirstChild("RightHand")
	local grip = maoD and maoD:FindFirstChild("RightGrip")
	local handle = tool and tool:FindFirstChild("Handle")
	local ehLocal = personagem == PoseArma.personagemLocal
	local ativo = info ~= nil and info.mundo ~= nil and hum ~= nil and hum.Health > 0 and hum.SeatPart == nil
		and not rolando and hrp ~= nil and grip ~= nil and grip:IsA("JointInstance") and handle ~= nil
		and not (ehLocal and PoseArma.ocultarLocal)

	local j = juntas(personagem)
	if not (j.root and j.waist and j.rs and j.re and j.rw and j.ls and j.le and j.lw) then
		return -- boneco R6 ou sem as juntas padrão
	end
	if not ativo then
		if st.ativo then
			st.ativo = false
			desligar(j)
		end
		return
	end
	st.ativo = true

	-- mira (para cima/baixo), suavizada
	local alvo = if ehLocal and PoseArma.pitchLocal then PoseArma.pitchLocal else (personagem:GetAttribute("MiraPitch") or 0)
	alvo = math.clamp(alvo, -1.3, 1.3)
	st.pitch += (alvo - st.pitch) * math.min(1, dt * 15)
	local cintura = st.pitch * 0.5
	local resto = st.pitch - cintura

	-- meio de lado: armas de duas mãos giram mais que as pistolas
	local L = info.lado or (if (info.apoio or 0) > 0.1 then Config.Mira.lado.fuzil else Config.Mira.lado.pistola)
	local giro = math.rad(L.giro)
	j.waist.Transform = CFrame.Angles(cintura, 0, 0) * CFrame.Angles(0, -giro, 0)
	if j.neck then
		j.neck.Transform = CFrame.Angles(resto * 0.7, 0, 0) * CFrame.Angles(0, giro * 0.85, 0) -- olha para a frente
	end
	local quadril = hrp.CFrame * j.root.C0 * j.root.Transform * j.root.C1:Inverse()
	local tronco = quadril * j.waist.C0 * j.waist.Transform * j.waist.C1:Inverse()
	-- a arma é posta pelo tronco SEM o giro de lado: continua apontando para onde o jogador mira
	local troncoReto = quadril * j.waist.C0 * CFrame.Angles(cintura, 0, 0) * j.waist.C1:Inverse()

	local m, d = info.mundo, L.cabo or { 0, 0, 0 }
	local cabo = troncoReto * CFrame.Angles(resto, 0, 0) * CFrame.new(m[1] + d[1], m[2] + d[2], m[3] + d[3])
	-- mão direita: o Roblox prende a arma assim -> mão * C0 = cabo * C1
	local maoDireita = cabo * (grip :: any).C1 * (grip :: any).C0:Inverse()
	posicionarBraco(tronco, j.rs, j.re, j.rw, maoDireita, tronco:VectorToWorldSpace(Vector3.new(1, -1.2, 0.4)))

	-- mão esquerda: no Apoio da arma, com a mesma direção da mão direita
	local maoE = personagem:FindFirstChild("LeftHand")
	local pegaE = maoE and maoE:FindFirstChild("LeftGripAttachment")
	local giroGrip = (cabo * (grip :: any).C1).Rotation
	local pontoE = cabo * PoseArma.apoio(tool, info).Position
	local alvoE = CFrame.new(pontoE) * giroGrip * CFrame.Angles(0, 0, math.rad(info.giroMaoEsquerda or 0))
	local maoEsquerda = if pegaE then alvoE * pegaE.CFrame:Inverse() else alvoE
	posicionarBraco(tronco, j.ls, j.le, j.lw, maoEsquerda, tronco:VectorToWorldSpace(Vector3.new(-1, -1.2, 0.2)))
end

return PoseArma
