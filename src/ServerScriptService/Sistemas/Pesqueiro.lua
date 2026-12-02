--[[
	PESQUEIRO (Config.Pesqueiro) — montado por código quando o servidor liga, no canto sudoeste da cidade
	(a área fica livre em ferramentas/gerar_cidade.py).
	- Tanque de água (Terreno da Roblox) com deck de madeira em volta: é dele que se pesca.
	- Pontos de pesca (PontoPesca1..N) na beira do deck: o Sistemas/Pesca.lua põe o "E" neles.
	- Peixaria com balcão (BalcaoPeixaria) e NPC (Config.NPCs) para vender os peixes.
	- Bancos, postes e placa "PESQUEIRO". É zona segura (Config.ZonasSeguras).
	Chame antes de Pesca.iniciar() e de NPCs.iniciar().
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Config)

local Pesqueiro = {}

local MADEIRA = Color3.fromRGB(124, 88, 56)
local MADEIRA_ESCURA = Color3.fromRGB(86, 60, 40)
local ALTURA_DECK = 3.4 -- topo do deck (a água fica um pouco abaixo)

local function bloco(pai: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.WoodPlanks
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = pai
	return p
end

-- texto nas duas faces largas da placa (o Placas.server.lua só olha o mapa quando o jogo liga,
-- antes do pesqueiro existir; então a placa daqui escreve sozinha)
local function escrever(placa: BasePart, texto: string)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = placa
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = texto
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.4
		label.Parent = gui
	end
end

function Pesqueiro.iniciar()
	local P = Config.Pesqueiro
	local antigo = workspace:FindFirstChild("Pesqueiro")
	if antigo then
		antigo:Destroy()
	end
	local modelo = Instance.new("Model")
	modelo.Name = "Pesqueiro"
	local c = Vector3.new(P.centro.X, 0, P.centro.Z)
	local tx, tz = P.tanque.X, P.tanque.Y
	local larg = P.passarela

	-- ÁGUA: o chão do mapa é uma peça, então o tanque fica acima dele, cercado pelo deck
	local terreno = workspace.Terrain
	terreno:FillBlock(CFrame.new(c + Vector3.new(0, 4, 0)), Vector3.new(tx + 2 * larg + 8, 8, tz + 2 * larg + 8), Enum.Material.Air)
	terreno:FillBlock(CFrame.new(c + Vector3.new(0, 1.2, 0)), Vector3.new(tx, 2.8, tz), Enum.Material.Water)
	-- fundo escuro (dá cor de água funda)
	bloco(modelo, "Fundo", Vector3.new(tx, 0.2, tz), CFrame.new(c + Vector3.new(0, 0.1, 0)), Color3.fromRGB(40, 70, 60), Enum.Material.Mud)

	-- DECK em volta (4 lados), da altura do chão até ALTURA_DECK
	local h = ALTURA_DECK
	local function deck(nome, tamanho: Vector2, centro: Vector3)
		bloco(modelo, nome, Vector3.new(tamanho.X, h, tamanho.Y), CFrame.new(centro + Vector3.new(0, h / 2, 0)), MADEIRA)
	end
	deck("DeckNorte", Vector2.new(tx + 2 * larg, larg), c + Vector3.new(0, 0, -(tz / 2 + larg / 2)))
	deck("DeckSul", Vector2.new(tx + 2 * larg, larg), c + Vector3.new(0, 0, tz / 2 + larg / 2))
	deck("DeckOeste", Vector2.new(larg, tz), c + Vector3.new(-(tx / 2 + larg / 2), 0, 0))
	deck("DeckLeste", Vector2.new(larg, tz), c + Vector3.new(tx / 2 + larg / 2, 0, 0))
	-- rampa para subir no deck (lado leste, virado para a rua x = -160)
	local rampa = Instance.new("WedgePart")
	rampa.Name = "Rampa"
	rampa.Anchored = true
	rampa.Size = Vector3.new(8, h, 10)
	rampa.CFrame = CFrame.new(c + Vector3.new(tx / 2 + larg + 5, h / 2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	rampa.Color = MADEIRA
	rampa.Material = Enum.Material.WoodPlanks
	rampa.Parent = modelo
	-- guarda-corpo baixo na borda de fora
	local function grade(nome, tamanho: Vector3, centro: Vector3)
		bloco(modelo, nome, tamanho, CFrame.new(centro + Vector3.new(0, h + tamanho.Y / 2, 0)), MADEIRA_ESCURA)
	end
	local fx, fz = tx / 2 + larg - 0.3, tz / 2 + larg - 0.3
	grade("GradeNorte", Vector3.new(tx + 2 * larg, 2.2, 0.4), c + Vector3.new(0, 0, -fz))
	grade("GradeSul", Vector3.new(tx + 2 * larg, 2.2, 0.4), c + Vector3.new(0, 0, fz))
	grade("GradeOeste", Vector3.new(0.4, 2.2, tz + 2 * larg), c + Vector3.new(-fx, 0, 0))
	grade("GradeLesteA", Vector3.new(0.4, 2.2, tz / 2 - 3), c + Vector3.new(fx, 0, -(tz / 4 + 1.5)))
	grade("GradeLesteB", Vector3.new(0.4, 2.2, tz / 2 - 3), c + Vector3.new(fx, 0, tz / 4 + 1.5))

	-- PONTOS DE PESCA na beira de dentro do deck (com um banquinho e um balde)
	local pontos = {}
	local metade = P.pontos // 2
	for i = 1, P.pontos do
		local norte = i <= metade
		local t = ((if norte then i else i - metade) - 0.5) / metade -- 0..1 ao longo do lado
		local x = c.X - tx / 2 + 4 + t * (tx - 8)
		local z = if norte then c.Z - tz / 2 - 1.2 else c.Z + tz / 2 + 1.2
		local ponto = bloco(modelo, "PontoPesca" .. i, Vector3.new(2, 0.4, 2), CFrame.new(x, h + 0.2, z), Color3.fromRGB(200, 170, 90), Enum.Material.Wood)
		table.insert(pontos, ponto)
		local dentro = if norte then 1 else -1
		bloco(modelo, "Banquinho", Vector3.new(1.6, 1.2, 1.6), CFrame.new(x + 2.2, h + 0.6, z - dentro * 1.5), MADEIRA_ESCURA)
		bloco(modelo, "Balde", Vector3.new(1, 1, 1), CFrame.new(x - 2, h + 0.5, z - dentro * 1.5), Color3.fromRGB(60, 120, 200), Enum.Material.Plastic)
	end

	-- PEIXARIA (casinha de madeira do lado da rampa)
	local px = c.X + tx / 2 + larg + 16
	local pz = c.Z + tz / 2 - 4
	local casa = Instance.new("Model")
	casa.Name = "Peixaria"
	casa.Parent = modelo
	local base = Vector3.new(px, 0, pz)
	bloco(casa, "Piso", Vector3.new(14, 0.4, 12), CFrame.new(base + Vector3.new(0, 0.2, 0)), Color3.fromRGB(150, 150, 150), Enum.Material.Concrete)
	bloco(casa, "ParedeFundo", Vector3.new(1, 10, 12), CFrame.new(base + Vector3.new(-7, 5, 0)), MADEIRA)
	bloco(casa, "ParedeEsq", Vector3.new(14, 10, 1), CFrame.new(base + Vector3.new(0, 5, -6)), MADEIRA)
	bloco(casa, "ParedeDir", Vector3.new(14, 10, 1), CFrame.new(base + Vector3.new(0, 5, 6)), MADEIRA)
	bloco(casa, "Teto", Vector3.new(16, 1, 14), CFrame.new(base + Vector3.new(0, 10.5, 0)), Color3.fromRGB(150, 50, 40), Enum.Material.Slate)
	-- a frente é aberta (virada para +X): "Fachada" marca a frente para o NPC olhar para fora
	bloco(casa, "Fachada", Vector3.new(0.4, 2, 12), CFrame.new(base + Vector3.new(7, 9, 0)), MADEIRA_ESCURA)
	local balcao = bloco(casa, "BalcaoPeixaria", Vector3.new(3, 3.6, 9), CFrame.new(base + Vector3.new(3.5, 1.8, 0)), Color3.fromRGB(210, 210, 215), Enum.Material.Marble)
	escrever(bloco(casa, "PlacaPeixaria", Vector3.new(0.2, 2.4, 10), CFrame.new(base + Vector3.new(7.3, 8.6, 0)), Color3.fromRGB(30, 60, 110), Enum.Material.SmoothPlastic), "🐟 PEIXARIA")
	-- caixas de isopor com gelo
	for i = -1, 1, 2 do
		bloco(casa, "Isopor", Vector3.new(2.4, 1.6, 3), CFrame.new(base + Vector3.new(-4, 1.2, i * 3)), Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic)
	end

	-- PLACA na entrada
	escrever(bloco(modelo, "PlacaPesqueiro", Vector3.new(0.3, 3, 14), CFrame.new(c + Vector3.new(tx / 2 + larg + 11, 7, -12)), Color3.fromRGB(30, 90, 60), Enum.Material.SmoothPlastic), "🎣 PESQUEIRO")
	bloco(modelo, "PostePlaca", Vector3.new(0.6, 8.5, 0.6), CFrame.new(c + Vector3.new(tx / 2 + larg + 11, 4.25, -6)), MADEIRA_ESCURA)
	bloco(modelo, "PostePlaca", Vector3.new(0.6, 8.5, 0.6), CFrame.new(c + Vector3.new(tx / 2 + larg + 11, 4.25, -18)), MADEIRA_ESCURA)

	-- postes de luz nos cantos do deck
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local pos = c + Vector3.new(sx * (tx / 2 + larg - 1.2), h, sz * (tz / 2 + larg - 1.2))
			bloco(modelo, "Poste", Vector3.new(0.6, 9, 0.6), CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
			local lampada = bloco(modelo, "Lampada", Vector3.new(1.4, 1, 1.4), CFrame.new(pos + Vector3.new(0, 9.4, 0)), Color3.fromRGB(255, 230, 170), Enum.Material.Neon)
			local luz = Instance.new("PointLight")
			luz.Range = 22
			luz.Brightness = 1.2
			luz.Color = Color3.fromRGB(255, 225, 170)
			luz.Parent = lampada
		end
	end

	-- árvores em volta (as do KitCidade, se existirem)
	local kit = ServerStorage:FindFirstChild("KitCidade")
	local arvore = kit and (kit:FindFirstChild("tree-large") or kit:FindFirstChild("tree-small"))
	if arvore then
		local lugares = {
			Vector3.new(-(tx / 2 + larg + 8), 0, -16), Vector3.new(-(tx / 2 + larg + 8), 0, 14),
			Vector3.new(-14, 0, -(tz / 2 + larg + 8)), Vector3.new(16, 0, -(tz / 2 + larg + 8)),
			Vector3.new(-18, 0, tz / 2 + larg + 8), Vector3.new(12, 0, tz / 2 + larg + 8),
		}
		for _, off in lugares do
			local a = arvore:Clone()
			if a:IsA("Model") then
				local _, tam = a:GetBoundingBox()
				if tam.Y < 6 then
					a:ScaleTo(a:GetScale() * 14 / math.max(tam.Y, 0.1)) -- o kit vem em escala de bloco
				end
				local cf, t2 = a:GetBoundingBox()
				a:PivotTo(a:GetPivot() + (c + off + Vector3.new(0, t2.Y / 2, 0) - cf.Position))
				for _, d in a:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				a.Parent = modelo
			end
		end
	end

	modelo.Parent = workspace
	print(("[Pesqueiro] Montado em (%d, %d) com %d pontos de pesca."):format(c.X, c.Z, #pontos))
end

return Pesqueiro
