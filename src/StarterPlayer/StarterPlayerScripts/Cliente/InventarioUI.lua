--[[
	CELULAR — sempre na lateral direita da tela, centralizado, com uma ponta aparecendo.
	Abrir: I ou M, ou clique na ponta (segure ALT para soltar o mouse). No celular/tablet: toque.
	Aberto, a câmera continua girando com o mouse; para clicar nos apps, segure ALT.
	Tela inicial com aplicativos:
	  🎒 Mochila   — dinheiro, armas, munição, itens roubados, consumíveis (Usar / Largar)
	  ⭐ Skills    — nível do personagem (bônus automático em tudo) e nível dos trabalhos
	  📋 Missões   — missão atual com progresso e a lista de missões
	  🗺 Guia      — onde fica cada coisa e as teclas
	  🚗 Garagem   — veículos comprados: Chamar / Guardar
	  👥 Facção    — criar, convites, membros (líder convida e expulsa), sair
	  🏆 Ranking   — ranking mundial de jogadores e facções
	Para adicionar um app novo: crie uma função em APPS e um ícone em ICONES.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local InventarioUI = {}
InventarioUI.dados = { itens = {}, armas = {} } -- última versão do inventário enviada pelo servidor

local VERDE = Color3.fromRGB(40, 160, 80)
local VERMELHO = Color3.fromRGB(170, 55, 55)
local AMARELO = Color3.fromRGB(255, 205, 70)
local CINZA = Color3.fromRGB(165, 165, 180)
local FUNDO_LINHA = Color3.fromRGB(40, 42, 56)

local LARGURA, ALTURA = 300, 580
local PONTA = 44 -- quanto do celular fechado aparece na borda da tela
local TweenService = game:GetService("TweenService")

function InventarioUI.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local acao = remotes:WaitForChild("InventarioAcao")

	-- CORPO DO CELULAR (lado direito, centralizado na altura)
	local corpo = UI.novo("Frame", {
		Name = "Celular", Size = UDim2.fromOffset(LARGURA, ALTURA), Position = UDim2.new(1, -16, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Color3.fromRGB(12, 12, 16), BorderSizePixel = 0,
		Visible = false, ZIndex = 8, Parent = gui,
	})
	UI.cantos(corpo, 34)
	UI.novo("UIStroke", { Color = Color3.fromRGB(70, 70, 85), Thickness = 2, Parent = corpo })
	local escala = UI.novo("UIScale", { Parent = corpo })
	local function ajustarEscala()
		local altura = workspace.CurrentCamera.ViewportSize.Y
		escala.Scale = math.clamp((altura - 60) / ALTURA, 0.55, 1)
	end
	-- aberto: inteiro na tela · fechado: só a ponta esquerda aparece na borda direita
	local aberto = false
	local function posicao(estaAberto: boolean): UDim2
		if estaAberto then
			return UDim2.new(1, -16, 0.5, 0)
		end
		return UDim2.new(1, LARGURA * escala.Scale - PONTA, 0.5, 0)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		ajustarEscala()
		corpo.Position = posicao(aberto)
	end)
	ajustarEscala()
	corpo.Position = posicao(false)

	local tela = UI.novo("Frame", {
		Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Color3.fromRGB(26, 28, 40), BorderSizePixel = 0, ClipsDescendants = true, Parent = corpo,
	})
	UI.cantos(tela, 26)
	UI.novo("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(40, 36, 70), Color3.fromRGB(18, 20, 30)), Rotation = 90, Parent = tela,
	})

	-- barra de cima: hora, sinal, fechar
	local hora = UI.texto({
		Size = UDim2.fromOffset(80, 18), Position = UDim2.fromOffset(18, 8), Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, Parent = tela,
	})
	UI.texto({ Size = UDim2.fromOffset(60, 16), Position = UDim2.new(1, -110, 0, 9), Text = "📶 🔋", Parent = tela })
	local fechar = UI.botao({
		Size = UDim2.fromOffset(30, 22), Position = UDim2.new(1, -42, 0, 6),
		BackgroundColor3 = Color3.fromRGB(190, 50, 50), Text = "✕", Parent = tela,
	})
	-- (o celular aberto NÃO solta o mouse: a câmera continua girando; segure ALT para clicar)
	task.spawn(function()
		while true do
			hora.Text = os.date("%H:%M")
			task.wait(20)
		end
	end)

	-- área de conteúdo
	local conteudo = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 1, -66), Position = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, Parent = tela,
	})
	-- dica: com teclado, segure ALT para soltar o mouse e clicar
	if UserInputService.KeyboardEnabled then
		UI.texto({
			Size = UDim2.new(1, -20, 0, 13), Position = UDim2.new(0, 10, 1, -31), TextScaled = false, TextSize = 11,
			Text = "Segure ALT para clicar · I ou M fecha", Font = Enum.Font.GothamMedium, TextColor3 = CINZA, Parent = tela,
		})
	end

	-- barrinha de "home" embaixo
	local home = UI.novo("TextButton", {
		Size = UDim2.fromOffset(110, 6), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(200, 200, 210), Text = "", AutoButtonColor = true, Parent = tela,
	})
	UI.cantos(home, 3)

	-- TELA INICIAL
	local telaInicial = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = conteudo })
	UI.texto({ Size = UDim2.new(1, -32, 0, 40), Position = UDim2.fromOffset(16, 10), Text = "", Font = Enum.Font.GothamBlack, Name = "Relogio", Parent = telaInicial })
	UI.texto({
		Size = UDim2.new(1, -32, 0, 18), Position = UDim2.fromOffset(16, 52), Font = Enum.Font.Gotham, TextColor3 = CINZA,
		Text = "Olá, " .. player.DisplayName, Parent = telaInicial,
	})
	local grade = UI.novo("Frame", { Size = UDim2.new(1, -24, 1, -100), Position = UDim2.fromOffset(12, 90), BackgroundTransparency = 1, Parent = telaInicial })
	UI.novo("UIGridLayout", {
		CellSize = UDim2.fromOffset(78, 92), CellPadding = UDim2.fromOffset(10, 14),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grade,
	})

	-- TELA DE APP
	local telaApp = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = conteudo })
	local voltar = UI.botao({
		Size = UDim2.fromOffset(40, 30), Position = UDim2.fromOffset(10, 4), BackgroundColor3 = Color3.fromRGB(55, 58, 78), Text = "‹", Parent = telaApp,
	})
	local tituloApp = UI.texto({
		Size = UDim2.new(1, -70, 0, 26), Position = UDim2.fromOffset(58, 6), Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Parent = telaApp,
	})
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -44), Position = UDim2.fromOffset(8, 42),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = telaApp,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })

	-- AJUDANTES PARA MONTAR AS LINHAS DOS APPS
	local ordem = 0
	local function secao(titulo: string)
		ordem += 1
		UI.texto({
			Size = UDim2.new(1, -6, 0, 22), Text = titulo, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = AMARELO, LayoutOrder = ordem, Parent = lista,
		})
	end
	local function linha(texto: string, detalhe: string?, botoes)
		ordem += 1
		botoes = botoes or {}
		local l = UI.painel({
			Size = UDim2.new(1, -6, 0, if detalhe then 52 else 38), BackgroundColor3 = FUNDO_LINHA,
			BackgroundTransparency = 0, LayoutOrder = ordem, Parent = lista,
		})
		local largura = 1 - 0.25 * #botoes
		UI.texto({
			Size = UDim2.new(largura, -12, 0, 20), Position = UDim2.fromOffset(8, if detalhe then 6 else 9),
			Text = texto, TextXAlignment = Enum.TextXAlignment.Left, Parent = l,
		})
		if detalhe then
			UI.texto({
				Size = UDim2.new(largura, -12, 0, 16), Position = UDim2.fromOffset(8, 29), Text = detalhe, TextScaled = false,
				TextSize = 11, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = CINZA,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = l,
			})
		end
		for i, b in botoes do
			local botao = UI.botao({
				Size = UDim2.new(0.23, 0, 0, 28), Position = UDim2.new(1 - 0.25 * (#botoes - i + 1), 4, 0.5, -14),
				BackgroundColor3 = b.cor, Text = b.rotulo, Parent = l,
			})
			botao.MouseButton1Click:Connect(b.acao)
		end
	end
	local function barra(fracao: number, cor: Color3)
		ordem += 1
		local fundo = UI.novo("Frame", {
			Size = UDim2.new(1, -6, 0, 8), BackgroundColor3 = Color3.fromRGB(55, 55, 68), BorderSizePixel = 0,
			LayoutOrder = ordem, Parent = lista,
		})
		UI.cantos(fundo, 4)
		local cheio = UI.novo("Frame", { Size = UDim2.fromScale(math.clamp(fracao, 0, 1), 1), BackgroundColor3 = cor, BorderSizePixel = 0, Parent = fundo })
		UI.cantos(cheio, 4)
	end
	local function nada()
		linha("— nada —", nil, nil)
	end

	-- APPS ---------------------------------------------------------------
	local APPS = {}

	function APPS.Mochila()
		local d = InventarioUI.dados
		secao("💰 DINHEIRO")
		local ls = player:FindFirstChild("leaderstats")
		local banco = ls and ls:FindFirstChild("Banco")
		linha("🏦 Banco: " .. UI.dinheiro(banco and banco.Value or 0), "Seguro. Não se perde ao morrer.", nil)
		local sujo = player:GetAttribute("Bolsa") or 0
		linha("💵 Sujo: " .. UI.dinheiro(sujo), "Cai se morrer. Lave para ir ao banco.",
			if sujo > 0 then { { rotulo = "Largar", cor = VERMELHO, acao = function() acao:FireServer("largar", "sujo", "") end } } else nil)
		linha("🏚 Esconderijo: " .. UI.dinheiro(player:GetAttribute("SujoGuardado") or 0),
			("Ratos comem %d%% a cada %d min."):format(math.floor(Config.Esconderijo.perdaRatos * 100 + 0.5), Config.Esconderijo.intervaloRatos // 60), nil)

		secao("🔫 ARMAS")
		local armas = table.clone(d.armas)
		table.sort(armas, function(a, b)
			return Config.Armas[a].ordem < Config.Armas[b].ordem
		end)
		for _, nome in armas do
			local info = Config.Armas[nome]
			linha(nome, ("Pente %d · %s"):format(info.pente, Config.Itens[info.municao].nome), {
				{ rotulo = "Largar", cor = VERMELHO, acao = function() acao:FireServer("largar", "arma", nome) end },
			})
		end
		if #armas == 0 then
			nada()
		end

		for _, g in { { tipo = "municao", titulo = "🎯 MUNIÇÃO" }, { tipo = "roubado", titulo = "💎 ITENS ROUBADOS" }, { tipo = "consumivel", titulo = "🍱 CONSUMÍVEIS" } } do
			secao(g.titulo)
			local ids = {}
			for id, n in d.itens do
				if Config.Itens[id] and Config.Itens[id].tipo == g.tipo and n > 0 then
					table.insert(ids, id)
				end
			end
			table.sort(ids, function(a, b)
				return Config.Itens[a].ordem < Config.Itens[b].ordem
			end)
			for _, id in ids do
				local info, n = Config.Itens[id], d.itens[id]
				local detalhe, botoes = nil, {}
				if g.tipo == "roubado" then
					detalhe = ("Receptador paga %s (sujo)"):format(UI.dinheiro(info.valor * n))
				elseif g.tipo == "consumivel" then
					detalhe = if info.cura then ("+%d de vida"):format(info.cura) else "Enche a energia"
					table.insert(botoes, { rotulo = "Usar", cor = VERDE, acao = function() acao:FireServer("usar", "item", id) end })
				end
				table.insert(botoes, { rotulo = "Largar", cor = VERMELHO, acao = function() acao:FireServer("largar", "item", id) end })
				linha(("%s %s x%d"):format(info.emoji, info.nome, n), detalhe, botoes)
			end
			if #ids == 0 then
				nada()
			end
		end
	end

	function APPS.Skills()
		local nivel = player:GetAttribute("NivelPersonagem") or 1
		local xp = player:GetAttribute("XPPersonagem") or 0
		local prox = player:GetAttribute("XPProxPersonagem") or 0
		local P = Config.Personagem
		secao(("🧍 PERSONAGEM — NÍVEL %d / %d"):format(nivel, P.maxNivel))
		barra(if prox > 0 then xp / prox else 1, AMARELO)
		linha(if prox > 0 then ("%d / %d XP"):format(xp, prox) else "Nível máximo",
			"Cada nível melhora tudo um pouco, sozinho", nil)
		for _, a in P.exibicao do
			local maximo = math.floor((P.bonusNoMaximo[a.id] or 0) * 100 + 0.5)
			local agora = math.floor(Niveis.bonusNivel(nivel, a.id) * 100 + 0.5)
			linha(("%s %s: +%d%%"):format(a.emoji, a.nome, agora),
				if maximo > 0 then ("no nível %d: +%d%%"):format(P.maxNivel, maximo) else "não muda com o nível", nil)
		end

		secao("💼 TRABALHOS")
		for trabalho, nome in Config.Habilidades.nomes do
			local nv = player:GetAttribute("Nivel_" .. trabalho) or 1
			local x = player:GetAttribute("XP_" .. trabalho) or 0
			local p = player:GetAttribute("XPProx_" .. trabalho) or 0
			local bonus = math.floor((Niveis.bonusPagamento(nv) - 1) * 100 + 0.5)
			local rapido = math.floor((1 - Niveis.fatorTempo(nv)) * 100 + 0.5)
			linha(("%s nível %d"):format(nome, nv), ("+%d%% pagamento · %d%% mais rápido"):format(bonus, rapido), nil)
			barra(if p > 0 then x / p else 1, VERDE)
		end
	end

	function APPS.Missoes()
		local indice = player:GetAttribute("MissaoIndice") or 1
		local progresso = player:GetAttribute("MissaoProgresso") or 0
		local atual = Config.Missoes[indice]
		secao("▶ MISSÃO ATUAL")
		if atual then
			linha(atual.titulo, atual.texto, nil)
			barra(progresso / atual.meta, AMARELO)
			local premio = if atual.dinheiro > 0 then ("$%d + %d XP"):format(atual.dinheiro, atual.xp) else ("%d XP"):format(atual.xp)
			linha(("Progresso: %s / %s"):format(
				if atual.meta >= 100 then UI.dinheiro(progresso) else tostring(progresso),
				if atual.meta >= 100 then UI.dinheiro(atual.meta) else tostring(atual.meta)
			), "Recompensa: " .. premio, nil)
		else
			linha("🏆 Todas as missões feitas!", "Novas missões chegam nas próximas atualizações.", nil)
		end
		secao("📋 TODAS")
		for i, m in Config.Missoes do
			local marca = if i < indice then "✔" elseif i == indice then "▶" else "🔒"
			linha(("%s %s"):format(marca, m.titulo), if i <= indice then m.texto else "Complete a anterior para liberar", nil)
		end
	end

	function APPS.Garagem()
		local comprados = {}
		for _, id in string.split(player:GetAttribute("VeiculosComprados") or "", ",") do
			if Config.Veiculos[id] then
				table.insert(comprados, id)
			end
		end
		table.sort(comprados, function(a, b)
			return Config.Veiculos[a].ordem < Config.Veiculos[b].ordem
		end)
		local ativo = player:GetAttribute("VeiculoAtivo") or ""
		local evento = remotes:WaitForChild("Veiculo")
		secao("🚗 SEUS VEÍCULOS")
		for _, id in comprados do
			local v = Config.Veiculos[id]
			local emoji = if v.tipo == "moto" then "🏍" elseif v.tipo == "bike" then "🚲" else "🚗"
			if id == ativo then
				linha(("%s %s"):format(emoji, v.nome), "Na rua agora · E perto dele para dirigir", {
					{ rotulo = "Guardar", cor = VERMELHO, acao = function() evento:FireServer("guardar") end },
				})
			else
				linha(("%s %s"):format(emoji, v.nome), ("Vel. máx %d km/h"):format(v.velocidade), {
					{ rotulo = "Chamar", cor = VERDE, acao = function() evento:FireServer("chamar", id) end },
				})
			end
		end
		if #comprados == 0 then
			linha("Nenhum veículo ainda", "Compre na 🏎 concessionária, perto do spawn", nil)
		end
		secao("🎮 COMO DIRIGIR")
		linha("E perto do veículo: entrar", "W/S acelera e freia · A/D vira · Espaço sai", nil)
		linha("Chamar de novo troca o veículo", "Só você dirige os seus veículos", nil)
	end

	-- FACÇÃO -------------------------------------------------------------
	local desenhar -- (definida mais abaixo; os apps chamam quando chega resposta do servidor)
	local nomeDigitado = ""
	local infoFaccao = nil -- { nome, membros = { {id, nome, lider, online} } } (vem do servidor)
	local buscandoInfo = false
	local function pedirFaccao(acao: string, arg)
		task.spawn(function()
			remotes:WaitForChild("Faccao"):InvokeServer(acao, arg)
		end)
	end
	local function campoTexto(placeholder: string, texto: string, aoMudar)
		ordem += 1
		local caixa = UI.novo("TextBox", {
			Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = Color3.fromRGB(55, 58, 78), BorderSizePixel = 0,
			PlaceholderText = placeholder, Text = texto, TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = CINZA,
			Font = Enum.Font.GothamMedium, TextSize = 14, ClearTextOnFocus = false, LayoutOrder = ordem, Parent = lista,
		})
		UI.cantos(caixa, 8)
		caixa:GetPropertyChangedSignal("Text"):Connect(function()
			aoMudar(caixa.Text)
		end)
		return caixa
	end

	function APPS.Faccao()
		local id = player:GetAttribute("FaccaoId") or ""
		local F = Config.Faccoes
		if id == "" then
			infoFaccao = nil
			local convites = player:GetAttribute("ConvitesFaccao") or ""
			if convites ~= "" then
				secao("📨 CONVITES")
				for _, c in string.split(convites, ";") do
					local cid, cnome = string.match(c, "^([^|]+)|(.+)$")
					if cid then
						linha(cnome, "Te convidaram para entrar", {
							{ rotulo = "Entrar", cor = VERDE, acao = function() pedirFaccao("aceitar", cid) end },
							{ rotulo = "Não", cor = VERMELHO, acao = function() pedirFaccao("recusar", cid) end },
						})
					end
				end
			end
			secao("➕ CRIAR FACÇÃO")
			linha(("Custa %s do banco"):format(UI.dinheiro(F.preco)), ("Nome de %d a %d letras, sem acento"):format(F.minNome, F.maxNome), nil)
			campoTexto("Nome da facção", nomeDigitado, function(t)
				nomeDigitado = t
			end)
			linha("Criar facção", "Você vira o líder e convida os outros", {
				{ rotulo = "Criar", cor = VERDE, acao = function() pedirFaccao("criar", nomeDigitado) end },
			})
			secao("ℹ COMO FUNCIONA")
			linha("Facções valem em todos os servidores", "Abates e dinheiro dos membros contam no 🏆 Ranking", nil)
			return
		end

		local lider = player:GetAttribute("FaccaoLider") == true
		secao(("👥 %s"):format(player:GetAttribute("Faccao") or ""))
		linha(("%d / %d membros"):format(player:GetAttribute("FaccaoMembros") or 1, F.maxMembros), if lider then "Você é o líder" else "Você é membro", {
			{ rotulo = "Sair", cor = VERMELHO, acao = function() pedirFaccao("sair") end },
		})
		-- lista de membros vem do servidor (pede uma vez ao abrir)
		if not infoFaccao and not buscandoInfo then
			buscandoInfo = true
			task.spawn(function()
				local ok, info = remotes:WaitForChild("Faccao"):InvokeServer("info")
				buscandoInfo = false
				infoFaccao = if ok then info else { nome = "", membros = {} }
				desenhar()
			end)
		end
		secao("MEMBROS")
		if infoFaccao then
			for _, m in infoFaccao.membros do
				local detalhe = (if m.lider then "👑 líder · " else "") .. (if m.online then "🟢 neste servidor" else "⚪ fora")
				local botoes = if lider and not m.lider then {
					{ rotulo = "Expulsar", cor = VERMELHO, acao = function() pedirFaccao("expulsar", m.id); infoFaccao = nil end },
				} else nil
				linha(m.nome, detalhe, botoes)
			end
		else
			linha("Carregando...", nil, nil)
		end
		if lider then
			secao("📨 CONVIDAR (neste servidor)")
			local alguem = false
			for _, p in game:GetService("Players"):GetPlayers() do
				if p ~= player and (p:GetAttribute("FaccaoId") or "") == "" then
					alguem = true
					linha(p.DisplayName, "Sem facção", {
						{ rotulo = "Convidar", cor = VERDE, acao = function() pedirFaccao("convidar", p.UserId) end },
					})
				end
			end
			if not alguem then
				linha("Ninguém sem facção aqui agora", nil, nil)
			end
		end
	end

	-- RANKING -------------------------------------------------------------
	local ranking = nil
	local ultimoRanking = 0
	function APPS.Ranking()
		if os.clock() - ultimoRanking > 15 then
			ultimoRanking = os.clock()
			task.spawn(function()
				ranking = remotes:WaitForChild("Ranking"):InvokeServer()
				desenhar()
			end)
		end
		if not ranking then
			linha("Carregando...", nil, nil)
			return
		end
		if not ranking.mundial then
			linha("⚠ Modo de teste", "Sem dados da Roblox (jogo não publicado): mostra só este servidor", nil)
		end
		for _, l in ranking.listas do
			secao(l.titulo)
			if #l.entradas == 0 then
				linha("— ninguém ainda —", nil, nil)
			end
			for i, e in l.entradas do
				local medalha = if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else (i .. ".")
				linha(("%s %s"):format(medalha, e.nome), e.texto, nil)
			end
		end
	end

	function APPS.Guia()
		secao("🗺 ONDE FICA")
		linha("🏎 Concessionária (perto do spawn)", "Carros, motos e bicicletas. Chame pelo app Garagem", nil)
		linha("⛽ Posto / 🍳 Restaurante", "Trabalho honesto: dinheiro direto no banco", nil)
		linha("🔫 Loja de armas", "Armas, munição e colete", nil)
		linha("💍 Joalheria / 🏦 Banco", "Roubo: precisa SEGURAR uma arma", nil)
		linha("🚐 Receptador (canto nordeste)", "Compra roubados: paga sujo. Longe do esconderijo!", nil)
		linha("🧼 Lava-jato · Lavanderia · Clube", "Lavam dinheiro sujo (taxas 30% · 20% · 10%)", nil)
		linha("🏚 Esconderijo", "E guarda · F pega dinheiro sujo (ratos!)", nil)
		secao("⌨ TECLAS")
		linha("Shift correr · Ctrl rolar · C agachar", "Correr e rolar gastam energia", nil)
		linha("V câmera · R recarregar · I/M celular", "E interage com balcões e objetos", nil)
		linha("Clique sem arma: soco 👊", "Aperte o número da arma de novo para guardar", nil)
	end

	local ICONES = {
		{ id = "Mochila", emoji = "🎒", nome = "Mochila", cor = Color3.fromRGB(200, 120, 50) },
		{ id = "Skills", emoji = "⭐", nome = "Skills", cor = Color3.fromRGB(210, 170, 40) },
		{ id = "Missoes", emoji = "📋", nome = "Missões", cor = Color3.fromRGB(60, 140, 220) },
		{ id = "Guia", emoji = "🗺", nome = "Guia", cor = Color3.fromRGB(60, 170, 110) },
		{ id = "Garagem", emoji = "🚗", nome = "Garagem", cor = Color3.fromRGB(150, 70, 200) },
		{ id = "Faccao", emoji = "👥", nome = "Facção", cor = Color3.fromRGB(190, 60, 60) },
		{ id = "Ranking", emoji = "🏆", nome = "Ranking", cor = Color3.fromRGB(230, 160, 30) },
	}

	local appAtual: string? = nil

	function desenhar()
		if not aberto then
			return
		end
		telaInicial.Relogio.Text = os.date("%H:%M")
		if not appAtual then
			telaInicial.Visible = true
			telaApp.Visible = false
			return
		end
		telaInicial.Visible = false
		telaApp.Visible = true
		for _, c in lista:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		ordem = 0
		for _, ic in ICONES do
			if ic.id == appAtual then
				tituloApp.Text = ic.emoji .. " " .. ic.nome
			end
		end
		APPS[appAtual]()
	end

	local function abrirApp(id: string?)
		appAtual = id
		lista.CanvasPosition = Vector2.zero
		desenhar()
	end

	for i, ic in ICONES do
		local botao = UI.novo("TextButton", { Text = "", BackgroundTransparency = 1, LayoutOrder = i, Parent = grade })
		local icone = UI.novo("Frame", {
			Size = UDim2.fromOffset(62, 62), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = ic.cor, BorderSizePixel = 0, Parent = botao,
		})
		UI.cantos(icone, 16)
		UI.texto({ Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), Text = ic.emoji, Parent = icone })
		UI.texto({ Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 68), Text = ic.nome, Font = Enum.Font.GothamMedium, Parent = botao })
		botao.MouseButton1Click:Connect(function()
			abrirApp(ic.id)
		end)
	end
	voltar.MouseButton1Click:Connect(function()
		abrirApp(nil)
	end)
	home.MouseButton1Click:Connect(function()
		abrirApp(nil)
	end)

	-- a "ponta" do celular fechado: clicar nela abre
	local aba = UI.novo("TextButton", {
		Name = "PontaCelular", Size = UDim2.new(0, PONTA + 6, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 20, Parent = corpo,
	})
	UI.texto({
		Size = UDim2.fromOffset(PONTA, 40), Position = UDim2.new(0, 2, 0.5, -46), Text = "◀", TextColor3 = AMARELO, ZIndex = 21, Parent = aba,
	})
	UI.texto({
		Size = UDim2.fromOffset(PONTA - 4, 60), Position = UDim2.new(0, 4, 0.5, 0), TextScaled = false, TextSize = 11, TextWrapped = true,
		Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "toque" else "ALT + clique, I ou M",
		Font = Enum.Font.GothamMedium, TextColor3 = CINZA, ZIndex = 21, Parent = aba,
	})

	local function abrir(valor: boolean)
		aberto = valor
		aba.Visible = not valor
		player:SetAttribute("CelularAberto", valor)
		TweenService:Create(corpo, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = posicao(valor) }):Play()
		if valor then
			desenhar()
		end
	end
	aba.MouseButton1Click:Connect(function()
		abrir(true)
	end)

	-- o celular aparece (fechado, só a ponta) quando o jogador entra no jogo
	player.CharacterAdded:Connect(function()
		corpo.Visible = true
	end)

	-- ALT segurado: solta o mouse para clicar no celular (ou em qualquer coisa da tela)
	local soltaMouse = UI.novo("TextButton", {
		Name = "SoltaMouse", Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = true, Visible = false, Parent = gui,
	})
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
			soltaMouse.Visible = true
			UI.janelaAberta("Alt", true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
			soltaMouse.Visible = false
			UI.janelaAberta("Alt", false)
		end
	end)
	fechar.MouseButton1Click:Connect(function()
		abrir(false)
	end)

	-- atualiza o app aberto quando os dados mudam
	remotes:WaitForChild("Inventario").OnClientEvent:Connect(function(dados)
		InventarioUI.dados = dados
		desenhar()
	end)
	local RELEVANTES = { Bolsa = true, SujoGuardado = true, NivelPersonagem = true, XPPersonagem = true, MissaoIndice = true, MissaoProgresso = true, VeiculosComprados = true, VeiculoAtivo = true,
		Faccao = true, FaccaoId = true, FaccaoLider = true, FaccaoMembros = true, ConvitesFaccao = true }
	player.AttributeChanged:Connect(function(nome)
		if nome == "FaccaoId" or nome == "FaccaoMembros" or nome == "FaccaoLider" then
			infoFaccao = nil -- a lista de membros mudou: pede de novo
		end
		if RELEVANTES[nome] or nome:sub(1, 3) == "XP_" or nome:sub(1, 6) == "Nivel_" then
			desenhar()
		end
	end)

	-- TECLAS I e M. Escutamos de dois jeitos (UserInputService e ContextActionService com prioridade
	-- máxima) porque o Roblox às vezes "engole" o I (zoom da câmera). O que chegar primeiro vale;
	-- a trava de 0,25 s impede abrir e fechar no mesmo aperto.
	local TECLAS = { [Enum.KeyCode.I] = true, [Enum.KeyCode.M] = true }
	local ultimaTecla = 0
	local function apertouTecla()
		if UserInputService:GetFocusedTextBox() or not player.Character then
			return
		end
		if os.clock() - ultimaTecla < 0.25 then
			return
		end
		ultimaTecla = os.clock()
		abrir(not aberto)
	end
	UserInputService.InputBegan:Connect(function(input)
		if TECLAS[input.KeyCode] then
			apertouTecla()
		end
	end)
	game:GetService("ContextActionService"):BindActionAtPriority("CelularTecla", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			apertouTecla()
		end
		return Enum.ContextActionResult.Sink
	end, false, 100000, Enum.KeyCode.I, Enum.KeyCode.M)

	-- (no celular/tablet basta tocar na ponta do aparelho)
end

return InventarioUI
