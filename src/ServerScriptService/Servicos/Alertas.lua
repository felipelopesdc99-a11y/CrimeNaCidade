--[[
	ALERTAS DE ASSALTO — avisam o servidor inteiro.
	Qualquer roubo novo só precisa chamar:
	    Alertas.disparar("Joalheria", "JOALHERIA", "Alguém está quebrando as vitrines!", posicao)
	Cada local tem um intervalo mínimo entre alertas (para não virar spam).
	O cliente mostra uma faixa vermelha no topo e um marcador 🚨 no local, com a distância.
]]
local ServerScriptService = game:GetService("ServerScriptService")
local Remotes = require(ServerScriptService.Servicos.Remotes)

local Alertas = {}
local ultimo = {}

local INTERVALO_PADRAO = 45 -- segundos entre alertas do mesmo local
local DURACAO_MARCADOR = 60 -- segundos que o marcador fica no mapa

function Alertas.disparar(id: string, titulo: string, texto: string, posicao: Vector3, intervalo: number?)
	local agora = os.clock()
	if ultimo[id] and agora - ultimo[id] < (intervalo or INTERVALO_PADRAO) then
		return false
	end
	ultimo[id] = agora
	Remotes.Alerta:FireAllClients({
		titulo = titulo,
		texto = texto,
		posicao = posicao,
		duracao = DURACAO_MARCADOR,
	})
	return true
end

return Alertas
