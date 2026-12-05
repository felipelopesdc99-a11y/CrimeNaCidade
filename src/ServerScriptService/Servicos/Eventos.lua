--[[
	EVENTOS DO JOGADOR (ponte simples entre sistemas, sem um precisar do outro).
	Eventos.disparar(player, nome, quantidade) — trabalho, boneco (acertou boneco de treino), caixa (revirou caixa/baú),
	e tudo que passa por Missoes.registrar (compraArma, vitrine, venda, lavagem, banco, abate).
	Eventos.ouvir(funcao(player, nome, quantidade)) — o Tutorial escuta aqui.
]]
local Eventos = {}
local ouvintes = {}

function Eventos.ouvir(f)
	table.insert(ouvintes, f)
end

function Eventos.disparar(player: Player, nome: string, quantidade: number?)
	for _, f in ouvintes do
		task.spawn(f, player, nome, quantidade or 1)
	end
end

return Eventos
