--[[
	VISUAL DO PERSONAGEM (Config.Visual)
	- O jogador escolhe no menu inicial (ou no app 👕 Estilo): corpo, tom de pele, cabelo, rosto,
	  camisa (ou tatuagem) e calça, e na aba Estilo: casaco/moletom, boné/gorro/durag/capuz/máscara,
	  óculos/bandana e corrente — ou "usar meu avatar do Roblox".
	- A escolha é salva (Dados "Visual") e o boneco nasce com ela (Visual.carregarPersonagem, usado pelo Times).
	- Prévia: o servidor monta o boneco e coloca em PlayerGui > PreviaVisual (só aquele jogador vê); o menu
	  copia para a ViewportFrame. (ApplyDescription e CreateHumanoidModelFromDescription só rodam no servidor.)
	RemoteFunction "Visual": ("pegar") · ("previa", escolha) · ("salvar", escolha) · ("cortar", escolha)
- CABELO: quem já tem visual salvo só troca o cabelo na BARBEARIA (Sistemas/Barbearia.lua preenche Visual.corte);
  o "salvar" mantém o cabelo antigo. Na primeira vez (personagem novo) o cabelo é livre.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local V = Config.Visual
local Visual = {}

-- preenchido pela Barbearia: { preco = n, pode = function(player) -> (ok, motivo), feito = function(player) }
Visual.corte = nil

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
		genero = if typeof(e.genero) == "string" and V.corpos[e.genero] then e.genero else "Homem",
		pele = indice(e.pele, V.peles),
		cabelo = indice(e.cabelo, V.cabelos),
		rosto = indice(e.rosto, V.rostos),
		camisa = indice(e.camisa, V.camisas),
		calca = indice(e.calca, V.calcas),
		casaco = indice(e.casaco, V.casacos),
		chapeu = indice(e.chapeu, V.chapeus),
		face = indice(e.face, V.faces),
		pescoco = indice(e.pescoco, V.pescocos),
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
	local chapeu = V.chapeus[e.chapeu]
	local casaco = V.casacos[e.casaco]
	local cabelo = V.cabelos[e.cabelo].id
	if chapeu.escondeCabelo or casaco.escondeCabelo then
		cabelo = 0 -- capuz, máscara e durag: o cabelo atravessava
	end
	d.HairAccessory = if cabelo > 0 then tostring(cabelo) else ""
	d.HatAccessory = if chapeu.id > 0 then tostring(chapeu.id) else ""
	d.FaceAccessory = if V.faces[e.face].id > 0 then tostring(V.faces[e.face].id) else ""
	d.NeckAccessory = if V.pescocos[e.pescoco].id > 0 then tostring(V.pescocos[e.pescoco].id) else ""
	d.Head = V.rostos[e.rosto].id -- cabeça já com rosto
	d.Shirt = V.camisas[e.camisa].id
	d.Pants = V.calcas[e.calca].id
	if casaco.id > 0 then
		-- roupa 3D (layered) por cima da camisa
		d:SetAccessories({
			{ AssetId = casaco.id, AccessoryType = Enum.AccessoryType[casaco.tipo], IsLayered = true, Order = 5 },
		}, false)
	end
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

-- Onde a prévia é montada por um instante: longe da cidade, no alto (ninguém vê).
-- Cabelos 3D (com WrapLayer) e roupas 3D só se encaixam no corpo quando o boneco está no Workspace;
-- montado fora dele, o cabelo ficava ~2 studs abaixo da cabeça na prévia.
local LUGAR_PREVIA = CFrame.new(0, 3000, 0)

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
	for _, d in modelo:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy() -- sem scripts (o modelo vai para a PlayerGui)
		end
	end
	local raiz = modelo:FindFirstChild("HumanoidRootPart")
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum then
		modelo:Destroy()
		return false
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	raiz.Anchored = true
	modelo:PivotTo(LUGAR_PREVIA)
	modelo.Parent = workspace -- a Roblox encaixa cabelo e acessórios no corpo
	for _ = 1, 6 do
		RunService.Heartbeat:Wait()
	end
	if minha ~= versaoPrevia[player] or not player.Parent then
		modelo:Destroy()
		return false
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true -- congela do jeito que ficou encaixado
		end
	end
	modelo:PivotTo(CFrame.new(0, 0, 0))
	modelo.Name = "Previa"
	local pasta = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("PreviaVisual")
	if not pasta then
		modelo:Destroy()
		return false
	end
	pasta:ClearAllChildren()
	modelo.Parent = pasta
	return true
end

-- guarda a escolha e, se já está jogando, troca o visual na hora
-- 📸 Flagra: a escolha de quem aparece na foto e o boneco montado a partir dela (para desenhar a foto de novo)
function Visual.escolhaDe(player: Player)
	local e = escolhas[player]
	return if e then table.clone(e) else table.clone(V.padrao)
end

function Visual.modeloDe(e, userId: number): Model?
	e = validar(e)
	if not e then
		return nil
	end
	local ok, modelo = pcall(function()
		local d
		if e.avatar and typeof(userId) == "number" and userId > 0 then
			if avatares[userId] == nil then
				local okA, dA = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
				avatares[userId] = if okA then dA else false
			end
			d = if avatares[userId] then avatares[userId]:Clone() else nil
		end
		if not d then
			local semAvatar = table.clone(e)
			semAvatar.avatar = false -- (sem jogador aqui: o avatar do Roblox vem pelo userId acima)
			d = Visual.descricao(nil :: any, semAvatar)
		end
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	end)
	if not ok or not modelo then
		return nil
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	local raiz = modelo:FindFirstChild("HumanoidRootPart")
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum then
		modelo:Destroy()
		return nil
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	raiz.Anchored = true
	modelo:PivotTo(LUGAR_PREVIA * CFrame.new(math.random(-400, 400), 0, math.random(-400, 400)))
	modelo.Parent = workspace -- cabelo e roupa 3D só encaixam no Workspace (ver a prévia)
	for _ = 1, 6 do
		RunService.Heartbeat:Wait()
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
		end
	end
	modelo.Parent = nil
	modelo:PivotTo(CFrame.new())
	return modelo
end

local function aplicar(player: Player, e)
	escolhas[player] = e
	player:SetAttribute("TemVisual", true)
	-- já está jogando: troca o visual na hora
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		-- arma na mão: guarda antes e pega de volta depois. Trocar de corpo troca a MÃO do boneco e a solda que
		-- prende a arma se perde: a arma caía no chão e sumia (achado na sessão de armas, 04/12/2026)
		local naMao = player.Character:FindFirstChildOfClass("Tool")
		if naMao then
			hum:UnequipTools()
		end
		pcall(function()
			hum:ApplyDescription(Visual.descricao(player, e))
		end)
		if naMao and naMao.Parent == player:FindFirstChildOfClass("Backpack") and hum.Health > 0 then
			hum:EquipTool(naMao)
		end
	end
	task.spawn(Dados.salvar, player)
end

function ACOES.salvar(player: Player, e)
	e = validar(e)
	if not e then
		return false
	end
	local antigo = escolhas[player]
	if antigo then
		e.cabelo = antigo.cabelo -- cabelo só muda na barbearia
	end
	aplicar(player, e)
	return true
end

-- BARBEARIA: troca só o cabelo, cobrando do banco (o mesmo cabelo não cobra)
function ACOES.cortar(player: Player, e)
	local corte = Visual.corte
	if not corte then
		return false, "A barbearia está fechada"
	end
	local novo = validar(e)
	if not novo then
		return false, "Escolha um cabelo"
	end
	local ok, motivo = corte.pode(player)
	if not ok then
		return false, motivo
	end
	local atual = table.clone(escolhas[player] or V.padrao)
	if atual.cabelo == novo.cabelo and not atual.avatar then
		corte.feito(player)
		return true, "Cabelo igual: não cobrou nada"
	end
	if Dados.getDinheiro(player) < corte.preco then
		return false, ("Você precisa de $%d no banco"):format(corte.preco)
	end
	Dados.addDinheiro(player, -corte.preco)
	atual.cabelo = novo.cabelo
	atual.avatar = false -- o corte usa o visual do jogo (sai do avatar do Roblox)
	aplicar(player, atual)
	corte.feito(player)
	local msg = ("Corte novo! -$%d do banco"):format(corte.preco)
	Remotes.notificar(player, "💈 " .. msg, Remotes.Cores.Verde)
	return true, msg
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
