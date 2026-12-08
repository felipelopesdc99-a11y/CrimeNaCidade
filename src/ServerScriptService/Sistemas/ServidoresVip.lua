--[[
	SERVIDORES VIP EXCLUSIVOS (Felipe, 08/12/2026: "Junte-se a servidores VIP apenas para uma experiência com outros
	jogadores premium"). Números em Config.ServidoresVip.

	- Quem tem o VIP (atributo PassVIP, LojaRobux.lua) aperta "SERVIDOR VIP" na loja 💎 → vai para um servidor RESERVADO.
	  Jeito novo da Roblox (2026): TeleportOptions.ReservedServerId = um GUID nosso; o 1º teleporte com esse id cria o
	  servidor e os próximos com o mesmo id caem nele. No jogo publicado o game.PrivateServerId do servidor = esse id.
	- A lista dos servidores VIP abertos fica num MemoryStore (mapa "ServidoresVIP_v1"): cada servidor VIP grava
	  { n = jogadores, t = os.time() } a cada 20 s (some sozinho em 90 s se o servidor fechar). Quem pede entra no
	  mais cheio que ainda tem vaga; se não houver, cria um novo.
	- Dentro de um servidor VIP (servidor reservado sem dono): ReplicatedStorage atributo "ServidorVip" = true e quem
	  NÃO é VIP (depois de carregar o save e a loja) volta para um servidor normal.
	- No Studio (sem jogo publicado) não há teleporte: avisa e não faz nada.
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local ServidoresVip = {}
local S = Config.ServidoresVip
local mapa = nil
local indo = {} -- [Player] = os.clock() do último pedido (evita apertar várias vezes)

local function publicado(): boolean
	return not RunService:IsStudio() and game.PlaceId ~= 0
end

-- este servidor é um servidor VIP? (reservado = PrivateServerId preenchido e sem dono)
function ServidoresVip.ehVip(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

local function pegarMapa()
	if not mapa then
		local ok, m = pcall(function()
			return MemoryStoreService:GetSortedMap(S.mapa)
		end)
		if ok then
			mapa = m
		end
	end
	return mapa
end

local function limite(): number
	return math.max(1, (S.maxJogadores or Players.MaxPlayers) - (S.folga or 0))
end

-- servidor VIP aberto com vaga (o mais cheio primeiro, para juntar gente); nil = nenhum
local function escolherServidor(): string?
	local m = pegarMapa()
	if not m then
		return nil
	end
	local ok, itens = pcall(function()
		return m:GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok or type(itens) ~= "table" then
		return nil
	end
	local melhor, melhorN = nil, -1
	for _, it in itens do
		local v = it.value
		if type(v) == "table" and type(v.n) == "number" and type(v.t) == "number"
			and os.time() - v.t <= S.validade and v.n < limite() and v.n > melhorN then
			melhor, melhorN = it.key, v.n
		end
	end
	return melhor
end

local function registrar(id: string, n: number)
	local m = pegarMapa()
	if m then
		pcall(function()
			m:SetAsync(id, { n = n, t = os.time() }, S.validade)
		end)
	end
end

local function teleportar(player: Player, opcoes: TeleportOptions?): boolean
	for tentativa = 1, 3 do
		local ok, erro = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { player }, opcoes)
		end)
		if ok then
			return true
		end
		warn("[ServidoresVip] teleporte falhou (" .. tentativa .. "): " .. tostring(erro))
		task.wait(2 * tentativa)
	end
	return false
end

-- vai para um servidor VIP; devolve ok, mensagem
function ServidoresVip.entrar(player: Player): (boolean, string)
	if not player:GetAttribute("PassVIP") then
		return false, "Só para quem tem o VIP (loja 💎)."
	end
	if ServidoresVip.ehVip() then
		return false, "Você já está num servidor VIP."
	end
	if not publicado() then
		return false, "Os servidores VIP só funcionam com o jogo publicado."
	end
	if indo[player] and os.clock() - indo[player] < 15 then
		return false, "Já estamos te levando, espere um pouco."
	end
	indo[player] = os.clock()
	local id = escolherServidor()
	if not id then
		id = HttpService:GenerateGUID(false)
		registrar(id, 0) -- já aparece na lista para os próximos VIPs
	end
	local opcoes = Instance.new("TeleportOptions")
	opcoes.ReservedServerId = id
	opcoes:SetTeleportData({ servidorVip = true })
	task.spawn(function()
		if not teleportar(player, opcoes) then
			indo[player] = nil
			Remotes.notificar(player, "Não deu para entrar no servidor VIP agora. Tente de novo.", Remotes.Cores.Vermelho)
		end
	end)
	return true, "💎 Indo para um SERVIDOR VIP..."
end

-- volta para um servidor normal
function ServidoresVip.sair(player: Player): (boolean, string)
	if not ServidoresVip.ehVip() then
		return false, "Você já está num servidor normal."
	end
	if indo[player] and os.clock() - indo[player] < 15 then
		return false, "Já estamos te levando, espere um pouco."
	end
	indo[player] = os.clock()
	local opcoes = Instance.new("TeleportOptions")
	opcoes.ForcePublicServer = true
	task.spawn(function()
		if not teleportar(player, opcoes) then
			indo[player] = nil
		end
	end)
	return true, "Voltando para um servidor normal..."
end

-- no servidor VIP: quem não é VIP volta para um servidor normal
local function conferirJogador(player: Player)
	local t = os.clock()
	while player.Parent and not player:GetAttribute("DadosProntos") and os.clock() - t < 60 do
		task.wait(1)
	end
	task.wait(S.esperaConferir) -- a loja de Robux confere passe e aluguel depois do save
	if not player.Parent or player:GetAttribute("PassVIP") then
		return
	end
	Remotes.notificar(player, "💎 Este é um SERVIDOR VIP. Compre o VIP na loja 💎 para jogar aqui. Levando você para um servidor normal...", Remotes.Cores.Amarelo)
	task.wait(5)
	if player.Parent and not player:GetAttribute("PassVIP") then
		local opcoes = Instance.new("TeleportOptions")
		opcoes.ForcePublicServer = true
		if not teleportar(player, opcoes) and player.Parent then
			player:Kick("Servidor só para VIPs. Entre de novo pelo jogo.")
		end
	end
end

function ServidoresVip.iniciar()
	Players.PlayerRemoving:Connect(function(p)
		indo[p] = nil
	end)
	if not ServidoresVip.ehVip() then
		return
	end
	ReplicatedStorage:SetAttribute("ServidorVip", true)
	local id = game.PrivateServerId
	local function aoEntrar(p: Player)
		task.delay(8, function()
			if p.Parent then
				Remotes.notificar(p, "💎 Você está num SERVIDOR VIP: só jogadores VIP aqui.", Remotes.Cores.Amarelo)
			end
		end)
		task.spawn(conferirJogador, p)
	end
	Players.PlayerAdded:Connect(aoEntrar)
	for _, p in Players:GetPlayers() do
		aoEntrar(p)
	end
	task.spawn(function()
		while true do
			registrar(id, #Players:GetPlayers())
			task.wait(S.intervalo)
		end
	end)
	game:BindToClose(function()
		local m = pegarMapa()
		if m then
			pcall(function()
				m:RemoveAsync(id)
			end)
		end
	end)
end

return ServidoresVip
