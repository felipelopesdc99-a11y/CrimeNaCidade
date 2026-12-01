-- Algemas e cadeia
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Times = require(ServerScriptService.Sistemas.Times)

local Prisao = {}

function Prisao.prender(policial: Player, ladrao: Player)
	local bolsa = Estado.getBolsa(ladrao)
	local premio = math.max(Config.Prisao.recompensaMin, math.floor(bolsa * Config.Prisao.porcentagemBolsa))
	Dados.addDinheiro(policial, premio)
	Remotes.notificar(policial, ("Você prendeu %s! +$%d"):format(ladrao.DisplayName, premio), Remotes.Cores.Azul)
	Remotes.notificar(ladrao, ("Você foi preso! %d segundos de cadeia."):format(Config.Prisao.tempo), Remotes.Cores.Vermelho)

	Estado.limpar(ladrao)
	ladrao:SetAttribute("SolturaEm", workspace:GetServerTimeNow() + Config.Prisao.tempo)
	Times.definir(ladrao, "Presos")

	task.delay(Config.Prisao.tempo, function()
		if ladrao.Parent and Estado.time(ladrao) == "Presos" then
			ladrao:SetAttribute("SolturaEm", nil)
			Remotes.notificar(ladrao, "Você foi solto. Tente não ser pego de novo!", Remotes.Cores.Verde)
			Times.definir(ladrao, "Ladroes")
		end
	end)
end

local function alvoValido(policialRaiz: BasePart, modelo: Model?): Player?
	if not modelo then
		return nil
	end
	local alvo = Players:GetPlayerFromCharacter(modelo)
	if not alvo or Estado.time(alvo) ~= "Ladroes" or Estado.protegido(alvo) then
		return nil
	end
	local raiz = modelo:FindFirstChild("HumanoidRootPart")
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 then
		return nil
	end
	if (raiz.Position - policialRaiz.Position).Magnitude > Config.Prisao.distanciaAlgemar then
		return nil
	end
	return alvo
end

function Prisao.iniciar()
	Remotes.Prender.OnServerEvent:Connect(function(player, alvoParte)
		if Estado.time(player) ~= "Policia" then
			return
		end
		local personagem = player.Character
		local tool = personagem and personagem:FindFirstChildOfClass("Tool")
		local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
		if not tool or not tool:GetAttribute("Algemas") or not raiz then
			return
		end

		-- 1) tenta quem o jogador clicou
		local alvo = nil
		if typeof(alvoParte) == "Instance" then
			alvo = alvoValido(raiz, alvoParte:FindFirstAncestorOfClass("Model"))
		end
		-- 2) senão, pega o ladrão procurado mais perto (bom pro celular)
		if not alvo then
			local menor = math.huge
			for _, p in Players:GetPlayers() do
				local candidato = p.Character and alvoValido(raiz, p.Character)
				if candidato then
					local d = (p.Character.HumanoidRootPart.Position - raiz.Position).Magnitude
					if d < menor then
						menor = d
						alvo = candidato
					end
				end
			end
		end

		if alvo then
			Estado.encerrarProtecao(player)
			Prisao.prender(player, alvo)
		else
			Remotes.notificar(player, "Nenhum criminoso sem proteção perto o bastante.", Remotes.Cores.Amarelo)
		end
	end)
end

return Prisao
