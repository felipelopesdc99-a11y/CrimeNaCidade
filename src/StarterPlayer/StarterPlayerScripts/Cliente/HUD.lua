--[[
	HUD
	- Canto superior esquerdo: nível (selo com estrela + barra de XP), banco, dinheiro sujo (com barra da bolsa),
	  proteção e missão atual.
	- Canto inferior esquerdo: VIDA, COLETE e ENERGIA com ícones; a barra deixa um "rastro" branco quando cai,
	  a tela pisca vermelho ao levar dano e o coração pulsa com pouca vida.
	- Canto inferior direito: munição da arma na mão.
	- Avisos no topo (com faixa colorida), objetivo e cadeia.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local UI = require(script.Parent.UI)
local InventarioUI = require(script.Parent.InventarioUI)

local player = Players.LocalPlayer
local HUD = {}
-- string.upper não mexe em letra acentuada ("Revólver" virava "REVóLVER")
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
local function maiusculas(s: string): string
	s = string.upper(s)
	for de, para in ACENTOS do
		s = string.gsub(s, de, para)
	end
	return s
end

local C = UI.CORES

local ESQ = Enum.TextXAlignment.Left
local DIR = Enum.TextXAlignment.Right
local COR_VIDA = Color3.fromRGB(232, 64, 76)
local COR_COLETE = Color3.fromRGB(70, 150, 255)
local COR_CAPACETE = Color3.fromRGB(120, 175, 95)
local COR_ENERGIA, COR_CANSADO = Color3.fromRGB(250, 196, 48), Color3.fromRGB(220, 96, 40)

function HUD.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	-- STATUS (canto superior esquerdo) -------------------------------------------------
	local status = UI.painel({
		Name = "Status", Size = UDim2.fromOffset(252, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(12, 12), Parent = gui,
	})
	UI.novo("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8), Parent = status,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = status })

	-- linha com ícone + texto
	local function linhaIcone(icone: string, cor: Color3, ordem: number, tamanhoTexto: number?)
		local l = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = ordem, Parent = status })
		UI.icone(icone, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(0, 2), ImageColor3 = cor, Parent = l })
		local t = UI.texto({
			Size = UDim2.new(1, -26, 1, 0), Position = UDim2.fromOffset(26, 0), Text = "", TextScaled = false,
			TextSize = tamanhoTexto or 17, TextXAlignment = ESQ, TextColor3 = C.texto, Parent = l,
		})
		return t, l
	end

	-- nível: selo redondo + nome + barra de XP
	local topo = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 1, Parent = status })
	local seloNivel = UI.novo("Frame", { Size = UDim2.fromOffset(40, 40), BackgroundColor3 = C.amarelo, Parent = topo })
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seloNivel })
	UI.brilho(seloNivel, 0.7)
	local numNivel = UI.texto({ Size = UDim2.fromScale(0.7, 0.55), Position = UDim2.fromScale(0.15, 0.22), Text = "1", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(60, 40, 0), Parent = seloNivel })
	local lblNivel = UI.texto({
		Size = UDim2.new(1, -50, 0, 18), Position = UDim2.fromOffset(50, 2), Text = "", TextScaled = false, TextSize = 16,
		TextColor3 = C.amarelo, TextXAlignment = ESQ, Font = Enum.Font.GothamBlack, Parent = topo,
	})
	local fundoXP = UI.novo("Frame", { Size = UDim2.new(1, -50, 0, 8), Position = UDim2.fromOffset(50, 26), BackgroundColor3 = C.linha, BorderSizePixel = 0, Parent = topo })
	UI.cantos(fundoXP, 4)
	local barraXP = UI.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.amarelo, BorderSizePixel = 0, Parent = fundoXP })
	UI.cantos(barraXP, 4)
	UI.brilho(barraXP, 0.7)

	local lblDinheiro = linhaIcone("banco", C.verde, 2, 18)
	lblDinheiro.TextColor3 = Color3.fromRGB(130, 236, 150)
	lblDinheiro.Font = Enum.Font.GothamBlack
	local lblBolsa = linhaIcone("dinheiro", C.amarelo, 3)
	local lblProtecao, linhaProtecao = linhaIcone("escudo", COR_COLETE, 4, 16)
	lblProtecao.TextColor3 = Color3.fromRGB(140, 200, 255)
	local lblMissao = linhaIcone("missoes", Color3.fromRGB(150, 190, 255), 5, 13)
	lblMissao.Font = Enum.Font.GothamMedium
	lblMissao.TextColor3 = Color3.fromRGB(190, 210, 255)
	lblMissao.TextTruncate = Enum.TextTruncate.AtEnd
	local dicaTeclas = UI.texto({
		Size = UDim2.new(1, 0, 0, 14), Text = "TAB/M celular  ·  ALT solta o mouse", Font = Enum.Font.GothamMedium, TextScaled = false,
		TextSize = 11, TextColor3 = C.cinza, TextXAlignment = ESQ, LayoutOrder = 9, Parent = status,
	})
	-- CELULAR (Felipe, 05/12: "tem muita informação na tela no mobile"): painel mais estreito, sem a linha da missão
	-- (está no app Missões) e sem a dica de teclado; o sujo mostra só o valor (o limite aparece na Mochila)
	local atualizarAtributos
	local toqueAntes = nil
	task.spawn(function()
		while dicaTeclas.Parent do
			local toque = UI.compacto()
			if toque ~= toqueAntes then
				toqueAntes = toque
				dicaTeclas.Visible = not toque
				status.Size = UDim2.fromOffset(if toque then Config.Toque.larguraPainel else 252, 0)
				lblMissao.Parent.Visible = not toque and lblMissao.Text ~= ""
				if atualizarAtributos then
					atualizarAtributos()
				end
			end
			task.wait(1)
		end
	end)

	task.spawn(function()
		local valor = player:WaitForChild("leaderstats"):WaitForChild("Banco")
		local function atualizar()
			lblDinheiro.Text = UI.dinheiro(valor.Value)
		end
		valor.Changed:Connect(atualizar)
		atualizar()
	end)

	function atualizarAtributos()
		local limite = player:GetAttribute("MaxBolsa") or Config.Assalto.maxBolsa or 0
		local sujo = UI.dinheiro(player:GetAttribute("Bolsa") or 0)
		lblBolsa.Text = if limite > 0 and not UI.compacto() then ("%s  /  %s sujo"):format(sujo, UI.dinheiro(limite)) else ("%s sujo"):format(sujo)
	end
	player:GetAttributeChangedSignal("Bolsa"):Connect(atualizarAtributos)
	player:GetAttributeChangedSignal("MaxBolsa"):Connect(atualizarAtributos)

	local function atualizarMissao()
		local m = Config.Missoes[player:GetAttribute("MissaoIndice") or 1]
		local p = player:GetAttribute("MissaoProgresso") or 0
		lblMissao.Parent.Visible = m ~= nil and not UI.compacto()
		if m then
			local prog = if m.meta >= 100 then ("$%d/$%d"):format(p, m.meta) else ("%d/%d"):format(p, m.meta)
			lblMissao.Text = ("%s (%s)"):format(m.titulo, prog)
		end
	end
	player:GetAttributeChangedSignal("MissaoIndice"):Connect(atualizarMissao)
	player:GetAttributeChangedSignal("MissaoProgresso"):Connect(atualizarMissao)
	atualizarMissao()

	local function atualizarNivel()
		local nivel = player:GetAttribute("NivelPersonagem") or 1
		local xp = player:GetAttribute("XPPersonagem") or 0
		local prox = player:GetAttribute("XPProxPersonagem") or 0
		local pct = math.floor(Niveis.bonusNivel(nivel, "vida") * 100 + 0.5)
		numNivel.Text = tostring(nivel)
		lblNivel.Text = if pct > 0 then ("Nível %d  ·  +%d%%"):format(nivel, pct) else ("Nível %d"):format(nivel)
		TweenService:Create(barraXP, TweenInfo.new(0.3), { Size = UDim2.fromScale(if prox > 0 then math.clamp(xp / prox, 0, 1) else 1, 1) }):Play()
	end
	for _, nome in { "NivelPersonagem", "XPPersonagem", "XPProxPersonagem" } do
		player:GetAttributeChangedSignal(nome):Connect(atualizarNivel)
	end
	atualizarNivel()
	atualizarAtributos()

	-- VIDA, COLETE E ENERGIA (canto inferior esquerdo) ----------------------------------
	local barras = UI.painel({ Name = "Barras", Size = UDim2.fromOffset(270, 127), Position = UDim2.new(0, 12, 1, -139), Parent = gui })
	-- celular: o canto de baixo à esquerda é do direcional do dedo; as barras vão para baixo do painel de dinheiro
	local function posicaoBarras()
		if UI.compacto() then
			local escala = UI.escalaHUD()
			local base = (status.AbsolutePosition.Y + status.AbsoluteSize.Y - gui.AbsolutePosition.Y) / escala
			barras.Position = UDim2.fromOffset(12, base + 6)
		else
			barras.Position = UDim2.new(0, 12, 1, -139)
		end
	end
	status:GetPropertyChangedSignal("AbsoluteSize"):Connect(posicaoBarras)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(posicaoBarras)
	task.defer(posicaoBarras)
	local function barra(y: number, icone: string, cor: Color3)
		local iconeImg = UI.icone(icone, { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(10, y), ImageColor3 = cor, Parent = barras })
		local fundo = UI.novo("Frame", {
			Size = UDim2.new(1, -100, 0, 14), Position = UDim2.fromOffset(40, y + 4), BackgroundColor3 = C.linha, BorderSizePixel = 0, Parent = barras,
		})
		UI.cantos(fundo, 7)
		local rastro = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = fundo })
		UI.cantos(rastro, 7)
		local cheio = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = cor, BorderSizePixel = 0, ZIndex = 2, Parent = fundo })
		UI.cantos(cheio, 7)
		UI.brilho(cheio, 0.65)
		local txt = UI.texto({
			Size = UDim2.fromOffset(48, 18), Position = UDim2.new(1, -54, 0, y + 2), Text = "", TextScaled = false, TextSize = 16,
			Font = Enum.Font.GothamBlack, TextXAlignment = DIR, Parent = barras,
		})
		return { cheio = cheio, rastro = rastro, txt = txt, icone = iconeImg, fundo = fundo, y = y, valor = 1, rastroValor = 1, caiuEm = 0 }
	end
	local bVida = barra(9, "vida", COR_VIDA)
	local bColete = barra(38, "escudo", COR_COLETE)
	local bCapacete = barra(67, "escudo", COR_CAPACETE) -- capacete: protege só a cabeça
	local bEnergia = barra(96, "energia", COR_ENERGIA)
	-- celular: colete/capacete zerados somem e as barras ficam mais juntas (o painel encolhe)
	local function arrumarBarras(toque: boolean)
		local passo = if toque then 24 else 29
		local y = 9
		for _, b in { bVida, bColete, bCapacete, bEnergia } do
			local ver = not toque or b == bVida or b == bEnergia or b.valor > 0.001
			b.icone.Visible, b.fundo.Visible, b.txt.Visible = ver, ver, ver
			if ver then
				if b.y ~= y then
					b.y = y
					if b ~= bVida then
						b.icone.Position = UDim2.fromOffset(10, y)
					end
					b.fundo.Position = UDim2.fromOffset(40, y + 4)
					b.txt.Position = UDim2.new(1, -54, 0, y + 2)
				end
				y += passo
			end
		end
		local largura = if toque then Config.Toque.larguraPainel else 270
		local altura = y - passo + 22 + 9
		if barras.Size.X.Offset ~= largura or barras.Size.Y.Offset ~= altura then
			barras.Size = UDim2.fromOffset(largura, altura)
		end
	end
	-- o rastro branco espera um pouco e alcança a barra devagar (mostra quanto você acabou de perder)
	local function definir(b, fracao: number, dt: number)
		fracao = math.clamp(fracao, 0, 1)
		if fracao < b.valor - 0.001 then
			b.caiuEm = os.clock()
		end
		b.valor = fracao
		b.cheio.Size = UDim2.fromScale(fracao, 1)
		if fracao >= b.rastroValor then
			b.rastroValor = fracao
		elseif os.clock() - b.caiuEm > 0.3 then
			b.rastroValor = math.max(fracao, b.rastroValor - dt * 0.9)
		end
		b.rastro.Size = UDim2.fromScale(b.rastroValor, 1)
	end

	-- pisca vermelho na tela ao levar dano
	local flash = UI.novo("Frame", {
		Name = "Dano", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(200, 0, 0), BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 0, Parent = gui,
	})
	UI.novo("UIGradient", { -- só nas bordas
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.85), NumberSequenceKeypoint.new(0.8, 0.85), NumberSequenceKeypoint.new(1, 0),
		}), Parent = flash,
	})
	local vidaAntes = nil

	-- MUNIÇÃO (canto inferior direito; o celular agora é só um ícone no meio da lateral) --------------------------------
	local painelMunicao = UI.painel({ Name = "Municao", Size = UDim2.fromOffset(210, 74), Position = UDim2.new(1, -226, 1, -86), Visible = false, Parent = gui })
	local lblArma = UI.texto({
		Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 8), TextXAlignment = DIR, TextScaled = false, TextSize = 14,
		Font = Enum.Font.GothamBold, TextColor3 = C.cinza, Parent = painelMunicao,
	})
	local lblMunicao = UI.texto({ Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 28), TextXAlignment = DIR, Font = Enum.Font.GothamBlack, Parent = painelMunicao })

	-- OBJETIVO e CADEIA ------------------------------------------------------------------
	local lblObjetivo = UI.texto({
		Size = UDim2.fromOffset(420, 30), Position = UDim2.new(0.5, -210, 1, -130), Visible = false,
		TextColor3 = Color3.fromRGB(255, 220, 120), TextStrokeTransparency = 0.3, Parent = gui,
	})
	local function atualizarObjetivo()
		local t = player:GetAttribute("ObjetivoTexto")
		lblObjetivo.Visible = t ~= nil
		lblObjetivo.Text = t or ""
	end
	player:GetAttributeChangedSignal("ObjetivoTexto"):Connect(atualizarObjetivo)
	atualizarObjetivo()

	local lblCadeia = UI.texto({
		Size = UDim2.fromOffset(360, 40), Position = UDim2.new(0.5, -180, 0, 12), Visible = false,
		TextColor3 = Color3.fromRGB(255, 170, 60), TextStrokeTransparency = 0.3, Parent = gui,
	})

	RunService.RenderStepped:Connect(function(dt)
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		barras.Visible = hum ~= nil
		status.Visible = hum ~= nil
		if hum then
			local vida = math.max(0, hum.Health)
			definir(bVida, vida / hum.MaxHealth, dt)
			bVida.txt.Text = tostring(math.ceil(vida))
			if vidaAntes and vida < vidaAntes - 0.5 then
				flash.BackgroundTransparency = 0.35
				TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			end
			vidaAntes = vida
			-- coração pulsa com pouca vida
			local pouca = vida / hum.MaxHealth < 0.3 and vida > 0
			local pulso = if pouca then 22 + math.sin(os.clock() * 8) * 4 else 22
			bVida.icone.Size = UDim2.fromOffset(pulso, pulso)
			bVida.icone.Position = UDim2.fromOffset(10 + (22 - pulso) / 2, 9 + (22 - pulso) / 2)
		else
			vidaAntes = nil
		end
		-- colete e capacete: barra cheia = máximo da raridade; o ícone fica na cor da raridade
		for _, b in { { b = bColete, chave = "Colete", cfg = Config.Colete, cor = COR_COLETE }, { b = bCapacete, chave = "Capacete", cfg = Config.Capacete, cor = COR_CAPACETE } } do
			local pontos = player:GetAttribute(b.chave) or 0
			local max = player:GetAttribute(b.chave .. "Max") or b.cfg.protecao
			definir(b.b, pontos / math.max(1, max), dt)
			b.b.txt.Text = tostring(math.ceil(pontos))
			local r = player:GetAttribute(b.chave .. "Raridade")
			local R = r and r ~= "comum" and Config.Raridades[r]
			b.b.icone.ImageColor3 = if R then R.cor else b.cor
		end

		local tool = personagem and personagem:FindFirstChildOfClass("Tool")
		local nome = tool and tool:GetAttribute("Arma")
		-- (no celular a munição aparece no botão ATIRAR: ControlesToque.lua)
		if nome and Config.Armas[nome] and Config.Armas[nome].tipo ~= "branca" and not player:GetAttribute("CelularAberto") and not UI.toque() then
			painelMunicao.Visible = true -- (some com o celular aberto: ficava por cima do aparelho)
			lblArma.Text = maiusculas(Config.Armas[nome].nome or nome)
			if tool:GetAttribute("Recarregando") then
				lblMunicao.Text = "RECARREGANDO..."
				lblMunicao.TextColor3 = C.amarelo
			else
				local m = tool:GetAttribute("Municao") or 0
				local reserva = InventarioUI.dados.itens[Config.Armas[nome].municao] or 0
				lblMunicao.Text = ("%d  <font size=\"20\" color=\"#a0a6bc\">/ %d</font>"):format(m, reserva) -- no pente / no inventário
				lblMunicao.RichText = true
				lblMunicao.TextColor3 = if m == 0 then C.vermelho else C.texto
			end
		else
			painelMunicao.Visible = false
		end

		local energia = player:GetAttribute("Energia") or Config.Movimento.energiaMax
		local energiaMax = player:GetAttribute("EnergiaMax") or Config.Movimento.energiaMax
		definir(bEnergia, energia / energiaMax, dt)
		local piscar = os.clock() - (player:GetAttribute("SemEnergia") or 0) < 0.4
		local cansado = player:GetAttribute("Cansado") or piscar
		bEnergia.cheio.BackgroundColor3 = if cansado then COR_CANSADO else COR_ENERGIA
		bEnergia.icone.ImageColor3 = if cansado then COR_CANSADO else COR_ENERGIA
		bEnergia.txt.Text = tostring(math.floor(energia))
		arrumarBarras(UI.compacto())

		local protegidoAte = player:GetAttribute("ProtegidoAte")
		local restante = protegidoAte and protegidoAte - workspace:GetServerTimeNow()
		if player:GetAttribute("EmTutorial") then
			linhaProtecao.Visible = true
			lblProtecao.Text = "Proteção (tutorial)"
		elseif restante and restante > 0 then
			linhaProtecao.Visible = true
			lblProtecao.Text = ("Proteção  %d:%02d"):format(math.floor(restante / 60), math.floor(restante % 60))
		else
			linhaProtecao.Visible = false
		end

		local soltura = player:GetAttribute("SolturaEm")
		if soltura then
			lblCadeia.Visible = true
			lblCadeia.Text = ("🔒 Você sai da cadeia em %ds"):format(math.max(0, math.ceil(soltura - workspace:GetServerTimeNow())))
		else
			lblCadeia.Visible = false
		end
	end)

	-- AVISOS (topo, centro): cartão com faixa colorida e sino ------------------------------
	local avisos = UI.novo("Frame", {
		Size = UDim2.new(0, 460, 0, 240), Position = UDim2.new(0.5, -230, 0, 84), BackgroundTransparency = 1, Parent = gui,
	})
	UI.novo("UIListLayout", {
		Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = avisos,
	})
	local contador = 0
	-- HUD.avisar(texto, cor): o mesmo aviso, chamado de outro script do cliente (ex.: Tutorial)
	local function avisar(texto, cor)
		contador += 1
		cor = cor or C.texto
		local aviso = UI.painel({ Size = UDim2.new(1, 0, 0, 40), LayoutOrder = contador, BackgroundTransparency = 0.08, Parent = avisos })
		local faixa = UI.novo("Frame", { Size = UDim2.new(0, 5, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = cor, BorderSizePixel = 0, Parent = aviso })
		UI.cantos(faixa, 3)
		UI.icone("sino", { Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 18, 0.5, -9), ImageColor3 = cor, Parent = aviso })
		local t = UI.texto({
			Size = UDim2.new(1, -54, 1, -12), Position = UDim2.fromOffset(44, 6), Text = texto, TextColor3 = C.texto,
			TextXAlignment = ESQ, Parent = aviso,
		})
		UI.novo("UITextSizeConstraint", { MaxTextSize = 17, Parent = t })
		task.delay(4, function()
			if aviso.Parent then
				TweenService:Create(aviso, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
				TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				task.wait(0.3)
				aviso:Destroy()
			end
		end)
		local lista = {}
		for _, c in avisos:GetChildren() do
			if c:IsA("Frame") then
				table.insert(lista, c)
			end
		end
		if #lista > 4 then
			table.sort(lista, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)
			lista[1]:Destroy()
		end
	end
	HUD.avisar = avisar
	remotes:WaitForChild("Notificar").OnClientEvent:Connect(avisar)
end

return HUD
