--[[
	POSES feitas por código (sem precisar publicar animação):
	- Agachado: pernas dobradas, tronco levemente inclinado; andando agachado as pernas alternam.
	- Rolagem: cambalhota para frente com as pernas encolhidas.
	Usado pelo servidor (para o tiro acertar o corpo agachado) e por todos os jogadores (para ver a pose).
	Funciona com bonecos R15 (o padrão do Roblox). Quando você fizer animações no Animation Editor,
	elas podem substituir isto.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local PoseArma = require(ReplicatedStorage:WaitForChild("PoseArma"))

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

-- GUARDA (punhos levantados, atributo "Guarda") e SOCO (braço esticado para frente).
-- Com a guarda o soco sai dela e volta para ela; sem guarda sai do braço solto.
local function aplicarSoco(personagem: Model, agora: number)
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
	local direitaSoca = personagem:GetAttribute("SocoMao") ~= "Esquerda"
	for _, lado in { "Right", "Left" } do
		local ombro = motor(personagem, lado .. "UpperArm", lado .. "Shoulder")
		local cotovelo = motor(personagem, lado .. "LowerArm", lado .. "Elbow")
		local punho = motor(personagem, lado .. "Hand", lado .. "Wrist")
		local soca = socando and (lado == "Right") == direitaSoca
		if ombro and (guarda or soca) then
			local sinal = if lado == "Right" then 1 else -1
			-- vai rápido e volta: força máxima no meio do movimento
			local forca = if soca then math.sin(t * math.pi) else 0
			local base = if guarda then 1 else 0
			local ergue = rad(G.ombro * base + (95 - G.ombro * base) * forca)
			local fecha = rad(G.fechar * base * (1 - forca)) * sinal
			ombro.Transform = CFrame.Angles(ergue, 0, fecha)
			if cotovelo then
				cotovelo.Transform = CFrame.Angles(rad(G.cotovelo * base * (1 - forca) + 25 * (1 - base) * (1 - forca)), 0, 0)
			end
			if punho and guarda then
				punho.Transform = CFrame.Angles(0, 0, rad(G.punho) * sinal * (1 - forca))
			end
		end
	end
end

function Poses.aplicar(personagem: Model, agora: number)
	aplicarSoco(personagem, agora)
	local rolando, progresso = Poses.rolando(personagem, agora)
	aplicarPernas(personagem, agora, rolando, progresso)
	-- segurar a arma com as duas mãos (depois das pernas: usa a posição do quadril)
	PoseArma.aplicar(personagem, rolando)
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
	if Poses.rolando(personagem, agora) then
		return 0.6
	elseif personagem:GetAttribute("Agachado") == true then
		return 0.55
	end
	return 0
end

return Poses
