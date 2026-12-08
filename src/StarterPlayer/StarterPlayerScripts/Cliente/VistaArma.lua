--[[
	VISTA DA ARMA (1ª pessoa) + efeitos de tiro
	- Em 1ª pessoa os braços e a arma de verdade ficam escondidos e aparece uma CÓPIA presa à câmera
	  ("viewmodel", como nos jogos de tiro): as duas mãos seguram a arma (mesmo cálculo de braço da PoseArma).
	- A arma balança ao andar, atrasa um pouco quando você gira a câmera, abaixa ao correr e ao recarregar,
	  sobe ao sacar e dá um coice a cada tiro.
	- BOTÃO DIREITO (segurar) = MIRAR: a arma vai para o meio da tela, a visão aproxima (zoom),
	  o recuo e o espalhamento diminuem e você anda mais devagar. No celular: botão 🎯.
	- Clarão no cano, luz, som do tiro, cápsula voando e marcador de acerto (X) confirmado pelo servidor.
	- Manda ao servidor para onde você mira (cima/baixo): os outros veem seu tronco e arma inclinarem.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PoseArma = require(ReplicatedStorage:WaitForChild("PoseArma"))
local UI = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)
local EfeitosTiro = require(script.Parent.EfeitosTiro)

local player = Players.LocalPlayer
local VistaArma = {}

local kVista = 1 -- escala da arma copiada (montar): normaliza o tamanho de cada modelo
local FINO_PADRAO = 0.75 -- grossura dos braços copiados (1 = igual ao boneco). Era 0,55; mais grosso no estilo tático
local BRACOS = { "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand" }

local remotes
local ferramenta: Tool? = nil
local info = nil
local vista: Model? = nil
local partes = {}
local armaVista: BasePart? = nil
local pecasExtras = {} -- acessórios da arma (mira, silenciador...) copiados: { parte, rel }
local luneta: Frame? = nil
local relModelo = CFrame.identity
local canoLocal = Vector3.new(0, 0, -1)
local miraLocal = Vector3.new(0, 0.4, 0)
local traseiraArma, topoArma = 0.5, 0.4 -- até onde a arma vai para trás e para cima do cabo (para mirar sem tapar)
local apoioLocal = CFrame.identity
local gripLocal = CFrame.identity
local geoD, geoE = nil, nil
local caboAtual: CFrame? = nil

local mirandoBotao = false
local mirandoToque = false
local mirando = false
local miraDesde = 0 -- os.clock() de quando começou a mirar (quickscope)
local tMira, tSacar, tRecarga, tCorrida = 0, 0, 0, 0
local chuteZ, chuteRot, chuteRoll = 0, 0, 0
-- MOLAS (estilo dos jogos de tiro do Roblox): a arma atrasa ao girar a câmera, passa um pouco do ponto e volta;
-- inclina andando de lado; sobe caindo e afunda ao pousar
local swayRot, swayRotV = Vector3.zero, Vector3.zero -- (cima/baixo, lado, inclinação)
local swayPos, swayPosV = Vector3.zero, Vector3.zero
local tParede = 0 -- 0..1: encostado na parede a arma recua e abaixa
local relogio = 0 -- respiração
local ferrolhoInicio, ferrolho = -100, nil -- AWP: puxa o ferrolho depois de cada tiro
local paramsParede = RaycastParams.new()
paramsParede.FilterType = Enum.RaycastFilterType.Exclude
paramsParede.RespectCanCollide = true
local passo = 0
local ultimaRot: CFrame? = nil
local ultimoPitch, ultimoEnvio = 0, 0
local ultimoYaw = 0

local function suave(atual: number, alvo: number, velocidade: number, dt: number): number
	return atual + (alvo - atual) * math.min(1, dt * velocidade)
end

-- mola amortecida (k = força, amort = freio); em passos pequenos para ficar igual em qualquer FPS
local function mola(x: Vector3, v: Vector3, alvo: Vector3, dt: number, k: number, amort: number): (Vector3, Vector3)
	local n = math.clamp(math.ceil(dt * 120), 1, 8)
	local h = dt / n
	for _ = 1, n do
		v += (alvo - x) * k * h
		v *= math.exp(-amort * h)
		x += v * h
	end
	return x, v
end

-- AWP: está puxando o ferrolho? (não dá para mirar nem atirar até acabar)
local function ferrolhando(): boolean
	return ferrolho ~= nil and os.clock() - ferrolhoInicio < ferrolho.atraso + ferrolho.tempo
end

-- BRAÇO "DE JOGO DE TIRO" (Config.Mira.bracoEstilizado): no lugar dos blocos do braço, manga redonda (cilindro)
-- com cotovelo. As peças do braço copiadas continuam fazendo a conta (IK) mas ficam invisíveis; cada enfeite segue o
-- seu segmento a cada quadro. A mão continua a cópia do boneco, com a cor da luva.
local enfeites = {} -- { parte, segmento, rel }
local function enfeitarBracos(modelo: Model)
	table.clear(enfeites)
	local E = Config.Mira.bracoEstilizado
	if not E then
		return
	end
	local mangas = Config.Mira.mangas or { cor = Color3.fromRGB(58, 62, 52) }
	local function nova(nome: string, forma: Enum.PartType, tam: Vector3, cor: Color3, segmento: BasePart, rel: CFrame): Part
		local p = Instance.new("Part")
		p.Name = nome
		p.Shape = forma
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = modelo
		table.insert(enfeites, { p, segmento, rel })
		return p
	end
	local deitado = CFrame.Angles(0, 0, math.rad(90)) -- o cilindro do Roblox é deitado (eixo X): fica ao longo do Y do segmento
	for _, lado in { "Right", "Left" } do
		local braco, ante = partes[lado .. "UpperArm"], partes[lado .. "LowerArm"]
		local gB, gA = E.braco or 0.5, E.antebraco or 0.42
		local L1, L2 = braco.Size.Y, ante.Size.Y
		nova("Manga", Enum.PartType.Cylinder, Vector3.new(L1 * 1.05, gB, gB), mangas.cor, braco, deitado)
		nova("Cotovelo", Enum.PartType.Ball, Vector3.one * gB * 0.98, mangas.cor, braco, CFrame.new(0, -L1 / 2, 0))
		nova("Antebraco", Enum.PartType.Cylinder, Vector3.new(L2 * 0.92, gA, gA), mangas.cor, ante, CFrame.new(0, L2 * 0.04, 0) * deitado)
	end
	-- LUVA COM DEDOS (Config.Mira.luva, 04/12/2026, pedido "mãos parecendo de boneco"): no lugar do bloco da mão,
	-- costas da mão + 4 dedos dobrados (3 falanges) + polegar, todos FECHADOS em volta do que a mão segura.
	-- Espaço da mão (direita; a esquerda é o espelho em X): centro = GripAttachment (o ponto que segura),
	-- +X = lado de fora (costas da mão), −Y = para a frente da arma (dedos), +Z = para baixo (indicador em −Z, mínimo em +Z).
	-- `rx`/`ry` = meia grossura / meia profundidade do que é segurado (cabo, carregador, guarda-mão).
	local L = Config.Mira.luva
	local luvas = Config.Mira.luvas
	local corLuva = if luvas then luvas.cor else Color3.fromRGB(38, 38, 40)
	local matLuva = if luvas then (luvas.material or Enum.Material.SmoothPlastic) else Enum.Material.SmoothPlastic
	local function segmento(mao: BasePart, a: Vector3, b: Vector3, r: number, ponta: boolean?)
		local d = b - a
		if d.Magnitude < 0.005 then
			return
		end
		-- cilindro do Roblox é deitado no eixo X: põe o X ao longo do osso
		local eixo = d.Unit
		local cima = if math.abs(eixo.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
		local z = eixo:Cross(cima).Unit
		local y = z:Cross(eixo).Unit
		nova("Dedo", Enum.PartType.Cylinder, Vector3.new(d.Magnitude, r * 2, r * 2), corLuva, mao, CFrame.fromMatrix((a + b) / 2, eixo, y, z))
			.Material = matLuva
		nova("Junta", Enum.PartType.Ball, Vector3.one * r * (if ponta then 1.6 else 1.95), corLuva, mao, CFrame.new(b)).Material = matLuva
	end
	local function luva(lado: string, g, raio)
		local mao = partes[lado .. "Hand"]
		if not (mao and g) then
			return
		end
		local sx = if lado == "Left" then -1 else 1
		local c0 = g.cG.Position
		local function V(x: number, y: number, z: number): Vector3
			return c0 + Vector3.new(x * sx, y, z)
		end
		local rx, ry = raio[1], raio[2]
		local esp, r = L.espacoDedos, L.dedo
		-- costas da mão: dos nós dos dedos até o pulso (o pulso de verdade fica atrás do cabo, onde o antebraço encosta)
		local punho = g.cW - c0 -- pulso em relação ao centro (vem da mão copiada; a esquerda já é espelhada)
		local K0 = V(rx + r * 1.1, -0.02, 0)
		local W = c0 + Vector3.new(punho.X * 0.4 + sx * 0.03, punho.Y, punho.Z * 0.6)
		local eixo = (W - K0).Unit
		local zz = Vector3.zAxis - eixo * eixo:Dot(Vector3.zAxis)
		zz = zz.Unit
		local xx = eixo:Cross(zz)
		local largura = esp * 4 + 0.01
		-- miolo da mão (mais fino) + um "osso" redondo por dedo, do pulso até o nó: dá o relevo das costas da mão
		nova("Palma", Enum.PartType.Block, Vector3.new(L.grossuraPalma * 0.7, (W - K0).Magnitude, largura - 0.04), corLuva, mao,
			CFrame.fromMatrix((K0 + W) / 2, xx, eixo, zz)).Material = matLuva
		for i = 0, 3 do
			local z = (i - 1.5) * esp
			local rr = r * (if i == 3 then 0.88 else 1)
			segmento(mao, W + zz * z * 0.55, V(rx + rr, -0.03, z), L.grossuraPalma * 0.5)
		end
		-- punho da luva (dobra no pulso)
		nova("Punho", Enum.PartType.Cylinder, Vector3.new(0.12, largura * 0.95, largura * 0.95), corLuva, mao,
			CFrame.fromMatrix(W, eixo, xx, zz)).Material = matLuva
		-- dedos: indicador (i = 0, em cima) até o mínimo (i = 3, menor e mais fino)
		for i = 0, 3 do
			local z = (i - 1.5) * esp
			local k = if i == 3 then 0.82 elseif i == 0 then 0.95 else 1
			local rr = r * (if i == 3 then 0.88 else 1)
			local K = V(rx + rr, -0.03, z)
			local P1 = V(rx * 0.85 + rr * 0.6, -ry - rr * 0.9 * k, z)
			local P2 = V(-rx * 0.3, -ry * 0.8 * k - rr * 0.15, z)
			local T = V(-rx - rr * 0.15, -ry * 0.3 * k, z) -- a ponta encosta no lado do cabo (não sobra para fora)
			segmento(mao, K, P1, rr)
			segmento(mao, P1, P2, rr * 0.96)
			segmento(mao, P2, T, rr * 0.9, true)
		end
		-- polegar: sai da base da mão (lado do indicador), dá a volta por trás do cabo e deita do outro lado
		local zt = -esp * 1.5 - r * 0.6
		local A = V(rx * 0.6 + 0.04, 0.17, zt + 0.06)
		local B = V(-rx * 0.4, ry * 0.45 + 0.04, zt - 0.01)
		local T = V(-rx - r * 0.9, -ry * 0.35, zt)
		segmento(mao, A, B, r * 1.15)
		segmento(mao, B, T, r * 1.05, true)
	end
	if L then
		luva("Right", geoD, info.pegaRaio or L.raio)
		luva("Left", geoE, info.apoioRaio or L.raio)
		for _, c in partes do
			c.Transparency = 1
		end
	else
		-- as mãos continuam as cópias do boneco (com a cor da luva)
		for nome, c in partes do
			if not nome:find("Hand") then
				c.Transparency = 1
			end
		end
	end
end

local function moverEnfeites()
	for _, e in enfeites do
		e[1].CFrame = e[2].CFrame * e[3]
	end
end

-- CÓPIA DOS BRAÇOS E DA ARMA ---------------------------------------------------------------
local function limpar()
	if vista then
		vista:Destroy()
	end
	vista, armaVista, geoD, geoE, caboAtual = nil, nil, nil, nil, nil
	table.clear(pecasExtras)
	if luneta then
		luneta.Visible = false
	end
	table.clear(partes)
	table.clear(enfeites)
	PoseArma.ocultarLocal = false
	player:SetAttribute("VistaArma", false)
end

local function copiar(p: BasePart): BasePart
	local c = p:Clone()
	for _, d in c:GetChildren() do
		if not (d:IsA("Attachment") or d:IsA("SurfaceAppearance") or d:IsA("SpecialMesh")) then
			d:Destroy()
		end
	end
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.Massless = true
	c.LocalTransparencyModifier = 0
	return c
end

local function geometria(lado: string)
	local braco, antebraco, mao = partes[lado .. "UpperArm"], partes[lado .. "LowerArm"], partes[lado .. "Hand"]
	local function at(p: Instance, nome: string): CFrame?
		local a = p:FindFirstChild(nome)
		return if a and a:IsA("Attachment") then a.CFrame else nil
	end
	local aS, aE = at(braco, lado .. "ShoulderRigAttachment"), at(braco, lado .. "ElbowRigAttachment")
	local bE, bW = at(antebraco, lado .. "ElbowRigAttachment"), at(antebraco, lado .. "WristRigAttachment")
	local cW, cG = at(mao, lado .. "WristRigAttachment"), at(mao, lado .. "GripAttachment")
	if not (aS and aE and bE and bW and cW and cG) then
		return nil
	end
	return {
		aS = aS.Position, aE = aE.Position, bE = bE.Position, bW = bW.Position, cW = cW.Position, cG = cG,
		alcance = (aE.Position - aS.Position).Magnitude + (bW.Position - bE.Position).Magnitude,
	}
end

local function montar(): boolean
	limpar()
	local personagem = player.Character
	local handle = ferramenta and ferramenta:FindFirstChild("Handle")
	if not personagem or not handle or not handle:IsA("BasePart") then
		return false
	end
	local modelo = Instance.new("Model")
	modelo.Name = "VistaArma"
	for _, nome in BRACOS do
		local p = personagem:FindFirstChild(nome)
		if not (p and p:IsA("BasePart")) then
			return false -- boneco R6: fica com o corpo normal
		end
		local c = copiar(p)
		if nome == "RightHand" or nome == "LeftHand" then
			c.Transparency = 0 -- de mãos vazias o Punhos.lua deixa a mão invisível (punho cerrado no lugar): a cópia sempre aparece
			-- LUVAS táticas (Config.Mira.luvas): a mão de bloco do boneco fica feia de perto; luva escura e um pouco menor
			local luvas = Config.Mira.luvas
			if luvas then
				for _, d in c:GetChildren() do
					if d:IsA("SurfaceAppearance") then
						d:Destroy()
					end
				end
				if c:IsA("MeshPart") then
					pcall(function()
						(c :: any).TextureID = ""
					end)
				end
				c.Color = luvas.cor
				c.Material = luvas.material or Enum.Material.Fabric
				local k = luvas.escala or 1
				c.Size *= k
				for _, at in c:GetChildren() do
					if at:IsA("Attachment") then
						at.Position *= k
					end
				end
			end
		end
		-- braços mais finos na visão em 1ª pessoa (o braço do boneco é grosso e taparia a tela)
		local FINO = Config.Mira.grossuraBracos or FINO_PADRAO
		c.Size = Vector3.new(c.Size.X * FINO, c.Size.Y, c.Size.Z * FINO)
		for _, a in c:GetChildren() do
			if a:IsA("Attachment") then
				a.Position = Vector3.new(a.Position.X * FINO, a.Position.Y, a.Position.Z * FINO)
			end
		end
		c.Parent = modelo
		partes[nome] = c
	end
	geoD, geoE = geometria("Right"), geometria("Left")
	if not geoD or not geoE then
		table.clear(partes)
		return false
	end
	-- MANGAS (Config.Mira.mangas): braços copiados numa cor só, como jaqueta tática (fica bonito com as luvas);
	-- sem `mangas`, a camisa do boneco aparece nos braços (o Roblox veste peças com esses nomes se houver um Humanoid)
	local mangas = Config.Mira.mangas
	if mangas then
		for _, nome in { "RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm" } do
			local c = partes[nome]
			for _, d in c:GetChildren() do
				if d:IsA("SurfaceAppearance") then
					d:Destroy()
				end
			end
			if c:IsA("MeshPart") then
				pcall(function()
					(c :: any).TextureID = ""
				end)
			end
			c.Color = mangas.cor
			c.Material = mangas.material or Enum.Material.Fabric
		end
	end
	local camisa = if mangas then nil else personagem:FindFirstChildOfClass("Shirt")
	if camisa then
		local h = Instance.new("Humanoid")
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.RequiresNeck = false
		h.BreakJointsOnDeath = false
		h.Parent = modelo
		camisa:Clone().Parent = modelo
	end

	local fonte = ferramenta:FindFirstChild("Modelo")
	if not (fonte and fonte:IsA("BasePart")) then
		fonte = handle
	end
	-- a arma da visão é uma cópia em ESCALA PRÓPRIA (só você vê). Cada modelo veio de um tamanho (a sniper e a Desert
	-- Eagle são enormes), então a escala sai do comprimento da arma inteira (coronha até a ponta) para todas do mesmo
	-- tipo ficarem do mesmo tamanho na tela: Config.Mira.tamanhoVista (longa / pistola, em studs) ou `tamanhoVista` na arma.
	-- `vistaMedida = "maior"` na arma: mede o maior lado (estilingue é um "Y" em pé, fino para a frente)
	local zMin, zMax = math.huge, -math.huge
	local minimo, maximo = Vector3.one * math.huge, -Vector3.one * math.huge
	local function medir(p: BasePart)
		local rel = handle.CFrame:ToObjectSpace(p.CFrame)
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local ponto = rel * (p.Size * Vector3.new(sx, sy, sz) / 2)
					zMin, zMax = math.min(zMin, ponto.Z), math.max(zMax, ponto.Z)
					minimo, maximo = minimo:Min(ponto), maximo:Max(ponto)
				end
			end
		end
	end
	medir(fonte :: BasePart)
	for _, pasta in { ferramenta:FindFirstChild("PecasModelo") } do
		for _, p in pasta:GetChildren() do
			if p:IsA("BasePart") then
				medir(p)
			end
		end
	end
	local tamanhos = Config.Mira.tamanhoVista
	local alvo = info.tamanhoVista or (tamanhos and (if (info.apoio or 0) > 0.1 then tamanhos.longa else tamanhos.pistola))
	if info.vistaMedida == "maior" then
		local lados = maximo - minimo
		zMin, zMax = 0, math.max(lados.X, lados.Y, lados.Z)
	end
	local k = if alvo and zMax > zMin then math.clamp(alvo / (zMax - zMin), 0.3, 1.5) else (Config.Mira.escalaVista or 1)
	kVista = k
	local function encolher(cf: CFrame): CFrame
		return CFrame.new(cf.Position * k) * cf.Rotation
	end
	local arma = copiar(fonte :: BasePart)
	arma.Size *= k
	arma.Name = "Arma"
	arma.Transparency = if fonte == handle then 0 else (fonte :: BasePart).Transparency
	arma.Parent = modelo
	armaVista = arma
	relModelo = encolher(handle.CFrame:ToObjectSpace((fonte :: BasePart).CFrame))
	traseiraArma, topoArma = -math.huge, -math.huge
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local canto = relModelo * (arma.Size * Vector3.new(sx, sy, sz) / 2)
				traseiraArma = math.max(traseiraArma, canto.Z)
				topoArma = math.max(topoArma, canto.Y)
			end
		end
	end
	-- acessórios instalados (mira, luneta, silenciador, pente, empunhadura) também aparecem na visão
	for _, pasta in { ferramenta:FindFirstChild("Acessorios"), ferramenta:FindFirstChild("PecasModelo") } do
		for _, p in pasta:GetChildren() do
			if p:IsA("BasePart") then
				local c = copiar(p)
				c.Size *= k
				c.Parent = modelo
				table.insert(pecasExtras, { c, encolher(handle.CFrame:ToObjectSpace(p.CFrame)) })
			end
		end
	end
	local cano = handle:FindFirstChild("Cano")
	canoLocal = (if cano and cano:IsA("Attachment") then cano.Position else Vector3.new(0, 0, -(info.comprimento or 2))) * k
	local mira = handle:FindFirstChild("Mira")
	miraLocal = (if mira and mira:IsA("Attachment") then mira.Position else Vector3.new(0, 0.4, 0)) * k
	apoioLocal = encolher(PoseArma.apoio(ferramenta, info))
	gripLocal = encolher((ferramenta :: Tool).Grip)

	enfeitarBracos(modelo)
	modelo.Parent = workspace.CurrentCamera
	vista = modelo
	PoseArma.ocultarLocal = true
	player:SetAttribute("VistaArma", true)
	return true
end

-- posiciona um braço copiado: mão no lugar "mao", ombro atrás/abaixo da câmera
-- `ancora` = ponto da câmera (embaixo/atrás da tela) para onde o braço aponta saindo do pulso: o ombro fica
-- nessa direção, a 86% do alcance. Assim o antebraço sempre "vem do canto de baixo da tela", como em jogo de tiro
-- (antes a direção era fixa e, com a mão esquerda lá na frente do guarda-mão, o cotovelo ficava no meio da tela).
local function bracoVista(lado: string, g, mao: CFrame, cam: CFrame, ancora: Vector3, polo: Vector3)
	local W = mao * g.cW
	local dir = cam:PointToWorldSpace(ancora) - W -- W = posição do pulso (Vector3)
	local S = W + (if dir.Magnitude > 0.01 then dir.Unit else cam:VectorToWorldSpace(Vector3.new(0, -1, 0.3).Unit)) * g.alcance * 0.86
	local braco, antebraco = PoseArma.braco(S, W, g, cam:VectorToWorldSpace(polo), cam.Rotation)
	partes[lado .. "UpperArm"].CFrame = braco
	partes[lado .. "LowerArm"].CFrame = antebraco
	partes[lado .. "Hand"].CFrame = mao
end

-- EFEITOS ------------------------------------------------------------------------------------
local function efeitoParte(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	return p
end

local function tocar(id: string?, pai: Instance, volume: number, tom: number, duracao: number?, alcance: number?)
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = tom * (0.94 + math.random() * 0.12)
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = alcance or 400
	s.Parent = pai
	s:Play()
	Debris:AddItem(s, duracao or 3)
end

-- clarão e cápsula ficam no módulo EfeitosTiro do Cliente (pedido do Felipe, 05/12/2026; números em Config.EfeitosTiro)
local function clarao(cano: CFrame, escala: number, opcoes)
	EfeitosTiro.clarao(cano, escala, opcoes)
end

-- velocidade de quem segura a arma (a cápsula sai junto com quem está andando/correndo)
local function velocidadeDe(tool: Tool): Vector3?
	local dono = tool.Parent
	local raiz = dono and dono:FindFirstChild("HumanoidRootPart")
	return if raiz and raiz:IsA("BasePart") then raiz.AssemblyLinearVelocity else nil
end

-- cano da arma de alguém no mundo (3ª pessoa / outros jogadores)
local function canoMundo(tool: Tool): CFrame?
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return nil
	end
	local cano = handle:FindFirstChild("Cano")
	return if cano and cano:IsA("Attachment") then cano.WorldCFrame else handle.CFrame
end

-- ponto de onde sai o rastro da bala: o cano da cópia em 1ª pessoa (nil se não está em 1ª pessoa)
function VistaArma.pontoCano(): Vector3?
	if vista and caboAtual then
		return (caboAtual * CFrame.new(canoLocal)).Position
	end
	return nil
end

-- 🎯 do celular: liga/desliga a mira (igual segurar o botão direito). Devolve se ficou mirando.
function VistaArma.alternarMiraToque(): boolean
	mirandoToque = not mirandoToque
	return mirandoToque
end

function VistaArma.mirandoToque(): boolean
	return mirandoToque
end

function VistaArma.mirando(): boolean
	return mirando
end

-- há quanto tempo está mirando (quickscope); grande se não está
function VistaArma.tempoMirando(): number
	return if mirando then os.clock() - miraDesde else math.huge
end

function VistaArma.ferrolhando(): boolean
	return ferrolhando()
end

-- o MEU tiro (chamado pelo ArmasCliente na hora do clique)
function VistaArma.disparou(tool: Tool, dados)
	local escala = if dados.projeteis > 1 then 1.4 else (if dados.automatica then 0.9 else 1)
	local fator = if mirando then 0.5 else 1
	chuteZ += 0.14 * (dados.chute or 1) * fator
	chuteRot += 0.06 * (dados.chute or 1) * fator
	chuteRoll += (math.random() * 2 - 1) * 0.05 * (dados.chute or 1) * fator -- cada tiro torce a arma um pouco
	local cano, paiSom
	-- janela de ejeção (de onde sai a cápsula), na cópia da 1ª pessoa ou na arma de verdade
	local function ejetorAgora(): CFrame?
		if vista and caboAtual and armaVista then
			return caboAtual * CFrame.new(0.12, miraLocal.Y * 0.6, -0.2)
		end
		local handle = tool:FindFirstChild("Handle")
		return handle and (handle :: BasePart).CFrame * CFrame.new(0.12, miraLocal.Y * 0.6, -0.2)
	end
	if vista and caboAtual and armaVista then
		cano = caboAtual * CFrame.new(canoLocal)
		paiSom = armaVista
	else
		cano = canoMundo(tool)
		paiSom = tool:FindFirstChild("Handle")
	end
	local silenciado = tool:GetAttribute("Silenciador") == true
	if cano and not silenciado and not dados.semClarao then
		-- em 1ª pessoa mirando a fumaça ficaria na frente do olho
		clarao(cano, escala, { mirando = mirando, semFumaca = mirando and vista ~= nil })
	end
	-- arma de ferrolho: a cápsula só sai quando o ferrolho é puxado
	local esperaCapsula = if dados.ferrolho then dados.ferrolho.atraso + dados.ferrolho.tempo * 0.35 else 0
	task.delay(esperaCapsula, function()
		local ejetor = if tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid") then ejetorAgora() else nil
		if ejetor then
			EfeitosTiro.capsula(ejetor, dados, velocidadeDe(tool), player)
		end
	end)
	if paiSom then
		local S = Config.Acessorios.Silenciador
		tocar(dados.som, paiSom, (dados.volume or 0.6) * (if silenciado then S.volume else 1), (dados.tom or 1) * (if silenciado then 1.3 else 1),
			dados.somDuracao, if silenciado then S.alcanceSom else nil)
	end
	-- arma de ferrolho: sai da mira, puxa o ferrolho (som) e volta a mirar se ainda segura o botão direito
	if dados.ferrolho then
		ferrolho = dados.ferrolho
		ferrolhoInicio = os.clock()
		local F = dados.ferrolho
		task.delay(F.atraso, function()
			local pai = (if armaVista and armaVista.Parent then armaVista else nil) or tool:FindFirstChild("Handle")
			if pai then
				tocar(F.som, pai, F.volume or 0.6, F.tom or 1, 2, 60)
			end
		end)
	end
end

-- tiro de OUTRO jogador (chega pelo EfeitoTiro)
function VistaArma.tiroDeOutro(tool: Tool)
	local dados = Config.Armas[tool:GetAttribute("Arma") or ""]
	local cano = canoMundo(tool)
	if not dados or not cano then
		return
	end
	local silenciado = tool:GetAttribute("Silenciador") == true
	if not silenciado and not dados.semClarao then
		clarao(cano, if dados.projeteis > 1 then 1.4 else 1)
	end
	local S = Config.Acessorios.Silenciador
	tocar(dados.som, tool:FindFirstChild("Handle") or tool, (dados.volume or 0.6) * (if silenciado then S.volume else 1),
		(dados.tom or 1) * (if silenciado then 1.3 else 1), dados.somDuracao, if silenciado then S.alcanceSom else nil)
	if dados.ferrolho then
		local F = dados.ferrolho
		task.delay(F.atraso, function()
			local handle = tool:FindFirstChild("Handle")
			if handle then
				tocar(F.som, handle, F.volume or 0.6, F.tom or 1, 2, 60)
			end
		end)
	end
	local camera = workspace.CurrentCamera
	if (camera.CFrame.Position - cano.Position).Magnitude < Config.EfeitosTiro.capsulas.distanciaOutros then
		local esperaCapsula = if dados.ferrolho then dados.ferrolho.atraso + dados.ferrolho.tempo * 0.35 else 0
		task.delay(esperaCapsula, function()
			local agora = canoMundo(tool)
			if agora and tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid") then
				EfeitosTiro.capsula(agora * CFrame.new(0.1, 0.1, (dados.comprimento or 2) * 0.6), dados, velocidadeDe(tool), tool.Parent)
			end
		end)
	end
end

-- MARCADOR DE ACERTO (X em volta da mira) ------------------------------------------------------
local marcador: Frame? = nil
local tracosMarcador = {}
function VistaArma.marcarAcerto(cabeca: boolean, matou: boolean)
	if not marcador then
		return
	end
	local cor = if matou then Color3.fromRGB(255, 60, 60) elseif cabeca then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1)
	for _, t in tracosMarcador do
		t.BackgroundColor3 = cor
		t.BackgroundTransparency = 0
		TweenService:Create(t, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	end
	local tam = if matou then 34 else 26
	marcador.Size = UDim2.fromOffset(tam + 8, tam + 8)
	TweenService:Create(marcador, TweenInfo.new(0.12), { Size = UDim2.fromOffset(tam, tam) }):Play()
	tocar(Config.Mira.somAcerto, workspace.CurrentCamera, 0.6, if cabeca then 1.25 else 1)
	if matou then
		tocar(Config.Mira.somAbate, workspace.CurrentCamera, 0.9, 1)
	end
end

-- NÚMERO DE DANO subindo do ponto acertado (amarelo na cabeça)
function VistaArma.numeroDano(dano: number, ponto: Vector3, cabeca: boolean)
	if dano <= 0 then
		return
	end
	local ancora = efeitoParte()
	ancora.Transparency = 1
	ancora.Size = Vector3.one * 0.1
	ancora.Position = ponto
	ancora.Parent = workspace.CurrentCamera
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(80, 30)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.StudsOffsetWorldSpace = Vector3.new(math.random() * 1.2 - 0.6, 1, 0)
	bb.Parent = ancora
	local txt = UI.texto({
		Size = UDim2.fromScale(1, 1), Text = tostring(dano), TextScaled = true, Font = Enum.Font.GothamBlack,
		TextColor3 = if cabeca then Color3.fromRGB(255, 215, 60) else Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3, Parent = bb,
	})
	TweenService:Create(bb, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 2.2, 0) }):Play()
	TweenService:Create(txt, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(ancora, 0.75)
end

-- IMPACTO: faísca + marca de bala na parede; "sangue" se for um boneco
function VistaArma.impacto(parte: Instance?, ponto: Vector3, normal: Vector3?, marcar: boolean)
	local camera = workspace.CurrentCamera
	if (camera.CFrame.Position - ponto).Magnitude > 250 then
		return
	end
	local modelo = parte and parte:FindFirstAncestorOfClass("Model")
	local boneco = modelo ~= nil and modelo:FindFirstChildOfClass("Humanoid") ~= nil
	local n = normal or (camera.CFrame.Position - ponto).Unit
	for _ = 1, if boneco then 5 else 4 do
		local f = Instance.new("Part")
		f.Size = Vector3.one * (if boneco then 0.14 else 0.08)
		f.Color = if boneco then Color3.fromRGB(150, 15, 15) else Color3.fromRGB(255, 210, 120)
		f.Material = if boneco then Enum.Material.SmoothPlastic else Enum.Material.Neon
		f.CanCollide = false
		f.CanQuery = false
		f.CanTouch = false
		f.CastShadow = false
		f.Position = ponto + n * 0.1
		f.AssemblyLinearVelocity = (n + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)).Unit * (8 + math.random() * 8)
		f.Parent = camera
		Debris:AddItem(f, if boneco then 0.4 else 0.2)
	end
	if marcar and not boneco and parte and parte:IsA("BasePart") and parte.Anchored and normal then
		local marca = efeitoParte()
		marca.Material = Enum.Material.SmoothPlastic
		marca.Color = Color3.fromRGB(25, 25, 25)
		marca.Shape = Enum.PartType.Cylinder
		marca.Size = Vector3.new(0.03, 0.28, 0.28)
		marca.CFrame = CFrame.lookAt(ponto + normal * 0.02, ponto + normal * 2) * CFrame.Angles(0, math.rad(90), 0)
		marca.Parent = camera
		Debris:AddItem(marca, 10)
	end
end

-- LISTA DE ABATES (canto superior direito, embaixo do minimapa)
local listaAbates: Frame? = nil
function VistaArma.abate(matador: string, vitima: string, arma: string, raridade: string?)
	if not listaAbates then
		return
	end
	local eu = NomeJogador.de(player)
	-- nome da arma na cor da raridade (pedido do Felipe, 04/12/2026): comum verde, raro azul, épico roxo,
	-- lendário dourado (`corAbate` em Config.Raridades passa por cima da `cor`); sem raridade = cinza
	local r = raridade and Config.Raridades[raridade]
	local corArma = if r then (r.corAbate or r.cor) else Color3.fromRGB(200, 200, 210)
	local textoArma = ('<font color="#%s">[%s]</font>'):format(corArma:ToHex(), arma)
	local linha = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.fromRGB(15, 15, 20),
		BackgroundTransparency = if matador == eu or vitima == eu then 0.1 else 0.35, Parent = listaAbates,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(0, 6), Parent = linha })
	UI.texto({
		Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), RichText = true, TextScaled = false, TextSize = 13,
		Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
		Text = ('<font color="#ff6060">%s</font>  %s  <font color="#ffffff">%s</font>'):format(matador, textoArma, vitima),
		TextColor3 = Color3.fromRGB(200, 200, 210), Parent = linha,
	})
	task.delay(6, function()
		linha:Destroy()
	end)
	local filhos = {}
	for _, c in listaAbates:GetChildren() do
		if c:IsA("Frame") then
			table.insert(filhos, c)
		end
	end
	if #filhos > 5 then
		filhos[1]:Destroy()
	end
end

-- tela da luneta: círculo transparente com borda preta enorme (UIStroke) + cruz fina
local function criarLuneta(pai: Instance)
	local tela = Instance.new("ScreenGui")
	tela.Name = "Luneta"
	tela.IgnoreGuiInset = true
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 4
	tela.Parent = pai
	local lente = UI.novo("Frame", {
		Size = UDim2.fromScale(0.82, 0.82), SizeConstraint = Enum.SizeConstraint.RelativeYY, Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, Parent = tela,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = lente })
	UI.novo("UIStroke", { Thickness = 3000, Color = Color3.new(0, 0, 0), Parent = lente })
	for _, t in { { UDim2.new(1, 0, 0, 2), UDim2.fromScale(0.5, 0.5) }, { UDim2.new(0, 2, 1, 0), UDim2.fromScale(0.5, 0.5) } } do
		UI.novo("Frame", {
			Size = t[1], Position = t[2], AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = lente,
		})
	end
	UI.novo("Frame", {
		Size = UDim2.fromOffset(5, 5), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 40, 40), BorderSizePixel = 0, Parent = lente,
	})
	luneta = lente
end

local function criarMarcador(pai: Instance)
	local tela = Instance.new("ScreenGui")
	tela.Name = "MarcadorAcerto"
	tela.IgnoreGuiInset = true
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 6
	tela.Parent = pai
	listaAbates = UI.novo("Frame", {
		Name = "Abates", Size = UDim2.fromOffset(300, 160), AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -(Config.Mapa.minimapa + 80), 0, 70), BackgroundTransparency = 1, Parent = tela,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = listaAbates })
	marcador = UI.novo("Frame", {
		Size = UDim2.fromOffset(26, 26), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Parent = tela,
	})
	for i, canto in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local t = UI.novo("Frame", {
			Size = UDim2.fromOffset(9, 2), Position = UDim2.fromScale(canto.X, canto.Y), AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = if i == 1 or i == 4 then 45 else -45, BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1, BorderSizePixel = 0, Parent = marcador,
		})
		table.insert(tracosMarcador, t)
	end
end

-- A CADA QUADRO ----------------------------------------------------------------------------------
local function atualizar(dt: number)
	local camera = workspace.CurrentCamera
	local cam = camera.CFrame
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	PoseArma.personagemLocal = personagem
	PoseArma.pitchLocal = math.asin(math.clamp(cam.LookVector.Y, -1, 1))
	-- para os lados, em relação ao corpo (só usado pilotando: o braço aponta a arma para onde a câmera olha)
	if raiz then
		local rel = (raiz :: BasePart).CFrame:VectorToObjectSpace(cam.LookVector)
		PoseArma.yawLocal = math.atan2(-rel.X, -rel.Z)
	end

	-- arma na mão?
	local tool = personagem and personagem:FindFirstChildOfClass("Tool")
	local dados = tool and Config.Armas[tool:GetAttribute("Arma") or ""]
	if dados and dados.tipo == "branca" then
		dados = nil -- arma branca: sem cópia na câmera (aparece o braço de verdade segurando)
	end
	local armaNaMao = if dados then tool else nil
	if armaNaMao ~= ferramenta then
		ferramenta = armaNaMao
		info = dados
		tSacar = 0
		limpar()
	end

	local vivo = hum ~= nil and hum.Health > 0 and raiz ~= nil
	local dirigindo = vivo and hum.SeatPart ~= nil
	local janela = player:GetAttribute("UIAberta") == true
	local querVista = ferramenta ~= nil and vivo and not dirigindo and Camera.emPrimeiraPessoa()

	-- MIRAR (botão direito / 🎯)
	-- pilotando moto/bicicleta com arma de fogo também mira (Config.TiroVeiculo)
	local mirarAgora = ferramenta ~= nil and vivo and (not dirigindo or Camera.armadoNoVeiculo()) and not janela
		and (mirandoBotao or mirandoToque)
		and not (player:GetAttribute("Rolando") == true) and not ferrolhando()
	if mirarAgora ~= mirando then
		mirando = mirarAgora
		player:SetAttribute("Mirando", mirando)
		if mirando then
			miraDesde = os.clock()
		end
	end
	if info then
		player:SetAttribute("MiraFov", (ferramenta and ferramenta:GetAttribute("ZoomMira")) or info.zoom or 60)
		-- AWP (quickscope): o zoom da luneta abre quase na hora (Cliente/Movimento lê a rapidez)
		player:SetAttribute("MiraRapidez", info.quickscope and info.quickscope.zoom or nil)
	end
	tMira = suave(tMira, if mirando then 1 else 0, 1 / (Config.Mira.tempo * 0.35), dt)

	-- manda a mira (cima/baixo) ao servidor, no máximo 10x por segundo
	-- (pilotando manda também o giro para os lados: os outros veem o braço apontar a arma)
	local yawEnviar = if dirigindo then (PoseArma.yawLocal or 0) else 0
	if ferramenta and os.clock() - ultimoEnvio > 0.1
		and (math.abs(PoseArma.pitchLocal - ultimoPitch) > 0.03 or math.abs(yawEnviar - ultimoYaw) > 0.05) then
		ultimoEnvio = os.clock()
		ultimoPitch = PoseArma.pitchLocal
		ultimoYaw = yawEnviar
		remotes.Mirar:FireServer(ultimoPitch, ultimoYaw)
	end

	if not querVista then
		if vista then
			limpar()
		end
		ultimaRot = nil
		return
	end
	if not vista and not montar() then
		return
	end

	local vel = (raiz :: BasePart).AssemblyLinearVelocity
	local velPlano = vel * Vector3.new(1, 0, 1)
	local velCam = cam:VectorToObjectSpace(velPlano) -- X = andando de lado, Z = frente/trás
	local noChao = hum.FloorMaterial ~= Enum.Material.Air
	local fatorMira = 1 - 0.7 * tMira

	-- MOLA DE GIRO: girando a câmera a arma atrasa (e passa um pouco do ponto ao parar); de lado ela inclina
	local giro = if ultimaRot then ultimaRot:ToObjectSpace(cam.Rotation) else CFrame.identity
	ultimaRot = cam.Rotation
	local gx, gy = giro:ToEulerAnglesYXZ()
	local lado = math.clamp(velCam.X / 16, -1.3, 1.3)
	local alvoRot = Vector3.new(
		math.clamp(-gx / math.max(dt, 1e-3) * 0.012, -0.12, 0.12),
		math.clamp(-gy / math.max(dt, 1e-3) * 0.012, -0.12, 0.12),
		-lado * 0.07
	) * fatorMira
	swayRot, swayRotV = mola(swayRot, swayRotV, alvoRot, dt, 170, 12)
	-- MOLA DE POSIÇÃO: de lado a arma vai um pouco para o outro lado; caindo ela sobe, ao pousar afunda
	local alvoPos = Vector3.new(-lado * 0.035, math.clamp(-vel.Y * 0.004, -0.08, 0.12), 0) * fatorMira
	swayPos, swayPosV = mola(swayPos, swayPosV, alvoPos, dt, 110, 8)

	-- balanço ao andar
	local rapidez = if noChao then velPlano.Magnitude else 0
	passo += dt * rapidez * 0.55
	local amp = math.min(rapidez / 16, 1.6) * (1 - 0.85 * tMira)
	local balancoAndar = Vector3.new(math.sin(passo) * 0.045 * amp, -math.abs(math.cos(passo)) * 0.04 * amp, 0)

	tSacar = math.min(1, tSacar + dt / 0.28)
	tRecarga = suave(tRecarga, if ferramenta:GetAttribute("Recarregando") then 1 else 0, 10, dt)
	tCorrida = suave(tCorrida, if player:GetAttribute("Correndo") == true and not mirando then 1 else 0, 9, dt)
	chuteZ *= math.exp(-dt * 14)
	chuteRot *= math.exp(-dt * 12)
	chuteRoll *= math.exp(-dt * 10)

	-- PAREDE: se o cano entraria na parede, a arma recua e abaixa
	paramsParede.FilterDescendantsInstances = { personagem :: Model, camera }
	local alcanceArma = (info.comprimento or 2) * kVista + 0.9
	local bate = workspace:Raycast(cam.Position, cam.LookVector * alcanceArma, paramsParede)
	tParede = suave(tParede, if bate then math.clamp((alcanceArma - bate.Distance) / alcanceArma * 1.6, 0, 1) else 0, 12, dt)

	-- FERROLHO (AWP): a arma gira para o lado e desce um pouco enquanto puxa
	local f = 0
	if ferrolho then
		local t = (os.clock() - ferrolhoInicio - ferrolho.atraso) / ferrolho.tempo
		if t > 0 and t < 1 then
			f = math.sin(math.pi * t)
		end
	end

	-- respiração parada (bem leve)
	relogio += dt
	local respira = Vector3.new(math.sin(relogio * 1.3) * 0.006, math.sin(relogio * 2.6) * 0.008, 0)

	local sacar = 1 - (1 - tSacar) ^ 3
	local v = info.vista or { 0.5, -0.6, -1.1 }
	local quadril = Vector3.new(v[1], v[2], v[3])
	-- MIRANDO: com mira holográfica/luneta, o olho fica atrás dela; sem acessório de mira, a arma vai para o meio
	-- mas fica LONGE e um pouco abaixo da cruz (a cruz continua aparecendo), para não tapar a tela
	local olho
	if ferramenta:GetAttribute("MiraTipo") then
		local dist = math.max(info.miraDist or 1, traseiraArma + 0.5)
		olho = Vector3.new(-miraLocal.X, -miraLocal.Y, -dist - miraLocal.Z)
	else
		olho = Vector3.new(-miraLocal.X, -topoArma - 0.1, -(traseiraArma + Config.Mira.distanciaSemOtica))
	end
	local m = tMira * tMira * (3 - 2 * tMira)
	-- Config.Mira.armaParadaMirando (pedido do Felipe, 04/12/2026: "igual CS 100% das vezes"): mirar só aproxima
	-- (o zoom é da Camera.lua) e a arma continua no canto, do mesmo jeito. A luneta continua virando a lente.
	if Config.Mira.armaParadaMirando then
		m = 0
	end
	local pos = quadril:Lerp(olho, m)
		+ balancoAndar
		+ swayPos
		+ Vector3.new(-swayRot.Y * 0.35, swayRot.X * 0.25, 0) -- a mola de giro também desloca
		+ respira * (1 - 0.8 * m)
		+ Vector3.new(-0.12, -0.18, 0.12) * tCorrida
		+ Vector3.new(0, -0.3, 0.05) * tRecarga
		+ Vector3.new(0, -0.8, 0.2) * (1 - sacar)
		+ Vector3.new(0, -0.12, 0.55) * tParede
		+ Vector3.new(-0.06, -0.08, 0.12) * f
		+ Vector3.new(0, 0, chuteZ)
	local rot = CFrame.Angles(
		swayRot.X + chuteRot - 0.45 * tCorrida - 0.3 * tRecarga - 0.8 * (1 - sacar) - 0.55 * tParede + 0.12 * f,
		swayRot.Y + 0.55 * tCorrida + 0.15 * f,
		swayRot.Z + chuteRoll + math.sin(passo) * 0.02 * amp + 0.3 * tCorrida + 0.55 * tRecarga + 0.6 * f
	)
	-- sem mirar, a arma fica um pouco virada para baixo e para fora: a ponta não tampa o centro da tela
	local g = info.vistaGiro or { 0, 0, 0 }
	local giroQuadril = CFrame.Angles(math.rad(g[1]) * (1 - m), math.rad(g[2]) * (1 - m), math.rad(g[3] or 0) * (1 - m))
	local cabo = cam * CFrame.new(pos) * giroQuadril * rot
	caboAtual = cabo
	;(armaVista :: BasePart).CFrame = cabo * relModelo
	for _, e in pecasExtras do
		e[1].CFrame = cabo * e[2]
	end
	-- LUNETA: mirando, a tela vira a lente (preto em volta) e a arma some
	local olhandoLuneta = ferramenta:GetAttribute("MiraTipo") == "luneta" and tMira > 0.85
	if luneta then
		luneta.Visible = olhandoLuneta
	end
	for _, d in (vista :: Model):GetChildren() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if olhandoLuneta then 1 else 0
		end
	end

	-- mão direita no cabo (mão * pega = cabo * Grip), mão esquerda no Apoio
	local pega = cabo * gripLocal
	-- `pegaVista` = {x, y, z} no Handle: centro do cabo de verdade do modelo (a luva fecha os dedos em volta dele);
	-- sem ele a mão fica no Grip da Tool, como na 3ª pessoa
	local pv = info.pegaVista
	if pv then
		pega = CFrame.new((cabo * (Vector3.new(pv[1], pv[2], pv[3]) * kVista))) * pega.Rotation
	end
	local bv = Config.Mira.bracosVista or {}
	bracoVista("Right", geoD, pega * geoD.cG:Inverse(), cam, bv.ombroD or Vector3.new(0.9, -1.8, 0.6), bv.poloD or Vector3.new(1, -1, 0.3))
	-- mão esquerda: `apoioVista` = {x, y, z} no Handle (só na 1ª pessoa; ex. no guarda-mão da AK em vez do pente)
	-- e `giroMaoVista` = {x, y, z} graus (palma para cima segurando por baixo)
	local av, gm = info.apoioVista, info.giroMaoVista
	local apoioAgora = if av then CFrame.new(Vector3.new(av[1], av[2], av[3]) * kVista) else apoioLocal
	local giroE = if gm then CFrame.Angles(math.rad(gm[1]), math.rad(gm[2]), math.rad(gm[3])) else CFrame.Angles(0, 0, math.rad(info.giroMaoEsquerda or 0))
	-- o giro é no espaço da MÃO (X = costas da mão, Y = pulso, Z = eixo do que segura), depois da pegada padrão
	local rotE = pega.Rotation * geoE.cG.Rotation:Inverse() * giroE
	local maoE = CFrame.new((cabo * apoioAgora).Position - rotE * geoE.cG.Position) * rotE
	bracoVista("Left", geoE, maoE, cam, bv.ombroE or Vector3.new(-0.9, -1.8, 0.4), bv.poloE or Vector3.new(-1, -1, 0.2))
	moverEnfeites()
end

function VistaArma.iniciar(gui: ScreenGui)
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	criarMarcador(gui.Parent)
	criarLuneta(gui.Parent)

	UserInputService.InputBegan:Connect(function(input, processado)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and not processado then
			mirandoBotao = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			mirandoBotao = false
		end
	end)

	-- botão 🎯 do celular: fica no ControlesToque.lua (VistaArma.alternarMiraToque). Sem arma, a mira de toque desliga.
	task.spawn(function()
		while true do
			if not ferramenta then
				mirandoToque = false
			end
			task.wait(0.2)
		end
	end)

	-- som de recarregar
	player.CharacterAdded:Connect(function()
		limpar()
	end)
	local recarregandoAntes = false
	RunService:BindToRenderStep("VistaArma", Enum.RenderPriority.Camera.Value + 3, function(dt)
		atualizar(dt)
		local recarregando = ferramenta ~= nil and ferramenta:GetAttribute("Recarregando") == true
		if recarregando and not recarregandoAntes then
			tocar(Config.Mira.somRecarga, workspace.CurrentCamera, 0.6, 1)
		end
		recarregandoAntes = recarregando
	end)
end

return VistaArma
