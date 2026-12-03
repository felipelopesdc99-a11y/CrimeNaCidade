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
}

-- lojas coladas nas avenidas (montadas por ServerStorage.Fachadas): { x, z, giro, largura, andares, estilo, nome }
local LOJAS = {
	{ 39, -285.0, -90, 22, 3, 5, "" },
	{ 39, -267.0, -90, 14, 3, 5, "PENHORES" },
	{ 39, -252.0, -90, 16, 3, 4, "LANCHONETE" },
	{ 39, -235.0, -90, 18, 3, 4, "DROGARIA" },
	{ 39, -217.0, -90, 18, 3, 2, "CHAVEIRO" },
	{ 39, -196.0, -90, 24, 3, 3, "" },
	{ 39, -173.0, -90, 22, 3, 6, "ELETRÔNICOS" },
	{ 39, -152.0, -90, 20, 3, 1, "ACADEMIA" },
	{ 39, 258.0, -90, 24, 4, 4, "CASA DE CÂMBIO" },
	{ 39, 280.0, -90, 20, 2, 4, "MATERIAL DE CONSTRUÇÃO" },
	{ -39, -288.0, 90, 16, 3, 3, "PET SHOP" },
	{ -39, -269.0, 90, 22, 2, 5, "" },
	{ -39, -250.0, 90, 16, 4, 3, "" },
	{ -39, -231.0, 90, 22, 2, 2, "" },
	{ -39, -209.0, 90, 22, 3, 3, "" },
	{ -39, -189.0, 90, 18, 4, 1, "MERCADINHO" },
	{ -39, -173.0, 90, 14, 3, 4, "BARBEARIA" },
	{ -39, -156.0, 90, 20, 3, 2, "PIZZARIA" },
	{ -39, -139.0, 90, 14, 4, 3, "LAN HOUSE" },
	{ -39, 41.0, 90, 18, 2, 2, "ÓTICA" },
	{ -39, 60.0, 90, 20, 3, 4, "HAMBÚRGUER" },
	{ -39, 81.0, 90, 22, 4, 4, "SORVETERIA" },
	{ -39, 141.0, 90, 18, 2, 6, "MODA JOVEM" },
	{ -39, 160.0, 90, 20, 3, 1, "SAPATARIA" },
	{ -39, 182.0, 90, 24, 3, 2, "SALÃO DE BELEZA" },
	{ -39, 201.0, 90, 14, 3, 4, "CELULARES" },
	{ -39, 220.0, 90, 24, 3, 5, "PADARIA" },
	{ -39, 242.0, 90, 20, 4, 2, "TATUAGEM" },
	{ -39, 263.0, 90, 22, 4, 1, "" },
	{ -289.0, 39, 180, 14, 3, 5, "FARMÁCIA" },
	{ -274.0, 39, 180, 16, 4, 5, "PAPELARIA" },
	{ -256.0, 39, 180, 20, 3, 6, "" },
	{ -237.0, 39, 180, 18, 3, 5, "BAR DO ZÉ" },
	{ -218.0, 39, 180, 20, 4, 2, "" },
	{ -197.0, 39, 180, 22, 4, 4, "" },
	{ 223.0, 39, 180, 18, 4, 5, "LOTÉRICA" },
	{ 239.0, 39, 180, 14, 2, 2, "PASTELARIA" },
	{ 253.0, 39, 180, 14, 2, 1, "AÇOUGUE" },
	{ 268.0, 39, 180, 16, 3, 1, "ACADEMIA" },
	{ 285.0, 39, 180, 18, 2, 3, "PIZZARIA" },
	{ -289.0, -39, 0, 14, 4, 1, "PASTELARIA" },
	{ -274.0, -39, 0, 16, 3, 2, "" },
	{ -257.0, -39, 0, 18, 4, 2, "ÓTICA" },
	{ -239.0, -39, 0, 18, 3, 2, "ELETRÔNICOS" },
	{ -221.0, -39, 0, 18, 3, 3, "MERCADINHO" },
	{ -205.0, -39, 0, 14, 2, 5, "" },
	{ -187.0, -39, 0, 22, 3, 2, "PET SHOP" },
	{ -140.0, -39, 0, 16, 4, 2, "CELULARES" },
	{ -122.0, -39, 0, 20, 3, 2, "PENHORES" },
	{ 114.0, -39, 0, 20, 2, 6, "MODA JOVEM" },
	{ 132.0, -39, 0, 16, 2, 5, "AÇOUGUE" },
	{ 148.0, -39, 0, 16, 4, 5, "SALÃO DE BELEZA" },
	{ 166.0, -39, 0, 20, 3, 4, "LAN HOUSE" },
	{ 263.0, -39, 0, 14, 2, 6, "" },
	{ 279.0, -39, 0, 18, 2, 4, "FARMÁCIA" },
	{ -141, -284.0, -90, 24, 2, 6, "TATUAGEM" },
	{ -141, -264.0, -90, 16, 3, 4, "" },
	{ -141, -249.0, -90, 14, 4, 5, "PAPELARIA" },
	{ -141, -235.0, -90, 14, 4, 6, "HAMBÚRGUER" },
	{ -141, -216.0, -90, 24, 3, 1, "" },
	{ -141, -195.0, -90, 18, 3, 2, "LOTÉRICA" },
	{ -141, -98.0, -90, 16, 2, 4, "LANCHONETE" },
	{ -141, -81.0, -90, 18, 4, 2, "" },
	{ -141, 141.0, -90, 18, 4, 3, "" },
	{ -141, 160.0, -90, 20, 3, 3, "" },
	{ -141, 177.0, -90, 14, 3, 4, "MATERIAL DE CONSTRUÇÃO" },
	{ -141, 191.0, -90, 14, 3, 6, "SAPATARIA" },
	{ -141, 207.0, -90, 18, 3, 4, "" },
	{ -141, 226.0, -90, 20, 4, 4, "" },
	{ -141, 245.0, -90, 18, 2, 1, "" },
	{ -141, 266.0, -90, 24, 3, 2, "BAR DO ZÉ" },
	{ -141, 286.0, -90, 16, 3, 3, "CASA DE CÂMBIO" },
	{ -179, -289.0, 90, 14, 4, 5, "DROGARIA" },
	{ -179, -274.0, 90, 16, 4, 4, "CHAVEIRO" },
	{ -179, -166.0, 90, 24, 3, 5, "" },
	{ -179, -144.0, 90, 20, 4, 3, "" },
	{ -179, -95.0, 90, 22, 2, 3, "" },
	{ -179, -75.0, 90, 18, 4, 1, "" },
	{ -179, 72.0, 90, 20, 4, 4, "SORVETERIA" },
	{ -179, 93.0, 90, 22, 3, 4, "" },
	{ 219, -287.0, -90, 18, 3, 3, "" },
	{ 219, -266.0, -90, 24, 3, 2, "PADARIA" },
	{ 219, -243.0, -90, 22, 3, 4, "" },
	{ 219, -220.0, -90, 24, 4, 1, "" },
	{ 219, -200.0, -90, 16, 3, 6, "BARBEARIA" },
	{ 219, -182.0, -90, 20, 2, 6, "" },
	{ 219, -162.0, -90, 20, 3, 1, "" },
	{ 219, -141.0, -90, 14, 3, 5, "CELULARES" },
	{ 219, -96.0, -90, 20, 4, 6, "SALÃO DE BELEZA" },
	{ 219, 71.0, -90, 18, 4, 2, "LOTÉRICA" },
	{ 219, 89.0, -90, 18, 3, 4, "MODA JOVEM" },
	{ 219, 260.0, -90, 20, 3, 4, "CHAVEIRO" },
	{ 219, 280.0, -90, 20, 3, 2, "BARBEARIA" },
	{ 181, -284.0, 90, 24, 3, 3, "TATUAGEM" },
	{ 181, -263.0, 90, 18, 3, 5, "" },
	{ 181, -247.0, 90, 14, 4, 2, "" },
	{ 181, -232.0, 90, 16, 3, 1, "" },
	{ 181, -214.0, 90, 20, 4, 2, "CASA DE CÂMBIO" },
	{ 181, -194.0, 90, 20, 2, 3, "SAPATARIA" },
	{ 181, -173.0, 90, 22, 2, 4, "" },
	{ 181, -152.0, 90, 20, 4, 2, "HAMBÚRGUER" },
	{ 181, -97.0, 90, 18, 3, 2, "ÓTICA" },
	{ 181, -80.0, 90, 16, 3, 5, "" },
	{ 181, 43.0, 90, 22, 3, 3, "MATERIAL DE CONSTRUÇÃO" },
	{ 181, 141.0, 90, 14, 4, 2, "PADARIA" },
	{ 181, 155.0, 90, 14, 3, 3, "DROGARIA" },
	{ 181, 170.0, 90, 16, 4, 2, "" },
	{ 181, 185.0, 90, 14, 3, 1, "PENHORES" },
	{ 181, 202.0, 90, 20, 2, 6, "SORVETERIA" },
	{ 181, 223.0, 90, 22, 3, 1, "ACADEMIA" },
	{ 181, 246.0, 90, 24, 3, 3, "" },
	{ 181, 268.0, 90, 20, 3, 4, "LAN HOUSE" },
	{ 181, 285.0, 90, 14, 3, 3, "PIZZARIA" },
	{ -288.0, -101, 180, 16, 2, 2, "PASTELARIA" },
	{ -270.0, -101, 180, 20, 2, 4, "FARMÁCIA" },
	{ -249.0, -101, 180, 22, 3, 2, "MERCADINHO" },
	{ -230.0, -101, 180, 16, 2, 2, "" },
	{ 110.0, -101, 180, 16, 3, 4, "LANCHONETE" },
	{ 126.0, -101, 180, 16, 3, 1, "AÇOUGUE" },
	{ 142.0, -101, 180, 16, 3, 1, "ELETRÔNICOS" },
	{ 251.0, -101, 180, 18, 3, 6, "PET SHOP" },
	{ 268.0, -101, 180, 16, 2, 5, "PAPELARIA" },
	{ 285.0, -101, 180, 18, 3, 5, "" },
	{ -287.0, -139, 0, 18, 4, 4, "BAR DO ZÉ" },
	{ -270.0, -139, 0, 16, 4, 5, "" },
	{ -254.0, -139, 0, 16, 3, 2, "" },
	{ -238.0, -139, 0, 16, 3, 3, "" },
	{ -218.0, -139, 0, 24, 3, 2, "BAR DO ZÉ" },
	{ -91.0, -139, 0, 14, 2, 3, "CHAVEIRO" },
	{ -77.0, -139, 0, 14, 4, 2, "" },
	{ 74.0, -139, 0, 24, 3, 1, "" },
	{ 93.0, -139, 0, 14, 2, 4, "ACADEMIA" },
	{ 108.0, -139, 0, 16, 3, 1, "" },
	{ 123.0, -139, 0, 14, 4, 2, "ÓTICA" },
	{ 138.0, -139, 0, 16, 3, 5, "" },
	{ 249.0, -139, 0, 14, 2, 6, "" },
	{ 268.0, -139, 0, 24, 3, 3, "PADARIA" },
	{ -284.0, 139, 180, 24, 4, 3, "CELULARES" },
	{ -260.0, 139, 180, 24, 3, 5, "" },
	{ -241.0, 139, 180, 14, 3, 2, "" },
	{ -107.0, 139, 180, 22, 3, 1, "" },
	{ -89.0, 139, 180, 14, 2, 2, "LANCHONETE" },
	{ -73.0, 139, 180, 18, 3, 1, "HAMBÚRGUER" },
	{ 137.0, 139, 180, 18, 4, 4, "PAPELARIA" },
	{ 281.0, 139, 180, 22, 3, 2, "SAPATARIA" },
	{ -284.0, 101, 0, 24, 3, 1, "PET SHOP" },
	{ -260.0, 101, 0, 24, 2, 6, "MATERIAL DE CONSTRUÇÃO" },
	{ -237.0, 101, 0, 22, 2, 3, "TATUAGEM" },
	{ -219.0, 101, 0, 14, 3, 6, "MERCADINHO" },
	{ 256.0, 101, 0, 24, 4, 2, "LAN HOUSE" },
	{ 280.0, 101, 0, 24, 3, 4, "AÇOUGUE" },
}
-- calçadas largas na frente das lojas: { x, z, giro, comprimento, largura }
local CALCADAS = {
	{ 34.4, -219.0, -90, 154, 9.2 },
	{ 34.4, 268.0, -90, 44, 9.2 },
	{ -34.4, -214.0, 90, 164, 9.2 },
	{ -34.4, 62.0, 90, 60, 9.2 },
	{ -34.4, 203.0, 90, 142, 9.2 },
	{ -241.0, 34.4, 180, 110, 9.2 },
	{ 254.0, 34.4, 180, 80, 9.2 },
	{ -236.0, -34.4, 0, 120, 9.2 },
	{ -130.0, -34.4, 0, 36, 9.2 },
	{ 140.0, -34.4, 0, 72, 9.2 },
	{ 272.0, -34.4, 0, 32, 9.2 },
	{ -145.6, -241.0, -90, 110, 9.2 },
	{ -145.6, -89.0, -90, 34, 9.2 },
	{ -145.6, 213.0, -90, 162, 9.2 },
	{ -174.4, -281.0, 90, 30, 9.2 },
	{ -174.4, -156.0, 90, 44, 9.2 },
	{ -174.4, -86.0, 90, 40, 9.2 },
	{ -174.4, 83.0, 90, 42, 9.2 },
	{ 214.4, -224.0, -90, 144, 9.2 },
	{ 214.4, -141.0, -90, 14, 9.2 },
	{ 214.4, -96.0, -90, 20, 9.2 },
	{ 214.4, 80.0, -90, 36, 9.2 },
	{ 214.4, 270.0, -90, 40, 9.2 },
	{ 185.6, -219.0, 90, 154, 9.2 },
	{ 185.6, -89.0, 90, 34, 9.2 },
	{ 185.6, 43.0, 90, 22, 9.2 },
	{ 185.6, 213.0, 90, 158, 9.2 },
	{ -259.0, -105.6, 180, 74, 9.2 },
	{ 126.0, -105.6, 180, 48, 9.2 },
	{ 268.0, -105.6, 180, 52, 9.2 },
	{ -251.0, -134.4, 0, 90, 9.2 },
	{ -84.0, -134.4, 0, 28, 9.2 },
	{ 104.0, -134.4, 0, 84, 9.2 },
	{ 261.0, -134.4, 0, 38, 9.2 },
	{ -265.0, 134.4, 180, 62, 9.2 },
	{ -91.0, 134.4, 180, 54, 9.2 },
	{ 137.0, 134.4, 180, 18, 9.2 },
	{ 281.0, 134.4, 180, 22, 9.2 },
	{ -254.0, 105.6, 0, 84, 9.2 },
	{ 268.0, 105.6, 0, 48, 9.2 },
}
-- placas azuis de estacionamento: { x, z, giro }
local PLACAS_P = {
	{ 33.6, -274, -90 },
	{ 33.6, -246, -90 },
	{ 33.6, -218, -90 },
	{ 33.6, -190, -90 },
	{ 33.6, -162, -90 },
	{ 33.6, 268, -90 },
	{ -33.6, -274, 90 },
	{ -33.6, -246, 90 },
	{ -33.6, -218, 90 },
	{ -33.6, -190, 90 },
	{ -33.6, -162, 90 },
	{ -33.6, 54, 90 },
	{ -33.6, 82, 90 },
	{ -33.6, 154, 90 },
	{ -33.6, 182, 90 },
	{ -33.6, 210, 90 },
	{ -33.6, 238, 90 },
	{ -33.6, 266, 90 },
	{ -274, 33.6, 180 },
	{ -246, 33.6, 180 },
	{ -218, 33.6, 180 },
	{ 236, 33.6, 180 },
	{ 264, 33.6, 180 },
	{ -274, -33.6, 0 },
	{ -246, -33.6, 0 },
	{ -218, -33.6, 0 },
	{ -190, -33.6, 0 },
	{ -126, -33.6, 0 },
	{ 126, -33.6, 0 },
	{ 154, -33.6, 0 },
	{ 278, -33.6, 0 },
	{ -146.4, -274, -90 },
	{ -146.4, -246, -90 },
	{ -146.4, -218, -90 },
	{ -146.4, -84, -90 },
	{ -146.4, 154, -90 },
	{ -146.4, 182, -90 },
	{ -146.4, 210, -90 },
	{ -146.4, 238, -90 },
	{ -146.4, 266, -90 },
	{ -173.6, -274, 90 },
	{ -173.6, -156, 90 },
	{ -173.6, -84, 90 },
	{ -173.6, 84, 90 },
	{ 213.6, -274, -90 },
	{ 213.6, -246, -90 },
	{ 213.6, -218, -90 },
	{ 213.6, -190, -90 },
	{ 213.6, -162, -90 },
	{ 213.6, 84, -90 },
	{ 213.6, 272, -90 },
	{ 186.4, -274, 90 },
	{ 186.4, -246, 90 },
	{ 186.4, -218, 90 },
	{ 186.4, -190, 90 },
	{ 186.4, -162, 90 },
	{ 186.4, -84, 90 },
	{ 186.4, 156, 90 },
	{ 186.4, 184, 90 },
	{ 186.4, 212, 90 },
	{ 186.4, 240, 90 },
	{ 186.4, 268, 90 },
	{ -274, -106.4, 180 },
	{ -246, -106.4, 180 },
	{ 124, -106.4, 180 },
	{ 264, -106.4, 180 },
	{ -274, -133.6, 0 },
	{ -246, -133.6, 0 },
	{ -218, -133.6, 0 },
	{ 84, -133.6, 0 },
	{ 112, -133.6, 0 },
	{ 264, -133.6, 0 },
	{ -274, 133.6, 180 },
	{ -246, 133.6, 180 },
	{ -96, 133.6, 180 },
	{ -274, 106.4, 0 },
	{ -246, 106.4, 0 },
	{ 266, 106.4, 0 },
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
	{ "tree-small", 33.6, -288, -90 },
	{ "tree-small", 33.6, -260, 90 },
	{ "tree-small", 33.6, -232, 180 },
	{ "tree-small", 33.6, -204, 90 },
	{ "tree-small", 33.6, -176, -90 },
	{ "tree-small", 33.6, 254, 90 },
	{ "tree-small", 33.6, 282, 0 },
	{ "tree-small", -33.6, -288, 90 },
	{ "tree-small", -33.6, -260, 0 },
	{ "tree-small", -33.6, -232, 90 },
	{ "tree-small", -33.6, -204, 180 },
	{ "tree-small", -33.6, -176, 90 },
	{ "tree-small", -33.6, -148, 0 },
	{ "tree-small", -33.6, 40, 180 },
	{ "tree-small", -33.6, 68, 0 },
	{ "tree-small", -33.6, 140, 0 },
	{ "tree-small", -33.6, 168, 90 },
	{ "tree-small", -33.6, 196, -90 },
	{ "tree-small", -33.6, 224, 90 },
	{ "tree-small", -33.6, 252, 90 },
	{ "tree-small", -288, 33.6, 0 },
	{ "tree-small", -260, 33.6, 90 },
	{ "tree-small", -232, 33.6, 90 },
	{ "tree-small", -204, 33.6, 90 },
	{ "tree-small", 222, 33.6, -90 },
	{ "tree-small", 250, 33.6, 180 },
	{ "tree-small", 278, 33.6, 90 },
	{ "tree-small", -288, -33.6, 0 },
	{ "tree-small", -260, -33.6, -90 },
	{ "tree-small", -232, -33.6, -90 },
	{ "tree-small", -204, -33.6, -90 },
	{ "tree-small", -140, -33.6, 0 },
	{ "tree-small", 112, -33.6, 180 },
	{ "tree-small", 140, -33.6, 90 },
	{ "tree-small", 168, -33.6, 0 },
	{ "tree-small", 264, -33.6, 0 },
	{ "tree-small", -146.4, -288, -90 },
	{ "tree-small", -146.4, -260, -90 },
	{ "tree-small", -146.4, -232, -90 },
	{ "tree-small", -146.4, -204, 0 },
	{ "tree-small", -146.4, -98, -90 },
	{ "tree-small", -146.4, 140, 180 },
	{ "tree-small", -146.4, 168, -90 },
	{ "tree-small", -146.4, 196, 0 },
	{ "tree-small", -146.4, 224, -90 },
	{ "tree-small", -146.4, 252, 90 },
	{ "tree-small", -146.4, 280, 0 },
	{ "tree-small", -173.6, -288, 90 },
	{ "tree-small", -173.6, -170, -90 },
	{ "tree-small", -173.6, -142, 90 },
	{ "tree-small", -173.6, -98, -90 },
	{ "tree-small", -173.6, 70, -90 },
	{ "tree-small", 213.6, -288, 180 },
	{ "tree-small", 213.6, -260, -90 },
	{ "tree-small", 213.6, -232, 180 },
	{ "tree-small", 213.6, -204, -90 },
	{ "tree-small", 213.6, -176, 90 },
	{ "tree-small", 213.6, -98, 0 },
	{ "tree-small", 213.6, 70, -90 },
	{ "tree-small", 213.6, 258, 180 },
	{ "tree-small", 186.4, -288, 90 },
	{ "tree-small", 186.4, -260, -90 },
	{ "tree-small", 186.4, -232, -90 },
	{ "tree-small", 186.4, -204, 90 },
	{ "tree-small", 186.4, -176, 0 },
	{ "tree-small", 186.4, -98, 180 },
	{ "tree-small", 186.4, 40, 90 },
	{ "tree-small", 186.4, 142, -90 },
	{ "tree-small", 186.4, 170, 0 },
	{ "tree-small", 186.4, 198, 180 },
	{ "tree-small", 186.4, 226, 90 },
	{ "tree-small", 186.4, 254, -90 },
	{ "tree-small", 186.4, 282, -90 },
	{ "tree-small", -288, -106.4, -90 },
	{ "tree-small", -260, -106.4, 0 },
	{ "tree-small", -232, -106.4, 180 },
	{ "tree-small", 110, -106.4, 0 },
	{ "tree-small", 138, -106.4, 0 },
	{ "tree-small", 250, -106.4, -90 },
	{ "tree-small", 278, -106.4, 90 },
	{ "tree-small", -288, -133.6, 0 },
	{ "tree-small", -260, -133.6, 180 },
	{ "tree-small", -232, -133.6, 180 },
	{ "tree-small", -90, -133.6, 180 },
	{ "tree-small", 70, -133.6, -90 },
	{ "tree-small", 98, -133.6, 90 },
	{ "tree-small", 126, -133.6, 180 },
	{ "tree-small", 250, -133.6, -90 },
	{ "tree-small", -288, 133.6, 90 },
	{ "tree-small", -260, 133.6, 90 },
	{ "tree-small", -110, 133.6, 90 },
	{ "tree-small", -82, 133.6, 0 },
	{ "tree-small", 136, 133.6, -90 },
	{ "tree-small", 278, 133.6, 90 },
	{ "tree-small", -288, 106.4, -90 },
	{ "tree-small", -260, 106.4, 0 },
	{ "tree-small", -232, 106.4, 180 },
	{ "tree-small", 252, 106.4, 180 },
	{ "tree-small", 280, 106.4, 180 },
	{ "dumpster", 232, 214, 90 },
	{ "dumpster", 268, 246, 90 },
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
