-- VELOCÍMETRO: aparece embaixo, no meio da tela, enquanto você dirige
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local VeiculosCliente = {}

---------------------------------------------------------------------------
-- FÍSICA DE JOGO DOS VEÍCULOS (04/12/2026, pedido do Felipe: "qualquer relevo ele acaba empacando... precisa se
-- comportar mais como um carro de jogo"). Do jeito que os jogos de carro do Roblox fazem (suspensão por raio):
-- - não há roda física: cada roda (RodaN, Veiculos.lua) lança uma ESFERA para baixo; a distância até o chão
--   comprime uma mola (força para cima no ponto da roda, com amortecedor). Meio-fio, rampa, morro e buraco só
--   mexem na mola: nada encosta na quina e trava. O casco de colisão fica bem acima do chão.
-- - motor, freio e aderência mudam a velocidade direto (estável a qualquer FPS); a parte da gravidade que puxa
--   ladeira abaixo é cancelada (Config.Direcao.subida): o carro sobe morro e não desce sozinho parado.
-- - curva = modelo de bicicleta (giro = velocidade × tan(volante) ÷ entre-eixos), limitado a giroMax.
-- - no ar não há controle; o AlignOrientation do chassi deixa o carro de pé (no chão, alinhado com o chão).
-- Só roda em quem simula (Simulador = meu UserId = dono da rede); os outros só animam as rodas.
---------------------------------------------------------------------------
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local D = Config.Direcao

local paramsChao = RaycastParams.new()
paramsChao.FilterType = Enum.RaycastFilterType.Exclude
paramsChao.RespectCanCollide = true
local estado = setmetatable({}, { __mode = "k" }) -- [modelo] = { rodas, volante, giros }

local function prepararEstado(modelo: Model)
	local e = estado[modelo]
	if e then
		return e
	end
	local chassi = modelo:FindFirstChild("Chassi")
	if not chassi then
		return nil
	end
	local rodas = {}
	for _, r in modelo:GetChildren() do
		local eixo = r:IsA("BasePart") and r.Name:match("^Roda%d") and r:FindFirstChild("Eixo")
		if eixo then
			local raio = r:GetAttribute("Raio") or 1
			local curso = math.clamp(raio * D.curso, D.cursoMin, D.cursoMax)
			table.insert(rodas, {
				eixo = eixo, raio = raio, frente = r:GetAttribute("Frente"), curso = curso,
				-- ponto de cima da mola (no espaço do chassi): centro da roda parada + curso × apoio
				topo = eixo.C0.Position + Vector3.new(0, curso * D.apoio, 0), giro = 0, ext = curso * D.apoio,
			})
		end
	end
	if #rodas == 0 then
		return nil
	end
	e = {
		chassi = chassi, rodas = rodas, volante = 0,
		mola = chassi:FindFirstChild("Suspensao"), torque = chassi:FindFirstChild("SuspensaoGiro"),
		alinhar = chassi:FindFirstChildOfClass("AlignOrientation"),
		info = Config.Veiculos[modelo:GetAttribute("VeiculoId") or ""] or {},
		entre = modelo:GetAttribute("EntreEixos") or 8,
	}
	estado[modelo] = e
	return e
end

-- lança a esfera de cada roda: devolve, por roda, a extensão da mola (0 = toda comprimida) e o que acertou
local function medirRodas(modelo: Model, e, ignorar: { Instance })
	local cf = e.chassi.CFrame
	local baixo = -cf.UpVector
	ignorar[1] = modelo
	paramsChao.FilterDescendantsInstances = ignorar
	for _, r in e.rodas do
		local raioEsfera = r.raio * 0.7
		-- a esfera sai 1 raio ACIMA do topo da mola: mesmo com o carro afundado (casco no chão) ela não nasce
		-- dentro do asfalto (o Spherecast ignora o que já está encostado no começo e o carro ficava preso).
		-- Centro da esfera desce d; a roda encosta quando a base dela toca o chão: ext = d + esfera − 2 × raio
		local origem = cf:PointToWorldSpace(r.topo + Vector3.new(0, r.raio, 0))
		local alcance = r.curso + 2 * r.raio - raioEsfera
		local bate = workspace:Spherecast(origem, raioEsfera, baixo * alcance, paramsChao)
		if bate then
			r.ext = math.clamp(bate.Distance + raioEsfera - 2 * r.raio, -r.curso, r.curso)
			r.normal = bate.Normal
			r.noChao = true
		else
			r.ext = r.curso
			r.noChao = false
		end
	end
end

local function simular(modelo: Model, e, dt: number)
	local chassi: BasePart = e.chassi
	local info = e.info
	local cf = chassi.CFrame
	local cima = cf.UpVector
	local massa = chassi.AssemblyMass
	local g = workspace.Gravity
	local n = #e.rodas
	local pesoRoda = massa * g / n
	local centro = chassi.AssemblyCenterOfMass

	-- MOLAS: força para cima em cada roda + o giro que ela causa em volta do centro de massa
	local forca, giro = Vector3.zero, Vector3.zero
	local noChao = 0
	local normal = Vector3.zero
	for _, r in e.rodas do
		if r.noChao then
			noChao += 1
			normal += r.normal
			local k = pesoRoda / (r.curso * (1 - D.apoio)) -- parado comprime (1 − apoio) do curso
			local c = 2 * D.amortecer * math.sqrt(k * massa / n)
			local ponto = cf:PointToWorldSpace(r.topo)
			local velPonto = chassi:GetVelocityAtPosition(ponto):Dot(cima)
			local f = math.clamp(k * (r.curso - r.ext) - c * velPonto, 0, pesoRoda * D.forcaMax)
			local fv = cima * f
			forca += fv
			giro += (ponto - centro):Cross(fv)
		end
	end
	if e.mola then
		e.mola.Force = forca
	end
	if e.torque then
		e.torque.Torque = giro
	end

	local motorista = modelo:FindFirstChild("Banco")
	local acel = if motorista and motorista.Occupant then motorista.ThrottleFloat else 0
	local virar = if motorista and motorista.Occupant then motorista.SteerFloat else 0
	local ocupado = motorista and motorista.Occupant ~= nil

	-- de pé: no chão, alinhado com o chão (morro/rampa); no ar, com o céu
	local chaoN = if noChao > 0 then normal.Unit else Vector3.yAxis
	if e.alinhar then
		e.alinhar.PrimaryAxis = if noChao >= 2 then chaoN else Vector3.yAxis
	end
	if noChao == 0 then
		return
	end
	local parte = noChao / n

	-- direções no plano do chão
	local olhar = cf.LookVector
	local frente = olhar - chaoN * olhar:Dot(chaoN)
	if frente.Magnitude < 0.1 then
		return
	end
	frente = frente.Unit
	local direita = frente:Cross(chaoN)
	local v = chassi.AssemblyLinearVelocity
	local vf = v:Dot(frente)
	local vl = v:Dot(direita)
	local vmax = info.velocidade or 60
	local re = info.re or 16
	local aceleracao = info.aceleracao or 25

	-- MOTOR / FREIO
	local novoVf = vf
	if not ocupado then
		novoVf = vf - math.sign(vf) * math.min(math.abs(vf), D.freio * dt)
	elseif acel > 0 then
		if vf < -1 then
			novoVf = math.min(vf + D.freio * dt, 0)
		elseif vf < vmax then
			-- perde força perto da velocidade máxima (arranca forte, chega no máximo suave)
			local folga = math.clamp(1 - vf / vmax, 0.15, 1)
			novoVf = math.min(vf + aceleracao * (0.6 + 0.4 * folga) * acel * dt, vmax)
		end
	elseif acel < 0 then
		if vf > 1 then
			novoVf = math.max(vf - D.freio * dt, 0)
		elseif vf > -re then
			novoVf = math.max(vf + aceleracao * 0.7 * acel * dt, -re)
		end
	else
		novoVf = vf - math.sign(vf) * math.min(math.abs(vf), D.solto * dt)
	end
	-- ladeira: cancela parte da gravidade que puxa o carro para frente/trás
	novoVf += g * frente.Y * D.subida * dt
	-- ADERÊNCIA: tira a velocidade de lado (derrapagem leve)
	local ader = if info.tipo == "carro" then D.aderencia else D.aderenciaDuasRodas
	local novoVl = vl * (1 - math.min(1, ader * dt))
	chassi.AssemblyLinearVelocity = v + (frente * (novoVf - vf) + direita * (novoVl - vl)) * parte

	-- VOLANTE: menos ângulo em alta velocidade; giro de bicicleta pelo entre-eixos
	local fator = 1 - D.volanteRapido * math.clamp(math.abs(vf) / vmax, 0, 1)
	local alvo = virar * math.rad(info.direcao or 30) * fator
	e.volante += (alvo - e.volante) * math.min(1, dt * D.volanteSuave)
	-- em alta velocidade o giro máximo cai (de giroMax parado até giroMaxRapido na velocidade máxima)
	local limite = D.giroMax + (D.giroMaxRapido - D.giroMax) * math.clamp(math.abs(vf) / vmax, 0, 1)
	local giroAlvo = math.clamp(-vf * math.tan(e.volante) / e.entre, -limite, limite)
	local w = chassi.AssemblyAngularVelocity
	local atual = w:Dot(chaoN)
	chassi.AssemblyAngularVelocity = w + chaoN * (giroAlvo - atual) * math.min(1, D.giroResposta * dt) * parte
end

-- rodas do modelo: descem/sobem com a mola, viram com o volante e giram com a velocidade
local function animarRodas(e, dt: number, simulando: boolean)
	local chassi = e.chassi
	local vf = chassi.AssemblyLinearVelocity:Dot(chassi.CFrame.LookVector)
	local volante = e.volante
	if not simulando then
		-- de fora não sei o volante: estima pelo giro do carro
		local giro = chassi.AssemblyAngularVelocity:Dot(chassi.CFrame.UpVector)
		volante = if math.abs(vf) > 1 then math.clamp(math.atan(-giro * e.entre / vf), -0.6, 0.6) else 0
	end
	for _, r in e.rodas do
		r.giro = (r.giro - vf / r.raio * dt) % (math.pi * 2)
		local desce = math.max(r.ext, 0) - r.curso * D.apoio
		local vira = if r.frente then -volante else 0
		r.eixo.Transform = CFrame.new(0, -desce, 0) * CFrame.Angles(0, vira, 0) * CFrame.Angles(r.giro, 0, 0)
	end
end

function VeiculosCliente.passo(dt: number)
	local pasta = workspace:FindFirstChild("Veiculos")
	if not pasta then
		return
	end
	local cam = workspace.CurrentCamera
	local meu = player.UserId
	-- a esfera das rodas ignora o próprio veículo e os bonecos (não sobe em cima de quem está na rua)
	local ignorar: { Instance } = { pasta }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignorar, p.Character)
		end
	end
	for _, modelo in pasta:GetChildren() do
		if not modelo:IsA("Model") then
			continue
		end
		local e = prepararEstado(modelo)
		if not e or e.chassi.Anchored then
			continue
		end
		local simulando = modelo:GetAttribute("Simulador") == meu
		if not simulando and cam and (cam.CFrame.Position - e.chassi.Position).Magnitude > D.distanciaVisual then
			continue
		end
		medirRodas(modelo, e, ignorar)
		if simulando then
			simular(modelo, e, dt)
		end
		animarRodas(e, dt, simulando)
	end
end

function VeiculosCliente.iniciar(gui: ScreenGui)
	local painel = UI.painel({
		Name = "Velocimetro", Size = UDim2.fromOffset(220, 64), Position = UDim2.new(0.5, 0, 1, -24),
		AnchorPoint = Vector2.new(0.5, 1), Visible = false, Parent = gui,
	})
	local numero = UI.texto({
		Size = UDim2.new(1, -16, 0, 36), Position = UDim2.fromOffset(8, 4), Text = "0 km/h",
		Font = Enum.Font.GothamBlack, Parent = painel,
	})
	UI.texto({
		Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 42), Text = if UI.toque() then "Direcional dirige · ⬆ pular sai · 📯 buzina · 🌈 neon" else "W/S acelera · A/D vira · Espaço sai · H buzina · N neon",
		TextScaled = false, TextSize = 11, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(170, 170, 185), Parent = painel,
	})

	-- L = tranca/destranca o seu veículo que está na rua (cadeado) · N = troca a cor do neon
	local evento = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Veiculo")
	local ultimoL = 0
	UserInputService.InputBegan:Connect(function(input, processado)
		local acao = if input.KeyCode == Enum.KeyCode.L then "trancar" elseif input.KeyCode == Enum.KeyCode.N then "neon" else nil
		if processado or not acao then
			return
		end
		if (player:GetAttribute("VeiculoAtivo") or "") == "" or os.clock() - ultimoL < 0.4 then
			return
		end
		ultimoL = os.clock()
		evento:FireServer(acao)
	end)

	-- FÍSICA DE JOGO (04/12/2026): ver Fisica abaixo. Simula os veículos em que este cliente é o dono da rede
	-- (atributo "Simulador") e anima as rodas de todos os veículos por perto.
	RunService.PreSimulation:Connect(VeiculosCliente.passo)

	RunService.RenderStepped:Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local assento = hum and hum.SeatPart
		if assento and assento:IsA("VehicleSeat") and hum.Health > 0 then
			painel.Visible = true
			-- 1 stud/s ≈ 1 km/h (1 stud = 0,28 m)
			local v = assento.AssemblyLinearVelocity
			numero.Text = ("%d km/h"):format(math.floor(Vector3.new(v.X, 0, v.Z).Magnitude + 0.5))
		else
			painel.Visible = false
		end
	end)
end

return VeiculosCliente
