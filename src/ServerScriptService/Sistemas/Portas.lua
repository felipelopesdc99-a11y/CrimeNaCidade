--[[
	PORTAS QUE ABREM E FECHAM
	- Qualquer porta marcada com a tag "Porta" (CollectionService) — um Model (todas as peças giram juntas)
	  ou uma peça só — vira porta de verdade: E abre / E fecha, girando na dobradiça como uma porta normal.
	- A dobradiça fica numa das pontas da porta (a mais larga das medidas X/Z); a porta abre PARA DENTRO
	  do prédio (o lado mais perto do centro do lugar).
	- Fecha sozinha depois de Config.Portas.fechaSozinha segundos (para a cidade não ficar com tudo aberto).
	- Atributos opcionais na porta: "Dobradica" = -1 ou 1 (troca a ponta da dobradiça), "Sentido" = -1 ou 1
	  (força o lado para onde abre), "Angulo" = graus.
	Para marcar portas novas: CollectionService:AddTag(porta, "Porta") (as dos prédios dos modelos grátis
	foram marcadas no Studio quando os prédios foram trocados).
]]
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local Portas = {}
local TAG = "Porta"

local function partesDa(porta: Instance): { BasePart }
	if porta:IsA("BasePart") then
		return { porta }
	end
	local lista = {}
	for _, d in porta:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(lista, d)
		end
	end
	return lista
end

-- centro do lugar a que a porta pertence (o Model filho direto do Workspace)
local function centroDoLugar(porta: Instance): Vector3?
	local lugar = porta
	while lugar.Parent and lugar.Parent ~= workspace do
		lugar = lugar.Parent
	end
	if lugar:IsA("Model") then
		return lugar:GetBoundingBox().Position
	end
	return nil
end

local function preparar(porta: Instance)
	if porta:GetAttribute("PortaPronta") then
		return
	end
	local partes = partesDa(porta)
	if #partes == 0 then
		return
	end
	porta:SetAttribute("PortaPronta", true)
	local cf, tam
	if porta:IsA("Model") then
		cf, tam = porta:GetBoundingBox()
	else
		cf, tam = (porta :: BasePart).CFrame, (porta :: BasePart).Size
	end
	-- dobradiça vertical numa ponta da largura
	local largEmX = tam.X >= tam.Z
	local meia = (if largEmX then tam.X else tam.Z) / 2
	local ponta = porta:GetAttribute("Dobradica") or -1
	local eixo = if largEmX then cf.RightVector else cf.LookVector
	local dobradica = CFrame.new(cf.Position + eixo * meia * ponta) * cf.Rotation
	local relativos = {}
	for _, p in partes do
		p.Anchored = true
		p.CanCollide = true
		relativos[p] = dobradica:ToObjectSpace(p.CFrame)
	end
	local abertura = porta:GetAttribute("Angulo") or Config.Portas.angulo
	-- para que lado abre: o que leva o meio da porta para dentro do prédio
	local sentido = porta:GetAttribute("Sentido")
	if not sentido then
		local centro = centroDoLugar(porta)
		sentido = 1
		if centro then
			local meioRel = dobradica:ToObjectSpace(cf).Position
			local a = (dobradica * CFrame.Angles(0, math.rad(abertura), 0) * meioRel - centro).Magnitude
			local b = (dobradica * CFrame.Angles(0, math.rad(-abertura), 0) * meioRel - centro).Magnitude
			sentido = if a <= b then 1 else -1
		end
	end

	local angulo = Instance.new("NumberValue")
	angulo.Name = "AnguloPorta"
	angulo.Parent = porta
	angulo.Changed:Connect(function(v)
		local giro = dobradica * CFrame.Angles(0, math.rad(v), 0)
		for p, rel in relativos do
			p.CFrame = giro * rel
		end
	end)

	-- o "E" fica na maior peça da porta
	local maior = partes[1]
	for _, p in partes do
		if p.Size.X * p.Size.Y * p.Size.Z > maior.Size.X * maior.Size.Y * maior.Size.Z then
			maior = p
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptPorta"
	prompt.ActionText = "Abrir"
	prompt.ObjectText = "Porta"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = maior

	local aberta, vez = false, 0
	local function mover(abrir: boolean)
		aberta = abrir
		vez += 1
		prompt.ActionText = if abrir then "Fechar" else "Abrir"
		TweenService:Create(angulo, TweenInfo.new(Config.Portas.tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Value = if abrir then abertura * sentido else 0,
		}):Play()
		if abrir then
			local minha = vez
			task.delay(Config.Portas.fechaSozinha, function()
				if aberta and vez == minha then
					mover(false)
				end
			end)
		end
	end
	prompt.Triggered:Connect(function()
		mover(not aberta)
	end)
end

function Portas.iniciar()
	for _, p in CollectionService:GetTagged(TAG) do
		task.spawn(preparar, p)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(preparar)
	print(("[Portas] %d portas prontas."):format(#CollectionService:GetTagged(TAG)))
end

return Portas
