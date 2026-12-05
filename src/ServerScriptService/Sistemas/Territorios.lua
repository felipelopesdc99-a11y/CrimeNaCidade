--[[
	TERRITÓRIOS (Config.Territorios): facções disputam os 9 bairros da cidade por INFLUÊNCIA.
	- Membro de facção ganha influência para ela no bairro onde está:
	  ficando lá (a cada intervaloPresenca s, vivo e fora de zona segura), cometendo crimes lá
	  (Ranking.crime → aoCrime: caixas, vitrines, cofres, banco), ganhando dinheiro lá (Ranking.ganho → aoGanhar)
	  e abatendo gente lá (Times → Ranking.abate → aoAbate). Quem morre faz a própria facção perder influência.
	- CONTESTAR (pedido do Felipe, 04/12/2026): num bairro que já tem dono, tudo que uma facção RIVAL ganha lá
	  também sai da influência do dono (× `contestacao`). Quando a rival passa o dono, o bairro muda NA HORA.
	- A cada `minuto` s: a influência diminui (decaimento) e a facção dona recebe a `renda` no CAIXA da facção
	  (Faccoes.depositar). O líder saca ou manda para os membros no app 👥 Facção.
	- Cada servidor tem a sua disputa (fica só na memória). O caixa é da facção (DataStore, vale em todos).
	- Estado publicado para os clientes no atributo "Estado" (JSON) da pasta ReplicatedStorage.Territorios:
	  { [bairroId] = { dono = faccaoId?, nome = nome?, cor = índice?, top = { {id, nome, pontos, cor} } } }
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

local T = Config.Territorios
local Territorios = {}

local influencia = {} -- [bairroId] = { [faccaoId] = pontos }
local donos = {} -- [bairroId] = faccaoId
local pasta = nil

for _, b in T.bairros do
	influencia[b.id] = {}
end

-- cor fixa de cada facção (índice em T.cores, tirado do id)
function Territorios.cor(faccaoId: string): number
	local soma = 0
	for i = 1, #faccaoId do
		soma = (soma * 31 + string.byte(faccaoId, i)) % 1000003
	end
	return soma % #T.cores + 1
end

-- id do bairro onde fica a posição (ou nil fora da cidade)
function Territorios.bairroEm(pos: Vector3): string?
	for _, b in T.bairros do
		local a = b.area
		if pos.X >= a[1] and pos.X < a[2] and pos.Z >= a[3] and pos.Z < a[4] then
			return b.id
		end
	end
	return nil
end

local function raiz(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function bairroDe(player: Player): string?
	local r = raiz(player)
	return r and Territorios.bairroEm(r.Position)
end

local decidirDono -- (definida mais abaixo)

local function somar(bairro: string?, faccaoId: string?, pontos: number)
	if not bairro or not faccaoId or pontos == 0 then
		return
	end
	local tabela = influencia[bairro]
	tabela[faccaoId] = math.max(0, (tabela[faccaoId] or 0) + pontos)
	if tabela[faccaoId] < 0.5 then
		tabela[faccaoId] = nil
	end
	-- rival agindo no bairro de outra facção: a influência do dono cai junto
	local dono = donos[bairro]
	if pontos > 0 and dono and dono ~= faccaoId and tabela[dono] then
		local novo = tabela[dono] - pontos * T.contestacao
		tabela[dono] = if novo < 0.5 then nil else novo
	end
	decidirDono(bairro)
end

local function publicar()
	local estado = {}
	for _, b in T.bairros do
		local lista = {}
		for fid, pts in influencia[b.id] do
			table.insert(lista, { id = fid, pontos = pts })
		end
		table.sort(lista, function(x, y)
			return x.pontos > y.pontos
		end)
		local top = {}
		for i = 1, math.min(3, #lista) do
			local fid = lista[i].id
			top[i] = { id = fid, nome = Faccoes.nome(fid) or "?", pontos = math.floor(lista[i].pontos), cor = Territorios.cor(fid) }
		end
		local dono = donos[b.id]
		estado[b.id] = {
			dono = dono,
			nome = dono and (Faccoes.nome(dono) or "?"),
			cor = dono and Territorios.cor(dono),
			top = top,
		}
	end
	pasta:SetAttribute("Estado", HttpService:JSONEncode(estado))
end

local function nomeBairro(id: string): string
	for _, b in T.bairros do
		if b.id == id then
			return b.nome
		end
	end
	return id
end

local function avisarTodos(texto: string, cor)
	for _, p in Players:GetPlayers() do
		Remotes.notificar(p, texto, cor)
	end
end

local function temMembroOnline(faccaoId: string): boolean
	for _, p in Players:GetPlayers() do
		if Faccoes.de(p) == faccaoId then
			return true
		end
	end
	return false
end

-- Muda NA HORA. Bairro sem dono: a facção com mais influência domina quando chega no `minimo`.
-- Bairro com dono: a rival que passar a influência do dono com FOLGA (× margemTomar) e tiver o `minimo` toma o bairro;
-- se a influência do dono zerar, o bairro volta a ficar sem dono (até alguém chegar no mínimo).
function decidirDono(bairro: string)
	local tabela = influencia[bairro]
	local atual = donos[bairro]
	if atual and not tabela[atual] then
		atual = nil
	end
	local melhor, melhorPts = nil, -1
	for fid, pts in tabela do
		if pts > melhorPts or (pts == melhorPts and fid == atual) then
			melhor, melhorPts = fid, pts
		end
	end
	if not atual and melhorPts < T.minimo then
		melhor = nil
	elseif atual and melhor ~= atual and (melhorPts < T.minimo or melhorPts < tabela[atual] * (T.margemTomar or 1)) then
		melhor = atual -- passou o dono, mas ainda sem a folga: o bairro continua com ele
	end
	atual = donos[bairro]
	if melhor ~= atual then
		donos[bairro] = melhor
		if melhor then
			avisarTodos(("🚩 A facção %s dominou o bairro %s!"):format(Faccoes.nome(melhor) or "?", nomeBairro(bairro)), Remotes.Cores.Amarelo)
		elseif atual then
			avisarTodos(("🚩 A facção %s perdeu o bairro %s."):format(Faccoes.nome(atual) or "?", nomeBairro(bairro)), Remotes.Cores.Vermelho)
		end
	end
end

-- a cada `minuto`: decaimento, confere os donos e paga a renda
local function fecharMinuto()
	local pagar = {} -- [faccaoId] = total
	for _, b in T.bairros do
		local tabela = influencia[b.id]
		for fid, pts in tabela do
			local novo = pts * T.decaimento
			tabela[fid] = if novo < 1 then nil else novo
		end
		decidirDono(b.id)
		local melhor = donos[b.id]
		if melhor and (not T.rendaSoComMembro or temMembroOnline(melhor)) then
			pagar[melhor] = (pagar[melhor] or 0) + b.renda
			-- 👑 ranking mundial Reis da Cidade: pontos de domínio (soma de todos os servidores)
			Ranking.dominio(melhor, math.max(1, math.floor(b.renda / (Config.Ranking.reiDivisor or 50))))
		end
	end
	for fid, total in pagar do
		task.spawn(Faccoes.depositar, fid, total)
	end
	publicar()
end

-- a cada intervaloPresenca: membros vivos fora de zona segura ganham influência onde estão
local function contarPresenca()
	for _, p in Players:GetPlayers() do
		local fid = Faccoes.de(p)
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if fid and h and h.Health > 0 and not p:GetAttribute("ZonaSegura") then
			somar(bairroDe(p), fid, T.pontos.presenca)
		end
	end
	publicar()
end

function Territorios.nomeBairro(id: string): string
	return nomeBairro(id)
end

function Territorios.iniciar()
	pasta = ReplicatedStorage:FindFirstChild("Territorios") or Instance.new("Folder")
	pasta.Name = "Territorios"
	pasta.Parent = ReplicatedStorage
	publicar()

	-- dinheiro ganho (crime, trabalho, missão) conta no bairro onde o jogador está
	Ranking.aoGanhar = function(player: Player, valor: number)
		somar(bairroDe(player), Faccoes.de(player), valor * T.pontos.porDolar)
	end
	-- aviso para quem ganhou influência com crime ou abate (a presença não avisa: seria a cada 10 s)
	local function avisarGanho(player: Player, bairro: string?, pontos: number)
		if T.avisoGanho and bairro and pontos > 0 and Faccoes.de(player) then
			Remotes.notificar(player, ("🚩 +%d de influência · %s"):format(pontos, nomeBairro(bairro)), Color3.fromRGB(120, 220, 140))
		end
	end
	-- crime (caixa, vitrine, cofre, banco...): conta no bairro onde aconteceu
	Ranking.aoCrime = function(player: Player, posicao: Vector3?, tipo: string)
		local bairro = if posicao then Territorios.bairroEm(posicao) else bairroDe(player)
		local pontos = T.pontos.crime[tipo] or T.pontos.crime.outro
		somar(bairro, Faccoes.de(player), pontos)
		avisarGanho(player, bairro, pontos)
		publicar()
	end
	-- abate: quem matou ganha no bairro onde a vítima caiu; a facção da vítima perde lá
	Ranking.aoAbate = function(assassino: Player, vitima: Player?)
		local r = vitima and raiz(vitima)
		local bairro = if r then Territorios.bairroEm(r.Position) else bairroDe(assassino)
		local fidA = Faccoes.de(assassino)
		local fidV = vitima and Faccoes.de(vitima)
		if fidA and fidA == fidV then
			return -- matar alguém da própria facção não conta
		end
		somar(bairro, fidA, T.pontos.abate)
		somar(bairro, fidV, -T.pontos.perdaMorte)
		avisarGanho(assassino, bairro, T.pontos.abate)
		publicar()
	end

	task.spawn(function()
		local proximoMinuto = os.clock() + T.minuto
		while true do
			task.wait(T.intervaloPresenca)
			local ok, erro = pcall(contarPresenca)
			if not ok then
				warn("[Territorios] " .. tostring(erro))
			end
			if os.clock() >= proximoMinuto then
				proximoMinuto += T.minuto
				ok, erro = pcall(fecharMinuto)
				if not ok then
					warn("[Territorios] " .. tostring(erro))
				end
			end
		end
	end)
end

return Territorios
