-- Ponto de partida do servidor: liga todos os sistemas na ordem certa
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- O personagem só aparece depois que o jogador escolhe o time
Players.CharacterAutoLoads = false

-- Monta a cidade com os modelos da Kenney (ServerStorage > KitCidade), se estiverem lá
task.spawn(function()
	require(game:GetService("ServerStorage").MontarCidade).montar()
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
local Lavagem = require(ServerScriptService.Sistemas.Lavagem)
local Etiquetas = require(ServerScriptService.Sistemas.Etiquetas)
local Missoes = require(ServerScriptService.Servicos.Missoes)
local Veiculos = require(ServerScriptService.Sistemas.Veiculos)
local Dev = require(ServerScriptService.Sistemas.Dev)
local NPCs = require(ServerScriptService.Sistemas.NPCs)
local Faccoes = require(ServerScriptService.Sistemas.Faccoes)
local Ranking = require(ServerScriptService.Sistemas.Ranking)

Dados.iniciar()
Estado.iniciar()
Personagem.iniciar()
Missoes.iniciar()
Times.criar()
Armas.iniciar()
Assalto.iniciar()
Veiculos.iniciar() -- antes da Loja: monta a concessionária (o balcão precisa existir)
Loja.iniciar()
Itens.iniciar()
Trabalhos.iniciar()
Roubos.iniciar()
Lavagem.iniciar()
Etiquetas.iniciar()
Faccoes.iniciar()
Ranking.iniciar()
Times.iniciar()
Dev.iniciar() -- menu de dev (só para os ids de Config.Dev, no Studio)
NPCs.iniciar() -- vendedores (depois da Loja e da Lavagem: leva o "E" do balcão para o NPC)

print("[Jogo] Servidor pronto ✔")
