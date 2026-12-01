--[[
	NÍVEL DO PERSONAGEM
	- ganhar(player, xp): toda atividade chama isto.
	- Cada nível dá 1 ponto. O jogador distribui no inventário (Vida, Energia, Fôlego, Velocidade, Carga).
	- Publica atributos no jogador para a tela: NivelPersonagem, XPPersonagem, XPProxPersonagem,
	  PontosLivres, Ponto_<Atributo>, MaxBolsa.
	- Vida e Carga são aplicadas aqui (servidor); Energia, Fôlego e Velocidade no Movimento (cliente).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Niveis = require(ReplicatedStorage.Niveis)
local Remotes = require(ServerScriptService.Servicos.Remotes)

local Personagem = {}
local dados = {}
local VIDA_BASE = 100
local P = Config.Personagem

local function pontosGastos(d): number
	local total = 0
	for _, n in d.pontos do
		total += n
	end
	return total
end

local function publicar(player: Player)
	local d = dados[player]
	if not d then
		return
	end
	local nivel, dentro, prox = Niveis.personagem(d.xp)
	player:SetAttribute("NivelPersonagem", nivel)
	player:SetAttribute("XPPersonagem", dentro)
	player:SetAttribute("XPProxPersonagem", prox)
	player:SetAttribute("PontosLivres", math.max(0, (nivel - 1) - pontosGastos(d)))
	for atributo in P.atributos do
		player:SetAttribute("Ponto_" .. atributo, d.pontos[atributo] or 0)
	end
	player:SetAttribute("MaxBolsa", Personagem.maxBolsa(player))
end

function Personagem.maxBolsa(player: Player): number
	local d = dados[player]
	local carga = d and d.pontos.Carga or 0
	return Config.Assalto.maxBolsa + carga * P.atributos.Carga.porPonto
end

function Personagem.aplicarVida(player: Player)
	local d = dados[player]
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not d or not hum or hum.Health <= 0 then
		return
	end
	local novaMax = VIDA_BASE + (d.pontos.Vida or 0) * P.atributos.Vida.porPonto
	local ganho = novaMax - hum.MaxHealth
	hum.MaxHealth = novaMax
	if ganho > 0 then
		hum.Health = math.min(novaMax, hum.Health + ganho)
	end
end

function Personagem.carregar(player: Player, salvo)
	local pontos = {}
	for atributo, info in P.atributos do
		local v = salvo and salvo.pontos and salvo.pontos[atributo]
		pontos[atributo] = if typeof(v) == "number" then math.clamp(math.floor(v), 0, info.max) else 0
	end
	local xp = salvo and salvo.xp
	dados[player] = { xp = if typeof(xp) == "number" and xp >= 0 then math.floor(xp) else 0, pontos = pontos }
	-- se o save tiver mais pontos que o nível permite (mudança de balanceamento), zera os pontos
	local nivel = Niveis.personagem(dados[player].xp)
	if pontosGastos(dados[player]) > nivel - 1 then
		for atributo in pontos do
			pontos[atributo] = 0
		end
	end
	publicar(player)
end

function Personagem.ganhar(player: Player, quantidade: number)
	local d = dados[player]
	if not d or quantidade <= 0 then
		return
	end
	local antes = Niveis.personagem(d.xp)
	d.xp += math.floor(quantidade)
	local depois = Niveis.personagem(d.xp)
	publicar(player)
	if depois > antes then
		Remotes.notificar(player, ("⭐ NÍVEL %d! Você ganhou ponto para distribuir — abra o inventário (I)"):format(depois), Remotes.Cores.Amarelo)
	end
end

function Personagem.exportar(player: Player)
	local d = dados[player]
	return d and { xp = d.xp, pontos = table.clone(d.pontos) } or nil
end

function Personagem.remover(player: Player)
	dados[player] = nil
end

function Personagem.iniciar()
	Remotes.DistribuirPonto.OnServerEvent:Connect(function(player, atributo)
		local d = dados[player]
		local info = typeof(atributo) == "string" and P.atributos[atributo]
		if not d or not info then
			return
		end
		local nivel = Niveis.personagem(d.xp)
		if pontosGastos(d) >= nivel - 1 then
			return -- sem pontos livres
		end
		if (d.pontos[atributo] or 0) >= info.max then
			return
		end
		d.pontos[atributo] = (d.pontos[atributo] or 0) + 1
		publicar(player)
		if atributo == "Vida" then
			Personagem.aplicarVida(player)
		end
	end)
end

return Personagem
