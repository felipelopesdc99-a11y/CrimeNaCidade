--[[
	NPCs: vendedores e atendentes (Config.NPCs).
	- Cria um boneco R15 com as cores do Config atrás de cada balcão, virado para a entrada do prédio,
	  com o nome em cima da cabeça e a animação de "parado" (respirando).
	- Move para o NPC o "E" (ProximityPrompt) que a Loja/Lavagem criaram no balcão: o jogador "fala" com ele.
	- Não leva dano (atributo NPC = true; Armas ignora).
	Chame NPCs.iniciar() DEPOIS da Loja e da Lavagem (os prompts já precisam existir).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local NPCs = {}
local ANIM_PARADO = "rbxassetid://507766388" -- animação padrão de "parado" do Roblox (R15)

-- direção da entrada do prédio (de dentro para fora), achada pelas paredes da frente
local function frenteDoPredio(alvo: BasePart): Vector3?
	local modelo = alvo:FindFirstAncestorOfClass("Model")
	if not modelo then
		return nil
	end
	local soma, n = Vector3.zero, 0
	for _, f in modelo:GetChildren() do
		if f:IsA("BasePart") and (f.Name == "Fachada" or f.Name == "Vidro") then
			soma += f.Position
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	local centro = modelo:GetBoundingBox().Position
	local d = (soma / n - centro) * Vector3.new(1, 0, 1)
	return if d.Magnitude > 0.1 then d.Unit else nil
end

local function chao(pos: Vector3, ignorar: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorar
	local r = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
	return if r then r.Position.Y else pos.Y - 1.5
end

local function criar(info, pasta: Folder)
	local alvo = workspace:FindFirstChild(info.alvo, true)
	if not alvo or not alvo:IsA("BasePart") then
		warn("[NPCs] Balcão não encontrado no mapa:", info.alvo)
		return
	end
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = info.pele
	desc.LeftArmColor = info.pele
	desc.RightArmColor = info.pele
	desc.TorsoColor = info.camisa
	desc.LeftLegColor = info.calca
	desc.RightLegColor = info.calca
	local ok, npc = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not npc then
		warn("[NPCs] Não consegui criar o NPC", info.nome, npc)
		return
	end
	npc.Name = "NPC_" .. info.nome
	local hum = npc:FindFirstChildOfClass("Humanoid")
	local raiz = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	if not hum or not raiz then
		npc:Destroy()
		return
	end
	hum:SetAttribute("NPC", true)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	raiz.Anchored = true

	-- posição: atrás do balcão, de frente para a entrada. Se tiver parede logo atrás, vai para o lado.
	local frente = frenteDoPredio(alvo) or Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { npc, alvo }
	local function livre(dir: Vector3, dist: number): boolean
		return workspace:Raycast(alvo.Position, dir * (dist + 0.8), params) == nil
	end
	local recuo = math.min(alvo.Size.X, alvo.Size.Z) / 2 + 1.8
	local lateral = math.max(alvo.Size.X, alvo.Size.Z) / 2 + 1.8
	local lado = frente:Cross(Vector3.yAxis)
	local pos = alvo.Position - frente * recuo
	if not livre(-frente, recuo) then
		if livre(lado, lateral) then
			pos = alvo.Position + lado * lateral
		elseif livre(-lado, lateral) then
			pos = alvo.Position - lado * lateral
		else
			pos = alvo.Position + frente * recuo
		end
	end
	local y = chao(pos, { npc, alvo })
	local _, tam = npc:GetBoundingBox()
	npc:PivotTo(CFrame.lookAt(Vector3.new(pos.X, y + tam.Y / 2, pos.Z), Vector3.new(pos.X, y + tam.Y / 2, pos.Z) + frente))
	npc.Parent = pasta

	-- nome em cima da cabeça
	local cabeca = npc:FindFirstChild("Head")
	if cabeca then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(180, 46)
		bb.StudsOffset = Vector3.new(0, 2.2, 0)
		bb.MaxDistance = 45
		bb.Parent = cabeca
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 0.6)
		t.BackgroundTransparency = 1
		t.Text = info.nome
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(255, 205, 70)
		t.TextStrokeTransparency = 0.4
		t.Parent = bb
		local p = t:Clone()
		p.Size = UDim2.fromScale(1, 0.4)
		p.Position = UDim2.fromScale(0, 0.6)
		p.Text = info.papel
		p.Font = Enum.Font.GothamMedium
		p.TextColor3 = Color3.fromRGB(230, 230, 235)
		p.Parent = bb
	end

	-- animação de parado
	pcall(function()
		local animador = hum:FindFirstChildOfClass("Animator")
		if not animador then
			animador = Instance.new("Animator")
			animador.Parent = hum
		end
		local a = Instance.new("Animation")
		a.AnimationId = ANIM_PARADO
		local trilha = animador:LoadAnimation(a)
		trilha.Looped = true
		trilha:Play()
	end)

	-- o "E" do balcão passa a ficar no NPC
	for _, prompt in alvo:GetChildren() do
		if prompt:IsA("ProximityPrompt") then
			prompt.ObjectText = ("%s · %s"):format(info.nome, info.papel)
			prompt.Parent = raiz
		end
	end
end

function NPCs.iniciar()
	local pasta = workspace:FindFirstChild("NPCs") or Instance.new("Folder")
	pasta.Name = "NPCs"
	pasta.Parent = workspace
	for _, info in Config.NPCs do
		if not info.depois then -- `depois`: quem monta o balcão chama NPCs.criarUm
			task.spawn(criar, info, pasta)
		end
	end
end

-- cria um NPC cujo balcão foi montado depois do início (ex.: lojas de visual, que esperam a cidade)
function NPCs.criarUm(info)
	local pasta = workspace:FindFirstChild("NPCs") or Instance.new("Folder")
	pasta.Name = "NPCs"
	pasta.Parent = workspace
	criar(info, pasta)
end

return NPCs
