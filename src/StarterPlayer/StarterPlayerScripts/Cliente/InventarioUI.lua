--[[
	CELULAR — fechado, só um ÍCONE de celular no meio da lateral direita (pedido do Felipe, 04/12/2026: a
	"ponta" do aparelho aparecendo na borda ficava ruim). Aberto, o aparelho entra deslizando da direita.
	Abrir: TAB ou M, ou clique no ícone (segure ALT para soltar o mouse). No celular/tablet: toque.
	Aberto, a câmera continua girando com o mouse; para clicar nos apps, segure ALT.
	Tela inicial com aplicativos:
	  🎒 Mochila   — grade de quadradinhos (GradeItens): sujo em pilhas de $5 mil, armas, munição, itens; tocar mostra as ações
	  ⭐ Skills    — nível do personagem (bônus automático em tudo) e nível dos trabalhos
	  📋 Missões   — missão atual com progresso e a lista de missões
	  🗺 Guia      — onde fica cada coisa e as teclas
	  🚗 Garagem   — veículos comprados: Chamar / Guardar
	  👥 Facção    — criar, convites, membros (líder convida e expulsa), sair
	  🏆 Ranking   — ranking mundial de jogadores e facções
	  🗺 Mapa      — mapa da cidade inteira; tocar num lugar marca o GPS (ver Mapa.lua)
	  👕 Estilo    — abre a tela de personalizar o boneco (Menu.personalizar)
	  🤝 Convidar  — seu código, convidar amigos do Roblox e usar o código de um amigo (Sistemas/Indicacoes)
	Tela inicial: relógio, data, cartão com banco / sujo / missão e a grade de apps (ícones da folha
	Config.Celular; o 👥 mostra uma bolinha vermelha quando há convite de facção).
	Para adicionar um app novo: crie uma função em APPS e um ícone em ICONES.
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Niveis = require(ReplicatedStorage:WaitForChild("Niveis"))
local UI = require(script.Parent.UI)
local Mapa = require(script.Parent.Mapa)
local GradeItens = require(script.Parent.GradeItens)
local IconesItens = require(ReplicatedStorage:WaitForChild("IconesItens"))
local Menu = require(script.Parent.Menu)
local TerritoriosCliente = require(script.Parent.TerritoriosCliente)
local ImoveisCliente = require(script.Parent.ImoveisCliente)
local BairroNobre = require(game:GetService("ReplicatedStorage"):WaitForChild("BairroNobre"))

local player = Players.LocalPlayer
local InventarioUI = {}
InventarioUI.dados = { itens = {}, armas = {} } -- última versão do inventário enviada pelo servidor

-- contagem do aluguel (loja de Robux): o FIM vem do servidor (os.time() dele); a hora é a do servidor também
local function faltaTexto(fim: number?): string?
	if typeof(fim) ~= "number" then
		return nil
	end
	local resta = math.max(0, fim - math.floor(workspace:GetServerTimeNow()))
	if resta >= 86400 then
		return ("⏳ %dd %dh"):format(resta // 86400, (resta % 86400) // 3600)
	elseif resta >= 3600 then
		return ("⏳ %dh %02dmin"):format(resta // 3600, (resta % 3600) // 60)
	end
	return ("⏳ %dmin"):format(math.max(1, resta // 60))
end

local VERDE = Color3.fromRGB(40, 160, 80)
local VERMELHO = Color3.fromRGB(170, 55, 55)
local AZUL_CADEADO = Color3.fromRGB(60, 110, 200)
local AMARELO = Color3.fromRGB(255, 205, 70)
local CINZA = Color3.fromRGB(165, 165, 180)
local FUNDO_LINHA = Color3.fromRGB(40, 42, 56)

local LARGURA, ALTURA = 320, 600
local ICONE = 62 -- tamanho do ícone que abre o celular (meio da lateral direita)
local TweenService = game:GetService("TweenService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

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
		local altura = UI.tamanhoTela().Y -- (no celular o HUD já encolhe: ver UI.escalaHUD)
		if UI.compacto() then
			-- celular: escala fixa NA TELA (Config.Toque.escalaAparelho) e o aparelho fica da altura da tela
			-- (mais baixo que 600; a grade de apps e as listas rolam). Antes ficava 0,45 e a letra não dava para ler.
			local hud = UI.escalaHUD()
			escala.Scale = math.max(Config.Toque.escalaAparelho / hud, 0.55)
			corpo.Size = UDim2.fromOffset(LARGURA, math.min(ALTURA, (altura - 16) / escala.Scale))
		else
			escala.Scale = math.clamp((altura - 60) / ALTURA, 0.55, 1)
			corpo.Size = UDim2.fromOffset(LARGURA, ALTURA)
		end
	end
	-- aberto: inteiro na tela · fechado: escondido inteiro para fora da borda direita (só o ícone fica)
	local aberto = false
	local function posicao(estaAberto: boolean): UDim2
		if estaAberto then
			return UDim2.new(1, -16, 0.5, 0)
		end
		return UDim2.new(1, LARGURA * escala.Scale + 40, 0.5, 0)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		ajustarEscala()
		corpo.Position = posicao(aberto)
	end)
	ajustarEscala()
	corpo.Position = posicao(false)

	local tela = UI.novo("Frame", {
		Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Parent = corpo, -- branco: a cor vem do UIGradient
	})
	UI.cantos(tela, 26)
	UI.novo("UIGradient", {
		Color = ColorSequence.new({ -- papel de parede: roxo da cidade à noite
			ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 45, 120)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(30, 30, 62)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 14, 24)),
		}), Rotation = 90, Parent = tela,
	})

	-- barra de cima: hora, sinal, fechar
	local hora = UI.texto({
		Size = UDim2.fromOffset(80, 18), Position = UDim2.fromOffset(18, 8), Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, Parent = tela,
	})
	UI.texto({ Size = UDim2.fromOffset(60, 16), Position = UDim2.new(1, -110, 0, 9), Text = "📶 🔋", Parent = tela })
	local fechar = UI.botao({
		Size = UDim2.fromOffset(30, 22), Position = UDim2.new(1, -42, 0, 6),
		BackgroundColor3 = Color3.fromRGB(190, 50, 50), Text = "X", Parent = tela, -- (o "✕" não existe na fonte do Roblox)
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
			Text = "Segure ALT para clicar · TAB ou M fecha", Font = Enum.Font.GothamMedium, TextColor3 = CINZA, Parent = tela,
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
	UI.texto({ Size = UDim2.new(1, -32, 0, 46), Position = UDim2.fromOffset(16, 2), Text = "", Font = Enum.Font.GothamBlack, Name = "Relogio", Parent = telaInicial })
	local data = UI.texto({
		Size = UDim2.new(1, -32, 0, 16), Position = UDim2.fromOffset(16, 48), Font = Enum.Font.GothamMedium, TextColor3 = CINZA,
		TextScaled = false, TextSize = 13, Text = "", Parent = telaInicial,
	})
	-- cartão (widget) com o resumo: banco, sujo e missão
	local cartao = UI.novo("Frame", {
		Size = UDim2.new(1, -24, 0, 78), Position = UDim2.fromOffset(12, 72), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = telaInicial,
	})
	UI.cantos(cartao, 16)
	UI.novo("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.85, Parent = cartao })
	local function textoCartao(y: number, tamanho: number, cor: Color3)
		return UI.texto({
			Size = UDim2.new(1, -24, 0, tamanho + 4), Position = UDim2.fromOffset(12, y), TextScaled = false, TextSize = tamanho,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = cartao,
		})
	end
	local cartaoBanco = textoCartao(8, 15, Color3.fromRGB(120, 230, 140))
	local cartaoSujo = textoCartao(30, 13, Color3.fromRGB(255, 220, 120))
	local cartaoMissao = textoCartao(52, 12, Color3.fromRGB(200, 205, 225))
	cartaoMissao.Font = Enum.Font.GothamMedium

	-- rola quando o aparelho é mais baixo (celular de verdade); no PC cabe tudo e não rola
	local grade = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -170), Position = UDim2.fromOffset(12, 164), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = telaInicial,
	})
	UI.novo("UIGridLayout", {
		CellSize = UDim2.fromOffset(58, 80), CellPadding = UDim2.fromOffset(8, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grade,
	})

	-- TELA DE APP (cabeçalho: voltar, ícone e nome do app)
	local telaApp = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = conteudo })
	local voltar = UI.botao({
		Size = UDim2.fromOffset(36, 30), Position = UDim2.fromOffset(10, 4), BackgroundColor3 = Color3.fromRGB(55, 58, 78), Text = "‹", Parent = telaApp,
	})
	local fundoIconeApp = UI.novo("Frame", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(54, 4), BorderSizePixel = 0, Parent = telaApp })
	UI.cantos(fundoIconeApp, 9)
	local iconeApp = UI.icone("mochila", { Size = UDim2.fromScale(0.72, 0.72), Position = UDim2.fromScale(0.14, 0.14), Parent = fundoIconeApp })
	local tituloApp = UI.texto({
		Size = UDim2.new(1, -100, 0, 24), Position = UDim2.fromOffset(92, 7), Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Parent = telaApp,
	})
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -44), Position = UDim2.fromOffset(8, 42),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = telaApp,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })

	-- AJUDANTES PARA MONTAR AS LINHAS DOS APPS
	-- Letras de TAMANHO FIXO (antes o TextScaled encolhia cada texto de um jeito e o detalhe ficava minúsculo).
	-- Texto comprido quebra a linha e o cartão cresce sozinho (AutomaticSize). 1 botão fica à direita;
	-- 2 ou mais vão numa fileira embaixo do texto (sobra a largura toda para ler).
	local TAM_TITULO, TAM_DETALHE, TAM_SECAO = 16, 13, 13
	local COR_DETALHE = Color3.fromRGB(196, 202, 222)
	local LARG_BOTAO, ALT_BOTAO = 78, 30
	local ordem = 0
	local function secao(titulo: string)
		ordem += 1
		local t = UI.texto({
			Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = titulo, TextScaled = false,
			TextSize = TAM_SECAO, TextWrapped = true, Font = Enum.Font.GothamBlack, TextColor3 = AMARELO,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = ordem, Parent = lista,
		})
		UI.novo("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 4), Parent = t })
	end
	local function novoBotao(b, pai: Instance, ordemBotao: number)
		local botao = UI.botao({
			Size = UDim2.fromOffset(LARG_BOTAO, ALT_BOTAO), BackgroundColor3 = b.cor, Text = b.rotulo,
			LayoutOrder = ordemBotao, Parent = pai,
		})
		UI.novo("UITextSizeConstraint", { MaxTextSize = 15, Parent = botao })
		botao.MouseButton1Click:Connect(b.acao)
		return botao
	end
	local function linha(texto: string, detalhe: string?, botoes)
		ordem += 1
		botoes = botoes or {}
		local aDireita = #botoes == 1
		local l = UI.painel({
			Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = FUNDO_LINHA,
			BackgroundTransparency = 0.05, LayoutOrder = ordem, Parent = lista,
		})
		UI.novo("UIPadding", {
			PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 9), Parent = l,
		})
		UI.novo("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = l })
		-- textos (título e detalhe), com o espaço do botão da direita descontado
		local topo = UI.novo("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = l,
		})
		UI.novo("UISizeConstraint", { MinSize = Vector2.new(0, if aDireita then ALT_BOTAO else 0), Parent = topo })
		local col = UI.novo("Frame", {
			Size = UDim2.new(1, if aDireita then -(LARG_BOTAO + 8) else 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Parent = topo,
		})
		UI.novo("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
		UI.texto({
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = texto, TextScaled = false,
			TextSize = TAM_TITULO, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = col,
		})
		local rotuloDetalhe = nil
		if detalhe then
			rotuloDetalhe = UI.texto({
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = detalhe, TextScaled = false,
				TextSize = TAM_DETALHE, TextWrapped = true, Font = Enum.Font.GothamMedium, TextColor3 = COR_DETALHE,
				TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = col,
			})
		end
		if aDireita then
			local botao = novoBotao(botoes[1], topo, 1)
			botao.AnchorPoint = Vector2.new(1, 0.5)
			botao.Position = UDim2.new(1, 0, 0.5, 0)
		elseif #botoes > 1 then
			local fileira = UI.novo("Frame", {
				Size = UDim2.new(1, 0, 0, ALT_BOTAO), BackgroundTransparency = 1, LayoutOrder = 2, Parent = l,
			})
			UI.novo("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
				Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fileira,
			})
			for i, b in botoes do
				novoBotao(b, fileira, i)
			end
		end
		return l, rotuloDetalhe
	end
	-- pinta o nome da linha com a cor da raridade (comum fica branco)
	local function pintarRaridade(l: Instance, r: string?)
		local info = r and r ~= "comum" and Config.Raridades[r]
		local t = info and l:FindFirstChildWhichIsA("TextLabel", true) -- o 1º texto da linha é o título
		if t then
			t.TextColor3 = info.cor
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

	local desenhar -- (definida mais abaixo; os apps chamam quando muda algo ou chega resposta do servidor)

	-- MOCHILA em grade de quadradinhos (GradeItens): tocar num quadrado mostra o painel de detalhes embaixo
	-- da grade, com as ações (Pegar arma, Usar, Largar, acessórios). O sujo vem em pilhas de Config.Mochila.pilhaSujo.
	local selecionado: string? = nil -- chave do quadrado escolhido (continua escolhido quando a mochila muda)
	local rolagemGrade = Vector2.zero -- a grade rola sozinha; guarda onde estava ao redesenhar
	local function detalheSlot(s, d)
		ordem += 1
		local painel = UI.painel({
			Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = FUNDO_LINHA,
			BackgroundTransparency = 0.05, LayoutOrder = ordem, Parent = lista,
		})
		UI.novo("UIPadding", {
			PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), Parent = painel,
		})
		UI.novo("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = painel })
		local topo = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = painel })
		UI.novo("UISizeConstraint", { MinSize = Vector2.new(0, 56), Parent = topo })
		local caixa = UI.novo("Frame", { Size = UDim2.fromOffset(56, 56), BackgroundColor3 = UI.CORES.linha, BorderSizePixel = 0, Parent = topo })
		UI.cantos(caixa, 9)
		local corR = GradeItens.corRaridade(s.raridade)
		UI.borda(caixa, corR or UI.CORES.borda, 0.1, 1.6)
		GradeItens.icone(s, caixa, 46)
		local col = UI.novo("Frame", {
			Size = UDim2.new(1, -64, 0, 0), Position = UDim2.fromOffset(64, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Parent = topo,
		})
		UI.novo("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
		local function textoCol(t: string, tam: number, cor: Color3, fonte: Enum.Font, n: number)
			UI.texto({
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = t, TextScaled = false, TextSize = tam,
				TextWrapped = true, Font = fonte, TextColor3 = cor, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = n, Parent = col,
			})
		end
		local raridades = d.raridades or {}
		local R = Config.Raridades[s.raridade or "comum"] or Config.Raridades.comum
		local titulo, detalhe, botoes = s.nome, nil, {}
		local largar = { rotulo = "Largar", cor = VERMELHO }
		if s.tipo == "sujo" then
			titulo = ("💵 %s sujo"):format(UI.dinheiro(s.valor))
			detalhe = ("Pilha %d de %d · total %s. Cai se morrer: lave para ir ao banco."):format(
				s.indice, s.pilhas, UI.dinheiro(player:GetAttribute("Bolsa") or 0))
			largar.acao = function() acao:FireServer("largar", "sujo", tostring(s.valor)) end
		elseif s.tipo == "arma" then
			local info = Config.Armas[s.id]
			local dano = math.floor(info.dano * R.dano + 0.5)
			detalhe = if info.tipo == "branca" then ("%s · arma branca · dano %d"):format(R.nome, dano)
				else ("%s · dano %d · pente %d · %s"):format(R.nome, dano, Config.penteComRaridade(info.pente, s.raridade), Config.Itens[info.municao].nome)
			local falta = faltaTexto(s.vence)
			if falta then
				detalhe = ("ALUGADA %s · %s"):format(falta, detalhe)
			end
			if not Config.armaInquebravel(s.id) then
				-- DURABILIDADE (Config.Durabilidade): quanto sobra e quantos consertos já teve
				local u = d.uso and d.uso[s.id]
				local f = math.clamp(1 - (if u then u.g else 0) / Config.durabilidadeMax(s.id), 0, 1)
				detalhe = ("%s · 🔧 %d%% (consertos %d de %d)"):format(detalhe, math.ceil(f * 100), if u then u.c else 0, Config.Durabilidade.maxConsertos)
			end
			local nome = s.id
			table.insert(botoes, { rotulo = "Pegar", cor = VERDE, acao = function()
				-- põe a arma na mão (útil com mais de 8 armas: a barra só mostra 8)
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				local t = player.Backpack:FindFirstChild(nome)
				if hum and t then
					hum:EquipTool(t)
				elseif hum and not (player.Character and player.Character:FindFirstChild(nome)) then
					acao:FireServer("pegar", "arma", nome) -- sem a ferramenta (ex.: veio da loja de Robux): o servidor cria e põe na mão
				end
			end })
			largar.acao = function() acao:FireServer("largar", "arma", nome) end
		else
			local info, id, n = Config.Itens[s.id], s.id, s.qtd
			titulo = ("%s x%d"):format(info.nome, n)
			local t = info.tipo
			if t == "roubado" then
				detalhe = ("%s · Receptador paga %s (sujo)"):format(R.nome, UI.dinheiro(info.valor * n))
			elseif t == "contrabando" then
				detalhe = ("Mercadoria · vale ~%s · venda no comprador do Centro ou do Bairro Nobre (sujo)"):format(UI.dinheiro(info.valor * n))
			elseif t == "peixe" then
				detalhe = ("Peixaria paga ~%s (limpo, no banco)"):format(UI.dinheiro(info.valor * n))
			elseif t == "acessorio" then
				detalhe = R.nome .. " · " .. (info.descricao or "") .. " Instale tocando na arma."
			elseif t == "ferramenta" then
				detalhe = if id == "Chave" then "Abre 1 cofre (boate, restaurante, posto)" else "Corta o cofre do BANCO"
			elseif t == "utilitario" then
				detalhe = (info.descricao or "") .. " (G granada · T molotov · H bandagem · B blindagem)"
			elseif t == "consumivel" then
				detalhe = if info.cura then ("+%d de vida"):format(info.cura) else "Enche a energia"
				table.insert(botoes, { rotulo = "Usar", cor = VERDE, acao = function() acao:FireServer("usar", "item", id) end })
			elseif t == "municao" then
				detalhe = "Munição: entra no pente quando você recarrega (R)."
			end
			largar.acao = function() acao:FireServer("largar", "item", id) end
		end
		table.insert(botoes, largar)
		textoCol(titulo, TAM_TITULO, corR or UI.CORES.texto, Enum.Font.GothamBold, 1)
		if detalhe then
			textoCol(detalhe, TAM_DETALHE, COR_DETALHE, Enum.Font.GothamMedium, 2)
		end
		local fileira = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, ALT_BOTAO), BackgroundTransparency = 1, LayoutOrder = 2, Parent = painel })
		UI.novo("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fileira,
		})
		for i, b in botoes do
			novoBotao(b, fileira, i)
		end

		-- arma escolhida: os acessórios que encaixam nela e que você tem (ou já estão instalados)
		if s.tipo == "arma" then
			local nome = s.id
			local okJson, instalados = pcall(function()
				return HttpService:JSONDecode(player:GetAttribute("AcessoriosInstalados") or "{}")
			end)
			instalados = if okJson and typeof(instalados) == "table" then instalados else {}
			local ids = {}
			for id, a in Config.Acessorios do
				local noEncaixe = instalados[nome] and instalados[nome][a.encaixe] == id
				if a.armas[nome] and ((d.itens[id] or 0) > 0 or noEncaixe) then
					table.insert(ids, id)
				end
			end
			table.sort(ids, function(a, b)
				return Config.Itens[a].ordem < Config.Itens[b].ordem
			end)
			if #ids > 0 then
				secao("🔧 ACESSÓRIOS DESTA ARMA")
			end
			for _, id in ids do
				local a, item = Config.Acessorios[id], Config.Itens[id]
				local noEncaixe = instalados[nome] and instalados[nome][a.encaixe] == id
				local la = linha(("%s %s"):format(item.emoji, item.nome), if noEncaixe then "Instalado" else item.descricao, {
					if noEncaixe
						then { rotulo = "Tirar", cor = VERMELHO, acao = function() remotes.Acessorio:FireServer("remover", nome, a.encaixe) end }
						else { rotulo = "Instalar", cor = VERDE, acao = function() remotes.Acessorio:FireServer("instalar", nome, id) end },
				})
				pintarRaridade(la, raridades[id])
			end
		end
	end

	function APPS.Mochila()
		local d = InventarioUI.dados
		local ls = player:FindFirstChild("leaderstats")
		local banco = ls and ls:FindFirstChild("Banco")
		linha(("🏦 %s     🏚 %s guardado"):format(UI.dinheiro(banco and banco.Value or 0), UI.dinheiro(player:GetAttribute("SujoGuardado") or 0)),
			"Banco é seguro. O sujo fica na mochila e cai se você morrer.", nil)

		-- quais acessórios estão instalados em alguma arma (✔ no quadrado)
		local okJson, instalados = pcall(function()
			return HttpService:JSONDecode(player:GetAttribute("AcessoriosInstalados") or "{}")
		end)
		local emUso = {}
		for _, encaixes in (if okJson and typeof(instalados) == "table" then instalados else {}) do
			if typeof(encaixes) == "table" then
				for _, id in encaixes do
					emUso[id] = true
				end
			end
		end
		local slots = GradeItens.slotsDoInventario(d, player:GetAttribute("Bolsa") or 0)
		local atual = nil
		for _, s in slots do
			s.instalado = s.tipo == "item" and emUso[s.id] or nil
			if s.chave == selecionado then
				atual = s
			end
		end
		if not atual then
			selecionado = nil
		end

		-- a grade tem altura fixa (Config.Mochila.fileirasVisiveis) e rola por dentro: o painel de detalhes fica à vista
		local MC = Config.Mochila
		local fileiras = math.max(math.ceil(math.max(#slots, MC.minimo) / MC.colunas), 1)
		local visiveis = math.min(fileiras, MC.fileirasVisiveis)
		ordem += 1
		local caixaGrade = UI.novo("ScrollingFrame", {
			Name = "Mochila", Size = UDim2.new(1, -6, 0, visiveis * (MC.tamanho + MC.espaco) + 2), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			ScrollingEnabled = fileiras > visiveis, LayoutOrder = ordem, Parent = lista,
		})
		GradeItens.criar(caixaGrade, slots, {
			Size = UDim2.new(1, -6, 0, 0), Position = UDim2.fromOffset(0, 1), selecionado = selecionado,
			aoTocar = function(s)
				selecionado = if selecionado == s.chave then nil else s.chave
				rolagemGrade = caixaGrade.CanvasPosition
				desenhar()
			end,
		})
		local voltarRolagem = rolagemGrade
		task.delay(0.05, function() -- depois que a grade calcula o tamanho (antes disso a posição volta para 0)
			if caixaGrade.Parent then
				caixaGrade.CanvasPosition = voltarRolagem
			end
		end)

		if atual then
			detalheSlot(atual, d)
		elseif #slots == 0 then
			linha("🎒 Mochila vazia", "Compre armas na loja, roube e pegue mochilas do chão.", nil)
		else
			linha("👆 Toque num item", "Para ver detalhes, pegar a arma, usar, instalar acessório ou largar.", nil)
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

		-- PROFISSÕES: nível, título, barra de XP, bônus que já valem e o próximo marco (Config.Habilidades)
		local H = Config.Habilidades
		for _, trabalho in H.ordem do
			local nome = H.nomes[trabalho]
			local nv = player:GetAttribute("Nivel_" .. trabalho) or 1
			local x = player:GetAttribute("XP_" .. trabalho) or 0
			local p = player:GetAttribute("XPProx_" .. trabalho) or 0
			secao(("%s · %s"):format(nome, string.upper(Niveis.titulo(nv))))
			barra(if p > 0 then x / p else 1, VERDE)
			local proxTitulo = nil
			for _, t in H.titulos do
				if t.nivel > nv then
					proxTitulo = t
					break
				end
			end
			linha(("Nível %d de %d"):format(nv, H.maxNivel),
				(if p > 0 then ("%d / %d XP"):format(x, p) else "Nível máximo") .. " · " .. (H.onde[trabalho] or "")
					.. (if proxTitulo then ("\n%s no nível %d"):format(proxTitulo.nome, proxTitulo.nivel) else ""), nil)
			local bonus = math.floor((Niveis.bonusPagamento(nv) - 1) * 100 + 0.5)
			local rapido = math.floor((1 - Niveis.fatorTempo(nv)) * 100 + 0.5)
			local textos = {}
			for _, b in Niveis.bonusAtuais(trabalho, nv) do
				table.insert(textos, Niveis.textoBonus(b.tipo, b.valor))
			end
			local prox = Niveis.proximoMarco(trabalho, nv)
			linha(("💰 +%d%% pagamento · ⏱ %d%% mais rápido"):format(bonus, rapido),
				if #textos > 0 then table.concat(textos, "\n")
					elseif prox then ("Bônus especial a partir do nível %d"):format(prox.nivel) else nil, nil)
			if prox then
				linha(("🎯 Próximo bônus: nível %d"):format(prox.nivel), Niveis.textoBonus(prox.tipo, prox.valor), nil)
			end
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
		-- carros alugados na loja de Robux: { id = fim do aluguel } (JSON do servidor)
		local okV, prazos = pcall(function()
			return HttpService:JSONDecode(player:GetAttribute("VeiculosVence") or "{}")
		end)
		prazos = if okV and typeof(prazos) == "table" then prazos else {}
		secao("🚗 SEUS VEÍCULOS")
		for _, id in comprados do
			local v = Config.Veiculos[id]
			local emoji = if v.tipo == "moto" then "🏍" elseif v.tipo == "bike" then "🚲" else "🚗"
			local falta = faltaTexto(prazos[id])
			local alugado = if falta then ("ALUGADO %s · "):format(falta) else ""
			if id == ativo then
				local trancado = player:GetAttribute("VeiculoTrancado") ~= false
				linha(("%s %s"):format(emoji, v.nome), alugado .. (if trancado then "Na rua · 🔒 trancado (só você) · L" else "Na rua · 🔓 aberto (qualquer um) · L"), {
					{ rotulo = if trancado then "Abrir" else "Trancar", cor = if trancado then AZUL_CADEADO else VERDE, acao = function() evento:FireServer("trancar") end },
					{ rotulo = "Guardar", cor = VERMELHO, acao = function() evento:FireServer("guardar") end },
				})
			else
				linha(("%s %s"):format(emoji, v.nome), alugado .. ("Vel. máx %d km/h"):format(v.velocidade), {
					{ rotulo = "Chamar", cor = VERDE, acao = function() evento:FireServer("chamar", id) end },
				})
			end
		end
		if #comprados == 0 then
			linha("Nenhum veículo ainda", "Compre na 🏎 concessionária, perto do spawn", nil)
		end
		-- NEON embaixo dos esportivos: troca a cor (N dirigindo faz o mesmo)
		local corNeon = Config.Neon.cores[player:GetAttribute("CorNeon") or 1]
		secao("💡 NEON (ESPORTIVOS)")
		linha(if corNeon then "Cor: " .. corNeon.nome else "Neon desligado", "Luz colorida embaixo do carro · N troca", {
			{ rotulo = "Trocar", cor = AZUL_CADEADO, acao = function() evento:FireServer("neon") end },
		})
		secao("🎮 COMO DIRIGIR")
		linha("E perto do veículo: entrar", "W/S acelera e freia · A/D vira · Espaço sai", nil)
		linha("Chamar de novo troca o veículo", "Chega trancado 🔒: só você dirige. L tranca/abre", nil)
	end

	-- FACÇÃO -------------------------------------------------------------
	-- (desenhar é declarada antes do app Mochila)
	local nomeDigitado = ""
	local valorCaixa = "" -- valor digitado para sacar/enviar do caixa da facção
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
		local vagas = player:GetAttribute("FaccaoVagas") or F.vagasIniciais
		linha(("%d / %d membros"):format(player:GetAttribute("FaccaoMembros") or 1, vagas), if lider then "Você é o líder" else "Você é membro", {
			{ rotulo = "Sair", cor = VERMELHO, acao = function() pedirFaccao("sair") end },
		})
		-- VAGAS: começa com F.vagasIniciais; o líder compra mais até F.maxMembros (caixa da facção ou banco dele)
		if lider and vagas < F.maxMembros then
			local preco = F.precoVagas[vagas - F.vagasIniciais + 1] or F.precoVagas[#F.precoVagas]
			linha(("➕ Vaga %d de %d · %s"):format(vagas + 1, F.maxMembros, UI.dinheiro(preco)), "Paga com o caixa da facção (ou o seu banco)", {
				{ rotulo = "Comprar", cor = VERDE, acao = function() pedirFaccao("vaga") end },
			})
		elseif lider then
			linha("Vagas no máximo", ("A facção já tem as %d vagas"):format(F.maxMembros), nil)
		end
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
		-- CAIXA (renda dos bairros dominados). Só o líder saca ou manda para um membro.
		secao("💰 CAIXA DA FACÇÃO")
		linha(UI.dinheiro(player:GetAttribute("FaccaoCaixa") or 0), "Renda dos bairros que a facção domina", nil)
		local function valorDigitado(): number?
			local n = tonumber((string.gsub(valorCaixa, "[^%d]", "")))
			return if n and n > 0 then n else nil
		end
		if lider then
			campoTexto("Valor (ex.: 500)", valorCaixa, function(t)
				valorCaixa = t
			end)
			linha("Sacar para o seu banco", "Ou use Enviar ao lado de um membro", {
				{ rotulo = "Sacar", cor = VERDE, acao = function()
					local n = valorDigitado()
					if n then
						pedirFaccao("sacar", n)
					end
				end },
			})
		end
		secao("MEMBROS")
		if infoFaccao then
			for _, m in infoFaccao.membros do
				local detalhe = (if m.lider then "👑 líder · " else "") .. (if m.online then "🟢 neste servidor" else "⚪ fora")
				local botoes = {}
				if lider and m.online then
					table.insert(botoes, { rotulo = "Enviar", cor = VERDE, acao = function()
						local n = valorDigitado()
						if n then
							pedirFaccao("enviar", { alvo = m.id, valor = n })
						end
					end })
				end
				if lider and not m.lider then
					table.insert(botoes, { rotulo = "Expulsar", cor = VERMELHO, acao = function() pedirFaccao("expulsar", m.id); infoFaccao = nil end })
				end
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
					linha(NomeJogador.de(p), "Sem facção", {
						{ rotulo = "Convidar", cor = VERDE, acao = function() pedirFaccao("convidar", p.UserId) end },
					})
				end
			end
			if not alguem then
				linha("Ninguém sem facção aqui agora", nil, nil)
			end
		end
		-- BAIRROS: quem domina cada um neste servidor
		secao("🚩 BAIRROS (neste servidor)")
		local estado = TerritoriosCliente.estado()
		for _, b in Config.Territorios.bairros do
			local e = estado[b.id]
			local dono = if e and e.dono then (if e.dono == id then "✅ sua facção" else "🚩 " .. (e.nome or "?")) else "sem dono"
			linha(("%s · $%d/min"):format(b.nome, b.renda), ("%s · sua influência %d"):format(dono, TerritoriosCliente.meusPontos(b.id)), nil)
		end
		linha("Como dominar", ("Fique no bairro e cometa crimes lá (caixas, cofres, vitrines, banco). Sem dono: precisa de %d de influência."):format(Config.Territorios.minimo), nil)
		linha("Como tomar de outra facção", ("Faça o mesmo no bairro dela: a sua sobe e a dela cai. Com %d%% a mais que ela, o bairro é seu na hora."):format(math.round(((Config.Territorios.margemTomar or 1) - 1) * 100)), nil)
	end

	-- CONVIDAR AMIGOS / CÓDIGO DE AMIGO (Sistemas/Indicacoes.lua, Config.Indicacoes) -------------------
	local codigoDigitado = ""
	local avisoIndicacao: string? = nil -- resposta do último pedido (aparece no topo do app)
	local corAviso = VERDE
	local pedindoCodigo = false
	local function convidarAmigos()
		local SocialService = game:GetService("SocialService")
		local okPode, pode = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if not okPode or not pode then
			avisoIndicacao, corAviso = "O convite do Roblox não está disponível aqui. Passe o seu código para o amigo.", VERMELHO
			desenhar()
			return
		end
		local opcoes = Instance.new("ExperienceInviteOptions")
		opcoes.PromptMessage = Config.Indicacoes.mensagemConvite
		opcoes.LaunchData = "conv:" .. (player:GetAttribute("IndicacaoCodigo") or "")
		local ok = pcall(SocialService.PromptGameInvite, SocialService, player, opcoes)
		if not ok then
			avisoIndicacao, corAviso = "Não deu para abrir o convite agora. Tente de novo.", VERMELHO
			desenhar()
		end
	end

	function APPS.Convidar()
		local I = Config.Indicacoes
		local bonus = UI.dinheiro(I.bonus)
		if avisoIndicacao then
			local l = linha(avisoIndicacao, nil, nil)
			l.BackgroundColor3 = corAviso
		end
		secao("🤝 CONVIDE E GANHE")
		linha(("Você e o amigo ganham %s"):format(bonus), "Vai para o BANCO dos dois quando o amigo usa o seu código ou entra pelo seu convite.", nil)
		-- o código pode ser selecionado e copiado (caixa de texto que não deixa editar)
		ordem += 1
		local caixa = UI.novo("TextBox", {
			Size = UDim2.new(1, -6, 0, 44), BackgroundColor3 = Color3.fromRGB(30, 34, 50), BorderSizePixel = 0,
			Text = player:GetAttribute("IndicacaoCodigo") or "...", TextEditable = false, ClearTextOnFocus = false,
			TextColor3 = AMARELO, Font = Enum.Font.GothamBlack, TextSize = 24, LayoutOrder = ordem, Parent = lista,
		})
		UI.cantos(caixa, 8)
		UI.borda(caixa, AMARELO, 0.3, 1.5)
		linha("Seu código ☝", "Mande para um amigo: quem usar ganha e você também", nil)
		linha("Convidar amigos", "Abre a lista de amigos do Roblox. Quem entrar pelo convite ganha sozinho, sem digitar.", {
			{ rotulo = "Convidar", cor = VERDE, acao = function() task.spawn(convidarAmigos) end },
		})
		local amigos = player:GetAttribute("IndicacaoAmigos") or 0
		linha(("Amigos que você trouxe: %d"):format(amigos), ("Ganhou %s · hoje %d de %d · máximo %d"):format(
			UI.dinheiro(player:GetAttribute("IndicacaoGanhos") or 0), player:GetAttribute("IndicacaoHoje") or 0, I.maxPorDia, I.maxTotal), nil)

		secao("🎟 USAR CÓDIGO DE AMIGO")
		if player:GetAttribute("IndicacaoUsou") then
			linha("✅ Você já usou um código", "Cada jogador só usa 1 código na vida", nil)
		elseif not player:GetAttribute("IndicacaoPode") then
			linha("Não dá para usar código", player:GetAttribute("IndicacaoMotivo") or "", nil)
		else
			campoTexto("Código do amigo", codigoDigitado, function(t)
				codigoDigitado = t
			end)
			linha(if pedindoCodigo then "Conferindo..." else "Usar código", ("Você e o amigo ganham %s. Só 1 vez na vida."):format(bonus), {
				{ rotulo = "Usar", cor = VERDE, acao = function()
					if pedindoCodigo or codigoDigitado == "" then
						return
					end
					pedindoCodigo = true
					desenhar()
					task.spawn(function()
						local ok, texto = remotes:WaitForChild("Indicacao"):InvokeServer("usar", codigoDigitado)
						pedindoCodigo = false
						avisoIndicacao, corAviso = texto or "Erro", if ok then VERDE else VERMELHO
						if ok then
							codigoDigitado = ""
						end
						desenhar()
					end)
				end },
			})
		end
		secao("ℹ REGRAS")
		if I.nivelMaximo > 0 or I.diasNovato > 0 then
			linha("Código de amigo é para quem está começando", ("Até o nível %d e nos primeiros %d dias de jogo. Não vale o seu próprio código."):format(I.nivelMaximo, I.diasNovato), nil)
		else
			linha("Qualquer jogador pode usar", "Só 1 código de amigo na vida. Não vale o seu próprio código.", nil)
		end
		linha("Quem indicou ganha mesmo offline", ("Entra no banco quando ele entrar no jogo. Até %d amigos por dia e %d no total."):format(I.maxPorDia, I.maxTotal), nil)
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

	-- PROCURADOS (todos os procurados DESTE servidor; Sistemas/Recompensas.lua põe os atributos) ---------------
	function APPS.Procurados()
		local lista_ = {}
		for _, p in Players:GetPlayers() do
			local e = p:GetAttribute("Estrelas") or 0
			if e > 0 then
				table.insert(lista_, { p = p, e = e, valor = p:GetAttribute("Recompensa") or 0 })
			end
		end
		table.sort(lista_, function(a, b)
			return a.valor > b.valor
		end)
		local minhas = player:GetAttribute("Estrelas") or 0
		if minhas > 0 then
			secao("⚠ VOCÊ ESTÁ SENDO PROCURADO")
			linha(("%s  recompensa $%d"):format(string.rep("⭐", minhas), player:GetAttribute("Recompensa") or 0),
				"Fique vivo: a ficha esfria sozinha se você parar de matar", nil)
		end
		secao(("🎯 PROCURADOS NESTE SERVIDOR (%d)"):format(#lista_))
		if #lista_ == 0 then
			linha("Ninguém procurado agora", "Quem mata muita gente vira procurado e a cabeça vale dinheiro", nil)
		end
		local meu = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		for i, e in lista_ do
			local dele = e.p.Character and e.p.Character:FindFirstChild("HumanoidRootPart")
			local dist = if meu and dele then ("%d m"):format(math.floor(((meu :: BasePart).Position - (dele :: BasePart).Position).Magnitude * 0.28)) else "?"
			local faccao = e.p:GetAttribute("Faccao") or ""
			linha(("%d. %s %s"):format(i, string.rep("⭐", e.e), NomeJogador.de(e.p)),
				("💰 $%d  ·  📍 %s%s"):format(e.valor, dist, if faccao ~= "" then "  ·  [" .. faccao .. "]" else ""), nil)
		end
		secao("COMO FUNCIONA")
		linha("Matou muito sem morrer? Vira procurado", ("%d abates = 1 estrela; matar o mesmo jogador seguido não conta"):format(Config.Recompensas.estrelas[1]), nil)
		linha("Quem abater um procurado leva a recompensa", "Vai direto para o banco (da mesma facção não vale). Top 10 no quadro da delegacia", nil)
	end

	-- MAPA -----------------------------------------------------------------
	local mapaGrande = nil -- criado uma vez e reaproveitado (o desenho da cidade tem muitas peças)
	local distanciasMapa = {} -- [id do lugar] = TextLabel (atualizado sem redesenhar a lista: o clique não se perde)
	local rotuloRota = nil
	function APPS.Mapa()
		table.clear(distanciasMapa)
		if not mapaGrande then
			mapaGrande = Mapa.novoMapaGrande(LARGURA - 52)
		end
		ordem += 1
		local suporte = UI.novo("Frame", { Size = UDim2.new(1, -6, 0, LARGURA - 52), BackgroundTransparency = 1, LayoutOrder = ordem, Parent = lista })
		mapaGrande.quadro.AnchorPoint = Vector2.new(0.5, 0)
		mapaGrande.quadro.Position = UDim2.fromScale(0.5, 0)
		mapaGrande.quadro.Parent = suporte
		local botaoZoom = UI.botao({
			Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -90, 0, 6), BackgroundColor3 = Color3.fromRGB(30, 32, 44),
			Text = if mapaGrande.zoom == 1 then "🔍 Aproximar" else "🔍 Cidade", ZIndex = 20, Parent = suporte,
		})
		botaoZoom.MouseButton1Click:Connect(function()
			mapaGrande.mudarZoom(if mapaGrande.zoom == 1 then 2.5 else 1)
			desenhar()
		end)
		linha("Toque num ícone do mapa para marcar o GPS", "Seta amarela = você · 🚨 = assalto agora", nil)

		secao("📍 GPS")
		rotuloRota = nil
		if Mapa.destino then
			local _, r = linha(("%s %s"):format(Mapa.destino.emoji, Mapa.destino.nome), Mapa.textoRota(), {
				{ rotulo = "Tirar", cor = VERMELHO, acao = function() Mapa.marcar(nil) end },
			})
			rotuloRota = r
		else
			linha("Nenhum destino", "Escolha um lugar abaixo ou no mapa", nil)
		end
		secao("🏙 LUGARES")
		for _, lugar in Config.Mapa.lugares do
			local m = Mapa.distancia(lugar)
			local marcado = Mapa.destino ~= nil and Mapa.destino.id == lugar.id
			local _, r = linha(("%s %s"):format(lugar.emoji, lugar.nome), if m then ("%d m daqui"):format(m) else "", {
				if marcado then { rotulo = "✔", cor = Color3.fromRGB(70, 74, 92), acao = function() Mapa.marcar(nil) end }
				else { rotulo = "GPS", cor = VERDE, acao = function() Mapa.marcar(lugar) end },
			})
			distanciasMapa[lugar.id] = r
		end
	end
	-- só os números mudam (a cada 2 s), a lista fica parada
	local function atualizarDistancias()
		for _, lugar in Config.Mapa.lugares do
			local r = distanciasMapa[lugar.id]
			local m = Mapa.distancia(lugar)
			if r and r.Parent and m then
				r.Text = ("%d m daqui"):format(m)
			end
		end
		if rotuloRota and rotuloRota.Parent then
			rotuloRota.Text = Mapa.textoRota()
		end
	end

	function APPS.Guia()
		-- 🌐 idioma do jogo (07/12/2026): pt / en / es; "Automático" = o idioma do Roblox do jogador
		secao("🌐 IDIOMA")
		local Traducao = require(ReplicatedStorage:WaitForChild("Traducao"))
		local escolhido = player:GetAttribute("Idioma") or "auto"
		local opcoes = {}
		for _, op in Traducao.IDIOMAS do
			if op.id ~= "auto" then
				table.insert(opcoes, {
					rotulo = (if escolhido == op.id then "✔ " else "") .. op.nome,
					cor = if escolhido == op.id then VERDE else CINZA,
					acao = function()
						remotes:WaitForChild("Idioma"):FireServer(op.id)
						task.delay(0.4, desenhar)
					end,
				})
			end
		end
		linha("Escolha o idioma do jogo", "Português · English · Español", opcoes)
		linha("Automático (idioma do Roblox)", nil, {
			{ rotulo = if escolhido == "auto" then "✔" else "Usar", cor = if escolhido == "auto" then VERDE else CINZA, acao = function()
				remotes:WaitForChild("Idioma"):FireServer("auto")
				task.delay(0.4, desenhar)
			end },
		})
		linha("🎓 Tutorial guiado", "Mostra o básico de novo, passo a passo (sem prêmio na 2ª vez)", {
			{ rotulo = "Refazer", cor = VERDE, acao = function()
				remotes:WaitForChild("Tutorial"):FireServer("reiniciar")
			end },
		})
		linha("🗺 Perdido? Abra o app Mapa", "Toque num lugar e siga o GPS 📍", nil)
		secao("🗺 ONDE FICA")
		linha("🏎 Concessionária (perto do spawn)", "Carros, motos e bicicletas. Chame pelo app Garagem", nil)
		linha("⛽ Posto / 🍳 Restaurante", "Trabalho honesto: dinheiro direto no banco", nil)
		linha("🔫 Loja de armas", "Armas, munição, colete e capacete", nil)
		linha("💍 Joalheria / 🏦 Banco", "Roubo: precisa SEGURAR uma arma", nil)
		linha("🕵 Receptadores escondidos", "4 pela cidade (becos e a praça do parque), sem ícone no mapa. Compram roubados: pagam sujo", nil)
		linha("🧼 Lava-jato · Lavanderia · Clube", "Lavam dinheiro sujo (taxas 30% · 20% · 10%)", nil)
		linha("🏚 Esconderijo", "E guarda · F pega dinheiro sujo (ratos!)", nil)
		if UI.toque() then
			secao("👆 CONTROLES")
			linha("🔫 Botão vermelho: atirar", "Segure para atirar e arraste o dedo nele para mirar ao mesmo tempo. Sem arma vira 👊 soco", nil)
			linha("🎯 mirar · 🔄 recarregar", "Aparecem com arma de fogo na mão", nil)
			linha("🏃 correr · 🤸 rolar · 🧎 agachar", "Correr, rolar e atirar gastam energia", nil)
			linha("📷 embaixo do minimapa", "Troca 1ª/3ª pessoa. Toque nos botões que aparecem para interagir", nil)
		else
			secao("⌨ TECLAS")
			linha("Shift correr · Ctrl deslizar · C agachar", "Correr, deslizar e atirar gastam energia", nil)
			linha("V câmera · R recarregar · TAB/M celular", "E interage com balcões e objetos", nil)
			linha("Clique sem arma: soco 👊", "Aperte o número da arma de novo para guardar", nil)
		end
	end

	local abrir, fecharCelular -- definidas mais abaixo (os ícones com "acao" fecham o celular)

	-- CASA (Bairro Nobre: Sistemas/Imoveis.lua + Cliente/ImoveisCliente.lua) ------------------------
	local function pedirImovel(acao: string, arg)
		task.spawn(function()
			remotes:WaitForChild("Imovel"):InvokeServer(acao, arg)
		end)
	end
	local confirmarVenda = 0
	function APPS.Casa()
		local II = Config.Imoveis
		local tipo = II.tipos[player:GetAttribute("ImovelTipo") or ""]
		if not tipo then
			local nobre = nil
			for _, l in Config.Mapa.lugares do
				if l.id == "BairroNobre" then
					nobre = l
				end
			end
			secao("🏡 VOCÊ AINDA NÃO TEM CASA")
			linha("Vá ao Bairro Nobre (leste da cidade)", "Placas vermelhas À VENDA: aperte E para ver", if nobre then {
				{ rotulo = "GPS", cor = VERDE, acao = function()
					Mapa.marcar(nobre)
					desenhar()
				end },
			} else nil)
			secao("💰 PREÇOS")
			for _, id in { "casa", "mansao" } do
				local t = II.tipos[id]
				linha(("%s · compra %s"):format(t.nome, UI.dinheiro(t.preco)), ("Aluguel %s/dia · cofre %s · %d móveis"):format(UI.dinheiro(t.aluguel), UI.dinheiro(t.cofre), t.moveis), nil)
			end
			secao("🏠 A CASA SERVE PARA")
			linha("🛏 Nascer nela", "Toda vez que entrar no jogo ou morrer", nil)
			linha("🔐 Cofre de dinheiro sujo", "Sem ratos (no esconderijo eles comem 5%)", nil)
			linha("🚗 Garagem · 🛋 Decorar", "Tire o carro em casa e coloque móveis com o mouse", nil)
			return
		end
		local loteId = player:GetAttribute("ImovelLote") or ""
		local comprado = player:GetAttribute("ImovelComprado") == true
		local situacao = "Comprada · é sua para sempre"
		if not comprado then
			situacao = ("Alugada · vence em %s"):format(faltaTexto(player:GetAttribute("ImovelVence") or 0) or "?")
		end
		secao(("🏠 SUA %s"):format(string.upper(tipo.nome)))
		linha(tipo.nome .. (if loteId ~= "" then " " .. loteId else ""), situacao, if loteId ~= "" then {
			{ rotulo = "GPS", cor = VERDE, acao = function()
				local def = BairroNobre.porId(loteId)
				if def then
					Mapa.marcar({ id = "MinhaCasa", nome = "Minha casa", emoji = "🏠", alvo = "", pos = Vector2.new(def.cf.Position.X, def.cf.Position.Z) })
					desenhar()
				end
			end },
		} else nil)
		if loteId == "" then
			linha("⚠ Todas ocupadas neste servidor", "Ela aparece quando você entrar em outro servidor", nil)
		end
		local cofre = player:GetAttribute("CofreCasa") or 0
		linha(("🔐 Cofre: %s / %s"):format(UI.dinheiro(cofre), UI.dinheiro(tipo.cofre)), "Dentro de casa: E guarda · F pega", nil)
		barra(cofre / tipo.cofre, AMARELO)
		linha(("🛋 Móveis: %d / %d"):format(player:GetAttribute("ImovelMoveis") or 0, tipo.moveis), "Escolha, aponte o mouse no piso e clique", if loteId ~= "" then {
			{ rotulo = "Decorar", cor = VERDE, acao = function()
				fecharCelular()
				ImoveisCliente.decorar()
			end },
		} else nil)
		secao("📄 CONTRATO")
		if not comprado then
			linha(("Renovar +1 dia · %s"):format(UI.dinheiro(tipo.aluguel)), ("Dá para adiantar até %d dias"):format(II.maxDiasAluguel), {
				{ rotulo = "Renovar", cor = VERDE, acao = function() pedirImovel("renovar") end },
			})
		end
		local confirmando = os.clock() - confirmarVenda < 4
		linha(if comprado then ("Vender por %s"):format(UI.dinheiro(math.floor(tipo.preco * II.venda))) else "Encerrar o aluguel",
			if confirmando then "Toque de novo para CONFIRMAR" else "O dinheiro do cofre vai para a sua bolsa", {
			{ rotulo = if confirmando then "Certeza?" elseif comprado then "Vender" else "Encerrar", cor = VERMELHO, acao = function()
				if os.clock() - confirmarVenda < 4 then
					confirmarVenda = 0
					pedirImovel("vender")
				else
					confirmarVenda = os.clock()
					desenhar()
				end
			end },
		})
	end
	local ICONES = {
		{ id = "Mochila", icone = "mochila", nome = "Mochila", cor = Color3.fromRGB(220, 120, 45) },
		{ id = "Mapa", icone = "mapa", nome = "Mapa", cor = Color3.fromRGB(40, 170, 120) },
		{ id = "Missoes", icone = "missoes", nome = "Missões", cor = Color3.fromRGB(55, 135, 230) },
		{ id = "Skills", icone = "skills", nome = "Skills", cor = Color3.fromRGB(215, 165, 30) },
		{ id = "Garagem", icone = "garagem", nome = "Garagem", cor = Color3.fromRGB(150, 70, 210) },
		{ id = "Faccao", icone = "faccao", nome = "Facção", cor = Color3.fromRGB(205, 55, 60) },
		{ id = "Ranking", icone = "ranking", nome = "Ranking", cor = Color3.fromRGB(240, 145, 25) },
		{ id = "Procurados", icone = "alvo", nome = "Procurados", cor = Color3.fromRGB(190, 35, 35) },
		{ id = "Casa", icone = "casa", nome = "Casa", cor = Color3.fromRGB(200, 150, 50) },
		{ id = "Convidar", icone = "pessoa", nome = "Convidar", cor = Color3.fromRGB(35, 165, 95) },
		{ id = "Guia", icone = "guia", nome = "Guia", cor = Color3.fromRGB(80, 90, 120) },
		-- apps com "acao" não abrem tela no celular: fazem outra coisa (e fecham o celular)
		{ id = "Estilo", icone = "roupa", nome = "Estilo", cor = Color3.fromRGB(220, 70, 150), acao = function() Menu.personalizar() end },
	}
	local DIAS = { "domingo", "segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado" }
	local MESES = { "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro" }
	local selos = {} -- bolinha vermelha em cima do ícone (ex.: convites de facção)

	local appAtual: string? = nil

	function desenhar()
		if not aberto then
			return
		end
		-- NAVEGAÇÃO (Felipe, 05/12: "revise quais apps do celular pode melhorar em questão de navegação"):
		-- no toque os botões ficam do tamanho do dedo (≥ 40 px) e o X / voltar maiores
		local toque = UI.compacto()
		LARG_BOTAO, ALT_BOTAO = if toque then 92 else 78, if toque then 40 else 30
		fechar.Size = if toque then UDim2.fromOffset(44, 30) else UDim2.fromOffset(30, 22)
		fechar.Position = if toque then UDim2.new(1, -54, 0, 3) else UDim2.new(1, -42, 0, 6)
		voltar.Size = if toque then UDim2.fromOffset(44, 34) else UDim2.fromOffset(36, 30)
		fundoIconeApp.Position = UDim2.fromOffset(if toque then 62 else 54, 4)
		tituloApp.Position = UDim2.fromOffset(if toque then 100 else 92, 7)
		local agora = os.date("*t")
		telaInicial.Relogio.Text = os.date("%H:%M")
		if not appAtual then
			telaInicial.Visible = true
			telaApp.Visible = false
			-- data, cartão de resumo e selos
			data.Text = ("%s, %d de %s"):format(DIAS[agora.wday], agora.day, MESES[agora.month])
			local ls = player:FindFirstChild("leaderstats")
			local banco = ls and ls:FindFirstChild("Banco")
			cartaoBanco.Text = "🏦 Banco  " .. UI.dinheiro(banco and banco.Value or 0)
			cartaoSujo.Text = ("💵 Sujo  %s     🏚 Guardado  %s"):format(UI.dinheiro(player:GetAttribute("Bolsa") or 0), UI.dinheiro(player:GetAttribute("SujoGuardado") or 0))
			local missao = Config.Missoes[player:GetAttribute("MissaoIndice") or 1]
			cartaoMissao.Text = if missao then ("▶ %s (%d/%d)"):format(missao.titulo, player:GetAttribute("MissaoProgresso") or 0, missao.meta) else "🏆 Todas as missões feitas"
			local convites = player:GetAttribute("ConvitesFaccao") or ""
			local n = if convites == "" then 0 else #string.split(convites, ";")
			selos.Faccao.Visible = n > 0
			selos.Faccao.Text = tostring(n)
			return
		end
		telaInicial.Visible = false
		telaApp.Visible = true
		if mapaGrande then
			mapaGrande.quadro.Parent = nil -- guarda o mapa (não apaga junto com a lista)
		end
		for _, c in lista:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		ordem = 0
		for _, ic in ICONES do
			if ic.id == appAtual then
				tituloApp.Text = ic.nome
				fundoIconeApp.BackgroundColor3 = ic.cor
				if ic.iconeItem then
					IconesItens.aplicar(iconeApp, ic.iconeItem) -- desenho da folha de ícones dos itens
					iconeApp.ImageColor3 = Color3.new(1, 1, 1)
				else
					iconeApp.Image = Config.Celular.folhaIcones
					iconeApp.ImageColor3 = Color3.new(1, 1, 1)
					iconeApp.ImageRectSize = Vector2.new(Config.Celular.celula, Config.Celular.celula)
					UI.mudarIcone(iconeApp, ic.icone)
				end
			end
		end
		APPS[appAtual]()
	end

	local function abrirApp(id: string?)
		local antes = appAtual
		appAtual = id
		player:SetAttribute("CelularApp", id or "") -- o tutorial confere qual app está aberto
		if id == "Convidar" and antes ~= id then
			avisoIndicacao = nil -- a resposta do último código só aparece até sair do app
		end
		lista.CanvasPosition = Vector2.zero
		desenhar()
		-- o app entra deslizando da direita, como num celular de verdade
		if id and not antes then
			telaApp.Position = UDim2.fromScale(1, 0)
			TweenService:Create(telaApp, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, 0) }):Play()
		end
	end

	for i, ic in ICONES do
		local botao = UI.novo("TextButton", { Name = "App_" .. tostring(ic.id or i), Text = "", BackgroundTransparency = 1, LayoutOrder = i, Parent = grade })
		local icone = UI.novo("Frame", {
			Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0.5, 0, 0, 2), AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = ic.cor, BorderSizePixel = 0, Parent = botao,
		})
		UI.cantos(icone, 15)
		UI.novo("UIGradient", { -- brilho de cima para baixo
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175)), Rotation = 90, Parent = icone,
		})
		if ic.iconeItem then
			local img = UI.novo("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Parent = icone })
			IconesItens.aplicar(img, ic.iconeItem)
			img.ImageColor3 = Color3.new(1, 1, 1)
		else
			UI.icone(ic.icone, { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(11, 11), Parent = icone })
		end
		UI.texto({
			Size = UDim2.new(1, 4, 0, 16), Position = UDim2.new(0, -2, 0, 60), Text = ic.nome, Font = Enum.Font.GothamMedium,
			TextScaled = false, TextSize = 12, Parent = botao,
		})
		local selo = UI.texto({
			Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0.5, 18, 0, -4), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(235, 50, 50),
			Text = "", TextScaled = false, TextSize = 12, Visible = false, ZIndex = 3, Parent = botao,
		})
		UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = selo })
		selos[ic.id] = selo
		botao.MouseButton1Click:Connect(function()
			if ic.acao then
				fecharCelular()
				ic.acao()
			else
				abrirApp(ic.id)
			end
		end)
	end
	-- o app Mapa se redesenha quando o GPS muda; aberto, só as distâncias mudam a cada 2 s
	-- (antes a lista inteira era refeita a cada 2 s e o clique no botão GPS às vezes se perdia)
	Mapa.aoMudar(function()
		if appAtual == "Mapa" then
			desenhar()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			if aberto and appAtual == "Mapa" then
				atualizarDistancias()
			end
		end
	end)
	voltar.MouseButton1Click:Connect(function()
		abrirApp(nil)
	end)
	-- deslizar o dedo para a direita dentro de um app = voltar (como no celular de verdade); Backspace no PC
	UserInputService.TouchSwipe:Connect(function(direcao, _, processado)
		if aberto and appAtual and direcao == Enum.SwipeDirection.Right then
			abrirApp(nil)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if aberto and appAtual and input.KeyCode == Enum.KeyCode.Backspace and not UserInputService:GetFocusedTextBox() then
			abrirApp(nil)
		end
	end)
	home.MouseButton1Click:Connect(function()
		abrirApp(nil)
	end)

	-- ÍCONE DO CELULAR (meio da lateral direita): clicar abre o celular
	local aba = UI.novo("TextButton", {
		Name = "IconeCelular", Size = UDim2.fromOffset(ICONE, ICONE), Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Color3.fromRGB(16, 16, 24), BackgroundTransparency = 0.15,
		Text = "", AutoButtonColor = true, Visible = false, ZIndex = 20, Parent = gui,
	})
	UI.cantos(aba, 18)
	local contornoIcone = UI.novo("UIStroke", { Color = Color3.fromRGB(150, 110, 230), Thickness = 2, Transparency = 0.2, Parent = aba })
	-- desenho do aparelho: corpo preto, tela roxa e os quadradinhos dos apps
	local mini = UI.novo("Frame", {
		Size = UDim2.fromOffset(26, 42), Position = UDim2.new(0.5, 0, 0.5, -3), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(8, 8, 10), BorderSizePixel = 0, ZIndex = 21, Parent = aba,
	})
	UI.cantos(mini, 6)
	UI.novo("UIStroke", { Color = Color3.fromRGB(190, 190, 205), Thickness = 1.5, Parent = mini })
	local miniTela = UI.novo("Frame", {
		Size = UDim2.new(1, -6, 1, -8), Position = UDim2.fromOffset(3, 4), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = 22, Parent = mini,
	})
	UI.cantos(miniTela, 3)
	UI.novo("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(120, 80, 200), Color3.fromRGB(30, 30, 62)), Rotation = 90, Parent = miniTela,
	})
	local CORES_APPS = { Color3.fromRGB(255, 205, 70), Color3.fromRGB(80, 200, 120), Color3.fromRGB(90, 160, 255),
		Color3.fromRGB(240, 90, 90), Color3.fromRGB(255, 140, 60), Color3.fromRGB(200, 120, 255) }
	for i, cor in CORES_APPS do
		local col, lin = (i - 1) % 2, math.floor((i - 1) / 2)
		local q = UI.novo("Frame", {
			Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(3 + col * 8, 4 + lin * 9), BackgroundColor3 = cor,
			BorderSizePixel = 0, ZIndex = 23, Parent = miniTela,
		})
		UI.cantos(q, 2)
	end
	-- tecla embaixo (ou "toque" no celular/tablet)
	local teclaIcone = UI.texto({
		Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -13), TextScaled = false, TextSize = 10,
		Text = "TAB", Font = Enum.Font.GothamBlack, TextColor3 = AMARELO, ZIndex = 21, Parent = aba,
	})
	task.spawn(function() -- celular: não tem tecla, a letra some
		while teclaIcone.Parent do
			teclaIcone.Visible = not UI.compacto()
			task.wait(1)
		end
	end)
	-- bolinha vermelha quando há convite de facção
	local avisoIcone = UI.novo("Frame", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -4, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(235, 50, 50), BorderSizePixel = 0, Visible = false, ZIndex = 24, Parent = aba,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = avisoIcone })
	local function verAviso()
		avisoIcone.Visible = (player:GetAttribute("ConvitesFaccao") or "") ~= ""
	end
	player:GetAttributeChangedSignal("ConvitesFaccao"):Connect(verAviso)
	verAviso()
	aba.MouseEnter:Connect(function()
		contornoIcone.Color = AMARELO
	end)
	aba.MouseLeave:Connect(function()
		contornoIcone.Color = Color3.fromRGB(150, 110, 230)
	end)

	-- celular aberto = mouse solto (Felipe, 04/12/2026: "quando abre o menu libera o mouse, só com menu aberto"):
	-- botão Modal invisível destrava o mouse até na 1ª pessoa; UIAberta impede tiro/soco ao clicar fora do celular
	local modalCelular = UI.novo("TextButton", {
		Name = "SoltaMouseCelular", Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = true,
		Visible = false, Parent = gui,
	})
	-- celular aberto no toque: tocar fora do aparelho fecha
	local foraCelular = UI.novo("TextButton", {
		Name = "ForaCelular", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6,
		Text = "", AutoButtonColor = false, Visible = false, ZIndex = 7, Parent = gui,
	})
	foraCelular.Activated:Connect(function()
		abrir(false)
	end)
	function fecharCelular()
		abrir(false)
	end
	function abrir(valor: boolean)
		aberto = valor
		modalCelular.Visible = valor
		foraCelular.Visible = valor and UI.compacto()
		UI.janelaAberta("Celular", valor)
		aba.Visible = not valor and player.Character ~= nil
		player:SetAttribute("CelularAberto", valor)
		TweenService:Create(corpo, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = posicao(valor) }):Play()
		if valor then
			desenhar()
		end
	end
	aba.MouseButton1Click:Connect(function()
		abrir(true)
	end)

	-- o ícone do celular aparece quando o jogador entra no jogo (a tela inicial fica limpa)
	player.CharacterAdded:Connect(function()
		corpo.Visible = true
		aba.Visible = not aberto
	end)
	if player.Character then
		corpo.Visible = true
		aba.Visible = true
	end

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
	local RELEVANTES = { AcessoriosInstalados = true, Bolsa = true, SujoGuardado = true, NivelPersonagem = true, XPPersonagem = true, MissaoIndice = true, MissaoProgresso = true, VeiculosComprados = true, VeiculoAtivo = true, VeiculoTrancado = true, CorNeon = true, VeiculosVence = true,
		Faccao = true, FaccaoId = true, FaccaoLider = true, FaccaoMembros = true, FaccaoVagas = true, ConvitesFaccao = true,
		ImovelTipo = true, ImovelLote = true, ImovelComprado = true, ImovelVence = true, CofreCasa = true, ImovelMoveis = true,
		IndicacaoCodigo = true, IndicacaoUsou = true, IndicacaoPode = true, IndicacaoMotivo = true, IndicacaoAmigos = true, IndicacaoGanhos = true, IndicacaoHoje = true }
	player.AttributeChanged:Connect(function(nome)
		if nome == "FaccaoId" or nome == "FaccaoMembros" or nome == "FaccaoLider" then
			infoFaccao = nil -- a lista de membros mudou: pede de novo
		end
		if RELEVANTES[nome] or nome:sub(1, 3) == "XP_" or nome:sub(1, 6) == "Nivel_" then
			desenhar()
		end
	end)

	player:GetAttributeChangedSignal("FaccaoCaixa"):Connect(function()
		desenhar()
	end)

	-- TECLAS TAB e M (Felipe, 07/12/2026: o I não funcionava, trocou para o TAB; o TAB do Roblox abria a lista de
	-- jogadores: o ContextActionService com prioridade máxima "afunda" o aperto e só o celular abre).
	-- Escutamos de dois jeitos (UserInputService e ContextActionService); o que chegar primeiro vale;
	-- a trava de 0,25 s impede abrir e fechar no mesmo aperto.
	local TECLAS = { [Enum.KeyCode.Tab] = true, [Enum.KeyCode.M] = true }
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
	end, false, 100000, Enum.KeyCode.Tab, Enum.KeyCode.M)

	-- (no celular/tablet basta tocar no ícone)
end

return InventarioUI
