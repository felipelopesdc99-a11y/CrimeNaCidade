-- Ponto de partida do servidor: liga todos os sistemas na ordem certa
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- O personagem só aparece depois que o jogador escolhe o time
Players.CharacterAutoLoads = false

-- Monta a cidade com os modelos da Kenney (ServerStorage > KitCidade), se estiverem lá
task.spawn(function()
	require(game:GetService("ServerStorage").MontarCidade).montar()
	-- asfalto/calçada de verdade, postes de madeira com fios e postes de luz curvos (Config.Ruas)
	local ok, erro = pcall(function()
		require(game:GetService("ServerStorage").RuasReais).montar()
	end)
	if not ok then
		warn("[Ruas] erro: " .. tostring(erro))
	end
end)

local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Times = require(ServerScriptService.Sistemas.Times)
local Assalto = require(ServerScriptService.Sistemas.Assalto)
-- Prisao fica desligado até a polícia NPC existir
local Loja = require(ServerScriptService.Sistemas.Loja)
local Itens = require(ServerScriptService.Sistemas.Itens)
local Trabalhos = require(ServerScriptService.Sistemas.Trabalhos)
local Roubos = require(ServerScriptService.Sistemas.Roubos)
local Saque = require(ServerScriptService.Sistemas.Saque)
local Acessorios = require(ServerScriptService.Sistemas.Acessorios)
local Lavagem = require(ServerScriptService.Sistemas.Lavagem)
local Etiquetas = require(ServerScriptService.Sistemas.Etiquetas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)
local Dev = require(ServerScriptService.Sistemas.Dev)
local NPCs = require(ServerScriptService.Sistemas.NPCs)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Visual = require(ServerScriptService.Sistemas.Visual)
local Pesqueiro = require(ServerScriptService.Sistemas.Pesqueiro)
local Pesca = require(ServerScriptService.Sistemas.Pesca)
local ZonasSeguras = require(ServerScriptService.Sistemas.ZonasSeguras)
local Portas = require(ServerScriptService.Sistemas.Portas)
local Ambiente = require(ServerScriptService.Sistemas.Ambiente)
local Barbearia = require(ServerScriptService.Sistemas.Barbearia)

Ambiente.iniciar() -- céu nublado, neblina, sombras (Config.Ambiente)
Dados.iniciar()
Estado.iniciar()
Personagem.iniciar()
Missoes.iniciar()
Times.criar()
Armas.iniciar()
Acessorios.iniciar() -- mira, luneta, silenciador, pente e empunhadura nas armas
Assalto.iniciar()
Veiculos.iniciar() -- antes da Loja: monta a concessionária (o balcão precisa existir)
Barbearia.iniciar() -- monta a barbearia (antes dos NPCs: o barbeiro fica atrás do balcão)
Loja.iniciar()
Itens.iniciar()
Trabalhos.iniciar()
Pesqueiro.iniciar() -- monta o lago (antes da Pesca e dos NPCs)
Pesca.iniciar()
ZonasSeguras.iniciar() -- loja de armas, delegacia, prisão, concessionária e pesqueiro: sem PvP
Portas.iniciar() -- portas marcadas com a tag "Porta" abrem e fecham com E
Roubos.iniciar()
Saque.iniciar() -- caixas, baús e cofres nos lugares (chave 1%, esmerilhadeira 0,1%)
Lavagem.iniciar()
Etiquetas.iniciar()
Faccoes.iniciar()
Ranking.iniciar()
Visual.iniciar() -- visual do personagem (antes do Times: o boneco nasce com ele)
Times.iniciar()
Dev.iniciar() -- menu de dev (só para os ids de Config.Dev, no Studio)
NPCs.iniciar() -- vendedores (depois da Loja e da Lavagem: leva o "E" do balcão para o NPC)

print("[Jogo] Servidor pronto ✔")
