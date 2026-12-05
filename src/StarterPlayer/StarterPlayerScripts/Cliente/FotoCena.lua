--[[
	📸 FOTO DO FLAGRA desenhada de novo a partir da CENA (Cliente/Flagra.lua guarda; Sistemas/Flagra.lua salva).
	A cena = câmera (posição + direção), campo de visão, hora do dia e quem aparecia (posição, giro e visual).
	Aqui a gente copia para uma ViewportFrame as peças do SEU mapa que ficam na frente daquela câmera (a cidade é a
	mesma em todo servidor) e pede ao servidor os bonecos de quem aparecia (o servidor monta com o visual salvo na foto).
	Assim qualquer jogador, em qualquer servidor, vê a foto — mesmo sem o print de verdade (que só sobe com o jogo publicado).

	FotoCena.montar(vp, cena) → monta na ViewportFrame (apaga o que tinha). Devolve quando terminar.
	Não entra: Terreno (lago e montanhas), carros e bonecos que estavam passando (só quem a foto guardou).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local F = Config.Flagra
local FotoCena = {}

-- peças paradas do mapa (lista refeita a cada minuto)
local pecas: { BasePart } = {}
local listaEm = -math.huge

local function deBoneco(p: Instance): boolean
	local m = p:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then
			return true
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function atualizarLista()
	if os.clock() - listaEm < 60 then
		return
	end
	listaEm = os.clock()
	pecas = {}
	local n = 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Anchored and d.Transparency < 0.95 and not d:IsA("Terrain") then
			if not deBoneco(d) then
				table.insert(pecas, d)
			end
		end
		n += 1
		if n % 20000 == 0 then
			task.wait()
		end
	end
end

-- luz e céu pela hora do dia (a ViewportFrame não tem sol nem céu de verdade)
local function luz(vp: ViewportFrame, hora: number)
	local dia = hora > 6.2 and hora < 18.2
	local crepusculo = (hora > 5.6 and hora < 7.2) or (hora > 17.2 and hora < 18.8)
	if crepusculo then
		vp.Ambient = Color3.fromRGB(150, 120, 110)
		vp.LightColor = Color3.fromRGB(255, 190, 140)
		vp.BackgroundColor3 = Color3.fromRGB(240, 150, 100)
	elseif dia then
		vp.Ambient = Color3.fromRGB(150, 152, 160)
		vp.LightColor = Color3.fromRGB(255, 250, 240)
		vp.BackgroundColor3 = Color3.fromRGB(150, 190, 230)
	else
		vp.Ambient = Color3.fromRGB(70, 76, 105)
		vp.LightColor = Color3.fromRGB(110, 120, 170)
		vp.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
	end
	-- sol: nasce no leste, se põe no oeste
	local a = math.rad((hora - 6) / 12 * 180)
	vp.LightDirection = -Vector3.new(math.cos(a), math.max(0.35, math.sin(a)), 0.3).Unit
	vp.BackgroundTransparency = 0
end

local montando = setmetatable({}, { __mode = "k" }) -- [vp] = número do pedido (pedido novo cancela o velho)

function FotoCena.montar(vp: ViewportFrame, cena)
	montando[vp] = (montando[vp] or 0) + 1
	local meu = montando[vp]
	for _, c in vp:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") then
			c:Destroy()
		end
	end
	if typeof(cena) ~= "table" or typeof(cena.cam) ~= "table" then
		return
	end
	local olho = Vector3.new(cena.cam[1], cena.cam[2], cena.cam[3])
	local frente = Vector3.new(cena.cam[4], cena.cam[5], cena.cam[6])
	if frente.Magnitude < 0.01 then
		return
	end
	frente = frente.Unit
	local cam = Instance.new("Camera")
	cam.FieldOfView = cena.fov or 70
	cam.CFrame = CFrame.lookAt(olho, olho + frente)
	cam.Parent = vp
	vp.CurrentCamera = cam
	luz(vp, cena.hora or 14)

	-- peças do mapa na frente da câmera, as mais perto primeiro
	atualizarLista()
	if montando[vp] ~= meu then
		return
	end
	local raio = F.cena.raio
	local escolhidas = {}
	for _, p in pecas do
		if p.Parent then
			local d = p.Position - olho
			local meio = p.Size.Magnitude / 2
			local dist = d.Magnitude - meio
			if dist < raio and d:Dot(frente) > -meio then
				table.insert(escolhidas, { p, dist })
			end
		end
	end
	table.sort(escolhidas, function(a, b)
		return a[2] < b[2]
	end)
	local maximo = if UI.toque() then F.cena.maxPecasCelular else F.cena.maxPecas
	local mundo = Instance.new("WorldModel")
	mundo.Parent = vp
	for i = 1, math.min(#escolhidas, maximo) do
		local copia = escolhidas[i][1]:Clone()
		for _, c in copia:GetChildren() do
			if c:IsA("BaseScript") or c:IsA("Sound") or c:IsA("ProximityPrompt") or c:IsA("BasePart") or c:IsA("Model") then
				c:Destroy() -- (peças filhas já entram sozinhas na lista)
			end
		end
		copia.Parent = mundo
		if i % 300 == 0 then
			task.wait()
			if montando[vp] ~= meu then
				return
			end
		end
	end

	-- quem aparecia na foto (o servidor monta o boneco com o visual guardado)
	local remoto = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Flagra")
	for _, g in cena.gente or {} do
		task.spawn(function()
			local ok, nome = remoto:InvokeServer("modelo", { u = g.u, e = g.e })
			if not ok or montando[vp] ~= meu then
				return
			end
			local pasta = player:WaitForChild("PlayerGui"):WaitForChild("FlagraModelos", 10)
			local modelo = pasta and pasta:WaitForChild(nome, 10)
			if not modelo or montando[vp] ~= meu then
				return
			end
			local copia = modelo:Clone()
			modelo:Destroy()
			copia:PivotTo(CFrame.new(g.x, g.y, g.z) * CFrame.Angles(0, math.rad(g.r or 0), 0))
			copia.Parent = mundo
		end)
	end
end

return FotoCena
