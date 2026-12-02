--[[
	ZONAS SEGURAS (Config.ZonasSeguras): loja de armas, delegacia, prisão, concessionária e pesqueiro.
	- A área de cada uma é a caixa do prédio no Workspace + margem (recalculada a cada 10 s, porque
	  a concessionária e o pesqueiro são montados por código depois que o servidor liga).
	- ZonasSeguras.bloqueia(atacante, vitima): true se um dos dois estiver numa zona segura → sem dano.
	  Usado em Armas.aplicarDano (tiro e soco).
	- O jogador ganha o atributo "ZonaSegura" (nome do lugar) enquanto está dentro: o cliente mostra o aviso.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local ZonasSeguras = {}
local zonas = {} -- { nome, cf, tam }
local avisado = {} -- [Player] = os.clock() do último aviso de "zona segura"

local function recalcular()
	local novas = {}
	local margem = Config.ZonasSeguras.margem
	for _, z in Config.ZonasSeguras.lugares do
		local obj = workspace:FindFirstChild(z.alvo)
		local cf, tam = nil, nil
		if obj and obj:IsA("Model") then
			cf, tam = obj:GetBoundingBox()
		elseif obj and obj:IsA("BasePart") then
			cf, tam = obj.CFrame, obj.Size
		end
		if cf then
			table.insert(novas, { nome = z.nome, cf = cf, tam = tam + Vector3.new(2 * margem, 0, 2 * margem) })
		end
	end
	zonas = novas
end

-- devolve o nome da zona segura onde a posição está (ou nil)
function ZonasSeguras.em(pos: Vector3): string?
	for _, z in zonas do
		local rel = z.cf:PointToObjectSpace(pos)
		if math.abs(rel.X) <= z.tam.X / 2 and math.abs(rel.Z) <= z.tam.Z / 2 and rel.Y <= z.tam.Y / 2 + 12 and rel.Y >= -z.tam.Y / 2 - 6 then
			return z.nome
		end
	end
	return nil
end

function ZonasSeguras.doJogador(player: Player?): string?
	local raiz = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return raiz and ZonasSeguras.em(raiz.Position)
end

-- true = este dano entre jogadores não pode acontecer (um dos dois está numa zona segura)
function ZonasSeguras.bloqueia(atacante: Player?, vitima: Player?): boolean
	if not atacante or not vitima or atacante == vitima then
		return false
	end
	local zona = ZonasSeguras.doJogador(atacante) or ZonasSeguras.doJogador(vitima)
	if zona then
		if not avisado[atacante] or os.clock() - avisado[atacante] > 3 then
			avisado[atacante] = os.clock()
			Remotes.notificar(atacante, ("🛡 %s é zona segura: sem dano entre jogadores aqui."):format(zona), Remotes.Cores.Amarelo)
		end
		return true
	end
	return false
end

function ZonasSeguras.iniciar()
	recalcular()
	task.spawn(function()
		local passos = 0
		while true do
			task.wait(0.5)
			passos += 1
			if passos % 20 == 0 then
				recalcular()
			end
			for _, p in Players:GetPlayers() do
				local zona = ZonasSeguras.doJogador(p)
				if p:GetAttribute("ZonaSegura") ~= zona then
					p:SetAttribute("ZonaSegura", zona)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		avisado[p] = nil
	end)
end

return ZonasSeguras
