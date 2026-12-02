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

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Estado = require(ServerScriptService.Servicos.Estado)

local Armas = {}
local ultimoTiro = setmetatable({}, { __mode = "k" })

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
	return tool
end

-- Monta a Tool a partir do modelo 3D (ServerStorage > Armas > info.modelo): um Handle invisível na mão
-- e a malha soldada nele, virada com o cano para a frente (-Z) e o "Cano" (Attachment) na ponta.
local function montarDoModelo3D(nome: string): Tool?
	local info = Config.Armas[nome]
	local pasta = ServerStorage:FindFirstChild("Armas")
	local fonte = info and info.modelo and pasta and pasta:FindFirstChild(info.modelo)
	if not fonte then
		return nil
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
	-- 2) modelo 3D importado (ServerStorage > Armas), indicado em Config.Armas[nome].modelo
	return montarDoModelo3D(nome)
end

function Armas.criarArma(nome: string): Tool
	local info = Config.Armas[nome]
	local tool = obterModelo(nome) or criarPlaceholder(nome, info.cor)
	tool.Name = nome
	tool.CanBeDropped = false
	tool.ToolTip = nome
	tool:SetAttribute("Arma", nome)
	tool:SetAttribute("Municao", info.pente)
	tool:SetAttribute("Recarregando", false)
	return tool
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
		Armas.criarArma(item.nome).Parent = backpack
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
	Armas.criarArma(nome).Parent = backpack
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
	-- não existe civil: polícia pode atirar em qualquer ladrão fora da proteção,
	-- e ladrão x ladrão é permitido (roubar a bolsa do outro!)
	return true
end

local function aplicarDano(atacante: Player, humanoid: Humanoid, dano: number)
	if humanoid.Health <= 0 or humanoid:GetAttribute("NPC") then
		return -- vendedores/atendentes (NPCs) não levam dano
	end
	local alvo = Players:GetPlayerFromCharacter(humanoid.Parent)
	if not Armas.podeDanificar(atacante, alvo) then
		return
	end

	if alvo then
		local colete = Estado.getColete(alvo)
		if colete > 0 then
			local absorvido = math.min(colete, dano * Config.Colete.absorcao)
			Estado.setColete(alvo, colete - absorvido)
			dano -= absorvido
		end
		if Estado.time(atacante) == "Ladroes" and Estado.time(alvo) == "Policia" then
			Estado.marcarProcurado(atacante)
		end
	end

	humanoid:SetAttribute("UltimoAtacante", atacante.UserId)
	humanoid:TakeDamage(dano) -- respeita o ForceField de spawn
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
local function socar(player: Player)
	local personagem = player.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 or Estado.time(player) ~= "Ladroes" then
		return
	end
	if personagem:FindFirstChildOfClass("Tool") then
		return -- com arma na mão não soca
	end
	local agora = os.clock()
	if ultimoSoco[player] and agora - ultimoSoco[player] < Config.Soco.intervalo * 0.8 then
		return
	end
	ultimoSoco[player] = agora

	-- animação para todo mundo ver (alterna as mãos)
	local mao = if personagem:GetAttribute("SocoMao") == "Direita" then "Esquerda" else "Direita"
	personagem:SetAttribute("SocoMao", mao)
	personagem:SetAttribute("SocoEm", workspace:GetServerTimeNow())

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personagem }
	local area = raiz.CFrame * CFrame.new(0, 0.5, -Config.Soco.alcance / 2 - 0.5)
	local partes = workspace:GetPartBoundsInBox(area, Vector3.new(4, 5, Config.Soco.alcance), params)
	local atingidos = {}
	for _, p in partes do
		local modelo = p:FindFirstAncestorOfClass("Model")
		local alvo = modelo and modelo:FindFirstChildOfClass("Humanoid")
		if alvo and not atingidos[alvo] and alvo.Health > 0 then
			atingidos[alvo] = true
			local antes = alvo.Health
			aplicarDano(player, alvo, Config.Soco.dano)
			if alvo.Health < antes then
				Estado.encerrarProtecao(player)
				local raizAlvo = modelo:FindFirstChild("HumanoidRootPart")
				if raizAlvo and not raizAlvo.Anchored then
					raizAlvo:ApplyImpulse(raiz.CFrame.LookVector * Config.Soco.empurrao * raizAlvo.AssemblyMass)
				end
			end
		end
	end
end

function Armas.iniciar()
	Remotes.Socar.OnServerEvent:Connect(socar)
	Remotes.Disparar.OnServerEvent:Connect(function(player, tool, origem, direcoes)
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
		if not humanoid or humanoid.Health <= 0 or not cabeca then
			return
		end
		if tool:GetAttribute("Recarregando") then
			return
		end
		local municao = tool:GetAttribute("Municao") or 0
		if municao <= 0 then
			return
		end
		local agora = os.clock()
		local ultimo = ultimoTiro[tool]
		if ultimo and agora - ultimo < info.cadencia * 0.8 then
			return -- 20% de tolerância para lag
		end
		if (origem - cabeca.Position).Magnitude > 8 then
			return -- origem do tiro longe demais do personagem
		end

		ultimoTiro[tool] = agora
		tool:SetAttribute("Municao", municao - 1)
		if Estado.encerrarProtecao(player) then
			Remotes.notificar(player, "Você atirou: sua proteção acabou.", Remotes.Cores.Amarelo)
		end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { personagem }

		local acertos = {}
		for i, dir in direcoes do
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.5 then
				dir = dir.Unit
				local fim = origem + dir * info.alcance
				local resultado = workspace:Raycast(origem, dir * info.alcance, params)
				if resultado then
					fim = resultado.Position
					local modelo = resultado.Instance:FindFirstAncestorOfClass("Model")
					local hum = modelo and modelo:FindFirstChildOfClass("Humanoid")
					if hum then
						local dano = info.dano
						-- queda de dano: depois de metade do alcance, cai até 50%
						local dist = (resultado.Position - origem).Magnitude
						local meio = info.alcance * 0.5
						if dist > meio then
							dano *= 1 - 0.5 * ((dist - meio) / meio)
						end
						if resultado.Instance.Name == "Head" then
							dano *= info.multCabeca
						end
						aplicarDano(player, hum, dano)
					end
				end
				acertos[i] = fim
			end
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
		if atual >= info.pente then
			return
		end
		-- pega as balas da munição do inventário
		local pegou = Inventario.tirar(player, info.municao, info.pente - atual)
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
