--[[
	LAVAGEM DE DINHEIRO — o único jeito de dinheiro sujo virar dinheiro do BANCO.
	Locais: lava-jato (rápido, taxa alta), lavanderia (médio), clube noturno (lento, taxa baixa).
	Fique perto do balcão: a cada segundo uma parte da bolsa é lavada, desconta a taxa e vai pro banco.
	Sair de perto, morrer ou a bolsa esvaziar para a lavagem (o que já foi lavado fica no banco).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)

local Lavagem = {}
local lavando = {}

local function iniciarLocal(id: string, info, balcao: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Lavar dinheiro sujo"
	prompt.ObjectText = ("%s · taxa %d%%"):format(info.nome, math.floor(info.taxa * 100 + 0.5))
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = balcao

	prompt.Triggered:Connect(function(player)
		if Estado.time(player) ~= "Ladroes" or lavando[player] then
			return
		end
		if Estado.getBolsa(player) <= 0 then
			Remotes.notificar(player, "Você não tem dinheiro sujo na bolsa.", Remotes.Cores.Amarelo)
			return
		end
		lavando[player] = true
		player:SetAttribute("ObjetivoTexto", ("🧼 Lavando no %s... fique perto do balcão"):format(info.nome))

		task.spawn(function()
			local lavadoSujo, lavadoLimpo = 0, 0
			while lavando[player] do
				task.wait(1)
				local personagem = player.Character
				local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
				local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
				if not player.Parent or not raiz or not hum or hum.Health <= 0 then
					break
				end
				if (raiz.Position - balcao.Position).Magnitude > Config.Lavagem.distanciaMax then
					Remotes.notificar(player, "Você saiu de perto: a lavagem parou.", Remotes.Cores.Vermelho)
					break
				end
				local sujo = Estado.getBolsa(player)
				local parte = math.min(info.porSegundo, sujo)
				if parte <= 0 then
					break
				end
				local limpo = math.floor(parte * (1 - info.taxa))
				Estado.setBolsa(player, sujo - parte)
				Dados.addDinheiro(player, limpo)
				lavadoSujo += parte
				lavadoLimpo += limpo
			end
			lavando[player] = nil
			if player.Parent then
				player:SetAttribute("ObjetivoTexto", nil)
				if lavadoSujo > 0 then
					Personagem.ganhar(player, (lavadoSujo // 100) * Config.Personagem.xp.lavagemPor100)
					Missoes.registrar(player, "lavagem", lavadoSujo)
					Remotes.notificar(player, ("🧼 Lavou $%d sujos → $%d no banco (taxa do %s)"):format(lavadoSujo, lavadoLimpo, info.nome), Remotes.Cores.Verde)
					task.spawn(Dados.salvar, player)
				end
			end
		end)
	end)
end

function Lavagem.iniciar()
	Players.PlayerRemoving:Connect(function(p)
		lavando[p] = nil
	end)
	for id, info in Config.Lavagem.locais do
		local balcao = workspace:FindFirstChild("Lavagem_" .. id, true)
		if balcao and balcao:IsA("BasePart") then
			iniciarLocal(id, info, balcao)
		else
			warn("[Lavagem] Balcão não encontrado no mapa: Lavagem_" .. id)
		end
	end
end

return Lavagem
