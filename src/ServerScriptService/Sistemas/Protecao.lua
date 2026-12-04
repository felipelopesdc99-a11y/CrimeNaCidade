--[[
	PROTEÇÃO: colete e capacete (pedido do Felipe, 04/12/2026)
	- Comprados na loja de armas, caros. Cada compra SORTEIA a raridade (Config.RaridadeCompra) e
	  fica a MELHOR entre a que você já usa e a nova; os pontos enchem de novo.
	- Pontos = Config.Colete/Capacete.protecao × Config.Raridades[x].protecao.
	- Colete protege o corpo, capacete só a cabeça (a conta do dano fica em Armas.aplicarDano).
	- Somem ao morrer ou quando os pontos acabam. Ficam salvos ao sair do jogo (Dados "Protecao").
	- Aparecem no boneco (peças soldadas, sem colisão, invisíveis para tiros; somem na sua 1ª pessoa).
	Atributos do jogador: Colete/ColeteMax/ColeteRaridade e Capacete/CapaceteMax/CapaceteRaridade.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Dados = require(ServerScriptService.Servicos.Dados)

local Protecao = {}

local TIPOS = {
	Colete = { cfg = Config.Colete, nome = "Colete" },
	Capacete = { cfg = Config.Capacete, nome = "Capacete" },
}

local function ordem(r: string?): number
	local info = r and Config.Raridades[r]
	return info and info.ordem or 0
end

local function maximo(tipo: string, raridade: string): number
	local r = Config.Raridades[raridade] or Config.Raridades.comum
	return math.floor(TIPOS[tipo].cfg.protecao * r.protecao + 0.5)
end

-- VISUAL ------------------------------------------------------------------------------------------
local function peca(pasta: Instance, nome: string, ancora: BasePart, tamanho: Vector3, rel: CFrame, cor: Color3, material): BasePart
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or Enum.Material.Fabric
	p.CanCollide = false
	p.CanQuery = false -- tiro passa direto para o corpo (o acerto continua contando no tronco/cabeça)
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Protecao", true) -- Camera.lua esconde na própria 1ª pessoa
	p.CFrame = ancora.CFrame * rel
	local solda = Instance.new("WeldConstraint")
	solda.Part0 = ancora
	solda.Part1 = p
	solda.Parent = p
	p.Parent = pasta
	return p
end

local COR_COLETE = Color3.fromRGB(92, 98, 74)
local COR_CAPACETE = Color3.fromRGB(98, 104, 78)
local COR_BOLSO = Color3.fromRGB(74, 80, 60)

local function montarColete(personagem: Model, raridade: string): Model?
	local tronco = personagem:FindFirstChild("UpperTorso") or personagem:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "ColeteVisual"
	local s = tronco.Size
	local cor = (Config.Raridades[raridade] or Config.Raridades.comum).cor
	-- corpo do colete (um pouco maior que o tronco) e o "ombro" mais estreito em cima
	peca(m, "Corpo", tronco, Vector3.new(s.X * 1.1, s.Y * 0.78, s.Z * 1.32), CFrame.new(0, -s.Y * 0.08, 0), COR_COLETE)
	peca(m, "Gola", tronco, Vector3.new(s.X * 0.62, s.Y * 0.16, s.Z * 1.22), CFrame.new(0, s.Y * 0.38, 0), COR_COLETE)
	-- bolsos na frente (−Z) e faixa da raridade
	local frente = -s.Z * 0.66 - 0.06
	for i = -1, 1 do
		peca(m, "Bolso", tronco, Vector3.new(s.X * 0.26, s.Y * 0.26, 0.14), CFrame.new(i * s.X * 0.31, -s.Y * 0.26, frente), COR_BOLSO)
	end
	local faixa = peca(m, "Faixa", tronco, Vector3.new(s.X * 0.9, 0.1, 0.05), CFrame.new(0, s.Y * 0.08, frente - 0.02), cor, Enum.Material.Neon)
	faixa.Transparency = if raridade == "comum" then 0.6 else 0
	m.Parent = personagem
	return m
end

local function montarCapacete(personagem: Model, raridade: string): Model?
	local cabeca = personagem:FindFirstChild("Head")
	if not cabeca or not cabeca:IsA("BasePart") then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "CapaceteVisual"
	local s = cabeca.Size
	local cor = (Config.Raridades[raridade] or Config.Raridades.comum).cor
	-- casco: meia "bola" por cima da cabeça (a parte de baixo da elipse fica acima dos olhos)
	local casco = peca(m, "Casco", cabeca, Vector3.new(s.X * 1.32, s.Y * 0.86, s.Z * 1.36), CFrame.new(0, s.Y * 0.42, s.Z * 0.04), COR_CAPACETE)
	local malha = Instance.new("SpecialMesh")
	malha.MeshType = Enum.MeshType.Sphere
	malha.Parent = casco
	-- aba fina em volta e o emblema da raridade na frente
	local aba = peca(m, "Aba", cabeca, Vector3.new(s.X * 1.4, s.Y * 0.08, s.Z * 1.44), CFrame.new(0, s.Y * 0.06, s.Z * 0.04), COR_BOLSO)
	local malhaAba = Instance.new("SpecialMesh")
	malhaAba.MeshType = Enum.MeshType.Sphere
	malhaAba.Parent = aba
	local emblema = peca(m, "Emblema", cabeca, Vector3.new(s.X * 0.24, s.Y * 0.14, 0.05), CFrame.new(0, s.Y * 0.36, -s.Z * 0.69), cor, Enum.Material.Neon)
	emblema.Transparency = if raridade == "comum" then 0.6 else 0
	m.Parent = personagem
	return m
end

-- com capacete o cabelo some (atravessava o casco); sem capacete volta como era
local function esconderCabelo(personagem: Model, esconder: boolean)
	for _, a in personagem:GetChildren() do
		if not a:IsA("Accessory") then
			continue
		end
		local cabelo = a.AccessoryType == Enum.AccessoryType.Hair or a:FindFirstChild("HairAttachment", true) ~= nil
		local handle = a:FindFirstChild("Handle")
		if cabelo and handle and handle:IsA("BasePart") then
			if esconder and handle:GetAttribute("TranspAntes") == nil then
				handle:SetAttribute("TranspAntes", handle.Transparency)
				handle.Transparency = 1
			elseif not esconder and handle:GetAttribute("TranspAntes") ~= nil then
				handle.Transparency = handle:GetAttribute("TranspAntes")
				handle:SetAttribute("TranspAntes", nil)
			end
		end
	end
end

local function atualizarVisual(player: Player)
	local personagem = player.Character
	if not personagem then
		return
	end
	esconderCabelo(personagem, (player:GetAttribute("Capacete") or 0) > 0)
	for tipo, montar in { Colete = montarColete, Capacete = montarCapacete } do
		local antigo = personagem:FindFirstChild(tipo .. "Visual")
		local pontos = player:GetAttribute(tipo) or 0
		local raridade = player:GetAttribute(tipo .. "Raridade")
		local quer = pontos > 0 and raridade ~= nil
		if antigo and (not quer or antigo:GetAttribute("Raridade") ~= raridade) then
			antigo:Destroy()
			antigo = nil
		end
		if quer and not antigo then
			local m = montar(personagem, raridade)
			if m then
				m:SetAttribute("Raridade", raridade)
			end
		end
	end
end

-- ESTADO ------------------------------------------------------------------------------------------
local function definir(player: Player, tipo: string, pontos: number, raridade: string?)
	if pontos <= 0 or not raridade then
		player:SetAttribute(tipo, 0)
		player:SetAttribute(tipo .. "Max", nil)
		player:SetAttribute(tipo .. "Raridade", nil)
	else
		player:SetAttribute(tipo .. "Raridade", raridade)
		player:SetAttribute(tipo .. "Max", maximo(tipo, raridade))
		player:SetAttribute(tipo, math.min(pontos, maximo(tipo, raridade)))
	end
	atualizarVisual(player)
end

-- compra: sorteou `raridade`; fica a melhor (a que já usa, se ainda tiver pontos) e enche os pontos.
-- devolve a raridade que ficou e se melhorou
function Protecao.equipar(player: Player, tipo: string, raridade: string): (string, boolean)
	local atual = if (player:GetAttribute(tipo) or 0) > 0 then player:GetAttribute(tipo .. "Raridade") else nil
	local fica = if ordem(raridade) > ordem(atual) then raridade else atual :: string
	definir(player, tipo, maximo(tipo, fica), fica)
	return fica, fica ~= atual
end

function Protecao.perder(player: Player)
	for tipo in TIPOS do
		definir(player, tipo, 0, nil)
	end
end

function Protecao.carregar(player: Player, salvo)
	if typeof(salvo) ~= "table" then
		return
	end
	for tipo in TIPOS do
		local s = salvo[tipo]
		if typeof(s) == "table" and typeof(s.pontos) == "number" and typeof(s.raridade) == "string" and Config.Raridades[s.raridade] then
			definir(player, tipo, s.pontos, s.raridade)
		end
	end
end

local function aoPersonagem(player: Player, personagem: Model)
	local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
	personagem:WaitForChild("Head", 10)
	personagem:WaitForChild("UpperTorso", 10)
	-- a cabeça é trocada quando o avatar carrega: refaz o visual
	personagem.ChildAdded:Connect(function(c)
		if c:IsA("Accessory") then
			task.defer(atualizarVisual, player) -- cabelo novo (barbearia/estilo): esconde se tiver capacete
		elseif c.Name == "Head" or c.Name == "UpperTorso" then
			task.defer(function()
				for _, nome in { "ColeteVisual", "CapaceteVisual" } do
					local v = personagem:FindFirstChild(nome)
					if v then
						v:Destroy()
					end
				end
				atualizarVisual(player)
			end)
		end
	end)
	atualizarVisual(player)
	if hum then
		hum.Died:Connect(function()
			-- morrer = perde colete e capacete (o boneco sendo removido ao sair do jogo também dispara Died)
			task.delay(0.3, function()
				local protegido = (player:GetAttribute("InventarioProtegidoAte") or 0) > os.time() -- produto de Robux
				if player.Parent ~= nil and hum.Health <= 0 and not protegido then
					Protecao.perder(player)
				end
			end)
		end)
	end
end

function Protecao.iniciar()
	Dados.registrar("Protecao", function(player: Player)
		local r = {}
		for tipo in TIPOS do
			local pontos = player:GetAttribute(tipo) or 0
			local raridade = player:GetAttribute(tipo .. "Raridade")
			if pontos > 0 and raridade then
				r[tipo] = { pontos = math.floor(pontos), raridade = raridade }
			end
		end
		return r
	end)
	local function ligar(player: Player)
		player.CharacterAdded:Connect(function(p)
			aoPersonagem(player, p)
		end)
		if player.Character then
			task.spawn(aoPersonagem, player, player.Character)
		end
		-- pontos acabaram (tiros): some do boneco
		for tipo in TIPOS do
			player:GetAttributeChangedSignal(tipo):Connect(function()
				if (player:GetAttribute(tipo) or 0) <= 0 and player:GetAttribute(tipo .. "Raridade") then
					definir(player, tipo, 0, nil)
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(ligar)
	for _, p in Players:GetPlayers() do
		ligar(p)
	end
end

return Protecao
