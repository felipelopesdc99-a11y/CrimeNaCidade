--[[
	ITENS NO MUNDO
	- Morreu: tudo que carregava (dinheiro sujo, armas, munição, itens) cai no chão numa MOCHILA 3D (montada por
	  peças, montarMochila). Qualquer um pode pegar com E. Some depois de Config.Saque.duracao segundos.
	- Saque que cai perto (Config.Saque.raioJuntar) de uma mochila que já está no chão ENTRA nela (Felipe,
	  04/12/2026: "para não ficar acumulando"); o tempo para sumir volta a contar.
	- Inventário (tecla TAB): "Usar" (comida, energético) e "Largar" (cai no chão do seu lado).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Niveis = require(ReplicatedStorage.Niveis)

local Itens = {}
local conteudos = {} -- [modelo da mochila] = { sujo, itens, armas, raridades = { [id] = "raro" } }

-- " [Raro]" depois do nome (comum não mostra)
local function etiquetaRaridade(r: string?): string
	local info = r and r ~= "comum" and Config.Raridades[r]
	return if info then " [" .. info.nome .. "]" else ""
end

local function vazio(c): boolean
	return c.sujo <= 0 and next(c.itens) == nil and #c.armas == 0
end

local function descrever(c): string
	local partes = {}
	if c.sujo > 0 then
		table.insert(partes, ("$%d sujo"):format(c.sujo))
	end
	for id, n in c.itens do
		table.insert(partes, ("%s %s x%d"):format(Config.Itens[id].emoji, Config.Itens[id].nome, n))
	end
	for _, nome in c.armas do
		local info = Config.Armas[nome]
		table.insert(partes, "🔫 " .. (info and info.nome or nome) .. etiquetaRaridade(c.raridades and c.raridades[nome]))
	end
	return table.concat(partes, ", ")
end

-- texto do botão E: o conteúdo, cortado se for comprido demais
local function resumo(c): string
	local t = descrever(c)
	return if utf8.len(t) and utf8.len(t) > 70 then t:sub(1, utf8.offset(t, 68) - 1) .. "…" else t
end

-- ordem das raridades (para ficar com a melhor quando duas mochilas se juntam)
local function nivelRaridade(r: string?): number
	local info = r and Config.Raridades[r]
	return if info then (info.ordem or 0) else 0
end

-- junta o conteúdo `c` dentro de `destino` (mesma arma duas vezes: fica a de raridade melhor)
local function juntar(destino, c)
	destino.sujo += c.sujo
	destino.raridades = destino.raridades or {}
	destino.uso = destino.uso or {}
	local rars = c.raridades or {}
	local usos = c.uso or {} -- desgaste de cada arma (durabilidade) vai junto com ela
	for id, n in c.itens do
		destino.itens[id] = (destino.itens[id] or 0) + n
		if rars[id] and nivelRaridade(rars[id]) > nivelRaridade(destino.raridades[id]) then
			destino.raridades[id] = rars[id]
		end
	end
	for _, nome in c.armas do
		if table.find(destino.armas, nome) then
			if nivelRaridade(rars[nome]) > nivelRaridade(destino.raridades[nome]) then
				destino.raridades[nome] = rars[nome]
				destino.uso[nome] = usos[nome]
			end
		else
			table.insert(destino.armas, nome)
			destino.raridades[nome] = rars[nome]
			destino.uso[nome] = usos[nome]
		end
	end
end

-- luz fraquinha para achar a mochila de noite
local function luzMochila(corpo: BasePart)
	local luz = Instance.new("PointLight")
	luz.Color = Config.Saque.corLuz
	luz.Brightness = 0.6
	luz.Range = 7
	luz.Parent = corpo
end

-- MOCHILA 3D em pé no chão (cf = ponto no chão). Usa o molde ServerStorage > MochilaSaque (bolsa preta com grana,
-- Model; o antigo BasePart = mochila de trilha da
-- Creator Store, ver CREDITOS.md); sem ele, monta uma por peças (corpo, bolso, tampa, alças, fivelas).
local function montarMochila(cf: CFrame): (Model, BasePart)
	local M = Config.Saque
	local modelo = Instance.new("Model")
	modelo.Name = "Saque"
	local molde = ServerStorage:FindFirstChild("MochilaSaque")
	-- molde Model (desde 08/12/2026: bolsa preta com maços de dinheiro em cima): pivô no meio de baixo, já em pé
	if molde and molde:IsA("Model") then
		local m = molde:Clone()
		local corpo = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			elseif p:IsA("LuaSourceContainer") then
				p:Destroy()
			end
		end
		m:PivotTo(cf)
		-- apoia no chão pela caixa (o pivô do molde segue o PrimaryPart, não a base)
		local caixa, tam = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + Vector3.new(0, cf.Position.Y - (caixa.Position.Y - tam.Y / 2), 0))
		corpo.Name = "Corpo"
		for _, p in m:GetChildren() do p.Parent = modelo end
		m:Destroy()
		modelo.PrimaryPart = corpo
		modelo.WorldPivot = cf
		luzMochila(corpo)
		return modelo, corpo
	end
	if molde and molde:IsA("BasePart") then
		local corpo = molde:Clone()
		corpo.Name = "Corpo"
		corpo.Anchored, corpo.CanCollide, corpo.CanTouch, corpo.CanQuery = true, false, false, false
		-- o molde guarda no próprio CFrame o giro que deixa a mochila EM PÉ (a malha vem deitada)
		local giro = molde.CFrame.Rotation
		local s = corpo.Size
		local meia = (math.abs(giro.RightVector.Y) * s.X + math.abs(giro.UpVector.Y) * s.Y + math.abs(giro.LookVector.Y) * s.Z) / 2
		corpo.CFrame = cf * CFrame.new(0, meia, 0) * giro
		corpo.Parent = modelo
		modelo.PrimaryPart = corpo
		luzMochila(corpo)
		return modelo, corpo
	end
	local function peca(nome, tam, rel, cor, material, forma)
		local p = Instance.new("Part")
		p.Name = nome
		p.Shape = forma or Enum.PartType.Block
		p.Size = tam
		p.CFrame = cf * rel
		p.Color = cor
		p.Material = material or Enum.Material.Fabric
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false -- bala e câmera passam
		p.CastShadow = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = modelo
		return p
	end
	local cor, escura, clara = M.cor, M.corEscura, M.corDetalhe
	local metal = Color3.fromRGB(190, 190, 195)
	-- centro do modelo no chão: o corpo vai de y 0 a 2,3
	local corpo = peca("Corpo", Vector3.new(2, 2, 1.1), CFrame.new(0, 1, 0), cor)
	peca("Topo", Vector3.new(2, 1.1, 1.1), CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, 0), cor, nil, Enum.PartType.Cylinder)
	peca("Fundo", Vector3.new(2.1, 0.25, 1.2), CFrame.new(0, 0.12, 0), escura)
	peca("Bolso", Vector3.new(1.5, 0.95, 0.4), CFrame.new(0, 0.7, -0.7), escura)
	peca("Ziper", Vector3.new(1.35, 0.06, 0.06), CFrame.new(0, 1.12, -0.91), clara, Enum.Material.Metal)
	peca("Puxador", Vector3.new(0.08, 0.22, 0.06), CFrame.new(0.5, 1.02, -0.93), metal, Enum.Material.Metal)
	-- tampa caindo na frente, com duas fivelas
	peca("Tampa", Vector3.new(1.9, 0.12, 0.9), CFrame.new(0, 2.5, -0.2) * CFrame.Angles(math.rad(-25), 0, 0), escura)
	peca("TampaFrente", Vector3.new(1.9, 0.7, 0.12), CFrame.new(0, 2.05, -0.6), escura)
	for _, x in { -0.55, 0.55 } do
		peca("Tira", Vector3.new(0.22, 1.1, 0.05), CFrame.new(x, 1.55, -0.68), clara)
		peca("Fivela", Vector3.new(0.3, 0.2, 0.08), CFrame.new(x, 1.3, -0.71), metal, Enum.Material.Metal)
		-- alças nas costas
		peca("Alca", Vector3.new(0.3, 2, 0.15), CFrame.new(x, 1.25, 0.62), escura)
	end
	peca("AlcaMao", Vector3.new(0.7, 0.14, 0.2), CFrame.new(0, 2.62, 0.15), escura)
	-- laterais (bolsos de garrafa)
	for _, x in { -1.08, 1.08 } do
		peca("BolsoLado", Vector3.new(0.2, 0.9, 0.8), CFrame.new(x, 0.6, 0), escura)
	end
	modelo.PrimaryPart = corpo
	luzMochila(corpo)
	return modelo, corpo
end

-- mochila mais perto de `pos` dentro do raio de juntar (ou nil)
local function mochilaPerto(pos: Vector3): Model?
	local melhor, dist = nil, Config.Saque.raioJuntar
	for modelo in conteudos do
		if modelo.Parent then
			local d = (modelo:GetPivot().Position - pos) * Vector3.new(1, 0.5, 1)
			if d.Magnitude <= dist then
				melhor, dist = modelo, d.Magnitude
			end
		end
	end
	return melhor
end

-- PEGAR DA MOCHILA (o tudo e um por um usam as mesmas regras) ----------------------------------------
-- dinheiro sujo: até encher a bolsa. Devolve o texto do que pegou ou nil
local function pegarSujo(player: Player, cont, quanto: number?): string?
	local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
	local dinheiro = math.min(espaco, cont.sujo, quanto or math.huge)
	if dinheiro <= 0 then
		return nil
	end
	Estado.setBolsa(player, Estado.getBolsa(player) + dinheiro)
	cont.sujo -= dinheiro
	return ("$%d"):format(dinheiro)
end

-- item de pilha (munição, comida, roubados...): pega a pilha inteira
local function pegarItem(player: Player, cont, id: string): string?
	local n = cont.itens[id]
	if not n or n <= 0 or not Config.Itens[id] then
		return nil
	end
	local rar = cont.raridades and cont.raridades[id]
	Inventario.adicionar(player, id, n, rar)
	cont.itens[id] = nil
	return ("%s x%d%s"):format(Config.Itens[id].nome, n, etiquetaRaridade(rar))
end

-- arma: só se ainda não tem; repetida só se for de raridade MELHOR (fica com a melhor)
local function pegarArma(player: Player, cont, nome: string): string?
	local i = table.find(cont.armas, nome)
	if not i then
		return nil
	end
	local rar = cont.raridades and cont.raridades[nome]
	local nomeArma = (Config.Armas[nome] and Config.Armas[nome].nome or nome) .. etiquetaRaridade(rar)
	if Inventario.temArma(player, nome) then
		local _, melhorou = Inventario.definirRaridade(player, nome, rar)
		if not melhorou then
			return nil
		end
		Inventario.definirUso(player, nome, cont.uso and cont.uso[nome]) -- trocou pela do chão: o desgaste é o dela
		Armas.recriarArma(player, nome) -- a ferramenta na mão passa a ter a raridade nova
	elseif Inventario.adicionarArma(player, nome, rar, cont.uso and cont.uso[nome]) then
		Armas.darArma(player, nome)
	else
		return nil
	end
	table.remove(cont.armas, i)
	return nomeArma
end

-- depois de pegar: some se esvaziou, senão atualiza o texto do E
local function depoisDePegar(mochila: Model, cont)
	if vazio(cont) then
		conteudos[mochila] = nil
		mochila:Destroy()
	else
		local prompt = mochila:FindFirstChild("Pegar", true)
		if prompt then
			prompt.ObjectText = "Ainda tem: " .. resumo(cont)
		end
	end
end

-- a pessoa pode mexer nessa mochila? (viva, ladrão, perto)
local function podeMexer(player: Player, mochila: any)
	if typeof(mochila) ~= "Instance" or not conteudos[mochila] or Estado.time(player) ~= "Ladroes" then
		return nil
	end
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 then
		return nil
	end
	if (raiz.Position - mochila:GetPivot().Position).Magnitude > Config.Saque.distanciaMexer then
		return nil
	end
	return conteudos[mochila]
end

local function pegarTudo(player: Player, mochila: Model)
	local cont = podeMexer(player, mochila)
	if not cont then
		return
	end
	local pegou = {}
	local function anotar(texto: string?)
		if texto then
			table.insert(pegou, texto)
		end
	end
	anotar(pegarSujo(player, cont))
	for id in table.clone(cont.itens) do
		anotar(pegarItem(player, cont, id))
	end
	for _, nome in table.clone(cont.armas) do
		anotar(pegarArma(player, cont, nome))
	end
	if #pegou > 0 then
		Remotes.notificar(player, "🎒 Pegou: " .. table.concat(pegou, ", "), Remotes.Cores.Amarelo)
	else
		Remotes.notificar(player, "Nada aqui cabe em você (bolsa cheia ou armas repetidas).", Remotes.Cores.Vermelho)
	end
	depoisDePegar(mochila, cont)
end

-- o que tem na mochila, para a janela do cliente (Cliente/SaqueChaoUI monta a grade com GradeItens)
local function listar(cont)
	return { sujo = cont.sujo, itens = table.clone(cont.itens), armas = table.clone(cont.armas), raridades = table.clone(cont.raridades or {}) }
end

function Itens.criarSaque(posicao: Vector3, c)
	if vazio(c) then
		return
	end
	c.raridades = c.raridades or {}
	c.uso = c.uso or {}
	-- já tem mochila perto? o saque novo entra nela (não fica empilhando mochila)
	local perto = mochilaPerto(posicao)
	if perto then
		local cont = conteudos[perto]
		juntar(cont, c)
		cont.expira = os.clock() + Config.Saque.duracao -- volta a contar
		local prompt = perto:FindFirstChild("Pegar", true)
		if prompt then
			prompt.ObjectText = resumo(cont)
		end
		return
	end

	-- procura o chão embaixo de onde a pessoa estava
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filtro = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filtro, p.Character)
		end
	end
	params.FilterDescendantsInstances = filtro
	local chao = workspace:Raycast(posicao + Vector3.new(0, 2, 0), Vector3.new(0, -50, 0), params)
	local y = if chao then chao.Position.Y else posicao.Y - 3

	local giro = CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	local mochila, corpo = montarMochila(CFrame.new(posicao.X, y, posicao.Z) * giro)
	mochila.Parent = workspace

	local marca = Instance.new("BillboardGui")
	marca.Name = "Marca"
	marca.Size = UDim2.fromOffset(34, 34)
	marca.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0) -- acima da mochila (o corpo pode estar girado)
	marca.AlwaysOnTop = true
	marca.MaxDistance = Config.Saque.distanciaMarca
	marca.Parent = corpo
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	texto.BackgroundTransparency = 0.25
	texto.Text = "💰"
	texto.TextScaled = true
	texto.Font = Enum.Font.GothamBlack
	texto.Parent = marca
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = texto
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(255, 210, 80)
	borda.Thickness = 2
	borda.Parent = texto

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Pegar"
	prompt.ActionText = "Pegar saque"
	prompt.ObjectText = resumo(c)
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 8
	prompt:SetAttribute("SemAutomatico", true) -- toque abre a janela, segurar pega tudo (Prompts.lua)
	prompt.RequiresLineOfSight = false
	prompt.Parent = corpo

	c.expira = os.clock() + Config.Saque.duracao
	conteudos[mochila] = c

	prompt.Triggered:Connect(function(player)
		pegarTudo(player, mochila) -- SEGURAR o E pega tudo; um toque abre a janela (Cliente/SaqueChaoUI)
	end)

	-- some depois de Config.Saque.duracao (cada saque que entra nela volta a contar)
	task.spawn(function()
		while conteudos[mochila] and os.clock() < conteudos[mochila].expira do
			task.wait(math.max(1, conteudos[mochila].expira - os.clock()))
		end
		conteudos[mochila] = nil
		if mochila.Parent then
			mochila:Destroy()
		end
	end)
end

-- INVENTÁRIO PROTEGIDO (produto de Robux, LojaRobux.lua): até o atributo InventarioProtegidoAte (os.time),
-- morrer não derruba armas, munição, itens, colete nem capacete. O dinheiro SUJO cai do mesmo jeito.
function Itens.protegido(player: Player): boolean
	return (player:GetAttribute("InventarioProtegidoAte") or 0) > os.time()
end

-- Chamado quando o jogador morre: tudo que carregava vira saque no chão
function Itens.aoMorrer(player: Player, posicao: Vector3?)
	local sujo = Estado.getBolsa(player)
	if Itens.protegido(player) then
		Estado.limpar(player)
		if posicao and sujo > 0 then
			Itens.criarSaque(posicao, { sujo = sujo, itens = {}, armas = {} })
		end
		Remotes.notificar(player, "🛡 Inventário protegido: você não perdeu armas nem itens" .. (if sujo > 0 then " (o dinheiro sujo caiu)." else "."), Remotes.Cores.Verde)
		return
	end
	local inv = Inventario.esvaziar(player)
	Estado.limpar(player)
	-- armas que não caem (exclusivas de Robux) voltam para o dono
	local caem = {}
	for _, nome in inv.armas do
		local info = Config.Armas[nome]
		if info and info.naoCai then
			Inventario.adicionarArma(player, nome, inv.raridades and inv.raridades[nome])
		else
			table.insert(caem, nome)
		end
	end
	if posicao then
		Itens.criarSaque(posicao, { sujo = sujo, itens = inv.itens, armas = caem, raridades = inv.raridades, uso = inv.uso })
	end
	if sujo > 0 or next(inv.itens) or #caem > 0 then
		Remotes.notificar(player, "Você morreu e deixou tudo que carregava no chão. Só o banco está seguro.", Remotes.Cores.Vermelho)
	end
end

local function posicaoDe(player: Player): Vector3?
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz.Position + raiz.CFrame.LookVector * 3) or nil
end

function Itens.iniciar()
	-- JANELA DA MOCHILA DO CHÃO (toque no E): "ver" | "pegar" (tipo, id) | "tudo" → (ok, lista ou mensagem)
	Remotes.SaqueChao.OnServerInvoke = function(player, acao, mochila, tipo, id)
		local cont = podeMexer(player, mochila)
		if not cont then
			return false, "Chegue mais perto da mochila."
		end
		if acao == "tudo" then
			pegarTudo(player, mochila)
			cont = conteudos[mochila]
			return true, if cont then listar(cont) else nil
		elseif acao == "pegar" then
			local pegou
			if tipo == "sujo" then
				pegou = pegarSujo(player, cont, tonumber(id)) -- id = valor da pilha tocada (sem número = o máximo)
				if not pegou then
					return false, "Sua bolsa de dinheiro sujo está cheia."
				end
			elseif tipo == "item" and typeof(id) == "string" then
				pegou = pegarItem(player, cont, id)
			elseif tipo == "arma" and typeof(id) == "string" then
				pegou = pegarArma(player, cont, id)
				if not pegou then
					return false, "Você já tem essa arma (igual ou melhor)."
				end
			end
			if pegou then
				Remotes.notificar(player, "🎒 Pegou: " .. pegou, Remotes.Cores.Amarelo)
			end
			depoisDePegar(mochila, cont)
			cont = conteudos[mochila]
			return true, if cont then listar(cont) else nil
		end
		return true, listar(cont)
	end
	Remotes.InventarioAcao.OnServerEvent:Connect(function(player, acao, tipo, id)
		if typeof(id) == "number" and tipo == "sujo" then
			id = tostring(id) -- largar só uma pilha de sujo: o valor pode vir como número
		end
		if typeof(acao) ~= "string" or typeof(tipo) ~= "string" or typeof(id) ~= "string" then
			return
		end
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or personagem:GetAttribute("Caido") then
			return -- caído (Config.Caido) não come, não pega nem larga nada
		end

		if acao == "usar" and tipo == "item" then
			local info = Config.Itens[id]
			if not info or info.tipo ~= "consumivel" or Inventario.tirar(player, id, 1) < 1 then
				return
			end
			if info.cura then
				-- bônus "comidaCura" do Cozinheiro (Config.Habilidades.marcos.Restaurante)
				local extra = Niveis.bonusProfissao("Restaurante", "comidaCura", Habilidades.nivel(player, "Restaurante"))
				local cura = math.floor(info.cura * (1 + extra) + 0.5)
				hum.Health = math.min(hum.MaxHealth, hum.Health + cura)
				Remotes.notificar(player, ("%s +%d de vida"):format(info.emoji, cura), Remotes.Cores.Verde)
			end
			if info.energia then
				Remotes.Energia:FireClient(player)
				Remotes.notificar(player, info.emoji .. " Energia cheia!", Remotes.Cores.Amarelo)
			end
		elseif acao == "pegar" and tipo == "arma" then
			-- botão Pegar do celular quando a arma está na mochila mas sem a ferramenta (ex.: AK Dourada da loja de Robux)
			if Config.Armas[id] and Inventario.temArma(player, id) then
				Armas.darArma(player, id)
				local t = player.Backpack:FindFirstChild(id)
				if t then
					hum:EquipTool(t)
				end
			end
		elseif acao == "largar" then
			local pos = posicaoDe(player)
			if not pos then
				return
			end
			if tipo == "item" and Config.Itens[id] then
				local rar = Inventario.raridade(player, id) -- antes de tirar (acabou = a raridade some)
				local n = Inventario.tirar(player, id, math.huge)
				if n > 0 then
					Itens.criarSaque(pos, { sujo = 0, itens = { [id] = n }, armas = {}, raridades = { [id] = rar } })
				end
			elseif tipo == "arma" and Config.Armas[id] and Config.Armas[id].naoCai then
				Remotes.notificar(player, "Essa arma é exclusiva: não dá para largar.", Remotes.Cores.Amarelo)
			elseif tipo == "arma" and Config.Armas[id] and Inventario.temArma(player, id) then
				local rar = Inventario.raridade(player, id)
				local uso = Inventario.uso(player, id)
				Inventario.removerArma(player, id)
				Armas.tirarFerramenta(player, id)
				Itens.criarSaque(pos, { sujo = 0, itens = {}, armas = { id }, raridades = { [id] = rar }, uso = { [id] = uso } })
			elseif tipo == "sujo" then
				-- id = quanto largar (pilha de $5 mil do celular); sem número = tudo
				local sujo = Estado.getBolsa(player)
				local valor = math.floor(math.clamp(tonumber(id) or sujo, 0, sujo))
				if valor > 0 then
					Estado.setBolsa(player, sujo - valor)
					Itens.criarSaque(pos, { sujo = valor, itens = {}, armas = {} })
				end
			end
		end
	end)
end

return Itens
