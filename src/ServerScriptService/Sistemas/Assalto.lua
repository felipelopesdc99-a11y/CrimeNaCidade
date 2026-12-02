-- Assalto ao cofre do banco e entrega no esconderijo
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Alertas = require(ServerScriptService.Servicos.Alertas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local Assalto = {}
local assaltando = {}

local function criarPrompt(parte: BasePart, acao: string, objeto: string, segurar: number)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = acao
	prompt.ObjectText = objeto
	prompt.HoldDuration = segurar
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parte
	return prompt
end

local function iniciarCofre(cofre: BasePart)
	cofre:SetAttribute("Estoque", Config.Assalto.estoqueCofre)
	local prompt = criarPrompt(cofre, "Assaltar o cofre", "", 2)
	local reabastecendo = false

	local function atualizarTexto()
		prompt.ObjectText = ("Cofre do Banco — $%d"):format(cofre:GetAttribute("Estoque"))
	end
	cofre:GetAttributeChangedSignal("Estoque"):Connect(atualizarTexto)
	atualizarTexto()

	local function talvezReabastecer()
		if cofre:GetAttribute("Estoque") > 0 or reabastecendo then
			return
		end
		reabastecendo = true
		task.delay(Config.Assalto.recargaCofre, function()
			cofre:SetAttribute("Estoque", Config.Assalto.estoqueCofre)
			reabastecendo = false
			Remotes.notificarTodos("💰 O cofre do banco foi reabastecido.", Remotes.Cores.Amarelo)
		end)
	end

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" then
			Remotes.notificar(player, "Só ladrões podem assaltar.", Remotes.Cores.Vermelho)
			return
		end
		if assaltando[player] then
			return
		end
		if not Armas.armaNaMao(player) then
			Remotes.notificar(player, "🔫 Para assaltar o banco você precisa estar segurando uma arma de fogo.", Remotes.Cores.Vermelho)
			return
		end
		if cofre:GetAttribute("Estoque") <= 0 then
			Remotes.notificar(player, "O cofre está vazio. Volte mais tarde.", Remotes.Cores.Vermelho)
			return
		end
		if Estado.getBolsa(player) >= Personagem.maxBolsa(player) then
			Remotes.notificar(player, "Sua bolsa está cheia! Leve ao esconderijo.", Remotes.Cores.Amarelo)
			return
		end

		assaltando[player] = true
		Estado.encerrarProtecao(player)
		Estado.marcarProcurado(player)
		Remotes.notificar(player, "Enchendo a bolsa... fique perto do cofre!", Remotes.Cores.Amarelo)
		-- o alarme avisa o SERVIDOR INTEIRO (faixa vermelha + marcador no mapa)
		Alertas.disparar("Banco", "BANCO", "Alguém está esvaziando o cofre!", cofre.Position, 30)

		task.spawn(function()
			while assaltando[player] do
				task.wait(1)
				local personagem = player.Character
				local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
				local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
				if not player.Parent or not raiz or not hum or hum.Health <= 0 or Estado.time(player) ~= "Ladroes" then
					break
				end
				if (raiz.Position - cofre.Position).Magnitude > Config.Assalto.distanciaMax then
					Remotes.notificar(player, "Você se afastou do cofre.", Remotes.Cores.Vermelho)
					break
				end
				local estoque = cofre:GetAttribute("Estoque")
				local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
				local valor = math.min(Config.Assalto.valorPorSegundo, estoque, espaco)
				if valor <= 0 then
					local msg = if espaco <= 0 then "Bolsa cheia! Corra para o esconderijo!" else "Cofre vazio! Fuja!"
					Remotes.notificar(player, msg, Remotes.Cores.Amarelo)
					break
				end
				Estado.setBolsa(player, Estado.getBolsa(player) + valor)
				Ranking.ganho(player, valor)
				Estado.marcarProcurado(player)
				Personagem.ganhar(player, Config.Personagem.xp.bancoPorSegundo)
				Missoes.registrar(player, "banco", valor)
				cofre:SetAttribute("Estoque", estoque - valor)
			end
			assaltando[player] = nil
			talvezReabastecer()
		end)
	end)
end

-- ESCONDERIJO = cofre PRECÁRIO do dinheiro SUJO. Guardado aqui ele não cai se você morrer,
-- mas os RATOS comem uma parte de tempos em tempos (Config.Esconderijo),
-- e continua sujo: para ir ao banco, tem que lavar (lava-jato, lavanderia, clube).
local function iniciarEsconderijo(ponto: BasePart)
	local perc = math.floor(Config.Esconderijo.perdaRatos * 100 + 0.5)
	local minutos = Config.Esconderijo.intervaloRatos // 60
	local guardar = criarPrompt(ponto, "Guardar dinheiro sujo", ("Cofre precário 🐀 (-%d%% a cada %d min)"):format(perc, minutos), 1)
	guardar.UIOffset = Vector2.new(0, 40)
	guardar.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" then
			return
		end
		local bolsa = Estado.getBolsa(player)
		if bolsa <= 0 then
			Remotes.notificar(player, "Você não está carregando dinheiro sujo.", Remotes.Cores.Amarelo)
			return
		end
		Estado.setBolsa(player, 0)
		player:SetAttribute("SujoGuardado", (player:GetAttribute("SujoGuardado") or 0) + bolsa)
		Remotes.notificar(player, ("$%d guardados. 🐀 Cuidado: os ratos comem %d%% a cada %d minutos!"):format(bolsa, perc, minutos), Remotes.Cores.Amarelo)
		task.spawn(Dados.salvar, player)
	end)

	local pegar = criarPrompt(ponto, "Pegar dinheiro sujo", "Cofre precário 🐀", 1)
	pegar.KeyboardKeyCode = Enum.KeyCode.F
	pegar.GamepadKeyCode = Enum.KeyCode.ButtonY
	pegar.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" then
			return
		end
		local guardado = player:GetAttribute("SujoGuardado") or 0
		local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
		local valor = math.min(guardado, espaco)
		if valor <= 0 then
			Remotes.notificar(player, if guardado <= 0 then "O cofre do esconderijo está vazio." else "Sua bolsa está cheia.", Remotes.Cores.Amarelo)
			return
		end
		player:SetAttribute("SujoGuardado", guardado - valor)
		Estado.setBolsa(player, Estado.getBolsa(player) + valor)
		Remotes.notificar(player, ("Pegou $%d sujos do esconderijo. Cuidado no caminho!"):format(valor), Remotes.Cores.Amarelo)
		task.spawn(Dados.salvar, player)
	end)
end

-- os ratos comem uma parte do dinheiro guardado de cada jogador online
local function ratos()
	while true do
		task.wait(Config.Esconderijo.intervaloRatos)
		for _, p in Players:GetPlayers() do
			local guardado = p:GetAttribute("SujoGuardado") or 0
			if guardado > 0 then
				local comido = math.max(1, math.floor(guardado * Config.Esconderijo.perdaRatos))
				p:SetAttribute("SujoGuardado", guardado - comido)
				Remotes.notificar(p, ("🐀 Os ratos comeram $%d do seu esconderijo! Restam $%d."):format(comido, guardado - comido), Remotes.Cores.Vermelho)
			end
		end
	end
end

function Assalto.iniciar()
	task.spawn(ratos)
	Players.PlayerRemoving:Connect(function(p)
		assaltando[p] = nil
	end)

	local cofre = workspace:FindFirstChild("CofreBanco", true)
	if cofre and cofre:IsA("BasePart") then
		iniciarCofre(cofre)
	else
		warn("[Assalto] Peça 'CofreBanco' não encontrada no mapa")
	end

	local ponto = workspace:FindFirstChild("PontoEsconderijo", true)
	if ponto and ponto:IsA("BasePart") then
		iniciarEsconderijo(ponto)
	else
		warn("[Assalto] Peça 'PontoEsconderijo' não encontrada no mapa")
	end
end

return Assalto
