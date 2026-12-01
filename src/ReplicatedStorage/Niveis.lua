-- Contas de nível das habilidades (usado pelo servidor e pela tela do jogador)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local H = Config.Habilidades

local Niveis = {}

-- XP necessário para sair do nível n e ir para o n+1
function Niveis.xpParaSubir(n: number): number
	return H.xpBase + H.xpCrescimento * (n - 1)
end

-- XP total -> nível, XP dentro do nível, XP que falta no nível
function Niveis.calcular(xpTotal: number): (number, number, number)
	local nivel, resto = 1, xpTotal
	while nivel < H.maxNivel and resto >= Niveis.xpParaSubir(nivel) do
		resto -= Niveis.xpParaSubir(nivel)
		nivel += 1
	end
	if nivel >= H.maxNivel then
		return H.maxNivel, 0, 0
	end
	return nivel, resto, Niveis.xpParaSubir(nivel)
end

function Niveis.bonusPagamento(nivel: number): number
	return 1 + (nivel - 1) * H.bonusPagamentoPorNivel
end

function Niveis.fatorTempo(nivel: number): number
	return math.max(H.tempoMinimo, 1 - (nivel - 1) * H.reducaoTempoPorNivel)
end

-- NÍVEL DO PERSONAGEM ---------------------------------------------------
local P = Config.Personagem

function Niveis.xpPersonagemParaSubir(n: number): number
	return P.xpBase + P.xpCrescimento * (n - 1)
end

-- XP total -> nível, XP dentro do nível, XP que falta no nível
function Niveis.personagem(xpTotal: number): (number, number, number)
	local nivel, resto = 1, xpTotal
	while nivel < P.maxNivel and resto >= Niveis.xpPersonagemParaSubir(nivel) do
		resto -= Niveis.xpPersonagemParaSubir(nivel)
		nivel += 1
	end
	if nivel >= P.maxNivel then
		return P.maxNivel, 0, 0
	end
	return nivel, resto, Niveis.xpPersonagemParaSubir(nivel)
end

-- pontos colocados num atributo (lido do atributo do jogador, que o servidor publica)
function Niveis.pontos(player: Player, atributo: string): number
	return player:GetAttribute("Ponto_" .. atributo) or 0
end

-- bônus total de um atributo (pontos x valor por ponto)
function Niveis.bonus(player: Player, atributo: string): number
	return Niveis.pontos(player, atributo) * P.atributos[atributo].porPonto
end

return Niveis
