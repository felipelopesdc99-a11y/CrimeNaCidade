--[[
	PUNHOS CERRADOS: de mãos vazias, as mãos do boneco viram punhos fechados (malha "Clenched Fist" da
	Creator Store, moldes em ServerStorage > Punhos > PunhoDireito / PunhoEsquerdo). A mão de verdade fica
	invisível e o punho vai soldado nela, com a cor da pele. Com uma Tool na mão volta a mão normal
	(a arma precisa da mão aberta, e a VistaArma copia a mão de verdade).
	Funciona para todos os jogadores (o servidor faz, todo mundo vê). Números em Config.Soco.punhoCerrado.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Punhos = {}

local NOME = "PunhoCerrado"
-- a malha direita vem com os nós dos dedos para −Z e o polegar para +Y; a mão do boneco tem os dedos para −Y.
-- A esquerda vem virada ao contrário (nós para +Z): gira meia volta antes.
local GIRO = {
	Right = CFrame.Angles(math.rad(-90), 0, 0),
	Left = CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.pi, 0),
}
local ALTURA_MAO = 0.937 -- altura da mão do corpo padrão (a escala acompanha mãos maiores ou menores)

local function molde(lado: string): MeshPart?
	local pasta = ServerStorage:FindFirstChild("Punhos")
	local m = pasta and pasta:FindFirstChild(if lado == "Right" then "PunhoDireito" else "PunhoEsquerdo")
	if m and not m:IsA("MeshPart") then
		m = m:FindFirstChildWhichIsA("MeshPart", true)
	end
	return m
end

local function colocar(mao: BasePart, lado: string)
	local existente = mao:FindFirstChild(NOME)
	if existente then
		return existente
	end
	local m = molde(lado)
	if not m then
		return nil
	end
	local P = Config.Soco.punhoCerrado
	local punho = m:Clone()
	punho.Name = NOME
	punho.Anchored = false
	punho.CanCollide = false
	punho.CanQuery = false
	punho.CanTouch = false
	punho.Massless = true
	punho.Size = m.Size * P.escala * (mao.Size.Y / ALTURA_MAO)
	punho.Color = mao.Color
	punho.Material = mao.Material
	local deslocamento = P.deslocamento * Vector3.new(if lado == "Right" then 1 else -1, 1, 1)
	punho.CFrame = mao.CFrame * CFrame.new(deslocamento) * GIRO[lado]
	local solda = Instance.new("Weld")
	solda.Part0 = mao
	solda.Part1 = punho
	solda.C0 = CFrame.new(deslocamento) * GIRO[lado]
	solda.Parent = punho
	punho.Parent = mao
	-- a cor da pele pode chegar depois (o visual do boneco é aplicado em seguida)
	mao:GetPropertyChangedSignal("Color"):Connect(function()
		punho.Color = mao.Color
	end)
	return punho
end

local function atualizar(personagem: Model)
	local temTool = personagem:FindFirstChildOfClass("Tool") ~= nil
	for _, lado in { "Right", "Left" } do
		local mao = personagem:FindFirstChild(lado .. "Hand")
		if mao and mao:IsA("BasePart") then
			local punho = colocar(mao, lado)
			if punho then
				punho.Transparency = if temTool then 1 else 0
				mao.Transparency = if temTool then 0 else 1
			end
		end
	end
end

local function aoPersonagem(personagem: Model)
	local pendente = false
	local function agendar()
		if pendente then
			return
		end
		pendente = true
		task.defer(function()
			pendente = false
			if personagem.Parent then
				atualizar(personagem)
			end
		end)
	end
	-- Tool entrando/saindo, ou mão trocada (o visual do boneco troca as partes do corpo)
	personagem.ChildAdded:Connect(function(c)
		if c:IsA("Tool") or c.Name == "RightHand" or c.Name == "LeftHand" then
			agendar()
		end
	end)
	personagem.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") then
			agendar()
		end
	end)
	agendar()
end

function Punhos.iniciar()
	if not ServerStorage:FindFirstChild("Punhos") then
		warn("[Punhos] ServerStorage > Punhos não encontrado: as mãos ficam normais")
		return
	end
	local function aoJogador(player: Player)
		player.CharacterAdded:Connect(aoPersonagem)
		if player.Character then
			aoPersonagem(player.Character)
		end
	end
	Players.PlayerAdded:Connect(aoJogador)
	for _, player in Players:GetPlayers() do
		aoJogador(player)
	end
end

return Punhos
