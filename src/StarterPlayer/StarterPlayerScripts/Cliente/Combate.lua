--[[
	COMBATE NA TELA (04/12/2026, números em Config.Combate)
	- INDICADOR DE DANO: ao levar dano de outro jogador, uma faixa vermelha em volta da mira aponta de onde veio
	  (remote "Dano" com a posição do atacante); gira junto com a câmera e some sozinha.
	- EM COMBATE: enquanto o atributo "EmCombateAte" (servidor) não passou, aparece "💀 EM COMBATE" em cima das barras.
	- TELA DE MORTE: ao morrer escurece a tela e mostra quem matou (foto, nome, arma, vida que sobrou nele,
	  distância) — remote "Morte" — e a contagem para renascer (Config.TempoRespawn). Sem atacante: "VOCÊ MORREU".
	- ZONA SEGURA EM COMBATE: as barreiras de workspace.BarreirasZonaSegura (servidor, ZonasSeguras.lua) viram
	  parede SÓ PARA MIM enquanto estou em combate e fora da zona (colisão local: a pé e de carro), e aparecem como
	  parede vermelha quando chego perto. Se eu já estiver dentro, a daquela zona não liga (não me prende).
	(Os números de dano e o marcador de acerto continuam na VistaArma.)
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local Combate = {}

local VERMELHO = Color3.fromRGB(235, 45, 45)

---------------------------------------------------------------------------
-- BARREIRA DAS ZONAS SEGURAS (em combate não entra)
---------------------------------------------------------------------------
local function dentroDaCaixa(b: BasePart, pos: Vector3): boolean
	local rel = b.CFrame:PointToObjectSpace(pos)
	return math.abs(rel.X) <= b.Size.X / 2 and math.abs(rel.Z) <= b.Size.Z / 2
end

local function atualizarBarreiras()
	local pasta = workspace:FindFirstChild("BarreirasZonaSegura")
	if not pasta then
		return
	end
	local C = Config.ZonasSeguras.combate
	local ate = player:GetAttribute("EmCombateAte")
	local emCombate = typeof(ate) == "number" and ate > workspace:GetServerTimeNow()
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, b in pasta:GetChildren() do
		if b:IsA("BasePart") then
			local solida = emCombate and raiz ~= nil and not dentroDaCaixa(b, raiz.Position)
			if b.CanCollide ~= solida then
				b.CanCollide = solida
			end
			-- parede vermelha (campo de força) quando está perto
			local perto = false
			if solida and raiz then
				local rel = b.CFrame:PointToObjectSpace(raiz.Position)
				local dx = math.max(math.abs(rel.X) - b.Size.X / 2, 0)
				local dz = math.max(math.abs(rel.Z) - b.Size.Z / 2, 0)
				perto = math.sqrt(dx * dx + dz * dz) < C.distanciaVer
			end
			if perto then
				b.Material = Enum.Material.ForceField
				b.Color = C.cor
				b.Transparency = 0
			elseif b.Transparency ~= 1 then
				b.Transparency = 1
			end
		end
	end
end

---------------------------------------------------------------------------
-- INDICADOR DE DANO
---------------------------------------------------------------------------
local indicadores = {} -- { quadro, origem, inicio }

local function novoIndicador(telaDano: ScreenGui, origem: Vector3)
	-- pivô no centro da tela; a faixa fica a "raio" px para cima dele e o pivô gira para a direção do dano
	local pivo = UI.novo("Frame", {
		Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = telaDano,
	})
	local faixa = UI.novo("Frame", {
		Size = UDim2.fromOffset(150, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, -150),
		BackgroundColor3 = VERMELHO, BorderSizePixel = 0, Parent = pivo,
	})
	UI.cantos(faixa, 8)
	local degrade = Instance.new("UIGradient")
	degrade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.05), NumberSequenceKeypoint.new(1, 1),
	})
	degrade.Parent = faixa
	-- pontinha (triângulo feito de um quadrado girado) apontando para fora
	local ponta = UI.novo("Frame", {
		Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2),
		Rotation = 45, BackgroundColor3 = VERMELHO, BorderSizePixel = 0, Parent = faixa,
	})
	ponta.ZIndex = 0
	table.insert(indicadores, { pivo = pivo, faixa = faixa, ponta = ponta, origem = origem, inicio = os.clock() })
end

local function atualizarIndicadores()
	local cam = workspace.CurrentCamera
	local agora = os.clock()
	for i = #indicadores, 1, -1 do
		local ind = indicadores[i]
		local t = (agora - ind.inicio) / Config.Combate.indicadorTempo
		if t >= 1 then
			ind.pivo:Destroy()
			table.remove(indicadores, i)
			continue
		end
		-- direção do atacante vista de cima, em relação para onde a câmera olha (0° = na frente = topo da tela)
		local rel = cam.CFrame:PointToObjectSpace(ind.origem)
		local angulo = math.deg(math.atan2(rel.X, -rel.Z))
		ind.pivo.Rotation = angulo
		local transp = math.clamp((t - 0.45) / 0.55, 0, 1) -- fica forte e depois some
		ind.faixa.BackgroundTransparency = transp
		ind.ponta.BackgroundTransparency = transp
	end
end

---------------------------------------------------------------------------
-- TELA DE MORTE
---------------------------------------------------------------------------
local function criarTelaMorte(): (ScreenGui, any)
	local tela = Instance.new("ScreenGui")
	tela.Name = "TelaMorte"
	tela.IgnoreGuiInset = true
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 50
	tela.Enabled = false
	tela.Parent = player:WaitForChild("PlayerGui")

	local fundo = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(25, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = tela })
	local vinheta = Instance.new("UIGradient")
	vinheta.Color = ColorSequence.new(Color3.fromRGB(10, 10, 14), Color3.fromRGB(70, 0, 0))
	vinheta.Rotation = 90
	vinheta.Parent = fundo

	local titulo = UI.texto({
		Size = UDim2.fromOffset(700, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 0),
		Text = "VOCÊ FOI ABATIDO", Font = Enum.Font.GothamBlack, TextColor3 = VERMELHO, Parent = tela,
	})
	local traco = UI.novo("Frame", {
		Size = UDim2.fromOffset(320, 3), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 70),
		BackgroundColor3 = VERMELHO, BorderSizePixel = 0, Parent = tela,
	})

	-- cartão de quem matou
	local cartao = UI.painel({
		Size = UDim2.fromOffset(420, 128), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 90), Parent = tela,
	})
	local foto = UI.novo("ImageLabel", {
		Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.fromRGB(40, 40, 50),
		BorderSizePixel = 0, Image = "", Parent = cartao,
	})
	UI.cantos(foto, 48)
	local borda = Instance.new("UIStroke")
	borda.Color = VERMELHO
	borda.Thickness = 3
	borda.Parent = foto
	local rotulo = UI.texto({
		Size = UDim2.new(1, -140, 0, 16), Position = UDim2.fromOffset(128, 16), Text = "ABATIDO POR", TextScaled = false, TextSize = 13,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(190, 190, 200), TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})
	local nome = UI.texto({
		Size = UDim2.new(1, -140, 0, 30), Position = UDim2.fromOffset(128, 32), Text = "", Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})
	local arma = UI.texto({
		Size = UDim2.new(1, -140, 0, 20), Position = UDim2.fromOffset(128, 64), Text = "", TextScaled = false, TextSize = 17,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(255, 205, 70), TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})
	local detalhes = UI.texto({
		Size = UDim2.new(1, -140, 0, 18), Position = UDim2.fromOffset(128, 90), Text = "", TextScaled = false, TextSize = 14,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(200, 200, 210), TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})

	local aviso = UI.texto({
		Size = UDim2.fromOffset(600, 20), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 232),
		Text = "Tudo o que você carregava ficou numa mochila no chão.", TextScaled = false, TextSize = 15,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(210, 190, 190), Parent = tela,
	})
	local contagem = UI.texto({
		Size = UDim2.fromOffset(400, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 268),
		Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(240, 240, 245), Parent = tela,
	})
	local barraFundo = UI.novo("Frame", {
		Size = UDim2.fromOffset(300, 6), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 314),
		BackgroundColor3 = Color3.fromRGB(60, 60, 70), BorderSizePixel = 0, Parent = tela,
	})
	UI.cantos(barraFundo, 3)
	local barra = UI.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = VERMELHO, BorderSizePixel = 0, Parent = barraFundo })
	UI.cantos(barra, 3)

	return tela, {
		fundo = fundo, titulo = titulo, traco = traco, cartao = cartao, foto = foto, rotulo = rotulo, nome = nome,
		arma = arma, detalhes = detalhes, aviso = aviso, contagem = contagem, barra = barra,
	}
end

---------------------------------------------------------------------------
function Combate.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	-- camada só para as faixas de dano (centro exato da tela, como a mira)
	local telaDano = Instance.new("ScreenGui")
	telaDano.Name = "IndicadorDano"
	telaDano.IgnoreGuiInset = true
	telaDano.ResetOnSpawn = false
	telaDano.DisplayOrder = 5
	telaDano.Parent = player:WaitForChild("PlayerGui")

	remotes:WaitForChild("Dano").OnClientEvent:Connect(function(origem)
		if typeof(origem) == "Vector3" then
			if #indicadores >= 6 then
				indicadores[1].pivo:Destroy()
				table.remove(indicadores, 1)
			end
			novoIndicador(telaDano, origem)
		end
	end)

	-- EM COMBATE (em cima das barras de vida, no canto inferior esquerdo)
	local emCombate = UI.painel({
		Name = "EmCombate", Size = UDim2.fromOffset(170, 30), Position = UDim2.new(0, 12, 1, -175), Visible = false, Parent = gui,
	})
	UI.texto({
		Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = "💀 EM COMBATE", Font = Enum.Font.GothamBlack,
		TextColor3 = VERMELHO, Parent = emCombate,
	})
	local tempoCombate = UI.novo("Frame", {
		Size = UDim2.new(1, -8, 0, 3), Position = UDim2.new(0, 4, 1, -4), BackgroundColor3 = VERMELHO, BorderSizePixel = 0, Parent = emCombate,
	})

	-- TELA DE MORTE
	local telaMorte, M = criarTelaMorte()
	local dadosMorte = nil -- o que o servidor mandou sobre quem matou
	local morreuEm = nil
	local preencher -- (definida logo abaixo)

	remotes:WaitForChild("Morte").OnClientEvent:Connect(function(dados)
		if typeof(dados) == "table" then
			dadosMorte = dados
			if morreuEm then
				-- a tela já abriu (Died chegou antes): preenche agora
				preencher()
			end
		end
	end)

	function preencher()
		local d = dadosMorte
		if d then
			M.titulo.Text = "VOCÊ FOI ABATIDO"
			M.cartao.Visible = true
			M.nome.Text = tostring(d.nome or "?")
			M.arma.Text = "🔫 " .. tostring(d.arma or "?")
			local partes = {}
			if d.vida and d.vidaMax then
				table.insert(partes, ("❤ Vida dele: %d/%d"):format(math.max(0, d.vida), d.vidaMax))
			end
			if d.distancia then
				table.insert(partes, ("📏 %d m"):format(math.floor(d.distancia * 0.28 + 0.5))) -- 1 stud ≈ 0,28 m
			end
			M.detalhes.Text = table.concat(partes, "   ·   ")
			M.foto.Image = ""
			if d.userId then
				task.spawn(function()
					local ok, img = pcall(Players.GetUserThumbnailAsync, Players, d.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
					if ok and dadosMorte == d then
						M.foto.Image = img
					end
				end)
			end
		else
			M.titulo.Text = "VOCÊ MORREU"
			M.cartao.Visible = false
		end
	end

	local function abrirTelaMorte()
		morreuEm = os.clock()
		preencher()
		telaMorte.Enabled = true
		M.fundo.BackgroundTransparency = 1
		TweenService:Create(M.fundo, TweenInfo.new(0.6), { BackgroundTransparency = 0.35 }):Play()
		M.titulo.TextTransparency = 1
		TweenService:Create(M.titulo, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	end

	local function fecharTelaMorte()
		telaMorte.Enabled = false
		dadosMorte = nil
		morreuEm = nil
	end

	local function ligarPersonagem(personagem: Model)
		fecharTelaMorte()
		local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(abrirTelaMorte)
		end
	end
	if player.Character then
		task.spawn(ligarPersonagem, player.Character)
	end
	player.CharacterAdded:Connect(ligarPersonagem)

	-- oferta do kit barato de Robux quando morre (Cliente/OfertaMorte.lua, Config.OfertaMorte)
	task.spawn(require(script.Parent.OfertaMorte).iniciar)
	-- caído e finalização (Cliente/FinalizacaoCliente.lua, Config.Caido)
	task.spawn(require(script.Parent.FinalizacaoCliente).iniciar)

	local proximaBarreira = 0
	RunService.RenderStepped:Connect(function()
		atualizarIndicadores()
		if os.clock() >= proximaBarreira then
			proximaBarreira = os.clock() + 0.1
			atualizarBarreiras()
		end

		-- em combate
		local ate = player:GetAttribute("EmCombateAte")
		local resta = if typeof(ate) == "number" then ate - workspace:GetServerTimeNow() else 0
		local vivo = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		emCombate.Visible = resta > 0 and vivo ~= nil and not telaMorte.Enabled
		if emCombate.Visible then
			tempoCombate.Size = UDim2.new(math.clamp(resta / Config.Combate.duracao, 0, 1), -8, 0, 3)
		end

		-- contagem da tela de morte
		if morreuEm then
			local falta = math.max(0, Config.TempoRespawn - (os.clock() - morreuEm))
			M.contagem.Text = if falta > 0 then ("Renascendo em %d"):format(math.ceil(falta)) else "Renascendo..."
			M.barra.Size = UDim2.fromScale(1 - falta / Config.TempoRespawn, 1)
		end

		-- contorno azul da proteção: os outros veem; em 1ª pessoa ele some só para mim (cobria os braços)
		local personagem = player.Character
		local escudo = personagem and personagem:FindFirstChild("EscudoProtecao")
		local contorno = escudo and escudo:FindFirstChild("ContornoProtecao")
		local cabeca = personagem and personagem:FindFirstChild("Head")
		if contorno and cabeca then
			contorno.Enabled = (workspace.CurrentCamera.CFrame.Position - cabeca.Position).Magnitude > 2 and not telaMorte.Enabled
		end
	end)
end

return Combate
