--[[
	MONTAR CIDADE — coloca os modelos da Kenney (ruas, prédios, casas, postes, árvores)
	em volta dos prédios do jogo. Gerado automaticamente; o layout está na tabela PECAS.

	COMO USAR
	1. Importe os modelos (.glb) da Kenney no Studio e coloque todos numa pasta
	   ServerStorage > KitCidade (o script também acha os que ficaram soltos no Workspace).
	2. Aperte Play: a cidade é montada sozinha.
	   Para VER no modo de edição, cole na barra de comandos (View > Command Bar):
	       require(game.ServerStorage.MontarCidade).montar(true)
	   (cria a pasta Workspace > CidadeGerada; apague-a antes de publicar, o jogo monta de novo ao rodar)

	AJUSTES
	- ESCALA: quantos studs vale 1 bloco da Kenney (rua = 1 bloco).
	- FRENTE: se as fachadas dos prédios ficarem de costas para a rua, troque para 180.
]]
local ServerStorage = game:GetService("ServerStorage")

local MontarCidade = {}

local ESCALA = 20
local FRENTE = 0 -- graus extras de giro só para prédios e casas

-- largura original de cada modelo (eixo X, em blocos Kenney) para acertar o tamanho
local LARGURA = {
	["construction-cone"] = 0.074,
	["dumpster"] = 0.275,
	["light-square"] = 0.05,
	["light-square-double"] = 0.05,
	["road-crossing"] = 1.0,
	["road-crossroad"] = 1.0,
	["road-end"] = 1.0,
	["road-straight"] = 1.0,
	["traffic-light"] = 0.118,
	["tree-large"] = 0.21,
	["tree-small"] = 0.21,
}

-- casas e prédios novos (ServerStorage > CasasCidade, { giro extra para a frente ficar em +Z, escala }
local REAIS = {
	["casa-canada-1"] = { -90, 0.75 },
	["casa-canada-2"] = { -90, 0.75 },
	["casa-palm"] = { 0, 0.65 },
	["predio-loja"] = { -90, 0.8 },
}

-- lojas coladas nas avenidas (montadas por ServerStorage.Fachadas): { x, z, giro, largura, andares, estilo, nome }
local LOJAS = {
	{ 39, -285.0, -90, 22, 3, 3, "LANCHONETE" },
	{ 39, -267.0, -90, 14, 3, 6, "ACADEMIA" },
	{ 39, -253.0, -90, 14, 3, 1, "PENHORES" },
	{ 39, -235.0, -90, 22, 2, 4, "PADARIA" },
	{ 39, -212.0, -90, 24, 3, 4, "CASA DE CÂMBIO" },
	{ 39, -191.0, -90, 18, 3, 5, "HAMBÚRGUER" },
	{ 39, -172.0, -90, 20, 3, 3, "MATERIAL DE CONSTRUÇÃO" },
	{ 39, -154.0, -90, 16, 2, 6, "CHAVEIRO" },
	{ 39, 256.0, -90, 24, 4, 1, "DROGARIA" },
	{ 39, 275.0, -90, 14, 4, 6, "PASTELARIA" },
	{ -39, -287.0, 90, 18, 4, 4, "ELETRÔNICOS" },
	{ -39, -266.0, 90, 24, 3, 1, "SORVETERIA" },
	{ -39, -244.0, 90, 20, 3, 2, "TATUAGEM" },
	{ -39, -223.0, 90, 22, 2, 4, "FARMÁCIA" },
	{ -39, -205.0, 90, 14, 2, 3, "ÓTICA" },
	{ -39, -190.0, 90, 16, 4, 2, "SALÃO DE BELEZA" },
	{ -39, -172.0, 90, 20, 3, 4, "MERCADINHO" },
	{ -39, -155.0, 90, 14, 2, 4, "LOTÉRICA" },
	{ -39, 141.0, 90, 18, 4, 4, "PET SHOP" },
	{ -39, 158.0, 90, 16, 2, 1, "PIZZARIA" },
	{ -39, 174.0, 90, 16, 2, 2, "CELULARES" },
	{ -39, 194.0, 90, 24, 2, 1, "PAPELARIA" },
	{ -39, 216.0, 90, 20, 3, 2, "BARBEARIA" },
	{ -39, 235.0, 90, 18, 3, 1, "AÇOUGUE" },
	{ -39, 252.0, 90, 16, 3, 5, "MODA JOVEM" },
	{ -39, 269.0, 90, 18, 3, 5, "SAPATARIA" },
	{ -39, 287.0, 90, 18, 2, 6, "BAR DO ZÉ" },
	{ -289.0, 39, 180, 14, 3, 6, "LAN HOUSE" },
	{ -272.0, 39, 180, 20, 2, 1, "LOTÉRICA" },
	{ -252.0, 39, 180, 20, 3, 4, "SALÃO DE BELEZA" },
	{ -232.0, 39, 180, 20, 3, 1, "DROGARIA" },
	{ -214.0, 39, 180, 16, 2, 6, "SAPATARIA" },
	{ -197.0, 39, 180, 18, 4, 3, "BAR DO ZÉ" },
	{ 220.0, 39, 180, 16, 4, 5, "PADARIA" },
	{ 235.0, 39, 180, 14, 3, 3, "AÇOUGUE" },
	{ 254.0, 39, 180, 24, 2, 6, "SORVETERIA" },
	{ 275.0, 39, 180, 18, 3, 3, "LANCHONETE" },
	{ -284.0, -39, 0, 24, 2, 5, "MATERIAL DE CONSTRUÇÃO" },
	{ -264.0, -39, 0, 16, 2, 4, "FARMÁCIA" },
	{ -244.0, -39, 0, 24, 2, 2, "MERCADINHO" },
	{ -221.0, -39, 0, 22, 3, 3, "PENHORES" },
	{ -198.0, -39, 0, 24, 2, 1, "TATUAGEM" },
	{ 264.0, -39, 0, 16, 3, 5, "BARBEARIA" },
	{ 283.0, -39, 0, 22, 2, 4, "PET SHOP" },
}
-- calçadas largas na frente das lojas: { x, z, giro, comprimento, largura }
local CALCADAS = {
	{ 34.4, -221.0, -90, 150, 9.2 },
	{ 34.4, 263.0, -90, 38, 9.2 },
	{ -34.4, -222.0, 90, 148, 9.2 },
	{ -34.4, 214.0, 90, 164, 9.2 },
	{ -242.0, 34.4, 180, 108, 9.2 },
	{ 248.0, 34.4, 180, 72, 9.2 },
	{ -241.0, -34.4, 0, 110, 9.2 },
	{ 275.0, -34.4, 0, 38, 9.2 },
}
-- placas azuis de estacionamento: { x, z, giro }
local PLACAS_P = {
	{ 33.6, -274, -90 },
	{ 33.6, -246, -90 },
	{ 33.6, -218, -90 },
	{ 33.6, -190, -90 },
	{ 33.6, -162, -90 },
	{ 33.6, 266, -90 },
	{ -33.6, -274, 90 },
	{ -33.6, -246, 90 },
	{ -33.6, -218, 90 },
	{ -33.6, -190, 90 },
	{ -33.6, -162, 90 },
	{ -33.6, 154, 90 },
	{ -33.6, 182, 90 },
	{ -33.6, 210, 90 },
	{ -33.6, 238, 90 },
	{ -33.6, 266, 90 },
	{ -274, 33.6, 180 },
	{ -246, 33.6, 180 },
	{ -218, 33.6, 180 },
	{ 234, 33.6, 180 },
	{ 262, 33.6, 180 },
	{ -274, -33.6, 0 },
	{ -246, -33.6, 0 },
	{ -218, -33.6, 0 },
	{ 278, -33.6, 0 },
}

-- { modelo, x, z, giro em graus }
local PECAS = {
	{ "road-end", -300, -120, 0 },
	{ "road-straight", -280, -120, 0 },
	{ "road-straight", -260, -120, 0 },
	{ "road-straight", -240, -120, 0 },
	{ "road-straight", -220, -120, 0 },
	{ "road-straight", -200, -120, 0 },
	{ "road-crossing", -180, -120, 0 },
	{ "road-crossroad", -160, -120, 0 },
	{ "road-crossing", -140, -120, 0 },
	{ "road-straight", -120, -120, 0 },
	{ "road-straight", -100, -120, 0 },
	{ "road-straight", -80, -120, 0 },
	{ "road-straight", -60, -120, 0 },
	{ "road-crossing", -40, -120, 0 },
	{ "road-crossroad", -20, -120, 0 },
	{ "road-crossing", 0, -120, 0 },
	{ "road-crossroad", 20, -120, 0 },
	{ "road-crossing", 40, -120, 0 },
	{ "road-straight", 60, -120, 0 },
	{ "road-straight", 80, -120, 0 },
	{ "road-straight", 100, -120, 0 },
	{ "road-straight", 120, -120, 0 },
	{ "road-straight", 140, -120, 0 },
	{ "road-straight", 160, -120, 0 },
	{ "road-crossing", 180, -120, 0 },
	{ "road-crossroad", 200, -120, 0 },
	{ "road-crossing", 220, -120, 0 },
	{ "road-straight", 240, -120, 0 },
	{ "road-straight", 260, -120, 0 },
	{ "road-straight", 280, -120, 0 },
	{ "road-end", 300, -120, 180 },
	{ "road-end", -300, -20, 0 },
	{ "road-straight", -280, -20, 0 },
	{ "road-straight", -260, -20, 0 },
	{ "road-straight", -240, -20, 0 },
	{ "road-straight", -220, -20, 0 },
	{ "road-straight", -200, -20, 0 },
	{ "road-crossing", -180, -20, 0 },
	{ "road-crossroad", -160, -20, 0 },
	{ "road-crossing", -140, -20, 0 },
	{ "road-straight", -120, -20, 0 },
	{ "road-straight", -100, -20, 0 },
	{ "road-straight", -80, -20, 0 },
	{ "road-straight", -60, -20, 0 },
	{ "road-crossing", -40, -20, 0 },
	{ "road-crossroad", -20, -20, 0 },
	{ "road-crossing", 0, -20, 0 },
	{ "road-crossroad", 20, -20, 0 },
	{ "road-crossing", 40, -20, 0 },
	{ "road-straight", 60, -20, 0 },
	{ "road-straight", 80, -20, 0 },
	{ "road-straight", 100, -20, 0 },
	{ "road-straight", 120, -20, 0 },
	{ "road-straight", 140, -20, 0 },
	{ "road-straight", 160, -20, 0 },
	{ "road-crossing", 180, -20, 0 },
	{ "road-crossroad", 200, -20, 0 },
	{ "road-crossing", 220, -20, 0 },
	{ "road-straight", 240, -20, 0 },
	{ "road-straight", 260, -20, 0 },
	{ "road-straight", 280, -20, 0 },
	{ "road-end", 300, -20, 180 },
	{ "road-end", -300, 20, 0 },
	{ "road-straight", -280, 20, 0 },
	{ "road-straight", -260, 20, 0 },
	{ "road-straight", -240, 20, 0 },
	{ "road-straight", -220, 20, 0 },
	{ "road-straight", -200, 20, 0 },
	{ "road-crossing", -180, 20, 0 },
	{ "road-crossroad", -160, 20, 0 },
	{ "road-crossing", -140, 20, 0 },
	{ "road-straight", -120, 20, 0 },
	{ "road-straight", -100, 20, 0 },
	{ "road-straight", -80, 20, 0 },
	{ "road-straight", -60, 20, 0 },
	{ "road-crossing", -40, 20, 0 },
	{ "road-crossroad", -20, 20, 0 },
	{ "road-crossing", 0, 20, 0 },
	{ "road-crossroad", 20, 20, 0 },
	{ "road-crossing", 40, 20, 0 },
	{ "road-straight", 60, 20, 0 },
	{ "road-straight", 80, 20, 0 },
	{ "road-straight", 100, 20, 0 },
	{ "road-straight", 120, 20, 0 },
	{ "road-straight", 140, 20, 0 },
	{ "road-straight", 160, 20, 0 },
	{ "road-crossing", 180, 20, 0 },
	{ "road-crossroad", 200, 20, 0 },
	{ "road-crossing", 220, 20, 0 },
	{ "road-straight", 240, 20, 0 },
	{ "road-straight", 260, 20, 0 },
	{ "road-straight", 280, 20, 0 },
	{ "road-end", 300, 20, 180 },
	{ "road-end", -300, 120, 0 },
	{ "road-straight", -280, 120, 0 },
	{ "road-straight", -260, 120, 0 },
	{ "road-straight", -240, 120, 0 },
	{ "road-straight", -220, 120, 0 },
	{ "road-straight", -200, 120, 0 },
	{ "road-crossing", -180, 120, 0 },
	{ "road-crossroad", -160, 120, 0 },
	{ "road-crossing", -140, 120, 0 },
	{ "road-straight", -120, 120, 0 },
	{ "road-straight", -100, 120, 0 },
	{ "road-straight", -80, 120, 0 },
	{ "road-straight", -60, 120, 0 },
	{ "road-crossing", -40, 120, 0 },
	{ "road-crossroad", -20, 120, 0 },
	{ "road-crossing", 0, 120, 0 },
	{ "road-crossroad", 20, 120, 0 },
	{ "road-crossing", 40, 120, 0 },
	{ "road-straight", 60, 120, 0 },
	{ "road-straight", 80, 120, 0 },
	{ "road-straight", 100, 120, 0 },
	{ "road-straight", 120, 120, 0 },
	{ "road-straight", 140, 120, 0 },
	{ "road-straight", 160, 120, 0 },
	{ "road-crossing", 180, 120, 0 },
	{ "road-crossroad", 200, 120, 0 },
	{ "road-crossing", 220, 120, 0 },
	{ "road-straight", 240, 120, 0 },
	{ "road-straight", 260, 120, 0 },
	{ "road-straight", 280, 120, 0 },
	{ "road-end", 300, 120, 180 },
	{ "road-end", -160, -300, -90 },
	{ "road-straight", -160, -280, 90 },
	{ "road-straight", -160, -260, 90 },
	{ "road-straight", -160, -240, 90 },
	{ "road-straight", -160, -220, 90 },
	{ "road-straight", -160, -200, 90 },
	{ "road-straight", -160, -180, 90 },
	{ "road-straight", -160, -160, 90 },
	{ "road-crossing", -160, -140, 90 },
	{ "road-crossing", -160, -100, 90 },
	{ "road-straight", -160, -80, 90 },
	{ "road-straight", -160, -60, 90 },
	{ "road-crossing", -160, -40, 90 },
	{ "road-crossing", -160, 0, 90 },
	{ "road-crossing", -160, 40, 90 },
	{ "road-straight", -160, 60, 90 },
	{ "road-straight", -160, 80, 90 },
	{ "road-crossing", -160, 100, 90 },
	{ "road-crossing", -160, 140, 90 },
	{ "road-straight", -160, 160, 90 },
	{ "road-straight", -160, 180, 90 },
	{ "road-straight", -160, 200, 90 },
	{ "road-straight", -160, 220, 90 },
	{ "road-straight", -160, 240, 90 },
	{ "road-straight", -160, 260, 90 },
	{ "road-straight", -160, 280, 90 },
	{ "road-end", -160, 300, 90 },
	{ "road-end", -20, -300, -90 },
	{ "road-straight", -20, -280, 90 },
	{ "road-straight", -20, -260, 90 },
	{ "road-straight", -20, -240, 90 },
	{ "road-straight", -20, -220, 90 },
	{ "road-straight", -20, -200, 90 },
	{ "road-straight", -20, -180, 90 },
	{ "road-straight", -20, -160, 90 },
	{ "road-crossing", -20, -140, 90 },
	{ "road-crossing", -20, -100, 90 },
	{ "road-straight", -20, -80, 90 },
	{ "road-straight", -20, -60, 90 },
	{ "road-crossing", -20, -40, 90 },
	{ "road-crossing", -20, 0, 90 },
	{ "road-crossing", -20, 40, 90 },
	{ "road-straight", -20, 60, 90 },
	{ "road-straight", -20, 80, 90 },
	{ "road-crossing", -20, 100, 90 },
	{ "road-crossing", -20, 140, 90 },
	{ "road-straight", -20, 160, 90 },
	{ "road-straight", -20, 180, 90 },
	{ "road-straight", -20, 200, 90 },
	{ "road-straight", -20, 220, 90 },
	{ "road-straight", -20, 240, 90 },
	{ "road-straight", -20, 260, 90 },
	{ "road-straight", -20, 280, 90 },
	{ "road-end", -20, 300, 90 },
	{ "road-end", 20, -300, -90 },
	{ "road-straight", 20, -280, 90 },
	{ "road-straight", 20, -260, 90 },
	{ "road-straight", 20, -240, 90 },
	{ "road-straight", 20, -220, 90 },
	{ "road-straight", 20, -200, 90 },
	{ "road-straight", 20, -180, 90 },
	{ "road-straight", 20, -160, 90 },
	{ "road-crossing", 20, -140, 90 },
	{ "road-crossing", 20, -100, 90 },
	{ "road-straight", 20, -80, 90 },
	{ "road-straight", 20, -60, 90 },
	{ "road-crossing", 20, -40, 90 },
	{ "road-crossing", 20, 0, 90 },
	{ "road-crossing", 20, 40, 90 },
	{ "road-straight", 20, 60, 90 },
	{ "road-straight", 20, 80, 90 },
	{ "road-crossing", 20, 100, 90 },
	{ "road-crossing", 20, 140, 90 },
	{ "road-straight", 20, 160, 90 },
	{ "road-straight", 20, 180, 90 },
	{ "road-straight", 20, 200, 90 },
	{ "road-straight", 20, 220, 90 },
	{ "road-straight", 20, 240, 90 },
	{ "road-straight", 20, 260, 90 },
	{ "road-straight", 20, 280, 90 },
	{ "road-end", 20, 300, 90 },
	{ "road-end", 200, -300, -90 },
	{ "road-straight", 200, -280, 90 },
	{ "road-straight", 200, -260, 90 },
	{ "road-straight", 200, -240, 90 },
	{ "road-straight", 200, -220, 90 },
	{ "road-straight", 200, -200, 90 },
	{ "road-straight", 200, -180, 90 },
	{ "road-straight", 200, -160, 90 },
	{ "road-crossing", 200, -140, 90 },
	{ "road-crossing", 200, -100, 90 },
	{ "road-straight", 200, -80, 90 },
	{ "road-straight", 200, -60, 90 },
	{ "road-crossing", 200, -40, 90 },
	{ "road-crossing", 200, 0, 90 },
	{ "road-crossing", 200, 40, 90 },
	{ "road-straight", 200, 60, 90 },
	{ "road-straight", 200, 80, 90 },
	{ "road-crossing", 200, 100, 90 },
	{ "road-crossing", 200, 140, 90 },
	{ "road-straight", 200, 160, 90 },
	{ "road-straight", 200, 180, 90 },
	{ "road-straight", 200, 200, 90 },
	{ "road-straight", 200, 220, 90 },
	{ "road-straight", 200, 240, 90 },
	{ "road-straight", 200, 260, 90 },
	{ "road-straight", 200, 280, 90 },
	{ "road-end", 200, 300, 90 },
	{ "light-square", -270, -109, 0 },
	{ "light-square", -240, -131, 180 },
	{ "light-square", -210, -109, 0 },
	{ "light-square", -120, -131, 180 },
	{ "light-square", -90, -109, 0 },
	{ "light-square", -60, -131, 180 },
	{ "light-square", 60, -131, 180 },
	{ "light-square", 90, -109, 0 },
	{ "light-square", 120, -131, 180 },
	{ "light-square", 150, -109, 0 },
	{ "light-square", 240, -131, 180 },
	{ "light-square", 270, -109, 0 },
	{ "light-square", 300, -131, 180 },
	{ "light-square", -270, 31, 0 },
	{ "light-square", -240, -31, 180 },
	{ "light-square", -210, 31, 0 },
	{ "light-square", -120, -31, 180 },
	{ "light-square", -90, 31, 0 },
	{ "light-square", -60, -31, 180 },
	{ "light-square", 60, -31, 180 },
	{ "light-square", 90, 31, 0 },
	{ "light-square", 120, -31, 180 },
	{ "light-square", 150, 31, 0 },
	{ "light-square", 240, -31, 180 },
	{ "light-square", 270, 31, 0 },
	{ "light-square", 300, -31, 180 },
	{ "light-square-double", -280, 0, 0 },
	{ "tree-large", -260, 0, 180 },
	{ "light-square-double", -240, 0, 0 },
	{ "tree-large", -220, 0, 90 },
	{ "light-square-double", -200, 0, 0 },
	{ "light-square-double", -120, 0, 0 },
	{ "tree-large", -100, 0, -90 },
	{ "light-square-double", -80, 0, 0 },
	{ "tree-large", -60, 0, 0 },
	{ "light-square-double", 80, 0, 0 },
	{ "tree-large", 100, 0, 0 },
	{ "light-square-double", 120, 0, 0 },
	{ "tree-large", 140, 0, 0 },
	{ "light-square-double", 160, 0, 0 },
	{ "light-square-double", 240, 0, 0 },
	{ "tree-large", 260, 0, 180 },
	{ "light-square-double", 280, 0, 0 },
	{ "tree-large", 300, 0, 0 },
	{ "light-square", -270, 131, 0 },
	{ "light-square", -240, 109, 180 },
	{ "light-square", -210, 131, 0 },
	{ "light-square", -120, 109, 180 },
	{ "light-square", -90, 131, 0 },
	{ "light-square", -60, 109, 180 },
	{ "light-square", 60, 109, 180 },
	{ "light-square", 90, 131, 0 },
	{ "light-square", 120, 109, 180 },
	{ "light-square", 150, 131, 0 },
	{ "light-square", 240, 109, 180 },
	{ "light-square", 270, 131, 0 },
	{ "light-square", 300, 109, 180 },
	{ "light-square", -149, -270, 90 },
	{ "light-square", -171, -240, -90 },
	{ "light-square", -149, -210, 90 },
	{ "light-square", -171, -180, -90 },
	{ "light-square", -149, -150, 90 },
	{ "light-square", -149, -90, 90 },
	{ "light-square", -171, -60, -90 },
	{ "light-square", -171, 60, -90 },
	{ "light-square", -149, 90, 90 },
	{ "light-square", -149, 150, 90 },
	{ "light-square", -171, 180, -90 },
	{ "light-square", -149, 210, 90 },
	{ "light-square", -171, 240, -90 },
	{ "light-square", -149, 270, 90 },
	{ "light-square", -171, 300, -90 },
	{ "light-square", 31, -270, 90 },
	{ "light-square", -31, -240, -90 },
	{ "light-square", 31, -210, 90 },
	{ "light-square", -31, -180, -90 },
	{ "light-square", 31, -150, 90 },
	{ "light-square", 31, -90, 90 },
	{ "light-square", -31, -60, -90 },
	{ "light-square", -31, 60, -90 },
	{ "light-square", 31, 90, 90 },
	{ "light-square", 31, 150, 90 },
	{ "light-square", -31, 180, -90 },
	{ "light-square", 31, 210, 90 },
	{ "light-square", -31, 240, -90 },
	{ "light-square", 31, 270, 90 },
	{ "light-square", -31, 300, -90 },
	{ "light-square-double", 0, -280, 90 },
	{ "tree-large", 0, -260, 90 },
	{ "light-square-double", 0, -240, 90 },
	{ "tree-large", 0, -220, 0 },
	{ "light-square-double", 0, -200, 90 },
	{ "tree-large", 0, -180, 0 },
	{ "light-square-double", 0, -160, 90 },
	{ "light-square-double", 0, -80, 90 },
	{ "tree-large", 0, -60, -90 },
	{ "light-square-double", 0, 80, 90 },
	{ "light-square-double", 0, 160, 90 },
	{ "tree-large", 0, 180, -90 },
	{ "light-square-double", 0, 200, 90 },
	{ "tree-large", 0, 220, 0 },
	{ "light-square-double", 0, 240, 90 },
	{ "tree-large", 0, 260, 90 },
	{ "light-square-double", 0, 280, 90 },
	{ "tree-large", 0, 300, 0 },
	{ "light-square", 211, -270, 90 },
	{ "light-square", 189, -240, -90 },
	{ "light-square", 211, -210, 90 },
	{ "light-square", 189, -180, -90 },
	{ "light-square", 211, -150, 90 },
	{ "light-square", 211, -90, 90 },
	{ "light-square", 189, -60, -90 },
	{ "light-square", 189, 60, -90 },
	{ "light-square", 211, 90, 90 },
	{ "light-square", 211, 150, 90 },
	{ "light-square", 189, 180, -90 },
	{ "light-square", 211, 210, 90 },
	{ "light-square", 189, 240, -90 },
	{ "light-square", 211, 270, 90 },
	{ "light-square", 189, 300, -90 },
	{ "traffic-light", -149, -109, 180 },
	{ "traffic-light", -171, -131, 0 },
	{ "traffic-light", -149, 31, 180 },
	{ "traffic-light", -171, -31, 0 },
	{ "traffic-light", -149, 131, 180 },
	{ "traffic-light", -171, 109, 0 },
	{ "traffic-light", 31, -109, 180 },
	{ "traffic-light", -31, -131, 0 },
	{ "traffic-light", 31, 31, 180 },
	{ "traffic-light", -31, -31, 0 },
	{ "traffic-light", 31, 131, 180 },
	{ "traffic-light", -31, 109, 0 },
	{ "traffic-light", 211, -109, 180 },
	{ "traffic-light", 189, -131, 0 },
	{ "traffic-light", 211, 31, 180 },
	{ "traffic-light", 189, -31, 0 },
	{ "traffic-light", 211, 131, 180 },
	{ "traffic-light", 189, 109, 0 },
	{ "tree-small", 33.6, -288, 0 },
	{ "tree-small", 33.6, -260, 180 },
	{ "tree-small", 33.6, -232, -90 },
	{ "tree-small", 33.6, -204, 180 },
	{ "tree-small", 33.6, -176, -90 },
	{ "tree-small", 33.6, 252, -90 },
	{ "tree-small", -33.6, -288, 180 },
	{ "tree-small", -33.6, -260, 90 },
	{ "tree-small", -33.6, -232, -90 },
	{ "tree-small", -33.6, -204, 180 },
	{ "tree-small", -33.6, -176, -90 },
	{ "tree-small", -33.6, 140, 0 },
	{ "tree-small", -33.6, 168, -90 },
	{ "tree-small", -33.6, 196, -90 },
	{ "tree-small", -33.6, 224, -90 },
	{ "tree-small", -33.6, 252, -90 },
	{ "tree-small", -33.6, 280, -90 },
	{ "tree-small", -288, 33.6, 90 },
	{ "tree-small", -260, 33.6, 0 },
	{ "tree-small", -232, 33.6, 90 },
	{ "tree-small", -204, 33.6, 180 },
	{ "tree-small", 220, 33.6, 180 },
	{ "tree-small", 248, 33.6, 90 },
	{ "tree-small", 276, 33.6, 180 },
	{ "tree-small", -288, -33.6, -90 },
	{ "tree-small", -260, -33.6, 180 },
	{ "tree-small", -232, -33.6, 90 },
	{ "tree-small", -204, -33.6, 180 },
	{ "tree-small", 264, -33.6, 180 },
	{ "casa-canada-1", -211.0, -85.5, 180 },
	{ "predio-loja", 135.0, -71.0, 180 },
	{ "casa-canada-1", -271.0, -154.5, 0 },
	{ "casa-palm", 143.5, -166.5, 0 },
	{ "casa-canada-1", 238.0, -154.5, 0 },
	{ "predio-loja", -109.0, 169.0, 180 },
	{ "casa-canada-1", -271.0, 85.5, 0 },
	{ "casa-canada-1", -227.0, 85.5, 0 },
	{ "casa-canada-1", 237.0, 85.5, 0 },
	{ "casa-canada-2", -119.5, -260.5, -90 },
	{ "casa-canada-1", -125.5, -206.0, -90 },
	{ "predio-loja", -111.0, 240.0, -90 },
	{ "casa-palm", 153.5, -250.5, 90 },
	{ "casa-canada-2", 159.5, 194.5, 90 },
	{ "tree-small", 232.63, -185.75, 180 },
	{ "tree-large", 279.07, -216.44, 180 },
	{ "tree-small", 101.15, -220.84, 0 },
	{ "tree-large", 221.84, -197.47, 0 },
	{ "tree-small", -180.56, -288.42, 180 },
	{ "tree-large", -72.36, -219.87, -90 },
	{ "tree-large", -190.81, -143.68, -90 },
	{ "tree-small", -80.9, -209.29, -90 },
	{ "tree-small", -180.67, 276.68, 90 },
	{ "tree-small", 81.02, -233.51, -90 },
	{ "tree-small", -184.65, 238.18, -90 },
	{ "tree-large", 245.67, -91.33, 90 },
	{ "tree-small", 265.08, -211.79, 0 },
	{ "tree-large", 226.06, -272.38, 90 },
	{ "tree-small", -179.68, 73.86, -90 },
	{ "tree-small", -242.06, -88.03, 90 },
	{ "tree-small", -218.08, -165.0, -90 },
	{ "tree-large", 272.27, -161.06, 180 },
	{ "tree-large", -80.76, -246.34, 0 },
	{ "tree-large", 276.99, 260.9, 0 },
	{ "tree-large", 288.97, 140.02, 90 },
	{ "tree-large", 285.52, -166.32, 0 },
	{ "tree-small", 242.33, 273.38, 90 },
	{ "tree-small", -251.94, 180.43, 90 },
	{ "tree-large", 127.37, 291.71, -90 },
	{ "tree-small", 160.14, 235.46, 180 },
	{ "tree-large", 291.15, 186.25, 90 },
	{ "tree-large", -187.1, 218.52, 90 },
	{ "tree-small", -274.08, -77.21, 90 },
	{ "tree-small", -91.51, -202.26, -90 },
	{ "tree-small", 89.1, -266.47, 180 },
	{ "tree-small", 223.51, -85.71, 180 },
	{ "tree-small", -269.1, 181.03, 90 },
	{ "tree-small", 105.11, 264.95, 0 },
	{ "tree-small", -74.22, 288.58, 0 },
	{ "tree-large", 138.77, 283.02, 180 },
	{ "tree-small", -288.35, -85.68, -90 },
	{ "tree-large", -290.3, -238.05, 90 },
	{ "tree-small", -229.13, -161.79, 0 },
	{ "tree-small", 104.83, -235.51, 0 },
	{ "tree-large", 257.81, 266.18, 0 },
	{ "tree-large", 96.96, -283.98, 0 },
	{ "tree-small", -209.34, -271.41, 180 },
	{ "tree-large", -281.47, 158.19, -90 },
	{ "tree-large", 284.37, 160.31, 0 },
	{ "dumpster", 232, 214, 0 },
	{ "dumpster", 268, 246, 0 },
	{ "dumpster", -150, -170, 0 },
	{ "dumpster", 40, 92, 0 },
	{ "construction-cone", 212, -40, 0 },
	{ "construction-cone", 216, -40, 0 },
	{ "construction-cone", 220, -40, 0 },
}

-- peças de teste que a cidade de verdade substitui
local PROVISORIOS = { AvenidaPrincipal = true, AvenidaCruzada = true, Faixa = true, Predio = true, Cobertura = true }

local function ehPredio(nome: string): boolean
	return nome:sub(1, 9) == "building-"
end

local function acharKit(): Folder?
	local kit = ServerStorage:FindFirstChild("KitCidade")
	-- modelos importados e esquecidos no Workspace: move para o kit
	for _, obj in workspace:GetChildren() do
		if LARGURA[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
			if not kit then
				kit = Instance.new("Folder")
				kit.Name = "KitCidade"
				kit.Parent = ServerStorage
			end
			obj.Parent = kit
		end
	end
	return kit
end

local function prepararModelo(molde: Instance): Model
	local m = molde:Clone()
	if m:IsA("BasePart") then
		local caixa = Instance.new("Model")
		caixa.Name = molde.Name
		m.Parent = caixa
		m = caixa
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy() -- segurança: modelo de cenário não precisa de script
		end
	end
	return m
end

-- verAgora = true: monta no modo de edição (pela barra de comandos), em Workspace.CidadeGerada
function MontarCidade.montar(verAgora: boolean?)
	local kit = acharKit()
	if not kit or #kit:GetChildren() == 0 then
		warn("[Cidade] Pasta ServerStorage > KitCidade não encontrada ou vazia. Usando o mapa provisório.")
		return false
	end

	local antiga = workspace:FindFirstChild("CidadeGerada")
	if antiga then
		antiga:Destroy()
	end
	for _, obj in workspace:GetChildren() do
		if PROVISORIOS[obj.Name] then
			obj:Destroy()
		end
	end

	local pasta = Instance.new("Folder")
	pasta.Name = "CidadeGerada"
	pasta.Parent = workspace

	-- um molde por modelo, já no tamanho certo
	local moldes, faltando = {}, {}
	for nome, larguraBlocos in LARGURA do
		local original = kit:FindFirstChild(nome)
		if original then
			local m = prepararModelo(original)
			local tamanho = m:GetExtentsSize()
			if tamanho.X > 0 then
				m:ScaleTo(m:GetScale() * (larguraBlocos * ESCALA) / tamanho.X)
			end
			moldes[nome] = m
		else
			table.insert(faltando, nome)
		end
	end
	-- casas/prédios novos: tamanho real (sem escala), da pasta ServerStorage > CasasCidade
	local casas = ServerStorage:FindFirstChild("CasasCidade")
	for nome in REAIS do
		local original = casas and casas:FindFirstChild(nome)
		if original then
			local m = prepararModelo(original)
			local escala = REAIS[nome][2]
			if escala ~= 1 then
				m:ScaleTo(m:GetScale() * escala)
			end
			moldes[nome] = m
		else
			table.insert(faltando, nome)
		end
	end
	if #faltando > 0 then
		warn("[Cidade] Modelos que faltam no KitCidade/CasasCidade (essas peças ficam de fora): " .. table.concat(faltando, ", "))
	end

	local colocadas = 0
	for i, p in PECAS do
		local molde = moldes[p[1]]
		if molde then
			local m = molde:Clone()
			-- encosta a base no chão (y = 0) e gira em volta do centro
			local cf, tamanho = m:GetBoundingBox()
			local pivo = m:GetPivot()
			local base = cf.Position - Vector3.new(0, tamanho.Y / 2, 0)
			local deslocamento = pivo.Position - base
			local giro = p[4] + (if REAIS[p[1]] then REAIS[p[1]][1] elseif ehPredio(p[1]) then FRENTE else 0)
			m:PivotTo(CFrame.new(p[2], 0, p[3]) * CFrame.Angles(0, math.rad(giro), 0) * CFrame.new(deslocamento) * pivo.Rotation)
			m.Parent = pasta
			colocadas += 1
			if verAgora == nil and i % 60 == 0 then
				task.wait() -- não trava o servidor enquanto monta
			end
		end
	end
	for _, m in moldes do
		m:Destroy()
	end
	local Fachadas = ServerStorage:FindFirstChild("Fachadas")
	if Fachadas then
		local ok, erro = pcall(function()
			require(Fachadas).montar(LOJAS, CALCADAS, PLACAS_P, pasta, verAgora)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar as lojas: " .. tostring(erro))
		end
	end
	print(("[Cidade] Cidade montada: %d peças, %d lojas."):format(colocadas, #LOJAS))
	return true
end

return MontarCidade
