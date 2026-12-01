--[[
	HABILIDADES DOS TRABALHOS (XP e nível por trabalho, salvo no DataStore)
	Atributos no jogador (a tela lê daqui): Nivel_<Trabalho>, XP_<Trabalho>, XPProx_<Trabalho>
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)

local Habilidades = {}
local xp = {}

local function publicar(player: Player)
	local t = xp[player]
	if not t then
		return
	end
	for trabalho in Config.Habilidades.nomes do
		local nivel, dentro, proximo = Niveis.calcular(t[trabalho] or 0)
		player:SetAttribute("Nivel_" .. trabalho, nivel)
		player:SetAttribute("XP_" .. trabalho, dentro)
		player:SetAttribute("XPProx_" .. trabalho, proximo)
	end
end

function Habilidades.carregar(player: Player, salvo)
	local t = {}
	for trabalho in Config.Habilidades.nomes do
		local v = salvo and salvo[trabalho]
		t[trabalho] = if typeof(v) == "number" and v >= 0 then math.floor(v) else 0
	end
	xp[player] = t
	publicar(player)
end

function Habilidades.nivel(player: Player, trabalho: string): number
	local t = xp[player]
	return (Niveis.calcular(t and t[trabalho] or 0))
end

-- dá XP; devolve o novo nível se subiu (senão nil)
function Habilidades.ganhar(player: Player, trabalho: string, quantidade: number): number?
	local t = xp[player]
	if not t then
		return nil
	end
	local antes = Habilidades.nivel(player, trabalho)
	t[trabalho] = (t[trabalho] or 0) + quantidade
	publicar(player)
	local depois = Habilidades.nivel(player, trabalho)
	return if depois > antes then depois else nil
end

function Habilidades.exportar(player: Player)
	return xp[player] and table.clone(xp[player]) or nil
end

function Habilidades.remover(player: Player)
	xp[player] = nil
end

return Habilidades
