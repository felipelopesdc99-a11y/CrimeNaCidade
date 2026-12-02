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

-- quanto do caminho até o nível máximo já foi feito: 0 no nível 1, 1 no nível máximo
function Niveis.progresso(nivel: number): number
	if P.maxNivel <= 1 then
		return 0
	end
	return math.clamp((nivel - 1) / (P.maxNivel - 1), 0, 1)
end

-- bônus de um atributo num nível ("vida", "energia", "folego", "velocidade", "carga")
-- ex.: vida no nível 100 -> 1.0 (+100%); velocidade no nível 100 -> 0.25 (+25%)
function Niveis.bonusNivel(nivel: number, atributo: string?): number
	local maximo = P.bonusNoMaximo[atributo or "vida"] or 0
	return Niveis.progresso(nivel) * maximo
end

-- multiplicador de um atributo para o jogador (nível 1 -> 1.0)
function Niveis.fator(player: Player, atributo: string): number
	return 1 + Niveis.bonusNivel(player:GetAttribute("NivelPersonagem") or 1, atributo)
end

return Niveis
