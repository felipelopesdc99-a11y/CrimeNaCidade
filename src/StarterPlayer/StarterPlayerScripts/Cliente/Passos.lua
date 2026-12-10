--[[
	SOM DOS PASSOS (Config.Passos, 09/12/2026 — Felipe: "o som do andar tá bem repetitivo e chato").
	O som padrão do Roblox é UM áudio em repetição ("Running" no HumanoidRootPart): ele fica mudo.
	No lugar, cada passada toca um som curto sorteado do tipo de chão (concreto, grama, madeira, metal),
	sem repetir o anterior, com tom e volume um pouco diferentes. A passada é contada pela distância
	andada (correndo a passada é mais longa), então o ritmo acompanha a velocidade sozinho.
	Vale para o próprio jogador e para os outros que estão perto (som 3D no corpo de cada um).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local player = Players.LocalPlayer
local Passos = {}

type Estado = {
	andado: number,
	ultimo: number?,
	pe: number,
	sons: { Sound },
	vez: number,
	ultimoId: string?,
}

local estados: { [Model]: Estado } = setmetatable({}, { __mode = "k" }) :: any

-- material do chão → grupo de sons (o que não está aqui usa Config.Passos.padrao)
local function grupoDoMaterial(material: Enum.Material): string
	local C = Config.Passos
	return C.materiais[material.Name] or C.padrao
end

local function emudecerPadrao(raiz: BasePart)
	local function mudo(s: Instance)
		if s:IsA("Sound") and s.Name == "Running" then
			s.Volume = 0
			s:GetPropertyChangedSignal("Volume"):Connect(function()
				if s.Volume ~= 0 then
					s.Volume = 0
				end
			end)
		end
	end
	for _, s in raiz:GetChildren() do
		mudo(s)
	end
	raiz.ChildAdded:Connect(mudo)
end

local function estadoDe(personagem: Model, raiz: BasePart): Estado
	local e = estados[personagem]
	if e then
		return e
	end
	local C = Config.Passos
	local sons = {}
	for i = 1, 3 do -- 3 sons revezando: um passo não corta o outro
		local s = Instance.new("Sound")
		s.Name = "Passo" .. i
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = C.distanciaMin
		s.RollOffMaxDistance = C.distanciaMax
		s.Parent = raiz
		table.insert(sons, s)
	end
	e = { andado = 0, pe = 1, sons = sons, vez = 1 }
	estados[personagem] = e
	emudecerPadrao(raiz)
	return e
end

local parametros = RaycastParams.new()
parametros.FilterType = Enum.RaycastFilterType.Exclude
parametros.IgnoreWater = true

local function tocar(e: Estado, raiz: BasePart, grupo: string, volume: number)
	local C = Config.Passos
	local lista = C.sons[grupo] or C.sons[C.padrao]
	local id = lista[math.random(1, #lista)]
	if #lista > 1 and id == e.ultimoId then -- nunca o mesmo duas vezes seguidas
		local i = table.find(lista, id) or 1
		id = lista[(i % #lista) + 1]
	end
	e.ultimoId = id
	local s = e.sons[e.vez]
	e.vez = (e.vez % #e.sons) + 1
	s.SoundId = id
	s.PlaybackSpeed = 1 + (math.random() * 2 - 1) * C.variacaoTom
	s.Volume = volume * (1 - math.random() * C.variacaoVolume) * (C.volumeGrupo[grupo] or 1)
	s.TimePosition = 0
	s:Play()
end

local function passo(personagem: Model, dt: number, camera: Vector3)
	local raiz = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum then
		return
	end
	local C = Config.Passos
	local proprio = personagem == player.Character
	if not proprio and (raiz.Position - camera).Magnitude > C.distanciaMax then
		local e = estados[personagem]
		if e then
			e.andado = 0
		end
		return
	end
	local e = estadoDe(personagem, raiz)
	if hum.Health <= 0 or hum.Sit or personagem:GetAttribute("Caido") then
		e.andado = 0
		return
	end
	local v = raiz.AssemblyLinearVelocity
	local plano = Vector3.new(v.X, 0, v.Z).Magnitude
	if plano < C.velocidadeMinima then
		e.andado = 0
		return
	end
	-- no chão? (raio para baixo saindo do meio do corpo)
	parametros.FilterDescendantsInstances = { personagem }
	local altura = hum.HipHeight + raiz.Size.Y / 2
	local r = workspace:Raycast(raiz.Position, Vector3.new(0, -(altura + C.folgaChao), 0), parametros)
	if not r then
		e.andado = 0
		return
	end
	local correndo = plano > C.velocidadeCorrida
	local passada = if correndo then C.passadaCorrendo else C.passada
	e.andado += plano * dt
	if e.andado < passada then
		return
	end
	e.andado -= passada
	if e.andado > passada then
		e.andado = 0
	end
	local volume = C.volume
	if correndo then
		volume *= C.volumeCorrendo
	elseif personagem:GetAttribute("Agachado") then
		volume *= C.volumeAgachado
	end
	if not proprio then
		volume *= C.volumeOutros
	end
	tocar(e, raiz, grupoDoMaterial(r.Material), volume)
end

function Passos.iniciar()
	if not Config.Passos then
		return
	end
	-- carrega os sons antes (o 1º passo não sai mudo)
	task.spawn(function()
		local lista = {}
		for _, ids in Config.Passos.sons do
			for _, id in ids do
				local s = Instance.new("Sound")
				s.SoundId = id
				table.insert(lista, s)
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(lista)
		end)
	end)
	RunService.Heartbeat:Connect(function(dt)
		local camera = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or Vector3.zero
		for _, p in Players:GetPlayers() do
			local personagem = p.Character
			if personagem then
				passo(personagem, dt, camera)
			end
		end
	end)
end

return Passos
