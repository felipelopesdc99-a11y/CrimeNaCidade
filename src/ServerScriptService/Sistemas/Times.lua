-- Times, escolha de lado, spawn, respawn e salário da polícia
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Itens = require(ServerScriptService.Sistemas.Itens)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Recompensas = require(ServerScriptService.Sistemas.Recompensas)
local Protecao = require(ServerScriptService.Sistemas.Protecao)
local Visual = require(ServerScriptService.Sistemas.Visual)
local Acessorios = require(ServerScriptService.Sistemas.Acessorios)
local Imoveis = require(ServerScriptService.Sistemas.Imoveis)
local Dicas = require(ServerScriptService.Sistemas.Dicas)
local Indicacoes = require(ServerScriptService.Sistemas.Indicacoes)
local Tutorial = require(ServerScriptService.Sistemas.Tutorial)
local IdiomaJogador = require(ServerScriptService.Sistemas.IdiomaJogador)
local NomeRP = require(ServerScriptService.Sistemas.NomeRP)
local LojaRobux = require(ServerScriptService.Sistemas.LojaRobux)

local Times = {}
Times.objetos = {}

function Times.criar()
	for chave, info in Config.Times do
		local t = Teams:FindFirstChild(info.nome) or Instance.new("Team")
		t.Name = info.nome
		t.TeamColor = BrickColor.new(info.cor)
		t.AutoAssignable = false
		t.Parent = Teams
		Times.objetos[chave] = t

		local spawn = workspace:FindFirstChild(info.spawn, true)
		if spawn and spawn:IsA("SpawnLocation") then
			spawn.TeamColor = t.TeamColor
			spawn.Neutral = false
			spawn.AllowTeamChangeOnTouch = false
			spawn.Duration = if chave == "Presos" then 0 else 5
		else
			warn("[Times] SpawnLocation não encontrado no mapa:", info.spawn)
		end
	end

	local usados = {}
	for _, info in Config.Times do
		usados[info.spawn] = true
	end
	for _, obj in workspace:GetDescendants() do
		if obj:IsA("SpawnLocation") and not usados[obj.Name] then
			obj.Enabled = false
		end
	end
end

function Times.contar(chave: string): number
	return #Times.objetos[chave]:GetPlayers()
end

function Times.definir(player: Player, chave: string)
	player.Team = Times.objetos[chave]
	Visual.carregarPersonagem(player) -- nasce com o visual escolhido no menu
end

local function aoPersonagem(player: Player, personagem: Model)
	local humanoid = personagem:WaitForChild("Humanoid") :: Humanoid
	-- velocidade e pulo de base já no servidor (o Cliente/Movimento ajusta correr/agachar/nível a cada quadro)
	local M = Config.Movimento
	humanoid.WalkSpeed = M.velocidadeNormal
	humanoid.UseJumpPower = true
	humanoid.JumpPower = math.sqrt(2 * workspace.Gravity * M.pulo.gravidade * M.pulo.altura)
	-- (colete/capacete: somem ao morrer, em Protecao.lua; ao entrar no jogo voltam os salvos)
	Inventario.enviar(player) -- garante que a tela do inventário está em dia
	if Estado.time(player) ~= "Presos" then
		Estado.aoNascer(player) -- liga a proteção de 5 min na primeira vez
	end
	Armas.darFerramentas(player)
	Personagem.aplicarVida(player) -- vida máxima com o bônus do nível

	humanoid.Died:Connect(function()
		-- só conta como morte de verdade (o boneco sendo removido ao sair do jogo também dispara "Died")
		if humanoid.Health <= 0 and player.Parent ~= nil then
			local raiz = personagem:FindFirstChild("HumanoidRootPart")
			Itens.aoMorrer(player, raiz and raiz.Position) -- tudo que carregava vira saque no chão
			-- XP para quem abateu
			local id = humanoid:GetAttribute("UltimoAtacante")
			local assassino = id and Players:GetPlayerByUserId(id)
			if assassino and assassino ~= player then
				Personagem.ganhar(assassino, Config.Personagem.xp.abate)
				Missoes.registrar(assassino, "abate", 1)
				Ranking.abate(assassino, player)
				Remotes.notificar(assassino, ("Abateu %s! +%d XP"):format(NomeJogador.de(player), Config.Personagem.xp.abate), Remotes.Cores.Amarelo)
			end
		end
		task.delay(Config.TempoRespawn, function()
			-- só renasce se ninguém já trocou o personagem (ex.: foi preso)
			if player.Parent and player.Character == personagem then
				Visual.carregarPersonagem(player)
			end
		end)
	end)
end

local function aoEntrar(player: Player)
	player.DevEnableMouseLock = false -- Shift é correr, não o "Shift Lock" do Roblox
	player:SetAttribute("Bolsa", 0)
	player:SetAttribute("Procurado", false)
	player.CharacterAdded:Connect(function(c)
		aoPersonagem(player, c)
	end)
	local salvo = Dados.carregar(player)
	if not Dados.pronto(player) then
		return -- saiu enquanto carregava ou foi tirado (a Roblox não entregou o save)
	end
	Inventario.criar(player, salvo and salvo.Inventario)
	Habilidades.carregar(player, salvo and salvo.Habilidades)
	Personagem.carregar(player, salvo and salvo.Personagem)
	Missoes.carregar(player, salvo and salvo.Missoes)
	Veiculos.carregar(player, salvo and salvo.Veiculos)
	Ranking.carregar(player, salvo and salvo.Stats)
	Recompensas.carregar(player, salvo and salvo.Recompensa) -- ficha de procurado
	Protecao.carregar(player, salvo and salvo.Protecao) -- colete e capacete que estava usando
	Faccoes.carregar(player, salvo and salvo.Faccao)
	Visual.carregar(player, salvo and salvo.Visual)
	Dicas.carregar(player, salvo and salvo.Dicas) -- dicas do primeiro dia (atirar sem mirar...)
	Acessorios.carregar(player, salvo and salvo.Acessorios)
	Imoveis.carregar(player, salvo and salvo.Imovel) -- casa/mansão do Bairro Nobre (nasce nela)
	Indicacoes.carregar(player, salvo) -- código de amigo / convite (sem esperar o DataStore)
	LojaRobux.carregarRecibos(player, salvo and salvo.RecibosLoja) -- cópia dos recibos de Robux (nunca entrega 2x)
	IdiomaJogador.carregar(player, salvo and salvo.Idioma) -- idioma escolhido no celular (pt/en/es)
	NomeRP.carregar(player, salvo and salvo.NomeRP) -- nome escolhido no jogo
	Tutorial.carregar(player, salvo and salvo.Tutorial, salvo ~= nil) -- 🎓 tutorial guiado (só para quem é novo)
	Estado.setBolsa(player, (salvo and salvo.Sujo) or 0)
	player:SetAttribute("SujoGuardado", (salvo and salvo.SujoGuardado) or 0)
	Dados.liberar(player) -- tudo carregado: pode salvar e nascer
end

function Times.iniciar()
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		task.spawn(aoEntrar, p)
	end

	-- Por enquanto só existem criminosos: o botão "Jogar" coloca o jogador no time e faz ele nascer.
	-- (A polícia entra no futuro como NPCs.)
	local esperando = {}
	Remotes.EscolherTime.OnServerEvent:Connect(function(player)
		if Estado.time(player) ~= nil or esperando[player] then
			return -- já está jogando (ou esperando o save carregar)
		end
		-- só nasce depois que o progresso dele carregou (senão nasceria sem nada e poderia gravar por cima)
		if not player:GetAttribute("DadosProntos") then
			esperando[player] = true
			local t = os.clock()
			while player.Parent and not player:GetAttribute("DadosProntos") and os.clock() - t < 90 do
				task.wait(0.25)
			end
			esperando[player] = nil
			if not player.Parent or not player:GetAttribute("DadosProntos") or Estado.time(player) ~= nil then
				return
			end
		end
		Remotes.EscolherTime:FireClient(player, true)
		Times.definir(player, "Ladroes")
	end)
end

return Times
