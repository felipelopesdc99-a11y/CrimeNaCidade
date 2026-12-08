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
local Inventario = require(ServerScriptService.Servicos.Inventario)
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

-- COFRE DO BANCO: só abre com uma ESMERILHADEIRA (achada em caixas/baús, 0,1%; é gasta).
-- Corta a porta segurando E (Config.Caixas.banco.tempo) com arma na mão e dá de 2 a 3x um cofre normal, SUJO na bolsa.
local function iniciarCofre(cofre: BasePart)
	local S = Config.Caixas
	cofre:SetAttribute("Estoque", 1) -- 1 = cheio, 0 = vazio (enche de novo em Config.Assalto.recargaCofre)
	local prompt = criarPrompt(cofre, "Cortar o cofre (⚙ esmerilhadeira)", "", S.banco.tempo)
	local minimo = math.floor(S.cofre.valor[1] * S.banco.multiplicador[1])
	local maximo = math.floor(S.cofre.valor[2] * S.banco.multiplicador[2])

	local function atualizarTexto()
		local cheio = cofre:GetAttribute("Estoque") > 0
		prompt.Enabled = cheio
		prompt.ObjectText = if cheio then ("Cofre do Banco — até $%d"):format(maximo) else "Cofre do Banco — vazio"
	end
	cofre:GetAttributeChangedSignal("Estoque"):Connect(atualizarTexto)
	atualizarTexto()

	local function podeCortar(player: Player, avisar: boolean): boolean
		local motivo
		if Estado.time(player) ~= "Ladroes" then
			motivo = "Só ladrões podem assaltar."
		elseif cofre:GetAttribute("Estoque") <= 0 then
			motivo = "O cofre está vazio. Volte mais tarde."
		elseif Inventario.qtd(player, "Esmerilhadeira") <= 0 then
			motivo = "⚙ Você precisa de uma ESMERILHADEIRA. Ache revirando caixas e baús (0,1% de chance)."
		elseif not Armas.armaNaMao(player) then
			motivo = "🔫 Para assaltar o banco você precisa estar segurando uma arma de fogo."
		end
		if motivo and avisar then
			Remotes.notificar(player, motivo, Remotes.Cores.Vermelho)
		end
		return motivo == nil
	end

	-- começou a cortar: alarme para o servidor inteiro
	prompt.PromptButtonHoldBegan:Connect(function(player)
		if podeCortar(player, true) then
			Estado.encerrarProtecao(player)
			Estado.marcarProcurado(player)
			Alertas.disparar("Banco", "BANCO", "Alguém está cortando o cofre do banco!", cofre.Position, 30)
		end
	end)

	prompt.Triggered:Connect(function(player)
		if assaltando[player] or not podeCortar(player, false) then
			return
		end
		if Inventario.tirar(player, "Esmerilhadeira", 1) < 1 then
			return
		end
		assaltando[player] = true
		cofre:SetAttribute("Estoque", 0)
		local valor = Config.ganhoVip(player, math.random(minimo, maximo)) -- VIP ganha 50% a mais
		Estado.setBolsa(player, Estado.getBolsa(player) + valor) -- passa do limite da bolsa: é a bolada do banco
		Ranking.ganho(player, valor)
		Ranking.crime(player, cofre.Position, "banco") -- influência da facção no bairro (Territorios)
		Estado.marcarProcurado(player)
		Personagem.ganhar(player, S.xpCofre * 2)
		Missoes.registrar(player, "banco", valor)
		Remotes.notificar(player, ("💰 COFRE DO BANCO ABERTO! +$%d SUJO na bolsa. Fuja para o esconderijo!"):format(valor), Remotes.Cores.Verde)
		Remotes.notificarTodos("🚨 O cofre do banco foi arrombado!", Remotes.Cores.Vermelho)
		task.spawn(Dados.salvar, player)
		assaltando[player] = nil
		task.delay(Config.Assalto.recargaCofre, function()
			cofre:SetAttribute("Estoque", 1)
			Remotes.notificarTodos("💰 O cofre do banco foi reabastecido.", Remotes.Cores.Amarelo)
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
			if guardado > 0 and not p:GetAttribute("PassSemRatos") then -- passe da loja de Robux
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
