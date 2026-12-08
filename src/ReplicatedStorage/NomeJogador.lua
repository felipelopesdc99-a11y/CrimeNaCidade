-- Nome que aparece no jogo (08/12/2026, Felipe: "libera para escolher um nome ingame").
-- O jogador escolhe na tela de entrada / 👕 Estilo (Sistemas/NomeRP.lua filtra e salva no atributo "NomeRP").
-- Sem nome escolhido = o nome de exibição do Roblox. Use NomeJogador.de(player) em tudo que mostra o nome.
local NomeJogador = {}

function NomeJogador.de(player: Player?): string
	if not player then
		return "?"
	end
	local n = player:GetAttribute("NomeRP")
	if type(n) == "string" and n ~= "" then
		return n
	end
	return player.DisplayName
end

return NomeJogador
