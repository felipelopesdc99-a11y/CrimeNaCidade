--[[
	SONS DOS VEÍCULOS (05/12/2026, pedido do Felipe: "moto e carro estão sem som... individual para cada carro e moto").
	Cada cliente cuida dos sons de TODOS os veículos perto dele (workspace.Veiculos), tocando no próprio chassi
	(som 3D: fica mais alto perto e vem do lado certo). Números e sons em Config.SonsVeiculos.
	- Motor: liga quando alguém senta no banco do motorista (partida), desliga quando sai. A rotação vem da velocidade
	  com marchas simuladas (sobe numa marcha, cai um pouco na troca, sobe de novo) e o TOM do loop acompanha;
	  acelerando o volume sobe. Ré = primeira marcha.
	- Bicicleta: som de pedalar só andando, mais rápido quanto mais rápido.
	- Derrapagem (carros): pneu cantando quando o carro anda de lado.
	- Buzina: H dirigindo → servidor (Veiculo "buzina") → todos tocam (remote Buzina). Bicicleta = campainha.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local S = Config.SonsVeiculos

local player = Players.LocalPlayer
local SonsVeiculos = {}

local estados = setmetatable({}, { __mode = "k" }) -- [modelo] = { motor, derrapa, rpm, ... }

local function novoSom(pai: Instance, id: string, nome: string, volume: number, loop: boolean): Sound
	local s = Instance.new("Sound")
	s.Name = nome
	s.SoundId = id
	s.Volume = volume
	s.Looped = loop
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = S.distancia
	s.Parent = pai
	return s
end

local function infoDe(modelo: Model)
	local id = modelo:GetAttribute("VeiculoId") or ""
	return S.veiculos[id], Config.Veiculos[id] or {}
end

local function limpar(modelo: Model)
	local e = estados[modelo]
	if e then
		for _, s in { e.motor, e.derrapa } do
			if s then
				s:Destroy()
			end
		end
		estados[modelo] = nil
	end
end

local function preparar(modelo: Model)
	local e = estados[modelo]
	if e then
		return e
	end
	local chassi = modelo:FindFirstChild("Chassi")
	local banco = modelo:FindFirstChild("Banco")
	local som, info = infoDe(modelo)
	if not (chassi and chassi:IsA("BasePart") and banco and som) then
		return nil
	end
	local bike = info.tipo == "bike"
	e = {
		chassi = chassi, banco = banco, som = som, info = info, bike = bike,
		motor = novoSom(chassi, (if bike then som.pedal else som.motor) or "", "SomMotor", 0, true),
		derrapa = if info.tipo == "carro" then novoSom(chassi, S.derrapagem.som, "SomDerrapa", 0, true) else nil,
		rpm = 0, ligado = false, marcha = 0, troca = 0, carga = 0,
	}
	estados[modelo] = e
	modelo.Destroying:Connect(function()
		limpar(modelo)
	end)
	return e
end

local function tocarUmaVez(pai: Instance, id: string?, volume: number, tom: number?, duracao: number?)
	if not id or id == "" then
		return
	end
	local s = novoSom(pai, id, "SomUmaVez", volume, false)
	s.PlaybackSpeed = tom or 1
	s:Play()
	if duracao then
		-- corta sons compridos (as gravações de buzina têm ~5 s): abaixa o volume no fim e para
		task.delay(duracao, function()
			for i = 1, 5 do
				if not s.Parent then
					return
				end
				s.Volume = volume * (1 - i / 5)
				task.wait(0.03)
			end
			s:Stop()
			s:Destroy()
		end)
	end
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(8, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

local function atualizar(modelo: Model, e, dt: number, cam: Camera?)
	local chassi: BasePart = e.chassi
	local longe = cam and (cam.CFrame.Position - chassi.Position).Magnitude > S.distancia
	local ocupado = e.banco.Occupant ~= nil
	local motor: Sound = e.motor
	if longe then
		if motor.IsPlaying then
			motor:Stop()
		end
		if e.derrapa and e.derrapa.IsPlaying then
			e.derrapa:Stop()
		end
		e.ligado = ocupado -- não toca a partida quando chegar perto de um carro já ligado
		return
	end
	local info, som = e.info, e.som
	local v = chassi.AssemblyLinearVelocity
	local olhar = chassi.CFrame.LookVector
	local vf = v:Dot(olhar)
	local vmax = info.velocidade or 60
	local f = math.clamp(math.abs(vf) / vmax, 0, 1)
	local acel = if ocupado then math.abs(e.banco.ThrottleFloat) else 0
	e.carga += (acel - e.carga) * math.min(1, dt * 5)

	-- BICICLETA: pedal só andando
	if e.bike then
		local alvo = if ocupado and math.abs(vf) > 1.5 then som.volume * (0.4 + 0.6 * e.carga) else 0
		motor.Volume += (alvo - motor.Volume) * math.min(1, dt * 6)
		motor.PlaybackSpeed = som.tom[1] + (som.tom[2] - som.tom[1]) * f
		if motor.Volume > 0.01 and not motor.IsPlaying then
			motor:Play()
		elseif motor.Volume <= 0.01 and motor.IsPlaying then
			motor:Stop()
		end
		return
	end

	-- PARTIDA / DESLIGAR
	if ocupado and not e.ligado then
		e.ligado = true
		local partida = som.partida or (if info.tipo == "moto" then S.partidaMoto else S.partidaCarro)
		tocarUmaVez(chassi, partida, som.volume)
		e.rpm = 0.6 -- a partida "acelera" e cai para a marcha lenta
	elseif not ocupado and e.ligado then
		e.ligado = false
	end
	local alvoVolume = 0
	if e.ligado or math.abs(vf) > 3 then
		-- ROTAÇÃO com marchas: dentro de cada marcha vai de baixo até em cima; na troca cai um pouco
		local n = som.marchas or 5
		local g = f * n
		local marcha = math.min(math.floor(g), n - 1)
		local dentro = g - marcha
		if marcha ~= e.marcha then
			if marcha > e.marcha then
				e.troca = S.trocaMarcha
			end
			e.marcha = marcha
		end
		local alvo = if marcha == 0 then dentro * 0.85 else 0.35 + 0.6 * dentro
		if acel > 0 and f < 0.02 then
			alvo = 0.25 -- acelerando parado (arrancando)
		end
		if e.troca > 0 then
			e.troca -= dt
			alvo *= 0.8
		end
		e.rpm += (alvo - e.rpm) * math.min(1, dt * S.suavizar)
		motor.PlaybackSpeed = som.tom[1] + (som.tom[2] - som.tom[1]) * e.rpm
		alvoVolume = som.volume * (S.volumeParado + (1 - S.volumeParado) * math.max(e.carga, f * 0.5))
	end
	motor.Volume += (alvoVolume - motor.Volume) * math.min(1, dt * 4)
	if motor.Volume > 0.01 and not motor.IsPlaying then
		motor:Play()
	elseif motor.Volume <= 0.01 and motor.IsPlaying then
		motor:Stop()
	end

	-- DERRAPAGEM (só carro): andando de lado
	local d = e.derrapa
	if d then
		local lado = math.abs(v:Dot(chassi.CFrame.RightVector))
		local alvo = if lado > S.derrapagem.minimo then S.derrapagem.volume * math.clamp((lado - S.derrapagem.minimo) / 15, 0.3, 1) else 0
		d.Volume += (alvo - d.Volume) * math.min(1, dt * 8)
		if d.Volume > 0.02 and not d.IsPlaying then
			d:Play()
		elseif d.Volume <= 0.02 and d.IsPlaying then
			d:Stop()
		end
	end
end

function SonsVeiculos.buzinar(modelo: Instance)
	if not modelo or not modelo:IsA("Model") then
		return
	end
	local chassi = modelo:FindFirstChild("Chassi")
	local som, info = infoDe(modelo)
	if not chassi then
		return
	end
	local id = if info.tipo == "bike" then S.campainha elseif info.tipo == "moto" then S.buzinaMoto else S.buzinaCarro
	tocarUmaVez(chassi, id, 0.9, som and som.tomBuzina or 1, S.duracaoBuzina)
end

function SonsVeiculos.iniciar()
	RunService.Heartbeat:Connect(function(dt)
		local pasta = workspace:FindFirstChild("Veiculos")
		if not pasta then
			return
		end
		local cam = workspace.CurrentCamera
		for _, modelo in pasta:GetChildren() do
			if modelo:IsA("Model") then
				local e = preparar(modelo)
				if e then
					atualizar(modelo, e, dt, cam)
				end
			end
		end
	end)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("Buzina").OnClientEvent:Connect(SonsVeiculos.buzinar)
	local veiculo = remotes:WaitForChild("Veiculo")
	-- H dirigindo = buzina (fora do veículo o H é a bandagem; sentado os utilitários não funcionam)
	UserInputService.InputBegan:Connect(function(input, processado)
		if processado or input.KeyCode ~= Enum.KeyCode.H then
			return
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local banco = hum and hum.SeatPart
		if banco and banco:IsA("VehicleSeat") and banco.Name == "Banco" then
			veiculo:FireServer("buzina")
		end
	end)
end

return SonsVeiculos
