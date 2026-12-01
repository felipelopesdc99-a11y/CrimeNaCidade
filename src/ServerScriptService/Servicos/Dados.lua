--[[
	SALVAR E CARREGAR o progresso do jogador:
	- Dinheiro do banco (seguro) — aparece no placar como "Banco"
	- Inventário (armas, munição, itens) e dinheiro sujo da bolsa
	  (sair do jogo guarda o que está com você; morrer, não)
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Habilidades = require(ServerScriptService.Servicos.Habilidades)
local Personagem = require(ServerScriptService.Servicos.Personagem)

local Dados = {}
local cache = {}
local extras = {} -- outros módulos registram o que querem salvar (ex.: missões)

-- registrar("Missoes", function(player) return ... end)
function Dados.registrar(nome: string, exportar)
	extras[nome] = exportar
end

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(Config.NomeDataStore)
end)

local avisou = false
local function avisarSemSalvar(erro)
	if avisou then
		return
	end
	avisou = true
	warn("[Dados] Não foi possível usar o DataStore (" .. tostring(erro) .. ").")
	warn("[Dados] No Studio: Game Settings > Security > ative 'Enable Studio Access to API Services'. Sem isso o progresso não é salvo.")
end

local function chave(player: Player)
	return "jogador_" .. player.UserId
end

-- carrega e devolve o que estava salvo (para o inventário e a bolsa)
function Dados.carregar(player: Player)
	local salvo = nil
	if store then
		local ok, resultado = pcall(function()
			return store:GetAsync(chave(player))
		end)
		if ok then
			salvo = resultado
		else
			avisarSemSalvar(resultado)
		end
	end

	cache[player] = { Dinheiro = (salvo and salvo.Dinheiro) or Config.DinheiroInicial }

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local banco = Instance.new("IntValue")
	banco.Name = "Banco"
	banco.Value = cache[player].Dinheiro
	banco.Parent = leaderstats
	leaderstats.Parent = player

	return salvo
end

function Dados.getDinheiro(player: Player): number
	local d = cache[player]
	return d and d.Dinheiro or 0
end

function Dados.addDinheiro(player: Player, valor: number)
	local d = cache[player]
	if not d then
		return
	end
	d.Dinheiro = math.max(0, math.floor(d.Dinheiro + valor))
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Banco")
	if v then
		v.Value = d.Dinheiro
	end
end

function Dados.salvar(player: Player)
	local d = cache[player]
	if not d or not store then
		return
	end
	local ok, erro = pcall(function()
		local pacote = {
			Dinheiro = d.Dinheiro,
			Inventario = Inventario.exportar(player),
			Sujo = player:GetAttribute("Bolsa") or 0,
			SujoGuardado = player:GetAttribute("SujoGuardado") or 0,
			Habilidades = Habilidades.exportar(player),
			Personagem = Personagem.exportar(player),
		}
		for nome, exportar in extras do
			pacote[nome] = exportar(player)
		end
		store:SetAsync(chave(player), pacote)
	end)
	if not ok then
		avisarSemSalvar(erro)
	end
end

function Dados.iniciar()
	Players.PlayerRemoving:Connect(function(player)
		Dados.salvar(player)
		cache[player] = nil
		Inventario.remover(player)
		Habilidades.remover(player)
		Personagem.remover(player)
	end)

	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			Dados.salvar(p)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(120)
			for _, p in Players:GetPlayers() do
				Dados.salvar(p)
			end
		end
	end)
end

return Dados
