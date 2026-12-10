-- Ponto de partida do jogador: monta a interface e liga os sistemas do cliente
local StarterGui = game:GetService("StarterGui")

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) -- usamos nossa barra de vida
	-- lista de jogadores do Roblox (time "Criminosos" + coluna "Banco") escondida: pedido do Felipe, 04/12/2026
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local Idioma = require(script.Idioma)
task.spawn(Idioma.iniciar) -- traduz todas as telas e placas (pt / en / es)

local UI = require(script.UI)
local HUD = require(script.HUD)
local Menu = require(script.Menu)
local ArmasCliente = require(script.ArmasCliente)
local LojaUI = require(script.LojaUI)
local Camera = require(script.Camera)
local Movimento = require(script.Movimento)
local InventarioUI = require(script.InventarioUI)
local TrabalhoCliente = require(script.TrabalhoCliente)
local AlertasCliente = require(script.AlertasCliente)
local Socos = require(script.Socos)
local VeiculosCliente = require(script.VeiculosCliente)
local BarraArmas = require(script.BarraArmas)
local Mapa = require(script.Mapa)
local Prompts = require(script.Prompts)
local BarraAcao = require(script.BarraAcao)
local Marcadores = require(script.Marcadores)
local Combate = require(script.Combate)
local TerritoriosCliente = require(script.TerritoriosCliente)
local ImoveisCliente = require(script.ImoveisCliente)
local LojaRobuxUI = require(script.LojaRobuxUI)
local UtilitariosCliente = require(script.UtilitariosCliente)
local SonsJogo = require(script.SonsJogo)
local SonsVeiculos = require(script.SonsVeiculos)
local Passos = require(script.Passos)
local DicaMira = require(script.DicaMira)
local SaqueChaoUI = require(script.SaqueChaoUI)
local ControlesToque = require(script.ControlesToque)
local Desempenho = require(script.Desempenho)
local Tutorial = require(script.Tutorial)

local gui = UI.criarTela()
task.spawn(HUD.iniciar, gui)
task.spawn(Menu.iniciar, gui)
task.spawn(ArmasCliente.iniciar, gui)
task.spawn(LojaUI.iniciar, gui)
task.spawn(Camera.iniciar, gui)
task.spawn(Movimento.iniciar, gui)
task.spawn(InventarioUI.iniciar, gui)
task.spawn(TrabalhoCliente.iniciar)
task.spawn(AlertasCliente.iniciar, gui)
task.spawn(Socos.iniciar, gui)
task.spawn(VeiculosCliente.iniciar, gui)
task.spawn(BarraArmas.iniciar, gui)
task.spawn(Mapa.iniciar, gui)
BarraAcao.iniciar(gui) -- barra horizontal das ações com tempo (segurar E/F, bandagem, pesca)
task.spawn(Prompts.iniciar) -- visual dos botões de interação (E / F)
task.spawn(Marcadores.iniciar) -- ícones flutuantes acima dos lugares
task.spawn(Combate.iniciar, gui) -- tela de morte, seta de dano, "Em Combate"
task.spawn(TerritoriosCliente.iniciar, gui) -- bairro onde você está e quem domina
task.spawn(ImoveisCliente.iniciar, gui) -- casas do Bairro Nobre: comprar/alugar, portas, decorar
task.spawn(LojaRobuxUI.iniciar, gui) -- loja de Robux (botão 💎 LOJA)
task.spawn(UtilitariosCliente.iniciar, gui) -- granada, molotov, bandagem, blindagem (G/T/H/B)
task.spawn(SonsJogo.iniciar) -- sons de levar dano, morrer e comprar
task.spawn(SonsVeiculos.iniciar) -- motor, partida, derrapagem e buzina (H) dos veículos
task.spawn(Passos.iniciar) -- som dos passos variado pelo chão (o "Running" do Roblox fica mudo)
task.spawn(DicaMira.iniciar, gui) -- dica do 1º dia: mirar (botão direito) para acertar mais
task.spawn(SaqueChaoUI.iniciar, gui) -- mochila no chão: toque no E abre, segurar pega tudo
task.spawn(ControlesToque.iniciar) -- celular: botão ATIRAR, 🎯, 🔄, 🏃, 🤸, 🧎 em volta do pulo
task.spawn(Tutorial.iniciar, gui) -- 🎓 tutorial guiado do jogador novo (cartão + GPS)
task.spawn(Desempenho.iniciar) -- leveza: só luzes e fios de perto; modo leve no celular (sem Bloom, letreiros perto)
