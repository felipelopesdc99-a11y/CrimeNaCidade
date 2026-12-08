--[[
	PROCURADOS E RECOMPENSA PELA CABEÇA (04/12/2026, pedido do Felipe: "quem mata muito vai ficando procurado e
	tem recompensa pela cabeça"). Números em Config.Recompensas.
	- Cada jogador abatido conta 1 abate para quem matou (o mesmo alvo de novo dentro de `repetido` s não conta,
	  e matar um procurado é caçar recompensa: também não conta).
	- Com `abates` suficientes o jogador vira PROCURADO (1 a 5 estrelas) e a cabeça dele passa a valer dinheiro.
	- Quem matar um procurado leva a recompensa no BANCO (membro da mesma facção não leva) e o procurado zera.
	- Sem matar ninguém, a cada `esfria` segundos (online) perde 1 abate.
	- Atributos no jogador (todos os clientes veem): Estrelas (0..5), Recompensa ($), AbatesProcurado.
	- Fica salvo (Dados "Recompensa"): sair do jogo não limpa a ficha.
	- Quadro "MAIS PROCURADOS" (top 10 do servidor) na frente da delegacia; o app 🎯 Procurados do celular lista
	  todos os procurados do servidor (lê os atributos, sem remote).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Dados = require(ServerScriptService.Servicos.Dados)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local Recompensas = {}

local abates: { [Player]: number } = {}
local ultimoAbate: { [Player]: number } = {} -- os.clock() do último abate que contou (para esfriar)
local pares: { [string]: number } = {} -- "assassino:vitima" -> os.clock() (o mesmo alvo seguido não conta)

local function estrelasDe(n: number): number
	local e = 0
	for i, minimo in Config.Recompensas.estrelas do
		if n >= minimo then
			e = i
		end
	end
	return e
end

-- recompensa = soma do valor de cada abate desde que virou procurado (cada abate vale mais com mais estrelas)
local function recompensaDe(n: number): number
	local R = Config.Recompensas
	local total = 0
	for k = R.estrelas[1], n do
		total += R.base + R.porAbate * estrelasDe(k)
	end
	return math.min(total, R.maximo)
end

local function atualizar(player: Player, avisar: boolean)
	local n = abates[player] or 0
	local antes = player:GetAttribute("Estrelas") or 0
	local e = estrelasDe(n)
	local valor = if e > 0 then recompensaDe(n) else 0
	player:SetAttribute("AbatesProcurado", n)
	player:SetAttribute("Estrelas", e)
	player:SetAttribute("Recompensa", valor)
	if avisar and e > antes then
		Remotes.notificarTodos(("🎯 %s agora é PROCURADO %s · recompensa %s"):format(
			NomeJogador.de(player), string.rep("⭐", e), "$" .. valor), Remotes.Cores.Vermelho)
	end
end

local function mesmaFaccao(a: Player, b: Player): boolean
	local fa, fb = a:GetAttribute("FaccaoId"), b:GetAttribute("FaccaoId")
	return fa ~= nil and fa ~= "" and fa == fb
end

-- alguém morreu (assassino = quem deu o último dano, pode ser nil)
local function aoMorrer(vitima: Player, assassino: Player?)
	local valor = vitima:GetAttribute("Recompensa") or 0
	local eraProcurado = (vitima:GetAttribute("Estrelas") or 0) > 0
	if assassino and assassino ~= vitima and assassino.Parent then
		if eraProcurado and valor > 0 then
			if mesmaFaccao(assassino, vitima) then
				Remotes.notificar(assassino, "Recompensa não paga: ele é da sua facção", Remotes.Cores.Vermelho)
			else
				valor = Config.ganhoVip(assassino, valor) -- VIP ganha 50% a mais
				Dados.addDinheiro(assassino, valor)
				Remotes.notificarTodos(("💰 %s pegou a recompensa de $%d pela cabeça de %s"):format(
					NomeJogador.de(assassino), valor, NomeJogador.de(vitima)), Remotes.Cores.Amarelo)
			end
		elseif not eraProcurado then
			local chave = assassino.UserId .. ":" .. vitima.UserId
			local agora = os.clock()
			if not pares[chave] or agora - pares[chave] > Config.Recompensas.repetido then
				pares[chave] = agora
				abates[assassino] = (abates[assassino] or 0) + 1
				ultimoAbate[assassino] = agora
				atualizar(assassino, true)
			end
		end
	end
	-- quem morre perde a ficha (com ou sem recompensa paga)
	if (abates[vitima] or 0) > 0 then
		abates[vitima] = 0
		atualizar(vitima, false)
		if eraProcurado then
			Remotes.notificar(vitima, "Você morreu: sua ficha de procurado foi limpa", Remotes.Cores.Azul)
		end
	end
end

local function aoPersonagem(player: Player, personagem: Model)
	local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then
		return
	end
	hum.Died:Connect(function()
		-- o boneco sendo removido ao sair do jogo também dispara Died: só conta morte de verdade
		if hum.Health > 0 or player.Parent == nil then
			return
		end
		local id = hum:GetAttribute("UltimoAtacante")
		aoMorrer(player, id and Players:GetPlayerByUserId(id) or nil)
	end)
end

-- chamado pelo Times ao entrar (salvo = o que estava no DataStore)
function Recompensas.carregar(player: Player, salvo)
	abates[player] = if typeof(salvo) == "table" and typeof(salvo.abates) == "number" then math.max(0, math.floor(salvo.abates)) else 0
	ultimoAbate[player] = os.clock()
	atualizar(player, false)
end

-- lista dos procurados deste servidor, do maior para o menor
function Recompensas.lista(): { { player: Player, estrelas: number, valor: number } }
	local l = {}
	for _, p in Players:GetPlayers() do
		local e = p:GetAttribute("Estrelas") or 0
		if e > 0 then
			table.insert(l, { player = p, estrelas = e, valor = p:GetAttribute("Recompensa") or 0 })
		end
	end
	table.sort(l, function(a, b)
		return a.valor > b.valor
	end)
	return l
end

-- QUADRO "MAIS PROCURADOS" na frente da delegacia ---------------------------------------------------
local linhasQuadro = {}

local function montarQuadro()
	local Q = Config.Recompensas.quadro
	local delegacia = workspace:FindFirstChild("Delegacia")
	if not delegacia then
		warn("[Recompensas] Workspace.Delegacia não encontrada: sem quadro de procurados")
		return
	end
	-- frente = do fundo para a fachada (a casca antiga continua lá, invisível)
	local fachada = delegacia:FindFirstChild("Fachada", true)
	local fundo = delegacia:FindFirstChild("ParedeFundo", true)
	local centro = delegacia:GetPivot().Position
	local frente = Vector3.new(0, 0, -1)
	local base = centro
	if fachada and fachada:IsA("BasePart") then
		base = fachada.Position
		local ref = if fundo and fundo:IsA("BasePart") then fundo.Position else centro
		local d = (base - ref) * Vector3.new(1, 0, 1)
		if d.Magnitude > 0.5 then
			frente = d.Unit
		end
	end
	local pos = base + frente * Q.afastar
	-- chão por raio de cima
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { delegacia }
	local r = workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
	local chao = if r then r.Position.Y else 0
	pos = Vector3.new(pos.X, chao, pos.Z) + frente:Cross(Vector3.yAxis) * Q.lado

	local modelo = Instance.new("Model")
	modelo.Name = "QuadroProcurados"
	local olhar = CFrame.lookAt(Vector3.zero, frente) -- −Z do quadro = para a rua
	local function peca(nome: string, tamanho: Vector3, rel: CFrame, cor: Color3, material: Enum.Material?)
		local p = Instance.new("Part")
		p.Name = nome
		p.Anchored = true
		p.Size = tamanho
		p.Color = cor
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(pos) * olhar * rel
		p.Parent = modelo
		return p
	end
	local W, H = Q.largura, Q.altura
	local alto = Q.alturaDoChao
	for _, x in { -W / 2 + 0.6, W / 2 - 0.6 } do
		peca("Poste", Vector3.new(0.6, alto + H, 0.6), CFrame.new(x, (alto + H) / 2, 0.5), Color3.fromRGB(40, 40, 46), Enum.Material.Metal)
	end
	local painel = peca("Painel", Vector3.new(W, H, 0.5), CFrame.new(0, alto + H / 2, 0), Color3.fromRGB(28, 30, 40))
	peca("Moldura", Vector3.new(W + 0.6, H + 0.6, 0.3), CFrame.new(0, alto + H / 2, 0.3), Color3.fromRGB(150, 110, 40), Enum.Material.Metal)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = painel
	local titulo = Instance.new("TextLabel")
	titulo.Size = UDim2.new(1, 0, 0.17, 0)
	titulo.BackgroundColor3 = Color3.fromRGB(170, 30, 30)
	titulo.BorderSizePixel = 0
	titulo.Font = Enum.Font.GothamBlack
	titulo.TextScaled = true
	titulo.TextColor3 = Color3.new(1, 1, 1)
	titulo.Text = "🎯 MAIS PROCURADOS · DELEGACIA"
	titulo.Parent = gui
	for i = 1, 10 do
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0.96, 0, 0.075, 0)
		l.Position = UDim2.new(0.02, 0, 0.19 + (i - 1) * 0.08, 0)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = if i <= 3 then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(230, 232, 240)
		l.Text = ""
		l.Parent = gui
		linhasQuadro[i] = l
	end
	modelo.Parent = delegacia
end

local function atualizarQuadro()
	if #linhasQuadro == 0 then
		return
	end
	local l = Recompensas.lista()
	for i = 1, 10 do
		local e = l[i]
		if e then
			linhasQuadro[i].Text = ("%d. %s  %s  ·  $%d"):format(i, string.rep("⭐", e.estrelas), NomeJogador.de(e.player), e.valor)
		elseif i == 1 then
			linhasQuadro[i].Text = "Ninguém procurado neste servidor"
		else
			linhasQuadro[i].Text = ""
		end
	end
end

function Recompensas.iniciar()
	Dados.registrar("Recompensa", function(player)
		return { abates = abates[player] or 0 }
	end)
	local function aoJogador(player: Player)
		player.CharacterAdded:Connect(function(c)
			aoPersonagem(player, c)
		end)
		if player.Character then
			task.spawn(aoPersonagem, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(aoJogador)
	for _, p in Players:GetPlayers() do
		aoJogador(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- depois do salvamento
			abates[player] = nil
			ultimoAbate[player] = nil
		end)
	end)

	task.spawn(function()
		local ok, erro = pcall(montarQuadro)
		if not ok then
			warn("[Recompensas] quadro: " .. tostring(erro))
		end
		while true do
			-- esfria: sem matar ninguém, perde 1 abate a cada `esfria` s
			local agora = os.clock()
			for player, n in abates do
				if n > 0 and agora - (ultimoAbate[player] or agora) >= Config.Recompensas.esfria then
					abates[player] = n - 1
					ultimoAbate[player] = agora
					atualizar(player, false)
				end
			end
			for chave, t in pares do
				if agora - t > Config.Recompensas.repetido then
					pares[chave] = nil
				end
			end
			atualizarQuadro()
			task.wait(3)
		end
	end)
end

return Recompensas
