--[[
	CÂMERA ESTILO FPS
	- 1ª pessoa (padrão): o mouse gira o boneco e a mira fica no centro da tela.
	- 3ª pessoa "por cima do ombro": também guiada pelo mouse, mira no centro.
	- Troca: tecla V, ou o botão "📷" embaixo do minimapa (no celular, toque nele).
	- RODINHA do mouse = zoom: em 1ª pessoa, rodar para trás sai para a 3ª pessoa bem perto do ombro;
	  continua afastando até DIST_MAX, e qualquer meio-termo fica. Rodar para frente aproxima e, no
	  mínimo, volta para a 1ª pessoa. O V lembra a última distância da 3ª pessoa.
	- Com uma janela aberta (loja), o mouse fica livre para clicar.
	- 3ª pessoa com MOUSE SOLTO (04/12/2026, como nos jogos de cidade do Roblox): o mouse só trava mirando
	  (botão direito com arma). Sem arma, segurar o botão direito gira a câmera; as setas também giram.
	  Com arma na mão e mouse solto, o boneco vira para o cursor e o tiro vai onde o cursor aponta
	  (ArmasCliente.pontoDaMira) — o cursor vira uma mira.
	- DIRIGINDO: câmera atrás do veículo (o mouse olha em volta). V ou a rodinha trocam para a 1ª pessoa dirigindo
	  (Config.DirigirPrimeiraPessoa). Na moto/bicicleta com arma de fogo na mão (Config.TiroVeiculo) a mira aparece,
	  a câmera fica atrás do ombro e o botão direito aproxima: dá para mirar e atirar pilotando.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local Camera = {}

-- ajustes da 3ª pessoa
local OMBRO_LADO = 2.2 -- câmera à direita do personagem
local OMBRO_ALTURA = 2.0 -- acima do quadril
local DISTANCIA = 9 -- atrás do personagem (distância inicial da 3ª pessoa)
local DIST_MIN = 3.5 -- a mais perto (meio-termo entre 1ª e 3ª pessoa)
local DIST_MAX = 18 -- a mais longe
local PASSO_ZOOM = 1.5 -- studs por "clique" da rodinha
local SENSIBILIDADE_MOUSE = 0.0035 -- radianos por pixel
local SENSIBILIDADE_TOQUE = 0.006
local PITCH_MAX = math.rad(70)
local GIRO_SETAS = 2.4 -- radianos por segundo com as setas (3ª pessoa, mouse solto)
local CURSOR_ARMA = "rbxasset://textures/GunCursor.png"

local primeiraPessoa = true
local primeiraDirigindo = false -- 1ª pessoa dentro do veículo (separada da de andar: entrar no carro não muda nada)
local aproxVeiculo = 0 -- 0 a 1: mirando pilotando, a câmera chega perto do ombro
local yaw, pitch = 0, 0
-- dirigindo: câmera atrás do veículo; o mouse olha em volta e ela volta sozinha para trás do carro
local dirigindoAntes = false
-- CÂMERA FORÇADA (caído e finalização: Cliente/FinalizacaoCliente). A função devolve o CFrame da câmera ou nil.
local cameraForcada: ((number) -> CFrame?)? = nil
local forcadaAntes = false
local orbitaYaw, orbitaPitch = 0, 0
local ultimoMouseVeiculo = 0
local camVeiculo: CFrame? = nil
local deltaToque = Vector2.zero
local alturaExtra = 0 -- suaviza a descida da câmera ao agachar/rolar
local distanciaAlvo = DISTANCIA -- muda com a rodinha
local distanciaAtual = DISTANCIA -- segue a alvo suavemente
local travadoTerceira = false -- 3ª pessoa: mouse travado agora (mirando ou girando com o botão direito)
local aproximar = 0 -- 0 a 1: mirando (botão direito) em 3ª pessoa a câmera chega mais perto do ombro
local extraLado = 0 -- 3ª pessoa com arma na mão: a câmera vai mais para a direita (Config.Mira.camera3p)
local BRACOS = {
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	UpperTorso = true, LowerTorso = true, -- o tronco tapava a arma: com arma na mão em 1ª pessoa só as pernas aparecem
}

-- partes do corpo escondidas em 1ª pessoa (além da cabeça)
local SEM_CORPO_1P = { UpperTorso = true, LowerTorso = true, LeftUpperArm = true, RightUpperArm = true }

local function janelaAberta(): boolean
	return player:GetAttribute("UIAberta") == true
end

local function componentes()
	local personagem = player.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	return personagem, raiz, hum
end

local function aplicarModo()
	local camera = workspace.CurrentCamera
	local _, _, hum = componentes()
	if primeiraPessoa then
		camera.CameraType = Enum.CameraType.Custom
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		if hum then
			camera.CameraSubject = hum
			hum.AutoRotate = true
		end
	else
		-- começa olhando para onde a câmera já estava olhando
		local olhar = camera.CFrame.LookVector
		yaw = math.atan2(-olhar.X, -olhar.Z)
		pitch = math.clamp(math.asin(olhar.Y), -PITCH_MAX, PITCH_MAX)
		player.CameraMode = Enum.CameraMode.Classic
		camera.CameraType = Enum.CameraType.Scriptable
		if hum then
			hum.AutoRotate = false
		end
	end
end

-- Gira a mira um pouco (usado pelo recuo das armas). Aplica só a diferença, uma vez.
function Camera.girar(dPitch: number, dYaw: number)
	if dPitch == 0 and dYaw == 0 then
		return
	end
	if primeiraPessoa then
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(dPitch, dYaw, 0)
	else
		pitch = math.clamp(pitch + dPitch, -PITCH_MAX, PITCH_MAX)
		yaw += dYaw
	end
end

-- Dedo arrastando num botão de toque (ex.: segurando o ATIRAR, ControlesToque.lua): gira a câmera igual a arrastar
-- na tela. Na 3ª pessoa/dirigindo entra no mesmo deltaToque; na 1ª pessoa gira a câmera do Roblox direto.
function Camera.girarToque(delta: Vector2, sensibilidade: number)
	local s = sensibilidade * UserInputService.MouseDeltaSensitivity
	if primeiraPessoa and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
		Camera.girar(-delta.Y * s, -delta.X * s)
	else
		deltaToque += delta * (s / SENSIBILIDADE_TOQUE)
	end
end

-- A cruz da mira abre (px a mais do centro) quando o tiro espalha mais. Chamado a cada quadro pelo ArmasCliente.
local tracosMira = {}
local abertura = 0
function Camera.abrirMira(px: number)
	abertura += (math.clamp(px, 0, 120) - abertura) * 0.35
	local d = 7 + abertura
	for _, t in tracosMira do
		t[1].Position = UDim2.new(0.5, t[2].X * d, 0.5, t[2].Y * d)
	end
end

function Camera.emPrimeiraPessoa(): boolean
	return primeiraPessoa and not forcadaAntes
end

-- liga/desliga a câmera forçada (f(dt) devolve o CFrame; nil = câmera normal)
function Camera.forcar(f: ((number) -> CFrame?)?)
	cameraForcada = f
end

local function bancoDoVeiculo(): VehicleSeat?
	local _, _, hum = componentes()
	local banco = hum and hum.SeatPart
	return if banco and banco:IsA("VehicleSeat") then banco else nil
end

-- dirigindo com arma de fogo num veículo que deixa atirar (moto, bicicleta): Config.TiroVeiculo
function Camera.armadoNoVeiculo(): boolean
	local banco = bancoDoVeiculo()
	local tipos = Config.TiroVeiculo and Config.TiroVeiculo.tipos
	if not banco or not tipos or not tipos[banco:GetAttribute("Pose") or ""] then
		return false
	end
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	local info = tool and Config.Armas[tool:GetAttribute("Arma") or ""]
	return info ~= nil and info.tipo ~= "branca"
end

-- CÂMERA DE CAPÔ (1ª pessoa no CARRO, 07/12/2026: "visão em primeira pessoa no carro dourado está toda ruim").
-- Os carros da Creator Store são só a casca de fora (sem painel/assoalho): nos olhos do motorista dava para ver
-- através deles (rodas, neon, pedaços pretos). Agora a câmera fica no meio do carro, `capoFrente` studs à frente
-- da cabeça e `capoAltura` acima da lataria ali (medida uma vez por carro com raios para baixo), e o boneco some.
local capoCache = setmetatable({}, { __mode = "k" }) -- [modelo] = Vector3 no espaço do banco (false = não deu)

local function posicaoCapo(assento: BasePart, cabeca: BasePart): Vector3?
	local modelo = assento.Parent
	if not modelo then
		return nil
	end
	local salvo = capoCache[modelo]
	if salvo ~= nil then
		return salvo or nil
	end
	local DP = Config.DirigirPrimeiraPessoa
	local partes, antes = {}, {}
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 and d ~= assento and d.Name ~= "Neon" then
			table.insert(partes, d)
			antes[d] = d.CanQuery
			d.CanQuery = true -- só aqui (no cliente) e só durante a medida: as peças do carro não entram em raios
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = partes
	local base = assento.CFrame
	local cf = modelo:GetBoundingBox()
	local meio = base:PointToObjectSpace(cf.Position).X
	local olhos = base:PointToObjectSpace(cabeca.Position)
	local z = olhos.Z - DP.capoFrente -- a frente do banco é −Z
	local topo
	for _, x in { meio - 1, meio, meio + 1 } do
		local de = base:PointToWorldSpace(Vector3.new(x, 14, z))
		local h = workspace:Raycast(de, base:VectorToWorldSpace(Vector3.new(0, -28, 0)), params)
		if h then
			topo = math.max(topo or -math.huge, base:PointToObjectSpace(h.Position).Y)
		end
	end
	for d, v in antes do
		d.CanQuery = v
	end
	local y = math.max(olhos.Y + DP.altura, (topo or -math.huge) + DP.capoAltura)
	local pos = if topo then Vector3.new(meio, y, z) else nil
	capoCache[modelo] = pos or false
	return pos
end

local function capoAtivo(assento: BasePart?): boolean
	return primeiraDirigindo and assento ~= nil and assento:GetAttribute("Pose") == "carro"
end

function Camera.primeiraDirigindo(): boolean
	return primeiraDirigindo and bancoDoVeiculo() ~= nil
end

function Camera.alternar()
	if not player.Character or forcadaAntes then
		return -- (caído/finalizando: câmera forçada)
	end
	if bancoDoVeiculo() then
		-- dentro do veículo o V troca só a câmera de direção (a de andar volta igual ao sair)
		primeiraDirigindo = not primeiraDirigindo
		if Camera.aoAlternar then
			Camera.aoAlternar()
		end
		return
	end
	primeiraPessoa = not primeiraPessoa
	if not primeiraPessoa then
		distanciaAtual = distanciaAlvo -- volta direto para a última distância usada
	end
	aplicarModo()
	if Camera.aoAlternar then
		Camera.aoAlternar()
	end
end

function Camera.iniciar(gui: ScreenGui)
	local camera = workspace.CurrentCamera

	-- MIRA no centro EXATO da câmera (tela própria que ignora a barra do topo do Roblox)
	local telaMira = Instance.new("ScreenGui")
	telaMira.Name = "Mira"
	telaMira.IgnoreGuiInset = true
	telaMira.ResetOnSpawn = false
	telaMira.DisplayOrder = 5
	telaMira.Parent = gui.Parent
	local mira = UI.novo("Frame", {
		Name = "Mira", Size = UDim2.fromOffset(20, 20), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, Parent = telaMira,
	})
	local function traco(tam: UDim2, pos: UDim2): Frame
		return UI.novo("Frame", {
			Size = tam, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = mira,
		})
	end
	-- os 4 tracinhos se afastam do centro quando o tiro espalha mais (Camera.abrirMira)
	tracosMira = {
		{ traco(UDim2.fromOffset(2, 6), UDim2.new(0.5, 0, 0, 3)), Vector2.new(0, -1) },
		{ traco(UDim2.fromOffset(2, 6), UDim2.new(0.5, 0, 1, -3)), Vector2.new(0, 1) },
		{ traco(UDim2.fromOffset(6, 2), UDim2.new(0, 3, 0.5, 0)), Vector2.new(-1, 0) },
		{ traco(UDim2.fromOffset(6, 2), UDim2.new(1, -3, 0.5, 0)), Vector2.new(1, 0) },
	}
	traco(UDim2.fromOffset(2, 2), UDim2.fromScale(0.5, 0.5))

	-- BOTÃO / INDICADOR da câmera (canto superior direito, embaixo do minimapa e longe da ponta do celular)
	local celular = UI.compacto()
	local tamMinimapa, margemMinimapa = UI.minimapa()
	local indicador = UI.botao({
		Name = "TrocarCamera", Size = UDim2.fromOffset(tamMinimapa + 8, 32),
		Position = UDim2.new(1, -(tamMinimapa + 8) - margemMinimapa, 0, 12 + tamMinimapa + 32 + 8),
		BackgroundColor3 = Color3.fromRGB(40, 40, 50), Visible = false, Parent = gui,
	})
	if celular then
		-- no celular: botão pequeno ao lado do canto de baixo do minimapa (embaixo dele ficam os botões de toque)
		indicador.Size = UDim2.fromOffset(74, 46)
		indicador.Position = UDim2.new(1, -(tamMinimapa + 8) - margemMinimapa - 8 - 74, 0, 12 + tamMinimapa + 32 - 46)
	end
	local function atualizarIndicador()
		local primeira = if bancoDoVeiculo() then primeiraDirigindo else primeiraPessoa
		local modo = if primeira then "1ª pessoa" else "3ª pessoa"
		indicador.Text = if celular then (if primeira then "📷 1ª" else "📷 3ª") else ("📷 %s  [V]/rodinha"):format(modo)
	end
	atualizarIndicador()
	Camera.aoAlternar = atualizarIndicador
	indicador.MouseButton1Click:Connect(Camera.alternar)

	player.CharacterAdded:Connect(function(personagem)
		local hum = personagem:WaitForChild("Humanoid") :: Humanoid
		indicador.Visible = true
		aplicarModo()
		hum:GetPropertyChangedSignal("SeatPart"):Connect(atualizarIndicador)
	end)

	UserInputService.InputBegan:Connect(function(input, processado)
		if not processado and input.KeyCode == Enum.KeyCode.V then
			Camera.alternar()
		end
	end)

	-- ZOOM pela rodinha (1ª pessoa <-> 3ª pessoa, com meio-termo)
	local function zoom(cliques: number)
		local _, _, hum = componentes()
		if not hum or hum.Health <= 0 or janelaAberta() then
			return
		end
		if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
			-- dirigindo: para trás sai da 1ª pessoa, para frente entra
			if (cliques < 0 and primeiraDirigindo) or (cliques > 0 and not primeiraDirigindo) then
				Camera.alternar()
			end
			return
		end
		if primeiraPessoa then
			if cliques < 0 then -- rodou para trás: sai da 1ª pessoa bem perto do ombro
				distanciaAlvo = DIST_MIN
				Camera.alternar()
			end
			return
		end
		if cliques > 0 and distanciaAlvo <= DIST_MIN + 0.01 then
			Camera.alternar() -- já estava no mínimo: entra na 1ª pessoa
			return
		end
		distanciaAlvo = math.clamp(distanciaAlvo - cliques * PASSO_ZOOM, DIST_MIN, DIST_MAX)
	end
	Camera.zoom = zoom

	-- arrastar o dedo na tela gira a câmera em 3ª pessoa (celular)
	UserInputService.InputChanged:Connect(function(input, processado)
		if processado then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			deltaToque += Vector2.new(input.Delta.X, input.Delta.Y)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom(input.Position.Z)
		end
	end)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	-- roda depois da câmera do Roblox (o recuo das armas roda logo depois desta)
	RunService:BindToRenderStep("CameraFPS", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local personagem, raiz, hum = componentes()
		local jogando = raiz ~= nil and hum ~= nil and hum.Health > 0

		-- CÂMERA FORÇADA (caído / finalização): por cima de tudo, mostra o corpo inteiro, mouse solto
		local forcada = if jogando and cameraForcada then cameraForcada(dt) else nil
		if forcada then
			if not forcadaAntes then
				forcadaAntes = true
				player.CameraMode = Enum.CameraMode.Classic
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = forcada
			-- o "foco" longe da câmera: senão o Roblox acha que é 1ª pessoa e esconde o corpo e a arma
			camera.Focus = forcada * CFrame.new(0, 0, -8)
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
			UserInputService.MouseIcon = ""
			mira.Visible = false
			for _, d in personagem:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 0
				end
			end
			return
		elseif forcadaAntes then
			forcadaAntes = false
			if jogando then
				aplicarModo() -- volta ao modo de câmera de antes (1ª ou 3ª pessoa)
			end
		end

		-- mirando, o mouse gira menos (proporcional ao zoom). MouseDeltaSensitivity vale para a câmera do Roblox
		-- (1ª pessoa) e para o GetMouseDelta da 3ª pessoa
		local sens = 1
		if jogando and player:GetAttribute("Mirando") == true then
			local M = Config.Mira
			local razao = math.tan(math.rad(camera.FieldOfView / 2)) / math.tan(math.rad(Config.Movimento.fovNormal / 2))
			sens = math.clamp(razao * (M.sensibilidadeMirando or 1), M.sensibilidadeMinima or 0.1, 1)
		end
		if math.abs(UserInputService.MouseDeltaSensitivity - sens) > 0.001 then
			UserInputService.MouseDeltaSensitivity = sens
		end

		-- câmera desce ao agachar e ao rolar
		local abaixar = player:GetAttribute("Agachado") == true or player:GetAttribute("Rolando") == true
		local alvoAltura = if abaixar then Config.Movimento.alturaCameraAgachado else 0
		alturaExtra += (alvoAltura - alturaExtra) * math.min(1, dt * 12)

		local assento = hum and hum.SeatPart
		local dirigindo = jogando and assento ~= nil and assento:IsA("VehicleSeat")
		local armadoVeiculo = dirigindo and Camera.armadoNoVeiculo()

		if dirigindo then
			-- CÂMERA DE DIREÇÃO (não gira o boneco: ele está preso no banco)
			hum.CameraOffset = Vector3.zero
			if not dirigindoAntes then
				dirigindoAntes = true
				player.CameraMode = Enum.CameraMode.Classic
				orbitaYaw, orbitaPitch = 0, 0
				camVeiculo = nil
				aproxVeiculo = 0
			end
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Scriptable
			end
			local TV = Config.TiroVeiculo
			local DP = Config.DirigirPrimeiraPessoa
			local olhos = primeiraDirigindo
			local pitchMin = if armadoVeiculo then math.rad(TV.pitchMin) elseif olhos then math.rad(-60) else math.rad(-35)
			local pitchMax = if armadoVeiculo then math.rad(TV.pitchMax) elseif olhos then math.rad(50) else math.rad(40)
			if janelaAberta() then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				deltaToque = Vector2.zero
			else
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
				local d = UserInputService:GetMouseDelta() * SENSIBILIDADE_MOUSE + deltaToque * SENSIBILIDADE_TOQUE
				deltaToque = Vector2.zero
				if d.Magnitude > 0.0005 then
					ultimoMouseVeiculo = os.clock()
				end
				orbitaYaw -= d.X
				orbitaPitch = math.clamp(orbitaPitch - d.Y, pitchMin, pitchMax)
				if olhos then
					local m = math.rad(if capoAtivo(assento) then DP.olharMaxCarro else DP.olharMax)
					orbitaYaw = math.clamp(orbitaYaw, -m, m)
				end
			end
			-- sem mexer o mouse por um tempo, a câmera volta para trás do veículo (com arma na mão não: atrapalharia a mira)
			if not armadoVeiculo and os.clock() - ultimoMouseVeiculo > (if olhos then DP.voltar else 1.5) then
				orbitaYaw += (0 - orbitaYaw) * math.min(1, dt * 3)
				orbitaPitch += (0 - orbitaPitch) * math.min(1, dt * 3)
			end
			local olhar = assento.CFrame.LookVector
			local yawCarro = math.atan2(-olhar.X, -olhar.Z)
			local cabeca = personagem:FindFirstChild("Head") :: BasePart?
			aproxVeiculo += ((if armadoVeiculo and player:GetAttribute("Mirando") == true then 1 else 0) - aproxVeiculo)
				* math.min(1, dt * 12)
			if olhos and cabeca then
				-- 1ª PESSOA: nos olhos do motorista (a cabeça fica escondida só para ele, mais abaixo)
				local giro = CFrame.Angles(0, yawCarro + orbitaYaw, 0) * CFrame.Angles(orbitaPitch, 0, 0)
				local capo = if capoAtivo(assento) then posicaoCapo(assento, cabeca) else nil
				local pos = if capo then assento.CFrame:PointToWorldSpace(capo)
					else cabeca.Position + Vector3.new(0, DP.altura, 0) + olhar * DP.frente
				camera.CFrame = CFrame.new(pos) * giro
				camVeiculo = nil
			elseif armadoVeiculo then
				-- 3ª PESSOA COM ARMA: por cima do ombro direito, mira no centro da tela (sem atraso: a mira tem de responder)
				local giro = CFrame.Angles(0, yawCarro + orbitaYaw, 0) * CFrame.Angles(orbitaPitch, 0, 0)
				local foco = (if cabeca then cabeca.Position else assento.Position + Vector3.new(0, 3, 0)) + Vector3.new(0, TV.altura, 0)
				local dist = TV.distancia + (TV.distanciaMirando - TV.distancia) * aproxVeiculo
				local lado = TV.lado + (TV.ladoMirando - TV.lado) * aproxVeiculo
				local desejada = foco + giro:VectorToWorldSpace(Vector3.new(lado, 0, dist))
				params.FilterDescendantsInstances = { personagem, camera, assento.Parent }
				local bateu = workspace:Raycast(foco, desejada - foco, params)
				local pos = if bateu then bateu.Position + (foco - desejada).Unit * 0.5 else desejada
				camera.CFrame = CFrame.new(pos) * giro
				camVeiculo = camera.CFrame
			else
				local giro = CFrame.Angles(0, yawCarro + orbitaYaw, 0) * CFrame.Angles(math.rad(-12) + orbitaPitch, 0, 0)
				local distancia = assento:GetAttribute("DistanciaCamera") or 16
				local foco = assento.Position + Vector3.new(0, 3.5, 0)
				local desejada = foco + giro:VectorToWorldSpace(Vector3.new(0, 0, distancia))
				params.FilterDescendantsInstances = { personagem, camera, assento.Parent }
				local bateu = workspace:Raycast(foco, desejada - foco, params)
				local pos = if bateu then bateu.Position + (foco - desejada).Unit * 0.5 else desejada
				local alvoCF = CFrame.lookAt(pos, foco + giro.LookVector * 10)
				camVeiculo = if camVeiculo then camVeiculo:Lerp(alvoCF, math.min(1, dt * 10)) else alvoCF
				camera.CFrame = camVeiculo
			end
		elseif dirigindoAntes and jogando then
			-- saiu do veículo: volta ao modo de câmera de antes
			dirigindoAntes = false
			aplicarModo()
		elseif jogando and primeiraPessoa then
			hum.CameraOffset = Vector3.new(0, alturaExtra, 0)
			-- menu aberto (loja, celular, concessionária...): solta o mouse também em 1ª pessoa.
			-- O Roblox trava o mouse no centro (LockFirstPerson) a cada quadro; isto roda depois e solta.
			if janelaAberta() then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		elseif jogando then
			hum.CameraOffset = Vector3.zero
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Scriptable
			end

			-- mouse solto; trava só mirando (centro) ou segurando o botão direito sem arma (gira a câmera)
			local mirandoAgora = player:GetAttribute("Mirando") == true
			local girandoMouse = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
			travadoTerceira = not janelaAberta() and (mirandoAgora or girandoMouse)
			if janelaAberta() then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				deltaToque = Vector2.zero
			else
				UserInputService.MouseBehavior = if mirandoAgora then Enum.MouseBehavior.LockCenter
					elseif girandoMouse then Enum.MouseBehavior.LockCurrentPosition
					else Enum.MouseBehavior.Default
				local d = deltaToque * SENSIBILIDADE_TOQUE
				if travadoTerceira then
					d += UserInputService:GetMouseDelta() * SENSIBILIDADE_MOUSE
				end
				deltaToque = Vector2.zero
				local setas = (if UserInputService:IsKeyDown(Enum.KeyCode.Left) then 1 else 0)
					- (if UserInputService:IsKeyDown(Enum.KeyCode.Right) then 1 else 0)
				yaw -= d.X - setas * GIRO_SETAS * dt
				pitch = math.clamp(pitch - d.Y, -PITCH_MAX, PITCH_MAX)
			end

			-- posição por cima do ombro, sem atravessar paredes (mirando: mais perto)
			aproximar += ((if player:GetAttribute("Mirando") == true then 1 else 0) - aproximar) * math.min(1, dt * 12)
			local giro = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			local foco = raiz.Position + Vector3.new(0, OMBRO_ALTURA + alturaExtra, 0)
			-- com arma na mão a câmera vai mais para a direita (por cima do ombro): de costas o corpo não esconde a arma;
			-- e não passa de `distanciaMax` (longe demais o boneco e a arma ficam pequenos). Sem arma vale a rodinha inteira.
			local C3 = Config.Mira.camera3p
			local comArma = C3 ~= nil and personagem:FindFirstChildOfClass("Tool") ~= nil
			if comArma and C3.distanciaMax and distanciaAlvo > C3.distanciaMax then
				distanciaAlvo = C3.distanciaMax -- (assim a rodinha não fica "sem fazer nada" acima do limite)
			end
			local distAlvo = distanciaAlvo
			distanciaAtual += (distAlvo - distanciaAtual) * math.min(1, dt * 14)
			local alvoExtra = if comArma then C3.ladoArma + C3.ladoPorDistancia * distanciaAtual else 0
			extraLado += (alvoExtra - extraLado) * math.min(1, dt * 8)
			local lado = OMBRO_LADO + extraLado * (1 - 0.75 * aproximar) - 0.4 * aproximar -- mirando: perto, quase sem o extra
			local distancia = math.max(distanciaAtual - 4.5 * aproximar, distanciaAtual * 0.55)
			local desejada = foco + giro:VectorToWorldSpace(Vector3.new(lado, 0, distancia))
			params.FilterDescendantsInstances = { personagem, camera }
			local bateu = workspace:Raycast(foco, desejada - foco, params)
			local pos = if bateu then bateu.Position + (foco - desejada).Unit * 0.5 else desejada
			camera.CFrame = CFrame.new(pos) * giro

			-- travado: o boneco vira junto com a câmera (só no eixo horizontal).
			-- mouse solto: com arma vira para o cursor; sem arma anda livre (vira para onde anda)
			local toolMao = personagem:FindFirstChildOfClass("Tool")
			if travadoTerceira then
				hum.AutoRotate = false
				raiz.CFrame = CFrame.new(raiz.Position) * CFrame.Angles(0, yaw, 0)
			elseif toolMao and not janelaAberta() then
				hum.AutoRotate = false
				local m = UserInputService:GetMouseLocation()
				local raio = camera:ViewportPointToRay(m.X, m.Y)
				local bateuCursor = workspace:Raycast(raio.Origin, raio.Direction * 600, params)
				local ponto = if bateuCursor then bateuCursor.Position else raio.Origin + raio.Direction * 600
				local plano = Vector3.new(ponto.X - raiz.Position.X, 0, ponto.Z - raiz.Position.Z)
				if plano.Magnitude > 0.5 then
					local alvoCF = CFrame.lookAt(raiz.Position, raiz.Position + plano)
					raiz.CFrame = raiz.CFrame:Lerp(alvoCF, math.min(1, dt * 18))
				end
			else
				hum.AutoRotate = true
			end
		elseif camera.CameraType == Enum.CameraType.Scriptable and personagem then
			-- morreu em 3ª pessoa: devolve a câmera normal
			camera.CameraType = Enum.CameraType.Custom
		end

		-- CORPO VISÍVEL: o Roblox esconde o personagem inteiro em 1ª pessoa.
		-- Aqui mostramos braços, tronco e pernas (como em FPS); só cabeça e acessórios ficam escondidos
		-- para não tapar a visão. Em 3ª pessoa aparece tudo.
		if personagem then
			-- minha própria etiqueta "05 | Nick": some em 1ª pessoa (ficaria flutuando na frente da câmera)
			local cabeca = personagem:FindFirstChild("Head")
			local etiqueta = cabeca and cabeca:FindFirstChild("Etiqueta")
			if etiqueta then
				-- (com arma na moto também some: ficava bem em cima da mira)
				etiqueta.Enabled = if dirigindo then not primeiraDirigindo and not armadoVeiculo else not primeiraPessoa
			end
			-- com arma na mão em 1ª pessoa, os braços e a arma de verdade somem: aparece a cópia presa à câmera (VistaArma)
			local vistaArma = player:GetAttribute("VistaArma") == true
			for _, d in personagem:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					-- o tronco de cima também some: no boneco novo o "pescoço" dele aparecia embaixo da tela
					-- (Felipe, 08/12/2026: "dá para ver o corpo meio bugado"): olhando para baixo apareciam a cintura
					-- oca e os "tocos" dos ombros: cintura e braço de cima somem também (antebraço, mão e pernas ficam)
					local naCabeca = d.Name == "Head" or SEM_CORPO_1P[d.Name] == true or (d.Parent ~= nil and d.Parent.Name == "Head")
					-- colete/capacete (Protecao.lua) e acessórios também somem: tapariam a visão.
					-- Ficam: calça/sapato 3D (pernas) e o que está no pulso (relógio, Visual.lua marca "NoPulso")
					local dono = d:FindFirstAncestorOfClass("Accessory")
					local tipoAc = dono and dono.AccessoryType
					local deixar = dono ~= nil and (dono:GetAttribute("NoPulso") ~= nil or tipoAc == Enum.AccessoryType.Pants
						or tipoAc == Enum.AccessoryType.Shorts or tipoAc == Enum.AccessoryType.LeftShoe
						or tipoAc == Enum.AccessoryType.RightShoe)
					local acessorio = (dono ~= nil and not deixar) or d:GetAttribute("Protecao") == true
					local daArma = vistaArma and (BRACOS[d.Name] == true or d:FindFirstAncestorOfClass("Tool") ~= nil
						or (dono ~= nil and dono:GetAttribute("NoPulso") ~= nil))
					local esconder = jogando and primeiraPessoa and not dirigindo and (naCabeca or acessorio or daArma)
					-- 1ª pessoa dirigindo: só a cabeça e os acessórios somem (o corpo segura o guidão/volante)
					if jogando and dirigindo and primeiraDirigindo then
						-- carro (câmera de capô): o boneco inteiro some; moto/bike: só a cabeça (o corpo segura o guidão)
						esconder = capoAtivo(bancoDoVeiculo()) or d.Name == "Head" or (d.Parent ~= nil and d.Parent.Name == "Head") or acessorio
					end
					d.LocalTransparencyModifier = if esconder then 1 else 0
				end
			end
		end

		local travado = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		-- mirando em 1ª pessoa a massa de mira da arma faz o papel da cruz
		-- (sem acessório de mira a cruz continua: a arma fica um pouco abaixo dela)
		local toolNaMao = personagem and personagem:FindFirstChildOfClass("Tool")
		local tipoOtica = toolNaMao and toolNaMao:GetAttribute("MiraTipo")
		-- arma parada mirando (estilo CS): só a luneta esconde a cruz; com a holográfica a cruz continua
		local temOtica = if Config.Mira.armaParadaMirando then tipoOtica == "luneta" else tipoOtica ~= nil
		local mirandoArma = primeiraPessoa and not dirigindo and player:GetAttribute("Mirando") == true and temOtica
		-- com menu aberto o cursor SEMPRE aparece (a propriedade MouseBehavior pode continuar dizendo LockCenter
		-- enquanto o botão Modal solta o mouse de verdade: antes isso escondia o cursor nos menus em 1ª pessoa)
		local menu = janelaAberta()
		mira.Visible = jogando and travado and (not dirigindo or armadoVeiculo) and not mirandoArma and not menu
		UserInputService.MouseIconEnabled = menu or not (jogando and travado)
		-- mouse solto com arma na mão (3ª pessoa): o cursor vira uma mira
		local cursorArma = jogando and not travado and not primeiraPessoa and not dirigindo and toolNaMao ~= nil and not janelaAberta()
		UserInputService.MouseIcon = if cursorArma then CURSOR_ARMA else ""
	end)
end

return Camera
