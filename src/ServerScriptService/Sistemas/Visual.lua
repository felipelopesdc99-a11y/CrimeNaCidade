--[[
	VISUAL DO PERSONAGEM (Config.Visual)
	- O jogador escolhe no menu inicial (ou no app 👕 Estilo): homem/mulher, tom de pele, cabelo, rosto,
	  camisa e calça — ou "usar meu avatar do Roblox".
	- A escolha é salva (Dados "Visual") e o boneco nasce com ela (Visual.carregarPersonagem, usado pelo Times).
	- Prévia: o servidor monta o boneco e coloca em PlayerGui > PreviaVisual (só aquele jogador vê); o menu
	  copia para a ViewportFrame. (ApplyDescription e CreateHumanoidModelFromDescription só rodam no servidor.)
	RemoteFunction "Visual": ("pegar") · ("previa", escolha) · ("salvar", escolha)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local V = Config.Visual
local Visual = {}

local escolhas = {} -- [Player] = escolha validada
local versaoPrevia = {} -- [Player] = número do último pedido de prévia (pedidos velhos são descartados)
local avatares = {} -- [userId] = HumanoidDescription do avatar do Roblox (cache)

-- confere a escolha que veio do cliente (nunca confie no cliente): devolve uma cópia limpa ou nil
local function validar(e)
	if typeof(e) ~= "table" then
		return nil
	end
	local function indice(valor, lista)
		return if typeof(valor) == "number" and lista[valor] ~= nil then math.floor(valor) else 1
	end
	return {
		genero = if e.genero == "Mulher" then "Mulher" else "Homem",
		pele = indice(e.pele, V.peles),
		cabelo = indice(e.cabelo, V.cabelos),
		rosto = indice(e.rosto, V.rostos),
		camisa = indice(e.camisa, V.camisas),
		calca = indice(e.calca, V.calcas),
		avatar = e.avatar == true,
	}
end

local function avatarDoRoblox(player: Player): HumanoidDescription?
	if avatares[player.UserId] == nil then
		local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, player.UserId)
		avatares[player.UserId] = if ok then d else false
	end
	local d = avatares[player.UserId]
	return if d then d:Clone() else nil
end

function Visual.descricao(player: Player, e): HumanoidDescription
	if e.avatar then
		local d = avatarDoRoblox(player)
		if d then
			return d
		end
	end
	local d = Instance.new("HumanoidDescription")
	local corpo = V.corpos[e.genero]
	d.Torso, d.RightArm, d.LeftArm = corpo.Torso, corpo.RightArm, corpo.LeftArm
	d.LeftLeg, d.RightLeg = corpo.LeftLeg, corpo.RightLeg
	local pele = V.peles[e.pele]
	d.HeadColor, d.TorsoColor = pele, pele
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = pele, pele, pele, pele
	local cabelo = V.cabelos[e.cabelo].id
	d.HairAccessory = if cabelo > 0 then tostring(cabelo) else ""
	d.Head = V.rostos[e.rosto].id -- cabeça já com rosto
	d.Shirt = V.camisas[e.camisa].id
	d.Pants = V.calcas[e.calca].id
	return d
end

-- faz o boneco nascer com o visual escolhido (no lugar de player:LoadCharacter())
function Visual.carregarPersonagem(player: Player)
	local e = escolhas[player]
	if e then
		local ok, erro = pcall(function()
			player:LoadCharacterWithHumanoidDescription(Visual.descricao(player, e))
		end)
		if ok then
			return
		end
		warn("[Visual] Não consegui aplicar o visual, usando o avatar:", erro)
	end
	player:LoadCharacter()
end

function Visual.carregar(player: Player, salvo)
	escolhas[player] = validar(salvo)
	player:SetAttribute("TemVisual", escolhas[player] ~= nil)
	task.spawn(function()
		local pasta = Instance.new("Folder")
		pasta.Name = "PreviaVisual"
		pasta.Parent = player:WaitForChild("PlayerGui")
	end)
end

-- o boneco criado fora do Workspace ainda não teve as peças (cabelo, acessórios) colocadas no lugar
-- pelas juntas; aqui cada peça de acessório é posicionada seguindo a solda dela (Weld)
local function posicionar(modelo: Model)
	-- as partes do corpo (filhas diretas do modelo) já estão no lugar; faltam as dos acessórios
	local feitas = {}
	for _, p in modelo:GetChildren() do
		if p:IsA("BasePart") then
			feitas[p] = true
		end
	end
	local juntas = {}
	for _, j in modelo:GetDescendants() do
		if j:IsA("JointInstance") and j.Part0 and j.Part1 then
			table.insert(juntas, j)
		end
	end
	local mudou = true
	while mudou do
		mudou = false
		for _, j in juntas do
			if feitas[j.Part0] and not feitas[j.Part1] then
				j.Part1.CFrame = j.Part0.CFrame * j.C0 * j.C1:Inverse()
				feitas[j.Part1], mudou = true, true
			elseif feitas[j.Part1] and not feitas[j.Part0] then
				j.Part0.CFrame = j.Part1.CFrame * j.C1 * j.C0:Inverse()
				feitas[j.Part0], mudou = true, true
			end
		end
	end
end

local ACOES = {}

function ACOES.pegar(player: Player)
	local e = escolhas[player]
	return true, if e then table.clone(e) else table.clone(V.padrao)
end

function ACOES.previa(player: Player, e)
	e = validar(e)
	if not e then
		return false
	end
	versaoPrevia[player] = (versaoPrevia[player] or 0) + 1
	local minha = versaoPrevia[player]
	local ok, modelo = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Visual.descricao(player, e), Enum.HumanoidRigType.R15)
	end)
	if not ok or not modelo then
		return false
	end
	if minha ~= versaoPrevia[player] or not player.Parent then
		modelo:Destroy() -- já chegou um pedido mais novo
		return false
	end
	posicionar(modelo)
	for _, d in modelo:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy() -- sem scripts (o modelo vai para a PlayerGui)
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	modelo.Name = "Previa"
	modelo:PivotTo(CFrame.new(0, 0, 0))
	local pasta = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("PreviaVisual")
	if not pasta then
		modelo:Destroy()
		return false
	end
	pasta:ClearAllChildren()
	modelo.Parent = pasta
	return true
end

function ACOES.salvar(player: Player, e)
	e = validar(e)
	if not e then
		return false
	end
	escolhas[player] = e
	player:SetAttribute("TemVisual", true)
	-- já está jogando: troca o visual na hora
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		pcall(function()
			hum:ApplyDescription(Visual.descricao(player, e))
		end)
	end
	task.spawn(Dados.salvar, player)
	return true
end

function Visual.iniciar()
	Dados.registrar("Visual", function(player)
		return escolhas[player]
	end)
	Remotes.Visual.OnServerInvoke = function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if not f then
			return false
		end
		return f(player, arg)
	end
	Players.PlayerRemoving:Connect(function(player)
		versaoPrevia[player] = nil
		avatares[player.UserId] = nil
		task.delay(10, function() -- espera o salvamento ler a escolha
			escolhas[player] = nil
		end)
	end)
end

return Visual
