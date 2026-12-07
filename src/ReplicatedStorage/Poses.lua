--[[
	POSES feitas por código (sem precisar publicar animação):
	- Agachado: pernas dobradas, tronco levemente inclinado; andando agachado as pernas alternam.
	- Rolagem: cambalhota para frente com as pernas encolhidas.
	- Pilotando: moto/bicicleta (deitado para frente, mãos no guidão) e carro (mãos no volante).
	- Arma branca: pose de segurar e golpe de verdade (GolpeBranco.lua).
	Usado pelo servidor (para o tiro acertar o corpo agachado) e por todos os jogadores (para ver a pose).
	Funciona com bonecos R15 (o padrão do Roblox). Quando você fizer animações no Animation Editor,
	elas podem substituir isto.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local PoseArma = require(ReplicatedStorage:WaitForChild("PoseArma"))
local GolpeBranco = require(ReplicatedStorage:WaitForChild("GolpeBranco"))
local Finalizacao = require(ReplicatedStorage:WaitForChild("Finalizacao")) -- caído e finalização (Config.Caido)

local Poses = {}
local rad = math.rad
local aplicarPernas -- definida mais abaixo

-- junta do boneco: Motor6D (rig antigo) ou AnimationConstraint (rig novo do Roblox, padrão desde 2026).
-- As duas têm Transform, e C0/C1 para leitura, com a mesma conta.
local function motor(personagem: Model, parte: string, nome: string): any
	local p = personagem:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nome)
	return if m and (m:IsA("AnimationConstraint") or m:IsA("Motor6D")) then m else nil
end

function Poses.rolando(personagem: Model, agora: number): (boolean, number)
	local inicio = personagem:GetAttribute("RolagemInicio")
	if not inicio then
		return false, 0
	end
	local progresso = (agora - inicio) / Config.Movimento.rolagemDuracao
	return progresso >= 0 and progresso < 1, progresso
end

-- GUARDA (punhos levantados, atributo "Guarda") e SOCO de verdade (Config.Soco.golpe):
-- 1) preparo: o braço recua um pouco e o tronco gira para trás; 2) estalo: o braço sai rápido e estica,
-- o tronco gira para frente e inclina, o punho gira (palma para baixo); 3) segura no impacto; 4) volta para a guarda.
-- Sem guarda o soco sai do braço solto e volta para ele. Cada pose vira CFrames das juntas e o meio do caminho
-- é CFrame:Lerp (o braço gira direto de uma pose para a outra).
local function suave(x: number): number -- começa e termina devagar
	return x * x * (3 - 2 * x)
end
local function estalo(x: number): number -- sai muito rápido e freia no fim
	return 1 - (1 - x) ^ 3
end

local SOLTO = { ombro = { 0, 0, 0 }, cotovelo = 20, pulso = 0 }

-- pose (Config) → CFrames das juntas; s = 1 braço direito, −1 esquerdo (espelho); extraCotovelo em graus
local function juntas(pose, s: number, extraCotovelo: number?)
	local o = pose.ombro
	return {
		ombro = CFrame.Angles(rad(o[1]), rad(o[2]) * s, rad(o[3]) * s),
		cotovelo = CFrame.Angles(rad(pose.cotovelo + (extraCotovelo or 0)), 0, 0),
		pulso = CFrame.Angles(0, rad(pose.pulso) * s, 0),
	}
end
local function misturar(a, b, k: number)
	return { ombro = a.ombro:Lerp(b.ombro, k), cotovelo = a.cotovelo:Lerp(b.cotovelo, k), pulso = a.pulso:Lerp(b.pulso, k) }
end

local function aplicarSoco(personagem: Model, agora: number)
	if personagem:FindFirstChildOfClass("Tool") then
		return -- com arma branca na mão o golpe é o do módulo GolpeBranco; com arma de fogo não soca
	end
	local guarda = personagem:GetAttribute("Guarda") == true and personagem:FindFirstChildOfClass("Tool") == nil
	local inicio = personagem:GetAttribute("SocoEm")
	local t = if inicio then (agora - inicio) / Config.Soco.duracaoAnimacao else 1
	local socando = t >= 0 and t < 1
	if not guarda and not socando then
		return
	end
	local G = Config.Soco.guarda
	-- o meu boneco em 1ª pessoa: guarda mais baixa e aberta (os punhos ficam nos cantos de baixo da tela)
	if RunService:IsClient() and personagem == (Players.LocalPlayer and Players.LocalPlayer.Character) then
		local cabeca = personagem:FindFirstChild("Head") :: BasePart?
		local camera = workspace.CurrentCamera
		if cabeca and camera and (camera.CFrame.Position - cabeca.Position).Magnitude < 2 then
			G = Config.Soco.guarda1p
		end
	end
	local S = Config.Soco.golpe
	local repouso = if guarda then G else SOLTO
	local direitaSoca = personagem:GetAttribute("SocoMao") ~= "Esquerda"

	-- tronco (giro e inclinação) do braço que soca, em graus
	local tronco, inclinar = 0, 0
	for _, lado in { "Right", "Left" } do
		local ombro = motor(personagem, lado .. "UpperArm", lado .. "Shoulder")
		local cotovelo = motor(personagem, lado .. "LowerArm", lado .. "Elbow")
		local punho = motor(personagem, lado .. "Hand", lado .. "Wrist")
		local soca = socando and (lado == "Right") == direitaSoca
		if ombro and (guarda or soca) then
			local s = if lado == "Right" then 1 else -1
			local J
			if soca then
				local base = juntas(repouso, s)
				if t < S.fasePreparo then
					local k = suave(t / S.fasePreparo)
					J = misturar(base, juntas(S.preparo, s), k)
					tronco, inclinar = (S.preparo.tronco or 0) * k, 0
				elseif t < S.faseEstalo then
					local k = estalo((t - S.fasePreparo) / (S.faseEstalo - S.fasePreparo))
					J = misturar(juntas(S.preparo, s), juntas(S.estendido, s), k)
					tronco = (S.preparo.tronco or 0) + ((S.estendido.tronco or 0) - (S.preparo.tronco or 0)) * k
					inclinar = (S.estendido.inclinar or 0) * k
				elseif t < S.faseSegura then
					J = juntas(S.estendido, s)
					tronco, inclinar = S.estendido.tronco or 0, S.estendido.inclinar or 0
				else
					local k = suave((t - S.faseSegura) / (1 - S.faseSegura))
					J = misturar(juntas(S.estendido, s), base, k)
					tronco, inclinar = (S.estendido.tronco or 0) * (1 - k), (S.estendido.inclinar or 0) * (1 - k)
				end
			else
				-- o outro braço fecha mais a guarda enquanto o soco sai
				J = juntas(repouso, s, if socando then S.outraMao else 0)
			end
			ombro.Transform = J.ombro
			if cotovelo then
				cotovelo.Transform = J.cotovelo
			end
			if punho then
				punho.Transform = J.pulso
			end
		end
	end
	-- tronco: gira junto com o soco (o ombro do braço que soca vai para frente) e inclina um pouco
	if socando then
		local cintura = motor(personagem, "UpperTorso", "Waist")
		if cintura then
			local lado = if direitaSoca then 1 else -1
			cintura.Transform = CFrame.Angles(rad(inclinar), rad(tronco) * lado, 0)
		end
	end
end

-- PILOTANDO (Config.PosePilotar): na moto e na bicicleta o boneco deita para frente, mãos no guidão e pés para
-- trás; no carro as mãos vão para o volante. O banco diz o tipo (atributo "Pose" do VehicleSeat, Veiculos.lua).
-- Cada junta = {x, y, z} graus; o braço/perna esquerdo é o espelho (y e z trocam de sinal). Junta sem número = a do Roblox.
local function aplicarPilotando(personagem: Model): boolean
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local banco = hum and hum.SeatPart
	local tipo = banco and banco:GetAttribute("Pose")
	local P = tipo and Config.PosePilotar and Config.PosePilotar[tipo]
	if not P then
		return false
	end
	local function por(m, a, s: number)
		if m and a then
			m.Transform = CFrame.Angles(rad(a[1]), rad(a[2]) * s, rad(a[3]) * s)
		end
	end
	por(motor(personagem, "UpperTorso", "Waist"), P.cintura, 1)
	por(motor(personagem, "Head", "Neck"), P.pescoco, 1)
	for _, lado in { "Right", "Left" } do
		local s = if lado == "Right" then 1 else -1
		por(motor(personagem, lado .. "UpperArm", lado .. "Shoulder"), P.ombro, s)
		por(motor(personagem, lado .. "LowerArm", lado .. "Elbow"), P.cotovelo, s)
		por(motor(personagem, lado .. "Hand", lado .. "Wrist"), P.pulso, s)
		por(motor(personagem, lado .. "UpperLeg", lado .. "Hip"), P.quadril, s)
		por(motor(personagem, lado .. "LowerLeg", lado .. "Knee"), P.joelho, s)
		por(motor(personagem, lado .. "Foot", lado .. "Ankle"), P.tornozelo, s)
	end
	return true
end

function Poses.aplicar(personagem: Model, agora: number)
	if Finalizacao.aplicarCaido(personagem, agora) then
		return -- caído: deitado/rastejando, nada mais
	end
	if aplicarPilotando(personagem) then
		-- dirigindo: nada de soco nem agachar; na moto/bicicleta com arma de fogo o braço aponta a arma (Config.TiroVeiculo)
		PoseArma.aplicarVeiculo(personagem)
		return
	end
	aplicarSoco(personagem, agora)
	local rolando, progresso = Poses.rolando(personagem, agora)
	aplicarPernas(personagem, agora, rolando, progresso)
	-- segurar a arma com as duas mãos (depois das pernas: usa a posição do quadril)
	PoseArma.aplicar(personagem, rolando)
	-- arma branca: pose de segurar e o golpe de verdade (Config.GolpesBrancos)
	GolpeBranco.aplicar(personagem, agora, rolando)
	-- finalizando quem está caído (pisão, tiro na cabeça, golpe): por cima de tudo
	Finalizacao.aplicarFinalizador(personagem, agora)
end

function aplicarPernas(personagem: Model, agora: number, rolando: boolean, progresso: number)
	local agachado = personagem:GetAttribute("Agachado") == true
	if not agachado and not rolando then
		return
	end

	local raiz = motor(personagem, "LowerTorso", "Root")
	local quadrilE = motor(personagem, "LeftUpperLeg", "LeftHip")
	local quadrilD = motor(personagem, "RightUpperLeg", "RightHip")
	local joelhoE = motor(personagem, "LeftLowerLeg", "LeftKnee")
	local joelhoD = motor(personagem, "RightLowerLeg", "RightKnee")
	local tornozeloE = motor(personagem, "LeftFoot", "LeftAnkle")
	local tornozeloD = motor(personagem, "RightFoot", "RightAnkle")
	if not (raiz and quadrilE and quadrilD and joelhoE and joelhoD) then
		return -- boneco R6 ou sem as juntas padrão
	end

	if rolando then
		-- cambalhota: o corpo gira uma volta inteira para frente, pernas encolhidas
		raiz.Transform = CFrame.Angles(-math.pi * 2 * progresso, 0, 0)
		quadrilE.Transform = CFrame.Angles(rad(110), 0, 0)
		quadrilD.Transform = CFrame.Angles(rad(110), 0, 0)
		joelhoE.Transform = CFrame.Angles(rad(-140), 0, 0)
		joelhoD.Transform = CFrame.Angles(rad(-140), 0, 0)
		return
	end

	-- agachado (andando: as pernas alternam um pouco)
	local raizParte = personagem:FindFirstChild("HumanoidRootPart")
	local vel = if raizParte then raizParte.AssemblyLinearVelocity * Vector3.new(1, 0, 1) else Vector3.zero
	local passo = if vel.Magnitude > 1 then math.sin(agora * 9) * rad(16) else 0

	raiz.Transform = CFrame.Angles(rad(-12), 0, 0)
	quadrilE.Transform = CFrame.Angles(rad(80) + passo, 0, 0)
	quadrilD.Transform = CFrame.Angles(rad(80) - passo, 0, 0)
	joelhoE.Transform = CFrame.Angles(rad(-115), 0, 0)
	joelhoD.Transform = CFrame.Angles(rad(-115), 0, 0)
	if tornozeloE then
		tornozeloE.Transform = CFrame.Angles(rad(35) - passo, 0, 0)
	end
	if tornozeloD then
		tornozeloD.Transform = CFrame.Angles(rad(35) + passo, 0, 0)
	end
end

-- quanto o quadril desce (fração da altura normal do quadril)
function Poses.quedaQuadril(personagem: Model, agora: number): number
	local caido = Finalizacao.quedaQuadril(personagem)
	if caido then
		return caido
	end
	if Poses.rolando(personagem, agora) then
		return 0.6
	elseif personagem:GetAttribute("Agachado") == true then
		return 0.55
	end
	return 0
end

return Poses
