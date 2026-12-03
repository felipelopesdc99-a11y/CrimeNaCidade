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
local TEXTURA_RUA = "rbxassetid://119707905118280" -- ruas com asfalto escuro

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
	["casa-palm"] = { 0, 0.65 },
}

-- lojas coladas nas avenidas (montadas por ServerStorage.Fachadas): { x, z, giro, largura, andares, estilo, nome }
local LOJAS = {
	{ 39, 264.0, -90, 24, 3, 4, "MERCADINHO" },
	{ 39, 286.0, -90, 20, 3, 6, "" },
	{ -39, -288.0, 90, 16, 2, 4, "SALÃO DE BELEZA" },
	{ -39, -272.0, 90, 16, 2, 1, "BAR DO ZÉ" },
	{ -39, -257.0, 90, 14, 2, 5, "DROGARIA" },
	{ -39, -243.0, 90, 14, 3, 1, "CASA DE CÂMBIO" },
	{ -39, -228.0, 90, 16, 4, 6, "PASTELARIA" },
	{ -39, -211.0, 90, 18, 3, 4, "TATUAGEM" },
	{ -39, -195.0, 90, 14, 2, 4, "FARMÁCIA" },
	{ -39, -178.0, 90, 20, 3, 2, "MODA JOVEM" },
	{ -39, -161.0, 90, 14, 4, 3, "PENHORES" },
	{ -39, -144.0, 90, 20, 4, 1, "CHAVEIRO" },
	{ -205.0, 39, 180, 14, 3, 5, "ÓTICA" },
	{ -191.0, 39, 180, 14, 3, 4, "BARBEARIA" },
	{ -50.0, 39, 180, 20, 4, 4, "HAMBÚRGUER" },
	{ 172.0, 39, 180, 24, 3, 5, "" },
	{ 221.0, 39, 180, 18, 4, 1, "ACADEMIA" },
	{ 238.0, 39, 180, 16, 2, 3, "" },
	{ 253.0, 39, 180, 14, 3, 2, "LOTÉRICA" },
	{ 270.0, 39, 180, 20, 4, 3, "CELULARES" },
	{ -140.0, -39, 0, 16, 3, 5, "PET SHOP" },
	{ 157.0, -39, 0, 18, 4, 1, "SORVETERIA" },
	{ 175.0, -39, 0, 18, 3, 1, "AÇOUGUE" },
	{ 273.0, -39, 0, 18, 4, 5, "PIZZARIA" },
	{ -141, -284.0, -90, 24, 4, 5, "PAPELARIA" },
	{ -141, -262.0, -90, 20, 3, 4, "LAN HOUSE" },
	{ -141, -244.0, -90, 16, 3, 6, "ELETRÔNICOS" },
	{ -141, -228.0, -90, 16, 2, 6, "SAPATARIA" },
	{ -141, -209.0, -90, 22, 4, 6, "LANCHONETE" },
	{ -141, -187.0, -90, 14, 2, 6, "" },
	{ -141, -97.0, -90, 22, 4, 5, "" },
	{ -141, -79.0, -90, 14, 4, 3, "MATERIAL DE CONSTRUÇÃO" },
	{ -179, -284.0, 90, 24, 3, 6, "PADARIA" },
	{ -179, -171.0, 90, 18, 3, 6, "DROGARIA" },
	{ -179, -153.0, 90, 18, 3, 5, "" },
	{ -179, 74.0, 90, 20, 4, 4, "LANCHONETE" },
	{ -179, 93.0, 90, 18, 3, 4, "ÓTICA" },
	{ 219, -288.0, -90, 16, 4, 6, "PADARIA" },
	{ 219, -268.0, -90, 24, 3, 6, "ACADEMIA" },
	{ 219, -247.0, -90, 18, 4, 6, "PASTELARIA" },
	{ 219, -231.0, -90, 14, 2, 5, "" },
	{ 219, -213.0, -90, 22, 3, 2, "" },
	{ 219, -191.0, -90, 22, 2, 3, "" },
	{ 219, -170.0, -90, 20, 3, 6, "BARBEARIA" },
	{ 219, -152.0, -90, 16, 3, 5, "HAMBÚRGUER" },
	{ 219, -96.0, -90, 24, 3, 2, "MERCADINHO" },
	{ 219, -46.0, -90, 20, 3, 3, "" },
	{ 219, 72.0, -90, 16, 2, 2, "CASA DE CÂMBIO" },
	{ 219, 90.0, -90, 20, 2, 2, "CHAVEIRO" },
	{ 219, 203.0, -90, 14, 2, 3, "" },
	{ 219, 262.0, -90, 24, 3, 5, "" },
	{ 219, 284.0, -90, 20, 3, 6, "" },
	{ 181, -99.0, 90, 18, 4, 5, "PIZZARIA" },
	{ 181, -82.0, 90, 16, 3, 4, "AÇOUGUE" },
	{ 181, 142.0, 90, 16, 3, 5, "" },
	{ 181, 158.0, 90, 16, 3, 3, "" },
	{ 181, 174.0, 90, 16, 4, 6, "LAN HOUSE" },
	{ 181, 189.0, 90, 14, 4, 1, "ELETRÔNICOS" },
	{ 181, 203.0, 90, 14, 2, 2, "BAR DO ZÉ" },
	{ 181, 220.0, 90, 20, 3, 3, "" },
	{ 181, 238.0, 90, 16, 2, 5, "" },
	{ 181, 257.0, 90, 22, 3, 3, "LOTÉRICA" },
	{ 181, 279.0, 90, 22, 3, 3, "FARMÁCIA" },
	{ 275.0, -101, 180, 22, 4, 6, "PAPELARIA" },
	{ -285.0, -139, 0, 22, 3, 6, "PET SHOP" },
	{ -265.0, -139, 0, 18, 3, 2, "SAPATARIA" },
	{ -249.0, -139, 0, 14, 2, 4, "CELULARES" },
	{ -232.0, -139, 0, 20, 3, 5, "MODA JOVEM" },
	{ -212.0, -139, 0, 20, 3, 4, "MATERIAL DE CONSTRUÇÃO" },
	{ -83.0, -139, 0, 14, 3, 4, "" },
	{ 251.0, -139, 0, 14, 3, 5, "" },
	{ 270.0, -139, 0, 24, 3, 3, "PENHORES" },
	{ 289.0, -139, 0, 14, 3, 5, "TATUAGEM" },
	{ -289.0, 139, 180, 14, 2, 3, "SORVETERIA" },
	{ -275.0, 139, 180, 14, 4, 2, "" },
	{ -258.0, 139, 180, 20, 4, 2, "" },
	{ -240.0, 139, 180, 16, 3, 4, "SALÃO DE BELEZA" },
	{ 279.0, 139, 180, 14, 3, 1, "CASA DE CÂMBIO" },
	{ -49.0, 101, 0, 22, 3, 1, "" },
	{ 174.0, 101, 0, 24, 3, 2, "PENHORES" },
	{ 254.0, 101, 0, 24, 3, 2, "BARBEARIA" },
	{ 275.0, 101, 0, 18, 3, 6, "LOTÉRICA" },
}
-- calçadas largas na frente das lojas: { x, z, giro, comprimento, largura }
local CALCADAS = {
	{ 34.4, 274.0, -90, 44, 9.2 },
	{ -34.4, -215.0, 90, 162, 9.2 },
	{ -198.0, 34.4, 180, 28, 9.2 },
	{ -50.0, 34.4, 180, 20, 9.2 },
	{ 172.0, 34.4, 180, 24, 9.2 },
	{ 246.0, 34.4, 180, 68, 9.2 },
	{ -140.0, -34.4, 0, 16, 9.2 },
	{ 166.0, -34.4, 0, 36, 9.2 },
	{ 273.0, -34.4, 0, 18, 9.2 },
	{ -145.6, -247.0, -90, 98, 9.2 },
	{ -145.6, -187.0, -90, 14, 9.2 },
	{ -145.6, -90.0, -90, 36, 9.2 },
	{ -174.4, -284.0, 90, 24, 9.2 },
	{ -174.4, -162.0, 90, 36, 9.2 },
	{ -174.4, 83.0, 90, 38, 9.2 },
	{ 214.4, -220.0, -90, 152, 9.2 },
	{ 214.4, -96.0, -90, 24, 9.2 },
	{ 214.4, -46.0, -90, 20, 9.2 },
	{ 214.4, 82.0, -90, 36, 9.2 },
	{ 214.4, 203.0, -90, 14, 9.2 },
	{ 214.4, 272.0, -90, 44, 9.2 },
	{ 185.6, -91.0, 90, 34, 9.2 },
	{ 185.6, 212.0, 90, 156, 9.2 },
	{ 275.0, -105.6, 180, 22, 9.2 },
	{ -249.0, -134.4, 0, 94, 9.2 },
	{ -83.0, -134.4, 0, 14, 9.2 },
	{ 270.0, -134.4, 0, 52, 9.2 },
	{ -264.0, 134.4, 180, 64, 9.2 },
	{ 279.0, 134.4, 180, 14, 9.2 },
	{ -49.0, 105.6, 0, 22, 9.2 },
	{ 174.0, 105.6, 0, 24, 9.2 },
	{ 263.0, 105.6, 0, 42, 9.2 },
}
-- parque: { xmin, xmax, zmin, zmax, quadraX, quadraZ } (montado por ServerStorage.Parque)
local PARQUE = { 36, 186, -296, -134, 151.0, -259.0 }
-- placas azuis de estacionamento: { x, z, giro }
local PLACAS_P = {
	{ 33.6, 274, -90 },
	{ -33.6, -274, 90 },
	{ -33.6, -246, 90 },
	{ -33.6, -218, 90 },
	{ -33.6, -190, 90 },
	{ -33.6, -162, 90 },
	{ 234, 33.6, 180 },
	{ 262, 33.6, 180 },
	{ 170, -33.6, 0 },
	{ -146.4, -274, -90 },
	{ -146.4, -246, -90 },
	{ -146.4, -218, -90 },
	{ -146.4, -86, -90 },
	{ -173.6, -158, 90 },
	{ -173.6, 86, 90 },
	{ 213.6, -274, -90 },
	{ 213.6, -246, -90 },
	{ 213.6, -218, -90 },
	{ 213.6, -190, -90 },
	{ 213.6, -162, -90 },
	{ 213.6, 86, -90 },
	{ 213.6, 272, -90 },
	{ 186.4, -86, 90 },
	{ 186.4, 156, 90 },
	{ 186.4, 184, 90 },
	{ 186.4, 212, 90 },
	{ 186.4, 240, 90 },
	{ 186.4, 268, 90 },
	{ -274, -133.6, 0 },
	{ -246, -133.6, 0 },
	{ -218, -133.6, 0 },
	{ 266, -133.6, 0 },
	{ -274, 133.6, 180 },
	{ -246, 133.6, 180 },
	{ 264, 106.4, 0 },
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
	{ "tree-small", 33.6, 260, -90 },
	{ "tree-small", 33.6, 288, 0 },
	{ "tree-small", -33.6, -288, 180 },
	{ "tree-small", -33.6, -260, 90 },
	{ "tree-small", -33.6, -232, 0 },
	{ "tree-small", -33.6, -204, 180 },
	{ "tree-small", -33.6, -176, 0 },
	{ "tree-small", -33.6, -148, 180 },
	{ "tree-small", -204, 33.6, 0 },
	{ "tree-small", -52, 33.6, 90 },
	{ "tree-small", 168, 33.6, -90 },
	{ "tree-small", 220, 33.6, 90 },
	{ "tree-small", 248, 33.6, -90 },
	{ "tree-small", -140, -33.6, 180 },
	{ "tree-small", 156, -33.6, -90 },
	{ "tree-small", 272, -33.6, 90 },
	{ "tree-small", -146.4, -288, 90 },
	{ "tree-small", -146.4, -260, 0 },
	{ "tree-small", -146.4, -232, 90 },
	{ "tree-small", -146.4, -100, 180 },
	{ "tree-small", -173.6, -288, -90 },
	{ "tree-small", -173.6, -172, 90 },
	{ "tree-small", -173.6, 72, 180 },
	{ "tree-small", 213.6, -288, 0 },
	{ "tree-small", 213.6, -260, -90 },
	{ "tree-small", 213.6, -232, 180 },
	{ "tree-small", 213.6, -204, 0 },
	{ "tree-small", 213.6, -176, 0 },
	{ "tree-small", 213.6, -100, 0 },
	{ "tree-small", 213.6, -48, 0 },
	{ "tree-small", 213.6, 72, -90 },
	{ "tree-small", 213.6, 258, 0 },
	{ "tree-small", 213.6, 286, -90 },
	{ "tree-small", 186.4, -100, 0 },
	{ "tree-small", 186.4, 142, 0 },
	{ "tree-small", 186.4, 170, 0 },
	{ "tree-small", 186.4, 198, 180 },
	{ "tree-small", 186.4, 226, 90 },
	{ "tree-small", 186.4, 254, 0 },
	{ "tree-small", 186.4, 282, 180 },
	{ "tree-small", 272, -106.4, 180 },
	{ "tree-small", -288, -133.6, 0 },
	{ "tree-small", -260, -133.6, 90 },
	{ "tree-small", -232, -133.6, 180 },
	{ "tree-small", 252, -133.6, 0 },
	{ "tree-small", 280, -133.6, 0 },
	{ "tree-small", -288, 133.6, 90 },
	{ "tree-small", -260, 133.6, 0 },
	{ "tree-small", -52, 106.4, 90 },
	{ "tree-small", 170, 106.4, 0 },
	{ "tree-small", 250, 106.4, 90 },
	{ "casa-palm", -250.5, -73.5, 180 },
	{ "casa-palm", -96.5, 166.5, 180 },
	{ "casa-canada-1", -125.5, 251.0, -90 },
	{ "casa-canada-1", -54.5, 235.0, 90 },
	{ "tree-small", 151.4, -185.18, 90 },
	{ "tree-small", 170.91, -286.83, 180 },
	{ "tree-large", 145.08, -145.69, -90 },
	{ "tree-small", 77.03, -242.37, -90 },
	{ "tree-large", 53.36, -166.62, -90 },
	{ "tree-large", 54.29, -268.66, 90 },
	{ "tree-small", 167.67, -240.93, -90 },
	{ "tree-large", 67.16, -180.9, -90 },
	{ "tree-small", 84.31, -253.97, 180 },
	{ "tree-large", 165.51, -178.1, 180 },
	{ "tree-small", 99.25, -248.04, 180 },
	{ "tree-small", 71.42, -203.56, 180 },
	{ "tree-large", 124.3, -261.33, -90 },
	{ "tree-large", 156.75, -167.76, -90 },
	{ "tree-large", 65.68, -268.24, -90 },
	{ "tree-large", 135.38, -142.41, 90 },
	{ "tree-small", 79.93, -153.78, -90 },
	{ "tree-large", 149.68, -233.37, 0 },
	{ "tree-large", 46.71, -194.73, 180 },
	{ "tree-large", 51.54, -185.0, 90 },
	{ "tree-large", 58.01, -258.68, 180 },
	{ "tree-large", 53.7, -229.31, 90 },
	{ "tree-large", 91.91, -260.64, 180 },
	{ "tree-large", 148.29, -160.89, 90 },
	{ "tree-small", 58.18, -201.81, -90 },
	{ "tree-large", 156.67, -146.3, -90 },
	{ "tree-large", 124.16, -152.23, 90 },
	{ "tree-large", 65.34, -232.33, 90 },
	{ "tree-large", 177.53, -272.06, -90 },
	{ "tree-large", 90.58, -271.36, 90 },
	{ "tree-large", 43.79, -261.4, -90 },
	{ "tree-large", 71.99, -283.01, -90 },
	{ "tree-small", 177.55, -156.27, 180 },
	{ "tree-large", 78.31, -174.43, 90 },
	{ "tree-large", 138.02, -239.47, -90 },
	{ "tree-small", 58.19, -245.38, 0 },
	{ "tree-small", 143.81, -195.36, 90 },
	{ "tree-small", 178.67, -244.89, -90 },
	{ "tree-large", 83.66, -199.93, -90 },
	{ "tree-large", 176.54, -191.14, -90 },
	{ "tree-small", 57.86, -176.18, 180 },
	{ "tree-large", 85.26, -227.76, 90 },
	{ "tree-large", 175.5, -257.45, 90 },
	{ "tree-small", 176.71, -174.36, -90 },
	{ "tree-small", 135.76, -153.88, 90 },
	{ "tree-small", 124.9, -272.3, 90 },
	{ "tree-small", 162.45, -277.14, 180 },
	{ "tree-small", 51.64, -145.79, 90 },
	{ "tree-small", 45.78, -281.88, 0 },
	{ "tree-large", 75.95, -163.28, -90 },
	{ "tree-large", 149.24, -284.96, 180 },
	{ "tree-small", 126.14, -167.98, 180 },
	{ "tree-large", 93.53, -157.41, 180 },
	{ "tree-large", 126.29, -178.57, 180 },
	{ "tree-large", 94.83, -168.01, 90 },
	{ "tree-large", 286.84, 278.37, -90 },
	{ "tree-small", -266.94, 178.1, -90 },
	{ "tree-small", -244.45, -166.59, 90 },
	{ "tree-large", -254.35, 171.25, 0 },
	{ "tree-large", -245.41, 186.82, -90 },
	{ "tree-small", 93.95, 289.44, 0 },
	{ "tree-small", 152.79, 241.76, 90 },
	{ "tree-large", 109.2, 289.37, -90 },
	{ "tree-large", 289.84, 242.88, 180 },
	{ "tree-large", -81.29, 261.7, -90 },
	{ "tree-large", 153.85, 177.79, -90 },
	{ "tree-large", -289.61, 200.33, -90 },
	{ "tree-large", -186.43, -221.06, 0 },
	{ "tree-large", -93.61, -248.81, -90 },
	{ "tree-large", 81.18, 281.47, 0 },
	{ "tree-large", -46.94, 271.91, -90 },
	{ "tree-large", 270.46, 260.05, 180 },
	{ "tree-large", -77.56, 281.1, -90 },
	{ "tree-large", -230.2, -271.03, 180 },
	{ "tree-small", 113.67, 274.02, 180 },
	{ "tree-small", -48.73, 196.39, 0 },
	{ "tree-large", 127.38, 266.45, -90 },
	{ "tree-small", 287.61, -209.22, 180 },
	{ "tree-large", 86.05, 256.02, 90 },
	{ "tree-small", -227.0, -282.68, -90 },
	{ "tree-large", 96.4, 268.27, 0 },
	{ "tree-small", -70.33, -146.72, -90 },
	{ "tree-large", -94.86, 283.27, 180 },
	{ "tree-large", -112.56, -203.8, 0 },
	{ "tree-small", -238.81, -291.96, 0 },
	{ "tree-large", -82.36, -188.34, -90 },
	{ "tree-small", -278.14, 196.13, 90 },
	{ "tree-large", 263.69, -193.49, 180 },
	{ "tree-large", -74.34, -228.28, 0 },
	{ "tree-small", -37.08, 283.6, -90 },
	{ "tree-small", -206.92, -283.48, -90 },
	{ "tree-small", -92.72, -272.71, -90 },
	{ "tree-large", -73.82, -270.4, 0 },
	{ "tree-small", 147.79, 284.31, 180 },
	{ "tree-large", 246.02, -39.18, 0 },
	{ "tree-small", -279.67, 183.99, 0 },
	{ "tree-large", -67.11, 280.15, 0 },
	{ "tree-small", -37.4, 166.44, 0 },
	{ "tree-small", -267.37, -276.98, 0 },
	{ "tree-small", 284.46, -191.29, 0 },
	{ "tree-small", -72.44, -258.34, 90 },
	{ "tree-large", 258.86, 268.43, -90 },
	{ "tree-small", -223.71, 98.99, 90 },
	{ "tree-large", -47.75, 164.56, 180 },
	{ "tree-small", 276.73, 69.62, 0 },
	{ "tree-large", 258.03, -209.63, 0 },
	{ "tree-small", -82.97, -207.09, 180 },
	{ "tree-small", -90.82, 251.27, -90 },
	{ "tree-large", -287.48, -211.27, -90 },
	{ "tree-small", -179.71, -256.27, -90 },
	{ "tree-small", -110.93, -253.74, 180 },
	{ "tree-large", -184.91, -266.76, -90 },
	{ "tree-large", -70.98, -172.18, 180 },
	{ "tree-small", -41.97, 177.61, 0 },
	{ "tree-large", 280.51, -71.88, 0 },
	{ "tree-large", 277.78, 189.01, 90 },
	{ "tree-small", 257.9, 280.46, 0 },
	{ "tree-small", -103.53, -190.77, -90 },
	{ "tree-small", -262.12, 188.84, 0 },
	{ "tree-small", 290.68, 177.22, 0 },
	{ "tree-large", -243.15, -276.6, 0 },
	{ "tree-large", -211.15, -171.84, 180 },
	{ "tree-small", -97.73, 237.87, 90 },
	{ "tree-small", 153.6, 257.69, 90 },
	{ "tree-small", -257.96, 100.8, -90 },
	{ "tree-large", 282.87, 217.37, -90 },
	{ "tree-small", 286.12, 253.84, 0 },
	{ "tree-small", 271.2, 284.08, 180 },
	{ "tree-small", 114.81, 261.57, 90 },
	{ "tree-small", 288.11, 49.83, 90 },
	{ "tree-large", -69.3, -195.58, 90 },
	{ "tree-small", 70.06, 256.82, -90 },
	{ "tree-large", -202.46, -71.39, -90 },
	{ "tree-small", -84.94, 240.8, 180 },
	{ "tree-small", -122.91, 212.92, 0 },
	{ "tree-small", 273.2, -168.41, 180 },
	{ "tree-small", -196.16, -96.24, 0 },
	{ "tree-small", -290.22, -291.14, 180 },
	{ "tree-small", -291.95, -184.53, 0 },
	{ "tree-large", 133.92, 276.7, 0 },
	{ "tree-small", -264.55, -265.48, -90 },
	{ "tree-large", -139.7, 281.27, 0 },
	{ "tree-small", 150.57, 271.97, 180 },
	{ "tree-large", -138.14, 291.59, -90 },
	{ "tree-large", -278.93, 170.0, -90 },
	{ "tree-small", 277.55, 204.93, 0 },
	{ "tree-large", 253.01, -168.31, -90 },
	{ "tree-small", -96.23, 221.0, 90 },
	{ "tree-small", -42.65, 152.88, 0 },
	{ "tree-large", -95.52, 263.19, 0 },
	{ "tree-large", 258.32, 204.86, 90 },
	{ "tree-small", -197.71, -85.77, 0 },
	{ "tree-large", -177.09, -76.6, -90 },
	{ "tree-large", -90.15, -225.22, 180 },
	{ "tree-small", -113.71, -225.42, -90 },
	{ "tree-large", -242.82, 206.56, -90 },
	{ "tree-large", -229.33, -171.47, 0 },
	{ "tree-small", 250.42, 66.86, 90 },
	{ "tree-small", -136.8, 208.06, 0 },
	{ "tree-small", -112.57, -288.0, 0 },
	{ "tree-large", 66.94, 291.11, 0 },
	{ "tree-small", -83.32, -290.67, 0 },
	{ "tree-small", -38.22, 189.86, -90 },
	{ "tree-small", -106.88, -214.19, -90 },
	{ "tree-small", -264.61, -289.08, 90 },
	{ "tree-large", 153.24, 216.9, 180 },
	{ "tree-small", 291.73, 189.07, -90 },
	{ "tree-small", 290.56, -68.84, 90 },
	{ "tree-large", -192.0, -44.75, 180 },
	{ "tree-small", -180.04, -206.14, 0 },
	{ "tree-small", -84.25, 205.29, -90 },
	{ "tree-large", 219.25, -137.51, -90 },
	{ "tree-small", -77.67, -246.61, 90 },
	{ "tree-large", -289.29, -267.51, -90 },
	{ "tree-small", -86.18, -175.51, 180 },
	{ "tree-small", -105.98, -270.61, 0 },
	{ "tree-large", -291.67, -200.48, -90 },
	{ "tree-small", -208.27, 98.68, -90 },
	{ "tree-large", 142.95, 259.65, -90 },
	{ "tree-large", -127.39, 285.95, 0 },
	{ "tree-small", -255.53, -169.82, 180 },
	{ "tree-small", -291.85, -235.02, -90 },
	{ "tree-large", 289.82, 72.99, 0 },
	{ "tree-small", -177.86, -56.87, 90 },
	{ "tree-small", -98.79, -286.2, 180 },
	{ "tree-small", -111.88, 218.76, 90 },
	{ "tree-small", -287.15, -224.54, 180 },
	{ "tree-small", -182.81, -93.6, 180 },
	{ "tree-large", -190.36, -73.34, 180 },
	{ "tree-small", 67.11, 267.58, 180 },
	{ "tree-large", 153.68, 155.17, 90 },
	{ "tree-small", 98.29, 255.82, 180 },
	{ "tree-small", -179.87, -38.57, 90 },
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
			if nome:sub(1, 5) == "road-" then
				-- asfalto escuro/neutro, calçada cor de concreto (paleta da Kenney recolorida: entregas/PaletaRuaEscura.png)
				for _, d in m:GetDescendants() do
					if d:IsA("MeshPart") then
						d.TextureID = TEXTURA_RUA
					end
				end
				if m:IsA("MeshPart") then
					m.TextureID = TEXTURA_RUA
				end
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
	-- árvores realistas (ServerStorage > ArvoresReais) no lugar das da Kenney, se existirem
	local Arvores = if ServerStorage:FindFirstChild("Arvores") then require(ServerStorage.Arvores :: ModuleScript) :: any else nil
	for i, p in PECAS do
		local molde = moldes[p[1]]
		if Arvores and string.sub(p[1], 1, 5) == "tree-" and Arvores.colocar(p[1], p[2], p[3], pasta) then
			colocadas += 1
		elseif molde then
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
	local Parque = ServerStorage:FindFirstChild("Parque")
	if Parque then
		local ok, erro = pcall(function()
			require(Parque).montar(PARQUE, pasta)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar o parque: " .. tostring(erro))
		end
	end
	print(("[Cidade] Cidade montada: %d peças, %d lojas."):format(colocadas, #LOJAS))
	return true
end

return MontarCidade
