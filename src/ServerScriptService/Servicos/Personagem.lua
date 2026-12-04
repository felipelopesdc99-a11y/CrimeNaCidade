--[[
	NÍVEL DO PERSONAGEM
	- ganhar(player, xp): toda atividade chama isto.
	- Cada nível melhora TODOS os atributos um pouco, sozinho, até Config.Personagem.bonusNoMaximo
	  (vida/energia/fôlego/carga dobram no nível 100; velocidade +25%).
	  Não tem ponto para escolher. Contas em Niveis.bonusNivel / Niveis.fator; números em Config.Personagem.
	- Publica atributos no jogador para a tela: NivelPersonagem, XPPersonagem, XPProxPersonagem, MaxBolsa.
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

local function publicar(player: Player)
	local d = dados[player]
	if not d then
		return
	end
	local nivel, dentro, prox = Niveis.personagem(d.xp)
	player:SetAttribute("NivelPersonagem", nivel)
	player:SetAttribute("XPPersonagem", dentro)
	player:SetAttribute("XPProxPersonagem", prox)
	local limite = Personagem.maxBolsa(player)
	player:SetAttribute("MaxBolsa", if limite == math.huge then 0 else limite) -- 0 = sem limite
end

-- quanto dinheiro sujo dá para carregar (Config.Assalto.maxBolsa = 0 → sem limite)
function Personagem.maxBolsa(player: Player): number
	if not Config.Assalto.maxBolsa or Config.Assalto.maxBolsa <= 0 then
		return math.huge
	end
	-- passe "Bolsa grande" da loja de Robux: carrega o dobro
	local robux = if player:GetAttribute("PassBolsa") then 2 else 1
	return math.floor(Config.Assalto.maxBolsa * Niveis.fator(player, "carga") * robux)
end

function Personagem.aplicarVida(player: Player)
	local d = dados[player]
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not d or not hum or hum.Health <= 0 then
		return
	end
	local novaMax = math.floor(VIDA_BASE * Niveis.fator(player, "vida"))
	local ganho = novaMax - hum.MaxHealth
	hum.MaxHealth = novaMax
	if ganho > 0 then
		hum.Health = math.min(novaMax, hum.Health + ganho)
	end
end

function Personagem.carregar(player: Player, salvo)
	-- (saves antigos tinham "pontos" de atributo; agora o bônus vem só do nível, então são ignorados)
	local xp = salvo and salvo.xp
	dados[player] = { xp = if typeof(xp) == "number" and xp >= 0 then math.floor(xp) else 0 }
	publicar(player)
end

function Personagem.ganhar(player: Player, quantidade: number)
	local d = dados[player]
	if not d or quantidade <= 0 then
		return
	end
	-- loja de Robux (LojaRobux.lua): passe XP triplo OU em dobro (o maior vale) × bônus de XP por tempo (2×)
	if player:GetAttribute("PassXP3") then
		quantidade *= 3
	elseif player:GetAttribute("PassXP2") then
		quantidade *= 2
	end
	if (player:GetAttribute("XPBoostAte") or 0) > os.time() then
		quantidade *= 2
	end
	local antes = Niveis.personagem(d.xp)
	d.xp += math.floor(quantidade)
	local depois = Niveis.personagem(d.xp)
	publicar(player)
	if depois > antes then
		Personagem.aplicarVida(player)
		local pct = math.floor(Niveis.bonusNivel(depois, "vida") * 100 + 0.5)
		local vel = math.floor(Niveis.bonusNivel(depois, "velocidade") * 100 + 0.5)
		Remotes.notificar(player, ("⭐ NÍVEL %d! Vida, energia e carga +%d%% · velocidade +%d%%"):format(depois, pct, vel), Remotes.Cores.Amarelo)
	end
end

-- (usado pelo menu de dev) define o XP total direto
function Personagem.definirXP(player: Player, xp: number)
	local d = dados[player]
	if not d then
		return
	end
	d.xp = math.max(0, math.floor(xp))
	publicar(player)
	Personagem.aplicarVida(player)
end

-- recalcula e publica (ex.: comprou o passe "Bolsa grande" na loja de Robux)
function Personagem.atualizar(player: Player)
	if dados[player] then
		publicar(player)
	end
end

function Personagem.exportar(player: Player)
	local d = dados[player]
	return d and { xp = d.xp } or nil
end

function Personagem.remover(player: Player)
	dados[player] = nil
end

function Personagem.iniciar()
	-- nada a ligar: o bônus é automático (o remote DistribuirPonto não é mais usado)
end

return Personagem
