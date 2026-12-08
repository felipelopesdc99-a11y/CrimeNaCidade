--[[
	ARMAS (cliente)
	- A bala vai exatamente no centro da mira (a câmera estilo FPS).
	- Fuzil e submetralhadora têm RECUO: cada tiro sobe a mira um pouco (valores no Config).
	  Quando para de atirar, a mira volta sozinha.
	- Desenha o rastro da bala na hora para o tiro parecer instantâneo.
	- R recarrega (no celular aparece um botão).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local VistaArma = require(script.Parent.VistaArma)
local Socos = require(script.Parent.Socos)
local Movimento = require(script.Parent.Movimento)

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local ArmasCliente = {}

local remotes
local ferramentaAtual: Tool? = nil
local atirando = false
local ultimoTiro = 0
local preparadas = setmetatable({}, { __mode = "k" })

local function pontoCano(tool: Tool): Vector3
	local handle = tool:FindFirstChild("Handle")
	local cano = handle and handle:FindFirstChild("Cano", true)
	if cano and cano:IsA("Attachment") then
		return cano.WorldPosition
	end
	return handle and handle.Position or Vector3.zero
end

local function efeitoBase(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	return p
end

-- ESTILINGUE (`rastroPedra` na arma): uma pedrinha voa até o ponto, com rastro curto cinza (não é bala)
local function pedraVoando(origem: Vector3, fim: Vector3)
	local dist = (fim - origem).Magnitude
	local pedra = Instance.new("Part")
	pedra.Shape = Enum.PartType.Ball
	pedra.Size = Vector3.new(0.28, 0.28, 0.28)
	pedra.Color = Color3.fromRGB(110, 105, 98)
	pedra.Material = Enum.Material.Slate
	pedra.Anchored = true
	pedra.CanCollide = false
	pedra.CanQuery = false
	pedra.CanTouch = false
	pedra.CastShadow = false
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.1, 0)
	a0.Parent = pedra
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.1, 0)
	a1.Parent = pedra
	local rastro = Instance.new("Trail")
	rastro.Attachment0 = a0
	rastro.Attachment1 = a1
	rastro.Lifetime = 0.12
	rastro.Color = ColorSequence.new(Color3.fromRGB(190, 180, 165))
	rastro.Transparency = NumberSequence.new(0.45, 1)
	rastro.LightEmission = 0
	rastro.FaceCamera = true
	rastro.Parent = pedra
	pedra.CFrame = CFrame.new(origem)
	pedra.Parent = workspace.CurrentCamera
	local duracao = math.clamp(dist / 160, 0.05, 0.6) -- ~160 studs/s
	local arco = math.min(dist * 0.03, 2.5) -- sobe um pouquinho no meio
	local t0 = os.clock()
	local con
	con = game:GetService("RunService").RenderStepped:Connect(function()
		local k = math.min((os.clock() - t0) / duracao, 1)
		pedra.CFrame = CFrame.new(origem:Lerp(fim, k) + Vector3.new(0, math.sin(k * math.pi) * arco, 0))
		if k >= 1 then
			con:Disconnect()
			rastro.Enabled = false
			Debris:AddItem(pedra, 0.15)
		end
	end)
end

local function desenharRastro(origem: Vector3, fim: Vector3, cor: Color3?, info: any?)
	local dist = (fim - origem).Magnitude
	if dist < 0.2 then
		return
	end
	if info and info.rastroPedra then
		pedraVoando(origem, fim)
		return
	end
	local p = efeitoBase()
	p.Color = cor or Color3.fromRGB(255, 225, 130)
	p.Size = Vector3.new(0.08, 0.08, dist)
	p.CFrame = CFrame.lookAt(origem, fim) * CFrame.new(0, 0, -dist / 2)
	p.Parent = workspace.CurrentCamera
	Debris:AddItem(p, 0.06)
end

local function direcoesComEspalhamento(origem: Vector3, alvo: Vector3, info, extra: number)
	local base = CFrame.lookAt(origem, alvo)
	local lista = {}
	for i = 1, info.projeteis do
		local giro = math.random() * math.pi * 2
		-- espalhamento da arma (chumbos da 12) + o do quadril/movimento (bloom), em graus
		local angulo = math.rad(math.random() * info.espalhamento + math.sqrt(math.random()) * extra)
		lista[i] = (base * CFrame.Angles(0, 0, giro) * CFrame.Angles(angulo, 0, 0)).LookVector
	end
	return lista
end

function ArmasCliente.recarregar()
	local tool = ferramentaAtual
	if not tool then
		return
	end
	local info = Config.Armas[tool:GetAttribute("Arma")]
	if not info or tool:GetAttribute("Recarregando") then
		return
	end
	if (tool:GetAttribute("Municao") or 0) >= (tool:GetAttribute("Pente") or info.pente) then
		return
	end
	remotes.Recarregar:FireServer(tool)
end

-- RECUO -------------------------------------------------------------------
local RunService = game:GetService("RunService")
local recuoVertical = 0 -- radianos acumulados (mira para cima)
local recuoHorizontal = 0 -- radianos acumulados (para os lados)
local ultimoTiroRecuo = 0
local tirosSeguidos = 0

local function aplicarRecuo(info)
	local r = info.recuo
	if not r then
		return
	end
	-- tiros seguidos (sem soltar por mais de 0,3 s) chutam cada vez mais
	if os.clock() - ultimoTiroRecuo > 0.3 then
		tirosSeguidos = 0
	end
	tirosSeguidos += 1
	local crescimento = math.min(1 + (tirosSeguidos - 1) * (r.crescimento or 0), r.crescimentoMax or 1)
	local fator = crescimento * (if player:GetAttribute("Agachado") then Config.Movimento.recuoAgachado else 1)
	-- mirando com o botão direito o recuo é menor; do quadril (sem mirar) é maior (Config.Mira.recuoQuadril)
	fator *= if VistaArma.mirando() then Config.Mira.recuo else (Config.Mira.recuoQuadril or 1)
	local tool = ferramentaAtual
	if tool and tool:GetAttribute("Empunhadura") then
		fator *= tool:GetAttribute("EmpunhaduraRecuo") or Config.Acessorios.Empunhadura.recuo -- acessório: empunhadura (raridade)
	end
	recuoVertical = math.min(recuoVertical + math.rad(r.vertical * fator), math.rad(r.maximo))
	-- lado: padrão FIXO da arma (dá para aprender a compensar) + um tiquinho de variação
	local padrao = r.padrao
	local lado = if padrao then padrao[(tirosSeguidos - 1) % #padrao + 1] + (math.random() * 2 - 1) * 0.15 else math.random() * 2 - 1
	recuoHorizontal += math.rad(lado * r.horizontal * fator)
	recuoHorizontal = math.clamp(recuoHorizontal, -math.rad(r.maximo) / 2, math.rad(r.maximo) / 2)
	ultimoTiroRecuo = os.clock()
end

-- ESPALHAMENTO DO QUADRIL ("bloom"): cresce andando, correndo, pulando e atirando seguido; volta sozinho
local bloomTiros = 0 -- graus que vieram dos tiros seguidos
local tiroQuick = 0 -- os.clock() do último tiro de AWP dado logo depois de abrir a luneta (quickscope)
local ultimoCorrendo = 0
local tremorV, tremorH = 0, 0 -- tremida da câmera (volta a zero, não muda a mira)

function ArmasCliente.espalhamentoAtual(info): number
	local B = Config.Mira.bloom
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	if not info or not hum or not raiz then
		return 0
	end
	local vel = (raiz.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local movimento = if hum.FloorMaterial == Enum.Material.Air then B.pulando
		elseif player:GetAttribute("Correndo") == true then B.correndo
		elseif vel > 2 then B.andando
		else 0
	local mirando = VistaArma.mirando()
	-- mirando, parado e sem ter atirado agora: 1º tiro sempre no centro (do quadril não: tem o mínimo B.quadrilMinimo)
	if movimento == 0 and bloomTiros < 0.05 and (mirando or not B.quadrilMinimo) then
		return 0
	end
	local s = math.min((info.espalhamentoQuadril or 0) + bloomTiros + movimento, B.maximo)
	if not mirando then
		-- do quadril (sem mirar): nunca menos que o mínimo e tudo um pouco maior (pedido do Felipe, 04/12/2026)
		s = math.max(s, B.quadrilMinimo or 0) * (B.quadril or 1)
	end
	local tool = ferramentaAtual
	if tool and tool:GetAttribute("Empunhadura") then
		s *= tool:GetAttribute("EmpunhaduraEspalhamento") or Config.Acessorios.Empunhadura.espalhamento
	end
	if player:GetAttribute("Agachado") == true then
		s *= B.agachado
	end
	if mirando then
		s *= B.mirando
	end
	return s
end

-- o que o raio do tiro ignora: eu, a câmera e o veículo em que estou sentado (atirando da moto)
local function ignorarNoTiro(personagem: Model): { Instance }
	local lista: { Instance } = { personagem, workspace.CurrentCamera }
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local banco = hum and hum.SeatPart
	if banco and banco:IsA("VehicleSeat") and banco.Parent then
		table.insert(lista, banco.Parent)
	end
	return lista
end

-- ponto exato no centro da tela (onde está a mira)
local function pontoDaMira(personagem: Model, alcance: number): Vector3
	local camera = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorarNoTiro(personagem)
	local origem = camera.CFrame.Position
	local direcao = camera.CFrame.LookVector * (alcance + 50)
	-- mouse SOLTO (3ª pessoa sem mirar, ver Camera.lua): o tiro vai onde o cursor aponta
	if UserInputService.MouseBehavior == Enum.MouseBehavior.Default and UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation()
		local raio = camera:ViewportPointToRay(m.X, m.Y)
		origem, direcao = raio.Origin, raio.Direction * (alcance + 50)
	end
	local r = workspace:Raycast(origem, direcao, params)
	return if r then r.Position else origem + direcao
end

local function disparar()
	local tool = ferramentaAtual
	if not tool then
		return
	end
	local info = Config.Armas[tool:GetAttribute("Arma")]
	local personagem = player.Character
	local cabeca = personagem and personagem:FindFirstChild("Head")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not info or not cabeca or not hum or hum.Health <= 0 or personagem:GetAttribute("Caido") or personagem:GetAttribute("Finalizando") then
		return -- (caído ou finalizando alguém: Config.Caido)
	end
	if tool:GetAttribute("Recarregando") then
		return
	end
	if player:GetAttribute("UIAberta") then
		return -- celular/loja aberto (mouse solto): clicar fora da janela não atira
	end
	local banco = hum.SeatPart
	if banco and banco:IsA("VehicleSeat") and not Config.TiroVeiculo.tipos[banco:GetAttribute("Pose") or ""] then
		return -- no carro não atira (só na moto e na bicicleta)
	end
	local agora = os.clock()
	if (tool:GetAttribute("Municao") or 0) <= 0 or tool:GetAttribute("Quebrada") then -- quebrada: só o "clic" (Durabilidade)
		if agora - ultimoTiro >= info.cadencia then
			ultimoTiro = agora
			local s = Instance.new("Sound")
			s.SoundId = Config.Mira.somVazio -- "clic" de arma vazia
			s.Volume = 0.6
			s.Parent = workspace.CurrentCamera
			s:Play()
			Debris:AddItem(s, 1)
		end
		ArmasCliente.recarregar()
		return
	end
	if agora - ultimoTiro < info.cadencia then
		return
	end
	if agora - ultimoCorrendo < Config.Mira.esperaAposCorrer then
		return -- correndo (ou acabou de parar) não atira: a arma ainda está subindo
	end
	ultimoTiro = agora

	local origem = cabeca.Position
	local alvo = pontoDaMira(personagem, info.alcance)
	if (alvo - origem).Magnitude < 2 then
		alvo = origem + cabeca.CFrame.LookVector * 50
	end
	local dadosTiro = info
	if VistaArma.mirando() and info.espalhamento > 0 then
		dadosTiro = table.clone(info)
		dadosTiro.espalhamento = info.espalhamento * Config.Mira.espalhamento
	end
	local direcoes = direcoesComEspalhamento(origem, alvo, dadosTiro, ArmasCliente.espalhamentoAtual(info))

	-- o que cada bala acertou AQUI (o servidor confere e aceita, com folga para o ping)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorarNoTiro(personagem)
	local resultados, alegados = {}, {}
	for i, dir in direcoes do
		local r = workspace:Raycast(origem, dir * info.alcance, params)
		resultados[i] = r
		local modelo = r and r.Instance:FindFirstAncestorOfClass("Model")
		if modelo and modelo:FindFirstChildOfClass("Humanoid") then
			alegados[i] = { parte = r.Instance, pos = r.Position }
		end
	end
	remotes.Disparar:FireServer(tool, origem, direcoes, alegados)
	aplicarRecuo(info)
	Movimento.cansar(info.energia or (if info.automatica then Config.Mira.energiaTiroAutomatica else Config.Mira.energiaTiro))
	bloomTiros = math.min(bloomTiros + Config.Mira.bloom.porTiro, Config.Mira.bloom.maximo)
	local t = math.rad(info.tremor or 0.5) * (if VistaArma.mirando() then (Config.Mira.tremorMirando or 0.5) else 1)
	if VistaArma.mirando() and tool:GetAttribute("MiraTipo") == "luneta" then
		t *= Config.Mira.tremorLuneta or 1 -- com o zoom da luneta a tremida parece muito maior
	end
	tremorV += t
	tremorH += t * (math.random() * 2 - 1) * 0.6
	VistaArma.disparou(tool, info) -- clarão, som, cápsula e coice da arma
	-- QUICKSCOPE: tiro dado logo depois de abrir a luneta (se matar, aparece o aviso)
	if info.quickscope then
		tiroQuick = if VistaArma.tempoMirando() <= info.quickscope.janela then os.clock() else 0
	end

	-- efeito local imediato: rastro, faísca e marca na parede, "sangue" no boneco
	local inicio = VistaArma.pontoCano() or pontoCano(tool)
	for i, dir in direcoes do
		local r = resultados[i]
		local fim = if r then r.Position else origem + dir * info.alcance
		desenharRastro(inicio, fim, nil, info)
		if r then
			VistaArma.impacto(r.Instance, r.Position, r.Normal, true)
		end
	end
end

local function aoAtivar(tool: Tool)
	local info = Config.Armas[tool:GetAttribute("Arma")]
	if not info then
		return
	end
	atirando = true
	if info.automatica then
		task.spawn(function()
			while atirando and ferramentaAtual == tool do
				disparar()
				task.wait(0.03) -- disparar() já respeita a cadência
			end
		end)
	else
		disparar()
	end
end

local function preparar(tool: Instance)
	if not tool:IsA("Tool") or preparadas[tool] then
		return
	end
	preparadas[tool] = true

	if tool:GetAttribute("Branca") then
		-- ARMA BRANCA: clique = golpe (o servidor confere alcance e dano); segurando, golpeia de novo no tempo dela
		local segurando = false
		tool.Activated:Connect(function()
			segurando = true
			while segurando and tool.Parent == player.Character do
				Socos.golpear(Config.Armas[tool:GetAttribute("Arma")])
				task.wait(0.05)
			end
		end)
		tool.Deactivated:Connect(function()
			segurando = false
		end)
		tool.Unequipped:Connect(function()
			segurando = false
		end)
	elseif tool:GetAttribute("Arma") then
		tool.Equipped:Connect(function()
			ferramentaAtual = tool
		end)
		tool.Unequipped:Connect(function()
			if ferramentaAtual == tool then
				ferramentaAtual = nil
			end
			atirando = false
		end)
		tool.Activated:Connect(function()
			aoAtivar(tool)
		end)
		tool.Deactivated:Connect(function()
			atirando = false
		end)
	elseif tool:GetAttribute("Algemas") then
		tool.Activated:Connect(function()
			remotes.Prender:FireServer(mouse.Target)
		end)
	end
end

local function observar(container: Instance)
	for _, c in container:GetChildren() do
		preparar(c)
	end
	container.ChildAdded:Connect(preparar)
end

-- "⚡ QUICKSCOPE!" grande no meio da tela por 1,5 s (abate com a AWP logo depois de abrir a luneta)
local function avisoQuickscope(gui: ScreenGui)
	local t = Instance.new("TextLabel")
	t.Name = "Quickscope"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.32)
	t.Size = UDim2.fromOffset(420, 70)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.Text = "⚡ QUICKSCOPE!"
	t.TextSize = 46
	t.TextColor3 = Color3.fromRGB(255, 215, 70)
	t.TextStrokeTransparency = 0.2
	t.ZIndex = 50
	t.Parent = gui
	local escala = Instance.new("UIScale")
	escala.Scale = 1.6
	escala.Parent = t
	TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.2, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(t, 1.6)
end

function ArmasCliente.iniciar(gui: ScreenGui)
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	mouse.TargetFilter = workspace.CurrentCamera -- ignora os efeitos
	task.spawn(VistaArma.iniciar, gui)

	-- marcador de acerto: o servidor confirma que o tiro tirou vida
	remotes:WaitForChild("Acerto").OnClientEvent:Connect(function(cabeca, matou, dano, ponto)
		VistaArma.marcarAcerto(cabeca == true, matou == true)
		if matou == true and os.clock() - tiroQuick < 1.5 then
			tiroQuick = 0
			avisoQuickscope(gui)
		end
		if typeof(dano) == "number" and typeof(ponto) == "Vector3" then
			VistaArma.numeroDano(dano, ponto, cabeca == true)
		end
	end)
	-- lista de abates (quem matou quem, com qual arma)
	remotes:WaitForChild("Abate").OnClientEvent:Connect(function(matador, vitima, arma, raridade)
		VistaArma.abate(tostring(matador), tostring(vitima), tostring(arma), if typeof(raridade) == "string" then raridade else nil)
	end)

	-- RECUO: a cada quadro, gira a câmera só pela DIFERENÇA desde o último quadro.
	-- Assim a mira sobe a cada tiro e volta sozinha, sem ficar subindo sem parar.
	local Camera = require(script.Parent.Camera)
	local aplicadoV, aplicadoH = 0, 0
	RunService:BindToRenderStep("Recuo", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local tool = ferramentaAtual
		local info = tool and Config.Armas[tool:GetAttribute("Arma")]
		local volta = if info and info.recuo then math.rad(info.recuo.recuperacao) else math.rad(20)
		if os.clock() - ultimoTiroRecuo > 0.12 then
			local passo = volta * dt
			recuoVertical = math.max(0, recuoVertical - passo)
			if recuoHorizontal > 0 then
				recuoHorizontal = math.max(0, recuoHorizontal - passo)
			else
				recuoHorizontal = math.min(0, recuoHorizontal + passo)
			end
		end
		-- tremida da câmera: some rápido (multiplicado por dt: igual em qualquer FPS)
		tremorV *= math.exp(-dt * 18)
		tremorH *= math.exp(-dt * 18)
		local totalV, totalH = recuoVertical + tremorV, recuoHorizontal + tremorH
		Camera.girar(totalV - aplicadoV, totalH - aplicadoH)
		aplicadoV, aplicadoH = totalV, totalH

		-- espalhamento: fecha sozinho; a cruz da mira abre/fecha mostrando quanto está espalhando
		bloomTiros = math.max(0, bloomTiros - Config.Mira.bloom.volta * dt)
		if player:GetAttribute("Correndo") == true then
			ultimoCorrendo = os.clock()
		end
		local graus = if info then ArmasCliente.espalhamentoAtual(info) + info.espalhamento else 0
		local camera = workspace.CurrentCamera
		local px = math.tan(math.rad(graus)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2
		Camera.abrirMira(px)
	end)

	local function aoPersonagem(personagem: Model)
		recuoVertical, recuoHorizontal = 0, 0
		observar(player:WaitForChild("Backpack"))
		observar(personagem)
	end
	player.CharacterAdded:Connect(aoPersonagem)
	if player.Character then
		aoPersonagem(player.Character)
	end

	-- Ctrl segurado (cambalhota): o Roblox NÃO dispara o Tool.Activated no clique com Ctrl apertado
	-- (conferido no Play, 07/12/2026). Aí acionamos a ferramenta na mão nós mesmos, como o botão ATIRAR do celular.
	local acionadaComCtrl: Tool? = nil
	local function ctrlApertado()
		return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	end
	UserInputService.InputBegan:Connect(function(input, processado)
		if processado then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			ArmasCliente.recarregar()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and ctrlApertado() then
			local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
			if tool and not tool.ManualActivationOnly then
				acionadaComCtrl = tool
				tool:Activate()
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and acionadaComCtrl then
			local tool = acionadaComCtrl
			acionadaComCtrl = nil
			if tool.Parent == player.Character then
				tool:Deactivate()
			end
		end
	end)

	-- celular: 🔄 recarregar e o botão ATIRAR ficam no ControlesToque.lua

	-- rastros dos tiros dos outros jogadores
	remotes:WaitForChild("EfeitoTiro").OnClientEvent:Connect(function(tool, acertos)
		if typeof(tool) ~= "Instance" or not tool.Parent or typeof(acertos) ~= "table" then
			return
		end
		local inicio = pontoCano(tool)
		local infoOutro = Config.Armas[tool:GetAttribute("Arma") or ""]
		for _, fim in pairs(acertos) do
			desenharRastro(inicio, fim, Color3.fromRGB(255, 190, 90), infoOutro)
			if typeof(fim) == "Vector3" then
				VistaArma.impacto(nil, fim, nil, false)
			end
		end
		if tool:IsA("Tool") then
			VistaArma.tiroDeOutro(tool) -- clarão e som do tiro dele
		end
	end)
end

return ArmasCliente
