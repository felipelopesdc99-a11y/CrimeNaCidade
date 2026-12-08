--[[
	MOVIMENTO (todos os números ficam em Config.Movimento)
	- SHIFT segurado andando: corre e gasta energia (celular: botão 🏃).
	- CTRL: CAMBALHOTA para onde está andando (parado: para a frente), da mesma distância do deslize (~18 studs).
	  Pedido do Felipe 04/12: primeiro "sem cambalhota" (Ctrl deslizava), depois "ctrl dá uma cambalhota da mesma
	  distância da rolagem". O deslize continua no correndo + C.
	- C: agacha / levanta. Agachado anda devagar e o recuo das armas diminui.
	- A energia recarrega depois de 1 segundo sem correr. Se zerar, fica cansado até recarregar um pouco.
	ESTILO PVP (04/12/2026):
	- Arranca aos poucos (aceleração); de lado anda 90%, para trás 72%; só corre para a FRENTE.
	- Pulo gasta energia e tem espera (sem pula-pula); ao cair no chão freia um instante.
	- Correndo + C = DESLIZA agachado e vai freando.
	- 1ª pessoa: a câmera balança no ritmo dos passos, inclina de leve andando de lado e afunda ao cair.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Poses = require(ReplicatedStorage:WaitForChild("Poses"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local UI = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)

local player = Players.LocalPlayer
local M = Config.Movimento
local Movimento = {}

local energia = M.energiaMax
local cansado = false
local ultimoGasto = 0
local shiftApertado = false
local correrCelular = false
local agachado = false
local rolando = false
local ultimaRolagem = 0
local deslizando = false
local ultimoDeslize = 0
local velAtual = 0 -- velocidade de agora (vai subindo até a máxima: aceleração)
local ultimoPulo = 0
local lentoAte = 0 -- depois de cair no chão anda mais devagar até este momento
local quedaCamera = 0 -- quanto a câmera afunda ao cair (volta sozinha)
local noArDesde: number? = nil

local function setAgachado(valor: boolean)
	if agachado == valor then
		return
	end
	agachado = valor
	player:SetAttribute("Agachado", valor)
	-- mostra na hora para mim e avisa o servidor (que avisa os outros jogadores)
	if player.Character then
		player.Character:SetAttribute("Agachado", valor)
	end
	remotes:WaitForChild("Agachar"):FireServer(valor)
end

-- caído (rasteja) ou numa finalização (parado): sem rolar, agachar, deslizar nem correr (Config.Caido)
local function travadoCaido(): boolean
	local c = player.Character
	return c ~= nil and (c:GetAttribute("Caido") == true or c:GetAttribute("Finalizando") ~= nil
		or c:GetAttribute("SendoFinalizado") == true)
end

-- valores com o bônus do nível do personagem (energia, fôlego, velocidade)
local function energiaMaxima(): number
	return M.energiaMax * Niveis.fator(player, "energia")
end

-- gasta energia (devolve false se não tiver o suficiente)
function Movimento.gastar(quantidade: number): boolean
	if cansado or energia < quantidade then
		player:SetAttribute("SemEnergia", os.clock())
		return false
	end
	energia -= quantidade
	ultimoGasto = os.clock()
	return true
end

-- gasta energia SEM recusar (o tiro gasta um pouco, mas atira mesmo sem energia) e segura a recarga
function Movimento.cansar(quantidade: number)
	energia = math.max(0, energia - quantidade)
	ultimoGasto = os.clock()
end

function Movimento.rolar()
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	if not hum or not raiz or hum.Health <= 0 or travadoCaido() then
		return
	end
	if rolando or os.clock() - ultimaRolagem < M.rolagemDuracao + M.rolagemEspera then
		return
	end
	if hum.FloorMaterial == Enum.Material.Air then
		return -- só rola no chão
	end
	if energia < M.rolagemCusto then
		player:SetAttribute("SemEnergia", os.clock()) -- a HUD pisca a barra
		return
	end

	energia -= M.rolagemCusto
	ultimoGasto = os.clock()
	ultimaRolagem = os.clock()
	rolando = true
	player:SetAttribute("Rolando", true)
	setAgachado(false)
	personagem:SetAttribute("RolagemInicio", workspace:GetServerTimeNow())
	remotes:WaitForChild("Rolar"):FireServer()

	-- direção: para onde está andando; parado, rola para frente
	local direcao = hum.MoveDirection
	if direcao.Magnitude < 0.1 then
		direcao = raiz.CFrame.LookVector
	end
	direcao = Vector3.new(direcao.X, 0, direcao.Z).Unit

	local anexo = Instance.new("Attachment")
	anexo.Name = "Rolagem"
	anexo.Parent = raiz
	local impulso = Instance.new("LinearVelocity")
	impulso.Attachment0 = anexo
	impulso.RelativeTo = Enum.ActuatorRelativeTo.World
	impulso.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	impulso.LineDirection = direcao
	impulso.LineVelocity = M.rolagemVelocidade
	impulso.MaxForce = 1e6
	impulso.Parent = raiz

	task.delay(M.rolagemDuracao, function()
		impulso:Destroy()
		anexo:Destroy()
		rolando = false
		player:SetAttribute("Rolando", false)
	end)
end

-- DESLIZAR: correndo + C (fica agachado no fim) ou CTRL (de qualquer jeito, levanta no fim).
-- Vai agachado para a frente e freia até a velocidade de agachado.
function Movimento.deslizar(doCtrl: boolean?): boolean
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	local D = M.deslizar
	if not hum or not raiz or deslizando or rolando or hum.FloorMaterial == Enum.Material.Air or travadoCaido() then
		return false
	end
	if os.clock() - ultimoDeslize < D.espera or not Movimento.gastar(D.custo) then
		return false
	end
	local direcao = hum.MoveDirection * Vector3.new(1, 0, 1)
	if direcao.Magnitude < 0.1 then
		if not doCtrl then
			return false
		end
		direcao = raiz.CFrame.LookVector * Vector3.new(1, 0, 1) -- parado: desliza para a frente
	end
	direcao = direcao.Unit
	ultimoDeslize = os.clock()
	deslizando = true
	player:SetAttribute("Deslizando", true)
	setAgachado(true)
	local anexo = Instance.new("Attachment")
	anexo.Name = "Deslize"
	anexo.Parent = raiz
	local impulso = Instance.new("LinearVelocity")
	impulso.Attachment0 = anexo
	impulso.RelativeTo = Enum.ActuatorRelativeTo.World
	impulso.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	impulso.LineDirection = direcao
	impulso.LineVelocity = D.velocidade
	impulso.MaxForce = 4e5
	impulso.Parent = raiz
	local inicio = os.clock()
	task.spawn(function()
		while os.clock() - inicio < D.duracao and impulso.Parent do
			local t = (os.clock() - inicio) / D.duracao
			impulso.LineVelocity = D.velocidade + (D.final - D.velocidade) * (t * t) -- freia mais no fim
			task.wait()
		end
		impulso:Destroy()
		anexo:Destroy()
		deslizando = false
		player:SetAttribute("Deslizando", false)
		if doCtrl and agachado then
			setAgachado(false) -- Ctrl: levanta e continua andando
		else
			velAtual = M.velocidadeAgachado
		end
	end)
	return true
end

-- 🏃 do celular: liga/desliga correr (sem Shift). Devolve se ficou ligado.
function Movimento.alternarCorrida(): boolean
	correrCelular = not correrCelular
	return correrCelular
end

function Movimento.correndoToque(): boolean
	return correrCelular
end

function Movimento.alternarAgachar()
	if rolando or deslizando or travadoCaido() then
		return
	end
	-- correndo: em vez de agachar parado, desliza
	if not agachado and player:GetAttribute("Correndo") == true and Movimento.deslizar() then
		return
	end
	setAgachado(not agachado)
end

-- pulo com energia e espera; pouso freia e afunda a câmera
local function ligarPulo(personagem: Model)
	local hum = personagem:WaitForChild("Humanoid") :: Humanoid
	-- PULO MAIS RÁPIDO (Config.Movimento.pulo): gravidade extra só no boneco quando está no ar e o impulso do pulo
	-- maior na mesma proporção → a mesma altura, mas sobe e desce mais depressa
	local P = M.pulo
	hum.UseJumpPower = true
	hum.JumpPower = math.sqrt(2 * workspace.Gravity * P.gravidade * P.altura)
	local raiz = personagem:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local forca: VectorForce? = nil
	if raiz and P.gravidade > 1 then
		local anexo = raiz:FindFirstChild("RootAttachment") or Instance.new("Attachment", raiz)
		forca = Instance.new("VectorForce")
		forca.Name = "GravidadeExtra"
		forca.Attachment0 = anexo
		forca.RelativeTo = Enum.ActuatorRelativeTo.World
		forca.ApplyAtCenterOfMass = true
		forca.Enabled = false
		forca.Parent = raiz
	end
	local function noAr(estado): boolean
		return estado == Enum.HumanoidStateType.Jumping or estado == Enum.HumanoidStateType.Freefall
	end
	hum.StateChanged:Connect(function(_, novo)
		if forca and raiz then
			local ligar = noAr(novo) and hum.SeatPart == nil and not personagem:GetAttribute("Caido")
			if ligar then
				forca.Force = Vector3.new(0, -raiz.AssemblyMass * workspace.Gravity * (P.gravidade - 1), 0)
			end
			forca.Enabled = ligar
		end
		if novo == Enum.HumanoidStateType.Jumping then
			ultimoPulo = os.clock()
			energia = math.max(0, energia - M.puloCusto)
			ultimoGasto = os.clock()
		elseif novo == Enum.HumanoidStateType.Freefall then
			noArDesde = noArDesde or os.clock()
		elseif novo == Enum.HumanoidStateType.Landed or novo == Enum.HumanoidStateType.Running then
			if noArDesde then
				local tempoNoAr = os.clock() - noArDesde
				noArDesde = nil
				if tempoNoAr > 0.25 then
					lentoAte = os.clock() + M.aterrissagem.tempo
					quedaCamera = M.balanco.queda * math.clamp(tempoNoAr / 0.6, 0.5, 1.6)
				end
			end
		end
	end)
end

function Movimento.iniciar(gui: ScreenGui)
	local function ehShift(k)
		return k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift
	end
	local function ehCtrl(k)
		return k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.RightControl
	end

	UserInputService.InputBegan:Connect(function(input, processado)
		if processado then
			return
		end
		local k = input.KeyCode
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local sentado = hum ~= nil and hum.SeatPart ~= nil -- dirigindo: Ctrl e C não fazem nada
		if ehShift(k) then
			shiftApertado = true
		elseif sentado then
			return
		elseif ehCtrl(k) then
			Movimento.rolar()
		elseif k == Enum.KeyCode.C then
			Movimento.alternarAgachar()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if ehShift(input.KeyCode) then
			shiftApertado = false
		end
	end)

	-- botões para celular: ficam no ControlesToque.lua (🏃 Movimento.alternarCorrida, 🤸 rolar, 🧎 alternarAgachar)

	local alturaQuadril: number? = nil -- altura normal guardada enquanto está abaixado
	if player.Character then
		task.spawn(ligarPulo, player.Character)
	end
	player.CharacterAdded:Connect(function(personagem)
		task.spawn(ligarPulo, personagem)
		velAtual = 0
		deslizando = false
		energia = energiaMaxima()
		cansado = false
		rolando = false
		agachado = false
		player:SetAttribute("Rolando", false)
		player:SetAttribute("Agachado", false)
		alturaQuadril = nil
	end)

	-- aplica a pose (agachado/rolando) em TODOS os personagens que eu vejo, depois das animações
	-- PreSimulation (e não Stepped): é o momento certo, depois do Animator, para a pose não ser apagada
	RunService.PreSimulation:Connect(function()
		local agora = workspace:GetServerTimeNow()
		for _, p in Players:GetPlayers() do
			if p.Character then
				Poses.aplicar(p.Character, agora)
			end
		end
		-- meu boneco: abaixa o quadril para os pés continuarem no chão
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if hum then
			local queda = Poses.quedaQuadril(personagem, agora)
			if queda > 0 then
				alturaQuadril = alturaQuadril or hum.HipHeight
				hum.HipHeight = alturaQuadril * (1 - queda)
			elseif alturaQuadril then
				hum.HipHeight = alturaQuadril -- levantou: volta à altura normal
				alturaQuadril = nil
			end
		end
	end)

	-- energético do inventário: enche a energia
	remotes:WaitForChild("Energia").OnClientEvent:Connect(function()
		energia = energiaMaxima()
		cansado = false
	end)

	local camera = workspace.CurrentCamera
	RunService.Heartbeat:Connect(function(dt)
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end

		-- CAÍDO: rasteja devagar; FINALIZANDO ou sendo finalizado: parado (Config.Caido)
		if travadoCaido() then
			local caido = personagem:GetAttribute("Caido") == true
			hum.WalkSpeed = if caido and personagem:GetAttribute("SendoFinalizado") ~= true then Config.Caido.velocidade else 0
			if hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) then
				hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			end
			if caido and agachado then
				setAgachado(false)
			end
			velAtual = 0
			player:SetAttribute("Correndo", false)
			return
		end

		local maxima = energiaMaxima()
		local recarga = M.recargaPorSegundo * Niveis.fator(player, "folego")
		local fatorVelocidade = Niveis.fator(player, "velocidade")
		energia = math.min(energia, maxima)

		local quer = shiftApertado or correrCelular
		local andando = hum.MoveDirection.Magnitude > 0.1
		local mirando = player:GetAttribute("Mirando") == true -- botão direito com arma: não corre
		-- para onde está andando em relação ao corpo: frente (+1), lado (0), trás (-1)
		local raiz = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		local local_ = if raiz and andando then raiz.CFrame:VectorToObjectSpace(hum.MoveDirection) else Vector3.zero
		local frente = -local_.Z
		-- usando bandagem/blindagem (Utilitarios): anda devagar e não corre
		local usando = player:GetAttribute("UsandoUtil")
		local infoUso = usando and Config.Utilitarios and Config.Utilitarios[usando]
		local correr = quer and andando and frente > 0.5 and not cansado and energia > 0 and not rolando and not mirando and not deslizando and not infoUso

		if correr and agachado then
			setAgachado(false) -- correr levanta o personagem
		end

		if correr then
			energia -= M.gastoPorSegundo * dt
			ultimoGasto = os.clock()
			if energia <= 0 then
				energia = 0
				cansado = true
			end
		elseif os.clock() - ultimoGasto > M.atrasoRecarga then
			energia = math.min(maxima, energia + recarga * dt)
			if cansado and energia >= M.energiaMinima then
				cansado = false
			end
		end

		local alvo
		if agachado then
			alvo = M.velocidadeAgachado * fatorVelocidade
		elseif correr then
			alvo = M.velocidadeCorrida * fatorVelocidade
		else
			alvo = M.velocidadeNormal * fatorVelocidade
		end
		if mirando then
			alvo *= Config.Mira.velocidade
		end
		-- de lado e para trás anda mais devagar
		if andando and frente < -0.3 then
			alvo *= M.fatorTras
		elseif andando and frente < 0.5 then
			alvo *= M.fatorLado
		end
		if os.clock() < lentoAte then
			alvo *= M.aterrissagem.lenta -- acabou de cair no chão
		end
		if infoUso and infoUso.lento then
			alvo *= infoUso.lento
		end
		-- ACELERAÇÃO: parado, recomeça devagar; andando, sobe até o alvo (e desce na hora se o alvo cair)
		if not andando then
			velAtual = alvo * M.velocidadeInicio
		elseif velAtual < alvo then
			velAtual = math.min(alvo, velAtual + M.aceleracao * dt)
		else
			velAtual = alvo
		end
		hum.WalkSpeed = velAtual

		-- pulo: só com energia e depois da espera
		local podePular = not cansado and energia >= M.puloCusto and os.clock() - ultimoPulo >= M.puloEspera and not deslizando
		if hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) ~= podePular then
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, podePular)
		end

		player:SetAttribute("Correndo", correr)
		player:SetAttribute("Energia", energia)
		player:SetAttribute("EnergiaMax", maxima)
		player:SetAttribute("Cansado", cansado)

		-- efeito de velocidade: a visão abre um pouco ao correr e ao rolar
		local alvoFov = if correr or rolando then M.fovCorrida else M.fovNormal
		local rapidezFov = 8
		if mirando then
			alvoFov = player:GetAttribute("MiraFov") or alvoFov -- zoom da arma ao mirar
			rapidezFov = player:GetAttribute("MiraRapidez") or 16 -- AWP: quickscope (Config.Armas.AWP.quickscope)
		end
		camera.FieldOfView += (alvoFov - camera.FieldOfView) * math.min(1, dt * rapidezFov)
	end)

	-- BALANÇO DA CÂMERA (1ª pessoa): roda logo depois da câmera; refeito a cada quadro (não acumula)
	local fase = 0
	local inclinacao = 0
	local B = M.balanco
	RunService:BindToRenderStep("BalancoCorpo", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		quedaCamera *= math.exp(-dt * 7)
		if not hum or not raiz or hum.Health <= 0 or hum.SeatPart or not Camera.emPrimeiraPessoa() then
			inclinacao = 0
			return
		end
		local vel = raiz.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local noChao = hum.FloorMaterial ~= Enum.Material.Air
		local rapidez = if noChao then vel.Magnitude else 0
		local correndo = player:GetAttribute("Correndo") == true
		local fatorMira = if player:GetAttribute("Mirando") == true then B.mirando else 1
		fase += dt * rapidez * 0.55
		local amp = (if correndo then B.correr else B.andar) * math.clamp(rapidez / 16, 0, 1.4) * fatorMira
		if deslizando or rolando then
			amp = 0
		end
		local lateral = raiz.CFrame:VectorToObjectSpace(vel).X / 16
		inclinacao += (math.clamp(-lateral, -1, 1) * math.rad(B.inclinacao) * fatorMira - inclinacao) * math.min(1, dt * 8)
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame
			* CFrame.new(math.sin(fase) * B.lado * amp / B.andar, math.sin(fase * 2) * amp - quedaCamera, 0)
			* CFrame.Angles(0, 0, inclinacao)
	end)
end

return Movimento
