--[[
	Cria a "ponte" de comunicação entre servidor e clientes (RemoteEvents / RemoteFunctions).

	PROTEÇÃO (05/12/2026, para o lançamento): todo pedido que vem de um jogador passa por aqui antes de chegar no
	sistema (Remotes.Disparar.OnServerEvent:Connect / Remotes.Comprar.OnServerInvoke continuam escritos do mesmo jeito):
	- limite de pedidos por segundo, por jogador e por canal (LIMITES; balde de fichas: `taxa` por segundo, `pico` seguidos).
	  Passou do limite = o pedido é ignorado (função devolve false, "Muitos pedidos...").
	- pedido gigante (texto enorme, tabela com milhares de coisas) é ignorado.
	- erro dentro de uma RemoteFunction não volta para o cliente (devolve false).
	- quem passa muito do limite (`EXPULSAR` pedidos ignorados em 60 s) é tirado do jogo (programa de trapaça/spam).
	Os canais de verdade continuam em ReplicatedStorage.Remotes (o cliente não muda).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local pasta = ReplicatedStorage:FindFirstChild("Remotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "Remotes"
	pasta.Parent = ReplicatedStorage
end

local EVENTOS = { "EscolherTime", "Disparar", "Recarregar", "EfeitoTiro", "Prender", "Notificar", "AbrirLoja", "Agachar", "Rolar", "Inventario", "InventarioAcao", "Energia", "DistribuirPonto", "Alerta", "Socar", "Veiculo", "Dev", "Acerto", "Mirar", "Abate", "Acessorio", "Barbearia", "Dano", "Morte", "Guarda", "Utilitario", "Explosao", "Dica", "Buzina", "FlagraAviso", "Tutorial" }
local FUNCOES = { "Comprar", "Faccao", "Ranking", "Visual", "Imovel", "LojaRobux", "SaqueChao", "Indicacao", "Flagra" }

------------------------------------------------------------------------ limites
local PADRAO_EVENTO = { taxa = 15, pico = 30 }
local PADRAO_FUNCAO = { taxa = 6, pico = 20 }
local LIMITES = {
	Disparar = { taxa = 30, pico = 45 }, -- 1 por tiro (a Uzi passa de 15 por segundo)
	Mirar = { taxa = 25, pico = 40 }, -- o cliente manda 10 por segundo
	Socar = { taxa = 12, pico = 20 },
	Agachar = { taxa = 12, pico = 25 },
	Guarda = { taxa = 10, pico = 20 },
	Flagra = { taxa = 10, pico = 30 }, -- abrir um post pede o boneco de cada pessoa da foto
	Comprar = { taxa = 6, pico = 15 },
}
local EXPULSAR = 600 -- pedidos ignorados em 60 s (um jogador normal fica em 0)
local MAX_TEXTO = 8000 -- caracteres num texto
local MAX_COISAS = 4000 -- valores somando tabelas dentro de tabelas
local MAX_FUNDO = 8 -- tabelas dentro de tabelas

local baldes = {} -- [Player] = { [nome] = { fichas, em } }
local ignorados = {} -- [Player] = { n, desde }

local function contarIgnorado(player: Player, nome: string, motivo: string)
	local c = ignorados[player]
	if not c or os.clock() - c.desde > 60 then
		c = { n = 0, desde = os.clock(), avisou = false }
		ignorados[player] = c
	end
	c.n += 1
	if c.n == 50 and not c.avisou then
		c.avisou = true
		warn(("[Remotes] %s (%d) passando do limite em %s (%s)"):format(player.Name, player.UserId, nome, motivo))
	end
	if c.n >= EXPULSAR and not RunService:IsStudio() then
		warn(("[Remotes] %s (%d) tirado do jogo: %d pedidos ignorados em %s"):format(player.Name, player.UserId, c.n, nome))
		player:Kick("Muitos pedidos ao servidor. Se você não usa programas de trapaça, entre de novo.")
	end
end

local function temFicha(player: Player, nome: string, limite): boolean
	local b = baldes[player]
	if not b then
		b = {}
		baldes[player] = b
	end
	local f = b[nome]
	local agora = os.clock()
	if not f then
		f = { fichas = limite.pico, em = agora }
		b[nome] = f
	end
	f.fichas = math.min(limite.pico, f.fichas + (agora - f.em) * limite.taxa)
	f.em = agora
	if f.fichas < 1 then
		return false
	end
	f.fichas -= 1
	return true
end

-- confere o tamanho do que o cliente mandou (devolve false se for grande demais)
local function tamanhoOk(...): boolean
	local resta = MAX_COISAS
	local function ver(v, fundo): boolean
		resta -= 1
		if resta < 0 then
			return false
		end
		local t = typeof(v)
		if t == "string" then
			return #v <= MAX_TEXTO
		elseif t == "table" then
			if fundo > MAX_FUNDO then
				return false
			end
			for k, x in v do
				if not ver(k, fundo + 1) or not ver(x, fundo + 1) then
					return false
				end
			end
		elseif t == "number" then
			return v == v and v ~= math.huge and v ~= -math.huge -- nada de NaN/infinito
		end
		return true
	end
	for i = 1, select("#", ...) do
		if not ver(select(i, ...), 1) then
			return false
		end
	end
	return true
end

local function permitir(player: Player, nome: string, limite, ...): boolean
	if typeof(player) ~= "Instance" or not player:IsA("Player") or not player.Parent then
		return false
	end
	if not temFicha(player, nome, limite) then
		contarIgnorado(player, nome, "rápido demais")
		return false
	end
	if not tamanhoOk(...) then
		contarIgnorado(player, nome, "pedido grande demais")
		return false
	end
	return true
end

Players.PlayerRemoving:Connect(function(player)
	baldes[player] = nil
	ignorados[player] = nil
end)

------------------------------------------------------------------------ canais protegidos
-- Evento: Remotes.Disparar:FireClient / FireAllClients / OnServerEvent:Connect(f) — f só recebe o que passou no limite.
local function eventoProtegido(r: RemoteEvent, nome: string)
	local limite = LIMITES[nome] or PADRAO_EVENTO
	local funcoes = {}
	local ligado = false
	local sinal = {}
	function sinal:Connect(f)
		table.insert(funcoes, f)
		if not ligado then
			ligado = true
			r.OnServerEvent:Connect(function(player, ...)
				if not permitir(player, nome, limite, ...) then
					return
				end
				for _, g in funcoes do
					task.spawn(g, player, ...)
				end
			end)
		end
		local conexao = { Connected = true }
		function conexao:Disconnect()
			self.Connected = false
			local i = table.find(funcoes, f)
			if i then
				table.remove(funcoes, i)
			end
		end
		return conexao
	end
	local p = { Name = nome, Instancia = r, OnServerEvent = sinal }
	function p:FireClient(player, ...)
		r:FireClient(player, ...)
	end
	function p:FireAllClients(...)
		r:FireAllClients(...)
	end
	return p
end

-- Função: Remotes.Comprar.OnServerInvoke = f — f só recebe o que passou no limite; erro dentro de f devolve false.
local function funcaoProtegida(r: RemoteFunction, nome: string)
	local limite = LIMITES[nome] or PADRAO_FUNCAO
	return setmetatable({ Name = nome, Instancia = r }, {
		__newindex = function(_, k, f)
			if k ~= "OnServerInvoke" then
				error("Remotes." .. nome .. ": só dá para definir OnServerInvoke")
			end
			r.OnServerInvoke = function(player, ...)
				if not permitir(player, nome, limite, ...) then
					return false, "Muitos pedidos. Espere um pouco."
				end
				local resultado = table.pack(pcall(f, player, ...))
				if not resultado[1] then
					warn(("[Remotes] erro em %s (%s): %s"):format(nome, player.Name, tostring(resultado[2])))
					return false, "Algo deu errado. Tente de novo."
				end
				return table.unpack(resultado, 2, resultado.n)
			end
		end,
	})
end

for _, nome in EVENTOS do
	local r = pasta:FindFirstChild(nome) or Instance.new("RemoteEvent")
	r.Name = nome
	r.Parent = pasta
	Remotes[nome] = eventoProtegido(r, nome)
end

for _, nome in FUNCOES do
	local r = pasta:FindFirstChild(nome) or Instance.new("RemoteFunction")
	r.Name = nome
	r.Parent = pasta
	Remotes[nome] = funcaoProtegida(r, nome)
end

Remotes.Cores = {
	Vermelho = Color3.fromRGB(255, 85, 85),
	Verde = Color3.fromRGB(110, 230, 120),
	Amarelo = Color3.fromRGB(255, 205, 70),
	Azul = Color3.fromRGB(100, 170, 255),
}

function Remotes.notificar(player: Player, texto: string, cor: Color3?)
	Remotes.Notificar:FireClient(player, texto, cor)
end

function Remotes.notificarTodos(texto: string, cor: Color3?)
	Remotes.Notificar:FireAllClients(texto, cor)
end

return Remotes
