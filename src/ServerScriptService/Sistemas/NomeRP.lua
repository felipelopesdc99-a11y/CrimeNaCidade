--[[
	NOME NO JOGO (08/12/2026, pedido do Felipe: "libera para escolher um nome ingame").
	- O jogador escolhe o nome na tela de entrada ou no 👕 Estilo (Cliente/Menu.lua) → RemoteFunction "Nome" ("trocar", texto).
	- Regras (Config.NomeRP): de `min` a `max` letras, só letras (com acento), números, espaço, "_", "-" e ".",
	  pelo menos 2 letras. Passa pelo FILTRO DE TEXTO da Roblox (obrigatório para texto que outros jogadores veem):
	  se o filtro mudar qualquer coisa, o nome é recusado. Trocar de novo só depois de `espera` segundos.
	- Fica no atributo "NomeRP" do jogador (etiqueta, lista de abates, tela de morte, procurados, facção, ranking:
	  ReplicatedStorage/NomeJogador.lua) e salvo em Dados "NomeRP". Ao entrar, o nome salvo passa no filtro de novo.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local NomeRP = {}
local ultimaTroca = {} -- [Player] = os.clock()

-- tira espaços das pontas e espaços repetidos; devolve nil + motivo se não servir
local function limpar(texto: any): (string?, string?)
	local C = Config.NomeRP
	if type(texto) ~= "string" or #texto > 200 then
		return nil, "Nome inválido."
	end
	texto = texto:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	local ok, n = pcall(utf8.len, texto)
	if not ok or not n then
		return nil, "Nome inválido."
	end
	if n < C.min or n > C.max then
		return nil, ("O nome precisa ter de %d a %d letras."):format(C.min, C.max)
	end
	local letras = 0
	for _, cp in utf8.codes(texto) do
		local letra = (cp >= 65 and cp <= 90) or (cp >= 97 and cp <= 122) or (cp >= 0xC0 and cp <= 0x17F and cp ~= 0xD7 and cp ~= 0xF7)
		local outro = (cp >= 48 and cp <= 57) or cp == 32 or cp == 95 or cp == 45 or cp == 46
		if letra then
			letras += 1
		elseif not outro then
			return nil, "Use só letras, números, espaço, _ - ou ."
		end
	end
	if letras < 2 then
		return nil, "O nome precisa ter letras."
	end
	return texto, nil
end

-- filtro da Roblox: true se o texto passou sem mudar nada
local function passaNoFiltro(player: Player, texto: string): boolean
	local ok, resultado = pcall(function()
		local r = TextService:FilterStringAsync(texto, player.UserId, Enum.TextFilterContext.PublicChat)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	return ok and resultado == texto
end

function NomeRP.carregar(player: Player, salvo)
	local nome = limpar(salvo)
	if not nome then
		return
	end
	player:SetAttribute("NomeRP", nome)
	task.spawn(function() -- o filtro muda com o tempo: confere de novo; se não passar mais, volta ao nome do Roblox
		if not passaNoFiltro(player, nome) and player.Parent then
			player:SetAttribute("NomeRP", nil)
		end
	end)
end

local function trocar(player: Player, texto): (boolean, string, string?)
	local nome, erro = limpar(texto)
	if not nome then
		return false, erro or "Nome inválido."
	end
	if nome == player:GetAttribute("NomeRP") then
		return true, "Esse já é o seu nome.", nome
	end
	local agora = os.clock()
	local antes = ultimaTroca[player]
	if antes and player:GetAttribute("NomeRP") and agora - antes < Config.NomeRP.espera then
		return false, ("Espere %d s para trocar de nome de novo."):format(math.ceil(Config.NomeRP.espera - (agora - antes)))
	end
	if not passaNoFiltro(player, nome) then
		return false, "Esse nome não é permitido. Escolha outro."
	end
	ultimaTroca[player] = agora
	player:SetAttribute("NomeRP", nome)
	Dados.salvar(player)
	return true, "Nome trocado para " .. nome .. ".", nome
end

function NomeRP.iniciar()
	Dados.registrar("NomeRP", function(player)
		return player:GetAttribute("NomeRP")
	end)
	Remotes.Nome.OnServerInvoke = function(player, acao, texto)
		if acao == "trocar" then
			return trocar(player, texto)
		end
		return false, "Pedido inválido."
	end
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		ultimaTroca[player] = nil
	end)
end

return NomeRP
