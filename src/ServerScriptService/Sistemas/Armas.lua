--[[
	ARMAS (servidor)
	- O cliente só "pede" o tiro. O SERVIDOR confere tudo (munição, cadência,
	  posição) e faz o raycast de verdade. Isso dificulta hack de tiro.
	- Modelo 3D de cada arma: Config.Armas[nome].modelo aponta para ServerStorage > Armas (Quaternius);
	  a Tool é montada sozinha. Para usar uma Tool feita à mão, coloque-a com o MESMO nome
	  (ex.: "Pistola") em ServerStorage > Modelos > Armas (tem prioridade). Ela precisa ter uma
	  peça "Handle" e, de preferência, um Attachment chamado "Cano" na ponta.
]]
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local GolpeBranco = require(ReplicatedStorage.GolpeBranco)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Estado = require(ServerScriptService.Servicos.Estado)
local ZonasSeguras = require(ServerScriptService.Sistemas.ZonasSeguras)
local Eventos = require(ServerScriptService.Servicos.Eventos)
local Caido = require(ServerScriptService.Sistemas.Caido) -- vida zerada por jogador = caído (Config.Caido)

local Armas = {}
local montarVariasPecas -- definida mais abaixo
local conferirAlegado -- definida mais abaixo
local ultimoTiro = setmetatable({}, { __mode = "k" })

-- Pontos da arma usados pela pose de duas mãos e pela mira (botão direito):
-- "Apoio" = onde a mão esquerda segura; "Mira" = massa de mira (fica no centro da tela ao mirar)
local function criarPontos(handle: BasePart, nome: string, altura: number, comprimento: number)
	local info = Config.Armas[nome]
	if not info then
		return
	end
	-- medidas da arma (os acessórios usam para se encaixar)
	handle:SetAttribute("Altura", altura)
	handle:SetAttribute("Comprimento", comprimento)
	if not handle:FindFirstChild("Apoio") then
		local apoio = Instance.new("Attachment")
		apoio.Name = "Apoio"
		-- embaixo do cano (a mão esquerda por dentro da arma ficava invisível)
		apoio.Position = Vector3.new(info.apoioLado or 0, -altura * 0.3, -comprimento * (info.apoio or 0.3))
		apoio.Parent = handle
	end
	if not handle:FindFirstChild("Mira") then
		local mira = Instance.new("Attachment")
		mira.Name = "Mira"
		mira.Position = Vector3.new(0, altura * 0.62, 0)
		mira.Parent = handle
	end
end

local function criarPlaceholder(nome: string, cor: string): Tool
	local tool = Instance.new("Tool")
	tool.Name = nome
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 0.8, 2)
	handle.BrickColor = BrickColor.new(cor)
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = Vector3.new(0, 0.2, -1)
	cano.Parent = handle
	criarPontos(handle, nome, 0.8, 2)
	return tool
end

-- Monta a Tool a partir do modelo 3D (ServerStorage > Armas > info.modelo): um Handle invisível na mão
-- e a malha soldada nele, virada com o cano para a frente (-Z) e o "Cano" (Attachment) na ponta.
-- Arma de VÁRIAS peças (modelo detalhado da Creator Store): a maior peça vira "Modelo" e as outras vão para a
-- pasta "PecasModelo" (a visão em 1ª pessoa copia as duas). Mesmo encaixe da arma de uma peça só.
function montarVariasPecas(nome: string, fonte: Model): Tool
	local info = Config.Armas[nome]
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local m = fonte:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Camera") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	-- atributo "Real" no molde: já vem com o cano para -Z e o pivô sem giro; o `comprimento` é medido para a frente
	-- (a Uzi tem o pente mais comprido que a arma)
	local real = fonte:GetAttribute("Real")
	local _, s0 = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * ((info.comprimento or 2) / (if real then s0.Z else math.max(s0.X, s0.Y, s0.Z))))
	local caixa, s = m:GetBoundingBox()
	local comprimento = if real then s.Z else math.max(s.X, s.Z)
	local altura = s.Y
	local giro = (if real then 0 elseif s.X >= s.Z then 90 else 0) + (info.giroModelo or 0)
	-- molde com pontos marcados (atributos Vector3 em medidas do molde, a partir do centro da caixa): "Pega" = onde a
	-- mão direita fecha (vai no Handle); "Cano", "Mira" e "Apoio" (mão esquerda) viram os Attachments do Handle
	local pega = real and fonte:GetAttribute("Pega")
	local k = (info.comprimento or 2) / s0.Z
	local function ponto(nomeAttr: string): Vector3?
		local v = fonte:GetAttribute(nomeAttr)
		return if typeof(v) == "Vector3" and pega then (v - pega) * k else nil
	end
	if pega then
		m:PivotTo(handle.CFrame * CFrame.new(-pega * k))
	else
		local alvo = handle.CFrame * CFrame.new(0, altura * 0.15, -comprimento * 0.22) * CFrame.Angles(0, math.rad(giro), 0)
		m:PivotTo(alvo * caixa:ToObjectSpace(m:GetPivot()))
	end

	local maior: BasePart? = nil
	local partes = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(partes, d)
			if not maior or d.Size.Magnitude > maior.Size.Magnitude then
				maior = d
			end
		end
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "PecasModelo"
	pasta.Parent = tool
	for _, p in partes do
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = handle
		solda.Part1 = p
		solda.Parent = p
		if p == maior then
			p.Name = "Modelo"
			p.Parent = tool
		else
			p.Parent = pasta
		end
	end
	m:Destroy()

	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = ponto("Cano") or Vector3.new(0, altura * 0.3, -comprimento * 0.22 - comprimento / 2)
	cano.Parent = handle
	for _, nomePonto in { "Mira", "Apoio" } do
		local v = ponto(nomePonto)
		if v then
			local a = Instance.new("Attachment")
			a.Name = nomePonto
			a.Position = if nomePonto == "Apoio" then v + Vector3.new(info.apoioLado or 0, 0, 0) else v
			a.Parent = handle
		end
	end
	criarPontos(handle, nome, altura, comprimento)
	return tool
end

local function montarDoModelo3D(nome: string): Tool?
	local info = Config.Armas[nome]
	local pasta = ServerStorage:FindFirstChild(if info and info.tipo == "branca" then "ArmasBrancas" else "Armas")
	local fonte = info and info.modelo and pasta and pasta:FindFirstChild(info.modelo)
	if not fonte then
		return nil
	end
	-- modelo de VÁRIAS peças (ex.: AK47_Real): monta à parte
	if fonte:IsA("Model") and info.tipo ~= "branca" then
		local n = 0
		for _, d in fonte:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		if n > 1 or fonte:GetAttribute("Real") then
			return montarVariasPecas(nome, fonte)
		end
	end
	local malha = if fonte:IsA("BasePart") then fonte else fonte:FindFirstChildWhichIsA("BasePart", true)
	if not malha then
		return nil
	end
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local m = malha:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	m.Name = "Modelo"
	m.Anchored = false
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.Massless = true
	local s = m.Size
	m.Size = s * ((info.comprimento or 2) / math.max(s.X, s.Y, s.Z))
	s = m.Size
	if info.tipo == "branca" then
		-- ARMA BRANCA: o lado comprido fica para CIMA da mão (+Y), com o cabo na mão (18% da ponta de baixo)
		local L = math.max(s.X, s.Y, s.Z)
		local giro = if s.Y >= s.X and s.Y >= s.Z then CFrame.identity
			elseif s.X >= s.Z then CFrame.Angles(0, 0, math.rad(90))
			else CFrame.Angles(math.rad(-90), 0, 0)
		if info.inverter then
			giro = CFrame.Angles(math.rad(180), 0, 0) * giro
		end
		if info.giroEixo then -- gira em volta do cabo (lâmina virada para o outro lado)
			giro = CFrame.Angles(0, math.rad(info.giroEixo), 0) * giro
		end
		m.CFrame = handle.CFrame * CFrame.new(0, L * 0.32, 0) * giro
		m.Parent = tool
		local soldaB = Instance.new("WeldConstraint")
		soldaB.Part0 = handle
		soldaB.Part1 = m
		soldaB.Parent = m
		return tool
	end
	-- leva o lado comprido do modelo para a frente da mão (-Z); giroModelo = 180 se o cano ficar para trás
	local comprimento = math.max(s.X, s.Z)
	local altura = s.Y
	local giro = (if s.X >= s.Z then 90 else 0) + (info.giroModelo or 0)
	local rel = CFrame.new(0, altura * 0.15, -comprimento * 0.22) * CFrame.Angles(0, math.rad(giro), 0)
	m.CFrame = handle.CFrame * rel
	m.Parent = tool
	local solda = Instance.new("WeldConstraint")
	solda.Part0 = handle
	solda.Part1 = m
	solda.Parent = m

	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = Vector3.new(0, altura * 0.3, -comprimento * 0.22 - comprimento / 2)
	cano.Parent = handle
	criarPontos(handle, nome, altura, comprimento)
	return tool
end

-- ESTILINGUE montado por código: cabo + forquilha + elástico (a forquilha aponta para cima)
local function montarEstilingue(nome: string): Tool
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local madeira = Color3.fromRGB(120, 78, 42)
	local function peca(nomePeca: string, tam: Vector3, rel: CFrame, cor: Color3, pai: Instance): Part
		local p = Instance.new("Part")
		p.Name = nomePeca
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Wood
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = handle.CFrame * rel
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = handle
		solda.Part1 = p
		solda.Parent = p
		p.Parent = pai
		return p
	end
	peca("Modelo", Vector3.new(0.16, 0.55, 0.16), CFrame.new(0, 0.05, 0), madeira, tool)
	local extras = Instance.new("Folder")
	extras.Name = "Acessorios" -- a visão em 1ª pessoa copia as peças desta pasta
	extras.Parent = tool
	for _, lado in { -1, 1 } do
		peca("Forquilha", Vector3.new(0.12, 0.42, 0.12), CFrame.new(lado * 0.13, 0.47, 0) * CFrame.Angles(0, 0, math.rad(-lado * 22)), madeira, extras)
		local elastico = peca("Elastico", Vector3.new(0.04, 0.04, 0.34), CFrame.new(lado * 0.13, 0.66, 0.14) * CFrame.Angles(0, math.rad(lado * 22), 0),
			Color3.fromRGB(150, 30, 30), extras)
		elastico.Material = Enum.Material.SmoothPlastic
	end
	local bolsa = peca("Bolsa", Vector3.new(0.16, 0.1, 0.08), CFrame.new(0, 0.66, 0.3), Color3.fromRGB(70, 45, 30), extras)
	bolsa.Material = Enum.Material.Fabric
	local function ponto(n: string, pos: Vector3)
		local a = Instance.new("Attachment")
		a.Name = n
		a.Position = pos
		a.Parent = handle
	end
	ponto("Cano", Vector3.new(0, 0.66, -0.05))
	ponto("Mira", Vector3.new(0, 0.7, 0.2))
	ponto("Apoio", Vector3.new(-0.12, -0.05, 0.05))
	handle:SetAttribute("Altura", 0.9)
	handle:SetAttribute("Comprimento", 0.6)
	return tool
end

local function obterModelo(nome: string): Tool?
	-- 1) Tool pronta feita à mão em ServerStorage > Modelos > Armas (tem prioridade)
	local pasta = ServerStorage:FindFirstChild("Modelos")
	local pastaArmas = pasta and pasta:FindFirstChild("Armas")
	local modelo = pastaArmas and pastaArmas:FindFirstChild(nome)
	if modelo and modelo:IsA("Tool") then
		return modelo:Clone()
	end
	-- 2) montado por código (estilingue)
	local info = Config.Armas[nome]
	if info and info.construir == "estilingue" then
		return montarEstilingue(nome)
	end
	-- 3) modelo 3D importado (ServerStorage > Armas ou ArmasBrancas), indicado em Config.Armas[nome].modelo
	return montarDoModelo3D(nome)
end

-- Acessorios.lua coloca aqui a função que monta mira/silenciador/pente/empunhadura na arma do jogador
Armas.enfeitar = nil :: ((Player, string, Tool) -> ())?
-- e esta remonta as armas que usam um acessório que mudou de raridade (Loja)
Armas.acessorioMudou = nil :: ((Player, string) -> ())?

-- DURABILIDADE (Config.Durabilidade, guardada no Inventario): atributos da Tool para a barra/Mochila e o cliente
-- Durabilidade = fração que sobra (0..1, de 1 em 1%), Consertos, Quebrada (não atira/golpeia até consertar)
function Armas.marcarDurabilidade(player: Player, tool: Tool, nome: string)
	if Config.armaInquebravel(nome) then
		tool:SetAttribute("Durabilidade", nil)
		return
	end
	local frac, consertos = Inventario.durabilidade(player, nome)
	tool:SetAttribute("Durabilidade", math.ceil(frac * 100) / 100)
	tool:SetAttribute("Consertos", consertos)
	tool:SetAttribute("Quebrada", if frac <= 0 then true else nil)
end

local avisoQuebrada = {} -- [Player] = os.clock() do último aviso de arma quebrada

-- arma quebrada: avisa (no máximo a cada 3 s) e devolve true (não deixa usar)
local function estaQuebrada(player: Player, tool: Tool): boolean
	if not tool:GetAttribute("Quebrada") then
		return false
	end
	if not avisoQuebrada[player] or os.clock() - avisoQuebrada[player] > 3 then
		avisoQuebrada[player] = os.clock()
		Remotes.notificar(player, "🔧 Arma QUEBRADA: conserte na loja de armas (aba 🔧 Consertar).", Remotes.Cores.Vermelho)
	end
	return true
end

-- gasta 1 uso da arma da mão (tiro ou golpe que acertou) e avisa quando está acabando / quebrou / acabou de vez
local function gastarUso(player: Player, tool: Tool)
	local nome = tool:GetAttribute("Arma")
	if not nome or Config.armaInquebravel(nome) then
		return
	end
	local antes = tool:GetAttribute("Durabilidade") or 1
	local estado = Inventario.gastar(player, nome, 1)
	local info = Config.Armas[nome]
	local nomeArma = info and info.nome or nome
	if estado == "acabou" then
		Remotes.notificar(player, ("💥 Sua %s quebrou DE VEZ (já tinha sido consertada %d vezes)."):format(
			nomeArma, Config.Durabilidade.maxConsertos), Remotes.Cores.Vermelho)
		Armas.tirarFerramenta(player, nome)
		return
	end
	Armas.marcarDurabilidade(player, tool, nome)
	local agora = tool:GetAttribute("Durabilidade") or 1
	if estado == "quebrada" and antes > 0 then
		local _, consertos = Inventario.durabilidade(player, nome)
		Remotes.notificar(player, ("🔧 Sua %s QUEBROU! Conserte na loja de armas (consertos: %d de %d)."):format(
			nomeArma, consertos, Config.Durabilidade.maxConsertos), Remotes.Cores.Vermelho)
	elseif antes > Config.Durabilidade.aviso and agora <= Config.Durabilidade.aviso then
		Remotes.notificar(player, ("⚠ Sua %s está gasta (%d%%). Conserte na loja de armas."):format(nomeArma, math.floor(agora * 100)), Remotes.Cores.Amarelo)
	end
end

function Armas.criarArma(nome: string, player: Player?): Tool
	local info = Config.Armas[nome]
	local tool = obterModelo(nome) or criarPlaceholder(nome, info.cor)
	tool.Name = nome
	tool.CanBeDropped = false
	tool.ToolTip = info.nome or nome
	tool:SetAttribute("Arma", nome)
	-- raridade sorteada na compra (nome colorido na barra; dano × Config.Raridades[x].dano)
	tool:SetAttribute("Raridade", info.raridadeFixa or (if player then Inventario.raridade(player, nome) else "comum"))
	-- arma ALUGADA (loja de Robux): fim do aluguel (os.time() do servidor) para a barra/Mochila mostrar a contagem
	tool:SetAttribute("VenceEm", if player then Inventario.venceEm(player, nome) else nil)
	if player then
		Armas.marcarDurabilidade(player, tool, nome)
	end
	if info.dourada then
		-- exclusiva de Robux: a arma inteira em ouro polido
		for _, d in tool:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				d.Color = Color3.fromRGB(222, 178, 52)
				d.Material = Enum.Material.Foil
				d.Reflectance = 0.15
				if d:IsA("MeshPart") then
					pcall(function()
						d.TextureID = "" -- a textura de madeira/metal tapava o ouro
					end)
				end
			elseif d:IsA("SurfaceAppearance") or d:IsA("Texture") or d:IsA("Decal") then
				d:Destroy()
			end
		end
		tool:SetAttribute("Dourada", true)
	end
	if info.tipo == "branca" then
		tool:SetAttribute("Branca", true) -- golpe com clique (sem munição)
		return tool
	end
	tool:SetAttribute("Recarregando", false)
	if Armas.enfeitar then
		Armas.enfeitar(player, nome, tool) -- acessórios instalados + os que já vêm na arma (luneta do sniper)
	end
	-- RARIDADE AUMENTA O PENTE (Felipe, 04/12/2026: AK comum 30, rara 33, épica 36, lendária 40):
	-- Config.penteComRaridade (já com o pente estendido). Fica no atributo "Pente" (o cliente lê)
	local base = tool:GetAttribute("Pente") or info.pente or 0
	tool:SetAttribute("Pente", Config.penteComRaridade(base, tool:GetAttribute("Raridade")))
	tool:SetAttribute("Municao", Armas.pente(tool))
	return tool
end

-- balas que cabem no pente desta arma (pente estendido muda)
function Armas.pente(tool: Tool): number
	local info = Config.Armas[tool:GetAttribute("Arma") or ""]
	return tool:GetAttribute("Pente") or (info and info.pente) or 0
end

-- monta a arma de novo (trocou acessório), mantendo as balas e se estava na mão
function Armas.recriarArma(player: Player, nome: string)
	local personagem = player.Character
	local backpack = player:FindFirstChild("Backpack")
	local antiga = (personagem and personagem:FindFirstChild(nome)) or (backpack and backpack:FindFirstChild(nome))
	if not antiga or not antiga:IsA("Tool") or not backpack then
		return
	end
	local naMao = antiga.Parent == personagem
	local balas = antiga:GetAttribute("Municao") or 0
	antiga:Destroy()
	local nova = Armas.criarArma(nome, player)
	local sobra = balas - Armas.pente(nova)
	if sobra > 0 then
		Inventario.adicionar(player, Config.Armas[nome].municao, sobra) -- pente menor: devolve o que não coube
	end
	nova:SetAttribute("Municao", math.min(balas, Armas.pente(nova)))
	nova.Parent = backpack
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if naMao and hum then
		hum:EquipTool(nova)
	end
end

function Armas.criarAlgemas(): Tool
	local tool = obterModelo("Algemas") or criarPlaceholder("Algemas", "Medium stone grey")
	tool.Name = "Algemas"
	tool.CanBeDropped = false
	tool.ToolTip = "Clique perto de um criminoso para prender"
	tool:SetAttribute("Algemas", true)
	return tool
end

-- Entrega as ferramentas certas para o time do jogador (chamado a cada spawn)
function Armas.darFerramentas(player: Player)
	local backpack = player:WaitForChild("Backpack")
	local time = Estado.time(player)
	if time ~= "Policia" and time ~= "Ladroes" then
		return
	end

	local lista = {}
	for nome, info in Config.Armas do
		if Inventario.temArma(player, nome) then
			table.insert(lista, { nome = nome, ordem = info.ordem })
		end
	end
	table.sort(lista, function(a, b)
		return a.ordem < b.ordem
	end)
	for _, item in lista do
		Armas.criarArma(item.nome, player).Parent = backpack
	end

	if time == "Policia" then
		Armas.criarAlgemas().Parent = backpack
	end
end

-- Dá uma arma recém-comprada sem precisar morrer
function Armas.darArma(player: Player, nome: string)
	local time = Estado.time(player)
	if time ~= "Policia" and time ~= "Ladroes" then
		return
	end
	local backpack = player:FindFirstChild("Backpack")
	if not backpack then
		return
	end
	local personagem = player.Character
	if backpack:FindFirstChild(nome) or (personagem and personagem:FindFirstChild(nome)) then
		return
	end
	Armas.criarArma(nome, player).Parent = backpack
end

-- Regras de quem pode ferir quem
function Armas.podeDanificar(atacante: Player, alvo: Player?): boolean
	if alvo == nil then
		return true -- NPCs / bonecos de treino
	end
	if alvo == atacante then
		return false
	end
	local ta, tv = Estado.time(atacante), Estado.time(alvo)
	if ta == nil or tv == nil or ta == "Presos" or tv == "Presos" then
		return false
	end
	if ta == "Policia" and tv == "Policia" then
		return false -- sem fogo amigo na polícia
	end
	if Estado.protegido(alvo) then
		return false -- proteção inicial de 5 minutos
	end
	if Config.Tutorial.protegido and atacante:GetAttribute("EmTutorial") then
		return false -- quem está no tutorial (1ª vez) não fere jogadores
	end
	-- não existe civil: polícia pode atirar em qualquer ladrão fora da proteção,
	-- e ladrão x ladrão é permitido (roubar a bolsa do outro!)
	return true
end

-- multiplicador de dano da raridade da arma (comum 1 ... lendária 1,25)
local function multRaridade(tool: Instance?): number
	local r = tool and Config.Raridades[tool:GetAttribute("Raridade") or "comum"]
	return r and r.dano or 1
end

-- LISTA DE ABATES + TELA DE MORTE da vítima (quem matou, arma, vida que sobrou nele, distância).
-- Chamado na morte de verdade: aqui ou na finalização / tiros a mais em quem está caído (Caido.lua).
local function anunciarAbate(atacante: Player, humanoid: Humanoid, arma: string?)
	local alvo = Players:GetPlayerFromCharacter(humanoid.Parent)
	local raizAtacante = atacante.Character and atacante.Character:FindFirstChild("HumanoidRootPart")
	-- lista de abates (canto da tela de todo mundo): quem matou quem e com o quê
	local vitima = alvo and NomeJogador.de(alvo) or (humanoid.Parent and humanoid.Parent.Name) or "?"
	-- raridade da arma que matou (a da mão, se for ela mesma; granada/molotov/soco = sem raridade)
	local naMao = atacante.Character and atacante.Character:FindFirstChildOfClass("Tool")
	local infoMao = naMao and Config.Armas[naMao:GetAttribute("Arma") or ""]
	local raridade = if infoMao and arma and (infoMao.nome == arma or naMao:GetAttribute("Arma") == arma)
		then (naMao:GetAttribute("Raridade") or "comum")
		else nil
	Remotes.Abate:FireAllClients(NomeJogador.de(atacante), vitima, arma or "Soco", raridade)
	if alvo then
		-- TELA DE MORTE da vítima: quem matou, com o quê, vida que sobrou nele e a distância
		local humAtacante = atacante.Character and atacante.Character:FindFirstChildOfClass("Humanoid")
		local raizVitima = humanoid.Parent and humanoid.Parent:FindFirstChild("HumanoidRootPart")
		local distancia = if raizAtacante and raizVitima then (raizAtacante.Position - raizVitima.Position).Magnitude else nil
		Remotes.Morte:FireClient(alvo, {
			nome = NomeJogador.de(atacante), userId = atacante.UserId, arma = arma or "Soco",
			vida = humAtacante and math.ceil(humAtacante.Health), vidaMax = humAtacante and humAtacante.MaxHealth,
			distancia = distancia,
		})
	end
end

-- devolve true se o golpe/tiro tirou vida (usado pelo marcador de acerto)
-- cabeca = acertou a cabeça: quem protege é o CAPACETE; no corpo, o COLETE
local function aplicarDano(atacante: Player, humanoid: Humanoid, dano: number, arma: string?, cabeca: boolean?): boolean
	if humanoid.Health <= 0 or humanoid:GetAttribute("NPC") then
		return false -- vendedores/atendentes (NPCs) não levam dano
	end
	local alvo = Players:GetPlayerFromCharacter(humanoid.Parent)
	if ZonasSeguras.bloqueia(atacante, alvo) then
		return false -- loja de armas, delegacia, prisão, concessionária, pesqueiro: sem PvP
	end
	if not Armas.podeDanificar(atacante, alvo) then
		return false
	end
	if alvo and Caido.esta(humanoid) then
		-- já está CAÍDO: tiros e golpes a mais tiram da "vida de caído" (sem colete); zerou = morre de verdade
		local tirouCaido = Caido.ferir(alvo, humanoid, atacante, dano, arma)
		if tirouCaido > 0 then
			local ate = workspace:GetServerTimeNow() + Config.Combate.duracao
			atacante:SetAttribute("EmCombateAte", ate)
			local raizA = atacante.Character and atacante.Character:FindFirstChild("HumanoidRootPart")
			Remotes.Dano:FireClient(alvo, raizA and raizA.Position, math.round(tirouCaido))
		end
		return tirouCaido > 0
	end

	if alvo then
		if cabeca then
			local capacete = alvo:GetAttribute("Capacete") or 0
			if capacete > 0 then
				local absorvido = math.min(capacete, dano * Config.Capacete.absorcao)
				alvo:SetAttribute("Capacete", math.max(0, capacete - absorvido))
				dano -= absorvido
			end
		else
			local colete = Estado.getColete(alvo)
			if colete > 0 then
				local absorvido = math.min(colete, dano * Config.Colete.absorcao)
				Estado.setColete(alvo, colete - absorvido)
				dano -= absorvido
			end
		end
		if Estado.time(atacante) == "Ladroes" and Estado.time(alvo) == "Policia" then
			Estado.marcarProcurado(atacante)
		end
	end

	humanoid:SetAttribute("UltimoAtacante", atacante.UserId)
	local antes = humanoid.Health
	-- jogador que ficaria sem vida NÃO morre: fica caído com 1 de vida (Config.Caido)
	local derrubou = alvo ~= nil and Config.Caido ~= nil and dano >= antes and humanoid.Parent ~= nil
		and humanoid.Parent:FindFirstChildOfClass("ForceField") == nil
	if derrubou then
		humanoid.Health = 1
	else
		humanoid:TakeDamage(dano) -- respeita o ForceField de spawn
	end
	local tirou = if derrubou then antes else antes - humanoid.Health
	local raizAtacante = atacante.Character and atacante.Character:FindFirstChild("HumanoidRootPart")
	if tirou > 0 then
		-- EM COMBATE: quem bate e quem apanha ficam marcados por um tempo (caveira no HUD)
		local ate = workspace:GetServerTimeNow() + Config.Combate.duracao
		atacante:SetAttribute("EmCombateAte", ate)
		if alvo then
			alvo:SetAttribute("EmCombateAte", ate)
			-- indicador vermelho na tela da vítima apontando de onde veio o dano
			Remotes.Dano:FireClient(alvo, raizAtacante and raizAtacante.Position, math.round(tirou))
		end
	end
	if derrubou then
		-- não morre: fica CAÍDO (30 s, rasteja; morre se for finalizado ou levar mais dano)
		Caido.derrubar(alvo :: Player, humanoid, atacante, arma)
	elseif antes > 0 and humanoid.Health <= 0 then
		anunciarAbate(atacante, humanoid, arma)
	end
	return derrubou or humanoid.Health < antes
end
Armas.aplicarDano = aplicarDano -- granada e molotov (Utilitarios.lua) usam o mesmo caminho do tiro

--[[
	REGISTRO DE ACERTO: o cliente manda { parte, pos } do que acertou. O servidor aceita se:
	- é parte de um boneco com Humanoid (não o próprio atirador) e está dentro do alcance;
	- a direção do tiro aponta para o ponto (tolerância Config.Mira.conferir.angulo);
	- o ponto está perto da parte AGORA (o alvo pode ter andado um pouco por causa do ping);
	- não tem parede no caminho (linha de visão).
	Se não passar, o servidor usa o próprio raio (como antes).
]]
function conferirAlegado(personagem: Model, origem: Vector3, dir: Vector3, info, alegado, veiculo: Instance?): (BasePart?, Vector3?)
	if typeof(alegado) ~= "table" then
		return nil, nil
	end
	local parte, pos = alegado.parte, alegado.pos
	if typeof(parte) ~= "Instance" or not parte:IsA("BasePart") or typeof(pos) ~= "Vector3" or not parte:IsDescendantOf(workspace) then
		return nil, nil
	end
	local modelo = parte:FindFirstAncestorOfClass("Model")
	if not modelo or modelo == personagem or not modelo:FindFirstChildOfClass("Humanoid") then
		return nil, nil
	end
	local v = pos - origem
	local C = Config.Mira.conferir
	if v.Magnitude > info.alcance + 3 or v.Magnitude < 0.1 then
		return nil, nil
	end
	if math.deg(math.acos(math.clamp(v.Unit:Dot(dir), -1, 1))) > C.angulo then
		return nil, nil
	end
	if (pos - parte.Position).Magnitude > parte.Size.Magnitude / 2 + C.folgaParte then
		return nil, nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if veiculo then { personagem, modelo, veiculo } else { personagem, modelo }
	local parede = workspace:Raycast(origem, v * 0.97, params)
	if parede and parede.Instance.CanCollide and parede.Instance.Transparency < 0.9 then
		return nil, nil
	end
	return parte, pos
end

-- Tira a ferramenta de uma arma das mãos/mochila (quando larga ou perde a arma)
function Armas.tirarFerramenta(player: Player, nome: string)
	for _, lugar in { player:FindFirstChild("Backpack"), player.Character } do
		local t = lugar and lugar:FindFirstChild(nome)
		if t and t:IsA("Tool") then
			t:Destroy()
		end
	end
end

-- Arma de fogo que o jogador está SEGURANDO agora (nil se mão vazia)
function Armas.armaNaMao(player: Player): string?
	local personagem = player.Character
	local tool = personagem and personagem:FindFirstChildOfClass("Tool")
	local nome = tool and tool:GetAttribute("Arma")
	return if nome and Config.Armas[nome] then nome else nil
end

local function armaEquipada(player: Player, tool: any)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
		return nil
	end
	local personagem = player.Character
	if not personagem or tool.Parent ~= personagem then
		return nil
	end
	local nome = tool:GetAttribute("Arma")
	return nome and Config.Armas[nome]
end

-- SOCO: o servidor procura quem está bem à frente de quem socou
local ultimoSoco = setmetatable({}, { __mode = "k" })
local function socar(player: Player, maoPedida: any)
	local personagem = player.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 or Estado.time(player) ~= "Ladroes" or Caido.esta(hum)
		or personagem:GetAttribute("Finalizando") then
		return
	end
	-- arma branca na mão: o golpe usa o dano/alcance/tempo dela; arma de fogo na mão: não soca
	local tool = personagem:FindFirstChildOfClass("Tool")
	local branca = tool and tool:GetAttribute("Branca") and Config.Armas[tool:GetAttribute("Arma") or ""]
	if tool and not branca then
		return
	end
	if branca and estaQuebrada(player, tool) then
		return
	end
	local dano = if branca then branca.dano * multRaridade(tool) else Config.Soco.dano
	local alcance = if branca then branca.alcance else Config.Soco.alcance
	local intervalo = if branca then branca.cadencia else Config.Soco.intervalo
	local agora = os.clock()
	if ultimoSoco[player] and agora - ultimoSoco[player] < intervalo * 0.8 then
		return
	end
	ultimoSoco[player] = agora

	-- animação para todo mundo ver (alterna as mãos; com arma branca é sempre a direita)
	-- (o cliente diz qual mão já mostrou na tela; assim a animação não troca de mão no meio)
	local mao = if branca then "Direita"
		elseif maoPedida == "Direita" or maoPedida == "Esquerda" then maoPedida
		elseif personagem:GetAttribute("SocoMao") == "Direita" then "Esquerda"
		else "Direita"
	personagem:SetAttribute("SocoMao", mao)
	-- arma branca: o cliente diz qual variante do golpe mostrou (estocada, corte...); o dano só sai no IMPACTO
	local espera = 0
	if branca then
		local _, var = GolpeBranco.variante(branca, if type(maoPedida) == "number" then maoPedida else 1)
		personagem:SetAttribute("GolpeVar", var)
		local _, tImpacto = GolpeBranco.tempos(branca, var)
		espera = tImpacto
	end
	personagem:SetAttribute("SocoEm", workspace:GetServerTimeNow())
	if espera > 0 then
		task.wait(espera)
		-- no meio do golpe pode ter morrido, guardado a arma ou trocado de arma
		if hum.Health <= 0 or personagem:FindFirstChildOfClass("Tool") ~= tool or not raiz.Parent then
			return
		end
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personagem }
	local area = raiz.CFrame * CFrame.new(0, 0.5, -alcance / 2 - 0.5)
	local partes = workspace:GetPartBoundsInBox(area, Vector3.new(4, 5, alcance), params)
	local atingidos = {}
	local acertou, matou, total, ponto = false, false, 0, nil
	for _, p in partes do
		local modelo = p:FindFirstAncestorOfClass("Model")
		local alvo = modelo and modelo:FindFirstChildOfClass("Humanoid")
		if alvo and not atingidos[alvo] and alvo.Health > 0 then
			atingidos[alvo] = true
			local antes = alvo.Health
			aplicarDano(player, alvo, dano, if branca then branca.nome else nil)
			if alvo.Health < antes then
				acertou = true
				matou = matou or alvo.Health <= 0
				total += antes - alvo.Health
				ponto = p.Position
				if branca then
					-- som do golpe pegando: lâmina (corte/estocada) ou pancada (contundente)
					local lista = Config.GolpesBrancos.acerto[branca.acerto or "contundente"] or Config.GolpesBrancos.acerto.contundente
					local S = lista[math.random(1, #lista)]
					local som = Instance.new("Sound")
					som.SoundId, som.Volume, som.PlaybackSpeed = S.id, S.volume, S.tom * (0.92 + math.random() * 0.16)
					som.RollOffMaxDistance = 60
					som.Parent = p
					som:Play()
					Debris:AddItem(som, 3)
				else
					-- pancada do soco (todo mundo perto ouve)
					local S = Config.Soco.somPancada
					local som = Instance.new("Sound")
					som.SoundId, som.Volume, som.PlaybackSpeed = S.id, S.volume, S.tom * (0.92 + math.random() * 0.16)
					som.RollOffMaxDistance = 60
					som.Parent = p
					som:Play()
					Debris:AddItem(som, 2)
				end
				Estado.encerrarProtecao(player)
				local raizAlvo = modelo:FindFirstChild("HumanoidRootPart")
				if raizAlvo and not raizAlvo.Anchored then
					raizAlvo:ApplyImpulse(raiz.CFrame.LookVector * Config.Soco.empurrao * raizAlvo.AssemblyMass)
				end
			end
		end
	end
	if acertou then
		Remotes.Acerto:FireClient(player, false, matou, math.round(total), ponto) -- marcador e número de dano
		if branca and tool.Parent then
			gastarUso(player, tool) -- durabilidade: arma branca gasta quando acerta
		end
	end
end

function Armas.iniciar()
	Remotes.Socar.OnServerEvent:Connect(socar)
	-- caído e finalização: usa o mesmo anúncio de abate e as mesmas regras de quem pode ferir quem
	Caido.iniciar({ anunciar = anunciarAbate, podeDanificar = Armas.podeDanificar })
	-- mãos vazias = punho cerrado
	require(script.Parent.Punhos).iniciar()

	-- PUNHOS: guarda levantada (todo mundo vê os punhos na frente do rosto). Só de mãos vazias.
	Remotes.Guarda.OnServerEvent:Connect(function(player, ligada)
		local personagem = player.Character
		if personagem then
			personagem:SetAttribute("Guarda", ligada == true and personagem:FindFirstChildOfClass("Tool") == nil)
		end
	end)

	-- para onde cada jogador mira (cima/baixo): todo mundo vê o tronco e a arma inclinarem (PoseArma)
	Remotes.Mirar.OnServerEvent:Connect(function(player, pitch, ...)
		local personagem = player.Character
		if personagem and typeof(pitch) == "number" and pitch == pitch then
			personagem:SetAttribute("MiraPitch", math.round(math.clamp(pitch, -1.3, 1.3) * 100) / 100)
		end
		-- pilotando: para os lados também (PoseArma.aplicarVeiculo)
		local yaw = select(2, ...)
		if personagem and typeof(yaw) == "number" and yaw == yaw then
			personagem:SetAttribute("MiraYaw", math.round(math.clamp(yaw, -math.pi, math.pi) * 100) / 100)
		end
	end)
	Remotes.Disparar.OnServerEvent:Connect(function(player, tool, origem, direcoes, alegados)
		local info = armaEquipada(player, tool)
		if not info then
			return
		end
		if typeof(origem) ~= "Vector3" or typeof(direcoes) ~= "table" or #direcoes ~= info.projeteis then
			return
		end
		if Estado.time(player) == "Presos" then
			return
		end

		local personagem = player.Character
		local humanoid = personagem:FindFirstChildOfClass("Humanoid")
		local cabeca = personagem:FindFirstChild("Head")
		if not humanoid or humanoid.Health <= 0 or not cabeca or Caido.esta(humanoid) or personagem:GetAttribute("Finalizando") then
			return
		end
		if tool:GetAttribute("Recarregando") then
			return
		end
		local municao = tool:GetAttribute("Municao") or 0
		if municao <= 0 or estaQuebrada(player, tool) then
			return
		end
		local agora = os.clock()
		local ultimo = ultimoTiro[tool]
		if ultimo and agora - ultimo < info.cadencia * 0.8 then
			return -- 20% de tolerância para lag
		end
		-- pilotando: só na moto/bicicleta (Config.TiroVeiculo); com o veículo andando o cliente está à frente do servidor
		-- (ele é o dono da física), então a folga cresce com a velocidade
		local banco = humanoid.SeatPart
		local veiculo: Instance? = nil
		local folga = 8
		if banco and banco:IsA("VehicleSeat") then
			if not Config.TiroVeiculo.tipos[banco:GetAttribute("Pose") or ""] then
				return
			end
			veiculo = banco.Parent
			folga += banco.AssemblyLinearVelocity.Magnitude * Config.TiroVeiculo.folgaOrigem
		end
		if (origem - cabeca.Position).Magnitude > folga then
			return -- origem do tiro longe demais do personagem
		end

		ultimoTiro[tool] = agora
		tool:SetAttribute("Municao", municao - 1)
		gastarUso(player, tool) -- durabilidade (Config.Durabilidade)
		Eventos.disparar(player, "tiro", 1) -- tutorial: treino de mira
		if Estado.encerrarProtecao(player) then
			Remotes.notificar(player, "Você atirou: sua proteção acabou.", Remotes.Cores.Amarelo)
		end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = if veiculo then { personagem, veiculo } else { personagem }

		local acertos = {}
		local acertou, naCabeca, matou = false, false, false
		local danoTotal, pontoDano = 0, nil
		local nomeArma = info.nome or tool:GetAttribute("Arma")
		for i, dir in direcoes do
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.5 then
				dir = dir.Unit
				local fim = origem + dir * info.alcance
				-- 1) o cliente diz o que acertou: se passar na conferência, vale (justo para quem tem ping)
				local parte, ponto = conferirAlegado(personagem, origem, dir, info, alegados and alegados[i], veiculo)
				-- 2) senão, o servidor faz o próprio raio
				if not parte then
					local resultado = workspace:Raycast(origem, dir * info.alcance, params)
					if resultado then
						parte, ponto = resultado.Instance, resultado.Position
					end
				end
				if parte and ponto then
					fim = ponto
					local modelo = parte:FindFirstAncestorOfClass("Model")
					local hum = modelo and modelo:FindFirstChildOfClass("Humanoid")
					if hum then
						local dano = info.dano * multRaridade(tool)
						-- queda de dano com a distância, por arma (Config.QuedaDano)
						dano *= Config.quedaDano(tool:GetAttribute("Arma") or "", (ponto - origem).Magnitude)
						local cabecaAtingida = parte.Name == "Head"
						if cabecaAtingida then
							dano *= info.multCabeca
						elseif string.find(parte.Name, "Leg") or string.find(parte.Name, "Foot") then
							dano *= Config.Mira.multPerna
						end
						local vidaAntes = hum.Health
						if aplicarDano(player, hum, dano, nomeArma, cabecaAtingida) then
							acertou = true
							naCabeca = naCabeca or cabecaAtingida
							matou = matou or hum.Health <= 0
							danoTotal += vidaAntes - hum.Health
							pontoDano = ponto
						end
					end
				end
				acertos[i] = fim
			end
		end

		-- marcador de acerto (hitmarker) e número de dano só quando o SERVIDOR confirma o dano
		if acertou then
			Remotes.Acerto:FireClient(player, naCabeca, matou, math.round(danoTotal), pontoDano)
		end

		-- os outros jogadores veem o rastro da bala
		for _, outro in Players:GetPlayers() do
			if outro ~= player then
				Remotes.EfeitoTiro:FireClient(outro, tool, acertos)
			end
		end
	end)

	Remotes.Recarregar.OnServerEvent:Connect(function(player, tool)
		local info = armaEquipada(player, tool)
		if not info or tool:GetAttribute("Recarregando") then
			return
		end
		local atual = tool:GetAttribute("Municao") or 0
		local pente = Armas.pente(tool)
		if atual >= pente then
			return
		end
		-- pega as balas da munição do inventário
		local pegou = Inventario.tirar(player, info.municao, pente - atual)
		if pegou <= 0 then
			local nomeMunicao = Config.Itens[info.municao].nome
			Remotes.notificar(player, ("Sem %s! Compre na loja de armas."):format(nomeMunicao), Remotes.Cores.Vermelho)
			return
		end
		tool:SetAttribute("Recarregando", true)
		task.delay(info.recarga, function()
			if tool.Parent then
				tool:SetAttribute("Municao", (tool:GetAttribute("Municao") or 0) + pegou)
				tool:SetAttribute("Recarregando", false)
			else
				Inventario.adicionar(player, info.municao, pegou) -- arma sumiu no meio: devolve as balas
			end
		end)
	end)
end

return Armas
