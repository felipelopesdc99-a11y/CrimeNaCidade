--[[
	TRABALHOS HONESTOS (dinheiro inicial, vai direto para o banco)
	- POSTO: pegue a mangueira numa bomba e abasteça o carro que ficar destacado.
	- RESTAURANTE: cozinhe no fogão e sirva a mesa que ficar destacada.
	O objetivo atual fica no atributo "Objetivo" do jogador; o cliente destaca a peça certa.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Niveis = require(ReplicatedStorage.Niveis)

local Trabalhos = {}
local ultimoPagamento = {}

local function achar(nome: string): BasePart?
	local p = workspace:FindFirstChild(nome, true)
	if p and p:IsA("BasePart") then
		return p
	end
	warn("[Trabalhos] Peça não encontrada no mapa:", nome)
	return nil
end

local ALTURA_BOTAO = 3 -- studs acima do chão onde fica o botão E dos trabalhos

local function criarPrompt(parte: BasePart, acao: string, objeto: string, segurar: number, soObjetivo: boolean, trabalho: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = acao
	prompt.ObjectText = objeto
	prompt.HoldDuration = segurar
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	if soObjetivo then
		prompt:SetAttribute("SoObjetivo", true) -- só aparece para quem tem esta peça como objetivo
	end
	-- o cliente encurta o tempo de segurar E conforme o nível do jogador neste trabalho
	prompt:SetAttribute("Trabalho", trabalho)
	prompt:SetAttribute("TempoBase", segurar)
	-- o botão fica a ALTURA_BOTAO do chão embaixo da peça (altura do peito), não no meio dela: a peça da bomba
	-- flutua alta e o botão ficava acima da cabeça, fora da tela (Felipe 09/12/2026)
	-- (o raio sai do meio da peça e passa por dentro do enfeite em volta, ex.: as pecinhas da bomba de verdade:
	-- só vale como chão o terreno ou uma peça GRANDE — piso — na base da peça ou abaixo dela)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar = { parte }
	local base = parte.Position.Y - parte.Size.Y / 2
	local function ehChao(r: RaycastResult): boolean
		if r.Position.Y > base + 0.05 then
			return false
		end
		local p = r.Instance
		if p:IsA("Terrain") then
			return true
		end
		local t = (p :: BasePart).Size
		local lados = { t.X, t.Y, t.Z }
		table.sort(lados)
		return lados[2] >= 6 -- os dois lados maiores com 6 studs ou mais
	end
	local r
	for _ = 1, 25 do
		params.FilterDescendantsInstances = ignorar
		r = workspace:Raycast(parte.Position, Vector3.new(0, -60, 0), params)
		if not r or ehChao(r) then
			break
		end
		table.insert(ignorar, r.Instance)
	end
	if r and ehChao(r) then
		local ponto = Instance.new("Attachment")
		ponto.Name = "PontoBotao"
		ponto.Parent = parte -- antes de dar a posição (WorldPosition sem pai vira posição local)
		ponto.WorldPosition = Vector3.new(parte.Position.X, r.Position.Y + ALTURA_BOTAO, parte.Position.Z)
		prompt.Parent = ponto
	else
		prompt.Parent = parte
	end
	return prompt
end

local function definirObjetivo(player: Player, parte: string?, texto: string?)
	player:SetAttribute("Objetivo", parte)
	player:SetAttribute("ObjetivoTexto", texto)
end

local function chance(valor: number): boolean
	return valor > 0 and math.random() < valor
end

-- paga a tarefa com os bônus da profissão (nível + marcos de Config.Habilidades.marcos)
local function pagar(player: Player, base: number, trabalho: string)
	local agora = os.clock()
	if ultimoPagamento[player] and agora - ultimoPagamento[player] < 2 then
		return
	end
	ultimoPagamento[player] = agora
	local H = Config.Habilidades
	local nivel = Habilidades.nivel(player, trabalho)
	local valor = math.floor(base * Niveis.bonusPagamento(nivel) + 0.5)
	local extras = {}
	-- POSTO: cliente rico paga 3x
	if chance(Niveis.bonusProfissao(trabalho, "rico", nivel)) then
		valor *= H.ricoMultiplicador
		table.insert(extras, ("🏎 cliente rico (x%d)"):format(H.ricoMultiplicador))
	end
	-- gorjeta: +50% do que a tarefa pagou
	if chance(Niveis.bonusProfissao(trabalho, "gorjeta", nivel)) then
		local gorjeta = math.max(1, math.floor(valor * H.gorjetaValor + 0.5))
		valor += gorjeta
		table.insert(extras, ("💵 gorjeta +$%d"):format(gorjeta))
	end
	-- brindes que vão para a mochila
	if chance(Niveis.bonusProfissao(trabalho, "brinde", nivel)) then
		Inventario.adicionar(player, "Energetico", 1)
		table.insert(extras, "🥤 ganhou um Energético")
	end
	if chance(Niveis.bonusProfissao(trabalho, "pratoExtra", nivel)) then
		Inventario.adicionar(player, "Marmita", 1)
		table.insert(extras, "🍱 levou uma Marmita")
	end
	valor = Config.ganhoVip(player, valor) -- VIP ganha 50% a mais
	Dados.addDinheiro(player, valor)
	Ranking.ganho(player, valor)
	local nome = H.nomes[trabalho]
	Remotes.notificar(player, ("+$%d no banco · %s nv %d · +%d XP"):format(valor, nome, nivel, H.xpPorTarefa), Remotes.Cores.Verde)
	if #extras > 0 then
		Remotes.notificar(player, table.concat(extras, " · "), Remotes.Cores.Amarelo)
	end

	Personagem.ganhar(player, Config.Personagem.xp.trabalho)
	Missoes.registrar(player, "trabalho", 1)
	Habilidades.ganhar(player, trabalho, H.xpPorTarefa) -- subir de nível: o cliente mostra o aviso (TrabalhoCliente)
end

local function sortear(lista: { string }): string
	return lista[math.random(1, #lista)]
end

local function iniciarPosto()
	local cfg = Config.Trabalhos.Posto
	local carros = {}
	for _, nome in { "CarroPosto1", "CarroPosto2" } do
		local carro = achar(nome)
		if carro then
			table.insert(carros, nome)
			local prompt = criarPrompt(carro, "Abastecer", "Carro do cliente", cfg.tempoAbastecer, true, "Posto")
			prompt.Triggered:Connect(function(player)
				if player:GetAttribute("Objetivo") ~= nome then
					return
				end
				definirObjetivo(player, nil, nil)
				pagar(player, cfg.pagamento, "Posto")
			end)
		end
	end
	for _, nome in { "Bomba1", "Bomba2" } do
		local bomba = achar(nome)
		if bomba and #carros > 0 then
			local prompt = criarPrompt(bomba, "Pegar a mangueira", "Trabalhar no posto", 0.5, false, "Posto")
			prompt.Triggered:Connect(function(player)
				definirObjetivo(player, sortear(carros), "⛽ Abasteça o carro destacado")
			end)
		end
	end
end

local function iniciarRestaurante()
	local cfg = Config.Trabalhos.Restaurante
	local mesas = {}
	for i = 1, 4 do
		local nome = "Mesa" .. i
		local mesa = achar(nome)
		if mesa then
			table.insert(mesas, nome)
			local prompt = criarPrompt(mesa, "Servir o prato", "Mesa " .. i, cfg.tempoServir, true, "Restaurante")
			prompt.Triggered:Connect(function(player)
				if player:GetAttribute("Objetivo") ~= nome then
					return
				end
				definirObjetivo(player, nil, nil)
				pagar(player, cfg.pagamento, "Restaurante")
			end)
		end
	end
	local fogao = achar("Fogao")
	if fogao and #mesas > 0 then
		local prompt = criarPrompt(fogao, "Cozinhar", "Trabalhar no restaurante", cfg.tempoCozinhar, false, "Restaurante")
		prompt.Triggered:Connect(function(player)
			definirObjetivo(player, sortear(mesas), "🍽 Leve o prato até a mesa destacada")
		end)
	end
end

function Trabalhos.iniciar()
	Players.PlayerRemoving:Connect(function(p)
		ultimoPagamento[p] = nil
	end)
	iniciarPosto()
	iniciarRestaurante()
end

return Trabalhos
