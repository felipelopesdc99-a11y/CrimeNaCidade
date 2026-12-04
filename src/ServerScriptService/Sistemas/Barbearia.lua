--[[
	BARBEARIA (Config.Barbearia): o lugar para TROCAR O CABELO no meio do jogo (pedido do Felipe, 04/12/2026).
	- O prédio é montado por código em Config.Barbearia.centro (lote reservado no gerar_cidade.py, ao lado da loja
	  de armas): piso xadrez, vitrine com porta aberta, 3 cadeiras de barbeiro de frente para os espelhos,
	  banco de espera, cartazes de cortes, letreiro, poste de barbeiro listrado e luzes.
	- Balcão "BalcaoBarbearia" com o "E" (Cortar cabelo); o NPC Neco (Config.NPCs) fica atrás dele e leva o "E".
	- Falou com o barbeiro → o cliente abre a tela de cabelos (Menu, modo "barbeiro") → Visual "cortar"
	  confere aqui se pode (falou há pouco e está perto) e cobra Config.Barbearia.preco do banco.
	Chame Barbearia.iniciar() ANTES da Loja/NPCs (o balcão precisa existir).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Visual = require(ServerScriptService.Sistemas.Visual)

local K = Config.Barbearia
local Barbearia = {}

local liberado = {} -- [Player] = os.clock() da última conversa com o barbeiro
local balcao: BasePart? = nil

------------------------------------------------------------------------ montar o prédio
local base: CFrame -- centro do prédio no chão; -Z local = frente (rua)
local modelo: Model

local function peca(nome: string, tam: Vector3, pos: Vector3, props: { [string]: any }?, classe: string?): BasePart
	local p = Instance.new(classe or "Part") :: BasePart
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = base * CFrame.new(pos)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if props then
		for k, v in props do
			if k == "giro" then
				p.CFrame = base * CFrame.new(pos) * v
			else
				(p :: any)[k] = v
			end
		end
	end
	p.Parent = modelo
	return p
end

local function textoEm(p: BasePart, face: Enum.NormalId, texto: string, cor: Color3, fonte: Enum.Font?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = fonte or Enum.Font.GothamBlack
	t.TextColor3 = cor
	t.Parent = sg
	return t
end

local function chaoEm(pos: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { modelo }
	local r = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
	return if r then r.Position.Y else 0
end

-- cadeira de barbeiro virada para o espelho (`para` = direção local para onde a pessoa olha)
local function cadeira(pos: Vector3, para: Vector3, y: number)
	local olhar = CFrame.lookAt(Vector3.zero, para)
	local function aqui(off: Vector3): Vector3
		return pos + olhar:VectorToWorldSpace(off)
	end
	local cromado = { Material = Enum.Material.Metal, Color = Color3.fromRGB(190, 192, 198), Reflectance = 0.2 }
	local couro = { Material = Enum.Material.Leather, Color = Color3.fromRGB(150, 28, 36) }
	peca("PeCadeira", Vector3.new(0.4, 2.4, 2.4), Vector3.new(pos.X, y + 0.2, pos.Z), {
		Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Material = cromado.Material,
		Color = cromado.Color, Reflectance = cromado.Reflectance,
	})
	peca("ColunaCadeira", Vector3.new(1.4, 0.6, 0.6), Vector3.new(pos.X, y + 0.95, pos.Z), {
		Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Material = cromado.Material,
		Color = cromado.Color, Reflectance = cromado.Reflectance,
	})
	local assento = Instance.new("Seat")
	assento.Name = "AssentoBarbeiro"
	assento.Anchored = true
	assento.Size = Vector3.new(2.6, 0.7, 2.4)
	assento.CFrame = base * (CFrame.new(Vector3.new(pos.X, y + 2, pos.Z)) * olhar)
	assento.Material = couro.Material
	assento.Color = couro.Color
	assento.TopSurface = Enum.SurfaceType.Smooth
	assento.Parent = modelo
	local encosto = aqui(Vector3.new(0, 0, 1.35))
	peca("Encosto", Vector3.new(2.6, 3.4, 0.6), Vector3.new(encosto.X, y + 3.9, encosto.Z), {
		giro = olhar, Material = couro.Material, Color = couro.Color,
	})
	local cabeca = aqui(Vector3.new(0, 0, 1.4))
	peca("ApoioCabeca", Vector3.new(1.4, 0.8, 0.5), Vector3.new(cabeca.X, y + 6, cabeca.Z), {
		giro = olhar, Material = couro.Material, Color = Color3.fromRGB(40, 40, 44),
	})
	for _, lado in { -1, 1 } do
		local braco = aqui(Vector3.new(lado * 1.45, 0, 0.1))
		peca("Braco", Vector3.new(0.35, 0.35, 2.4), Vector3.new(braco.X, y + 3.2, braco.Z), {
			giro = olhar, Material = cromado.Material, Color = cromado.Color, Reflectance = cromado.Reflectance,
		})
	end
	local pe = aqui(Vector3.new(0, 0, -1.9))
	peca("ApoioPe", Vector3.new(2, 0.25, 0.9), Vector3.new(pe.X, y + 1, pe.Z), {
		giro = olhar, Material = cromado.Material, Color = cromado.Color, Reflectance = cromado.Reflectance,
	})
end

local function montar()
	local antigo = workspace:FindFirstChild("Barbearia")
	if antigo then
		antigo:Destroy()
	end
	modelo = Instance.new("Model")
	modelo.Name = "Barbearia"
	base = CFrame.new(K.centro.X, 0, K.centro.Z) * CFrame.Angles(0, math.rad(K.giro), 0)
	local chao = chaoEm(base.Position)
	base = CFrame.new(K.centro.X, chao, K.centro.Z) * CFrame.Angles(0, math.rad(K.giro), 0)

	local L, F, H = K.largura, K.fundo, K.altura
	local mL, mF = L / 2, F / 2
	local yPiso = 0.4 -- piso um pouco acima da calçada (degrau baixo: dá para entrar andando)
	local parede = { Material = Enum.Material.Brick, Color = Color3.fromRGB(122, 62, 48) }
	local reboco = { Material = Enum.Material.Plaster, Color = Color3.fromRGB(236, 230, 218) }

	-- piso: base + xadrez preto e branco
	peca("Piso", Vector3.new(L, yPiso, F), Vector3.new(0, yPiso / 2, 0), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(90, 90, 90) })
	local lado = 3.8
	local nx, nz = math.floor((L - 2) / lado), math.floor((F - 2) / lado)
	local x0, z0 = -nx * lado / 2, -nz * lado / 2
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local escuro = (i + j) % 2 == 0
			peca("Ladrilho", Vector3.new(lado, 0.1, lado), Vector3.new(x0 + (i + 0.5) * lado, yPiso + 0.05, z0 + (j + 0.5) * lado), {
				Material = Enum.Material.Marble, Color = if escuro then Color3.fromRGB(32, 32, 36) else Color3.fromRGB(235, 235, 230),
				CanCollide = false,
			})
		end
	end

	-- paredes: fundo e lados de tijolo por fora, reboco claro por dentro
	local hP = H - yPiso
	local yP = yPiso + hP / 2
	peca("ParedeFundo", Vector3.new(L, hP, 1), Vector3.new(0, yP, mF - 0.5), parede)
	peca("ParedeEsq", Vector3.new(1, hP, F), Vector3.new(-mL + 0.5, yP, 0), parede)
	peca("ParedeDir", Vector3.new(1, hP, F), Vector3.new(mL - 0.5, yP, 0), parede)
	peca("RebocoFundo", Vector3.new(L - 2, hP, 0.2), Vector3.new(0, yP, mF - 1.1), reboco)
	peca("RebocoEsq", Vector3.new(0.2, hP, F - 2), Vector3.new(-mL + 1.1, yP, 0), reboco)
	peca("RebocoDir", Vector3.new(0.2, hP, F - 2), Vector3.new(mL - 1.1, yP, 0), reboco)
	-- rodapé de madeira escura
	for _, x in { -mL + 1.25, mL - 1.25 } do
		peca("Rodape", Vector3.new(0.15, 0.8, F - 2), Vector3.new(x, yPiso + 0.4, 0), { Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 40, 30) })
	end
	peca("Rodape", Vector3.new(L - 2, 0.8, 0.15), Vector3.new(0, yPiso + 0.4, mF - 1.25), { Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 40, 30) })

	-- FRENTE: mureta + vitrine de vidro dos dois lados, porta aberta de 9 studs no meio, faixa do letreiro em cima
	local porta = 9
	local larguraLado = (L - porta) / 2
	local yVidroTopo = 10
	for _, s in { -1, 1 } do
		local cx = s * (porta / 2 + larguraLado / 2)
		peca("Fachada", Vector3.new(larguraLado, 2, 1), Vector3.new(cx, yPiso + 1, -mF + 0.5), parede)
		peca("Vidro", Vector3.new(larguraLado - 0.4, yVidroTopo - (yPiso + 2), 0.3), Vector3.new(cx, (yPiso + 2 + yVidroTopo) / 2, -mF + 0.5), {
			Material = Enum.Material.Glass, Color = Color3.fromRGB(180, 210, 225), Transparency = 0.6,
		})
		-- caixilho
		peca("Caixilho", Vector3.new(larguraLado, 0.3, 1.1), Vector3.new(cx, yPiso + 2.15, -mF + 0.5), { Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Metal })
		-- coluna da porta
		peca("Fachada", Vector3.new(0.8, yVidroTopo - yPiso, 1.2), Vector3.new(s * (porta / 2 + 0.4), (yPiso + yVidroTopo) / 2, -mF + 0.5), { Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Metal })
		peca("Fachada", Vector3.new(0.8, yVidroTopo - yPiso, 1.2), Vector3.new(s * (mL - 0.4), (yPiso + yVidroTopo) / 2, -mF + 0.5), { Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Metal })
	end
	local faixa = peca("Fachada", Vector3.new(L, H - yVidroTopo, 1), Vector3.new(0, (yVidroTopo + H) / 2, -mF + 0.5), parede)
	-- letreiro (placa preta com letras douradas) por cima da faixa
	local placa = peca("Letreiro", Vector3.new(L - 8, 2.4, 0.3), Vector3.new(0, (yVidroTopo + H) / 2, -mF - 0.15), { Color = Color3.fromRGB(18, 18, 20) })
	textoEm(placa, Enum.NormalId.Front, K.nome, Color3.fromRGB(240, 200, 90))
	local luzPlaca = Instance.new("SurfaceLight")
	luzPlaca.Face = Enum.NormalId.Front
	luzPlaca.Brightness = 1.5
	luzPlaca.Range = 10
	luzPlaca.Color = Color3.fromRGB(255, 220, 150)
	luzPlaca.Parent = placa
	faixa.Name = "Fachada"

	-- toldo listrado (vermelho/branco) acima da vitrine
	local nTiras = 10
	for i = 0, nTiras - 1 do
		local w = L / nTiras
		peca("Toldo", Vector3.new(w, 0.25, 3.6), Vector3.new(-mL + (i + 0.5) * w, yVidroTopo - 0.3, -mF - 1.6), {
			giro = CFrame.Angles(math.rad(-18), 0, 0), Color = if i % 2 == 0 then Color3.fromRGB(190, 30, 40) else Color3.fromRGB(240, 240, 240),
			Material = Enum.Material.Fabric, CanCollide = false,
		})
	end

	-- teto + forro + luzes
	peca("Teto", Vector3.new(L + 1, 1, F + 1), Vector3.new(0, H + 0.5, 0), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(70, 70, 74) })
	peca("Forro", Vector3.new(L - 2, 0.2, F - 2), Vector3.new(0, H - 0.1, 0), { Color = Color3.fromRGB(245, 245, 240) })
	for _, x in { -12, 0, 12 } do
		local lamp = peca("Luminaria", Vector3.new(6, 0.3, 1.4), Vector3.new(x, H - 0.35, 0), {
			Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 244, 225), CanCollide = false,
		})
		local luz = Instance.new("PointLight")
		luz.Brightness = 1.2
		luz.Range = 20
		luz.Color = Color3.fromRGB(255, 236, 210)
		luz.Shadows = false
		luz.Parent = lamp
	end

	-- ESPELHOS + bancadas + cadeiras (parede da esquerda)
	local yC = yPiso
	for _, z in { -5.5, 0.5, 6.5 } do
		peca("Moldura", Vector3.new(0.3, 6.2, 4.6), Vector3.new(-mL + 1.35, yPiso + 7.2, z), { Material = Enum.Material.Wood, Color = Color3.fromRGB(70, 45, 30) })
		peca("Espelho", Vector3.new(0.2, 5.6, 4), Vector3.new(-mL + 1.5, yPiso + 7.2, z), {
			Material = Enum.Material.Glass, Color = Color3.fromRGB(215, 225, 230), Reflectance = 0.75, Transparency = 0.05,
		})
		peca("Bancada", Vector3.new(1.6, 0.3, 4.6), Vector3.new(-mL + 2, yPiso + 3.6, z), { Material = Enum.Material.Marble, Color = Color3.fromRGB(240, 240, 238) })
		-- frascos na bancada
		for k, cor in { Color3.fromRGB(40, 120, 200), Color3.fromRGB(230, 180, 40), Color3.fromRGB(60, 160, 90) } do
			peca("Frasco", Vector3.new(0.7, 0.35, 0.35), Vector3.new(-mL + 2, yPiso + 4.1, z - 1.6 + k * 0.6), {
				Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Color = cor, Material = Enum.Material.Glass,
				Transparency = 0.15, CanCollide = false,
			})
		end
		cadeira(Vector3.new(-mL + 6, 0, z), Vector3.new(-1, 0, 0), yC)
	end

	-- CARTAZES de cortes (fotos do catálogo) na parede do fundo
	local V = Config.Visual
	local fotos = {}
	for _, c in V.cabelos do
		if c.id > 0 and #fotos < 4 then
			table.insert(fotos, c)
		end
	end
	for i, c in fotos do
		local x = -14 + (i - 1) * 6
		local q = peca("Cartaz", -- face da frente (-Z) virada para dentro da loja
			 Vector3.new(4.4, 4.4, 0.2), Vector3.new(x, yPiso + 7.5, mF - 1.3), { Color = Color3.fromRGB(25, 25, 30) })
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0.5
		sg.Parent = q
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -16, 1, -40)
		img.Position = UDim2.fromOffset(8, 8)
		img.BackgroundColor3 = Color3.fromRGB(235, 228, 210)
		img.Image = ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(c.id)
		img.Parent = sg
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -8, 0, 28)
		t.Position = UDim2.new(0, 4, 1, -32)
		t.BackgroundTransparency = 1
		t.Text = c.nome
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.TextColor3 = Color3.fromRGB(240, 200, 90)
		t.Parent = sg
	end

	-- BALCÃO do barbeiro (canto do fundo à direita) com caixa registradora
	local bal = peca("BalcaoBarbearia", Vector3.new(9, 3.4, 2.4), Vector3.new(11.5, yPiso + 1.7, mF - 5.4), {
		Material = Enum.Material.Wood, Color = Color3.fromRGB(92, 58, 38),
	})
	peca("TampoBalcao", Vector3.new(9.4, 0.25, 2.8), Vector3.new(11.5, yPiso + 3.5, mF - 5.4), { Material = Enum.Material.Marble, Color = Color3.fromRGB(30, 30, 32), CanCollide = false })
	peca("Caixa", Vector3.new(1.6, 1.1, 1.3), Vector3.new(14, yPiso + 4.15, mF - 5.4), { Color = Color3.fromRGB(40, 40, 44), Material = Enum.Material.Metal, CanCollide = false })
	-- prateleira com produtos atrás do balcão (colada na parede: o NPC acha o chão por raio de cima)
	peca("Prateleira", Vector3.new(8, 0.3, 0.6), Vector3.new(11.5, yPiso + 6.5, mF - 1.5), { Material = Enum.Material.Wood, Color = Color3.fromRGB(92, 58, 38) })
	for k = 0, 6 do
		peca("Produto", Vector3.new(0.6, 1, 0.6), Vector3.new(8.3 + k * 1.05, yPiso + 7.15, mF - 1.5), {
			Color = ({ Color3.fromRGB(200, 40, 50), Color3.fromRGB(30, 30, 35), Color3.fromRGB(230, 190, 60), Color3.fromRGB(50, 110, 190) })[k % 4 + 1],
			CanCollide = false,
		})
	end
	balcao = bal

	-- banco de espera (parede da direita, perto da vitrine)
	for _, z in { -6.5, -3.5 } do
		local a = Instance.new("Seat")
		a.Name = "BancoEspera"
		a.Anchored = true
		a.Size = Vector3.new(2.6, 0.6, 2.6)
		a.CFrame = base * CFrame.new(Vector3.new(mL - 3, yPiso + 1.6, z)) * CFrame.Angles(0, math.rad(90), 0)
		a.Material = Enum.Material.Leather
		a.Color = Color3.fromRGB(40, 40, 44)
		a.TopSurface = Enum.SurfaceType.Smooth
		a.Parent = modelo
	end
	peca("BaseBanco", Vector3.new(2.6, 1.3, 6.2), Vector3.new(mL - 3, yPiso + 0.65, -5), { Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Metal })
	peca("EncostoBanco", Vector3.new(0.5, 2.6, 6.2), Vector3.new(mL - 1.6, yPiso + 2.9, -5), { Material = Enum.Material.Leather, Color = Color3.fromRGB(40, 40, 44) })
	-- vaso de planta
	peca("Vaso", Vector3.new(1.6, 1.6, 1.6), Vector3.new(mL - 2.6, yPiso + 0.8, -mF + 2.4), { Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(200, 200, 195) })
	peca("Planta", Vector3.new(2.4, 2.4, 2.4), Vector3.new(mL - 2.6, yPiso + 2.6, -mF + 2.4), { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass, Color = Color3.fromRGB(60, 130, 60), CanCollide = false })

	-- POSTE DE BARBEIRO (listrado) ao lado da porta, do lado de fora
	local px, pz = porta / 2 + 2.2, -mF - 0.9
	peca("PostePe", Vector3.new(0.5, 1.4, 1.4), Vector3.new(px, 0.25, pz), { Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Metal, Color = Color3.fromRGB(200, 200, 205), Reflectance = 0.2 })
	local cores = { Color3.fromRGB(200, 30, 40), Color3.fromRGB(245, 245, 245), Color3.fromRGB(30, 60, 160), Color3.fromRGB(245, 245, 245) }
	for k = 0, 11 do
		peca("PosteListra", Vector3.new(0.42, 1.0, 1.0), Vector3.new(px, 1 + k * 0.42, pz), {
			Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(math.rad(28), 0, math.rad(90)), Color = cores[k % 4 + 1], CanCollide = false,
		})
	end
	peca("PosteVidro", Vector3.new(5.4, 1.15, 1.15), Vector3.new(px, 3.5, pz), {
		Shape = Enum.PartType.Cylinder, giro = CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Glass, Transparency = 0.55,
		Color = Color3.fromRGB(230, 240, 255),
	})
	peca("PosteTopo", Vector3.new(1.3, 1.3, 1.3), Vector3.new(px, 6.5, pz), { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal, Color = Color3.fromRGB(200, 200, 205), Reflectance = 0.3 })

	modelo.WorldPivot = base * CFrame.new(0, H / 2, 0)
	modelo.Parent = workspace
	return bal
end

------------------------------------------------------------------------ corte
-- Visual "cortar" pergunta aqui se o jogador pode cortar agora
local function pode(player: Player): (boolean, string?)
	local quando = liberado[player]
	if not quando or os.clock() - quando > K.tempoLiberado then
		return false, "Fale com o barbeiro na barbearia"
	end
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or not balcao or (raiz.Position - balcao.Position).Magnitude > K.distancia then
		return false, "Você saiu da barbearia"
	end
	return true
end

function Barbearia.iniciar()
	local bal = montar()
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptBarbearia"
	prompt.ActionText = "Cortar cabelo"
	prompt.ObjectText = ("Barbearia · $%d"):format(K.preco)
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = bal
	prompt.Triggered:Connect(function(player)
		liberado[player] = os.clock()
		Remotes.Barbearia:FireClient(player, K.preco)
	end)

	Visual.corte = {
		preco = K.preco,
		pode = pode,
		feito = function(player: Player)
			liberado[player] = nil
		end,
	}

	Players.PlayerRemoving:Connect(function(player)
		liberado[player] = nil
	end)
	print(("[Barbearia] Pronta em (%d, %d), corte $%d."):format(K.centro.X, K.centro.Z, K.preco))
end

return Barbearia
