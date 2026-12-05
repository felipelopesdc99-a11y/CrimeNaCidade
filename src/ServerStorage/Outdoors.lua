--[[
	OUTDOORS (pedido do Felipe, 04/12/2026): placas grandes de propaganda em dois postes, na beira das ruas grandes.
	Roda no Main depois do RuasReais. Números e anúncios em Config.Outdoors.
	- Candidatos: a cada `distancia` studs ao longo de cada rua (H e V do MapaCidade), dos dois lados, logo atrás da
	  calçada; pula perto de cruzamento e onde já tem alguma coisa (casa, loja, árvore, poste): GetPartBoundsInBox.
	- Painel virado para a rua, com SurfaceGui (fundo em degradê, emoji grande, título e frase). Brilha de noite
	  (LightInfluence 0) e tem 3 refletores em cima.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)
local Mapa = require(ReplicatedStorage.MapaCidade)

local O = Config.Outdoors
local Outdoors = {}

local COR_METAL = Color3.fromRGB(70, 72, 76)

local function peca(pai, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material, colide: boolean): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = colide
	if not colide then
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = pai
	return p
end

local function texto(pai, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	for k, v in props do
		(t :: any)[k] = v
	end
	t.Parent = pai
	return t
end

-- desenha o anúncio na face da frente do painel
local function arte(painel: BasePart, a)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.Parent = painel
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(1, 1, 1)
	fundo.BorderSizePixel = 0
	fundo.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(a.cor1, a.cor2)
	grad.Rotation = 20
	grad.Parent = fundo
	texto(fundo, { Size = UDim2.fromScale(0.26, 0.8), Position = UDim2.fromScale(0.03, 0.1), Text = a.emoji, Font = Enum.Font.GothamBold })
	texto(fundo, {
		Size = UDim2.fromScale(0.66, 0.46), Position = UDim2.fromScale(0.31, 0.1), Text = a.titulo, TextColor3 = a.corTexto or Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Left,
	})
	texto(fundo, {
		Size = UDim2.fromScale(0.66, 0.26), Position = UDim2.fromScale(0.31, 0.6), Text = a.frase, Font = Enum.Font.GothamBold,
		TextColor3 = a.corTexto or Color3.new(1, 1, 1), TextTransparency = 0.08, TextXAlignment = Enum.TextXAlignment.Left,
	})
end

-- outdoor com o meio da base em `base`, painel virado para `frente`
local function montarUm(pai, base: Vector3, frente: Vector3, a)
	local modelo = Instance.new("Model")
	modelo.Name = "Outdoor"
	local w, hp, alt = O.largura, O.alturaPainel, O.altura
	local cf = CFrame.lookAt(base, base + frente) -- -Z = frente (rua)
	local lado = cf.RightVector
	for _, s in { -1, 1 } do
		local p = base + lado * (s * w * 0.3)
		peca(modelo, Vector3.new(1.6, alt + 1, 1.6), CFrame.new(p + Vector3.new(0, (alt + 1) / 2, 0)), COR_METAL, Enum.Material.Metal, true)
		peca(modelo, Vector3.new(3, 0.8, 3), CFrame.new(p + Vector3.new(0, 0.4, 0)), Color3.fromRGB(150, 150, 146), Enum.Material.Concrete, true)
	end
	local meioPainel = base + Vector3.new(0, alt + hp / 2, 0)
	local cfPainel = CFrame.lookAt(meioPainel, meioPainel + frente)
	-- moldura atrás e o painel com a arte na frente
	peca(modelo, Vector3.new(w + 1.2, hp + 1.2, 0.8), cfPainel * CFrame.new(0, 0, 0.5), COR_METAL, Enum.Material.Metal, true)
	local painel = peca(modelo, Vector3.new(w, hp, 0.3), cfPainel, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, true)
	painel.Name = "Painel"
	arte(painel, a)
	-- passarela e refletores
	peca(modelo, Vector3.new(w, 0.3, 2.4), cfPainel * CFrame.new(0, -hp / 2 - 0.3, -0.8), COR_METAL, Enum.Material.DiamondPlate, false)
	for i = -1, 1 do
		local braco = cfPainel * CFrame.new(i * w * 0.33, hp / 2 + 0.6, -1.6)
		peca(modelo, Vector3.new(0.3, 0.3, 3), braco * CFrame.new(0, 0, 1), COR_METAL, Enum.Material.Metal, false)
		local lamp = peca(modelo, Vector3.new(1.4, 0.7, 0.9), braco, Color3.fromRGB(230, 230, 220), Enum.Material.Neon, false)
		local luz = Instance.new("SpotLight")
		luz.Face = Enum.NormalId.Bottom
		luz.Angle = 70
		luz.Range = 16
		luz.Brightness = 2
		luz.Color = Color3.fromRGB(255, 236, 200)
		luz.Parent = lamp
	end
	modelo.Parent = pai
	return modelo
end

function Outdoors.montar()
	local cidade = workspace:FindFirstChild("CidadeGerada")
	if not cidade then
		warn("[Outdoors] CidadeGerada não encontrada.")
		return
	end
	local velha = cidade:FindFirstChild("Outdoors")
	if velha then
		velha:Destroy()
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Outdoors"
	pasta.Parent = cidade

	-- o que pode ficar "embaixo" (chão, asfalto, calçada, gramados baixos): a checagem começa a 1,5 stud do chão
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excluir = { pasta }
	local chao = workspace:FindFirstChild("Chao")
	if chao then
		table.insert(excluir, chao)
	end
	local ruas = cidade:FindFirstChild("RuasReais")
	if ruas and ruas:FindFirstChild("Pavimento") then
		table.insert(excluir, ruas.Pavimento)
	end
	params.FilterDescendantsInstances = excluir

	local fim = Mapa.fimRuas or 330
	local sorte = Random.new(20261204)
	local candidatos = {}
	-- meia largura de cada rua por eixo (a Avenida Principal é mais larga; MapaCidade.meiaRuaH/V)
	local function meiaDe(eixo: string, c: number): number
		local lista = if eixo == "H" then Mapa.meiaRuaH else Mapa.meiaRuaV
		return (lista and lista[c]) or Mapa.meiaRua[c] or 22
	end
	local function pertoDeCruzamento(lista, a: number, eixoCruzado: string): boolean
		for _, c in lista do
			if math.abs(a - c) < meiaDe(eixoCruzado, c) + O.folgaCruzamento then
				return true
			end
		end
		return false
	end
	for _, eixo in { "H", "V" } do
		local estas = if eixo == "H" then Mapa.ruasH else Mapa.ruasV
		local cruzadas = if eixo == "H" then Mapa.ruasV else Mapa.ruasH
		for _, c in estas do
			local meia = meiaDe(eixo, c)
			for a = -fim + 50, fim - 50, O.distancia do
				if not pertoDeCruzamento(cruzadas, a, if eixo == "H" then "V" else "H") then
					for _, s in { -1, 1 } do
						local b = c + s * (meia + O.afastamento)
						local pos = if eixo == "H" then Vector3.new(a, 0, b) else Vector3.new(b, 0, a)
						local frente = if eixo == "H" then Vector3.new(0, 0, -s) else Vector3.new(-s, 0, 0)
						table.insert(candidatos, { pos = pos, frente = frente })
					end
				end
			end
		end
	end
	-- embaralha e coloca até O.maximo, sem encostar em nada nem em outro outdoor
	for i = #candidatos, 2, -1 do
		local j = sorte:NextInteger(1, i)
		candidatos[i], candidatos[j] = candidatos[j], candidatos[i]
	end
	local postos = {}
	local n = 0
	for _, cand in candidatos do
		if n >= O.maximo then
			break
		end
		local longe = true
		for _, p in postos do
			if (p - cand.pos).Magnitude < O.distanciaMinima then
				longe = false
				break
			end
		end
		-- não tampa a frente do pesqueiro (a peixaria é montada depois dos outdoors e ficava atrás de um)
		local lago = Config.Pesqueiro and Config.Pesqueiro.area
		if lago and cand.pos.X > lago[1] - 10 and cand.pos.X < lago[2] + 40 and cand.pos.Z > lago[3] - 10 and cand.pos.Z < lago[4] + 10 then
			longe = false
		end
		if longe then
			local cf = CFrame.lookAt(cand.pos, cand.pos + cand.frente)
			local altura = O.altura + O.alturaPainel + 2
			-- livre na frente e uns 12 studs atrás (não fica colado na parede de um prédio)
			local caixa = cf * CFrame.new(0, 1.5 + altura / 2, 5)
			local tam = Vector3.new(O.largura + 4, altura, 18)
			if #workspace:GetPartBoundsInBox(caixa, tam, params) == 0 then
				n += 1
				montarUm(pasta, cand.pos + Vector3.new(0, 0.4, 0), cand.frente, O.anuncios[(n - 1) % #O.anuncios + 1])
				table.insert(postos, cand.pos)
				if n % 4 == 0 then
					task.wait()
				end
			end
		end
	end
	print(("[Outdoors] %d outdoors na cidade."):format(n))
end

return Outdoors
