--[[
	PORTAS DE EMPURRAR (pedido do Felipe, 03/12/2026: "não precisa apertar para abrir as portas, elas se movem
	de acordo com o que o boneco vai empurrando; não atravessa portas como se fosse fantasma")
	- Qualquer porta marcada com a tag "Porta" (CollectionService) — um Model (todas as peças giram juntas)
	  ou uma peça só — vira porta de vai e vem: SÓLIDA (o boneco não atravessa) e gira na dobradiça quando
	  alguém encosta e empurra, para o lado contrário de quem empurra. Sem ninguém empurrando, volta a fechar
	  devagar (sem fechar em cima de ninguém).
	- Como funciona: a cada quadro, para cada boneco perto da porta, calcula o menor giro que tira a folha da
	  porta de cima do boneco (um círculo de Config.Portas.raio em volta dele). A porta fica ancorada (sem
	  física solta, que treme e trava); quem empurra só consegue andar até a porta, e ela vai abrindo na frente.
	- A dobradiça fica numa das pontas da porta (a mais larga das medidas X/Z).
	- Atributos opcionais na porta: "Dobradica" = -1 ou 1 (troca a ponta da dobradiça), "Angulo" = graus máx.
	Para marcar portas novas: CollectionService:AddTag(porta, "Porta").
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local Portas = {}
local TAG = "Porta"

type Porta = {
	modelo: Instance,
	dobradica: CFrame, -- X local = da dobradiça para a ponta solta (porta fechada)
	largura: number,
	altura: number,
	maximo: number, -- radianos
	angulo: number, -- radianos (atual)
	relativos: { [BasePart]: CFrame },
}
local portas: { Porta } = {}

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

local function preparar(porta: Instance)
	if porta:GetAttribute("PortaPronta") then
		return
	end
	local partes = partesDa(porta)
	if #partes == 0 then
		return
	end
	porta:SetAttribute("PortaPronta", true)
	-- tira o "E" antigo, se a porta já tinha
	for _, d in porta:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "PromptPorta" then
			d:Destroy()
		end
	end
	local cf, tam
	if porta:IsA("Model") then
		cf, tam = porta:GetBoundingBox()
	else
		cf, tam = (porta :: BasePart).CFrame, (porta :: BasePart).Size
	end
	local largEmX = tam.X >= tam.Z
	local meia = (if largEmX then tam.X else tam.Z) / 2
	local eixo = if largEmX then cf.RightVector else cf.LookVector
	local ponta = porta:GetAttribute("Dobradica")
	if not ponta then
		ponta = -1
		-- porta dupla (duas folhas marcadas no mesmo modelo): a dobradiça fica na ponta de FORA de cada folha
		local pai = porta.Parent
		local irmas = 0
		if pai and pai:IsA("Model") then
			for _, f in pai:GetChildren() do
				if CollectionService:HasTag(f, TAG) then
					irmas += 1
				end
			end
		end
		if irmas >= 2 and pai and pai:IsA("Model") then
			local centroPar = pai:GetBoundingBox().Position
			local a = (cf.Position + eixo * meia - centroPar).Magnitude
			local b = (cf.Position - eixo * meia - centroPar).Magnitude
			ponta = if a > b then 1 else -1
		end
	end
	local posDobradica = cf.Position + eixo * meia * ponta
	local paraPonta = (cf.Position - posDobradica) * Vector3.new(1, 0, 1)
	if paraPonta.Magnitude < 0.1 then
		return
	end
	local dobradica = CFrame.fromMatrix(posDobradica, paraPonta.Unit, Vector3.yAxis)
	local relativos = {}
	for _, p in partes do
		p.Anchored = true
		p.CanCollide = true -- porta sólida: não dá para atravessar
		relativos[p] = dobradica:ToObjectSpace(p.CFrame)
	end
	table.insert(portas, {
		modelo = porta,
		dobradica = dobradica,
		largura = meia * 2,
		altura = tam.Y,
		maximo = math.rad(porta:GetAttribute("Angulo") or Config.Portas.angulo),
		angulo = 0,
		relativos = relativos,
	})
end

local function aplicar(p: Porta)
	local giro = p.dobradica * CFrame.Angles(0, p.angulo, 0)
	for parte, rel in p.relativos do
		parte.CFrame = giro * rel
	end
end

-- bonecos vivos (e NPCs não contam): { posição da cintura }
local function bonecos(): { Vector3 }
	local t = {}
	for _, pl in Players:GetPlayers() do
		local c = pl.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			table.insert(t, (r :: BasePart).Position)
		end
	end
	return t
end

local function passo(dt: number)
	if #portas == 0 then
		return
	end
	local K = Config.Portas
	local corpos = bonecos()
	for i = #portas, 1, -1 do
		local p = portas[i]
		if not p.modelo.Parent then
			table.remove(portas, i)
			continue
		end
		local alvo = p.angulo
		-- sem ninguém empurrando, a porta volta a fechar devagar
		local volta = math.rad(K.volta) * dt
		if alvo > 0 then
			alvo = math.max(0, alvo - volta)
		elseif alvo < 0 then
			alvo = math.min(0, alvo + volta)
		end
		local empurrou = false
		for _, pos in corpos do
			local rel = p.dobradica:PointToObjectSpace(pos)
			if math.abs(rel.Y) <= p.altura / 2 + 3 then
				local x, z = rel.X, rel.Z
				local dist = math.sqrt(x * x + z * z)
				if dist < p.largura + K.raio and dist > 0.3 then
					-- ângulo do boneco visto da dobradiça (mesma conta do giro da porta)
					local phi = math.atan2(-z, x)
					local meiaFolga = math.asin(math.min(1, K.raio / dist))
					if math.abs(alvo - phi) < meiaFolga then
						-- a porta está em cima do boneco: gira para longe dele
						if phi >= p.angulo then
							alvo = phi - meiaFolga
						else
							alvo = phi + meiaFolga
						end
						empurrou = true
					end
				end
			end
		end
		alvo = math.clamp(alvo, -p.maximo, p.maximo)
		if empurrou then
			-- não deixa pular de um lado para o outro de uma vez (porta não "teleporta")
			local maxPasso = math.rad(K.velocidadeMax) * dt
			alvo = p.angulo + math.clamp(alvo - p.angulo, -maxPasso, maxPasso)
		end
		if math.abs(alvo - p.angulo) > 1e-4 then
			p.angulo = alvo
			aplicar(p)
		end
	end
end

function Portas.iniciar()
	for _, p in CollectionService:GetTagged(TAG) do
		task.spawn(preparar, p)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(preparar)
	RunService.Heartbeat:Connect(passo)
	print(("[Portas] %d portas de empurrar prontas."):format(#CollectionService:GetTagged(TAG)))
end

return Portas
