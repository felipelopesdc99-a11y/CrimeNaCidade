--[[
	LIMITES DO MAPA (pedido do Felipe, 04/12/2026: "faça uma proteção ao redor do mapa para os players não caírem").
	1) PAREDES INVISÍVEIS em volta de tudo que tem chão: a cidade (chão de ±700) e o Bairro Nobre (a leste,
	   ReplicatedStorage/BairroNobre.lua `area`). Sem colisão com bala/câmera (CanQuery = false), só seguram o boneco
	   e os carros. Vão de bem abaixo do chão até bem alto (ninguém pula por cima).
	2) REDE DE SEGURANÇA: guarda o último ponto em que cada jogador estava pisando em chão firme. Se ele cair abaixo
	   de ALTURA_QUEDA (buraco no mapa, bug de física, carro que capotou para fora), volta para lá — e o carro junto,
	   se estiver dirigindo.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AntiCheat = require(game:GetService("ServerScriptService").Servicos.AntiCheat)

local MEIO_CIDADE = 700 -- metade do workspace.Chao (1400 × 1400)
local ALTURA = 600 -- altura das paredes
local BASE = -60 -- de onde elas começam (abaixo do chão)
local ESPESSURA = 4
local ALTURA_QUEDA = -40 -- abaixo disso o jogador é devolvido (o fundo do lago é mais alto que isso)
local INTERVALO = 0.25

local Bairro = require(ReplicatedStorage:WaitForChild("BairroNobre"))
local bx0, bx1, bz0, bz1 = Bairro.area[1], Bairro.area[2], Bairro.area[3], Bairro.area[4]
local C = MEIO_CIDADE

-- segmentos {x0, z0, x1, z1, foraX, foraZ} do contorno (cidade + Bairro Nobre colado no lado leste);
-- fora = para que lado a parede fica (do lado de FORA da linha, para não comer o chão de dentro)
local SEGMENTOS = {
	{ -C, -C, C, -C, 0, -1 }, -- norte
	{ -C, C, C, C, 0, 1 }, -- sul
	{ -C, -C, -C, C, -1, 0 }, -- oeste
	{ C, -C, C, bz0, 1, 0 }, -- leste da cidade, acima do Bairro Nobre
	{ C, bz1, C, C, 1, 0 }, -- leste da cidade, abaixo do Bairro Nobre
	{ C, bz0, bx1, bz0, 0, -1 }, -- lados do Bairro Nobre
	{ C, bz1, bx1, bz1, 0, 1 },
	{ bx1, bz0, bx1, bz1, 1, 0 }, -- fundo do Bairro Nobre
}

local function montarParedes()
	local velha = workspace:FindFirstChild("LimitesMapa")
	if velha then
		velha:Destroy()
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "LimitesMapa"
	for i, s in SEGMENTOS do
		local a, b = Vector3.new(s[1], 0, s[2]), Vector3.new(s[3], 0, s[4])
		local comprimento = (b - a).Magnitude + ESPESSURA * 2
		local meio = (a + b) / 2
		local p = Instance.new("Part")
		p.Name = "Parede" .. i
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = false -- balas, câmera e raios de chão passam
		p.CanTouch = false
		p.Transparency = 1
		p.CastShadow = false
		p.Size = Vector3.new(ESPESSURA, ALTURA, comprimento)
		local dir = (b - a).Unit
		local fora = Vector3.new(s[5], 0, s[6])
		local centro = meio + fora * (ESPESSURA / 2) + Vector3.new(0, BASE + ALTURA / 2, 0)
		p.CFrame = CFrame.lookAt(centro, centro + dir)
		p.Parent = pasta
	end
	pasta.Parent = workspace
	return #SEGMENTOS
end

-- REDE DE SEGURANÇA -------------------------------------------------------------------------
local ultimoChao: { [Player]: CFrame } = {}

local function modeloDoVeiculo(seat: Instance): Model?
	local pastaRua = workspace:FindFirstChild("Veiculos")
	local m = seat
	while m and m.Parent and m.Parent ~= pastaRua and m.Parent ~= workspace do
		m = m.Parent
	end
	if m and m:IsA("Model") and m.Parent == pastaRua then
		return m
	end
	return nil
end

local function devolver(player: Player, char: Model, hum: Humanoid, raiz: BasePart)
	local alvo = ultimoChao[player]
	if not alvo then
		local spawn = workspace:FindFirstChild("SpawnLadroes", true)
		alvo = if spawn and spawn:IsA("BasePart") then spawn.CFrame else CFrame.new(0, 5, 0)
	end
	alvo = alvo + Vector3.new(0, 4, 0)
	AntiCheat.liberar(player, 3)
	local seat = hum.SeatPart
	local carro = seat and modeloDoVeiculo(seat)
	if carro then
		carro:PivotTo(CFrame.new(alvo.Position + Vector3.new(0, 3, 0)) * alvo.Rotation)
		for _, d in carro:GetDescendants() do
			if d:IsA("BasePart") then
				d.AssemblyLinearVelocity = Vector3.zero
				d.AssemblyAngularVelocity = Vector3.zero
			end
		end
	else
		char:PivotTo(alvo)
		raiz.AssemblyLinearVelocity = Vector3.zero
		raiz.AssemblyAngularVelocity = Vector3.zero
	end
	warn(("[Limites] %s caiu do mapa e voltou para %s"):format(player.Name, tostring(alvo.Position)))
end

local function vigiar()
	while true do
		task.wait(INTERVALO)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not (hum and raiz) or hum.Health <= 0 then
				continue
			end
			local y = raiz.Position.Y
			if y < ALTURA_QUEDA then
				devolver(player, char, hum, raiz)
			elseif
				y > -5
				and hum.FloorMaterial ~= Enum.Material.Air
				and hum.FloorMaterial ~= Enum.Material.Water
				and not hum.SeatPart
			then
				ultimoChao[player] = CFrame.new(raiz.Position) * (raiz.CFrame - raiz.Position)
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	ultimoChao[player] = nil
end)

local n = montarParedes()
task.spawn(vigiar)
print(("[Limites] %d paredes invisíveis na borda do mapa; rede de segurança abaixo de y = %d."):format(n, ALTURA_QUEDA))
