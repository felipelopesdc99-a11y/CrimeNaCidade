-- Idioma escolhido pelo jogador no celular (07/12/2026): atributo "Idioma" no jogador ("pt", "en", "es"; sem atributo
-- = o idioma do Roblox dele). Salvo em Dados "Idioma". Quem traduz as telas é o cliente (Cliente/Idioma.lua).
local ServerScriptService = game:GetService("ServerScriptService")

local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)

local IdiomaJogador = {}

local VALIDOS = { pt = true, en = true, es = true }

function IdiomaJogador.carregar(player: Player, salvo)
	if type(salvo) == "string" and VALIDOS[salvo] then
		player:SetAttribute("Idioma", salvo)
	end
end

function IdiomaJogador.iniciar()
	Dados.registrar("Idioma", function(player)
		return player:GetAttribute("Idioma")
	end)
	Remotes.Idioma.OnServerEvent:Connect(function(player, id)
		if id == "auto" then
			player:SetAttribute("Idioma", nil)
		elseif type(id) == "string" and VALIDOS[id] then
			player:SetAttribute("Idioma", id)
		else
			return
		end
		Dados.salvar(player)
	end)
end

return IdiomaJogador
