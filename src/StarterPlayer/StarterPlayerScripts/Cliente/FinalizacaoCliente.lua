--[[
	CAÍDO E FINALIZAÇÃO no cliente (Config.Caido; o servidor é Sistemas/Caido.lua, as poses ReplicatedStorage/Finalizacao.lua).
	- Eu caído: tela vermelha com "VOCÊ ESTÁ CAÍDO", contagem até levantar e a barra da vida de caído; câmera por trás
	  e de cima (o boneco deitado aparece); os botões E de tudo somem; não senta em carro/cadeira.
	- Outros caídos: plaquinha "CAÍDO 23s" em cima deles (o E "Finalizar" aparece de perto).
	- Finalização (eu finalizando ou sendo finalizado): câmera de cinema de lado, girando devagar.
	- Efeito no momento do impacto (para todo mundo): tiro (clarão e som da arma), pisão (pancada e poeira),
	  golpe (som da arma branca acertando).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)

local player = Players.LocalPlayer
local C = Config.Caido

local FinalizacaoCliente = {}

local function agora(): number
	return workspace:GetServerTimeNow()
end

-- som num ponto do mundo
local function somEm(pos: Vector3, id: string, volume: number, tom: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = tom
	s.RollOffMaxDistance = 90
	s.Parent = a
	s:Play()
	Debris:AddItem(a, 3)
end

local function poeira(pos: Vector3)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(150, 140, 125))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.4, 0.8)
	e.Speed = NumberRange.new(3, 7)
	e.SpreadAngle = Vector2.new(80, 20)
	e.EmissionDirection = Enum.NormalId.Top
	e.Enabled = false
	e.Parent = a
	e:Emit(14)
	Debris:AddItem(a, 2)
end

-- IMPACTO da finalização (todo mundo vê/ouve)
local function impacto(personagem: Model, tipo: string)
	local alvo = personagem:GetAttribute("FinalizarAlvo")
	if typeof(alvo) ~= "Vector3" then
		return
	end
	local camera = workspace.CurrentCamera
	if (camera.CFrame.Position - alvo).Magnitude > 250 then
		return
	end
	if tipo == "tiro" then
		local tool = personagem:FindFirstChildOfClass("Tool")
		if tool then
			local ok, VistaArma = pcall(require, script.Parent.VistaArma)
			if ok and VistaArma.tiroDeOutro then
				VistaArma.tiroDeOutro(tool) -- clarão, som da arma e cápsula
			end
		end
	elseif tipo == "pisao" then
		local T = C.tipos.pisao
		somEm(alvo, T.som, T.volume, T.tom)
		poeira(alvo - Vector3.new(0, 0.4, 0))
	elseif tipo == "golpe" then
		local tool = personagem:FindFirstChildOfClass("Tool")
		local info = tool and Config.Armas[tool:GetAttribute("Arma") or ""]
		local lista = Config.GolpesBrancos.acerto[(info and info.acerto) or "contundente"] or Config.GolpesBrancos.acerto.contundente
		local s = lista[math.random(1, #lista)]
		somEm(alvo, s.id, s.volume, s.tom)
	end
end

-- cada personagem: quando começa uma finalização, marca o efeito para a hora do impacto
local function vigiar(personagem: Model)
	personagem:GetAttributeChangedSignal("FinalizandoEm"):Connect(function()
		local inicio = personagem:GetAttribute("FinalizandoEm")
		local tipo = personagem:GetAttribute("Finalizando")
		if not inicio or not tipo then
			return
		end
		-- o golpe só sabe a hora do impacto um pouco depois (FinalizarImpacto vem junto)
		task.defer(function()
			local t = personagem:GetAttribute("FinalizarImpacto") or (C.tipos[tipo] and C.tipos[tipo].impacto) or 0.8
			task.delay(math.max(0, inicio + t - agora()), function()
				if personagem.Parent and personagem:GetAttribute("FinalizandoEm") == inicio then
					impacto(personagem, tipo)
				end
			end)
		end)
	end)
end

local function aoJogador(p: Player)
	if p.Character then
		vigiar(p.Character)
	end
	p.CharacterAdded:Connect(vigiar)
end

function FinalizacaoCliente.iniciar()
	for _, p in Players:GetPlayers() do
		aoJogador(p)
	end
	Players.PlayerAdded:Connect(aoJogador)

	-- TELA DE CAÍDO ------------------------------------------------------------------------------
	local playerGui = player:WaitForChild("PlayerGui")
	local tela = UI.novo("ScreenGui", {
		Name = "Caido", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 15, Enabled = false, Parent = playerGui,
	})
	local vermelho = UI.novo("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 0, 0), BackgroundTransparency = 0.82,
		BorderSizePixel = 0, Parent = tela,
	})
	UI.novo("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.85),
			NumberSequenceKeypoint.new(1, 0) }),
		Rotation = 90, Parent = vermelho,
	})
	local cartao = UI.novo("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(340, 92),
		BackgroundColor3 = Color3.fromRGB(20, 12, 14), BackgroundTransparency = 0.2, Parent = tela,
	})
	UI.cantos(cartao, 12)
	UI.borda(cartao, Color3.fromRGB(230, 60, 60), 0.2, 2)
	local titulo = UI.novo("TextLabel", {
		Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = Color3.fromRGB(255, 80, 80), Text = "VOCÊ ESTÁ CAÍDO",
		Parent = cartao,
	})
	local sub = UI.novo("TextLabel", {
		Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 40), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(235, 235, 235), Text = "",
		Parent = cartao,
	})
	local fundoBarra = UI.novo("Frame", {
		Size = UDim2.new(1, -40, 0, 8), Position = UDim2.fromOffset(20, 70), BackgroundColor3 = Color3.fromRGB(60, 30, 30),
		BorderSizePixel = 0, Parent = cartao,
	})
	UI.cantos(fundoBarra, 4)
	local barra = UI.novo("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(230, 60, 60), BorderSizePixel = 0, Parent = fundoBarra,
	})
	UI.cantos(barra, 4)

	-- plaquinhas "CAÍDO" em cima dos outros
	local placas: { [Model]: BillboardGui } = {}
	local function placa(personagem: Model): BillboardGui?
		local b = placas[personagem]
		if b and b.Parent then
			return b
		end
		local cabeca = personagem:FindFirstChild("Head")
		if not cabeca then
			return nil
		end
		b = UI.novo("BillboardGui", {
			Name = "PlacaCaido", Size = UDim2.fromOffset(110, 26), StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0),
			AlwaysOnTop = true, MaxDistance = 90, LightInfluence = 0, Adornee = cabeca, Parent = tela.Parent,
		})
		local f = UI.novo("TextLabel", {
			Name = "Texto", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(30, 10, 12),
			BackgroundTransparency = 0.25, Font = Enum.Font.GothamBlack, TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 90, 90), Text = "CAÍDO", Parent = b,
		})
		UI.cantos(f, 8)
		placas[personagem] = b
		return b
	end

	-- CÂMERA: por trás/de cima quando caído; de cinema na finalização
	local camCF: CFrame? = nil
	local giro = 0
	local modoCamera: string? = nil
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function semParede(foco: Vector3, desejada: Vector3, personagem: Model): Vector3
		params.FilterDescendantsInstances = { personagem, workspace.CurrentCamera }
		local bateu = workspace:Raycast(foco, desejada - foco, params)
		return if bateu then bateu.Position + (foco - desejada).Unit * 0.6 else desejada
	end
	Camera.forcar(function(dt: number): CFrame?
		local personagem = player.Character
		local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not personagem or not raiz then
			camCF = nil
			return nil
		end
		local finalizando = personagem:GetAttribute("Finalizando") ~= nil
		local sendo = personagem:GetAttribute("SendoFinalizado") == true
		local caido = personagem:GetAttribute("Caido") == true
		local alvoCF
		local modo = if finalizando or sendo then "cinema" elseif caido then "caido" else nil
		if modo ~= modoCamera then
			modoCamera = modo
			giro = 0 -- cada finalização começa vista de lado
			camCF = nil
		end
		if finalizando or sendo then
			-- cinema: de lado, girando devagar
			local foco
			local alvo = personagem:GetAttribute("FinalizarAlvo")
			if finalizando and typeof(alvo) == "Vector3" then
				foco = (raiz.Position + alvo) / 2
			else
				local cabeca = personagem:FindFirstChild("Head") :: BasePart?
				foco = (if cabeca then cabeca.Position else raiz.Position) + Vector3.new(0, 1, 0)
			end
			giro += dt * 0.3
			local K = C.camera
			local lado = raiz.CFrame.RightVector
			local tras = -raiz.CFrame.LookVector
			local dir = (lado * math.cos(giro) + tras * math.sin(giro) * 0.6).Unit
			local desejada = foco + dir * K.distancia + Vector3.new(0, K.altura, 0)
			alvoCF = CFrame.lookAt(semParede(foco, desejada, personagem), foco)
		elseif caido then
			giro = 0
			local K = C.cameraCaido
			local foco = raiz.Position + Vector3.new(0, 1, 0)
			local tras = -raiz.CFrame.LookVector
			local desejada = foco + tras * K.distancia + Vector3.new(0, K.altura, 0)
			alvoCF = CFrame.lookAt(semParede(foco, desejada, personagem), foco + raiz.CFrame.LookVector * 3)
		else
			camCF = nil
			return nil
		end
		camCF = if camCF then camCF:Lerp(alvoCF, math.min(1, dt * 6)) else alvoCF
		return camCF
	end)

	local promptsDesligados = false
	local sentarDesligado = false
	RunService.RenderStepped:Connect(function()
		local t = agora()
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local vivo = hum ~= nil and hum.Health > 0
		local caido = vivo and personagem:GetAttribute("Caido") == true
		local sendo = caido and personagem:GetAttribute("SendoFinalizado") == true
		local finalizando = vivo and personagem:GetAttribute("Finalizando") ~= nil

		-- tela
		tela.Enabled = caido
		if caido then
			local resta = math.max(0, math.ceil((personagem:GetAttribute("CaidoAte") or t) - t))
			if sendo then
				titulo.Text = "FINALIZADO..."
				sub.Text = "Não deu para escapar"
			else
				titulo.Text = "VOCÊ ESTÁ CAÍDO"
				sub.Text = ("Levanta em %d s · rasteje para longe!"):format(resta)
			end
			local v = personagem:GetAttribute("CaidoVida") or 0
			local vm = math.max(1, personagem:GetAttribute("CaidoVidaMax") or 1)
			barra.Size = UDim2.fromScale(math.clamp(v / vm, 0, 1), 1)
			vermelho.BackgroundTransparency = 0.8 + 0.06 * math.sin(os.clock() * 4)
		end

		-- botões E somem enquanto estou caído (o meu "Finalizar" também)
		if caido ~= promptsDesligados then
			promptsDesligados = caido
			ProximityPromptService.Enabled = not caido
		end
		-- caído não senta (carro, moto, cadeira)
		if hum and caido ~= sentarDesligado then
			sentarDesligado = caido
			hum:SetStateEnabled(Enum.HumanoidStateType.Seated, not caido)
		end
		-- caído rasteja para onde anda; finalizando, fica virado para o alvo
		if hum and vivo then
			if finalizando or sendo then
				hum.AutoRotate = false
			elseif caido then
				hum.AutoRotate = true
			end
		end

		-- plaquinhas dos outros caídos
		for _, p in Players:GetPlayers() do
			local c = p.Character
			if c and p ~= player then
				local h = c:FindFirstChildOfClass("Humanoid")
				if c:GetAttribute("Caido") == true and h and h.Health > 0 then
					local b = placa(c)
					local texto = b and b:FindFirstChild("Texto") :: TextLabel?
					if texto then
						local resta = math.max(0, math.ceil((c:GetAttribute("CaidoAte") or t) - t))
						texto.Text = if c:GetAttribute("SendoFinalizado") then "FINALIZANDO" else ("CAÍDO %ds"):format(resta)
					end
				elseif placas[c] then
					placas[c]:Destroy()
					placas[c] = nil
				end
			end
		end
		for c, b in placas do
			if not c.Parent then
				b:Destroy()
				placas[c] = nil
			end
		end
	end)

	player.CharacterAdded:Connect(function()
		sentarDesligado = false
		if promptsDesligados then
			promptsDesligados = false
			ProximityPromptService.Enabled = true
		end
	end)
end

return FinalizacaoCliente
