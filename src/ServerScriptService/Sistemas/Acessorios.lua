--[[
	ACESSÓRIOS DE ARMA (números em Config.Acessorios)
	- Mira holográfica, Luneta 4x, Silenciador, Pente estendido, Empunhadura: 1 por encaixe em cada arma.
	- São itens da mochila (comprados na loja de armas). O app Mochila manda pelo remote "Acessorio":
	    ("instalar", arma, idDoItem)  /  ("remover", arma, encaixe)
	- O que está instalado fica salvo (Dados "Acessorios") e no atributo do jogador "AcessoriosInstalados" (JSON),
	  que o celular lê. Só vale enquanto o jogador tiver o item: morreu e perdeu o item, o acessório some da arma.
	- Na arma: peças de verdade presas no Handle (pasta "Acessorios", a visão em 1ª pessoa copia) e atributos
	  que o tiro usa: Silenciador, Empunhadura, MiraTipo ("holo"/"luneta"), ZoomMira, Pente.
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Armas = require(ServerScriptService.Sistemas.Armas)

local Acessorios = {}
local instalados = {} -- [player] = { [arma] = { [encaixe] = idDoItem } }

local function publicar(player: Player)
	player:SetAttribute("AcessoriosInstalados", HttpService:JSONEncode(instalados[player] or {}))
end

function Acessorios.carregar(player: Player, salvo)
	local t = {}
	if typeof(salvo) == "table" then
		for arma, encaixes in salvo do
			if Config.Armas[arma] and typeof(encaixes) == "table" then
				for encaixe, id in encaixes do
					local a = Config.Acessorios[id]
					if a and a.encaixe == encaixe and a.armas[arma] then
						t[arma] = t[arma] or {}
						t[arma][encaixe] = id
					end
				end
			end
		end
	end
	instalados[player] = t
	publicar(player)
end

-- quantas armas usam este item agora (cada item da mochila vale para 1 arma)
local function emUso(player: Player, id: string, menos: string?): number
	local n = 0
	for arma, encaixes in instalados[player] or {} do
		if arma ~= menos then
			for _, outro in encaixes do
				if outro == id then
					n += 1
				end
			end
		end
	end
	return n
end

-- o que vale de verdade nesta arma agora (precisa ter o item na mochila)
local function validos(player: Player, nome: string)
	local r = {}
	local nomes = {}
	for arma in instalados[player] or {} do
		table.insert(nomes, arma)
	end
	table.sort(nomes)
	local usados = {}
	for _, arma in nomes do
		for encaixe, id in instalados[player][arma] do
			usados[id] = (usados[id] or 0) + 1
			if arma == nome and usados[id] <= Inventario.qtd(player, id) then
				r[encaixe] = id
			end
		end
	end
	return r
end

-- PEÇAS ---------------------------------------------------------------------------------------------
local function peca(pasta: Instance, handle: BasePart, props, rel: CFrame): Part
	local p = Instance.new("Part")
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	p.Color = Color3.fromRGB(35, 37, 42)
	for k, v in props do
		(p :: any)[k] = v
	end
	p.CFrame = handle.CFrame * rel
	local solda = Instance.new("WeldConstraint")
	solda.Part0 = handle
	solda.Part1 = p
	solda.Parent = p
	p.Parent = pasta
	return p
end

local GIRO_TUBO = CFrame.Angles(0, math.rad(90), 0) -- cilindro do Roblox deita no eixo X: vira para o eixo do cano

-- "força" do acessório pela raridade dele (comum 1 ... lendário 2)
local function forca(player: Player?, id: string): number
	local r = player and Config.Raridades[Inventario.raridade(player, id)]
	return r and r.acessorio or 1
end

local function montar(nome: string, tool: Tool, lista, player: Player?)
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return
	end
	local info = Config.Armas[nome]
	local L = handle:GetAttribute("Comprimento") or info.comprimento or 2
	local H = handle:GetAttribute("Altura") or 0.8
	local cano = handle:FindFirstChild("Cano") :: Attachment?
	local mira = handle:FindFirstChild("Mira") :: Attachment?
	local apoio = handle:FindFirstChild("Apoio") :: Attachment?
	local pasta = Instance.new("Folder")
	pasta.Name = "Acessorios"
	pasta.Parent = tool
	local pistola = nome == "Pistola"

	local id = lista.cano
	if id == "Silenciador" and cano then
		local comp = math.max(0.45, L * (if pistola then 0.4 else 0.28))
		local d = math.max(0.16, H * 0.22)
		peca(pasta, handle, { Name = "Silenciador", Shape = Enum.PartType.Cylinder, Size = Vector3.new(comp, d, d) },
			CFrame.new(cano.Position + Vector3.new(0, 0, -comp / 2 + 0.05)) * GIRO_TUBO)
		cano.Position += Vector3.new(0, 0, -comp) -- o tiro sai da ponta do silenciador
		tool:SetAttribute("Silenciador", true)
	end

	id = lista.mira
	if id and mira then
		local base = mira.Position
		if id == "MiraHolo" then
			local y = base.Y + 0.04
			peca(pasta, handle, { Name = "BaseHolo", Size = Vector3.new(0.14, 0.06, 0.3) }, CFrame.new(base.X, y, base.Z))
			for _, x in { -0.085, 0.085 } do
				peca(pasta, handle, { Name = "LadoHolo", Size = Vector3.new(0.03, 0.2, 0.06) }, CFrame.new(base.X + x, y + 0.13, base.Z - 0.08))
			end
			peca(pasta, handle, { Name = "TopoHolo", Size = Vector3.new(0.2, 0.03, 0.06) }, CFrame.new(base.X, y + 0.245, base.Z - 0.08))
			peca(pasta, handle, { Name = "VidroHolo", Size = Vector3.new(0.14, 0.17, 0.01), Material = Enum.Material.Glass,
				Color = Color3.fromRGB(120, 200, 230), Transparency = 0.75 }, CFrame.new(base.X, y + 0.13, base.Z - 0.08))
			peca(pasta, handle, { Name = "PontoVermelho", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.025,
				Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 30, 30) }, CFrame.new(base.X, y + 0.13, base.Z - 0.085))
			mira.Position = Vector3.new(base.X, y + 0.13, base.Z) -- o olho fica atrás do ponto vermelho
			tool:SetAttribute("MiraTipo", "holo")
			tool:SetAttribute("ZoomMira", (info.zoom or 60) - Config.Acessorios.MiraHolo.zoomExtra)
		elseif id == "Luneta" and info.lunetaPropria then
			-- o modelo já tem luneta (AWP): só liga a mira de luneta, sem montar outra por cima
			mira.Position = Vector3.new(base.X, base.Y + 0.16, base.Z)
			tool:SetAttribute("MiraTipo", "luneta")
			tool:SetAttribute("ZoomMira", info.zoomLuneta or Config.Acessorios.Luneta.zoom)
		elseif id == "Luneta" then
			local comp = L * 0.36
			local y = base.Y + 0.16
			for _, z in { -comp * 0.3, comp * 0.3 } do
				peca(pasta, handle, { Name = "SuporteLuneta", Size = Vector3.new(0.08, 0.16, 0.08) }, CFrame.new(base.X, base.Y + 0.06, base.Z - 0.1 + z))
			end
			peca(pasta, handle, { Name = "TuboLuneta", Shape = Enum.PartType.Cylinder, Size = Vector3.new(comp, 0.17, 0.17) },
				CFrame.new(base.X, y, base.Z - 0.1) * GIRO_TUBO)
			for _, z in { -comp / 2, comp / 2 } do
				peca(pasta, handle, { Name = "LenteLuneta", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 0.22, 0.22) },
					CFrame.new(base.X, y, base.Z - 0.1 + z) * GIRO_TUBO)
			end
			mira.Position = Vector3.new(base.X, y, base.Z)
			tool:SetAttribute("MiraTipo", "luneta")
			tool:SetAttribute("ZoomMira", info.zoomLuneta or Config.Acessorios.Luneta.zoom)
		end
	end

	id = lista.pente
	if id == "PenteEstendido" then
		local z = if pistola then 0.02 else -L * 0.1
		peca(pasta, handle, { Name = "PenteEstendido", Size = Vector3.new(0.14, H * 0.55 + 0.25, 0.26), Color = Color3.fromRGB(55, 55, 60) },
			CFrame.new(0, -H * 0.45 - 0.15, z) * CFrame.Angles(math.rad(if pistola then 0 else -12), 0, 0))
		local extra = (Config.Acessorios.PenteEstendido.pente - 1) * forca(player, id) -- raridade: mais balas
		tool:SetAttribute("Pente", math.floor(info.pente * (1 + extra)))
	end

	id = lista.empunhadura
	if id == "Empunhadura" and apoio then
		local p = apoio.Position
		peca(pasta, handle, { Name = "Empunhadura", Size = Vector3.new(0.12, 0.42, 0.15) }, CFrame.new(p.X, p.Y - 0.2, p.Z))
		apoio.Position = Vector3.new(p.X, p.Y - 0.3, p.Z) -- a mão esquerda segura a empunhadura
		tool:SetAttribute("Empunhadura", true)
		-- raridade: tira mais recuo/espalhamento (comum 0,75 → lendária 0,5)
		local E, f = Config.Acessorios.Empunhadura, forca(player, id)
		tool:SetAttribute("EmpunhaduraRecuo", math.max(0.3, 1 - (1 - E.recuo) * f))
		tool:SetAttribute("EmpunhaduraEspalhamento", math.max(0.3, 1 - (1 - E.espalhamento) * f))
	end
end

local function enfeitar(player: Player?, nome: string, tool: Tool)
	local lista = if player then validos(player, nome) else {}
	-- acessórios que já vêm na arma (ex.: a luneta do sniper) não precisam do item na mochila
	for encaixe, id in Config.Armas[nome].acessoriosFixos or {} do
		lista[encaixe] = id
	end
	if next(lista) then
		montar(nome, tool, lista, player)
	end
end

local function trocar(player: Player, acao, arma, valor)
	if typeof(acao) ~= "string" or typeof(arma) ~= "string" or typeof(valor) ~= "string" then
		return
	end
	if not Config.Armas[arma] or not Inventario.temArma(player, arma) then
		return
	end
	local t = instalados[player]
	if not t then
		return
	end
	local nomeArma = Config.Armas[arma].nome or arma
	if acao == "instalar" then
		local a = Config.Acessorios[valor]
		local item = Config.Itens[valor]
		if not a or not item or not a.armas[arma] then
			Remotes.notificar(player, "Esse acessório não encaixa nessa arma.", Remotes.Cores.Vermelho)
			return
		end
		if Inventario.qtd(player, valor) <= emUso(player, valor, arma) then
			Remotes.notificar(player, ("Você não tem %s sobrando (já está em outra arma)."):format(item.nome), Remotes.Cores.Vermelho)
			return
		end
		t[arma] = t[arma] or {}
		t[arma][a.encaixe] = valor
		Remotes.notificar(player, ("%s %s instalado na %s."):format(item.emoji, item.nome, nomeArma), Remotes.Cores.Verde)
	elseif acao == "remover" then
		if not (t[arma] and t[arma][valor]) then
			return
		end
		t[arma][valor] = nil
		if not next(t[arma]) then
			t[arma] = nil
		end
		Remotes.notificar(player, ("Acessório tirado da %s."):format(nomeArma), Remotes.Cores.Amarelo)
	else
		return
	end
	publicar(player)
	Armas.recriarArma(player, arma)
	task.spawn(Dados.salvar, player)
end

function Acessorios.iniciar()
	Armas.enfeitar = enfeitar
	-- comprou um acessório de raridade melhor: remonta as armas onde ele está instalado
	Armas.acessorioMudou = function(player: Player, id: string)
		for arma, encaixes in instalados[player] or {} do
			for _, aid in encaixes do
				if aid == id then
					Armas.recriarArma(player, arma)
					break
				end
			end
		end
	end
	Remotes.Acessorio.OnServerEvent:Connect(trocar)
	Dados.registrar("Acessorios", function(player)
		return instalados[player]
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.delay(30, function() -- depois do último salvamento
			instalados[player] = nil
		end)
	end)
end

return Acessorios
