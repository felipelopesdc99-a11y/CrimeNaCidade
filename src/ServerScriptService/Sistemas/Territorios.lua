--[[
	TERRITÓRIOS (Config.Territorios): facções disputam os 9 bairros da cidade por INFLUÊNCIA.
	- Membro de facção ganha influência para ela no bairro onde está:
	  ficando lá (a cada intervaloPresenca s, vivo e fora de zona segura), ganhando dinheiro lá
	  (Ranking.ganho → aoGanhar) e abatendo gente lá (Times → Ranking.abate → aoAbate).
	  Quem morre faz a própria facção perder influência no bairro onde caiu.
	- A cada `minuto` s: a influência diminui (decaimento), a facção com mais influência (acima do mínimo)
	  vira a DONA do bairro e recebe a `renda` no CAIXA da facção (Faccoes.depositar). O líder saca ou manda
	  para os membros no app 👥 Facção.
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

local function somar(bairro: string?, faccaoId: string?, pontos: number)
	if not bairro or not faccaoId or pontos == 0 then
		return
	end
	local tabela = influencia[bairro]
	tabela[faccaoId] = math.max(0, (tabela[faccaoId] or 0) + pontos)
	if tabela[faccaoId] < 0.5 then
		tabela[faccaoId] = nil
	end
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

-- a cada `minuto`: decaimento, decide os donos e paga a renda
local function fecharMinuto()
	local pagar = {} -- [faccaoId] = total
	for _, b in T.bairros do
		local tabela = influencia[b.id]
		for fid, pts in tabela do
			local novo = pts * T.decaimento
			tabela[fid] = if novo < 1 then nil else novo
		end
		-- quem tem mais (acima do mínimo) domina; empate fica com o dono atual
		local atual = donos[b.id]
		local melhor, melhorPts = nil, T.minimo - 0.001
		for fid, pts in tabela do
			if pts > melhorPts or (pts == melhorPts and fid == atual) then
				melhor, melhorPts = fid, pts
			end
		end
		if melhor ~= atual then
			donos[b.id] = melhor
			if melhor then
				avisarTodos(("🚩 A facção %s dominou o bairro %s!"):format(Faccoes.nome(melhor) or "?", b.nome), Remotes.Cores.Amarelo)
			elseif atual then
				avisarTodos(("🚩 A facção %s perdeu o bairro %s."):format(Faccoes.nome(atual) or "?", b.nome), Remotes.Cores.Vermelho)
			end
		end
		if melhor and (not T.rendaSoComMembro or temMembroOnline(melhor)) then
			pagar[melhor] = (pagar[melhor] or 0) + b.renda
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
