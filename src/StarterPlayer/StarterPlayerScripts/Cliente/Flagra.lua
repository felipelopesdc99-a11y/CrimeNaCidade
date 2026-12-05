--[[
	📸 FLAGRA no celular (Felipe, 05/12/2026: rede social do jogo — foto em 1ª ou 3ª pessoa com legenda, seguir, mundial).
	Servidor: Sistemas/Flagra.lua. Foto desenhada pela cena: Cliente/FotoCena.lua. Números: Config.Flagra.

	- App 📸 Flagra (InventarioUI chama Flagra.desenharApp): abas Seguindo / Explorar / Perfil, botão TIRAR FOTO,
	  cartões com foto, legenda, ❤ curtir, seguir e apagar; tocar no nome abre o perfil; busca por nome de usuário.
	- MODO CÂMERA (Flagra.abrirCamera): o celular fecha, aparece o botão de tirar a foto, o 🔄 troca 1ª/3ª pessoa
	  (Camera.alternar) e o X sai. Na hora da foto a tela fica limpa (sem HUD). Depois: prévia + legenda + POSTAR.
	- Foto de verdade: com o jogo publicado o print sobe para a Roblox (salvar na galeria → permissão → upload);
	  quando a Roblox termina (e aprova), a foto do post vira o print. Antes disso (e no Studio) aparece a cena.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local CaptureService = game:GetService("CaptureService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local IconesItens = require(ReplicatedStorage:WaitForChild("IconesItens"))
local UI = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)
local FotoCena = require(script.Parent.FotoCena)
local TerritoriosCliente = require(script.Parent.TerritoriosCliente)

local player = Players.LocalPlayer
local F = Config.Flagra
local remoto = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Flagra")

local Flagra = {}

local ROSA = Color3.fromRGB(235, 70, 130)
local CINZA = Color3.fromRGB(196, 202, 222)
local FUNDO = Color3.fromRGB(28, 30, 44)

local ligacoes = { redesenhar = function() end, fecharCelular = function() end, abrirCelular = function() end, avisar = nil }
function Flagra.ligar(l)
	for k, v in l do
		ligacoes[k] = v
	end
end

local function avisar(texto: string, cor: Color3?)
	if ligacoes.avisar then
		ligacoes.avisar(texto, cor)
	end
end

-- ESTADO DO APP ---------------------------------------------------------------------------------------
local estado = {
	aba = "explorar", -- "seguindo" | "explorar" | "perfil"
	feeds = {}, -- [aba] = lista de posts
	carregando = {},
	eu = nil, -- resposta do "eu"
	perfil = nil, -- perfil de outro aberto (resposta do "perfil")
	ativa = nil, -- id do post com a cena montada
	busca = "",
	erro = nil,
}
local curtidos = {} -- [postId] = true

local function redesenhar()
	ligacoes.redesenhar()
end

local function carregarEu()
	if estado.carregando.eu then
		return
	end
	estado.carregando.eu = true
	task.spawn(function()
		local ok, r = remoto:InvokeServer("eu")
		estado.carregando.eu = nil
		if ok then
			estado.eu = r
			curtidos = r.curtidos or {}
		else
			estado.erro = r
		end
		redesenhar()
	end)
end

local function carregarFeed(aba: string)
	if estado.carregando[aba] then
		return
	end
	estado.carregando[aba] = true
	task.spawn(function()
		local ok, lista = remoto:InvokeServer("feed", aba)
		estado.carregando[aba] = nil
		estado.feeds[aba] = if ok then lista else {}
		redesenhar()
	end)
end

local function abrirPerfil(userId: number)
	if estado.eu and userId == estado.eu.userId then
		estado.perfil = nil
		estado.aba = "perfil"
		redesenhar()
		return
	end
	task.spawn(function()
		local ok, r = remoto:InvokeServer("perfil", userId)
		if ok then
			estado.perfil = r
		else
			avisar(r or "Não deu para abrir o perfil.")
		end
		redesenhar()
	end)
end

-- FOTOS MONTADAS (guardadas entre um redesenho e outro: montar a cena é pesado) ---------------------------
local vps = {} -- [postId] = ViewportFrame
local ordemVps = {}
function Flagra.guardarFotos()
	for _, vp in vps do
		vp.Parent = nil
	end
end

local function vpDoPost(post)
	local vp = vps[post.id]
	if vp then
		return vp
	end
	vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromScale(1, 1)
	vp.BorderSizePixel = 0
	vps[post.id] = vp
	table.insert(ordemVps, post.id)
	while #ordemVps > 2 do
		local velho = table.remove(ordemVps, 1)
		if vps[velho] then
			vps[velho]:Destroy()
			vps[velho] = nil
		end
	end
	task.spawn(FotoCena.montar, vp, post.cena)
	return vp
end

-- AJUDANTES DE TELA ----------------------------------------------------------------------------------
local function tempo(t: number): string
	local d = math.max(0, os.time() - (t or 0))
	if d < 60 then
		return "agora"
	elseif d < 3600 then
		return ("há %d min"):format(d // 60)
	elseif d < 86400 then
		return ("há %d h"):format(d // 3600)
	end
	return ("há %d d"):format(d // 86400)
end

local function rosto(userId: number, tamanho: number, pai: Instance)
	local img = UI.novo("ImageLabel", {
		Size = UDim2.fromOffset(tamanho, tamanho), BackgroundColor3 = Color3.fromRGB(60, 62, 80),
		Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(userId), Parent = pai,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = img })
	return img
end

local function icone(id: string, tamanho: number, pai: Instance, props)
	local img = UI.novo("ImageLabel", { Size = UDim2.fromOffset(tamanho, tamanho), BackgroundTransparency = 1, Parent = pai })
	IconesItens.aplicar(img, id)
	if props then
		for k, v in props do
			img[k] = v
		end
	end
	return img
end

-- APP -------------------------------------------------------------------------------------------------
local ordem = 0
local function proximo(): number
	ordem += 1
	return ordem
end

local function botao(texto: string, cor: Color3, largura: number?, pai: Instance, altura: number?)
	local b = UI.botao({
		Size = if largura then UDim2.fromOffset(largura, altura or 34) else UDim2.new(1, 0, 0, altura or 34),
		BackgroundColor3 = cor, Text = texto, TextScaled = false, TextSize = 14, Parent = pai,
	})
	return b
end

local function cartaoPost(post, pai: Instance)
	local toque = UI.toque()
	local c = UI.painel({
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = FUNDO,
		BackgroundTransparency = 0.02, LayoutOrder = proximo(), Parent = pai,
	})
	UI.novo("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = c,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = c })

	-- quem postou (toque abre o perfil)
	local topo = UI.novo("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Text = "", LayoutOrder = 1, Parent = c,
	})
	rosto(post.autor, 34, topo)
	UI.texto({
		Size = UDim2.new(1, -42, 0, 18), Position = UDim2.fromOffset(42, 0), Text = post.nome or "?", TextScaled = false,
		TextSize = 15, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = topo,
	})
	local onde = if post.lugar and post.lugar ~= "" then " · 📍 " .. post.lugar else ""
	UI.texto({
		Size = UDim2.new(1, -42, 0, 15), Position = UDim2.fromOffset(42, 19), Text = ("@%s · %s%s"):format(post.usuario or "?", tempo(post.t), onde),
		TextScaled = false, TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = CINZA,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = topo,
	})
	topo.Activated:Connect(function()
		abrirPerfil(post.autor)
	end)

	-- a foto: o print de verdade (se já subiu) ou a cena montada
	local quadro = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 160), BackgroundColor3 = Color3.fromRGB(10, 10, 14), BorderSizePixel = 0, ClipsDescendants = true,
		LayoutOrder = 2, Parent = c,
	})
	UI.novo("UIAspectRatioConstraint", { AspectRatio = 16 / 10, DominantAxis = Enum.DominantAxis.Width, Parent = quadro })
	UI.cantos(quadro, 10)
	if (post.foto or 0) > 0 then
		UI.novo("ImageLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. post.foto,
			ScaleType = Enum.ScaleType.Crop, Parent = quadro,
		})
	elseif estado.ativa == post.id or vps[post.id] then
		local vp = vpDoPost(post)
		vp.Parent = quadro
	else
		local ver = UI.novo("TextButton", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(22, 24, 36), Text = "", Parent = quadro,
		})
		icone("_camera", 40, ver, { Position = UDim2.new(0.5, -20, 0.5, -30) })
		UI.texto({
			Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0.5, 16), Text = "Toque para ver a foto",
			TextScaled = false, TextSize = 14, TextColor3 = CINZA, Parent = ver,
		})
		ver.Activated:Connect(function()
			estado.ativa = post.id
			redesenhar()
		end)
	end

	if post.legenda and post.legenda ~= "" then
		UI.texto({
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = post.legenda, TextScaled = false,
			TextSize = 14, TextWrapped = true, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 3, Parent = c,
		})
	end

	-- curtir · seguir · apagar
	local acoes = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, if toque then 40 else 32), BackgroundTransparency = 1, LayoutOrder = 4, Parent = c })
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = acoes,
	})
	local curti = curtidos[post.id] == true
	local bCurtir = botao(("      %d"):format(post.curtidas or 0), if curti then ROSA else Color3.fromRGB(55, 58, 78), 78, acoes, acoes.Size.Y.Offset)
	bCurtir.TextXAlignment = Enum.TextXAlignment.Right
	icone("_coracao", 20, bCurtir, { Position = UDim2.new(0, 8, 0.5, -10), ImageColor3 = if curti then Color3.new(1, 1, 1) else ROSA })
	bCurtir.Activated:Connect(function()
		task.spawn(function()
			local ok, agora, total = remoto:InvokeServer("curtir", post.id)
			if ok then
				curtidos[post.id] = if agora then true else nil
				post.curtidas = total
				redesenhar()
			end
		end)
	end)
	local eu = estado.eu and estado.eu.userId
	if post.autor == eu then
		local bApagar = botao("Apagar", Color3.fromRGB(150, 45, 50), 78, acoes, acoes.Size.Y.Offset)
		local confirmar = false
		bApagar.Activated:Connect(function()
			if not confirmar then
				confirmar = true
				bApagar.Text = "Certeza?"
				return
			end
			task.spawn(function()
				if remoto:InvokeServer("apagar", post.id) then
					for _, lista in estado.feeds do
						for i, p in lista do
							if p.id == post.id then
								table.remove(lista, i)
								break
							end
						end
					end
					estado.eu = nil
					carregarEu()
				end
			end)
		end)
	elseif estado.eu and not table.find(estado.eu.listaSeguindo or {}, post.autor) then
		local bSeguir = botao("Seguir", Color3.fromRGB(60, 120, 230), 78, acoes, acoes.Size.Y.Offset)
		bSeguir.Activated:Connect(function()
			task.spawn(function()
				local ok, msg = remoto:InvokeServer("seguir", post.autor)
				if ok then
					table.insert(estado.eu.listaSeguindo, post.autor)
					estado.eu.seguindo += 1
					avisar(("Você agora segue @%s"):format(post.usuario or "?"), Color3.fromRGB(110, 170, 255))
				else
					avisar(msg or "Não deu para seguir.")
				end
				redesenhar()
			end)
		end)
	end
	return c
end

local function cabecalhoPerfil(p, pai: Instance)
	local c = UI.painel({
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = FUNDO, LayoutOrder = proximo(), Parent = pai,
	})
	UI.novo("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = c,
	})
	-- (o painel cresce sozinho: um Frame vazio embaixo marca a altura)
	UI.novo("Frame", { Size = UDim2.new(1, 0, 0, if p.eu then 84 else 128), BackgroundTransparency = 1, Parent = c })
	local topo = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Parent = c })
	rosto(p.userId, 58, topo)
	UI.texto({
		Size = UDim2.new(1, -68, 0, 22), Position = UDim2.fromOffset(68, 2), Text = p.nome or "?", TextScaled = false, TextSize = 17,
		Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = topo,
	})
	UI.texto({
		Size = UDim2.new(1, -68, 0, 15), Position = UDim2.fromOffset(68, 24), Text = "@" .. (p.usuario or "?"), TextScaled = false,
		TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = CINZA, TextXAlignment = Enum.TextXAlignment.Left, Parent = topo,
	})
	local nPosts = #(p.posts or {})
	UI.texto({
		Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 64),
		Text = ("<b>%d</b> %s   ·   <b>%d</b> %s   ·   <b>%d</b> seguindo"):format(nPosts, if nPosts == 1 then "post" else "posts",
			p.seguidores or 0, if p.seguidores == 1 then "seguidor" else "seguidores", p.seguindo or 0),
		RichText = true, TextScaled = false, TextSize = 13, Parent = c,
	})
	if not p.eu then
		local sigo = p.sigo or (estado.eu and table.find(estado.eu.listaSeguindo or {}, p.userId) ~= nil)
		local b = botao(if sigo then "Seguindo ✓ (deixar)" else "Seguir", if sigo then Color3.fromRGB(70, 74, 96) else Color3.fromRGB(60, 120, 230), nil, c, 36)
		b.Position = UDim2.fromOffset(0, 68)
		local espaco = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 86), Parent = c })
		b.Parent = espaco
		b.Position = UDim2.fromOffset(0, 4)
		b.Activated:Connect(function()
			task.spawn(function()
				local ok, msg = remoto:InvokeServer(if sigo then "deixar" else "seguir", p.userId)
				if ok then
					local r2ok, r2 = remoto:InvokeServer("perfil", p.userId)
					if r2ok then
						estado.perfil = r2
					end
					estado.eu = nil
					carregarEu()
				else
					avisar(msg or "Não deu.")
				end
				redesenhar()
			end)
		end)
	end
end

local function texto(t: string, pai: Instance, cor: Color3?)
	UI.texto({
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = t, TextScaled = false, TextSize = 14,
		TextWrapped = true, Font = Enum.Font.GothamMedium, TextColor3 = cor or CINZA, LayoutOrder = proximo(), Parent = pai,
	})
end

function Flagra.desenharApp(lista: Instance)
	ordem = 0
	if not estado.eu then
		carregarEu()
	end
	local toque = UI.toque()
	local alto = if toque then 40 else 34

	-- abas
	local abas = UI.novo("Frame", { Size = UDim2.new(1, -6, 0, alto), BackgroundTransparency = 1, LayoutOrder = proximo(), Parent = lista })
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = abas })
	for _, a in { { "seguindo", "Seguindo" }, { "explorar", "Explorar" }, { "perfil", "Perfil" } } do
		local ativa = estado.aba == a[1] and not estado.perfil
		local b = botao(a[2], if ativa then ROSA else Color3.fromRGB(50, 52, 70), nil, abas, alto)
		b.Size = UDim2.new(1 / 3, -3, 1, 0)
		b.Activated:Connect(function()
			estado.aba = a[1]
			estado.perfil = nil
			if a[1] ~= "perfil" then
				carregarFeed(a[1]) -- sempre atualiza ao tocar na aba
			end
			redesenhar()
		end)
	end

	-- tirar foto
	local foto = botao("       TIRAR FOTO", ROSA, nil, lista, if toque then 48 else 42)
	foto.LayoutOrder = proximo()
	foto.Size = UDim2.new(1, -6, 0, if toque then 48 else 42)
	icone("_camera", 26, foto, { Position = UDim2.new(0.5, -86, 0.5, -13) })
	foto.Activated:Connect(function()
		Flagra.abrirCamera()
	end)

	if estado.eu and estado.eu.modoTeste then
		texto("⚠ Modo de teste: sem DataStore os posts ficam só neste servidor.", lista, Color3.fromRGB(255, 200, 90))
	end

	-- perfil de outro jogador aberto
	if estado.perfil then
		local voltar = botao("‹ Voltar", Color3.fromRGB(55, 58, 78), 90, lista, alto)
		voltar.LayoutOrder = proximo()
		voltar.Activated:Connect(function()
			estado.perfil = nil
			redesenhar()
		end)
		cabecalhoPerfil(estado.perfil, lista)
		if #(estado.perfil.posts or {}) == 0 then
			texto("Ainda não postou nada.", lista)
		end
		for _, post in estado.perfil.posts or {} do
			cartaoPost(post, lista)
		end
		return
	end

	if estado.aba == "perfil" then
		if not estado.eu then
			texto("Carregando seu perfil...", lista)
			return
		end
		cabecalhoPerfil(estado.eu, lista)
		-- buscar alguém pelo nome de usuário
		local linha = UI.novo("Frame", { Size = UDim2.new(1, -6, 0, alto), BackgroundTransparency = 1, LayoutOrder = proximo(), Parent = lista })
		local caixa = UI.novo("TextBox", {
			Size = UDim2.new(1, -90, 1, 0), BackgroundColor3 = Color3.fromRGB(40, 42, 58), Text = estado.busca,
			PlaceholderText = "Buscar @usuário", PlaceholderColor3 = Color3.fromRGB(140, 145, 165), TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamMedium, TextSize = 14, ClearTextOnFocus = false, Parent = linha,
		})
		UI.cantos(caixa, 8)
		local bBuscar = botao("Buscar", Color3.fromRGB(60, 120, 230), 84, linha, alto)
		bBuscar.Position = UDim2.new(1, -84, 0, 0)
		local function buscar()
			estado.busca = caixa.Text
			task.spawn(function()
				local ok, r = remoto:InvokeServer("buscar", (string.gsub(caixa.Text, "^@", "")))
				if ok then
					estado.perfil = r
				else
					avisar(r or "Ninguém com esse nome.")
				end
				redesenhar()
			end)
		end
		bBuscar.Activated:Connect(buscar)
		caixa.FocusLost:Connect(function(enter)
			if enter then
				buscar()
			end
		end)
		if #(estado.eu.posts or {}) == 0 then
			texto("Você ainda não postou. Toque em TIRAR FOTO!", lista)
		end
		for _, post in estado.eu.posts or {} do
			cartaoPost(post, lista)
		end
		return
	end

	local feed = estado.feeds[estado.aba]
	if not feed then
		carregarFeed(estado.aba)
		texto("Carregando...", lista)
		return
	end
	if #feed == 0 then
		texto(if estado.aba == "seguindo"
			then "Nada por aqui. Siga pessoas no Explorar (ou busque um @usuário no Perfil)."
			else "Ninguém postou ainda. Seja o primeiro: TIRAR FOTO!", lista)
	end
	-- a 1ª foto do feed já aparece montada
	if not estado.ativa and feed[1] and (feed[1].foto or 0) == 0 then
		estado.ativa = feed[1].id
	end
	for _, post in feed do
		cartaoPost(post, lista)
	end
end

-- MODO CÂMERA -----------------------------------------------------------------------------------------
local camGui: ScreenGui? = nil

local function gravarCena()
	local cam = workspace.CurrentCamera
	local olho, frente = cam.CFrame.Position, cam.CFrame.LookVector
	local cena = {
		cam = { olho.X, olho.Y, olho.Z, frente.X, frente.Y, frente.Z },
		fov = cam.FieldOfView, hora = Lighting.ClockTime, gente = {},
	}
	local tela = cam.ViewportSize
	local candidatos = {}
	for _, p in Players:GetPlayers() do
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local euPrimeira = p == player and Camera.emPrimeiraPessoa()
		if raiz and hum and hum.Health > 0 and not euPrimeira then
			local ponto, naFrente = cam:WorldToViewportPoint(raiz.Position)
			local dist = (raiz.Position - olho).Magnitude
			if naFrente and dist < F.distanciaPessoas and ponto.X > -60 and ponto.X < tela.X + 60 and ponto.Y > -60 and ponto.Y < tela.Y + 60 then
				local olhar = raiz.CFrame.LookVector
				table.insert(candidatos, {
					dist = dist,
					g = { u = p.UserId, x = raiz.Position.X, y = raiz.Position.Y, z = raiz.Position.Z,
						r = math.deg(math.atan2(-olhar.X, -olhar.Z)), agachado = p:GetAttribute("Agachado") == true },
				})
			end
		end
	end
	table.sort(candidatos, function(a, b)
		return a.dist < b.dist
	end)
	for i = 1, math.min(#candidatos, F.pessoasNaFoto) do
		table.insert(cena.gente, candidatos[i].g)
	end
	return cena
end

local function esconderTudo(esconder: boolean, guardado)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if esconder then
		guardado = { telas = {}, core = {} }
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(guardado.telas, g)
			end
		end
		for _, tipo in Enum.CoreGuiType:GetEnumItems() do
			if tipo ~= Enum.CoreGuiType.All and StarterGui:GetCoreGuiEnabled(tipo) then
				guardado.core[tipo] = true
			end
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
		return guardado
	end
	for _, g in guardado.telas do
		if g.Parent then
			g.Enabled = true
		end
	end
	for tipo in guardado.core do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, tipo, true)
	end
	return nil
end

-- sobe o print para a Roblox (só com o jogo publicado) e põe no post quando ficar pronto
local function subirFoto(postId: string, captura)
	if not F.fotoReal or not captura or game.GameId == 0 then
		return
	end
	task.spawn(function()
		local ok, erro = pcall(function()
			local salvou, fim = false, false
			CaptureService:PromptSaveCapturesToGallery({ captura }, function(resultados)
				for _, r in resultados do
					if r then
						salvou = true
					end
				end
				fim = true
			end)
			local t = os.clock()
			while not fim and os.clock() - t < 120 do
				task.wait(0.5)
			end
			if not salvou then
				return
			end
			if not CaptureService:PromptCaptureGalleryPermissionAsync(Enum.CaptureGalleryPermission.ReadAndUpload) then
				return
			end
			local res, token = CaptureService:StartUploadCaptureAsync(captura)
			if res ~= Enum.UploadCaptureResult.Success and res ~= Enum.UploadCaptureResult.UploadPending then
				return
			end
			avisar("📸 Enviando sua foto para o Flagra...", ROSA)
			t = os.clock()
			while os.clock() - t < F.esperaUpload do
				task.wait(3)
				local estadoUp, asset = CaptureService:CheckUploadCaptureStatusAsync(token)
				if estadoUp == Enum.UploadCaptureResult.Success and asset and asset > 0 then
					remoto:InvokeServer("foto", { id = postId, asset = asset })
					avisar("📸 Sua foto do Flagra ficou pronta!", ROSA)
					return
				elseif estadoUp ~= Enum.UploadCaptureResult.UploadPending then
					return
				end
			end
		end)
		if not ok then
			warn("[Flagra] print não subiu:", erro)
		end
	end)
end

local function telaPrevia(cena, previaId: string?, captura)
	local g = Instance.new("ScreenGui")
	g.Name = "FlagraPrevia"
	g.DisplayOrder = 60
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.Parent = player:WaitForChild("PlayerGui")
	UI.janelaAberta("FlagraPrevia", true)
	local fundo = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Parent = g })
	local tela = workspace.CurrentCamera.ViewportSize
	local largura = math.min(tela.X * 0.86, 640)
	local caixa = UI.painel({
		Size = UDim2.fromOffset(largura, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = FUNDO, Parent = fundo,
	})
	UI.novo("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = caixa,
	})
	UI.novo("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = caixa })
	-- a foto (o print, ou a cena se o print não deu)
	local altura = math.min((largura - 20) * 9 / 16, tela.Y * 0.5)
	local quadro = UI.novo("Frame", {
		Size = UDim2.new(1, 0, 0, altura), BackgroundColor3 = Color3.new(0, 0, 0), ClipsDescendants = true, LayoutOrder = 1, Parent = caixa,
	})
	UI.cantos(quadro, 10)
	if previaId then
		UI.novo("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = previaId, ScaleType = Enum.ScaleType.Crop, Parent = quadro })
	else
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.fromScale(1, 1)
		vp.Parent = quadro
		task.spawn(FotoCena.montar, vp, cena)
	end
	local pode = not estado.eu or estado.eu.podeLegenda ~= false
	local legenda = UI.novo("TextBox", {
		Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(40, 42, 58), TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = if pode then ("Escreva uma legenda (até %d letras)"):format(F.legendaMax) else "Sua conta não pode escrever texto: só a foto",
		PlaceholderColor3 = Color3.fromRGB(140, 145, 165), Text = "", TextEditable = pode, ClearTextOnFocus = false,
		Font = Enum.Font.GothamMedium, TextSize = 15, TextWrapped = true, LayoutOrder = 2, Parent = caixa,
	})
	UI.cantos(legenda, 8)
	legenda:GetPropertyChangedSignal("Text"):Connect(function()
		if #legenda.Text > F.legendaMax then
			legenda.Text = string.sub(legenda.Text, 1, F.legendaMax)
		end
	end)
	local fileira = UI.novo("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 3, Parent = caixa })
	UI.novo("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), Parent = fileira,
	})
	local bDescartar = botao("Descartar", Color3.fromRGB(90, 50, 55), 120, fileira, 44)
	local bOutra = botao("Tirar outra", Color3.fromRGB(55, 58, 78), 120, fileira, 44)
	local bPostar = botao("POSTAR", ROSA, 130, fileira, 44)
	local function fechar()
		UI.janelaAberta("FlagraPrevia", false)
		g:Destroy()
	end
	bDescartar.Activated:Connect(fechar)
	bOutra.Activated:Connect(function()
		fechar()
		Flagra.abrirCamera()
	end)
	local enviando = false
	bPostar.Activated:Connect(function()
		if enviando then
			return
		end
		enviando = true
		bPostar.Text = "..."
		local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local bairro = raiz and TerritoriosCliente.bairroEm(raiz.Position.X, raiz.Position.Z)
		local ok, r = remoto:InvokeServer("postar", { legenda = legenda.Text, cena = cena, lugar = bairro and bairro.nome or "" })
		if ok then
			fechar()
			avisar("📸 Postado no Flagra!", ROSA)
			estado.feeds = {}
			estado.eu = nil
			estado.aba = "perfil"
			estado.perfil = nil
			estado.ativa = r.id
			ligacoes.abrirCelular() -- mostra o post no seu perfil
			subirFoto(r.id, captura)
		else
			enviando = false
			bPostar.Text = "POSTAR"
			avisar(r or "Não deu para postar.", Color3.fromRGB(255, 110, 100))
		end
	end)
end

function Flagra.abrirCamera()
	if camGui or not player.Character then
		return
	end
	ligacoes.fecharCelular()
	local g = Instance.new("ScreenGui")
	g.Name = "FlagraCamera"
	g.DisplayOrder = 55
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.Parent = player:WaitForChild("PlayerGui")
	camGui = g
	-- "Fotografando": clique tira a foto (não atira/soca), os botões de toque somem; a arma volta para a barra
	player:SetAttribute("Fotografando", true)
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:UnequipTools()
	end
	local toque = UI.toque()
	g.Enabled = false
	local guardado = esconderTudo(true) -- tela limpa para enquadrar (só a câmera aparece)
	g.Enabled = true
	-- no toque, com os controles do Roblox escondidos, arrastar o dedo em qualquer lugar da tela gira a câmera
	local ligacoesToque = {}
	if toque then
		local area = UI.novo("TextButton", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 0, Parent = g,
		})
		local dedo: InputObject? = nil
		area.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				dedo = input
			end
		end)
		table.insert(ligacoesToque, UserInputService.TouchMoved:Connect(function(input)
			if input == dedo then
				Camera.girarToque(Vector2.new(input.Delta.X, input.Delta.Y), Config.Toque.sensibilidade)
			end
		end))
		table.insert(ligacoesToque, UserInputService.TouchEnded:Connect(function(input)
			if input == dedo then
				dedo = nil
			end
		end))
	end
	-- cantoneiras de câmera nos 4 cantos (um "L" em cada)
	for _, canto in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local f = UI.novo("Frame", {
			Size = UDim2.fromOffset(44, 44), Position = UDim2.new(canto[1], if canto[1] == 0 then 24 else -24, canto[2], if canto[2] == 0 then 24 else -120),
			AnchorPoint = Vector2.new(canto[1], canto[2]), BackgroundTransparency = 1, Parent = g,
		})
		for _, tam in { UDim2.new(1, 0, 0, 4), UDim2.new(0, 4, 1, 0) } do
			UI.novo("Frame", {
				Size = tam, Position = UDim2.fromScale(canto[1], canto[2]), AnchorPoint = Vector2.new(canto[1], canto[2]),
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = f,
			})
		end
	end
	UI.texto({
		Size = UDim2.new(0, 520, 0, 28), Position = UDim2.new(0.5, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 0),
		Text = if toque then "📸 Arraste para enquadrar e toque no botão" else "📸 Clique ou ENTER tira a foto · V troca 1ª/3ª · Q sai",
		TextScaled = false, TextSize = 17, TextStrokeTransparency = 0.3, Parent = g,
	})
	local disparo = UI.novo("TextButton", {
		Size = UDim2.fromOffset(78, 78), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true, Parent = g,
	})
	UI.novo("UICorner", { CornerRadius = UDim.new(1, 0), Parent = disparo })
	UI.novo("UIStroke", { Color = ROSA, Thickness = 5, Parent = disparo })
	local trocar = botao("🔄 1ª/3ª", Color3.fromRGB(40, 42, 58), 110, g, 48)
	trocar.AnchorPoint = Vector2.new(0.5, 1)
	trocar.Position = UDim2.new(0.5, -130, 1, -38)
	local sair = botao("X", Color3.fromRGB(170, 45, 50), 56, g, 48)
	sair.AnchorPoint = Vector2.new(0.5, 1)
	sair.Position = UDim2.new(0.5, 110, 1, -38)
	local function fechar()
		if camGui == g then
			camGui = nil
		end
		player:SetAttribute("Fotografando", nil)
		for _, l in ligacoesToque do
			l:Disconnect()
		end
		if guardado then
			esconderTudo(false, guardado)
			guardado = nil
		end
		ContextActionService:UnbindAction("FlagraDisparo")
		ContextActionService:UnbindAction("FlagraSair")
		g:Destroy()
	end
	trocar.Activated:Connect(function()
		Camera.alternar()
	end)
	sair.Activated:Connect(function()
		fechar()
		ligacoes.abrirCelular()
	end)
	local tirando = false
	local function disparar()
		if tirando or camGui ~= g then
			return
		end
		tirando = true
		local cena = gravarCena()
		g.Enabled = false
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		local previaId, captura = nil, nil
		local feitos = 0
		pcall(function()
			CaptureService:CaptureScreenshot(function(id)
				previaId = id
				feitos += 1
			end)
		end)
		pcall(function()
			CaptureService:TakeScreenshotCaptureAsync(function(res, cap)
				if res == Enum.ScreenshotCaptureResult.Success then
					captura = cap
				end
				feitos += 1
			end, { UICaptureMode = Enum.UICaptureMode.None })
		end)
		local t = os.clock()
		while feitos < 2 and os.clock() - t < 3 do
			RunService.RenderStepped:Wait()
		end
		fechar()
		-- flash branco
		local flash = Instance.new("ScreenGui")
		flash.IgnoreGuiInset = true
		flash.DisplayOrder = 70
		flash.Parent = player.PlayerGui
		local branco = UI.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = flash })
		game:GetService("TweenService"):Create(branco, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		game:GetService("Debris"):AddItem(flash, 0.4)
		telaPrevia(cena, previaId, captura)
	end
	disparo.Activated:Connect(disparar)
	-- PC: na 1ª pessoa o mouse fica preso no meio, então o clique (ou ENTER) em qualquer lugar tira a foto; Q sai
	ContextActionService:BindActionAtPriority("FlagraDisparo", function(_, st)
		if st == Enum.UserInputState.Begin then
			task.spawn(disparar)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.UserInputType.MouseButton1, Enum.KeyCode.Return)
	ContextActionService:BindActionAtPriority("FlagraSair", function(_, st)
		if st == Enum.UserInputState.Begin then
			fechar()
			ligacoes.abrirCelular()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Q)
	-- morreu no meio: fecha
	if hum then
		hum.Died:Once(function()
			if camGui == g then
				fechar()
			end
		end)
	end
end

function Flagra.iniciar()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes.FlagraAviso.OnClientEvent:Connect(function(texto)
		avisar(texto, ROSA)
	end)
end

return Flagra
