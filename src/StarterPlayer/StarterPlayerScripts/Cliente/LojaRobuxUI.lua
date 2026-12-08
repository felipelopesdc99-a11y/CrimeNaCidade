--[[
	LOJA DE ROBUX — tela (servidor: Sistemas/LojaRobux.lua, lista em Config.LojaRobux).
	Botão dourado "💎 LOJA" no canto superior esquerdo, na barra do Roblox, ao lado do botão do chat
	(pedido do Felipe, 04/12/2026; a posição segue GuiService.TopbarInset, o espaço livre da barra). Abas: Exclusivos (passes), Dinheiro, Boosts, Pacotes.
	Exclusivos com `aluguel` mostram também os botões de 7 e 30 dias (e quanto falta, se já está alugado).
	Cada cartão mostra o preço em Robux; clicar pede ao servidor, que abre a janela de compra da Roblox
	(ou, no Studio com id 0, entrega na hora para testar).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent.UI)
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local LojaRobuxUI = {}

local L = Config.LojaRobux
local ROBUX = utf8.char(0xE002) -- ícone do Robux nas fontes do Roblox
local OURO = Color3.fromRGB(255, 196, 40)
local ABAS = {
	{ id = "exclusivos", nome = "💎 Exclusivos" },
	{ id = "kits", nome = "👑 Kits" },
	{ id = "dinheiro", nome = "💵 Dinheiro" },
	{ id = "boosts", nome = "⚡ Boosts" },
	{ id = "pacotes", nome = "🔫 Pacotes" },
}

local abrirFn = nil
local EH_PASSE = {} -- [chave] = true para os game passes (compra única)
local PASSE = {} -- [chave] = passe
for _, p in L.passes do
	EH_PASSE[p.chave] = true
	PASSE[p.chave] = p
end

-- KIT: quanto custaria comprar cada coisa separada (aluguel de `dias` ou para sempre)
local function somaAvulsa(kit): number
	local total = 0
	for _, chave in kit.passes or {} do
		local p = PASSE[chave]
		if p and kit.dias then
			-- opção de aluguel com os mesmos dias; sem ela (VIP só tem 1 mês/1 ano), a menor opção proporcional
			local igual, menor = nil, nil
			for _, op in p.aluguel or {} do
				if op.dias == kit.dias then
					igual = op
				elseif not menor or op.dias < menor.dias then
					menor = op
				end
			end
			if igual then
				total += igual.robux
			elseif menor then
				total += math.floor(menor.robux * kit.dias / menor.dias + 0.5)
			end
		elseif p then
			total += p.robux
		end
	end
	return total
end

local function milhar(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

function LojaRobuxUI.abrir()
	if abrirFn then
		abrirFn()
	end
end

function LojaRobuxUI.iniciar(gui: ScreenGui)
	local player = Players.LocalPlayer
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LojaRobux") :: RemoteFunction
	local C = UI.CORES

	-- botão na barra de cima do Roblox (ao lado do chat): tela própria que ignora o espaço da barra
	local topo = Instance.new("ScreenGui")
	topo.Name = "LojaRobuxTopo"
	topo.ResetOnSpawn = false
	topo.IgnoreGuiInset = true
	topo.DisplayOrder = 5
	topo.Parent = player:WaitForChild("PlayerGui")
	local ALTURA_BOTAO = 40
	local botao = UI.novo("TextButton", {
		Name = "BotaoLojaRobux", Size = UDim2.fromOffset(112, ALTURA_BOTAO), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = OURO, Text = "", AutoButtonColor = true, Parent = topo,
	})
	UI.cantos(botao, ALTURA_BOTAO // 2)
	local function posicionarBotao()
		local barra = GuiService.TopbarInset -- espaço livre da barra (à direita do menu e do chat)
		local x = if barra.Width > 0 then barra.Min.X + 4 else 112
		local meio = if barra.Height > 0 then barra.Min.Y + barra.Height / 2 else 30
		botao.Position = UDim2.fromOffset(x, meio)
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(posicionarBotao)
	posicionarBotao()
	-- celular / tela baixa: botão menor (acompanha o HUD compacto, mas não fica pequeno demais para o dedo)
	local escalaBotao = UI.novo("UIScale", { Parent = botao })
	local function escalarBotao()
		escalaBotao.Scale = if UI.compacto() then math.max(UI.escalaHUD(), 0.72) else 1
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(escalarBotao)
	escalarBotao()
	UI.borda(botao, Color3.fromRGB(255, 240, 180), 0.1, 2)
	local brilho = UI.novo("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 170, 20)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 240, 150)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 170, 20)),
		}),
		Parent = botao,
	})
	TweenService:Create(brilho, TweenInfo.new(2.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()
	brilho.Offset = Vector2.new(-1, 0)
	UI.texto({
		Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 5), Text = "💎 LOJA",
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(60, 34, 0), Parent = botao,
	})

	local jan, conteudo, fechar, _, subtitulo = UI.janela({
		nome = "LojaRobux", titulo = "LOJA VIP", subtitulo = "Itens exclusivos e melhorias com Robux", icone = "carrinho",
		cor = Color3.fromRGB(200, 140, 10), tamanho = Vector2.new(660, 470), ZIndex = 7, Parent = gui,
	})
	fechar.Modal = true -- solta o mouse enquanto a loja está aberta

	-- abas
	local barra = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = conteudo })
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = barra })
	local botoesAba = {}
	local lista = UI.novo("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -44), Position = UDim2.fromOffset(0, 44), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = conteudo,
	})
	local grade = UI.novo("UIGridLayout", {
		CellSize = UDim2.new(0.5, -6, 0, 132), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista,
	})

	local abaAtual = "exclusivos"
	local info = nil
	local ocupado = false

	local function itensDaAba(aba: string)
		local t = {}
		for _, p in L.passes do
			if p.aba == aba then
				table.insert(t, p)
			end
		end
		for _, p in L.produtos do
			if p.aba == aba then
				table.insert(t, p)
			end
		end
		return t
	end

	local function minutos(ate: number?): number
		if not info or not ate then
			return 0
		end
		return math.max(0, math.floor((ate - info.agora) / 60))
	end

	local desenhar

	local function comprar(item)
		if ocupado then
			return
		end
		ocupado = true
		local ok, resp = pcall(function()
			return remote:InvokeServer("comprar", item.chave)
		end)
		ocupado = false
		if ok then
			task.delay(1, function()
				local ok2, okInfo, dados = pcall(function()
					return remote:InvokeServer("info")
				end)
				if ok2 and okInfo then
					info = dados
					desenhar()
				end
			end)
		end
		return resp
	end

	local function cartao(item, ordem: number)
		local tem = EH_PASSE[item.chave] and info and info.possui and info.possui[item.chave]
		local ehKit = item.efeito == "kit"
		if ehKit and not item.dias and info and info.possui then
			-- kit PARA SEMPRE: "você tem" quando já é dono de tudo que vem nele
			tem = true
			for _, chave in item.passes or {} do
				if not info.possui[chave] then
					tem = false
				end
			end
		end
		local f = UI.novo("Frame", { BackgroundColor3 = C.linha, BorderSizePixel = 0, LayoutOrder = ordem, Parent = lista })
		UI.cantos(f, 12)
		local dourado = item.aba == "exclusivos" or ehKit
		UI.borda(f, if dourado then OURO else C.borda, if dourado then 0.3 else 0.5, 1.5)
		UI.texto({ Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(10, 10), Text = item.emoji or "💎", Parent = f })
		UI.texto({
			Size = UDim2.new(1, -70, 0, 22), Position = UDim2.fromOffset(62, 10), Text = item.nome, TextScaled = false, TextSize = 17,
			Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = if dourado then OURO else C.texto, Parent = f,
		})
		local desc = item.desc or ""
		if ehKit then
			-- preço riscado (tudo separado) e o desconto
			local avulso = somaAvulsa(item)
			local preco = (info and info.precos and info.precos[item.chave]) or item.robux
			if avulso > preco then
				desc = ('<font color="#ff6b6b"><s>%s %s</s></font>  <b>-%d%%</b>  ·  %s'):format(
					ROBUX, milhar(avulso), math.floor((1 - preco / avulso) * 100 + 0.5), desc)
			end
		end
		local alugadoAte = info and info.alugados and info.alugados[item.chave]
		local temAluguel = EH_PASSE[item.chave] and item.aluguel ~= nil and #item.aluguel > 0 and not tem
		if alugadoAte and not tem then
			local resta = math.max(0, alugadoAte - info.agora)
			desc = ("⏳ ALUGADO: faltam %dd %dh. "):format(resta // 86400, (resta % 86400) // 3600) .. desc
		elseif item.efeito == "xpTempo" and minutos(info and info.xpAte) > 0 then
			desc = ("Ativo: %d min restantes. "):format(minutos(info.xpAte)) .. desc
		elseif item.efeito == "protecaoTempo" and minutos(info and info.protecaoAte) > 0 then
			desc = ("Ativo: %d min restantes. "):format(minutos(info.protecaoAte)) .. desc
		elseif item.efeito == "dinheiro" then
			desc = "Vai direto para o seu BANCO (dinheiro limpo)."
		end
		UI.texto({
			Size = UDim2.new(1, -72, 0, 56), Position = UDim2.fromOffset(62, 34), Text = desc, TextScaled = false, TextSize = 13, RichText = ehKit,
			Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.cinza, Parent = f,
		})
		if item.selo then
			local s = UI.novo("Frame", {
				Size = UDim2.fromOffset(110, 20), Position = UDim2.new(1, -118, 0, 10), BackgroundColor3 = C.vermelho, BorderSizePixel = 0, Parent = f,
			})
			UI.cantos(s, 6)
			UI.texto({ Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = item.selo, Parent = s })
		end
		-- SERVIDORES VIP: quem tem o VIP (comprado ou alugado) entra num servidor só de VIPs (ou volta para um normal)
		if item.efeito == "vip" and (tem or alugadoAte) then
			local dentro = info and info.servidorVip
			local bs = UI.botao({
				Size = UDim2.fromOffset(170, 24), Position = UDim2.new(1, -178, 0, 8),
				BackgroundColor3 = if dentro then C.borda else Color3.fromRGB(150, 90, 210),
				Text = if dentro then "🏙 SAIR DO SERVIDOR VIP" else "🌐 SERVIDOR VIP", Parent = f,
			})
			bs.MouseButton1Click:Connect(function()
				if ocupado then
					return
				end
				ocupado = true
				local ok, okResp, msg = pcall(function()
					return remote:InvokeServer(if dentro then "sairVip" else "servidorVip")
				end)
				ocupado = false
				if ok and okResp and msg then
					bs.Text = msg
				end
			end)
		end
		-- um botão de compra (item = o que o servidor recebe: só a chave importa)
		local function botaoCompra(compra, rotulo: string?, robux: number, id: number?, tamanho: UDim2, posicao: UDim2, corBase: Color3)
			local emBreve = (not id or id <= 0) and not (info and info.teste)
			robux = (info and info.precos and info.precos[compra.chave]) or robux -- preço do Creator Hub, se o item já existe
			local texto, cor = (if rotulo then rotulo .. " · " else "") .. ROBUX .. " " .. tostring(robux), corBase
			if tem then
				texto, cor = "✔ VOCÊ TEM", C.borda
			elseif emBreve then
				texto, cor = (if rotulo then rotulo .. " · " else "") .. "EM BREVE", C.borda
			end
			local b = UI.botao({
				Size = tamanho, Position = posicao, BackgroundColor3 = cor, Text = texto,
				AutoButtonColor = not tem and not emBreve, Parent = f,
			})
			if not tem and not emBreve then
				b.MouseButton1Click:Connect(function()
					b.Text = "..."
					comprar(compra)
					task.delay(1.5, function()
						if b.Parent then
							b.Text = texto
						end
					end)
				end)
			end
		end
		if temAluguel then
			local n = #item.aluguel
			for i, op in item.aluguel do
				botaoCompra(
					{ chave = ("%s_%dd"):format(item.chave, op.dias) }, op.rotulo or ("%d DIAS"):format(op.dias), op.robux, op.id,
					UDim2.new(1 / n, -10 - 10 / n, 0, 30), UDim2.new((i - 1) / n, 10 - (i - 1) * 10 / n, 1, -78),
					Color3.fromRGB(60, 130, 200)
				)
			end
		end
		botaoCompra(item, if temAluguel then "PARA SEMPRE" else nil, item.robux, item.id,
			UDim2.new(1, -20, 0, 32), UDim2.new(0, 10, 1, -40), C.verde)
	end

	function desenhar()
		for _, c in lista:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for id, b in botoesAba do
			b.BackgroundColor3 = if id == abaAtual then OURO else C.linha
			b.TextColor3 = if id == abaAtual then Color3.fromRGB(50, 30, 0) else C.texto
		end
		grade.CellSize = UDim2.new(0.5, -6, 0, if abaAtual == "exclusivos" or abaAtual == "kits" then 172 else 132)
		for i, item in itensDaAba(abaAtual) do
			cartao(item, i)
		end
		local partes = {}
		if info and minutos(info.xpAte) > 0 then
			table.insert(partes, ("⭐ XP 2×: %d min"):format(minutos(info.xpAte)))
		end
		if info and minutos(info.protecaoAte) > 0 then
			table.insert(partes, ("🛡 Protegido: %d min"):format(minutos(info.protecaoAte)))
		end
		subtitulo.Text = if #partes > 0 then table.concat(partes, "  ·  ") else "Itens exclusivos e melhorias com Robux"
	end

	for i, a in ABAS do
		local b = UI.botao({
			Size = UDim2.new(1 / #ABAS, -6, 1, 0), BackgroundColor3 = C.linha, Text = a.nome, LayoutOrder = i, Parent = barra,
		})
		botoesAba[a.id] = b
		b.MouseButton1Click:Connect(function()
			abaAtual = a.id
			lista.CanvasPosition = Vector2.zero
			desenhar()
		end)
	end

	local function abrir()
		jan.Visible = true
		UI.janelaAberta("LojaRobux", true)
		lista.CanvasPosition = Vector2.zero
		desenhar()
		task.spawn(function()
			local ok, okInfo, dados = pcall(function()
				return remote:InvokeServer("info")
			end)
			if ok and okInfo then
				info = dados
				if jan.Visible then
					desenhar()
				end
			end
		end)
	end
	abrirFn = abrir
	local function fecharJanela()
		jan.Visible = false
		UI.janelaAberta("LojaRobux", false)
	end
	botao.MouseButton1Click:Connect(function()
		if jan.Visible then
			fecharJanela()
		else
			abrir()
		end
	end)
	fechar.MouseButton1Click:Connect(fecharJanela)
	-- o botão só aparece depois de entrar no jogo (a tela inicial fica limpa)
	local function verBotao()
		botao.Visible = player.Character ~= nil
	end
	player.CharacterAdded:Connect(verBotao)
	verBotao()
end

return LojaRobuxUI
