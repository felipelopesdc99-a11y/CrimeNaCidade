-- Estado temporário do jogador: bolsa de dinheiro, procurado, colete, time
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)

local Estado = {}
local ultimoCrime = {}

-- Retorna "Policia", "Ladroes", "Presos" ou nil
function Estado.time(player: Player): string?
	local t = player.Team
	if not t then
		return nil
	end
	for chave, info in Config.Times do
		if info.nome == t.Name then
			return chave
		end
	end
	return nil
end

function Estado.getBolsa(player: Player): number
	return player:GetAttribute("Bolsa") or 0
end

function Estado.setBolsa(player: Player, valor: number)
	player:SetAttribute("Bolsa", math.max(0, math.floor(valor)))
end

function Estado.isProcurado(player: Player): boolean
	return player:GetAttribute("Procurado") == true
end

function Estado.marcarProcurado(player: Player)
	ultimoCrime[player] = os.clock()
	player:SetAttribute("Procurado", true)
end

-- Zera bolsa e procurado (morte, prisão, troca de time)
function Estado.limpar(player: Player)
	player:SetAttribute("Procurado", false)
	Estado.setBolsa(player, 0)
	ultimoCrime[player] = nil
end

function Estado.getColete(player: Player): number
	return player:GetAttribute("Colete") or 0
end

function Estado.setColete(player: Player, valor: number)
	player:SetAttribute("Colete", math.max(0, valor))
end

-- PROTEÇÃO INICIAL ------------------------------------------------------

function Estado.protegido(player: Player): boolean
	local ate = player:GetAttribute("ProtegidoAte")
	return ate ~= nil and workspace:GetServerTimeNow() < ate
end

local function tirarEscudo(player: Player)
	local personagem = player.Character
	local escudo = personagem and personagem:FindFirstChild("EscudoProtecao")
	if escudo then
		escudo:Destroy()
	end
end

local function porEscudo(player: Player)
	local personagem = player.Character
	if not personagem or personagem:FindFirstChild("EscudoProtecao") then
		return
	end
	local escudo = Instance.new("ForceField")
	escudo.Name = "EscudoProtecao"
	escudo.Visible = false -- no lugar do brilho do Roblox: contorno azul no boneco (todo mundo vê)
	escudo.Parent = personagem
	local contorno = Instance.new("Highlight")
	contorno.Name = "ContornoProtecao"
	contorno.FillTransparency = 0.85
	contorno.FillColor = Config.Combate.corProtecao
	contorno.OutlineColor = Config.Combate.corProtecao
	contorno.OutlineTransparency = 0
	contorno.DepthMode = Enum.HighlightDepthMode.Occluded
	contorno.Adornee = personagem
	contorno.Parent = escudo -- some junto com o escudo
	local restante = player:GetAttribute("ProtegidoAte") - workspace:GetServerTimeNow()
	task.delay(restante, function()
		if not Estado.protegido(player) then
			escudo:Destroy()
		end
	end)
end

-- Chamado a cada vez que o personagem nasce
function Estado.aoNascer(player: Player)
	if not player:GetAttribute("ProtecaoUsada") then
		player:SetAttribute("ProtecaoUsada", true)
		player:SetAttribute("ProtegidoAte", workspace:GetServerTimeNow() + Config.Protecao.duracao)
	end
	if Estado.protegido(player) then
		porEscudo(player)
	end
end

-- Atirar, assaltar ou algemar encerra a proteção na hora
function Estado.encerrarProtecao(player: Player): boolean
	if not Estado.protegido(player) then
		return false
	end
	player:SetAttribute("ProtegidoAte", nil)
	tirarEscudo(player)
	return true
end

function Estado.iniciar()
	Players.PlayerRemoving:Connect(function(p)
		ultimoCrime[p] = nil
	end)

	-- tira o "procurado" de quem ficou um tempo sem cometer crime e sem bolsa
	task.spawn(function()
		while true do
			task.wait(5)
			for p, t in ultimoCrime do
				if os.clock() - t > Config.Procurado.duracao and Estado.getBolsa(p) == 0 then
					p:SetAttribute("Procurado", false)
					ultimoCrime[p] = nil
				end
			end
		end
	end)
end

return Estado
