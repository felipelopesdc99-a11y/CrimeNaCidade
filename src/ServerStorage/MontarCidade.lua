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
	{ -39, -194.0, 90, 20, 1, 1, "SORVETERIA" },
	{ -39, -176.0, 90, 16, 1, 6, "LANCHONETE" },
	{ -39, 159.0, 90, 14, 2, 4, "PADARIA" },
	{ -39, 178.0, 90, 24, 1, 2, "FARMÁCIA" },
	{ -39, 198.0, 90, 16, 1, 4, "PENHORES" },
	{ -224.0, 39, 180, 16, 2, 2, "" },
	{ -208.0, 39, 180, 16, 1, 6, "MERCADINHO" },
	{ -48.0, 39, 180, 24, 3, 2, "PET SHOP" },
	{ 170.0, 39, 180, 20, 2, 5, "CHAVEIRO" },
	{ 242.0, 39, 180, 20, 2, 3, "PAPELARIA" },
	{ 262.0, 39, 180, 20, 1, 5, "LAN HOUSE" },
	{ -237.0, -39, 0, 22, 1, 3, "SALÃO DE BELEZA" },
	{ -215.0, -39, 0, 22, 1, 6, "" },
	{ -140.0, -39, 0, 16, 3, 1, "LOTÉRICA" },
	{ 155.0, -39, 0, 14, 3, 4, "ELETRÔNICOS" },
	{ 171.0, -39, 0, 18, 3, 1, "PASTELARIA" },
}
-- calçadas largas na frente das lojas: { x, z, giro, comprimento, largura }
local CALCADAS = {
	{ -34.4, -186.0, 90, 36, 9.2 },
	{ -34.4, 179.0, 90, 54, 9.2 },
	{ -216.0, 34.4, 180, 32, 9.2 },
	{ -48.0, 34.4, 180, 24, 9.2 },
	{ 170.0, 34.4, 180, 20, 9.2 },
	{ 252.0, 34.4, 180, 40, 9.2 },
	{ -226.0, -34.4, 0, 44, 9.2 },
	{ -140.0, -34.4, 0, 16, 9.2 },
	{ 164.0, -34.4, 0, 32, 9.2 },
}
-- meio das ruas largas (4 faixas): { x, z, tamanhoX, tamanhoZ, tipo } · 0 asfalto, 1 faixa amarela
local MEIO_RUAS = {
	{ 0, -130, 620, 7.6, 0 },
	{ -260.0, -130.45, 100, 0.35, 1 },
	{ -260.0, -129.55, 100, 0.35, 1 },
	{ -90.0, -130.45, 80, 0.35, 1 },
	{ -90.0, -129.55, 80, 0.35, 1 },
	{ 110.0, -130.45, 120, 0.35, 1 },
	{ 110.0, -129.55, 120, 0.35, 1 },
	{ 280.0, -130.45, 60, 0.35, 1 },
	{ 280.0, -129.55, 60, 0.35, 1 },
	{ 0, 130, 620, 7.6, 0 },
	{ -260.0, 129.55, 100, 0.35, 1 },
	{ -260.0, 130.45, 100, 0.35, 1 },
	{ -90.0, 129.55, 80, 0.35, 1 },
	{ -90.0, 130.45, 80, 0.35, 1 },
	{ 110.0, 129.55, 120, 0.35, 1 },
	{ 110.0, 130.45, 120, 0.35, 1 },
	{ 280.0, 129.55, 60, 0.35, 1 },
	{ 280.0, 130.45, 60, 0.35, 1 },
	{ -170, 0, 7.6, 620, 0 },
	{ -170.45, -240.0, 0.35, 140, 1 },
	{ -169.55, -240.0, 0.35, 140, 1 },
	{ -170.45, -70.0, 0.35, 40, 1 },
	{ -169.55, -70.0, 0.35, 40, 1 },
	{ -170.45, 70.0, 0.35, 40, 1 },
	{ -169.55, 70.0, 0.35, 40, 1 },
	{ -170.45, 240.0, 0.35, 140, 1 },
	{ -169.55, 240.0, 0.35, 140, 1 },
	{ 210, 0, 7.6, 620, 0 },
	{ 209.55, -240.0, 0.35, 140, 1 },
	{ 210.45, -240.0, 0.35, 140, 1 },
	{ 209.55, -70.0, 0.35, 40, 1 },
	{ 210.45, -70.0, 0.35, 40, 1 },
	{ 209.55, 70.0, 0.35, 40, 1 },
	{ 210.45, 70.0, 0.35, 40, 1 },
	{ 209.55, 240.0, 0.35, 140, 1 },
	{ 210.45, 240.0, 0.35, 140, 1 },
}
-- casas americanas (montadas por ServerStorage.CasasEUA): { x, z, giro, largura, profundidade, andares, estilo, garagem }
local CASAS_EUA = {
	{ -295.0, -82.0, 0, 32, 22, 2, 4, -1 },
	{ -251.0, -82.0, 0, 36, 22, 1, 1, -1 },
	{ 167.0, -84.0, 0, 32, 18, 2, 3, -1 },
	{ -295.0, -178.0, 180, 34, 22, 2, 4, 1 },
	{ -254.0, -177.0, 180, 30, 20, 1, 8, 1 },
	{ -216.0, -176.0, 180, 30, 18, 2, 7, 1 },
	{ 254.0, -176.0, 180, 32, 18, 2, 8, 1 },
	{ 295.0, -178.0, 180, 36, 22, 1, 7, 1 },
	{ 290.0, 56.0, 0, 30, 18, 2, 5, 1 },
	{ -269.0, -56.0, 180, 30, 18, 2, 4, -1 },
	{ -296.0, 177.0, 0, 30, 20, 2, 8, -1 },
	{ -127.0, 177.0, 0, 32, 20, 2, 6, 1 },
	{ -86.0, 176.0, 0, 34, 18, 2, 3, 1 },
	{ 166.0, 177.0, 0, 34, 20, 1, 8, -1 },
	{ 254.0, 83.0, 180, 34, 20, 1, 2, -1 },
	{ 298.0, 83.0, 180, 36, 20, 2, 6, 1 },
	{ -121.0, -294.0, 90, 36, 24, 1, 4, -1 },
	{ -122.0, 263.0, 90, 32, 22, 2, 8, -1 },
	{ -218.0, 85.0, -90, 36, 22, 2, 6, 1 },
	{ 58.0, 293.0, 90, 32, 22, 1, 2, 1 },
	{ -56.0, -296.0, -90, 34, 18, 2, 6, -1 },
	{ -57.0, 263.0, -90, 32, 20, 1, 4, -1 },
	{ 257.0, -214.0, 90, 36, 20, 1, 8, -1 },
	{ 257.0, 288.0, 90, 34, 20, 1, 6, -1 },
	{ 161.0, 215.0, -90, 36, 24, 1, 4, 1 },
	{ 163.0, 263.0, -90, 34, 20, 2, 2, -1 },
	{ -89.0, 270.0, 0, 30, 22, 1, 7, -1 },
	{ -124.0, 204.0, 180, 30, 18, 2, 7, -1 },
	{ -83.0, 202.0, 180, 30, 22, 1, 3, -1 },
}
-- bairro: { tipo, x, z, giro, tamanhoX, tamanhoZ } · 1 calçada, 2 entrada de carro, 3 caminho da porta, 4 caixa de correio
local EXTRAS_BAIRRO = {
	{ 5, -90.0, -236, 0, 116, 16 },
	{ 6, -150.5, -236, 0, 5, 16 },
	{ 6, -29.5, -236, 0, 5, 16 },
	{ 5, -90.0, 236, 0, 116, 16 },
	{ 6, -150.5, 236, 0, 5, 16 },
	{ 6, -29.5, 236, 0, 5, 16 },
	{ 2, -305.5, -97.5, 0, 9, 12.0 },
	{ 3, -289.5, -98.25, 0, 3, 10.5 },
	{ 4, -311.5, -102.3, 0, 0, 0 },
	{ 2, -263.5, -97.5, 0, 9, 12.0 },
	{ 3, -245.5, -98.25, 0, 3, 10.5 },
	{ 4, -269.5, -102.3, 0, 0, 0 },
	{ 1, -254.0, -105.75, 0, 124, 4.5 },
	{ 1, -134.0, -105.75, 0, 28, 4.5 },
	{ 1, -36.0, -105.75, 0, 8, 4.5 },
	{ 2, 156.5, -97.5, 0, 9, 12.0 },
	{ 3, 172.5, -98.25, 0, 3, 10.5 },
	{ 4, 150.5, -102.3, 0, 0, 0 },
	{ 1, 145.0, -105.75, 0, 82, 4.5 },
	{ 1, 276.0, -105.75, 0, 84, 4.5 },
	{ 2, -306.5, -162.5, 0, 9, 12.0 },
	{ 3, -289.5, -161.75, 0, 3, 10.5 },
	{ 4, -312.5, -157.7, 180, 0, 0 },
	{ 2, -263.5, -162.5, 0, 9, 12.0 },
	{ 3, -248.5, -161.75, 0, 3, 10.5 },
	{ 4, -269.5, -157.7, 180, 0, 0 },
	{ 2, -225.5, -162.5, 0, 9, 12.0 },
	{ 3, -210.5, -161.75, 0, 3, 10.5 },
	{ 4, -231.5, -157.7, 180, 0, 0 },
	{ 1, -255.0, -154.25, 0, 122, 4.5 },
	{ 1, -62.0, -154.25, 0, 56, 4.5 },
	{ 2, 243.5, -162.5, 0, 9, 12.0 },
	{ 3, 259.5, -161.75, 0, 3, 10.5 },
	{ 4, 237.5, -157.7, 180, 0, 0 },
	{ 2, 282.5, -162.5, 0, 9, 12.0 },
	{ 3, 300.5, -161.75, 0, 3, 10.5 },
	{ 4, 276.5, -157.7, 180, 0, 0 },
	{ 1, 275.0, -154.25, 0, 82, 4.5 },
	{ 1, -196.0, 34.25, 0, 8, 4.5 },
	{ 1, 184.0, 34.25, 0, 8, 4.5 },
	{ 2, 299.5, 42.5, 0, 9, 12.0 },
	{ 3, 284.5, 41.75, 0, 3, 10.5 },
	{ 4, 305.5, 37.7, 0, 0, 0 },
	{ 1, 294.0, 34.25, 0, 44, 4.5 },
	{ 2, -259.5, -42.5, 0, 9, 12.0 },
	{ 3, -274.5, -41.75, 0, 3, 10.5 },
	{ 4, -253.5, -37.7, 180, 0, 0 },
	{ 1, -283.0, -34.25, 0, 66, 4.5 },
	{ 1, -198.0, -34.25, 0, 8, 4.5 },
	{ 1, -124.0, -34.25, 0, 12, 4.5 },
	{ 1, -38.0, -34.25, 0, 8, 4.5 },
	{ 1, 126.0, -34.25, 0, 40, 4.5 },
	{ 1, 276.0, -34.25, 0, 84, 4.5 },
	{ 2, -305.5, 162.5, 0, 9, 12.0 },
	{ 3, -290.5, 161.75, 0, 3, 10.5 },
	{ 4, -311.5, 157.7, 0, 0, 0 },
	{ 1, -282.0, 154.25, 0, 68, 4.5 },
	{ 2, -116.5, 162.5, 0, 9, 12.0 },
	{ 3, -132.5, 161.75, 0, 3, 10.5 },
	{ 4, -110.5, 157.7, 0, 0, 0 },
	{ 2, -74.5, 162.5, 0, 9, 12.0 },
	{ 3, -91.5, 161.75, 0, 3, 10.5 },
	{ 4, -68.5, 157.7, 0, 0, 0 },
	{ 1, -105.0, 154.25, 0, 86, 4.5 },
	{ 2, 154.5, 162.5, 0, 9, 12.0 },
	{ 3, 171.5, 161.75, 0, 3, 10.5 },
	{ 4, 148.5, 157.7, 0, 0, 0 },
	{ 1, 166.0, 154.25, 0, 40, 4.5 },
	{ 1, 304.0, 154.25, 0, 28, 4.5 },
	{ 1, -254.0, 105.75, 0, 124, 4.5 },
	{ 1, -46.0, 105.75, 0, 28, 4.5 },
	{ 1, 174.0, 105.75, 0, 28, 4.5 },
	{ 2, 265.5, 97.5, 0, 9, 12.0 },
	{ 3, 248.5, 98.25, 0, 3, 10.5 },
	{ 4, 271.5, 102.3, 180, 0, 0 },
	{ 2, 285.5, 97.5, 0, 9, 12.0 },
	{ 3, 303.5, 98.25, 0, 3, 10.5 },
	{ 4, 279.5, 102.3, 180, 0, 0 },
	{ 1, 276.0, 105.75, 0, 88, 4.5 },
	{ 2, -137.5, -281.5, 0, 12.0, 9 },
	{ 3, -138.25, -299.5, 0, 10.5, 3 },
	{ 4, -142.3, -275.5, 90, 0, 0 },
	{ 1, -145.75, -280.0, 0, 4.5, 72 },
	{ 1, -145.75, -214.0, 0, 4.5, 28 },
	{ 1, -145.75, -86.0, 0, 4.5, 44 },
	{ 1, -145.75, 210.0, 0, 4.5, 36 },
	{ 2, -137.5, 273.5, 0, 12.0, 9 },
	{ 3, -138.25, 257.5, 0, 10.5, 3 },
	{ 4, -142.3, 279.5, 90, 0, 0 },
	{ 1, -145.75, 281.0, 0, 4.5, 74 },
	{ 1, -194.25, -234.0, 0, 4.5, 164 },
	{ 1, -194.25, -70.0, 0, 4.5, 76 },
	{ 2, -202.5, 97.5, 0, 12.0, 9 },
	{ 3, -201.75, 79.5, 0, 10.5, 3 },
	{ 4, -197.7, 103.5, -90, 0, 0 },
	{ 1, -194.25, 69.0, 0, 4.5, 74 },
	{ 2, 42.5, 282.5, 0, 12.0, 9 },
	{ 3, 41.75, 298.5, 0, 10.5, 3 },
	{ 4, 37.7, 276.5, 90, 0, 0 },
	{ 1, 34.25, 295.0, 0, 4.5, 46 },
	{ 2, -42.5, -307.5, 0, 12.0, 9 },
	{ 3, -41.75, -290.5, 0, 10.5, 3 },
	{ 4, -37.7, -313.5, -90, 0, 0 },
	{ 1, -34.25, -280.0, 0, 4.5, 72 },
	{ 1, -34.25, -216.0, 0, 4.5, 24 },
	{ 1, -34.25, -160.0, 0, 4.5, 16 },
	{ 1, -34.25, -70.0, 0, 4.5, 76 },
	{ 1, -34.25, 86.0, 0, 4.5, 44 },
	{ 1, -34.25, 218.0, 0, 4.5, 20 },
	{ 2, -42.5, 252.5, 0, 12.0, 9 },
	{ 3, -41.75, 268.5, 0, 10.5, 3 },
	{ 4, -37.7, 246.5, -90, 0, 0 },
	{ 1, -34.25, 281.0, 0, 4.5, 74 },
	{ 2, 242.5, -201.5, 0, 12.0, 9 },
	{ 3, 241.75, -219.5, 0, 10.5, 3 },
	{ 4, 237.7, -195.5, 90, 0, 0 },
	{ 1, 234.25, -252.0, 0, 4.5, 128 },
	{ 1, 234.25, -96.0, 0, 4.5, 24 },
	{ 1, 234.25, -44.0, 0, 4.5, 24 },
	{ 1, 234.25, 226.0, 0, 4.5, 20 },
	{ 2, 242.5, 299.5, 0, 12.0, 9 },
	{ 3, 241.75, 282.5, 0, 10.5, 3 },
	{ 4, 237.7, 305.5, 90, 0, 0 },
	{ 1, 234.25, 290.0, 0, 4.5, 52 },
	{ 1, 185.75, -52.0, 0, 4.5, 40 },
	{ 1, 185.75, 70.0, 0, 4.5, 76 },
	{ 2, 177.5, 227.5, 0, 12.0, 9 },
	{ 3, 178.25, 209.5, 0, 10.5, 3 },
	{ 4, 182.3, 233.5, -90, 0, 0 },
	{ 2, 177.5, 251.5, 0, 12.0, 9 },
	{ 3, 178.25, 268.5, 0, 10.5, 3 },
	{ 4, 182.3, 245.5, -90, 0, 0 },
	{ 1, 185.75, 254.0, 0, 4.5, 124 },
	{ 1, -91.0, -225.75, 0, 112, 4.5 },
	{ 1, -91.0, -246.25, 0, 112, 4.5 },
	{ 2, -98.5, 254.5, 0, 9, 12.0 },
	{ 3, -83.5, 253.75, 0, 3, 10.5 },
	{ 4, -104.5, 249.7, 0, 0, 0 },
	{ 1, -89.0, 246.25, 0, 36, 4.5 },
	{ 2, -114.5, 217.5, 0, 9, 12.0 },
	{ 3, -129.5, 218.25, 0, 3, 10.5 },
	{ 4, -108.5, 222.3, 180, 0, 0 },
	{ 2, -73.5, 217.5, 0, 9, 12.0 },
	{ 3, -88.5, 218.25, 0, 3, 10.5 },
	{ 4, -67.5, 222.3, 180, 0, 0 },
	{ 1, -90.0, 225.75, 0, 114, 4.5 },
}
-- parque: { xmin, xmax, zmin, zmax, quadraX, quadraZ } (montado por ServerStorage.Parque)
local PARQUE = { 36, 186, -316, -154, 151.0, -279.0 }
-- placas azuis de estacionamento: { x, z, giro }
local PLACAS_P = {
	{ -33.6, -182, 90 },
	{ -33.6, 174, 90 },
	{ -210, 33.6, 180 },
	{ 254, 33.6, 180 },
	{ -226, -33.6, 0 },
	{ 170, -33.6, 0 },
}

-- { modelo, x, z, giro em graus }
local PECAS = {
	{ "road-end", -320, -140, 0 },
	{ "road-straight", -300, -140, 0 },
	{ "road-straight", -280, -140, 0 },
	{ "road-straight", -260, -140, 0 },
	{ "road-straight", -240, -140, 0 },
	{ "road-straight", -220, -140, 0 },
	{ "road-crossing", -200, -140, 0 },
	{ "road-crossroad", -180, -140, 0 },
	{ "road-crossroad", -160, -140, 0 },
	{ "road-crossing", -140, -140, 0 },
	{ "road-straight", -120, -140, 0 },
	{ "road-straight", -100, -140, 0 },
	{ "road-straight", -80, -140, 0 },
	{ "road-straight", -60, -140, 0 },
	{ "road-crossing", -40, -140, 0 },
	{ "road-crossroad", -20, -140, 0 },
	{ "road-crossing", 0, -140, 0 },
	{ "road-crossroad", 20, -140, 0 },
	{ "road-crossing", 40, -140, 0 },
	{ "road-straight", 60, -140, 0 },
	{ "road-straight", 80, -140, 0 },
	{ "road-straight", 100, -140, 0 },
	{ "road-straight", 120, -140, 0 },
	{ "road-straight", 140, -140, 0 },
	{ "road-straight", 160, -140, 0 },
	{ "road-crossing", 180, -140, 0 },
	{ "road-crossroad", 200, -140, 0 },
	{ "road-crossroad", 220, -140, 0 },
	{ "road-crossing", 240, -140, 0 },
	{ "road-straight", 260, -140, 0 },
	{ "road-straight", 280, -140, 0 },
	{ "road-straight", 300, -140, 0 },
	{ "road-end", 320, -140, 180 },
	{ "road-end", -320, -120, 0 },
	{ "road-straight", -300, -120, 0 },
	{ "road-straight", -280, -120, 0 },
	{ "road-straight", -260, -120, 0 },
	{ "road-straight", -240, -120, 0 },
	{ "road-straight", -220, -120, 0 },
	{ "road-crossing", -200, -120, 0 },
	{ "road-crossroad", -180, -120, 0 },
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
	{ "road-crossroad", 220, -120, 0 },
	{ "road-crossing", 240, -120, 0 },
	{ "road-straight", 260, -120, 0 },
	{ "road-straight", 280, -120, 0 },
	{ "road-straight", 300, -120, 0 },
	{ "road-end", 320, -120, 180 },
	{ "road-end", -320, -20, 0 },
	{ "road-straight", -300, -20, 0 },
	{ "road-straight", -280, -20, 0 },
	{ "road-straight", -260, -20, 0 },
	{ "road-straight", -240, -20, 0 },
	{ "road-straight", -220, -20, 0 },
	{ "road-crossing", -200, -20, 0 },
	{ "road-crossroad", -180, -20, 0 },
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
	{ "road-crossroad", 220, -20, 0 },
	{ "road-crossing", 240, -20, 0 },
	{ "road-straight", 260, -20, 0 },
	{ "road-straight", 280, -20, 0 },
	{ "road-straight", 300, -20, 0 },
	{ "road-end", 320, -20, 180 },
	{ "road-end", -320, 20, 0 },
	{ "road-straight", -300, 20, 0 },
	{ "road-straight", -280, 20, 0 },
	{ "road-straight", -260, 20, 0 },
	{ "road-straight", -240, 20, 0 },
	{ "road-straight", -220, 20, 0 },
	{ "road-crossing", -200, 20, 0 },
	{ "road-crossroad", -180, 20, 0 },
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
	{ "road-crossroad", 220, 20, 0 },
	{ "road-crossing", 240, 20, 0 },
	{ "road-straight", 260, 20, 0 },
	{ "road-straight", 280, 20, 0 },
	{ "road-straight", 300, 20, 0 },
	{ "road-end", 320, 20, 180 },
	{ "road-end", -320, 120, 0 },
	{ "road-straight", -300, 120, 0 },
	{ "road-straight", -280, 120, 0 },
	{ "road-straight", -260, 120, 0 },
	{ "road-straight", -240, 120, 0 },
	{ "road-straight", -220, 120, 0 },
	{ "road-crossing", -200, 120, 0 },
	{ "road-crossroad", -180, 120, 0 },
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
	{ "road-crossroad", 220, 120, 0 },
	{ "road-crossing", 240, 120, 0 },
	{ "road-straight", 260, 120, 0 },
	{ "road-straight", 280, 120, 0 },
	{ "road-straight", 300, 120, 0 },
	{ "road-end", 320, 120, 180 },
	{ "road-end", -320, 140, 0 },
	{ "road-straight", -300, 140, 0 },
	{ "road-straight", -280, 140, 0 },
	{ "road-straight", -260, 140, 0 },
	{ "road-straight", -240, 140, 0 },
	{ "road-straight", -220, 140, 0 },
	{ "road-crossing", -200, 140, 0 },
	{ "road-crossroad", -180, 140, 0 },
	{ "road-crossroad", -160, 140, 0 },
	{ "road-crossing", -140, 140, 0 },
	{ "road-straight", -120, 140, 0 },
	{ "road-straight", -100, 140, 0 },
	{ "road-straight", -80, 140, 0 },
	{ "road-straight", -60, 140, 0 },
	{ "road-crossing", -40, 140, 0 },
	{ "road-crossroad", -20, 140, 0 },
	{ "road-crossing", 0, 140, 0 },
	{ "road-crossroad", 20, 140, 0 },
	{ "road-crossing", 40, 140, 0 },
	{ "road-straight", 60, 140, 0 },
	{ "road-straight", 80, 140, 0 },
	{ "road-straight", 100, 140, 0 },
	{ "road-straight", 120, 140, 0 },
	{ "road-straight", 140, 140, 0 },
	{ "road-straight", 160, 140, 0 },
	{ "road-crossing", 180, 140, 0 },
	{ "road-crossroad", 200, 140, 0 },
	{ "road-crossroad", 220, 140, 0 },
	{ "road-crossing", 240, 140, 0 },
	{ "road-straight", 260, 140, 0 },
	{ "road-straight", 280, 140, 0 },
	{ "road-straight", 300, 140, 0 },
	{ "road-end", 320, 140, 180 },
	{ "road-end", -180, -320, -90 },
	{ "road-straight", -180, -300, 90 },
	{ "road-straight", -180, -280, 90 },
	{ "road-straight", -180, -260, 90 },
	{ "road-straight", -180, -240, 90 },
	{ "road-straight", -180, -220, 90 },
	{ "road-straight", -180, -200, 90 },
	{ "road-straight", -180, -180, 90 },
	{ "road-crossing", -180, -160, 90 },
	{ "road-crossing", -180, -100, 90 },
	{ "road-straight", -180, -80, 90 },
	{ "road-straight", -180, -60, 90 },
	{ "road-crossing", -180, -40, 90 },
	{ "road-crossing", -180, 0, 90 },
	{ "road-crossing", -180, 40, 90 },
	{ "road-straight", -180, 60, 90 },
	{ "road-straight", -180, 80, 90 },
	{ "road-crossing", -180, 100, 90 },
	{ "road-crossing", -180, 160, 90 },
	{ "road-straight", -180, 180, 90 },
	{ "road-straight", -180, 200, 90 },
	{ "road-straight", -180, 220, 90 },
	{ "road-straight", -180, 240, 90 },
	{ "road-straight", -180, 260, 90 },
	{ "road-straight", -180, 280, 90 },
	{ "road-straight", -180, 300, 90 },
	{ "road-end", -180, 320, 90 },
	{ "road-end", -160, -320, -90 },
	{ "road-straight", -160, -300, 90 },
	{ "road-straight", -160, -280, 90 },
	{ "road-straight", -160, -260, 90 },
	{ "road-straight", -160, -240, 90 },
	{ "road-straight", -160, -220, 90 },
	{ "road-straight", -160, -200, 90 },
	{ "road-straight", -160, -180, 90 },
	{ "road-crossing", -160, -160, 90 },
	{ "road-crossing", -160, -100, 90 },
	{ "road-straight", -160, -80, 90 },
	{ "road-straight", -160, -60, 90 },
	{ "road-crossing", -160, -40, 90 },
	{ "road-crossing", -160, 0, 90 },
	{ "road-crossing", -160, 40, 90 },
	{ "road-straight", -160, 60, 90 },
	{ "road-straight", -160, 80, 90 },
	{ "road-crossing", -160, 100, 90 },
	{ "road-crossing", -160, 160, 90 },
	{ "road-straight", -160, 180, 90 },
	{ "road-straight", -160, 200, 90 },
	{ "road-straight", -160, 220, 90 },
	{ "road-straight", -160, 240, 90 },
	{ "road-straight", -160, 260, 90 },
	{ "road-straight", -160, 280, 90 },
	{ "road-straight", -160, 300, 90 },
	{ "road-end", -160, 320, 90 },
	{ "road-end", -20, -320, -90 },
	{ "road-straight", -20, -300, 90 },
	{ "road-straight", -20, -280, 90 },
	{ "road-straight", -20, -260, 90 },
	{ "road-straight", -20, -240, 90 },
	{ "road-straight", -20, -220, 90 },
	{ "road-straight", -20, -200, 90 },
	{ "road-straight", -20, -180, 90 },
	{ "road-crossing", -20, -160, 90 },
	{ "road-crossing", -20, -100, 90 },
	{ "road-straight", -20, -80, 90 },
	{ "road-straight", -20, -60, 90 },
	{ "road-crossing", -20, -40, 90 },
	{ "road-crossing", -20, 0, 90 },
	{ "road-crossing", -20, 40, 90 },
	{ "road-straight", -20, 60, 90 },
	{ "road-straight", -20, 80, 90 },
	{ "road-crossing", -20, 100, 90 },
	{ "road-crossing", -20, 160, 90 },
	{ "road-straight", -20, 180, 90 },
	{ "road-straight", -20, 200, 90 },
	{ "road-straight", -20, 220, 90 },
	{ "road-straight", -20, 240, 90 },
	{ "road-straight", -20, 260, 90 },
	{ "road-straight", -20, 280, 90 },
	{ "road-straight", -20, 300, 90 },
	{ "road-end", -20, 320, 90 },
	{ "road-end", 20, -320, -90 },
	{ "road-straight", 20, -300, 90 },
	{ "road-straight", 20, -280, 90 },
	{ "road-straight", 20, -260, 90 },
	{ "road-straight", 20, -240, 90 },
	{ "road-straight", 20, -220, 90 },
	{ "road-straight", 20, -200, 90 },
	{ "road-straight", 20, -180, 90 },
	{ "road-crossing", 20, -160, 90 },
	{ "road-crossing", 20, -100, 90 },
	{ "road-straight", 20, -80, 90 },
	{ "road-straight", 20, -60, 90 },
	{ "road-crossing", 20, -40, 90 },
	{ "road-crossing", 20, 0, 90 },
	{ "road-crossing", 20, 40, 90 },
	{ "road-straight", 20, 60, 90 },
	{ "road-straight", 20, 80, 90 },
	{ "road-crossing", 20, 100, 90 },
	{ "road-crossing", 20, 160, 90 },
	{ "road-straight", 20, 180, 90 },
	{ "road-straight", 20, 200, 90 },
	{ "road-straight", 20, 220, 90 },
	{ "road-straight", 20, 240, 90 },
	{ "road-straight", 20, 260, 90 },
	{ "road-straight", 20, 280, 90 },
	{ "road-straight", 20, 300, 90 },
	{ "road-end", 20, 320, 90 },
	{ "road-end", 200, -320, -90 },
	{ "road-straight", 200, -300, 90 },
	{ "road-straight", 200, -280, 90 },
	{ "road-straight", 200, -260, 90 },
	{ "road-straight", 200, -240, 90 },
	{ "road-straight", 200, -220, 90 },
	{ "road-straight", 200, -200, 90 },
	{ "road-straight", 200, -180, 90 },
	{ "road-crossing", 200, -160, 90 },
	{ "road-crossing", 200, -100, 90 },
	{ "road-straight", 200, -80, 90 },
	{ "road-straight", 200, -60, 90 },
	{ "road-crossing", 200, -40, 90 },
	{ "road-crossing", 200, 0, 90 },
	{ "road-crossing", 200, 40, 90 },
	{ "road-straight", 200, 60, 90 },
	{ "road-straight", 200, 80, 90 },
	{ "road-crossing", 200, 100, 90 },
	{ "road-crossing", 200, 160, 90 },
	{ "road-straight", 200, 180, 90 },
	{ "road-straight", 200, 200, 90 },
	{ "road-straight", 200, 220, 90 },
	{ "road-straight", 200, 240, 90 },
	{ "road-straight", 200, 260, 90 },
	{ "road-straight", 200, 280, 90 },
	{ "road-straight", 200, 300, 90 },
	{ "road-end", 200, 320, 90 },
	{ "road-end", 220, -320, -90 },
	{ "road-straight", 220, -300, 90 },
	{ "road-straight", 220, -280, 90 },
	{ "road-straight", 220, -260, 90 },
	{ "road-straight", 220, -240, 90 },
	{ "road-straight", 220, -220, 90 },
	{ "road-straight", 220, -200, 90 },
	{ "road-straight", 220, -180, 90 },
	{ "road-crossing", 220, -160, 90 },
	{ "road-crossing", 220, -100, 90 },
	{ "road-straight", 220, -80, 90 },
	{ "road-straight", 220, -60, 90 },
	{ "road-crossing", 220, -40, 90 },
	{ "road-crossing", 220, 0, 90 },
	{ "road-crossing", 220, 40, 90 },
	{ "road-straight", 220, 60, 90 },
	{ "road-straight", 220, 80, 90 },
	{ "road-crossing", 220, 100, 90 },
	{ "road-crossing", 220, 160, 90 },
	{ "road-straight", 220, 180, 90 },
	{ "road-straight", 220, 200, 90 },
	{ "road-straight", 220, 220, 90 },
	{ "road-straight", 220, 240, 90 },
	{ "road-straight", 220, 260, 90 },
	{ "road-straight", 220, 280, 90 },
	{ "road-straight", 220, 300, 90 },
	{ "road-end", 220, 320, 90 },
	{ "light-square", -290, -109, 0 },
	{ "light-square", -260, -151, 180 },
	{ "light-square", -230, -109, 0 },
	{ "light-square", -110, -109, 0 },
	{ "light-square", -80, -151, 180 },
	{ "light-square", -50, -109, 0 },
	{ "light-square", 70, -109, 0 },
	{ "light-square", 100, -151, 180 },
	{ "light-square", 130, -109, 0 },
	{ "light-square", 160, -151, 180 },
	{ "light-square", 250, -109, 0 },
	{ "light-square", 280, -151, 180 },
	{ "light-square", 310, -109, 0 },
	{ "light-square", 340, -151, 180 },
	{ "light-square", -290, 31, 0 },
	{ "light-square", -260, -31, 180 },
	{ "light-square", -230, 31, 0 },
	{ "light-square", -110, 31, 0 },
	{ "light-square", -80, -31, 180 },
	{ "light-square", -50, 31, 0 },
	{ "light-square", 70, 31, 0 },
	{ "light-square", 100, -31, 180 },
	{ "light-square", 130, 31, 0 },
	{ "light-square", 160, -31, 180 },
	{ "light-square", 250, 31, 0 },
	{ "light-square", 280, -31, 180 },
	{ "light-square", 310, 31, 0 },
	{ "light-square", 340, -31, 180 },
	{ "light-square-double", -300, 0, 0 },
	{ "tree-large", -280, 0, 180 },
	{ "light-square-double", -260, 0, 0 },
	{ "tree-large", -240, 0, 90 },
	{ "light-square-double", -220, 0, 0 },
	{ "light-square-double", -100, 0, 0 },
	{ "tree-large", -80, 0, -90 },
	{ "light-square-double", -60, 0, 0 },
	{ "light-square-double", 60, 0, 0 },
	{ "tree-large", 80, 0, 0 },
	{ "light-square-double", 100, 0, 0 },
	{ "tree-large", 120, 0, 0 },
	{ "light-square-double", 140, 0, 0 },
	{ "tree-large", 160, 0, 0 },
	{ "light-square-double", 260, 0, 0 },
	{ "tree-large", 280, 0, 180 },
	{ "light-square-double", 300, 0, 0 },
	{ "tree-large", 320, 0, 0 },
	{ "light-square", -290, 151, 0 },
	{ "light-square", -260, 109, 180 },
	{ "light-square", -230, 151, 0 },
	{ "light-square", -110, 151, 0 },
	{ "light-square", -80, 109, 180 },
	{ "light-square", -50, 151, 0 },
	{ "light-square", 70, 151, 0 },
	{ "light-square", 100, 109, 180 },
	{ "light-square", 130, 151, 0 },
	{ "light-square", 160, 109, 180 },
	{ "light-square", 250, 151, 0 },
	{ "light-square", 280, 109, 180 },
	{ "light-square", 310, 151, 0 },
	{ "light-square", 340, 109, 180 },
	{ "light-square", -149, -290, 90 },
	{ "light-square", -191, -260, -90 },
	{ "light-square", -149, -230, 90 },
	{ "light-square", -191, -200, -90 },
	{ "light-square", -149, -170, 90 },
	{ "light-square", -191, -80, -90 },
	{ "light-square", -149, -50, 90 },
	{ "light-square", -149, 70, 90 },
	{ "light-square", -149, 190, 90 },
	{ "light-square", -191, 220, -90 },
	{ "light-square", -149, 250, 90 },
	{ "light-square", -191, 280, -90 },
	{ "light-square", -149, 310, 90 },
	{ "light-square", -191, 340, -90 },
	{ "light-square", 31, -290, 90 },
	{ "light-square", -31, -260, -90 },
	{ "light-square", 31, -230, 90 },
	{ "light-square", -31, -200, -90 },
	{ "light-square", 31, -170, 90 },
	{ "light-square", -31, -80, -90 },
	{ "light-square", 31, -50, 90 },
	{ "light-square", 31, 70, 90 },
	{ "light-square", 31, 190, 90 },
	{ "light-square", -31, 220, -90 },
	{ "light-square", 31, 250, 90 },
	{ "light-square", -31, 280, -90 },
	{ "light-square", 31, 310, 90 },
	{ "light-square", -31, 340, -90 },
	{ "light-square-double", 0, -300, 90 },
	{ "tree-large", 0, -280, 90 },
	{ "light-square-double", 0, -260, 90 },
	{ "tree-large", 0, -240, 0 },
	{ "light-square-double", 0, -220, 90 },
	{ "tree-large", 0, -200, 0 },
	{ "light-square-double", 0, -180, 90 },
	{ "light-square-double", 0, -60, 90 },
	{ "light-square-double", 0, 60, 90 },
	{ "tree-large", 0, 80, -90 },
	{ "light-square-double", 0, 180, 90 },
	{ "tree-large", 0, 200, -90 },
	{ "light-square-double", 0, 220, 90 },
	{ "tree-large", 0, 240, 0 },
	{ "light-square-double", 0, 260, 90 },
	{ "tree-large", 0, 280, 90 },
	{ "light-square-double", 0, 300, 90 },
	{ "tree-large", 0, 320, 0 },
	{ "light-square", 231, -290, 90 },
	{ "light-square", 189, -260, -90 },
	{ "light-square", 231, -230, 90 },
	{ "light-square", 189, -200, -90 },
	{ "light-square", 231, -170, 90 },
	{ "light-square", 189, -80, -90 },
	{ "light-square", 231, -50, 90 },
	{ "light-square", 231, 70, 90 },
	{ "light-square", 231, 190, 90 },
	{ "light-square", 189, 220, -90 },
	{ "light-square", 231, 250, 90 },
	{ "light-square", 189, 280, -90 },
	{ "light-square", 231, 310, 90 },
	{ "light-square", 189, 340, -90 },
	{ "traffic-light", -149, -109, 180 },
	{ "traffic-light", -191, -151, 0 },
	{ "traffic-light", -149, 31, 180 },
	{ "traffic-light", -191, -31, 0 },
	{ "traffic-light", -149, 151, 180 },
	{ "traffic-light", -191, 109, 0 },
	{ "traffic-light", 31, -109, 180 },
	{ "traffic-light", -31, -151, 0 },
	{ "traffic-light", 31, 31, 180 },
	{ "traffic-light", -31, -31, 0 },
	{ "traffic-light", 31, 151, 180 },
	{ "traffic-light", -31, 109, 0 },
	{ "traffic-light", 231, -109, 180 },
	{ "traffic-light", 189, -151, 0 },
	{ "traffic-light", 231, 31, 180 },
	{ "traffic-light", 189, -31, 0 },
	{ "traffic-light", 231, 151, 180 },
	{ "traffic-light", 189, 109, 0 },
	{ "tree-small", -33.6, -196, -90 },
	{ "tree-small", -33.6, 160, 90 },
	{ "tree-small", -33.6, 188, -90 },
	{ "tree-small", -224, 33.6, 0 },
	{ "tree-small", -52, 33.6, 90 },
	{ "tree-small", 168, 33.6, 180 },
	{ "tree-small", 240, 33.6, -90 },
	{ "tree-small", -240, -33.6, 0 },
	{ "tree-small", -212, -33.6, 90 },
	{ "tree-small", -140, -33.6, 0 },
	{ "tree-small", 156, -33.6, 180 },
	{ "tree-small", -284.0, -98.5, 90 },
	{ "tree-small", 178.0, -98.5, 180 },
	{ "tree-large", -283.0, -161.5, -90 },
	{ "tree-large", -244.0, -161.5, 90 },
	{ "tree-large", -206.0, -161.5, 0 },
	{ "tree-large", -279.0, -41.5, -90 },
	{ "tree-small", -286.0, 161.5, 0 },
	{ "tree-large", -138.0, 161.5, 180 },
	{ "tree-small", -98.0, 161.5, -90 },
	{ "tree-small", -138.5, -307.0, -90 },
	{ "tree-small", -201.5, 72.0, 0 },
	{ "tree-large", 41.5, 304.0, 0 },
	{ "tree-small", -41.5, 274.0, 90 },
	{ "tree-small", 241.5, 276.0, -90 },
	{ "tree-small", -79.0, 253.5, 90 },
	{ "tree-large", -134.0, 218.5, 180 },
	{ "tree-large", -93.0, 218.5, 90 },
	{ "tree-small", 61.16, -306.28, 0 },
	{ "tree-large", 174.94, -267.37, 180 },
	{ "tree-large", 125.27, -187.57, 90 },
	{ "tree-large", 174.39, -174.98, -90 },
	{ "tree-small", 87.99, -289.66, -90 },
	{ "tree-large", 48.56, -221.28, 180 },
	{ "tree-large", 136.85, -202.39, 0 },
	{ "tree-small", 67.23, -199.08, 0 },
	{ "tree-small", 160.75, -162.4, 180 },
	{ "tree-large", 164.02, -256.16, -90 },
	{ "tree-large", 53.67, -179.24, 180 },
	{ "tree-large", 158.86, -174.0, 0 },
	{ "tree-large", 155.93, -205.66, -90 },
	{ "tree-small", 57.66, -270.01, 90 },
	{ "tree-small", 123.87, -301.55, 90 },
	{ "tree-small", 167.05, -213.62, -90 },
	{ "tree-large", 89.88, -266.77, 180 },
	{ "tree-large", 176.95, -298.8, 180 },
	{ "tree-large", 144.16, -175.06, 90 },
	{ "tree-large", 68.3, -267.64, 0 },
	{ "tree-large", 51.87, -296.71, 90 },
	{ "tree-small", 56.31, -205.78, 90 },
	{ "tree-small", 87.53, -186.1, 0 },
	{ "tree-large", 129.57, -165.67, 180 },
	{ "tree-large", 59.92, -191.8, 90 },
	{ "tree-large", 124.47, -291.49, 90 },
	{ "tree-small", 43.65, -289.15, 0 },
	{ "tree-large", 71.48, -173.28, 180 },
	{ "tree-small", 91.54, -166.35, 90 },
	{ "tree-large", 167.03, -295.28, 180 },
	{ "tree-large", 83.94, -208.44, 90 },
	{ "tree-small", 85.07, -222.18, 0 },
	{ "tree-large", 78.79, -264.88, 180 },
	{ "tree-large", 74.23, -295.8, 0 },
	{ "tree-large", 90.85, -304.31, -90 },
	{ "tree-large", 64.8, -251.08, -90 },
	{ "tree-large", 152.78, -296.04, -90 },
	{ "tree-small", 66.56, -163.36, 90 },
	{ "tree-large", 74.07, -285.64, 180 },
	{ "tree-large", 79.92, -165.21, 180 },
	{ "tree-large", 154.24, -185.43, -90 },
	{ "tree-small", 58.48, -285.57, 180 },
	{ "tree-large", 73.33, -307.3, 180 },
	{ "tree-large", 140.93, -220.05, 0 },
	{ "tree-large", 85.21, -254.28, 180 },
	{ "tree-large", 177.97, -254.93, 90 },
	{ "tree-small", 141.11, -303.15, 180 },
	{ "tree-large", 129.45, -260.12, -90 },
	{ "tree-small", 160.86, -195.7, -90 },
	{ "tree-large", 178.05, -162.36, 90 },
	{ "tree-large", 176.36, -204.86, -90 },
	{ "tree-large", 95.54, -204.01, 0 },
	{ "tree-large", 169.99, -184.54, 0 },
	{ "tree-large", 47.52, -200.17, 0 },
	{ "tree-large", 98.71, -192.09, 90 },
	{ "tree-small", 132.14, 281.09, -90 },
	{ "tree-large", 280.75, -100.96, -90 },
	{ "tree-large", -91.45, -251.06, 90 },
	{ "tree-large", -54.99, -258.84, 0 },
	{ "tree-small", 247.29, -298.83, 0 },
	{ "tree-large", -266.65, 198.9, 180 },
	{ "tree-small", 238.33, -268.1, 90 },
	{ "tree-small", -243.12, -309.03, -90 },
	{ "tree-small", -129.34, 311.52, 180 },
	{ "tree-large", 290.41, -70.84, 0 },
	{ "tree-large", -133.7, 293.82, 90 },
	{ "tree-large", -311.91, -50.76, 0 },
	{ "tree-large", 278.82, 280.48, 90 },
	{ "tree-small", 301.01, 307.94, -90 },
	{ "tree-small", -102.68, 308.29, 90 },
	{ "tree-large", -86.3, 297.32, -90 },
	{ "tree-small", 310.13, -225.48, 180 },
	{ "tree-large", 105.2, 280.27, -90 },
	{ "tree-small", -42.75, 211.45, 90 },
	{ "tree-small", 296.02, 189.12, 180 },
	{ "tree-large", 275.97, -219.54, -90 },
	{ "tree-small", -259.82, 97.76, 180 },
	{ "tree-small", -308.56, 202.74, -90 },
	{ "tree-large", 138.5, 307.5, 90 },
	{ "tree-small", -199.41, -98.33, 180 },
	{ "tree-large", -54.93, 217.04, 90 },
	{ "tree-small", 298.15, 160.59, 90 },
	{ "tree-small", -292.24, 213.93, -90 },
	{ "tree-large", 293.36, 280.89, -90 },
	{ "tree-large", 311.27, 191.51, 180 },
	{ "tree-large", 287.08, 301.57, 180 },
	{ "tree-small", -49.46, 295.04, 0 },
	{ "tree-small", -52.86, 309.2, 0 },
	{ "tree-small", -198.06, -45.83, 180 },
	{ "tree-small", -212.82, -304.01, 0 },
	{ "tree-large", 302.99, 265.78, 0 },
	{ "tree-small", -104.66, -253.34, 180 },
	{ "tree-small", 295.03, 239.85, 180 },
	{ "tree-large", 309.3, -201.95, 0 },
	{ "tree-small", -278.05, -304.86, 90 },
	{ "tree-large", -197.87, -201.23, 90 },
	{ "tree-large", -84.61, -197.91, 0 },
	{ "tree-small", -115.34, -265.79, -90 },
	{ "tree-small", -211.74, -97.84, -90 },
	{ "tree-small", -305.61, -309.57, 180 },
	{ "tree-large", 308.32, 168.48, -90 },
	{ "tree-small", -310.58, -232.33, -90 },
	{ "tree-large", 86.9, 302.5, 180 },
	{ "tree-large", 302.99, -39.57, -90 },
	{ "tree-small", -219.76, -85.13, 0 },
	{ "tree-large", -84.62, -176.65, 180 },
	{ "tree-small", -293.66, -285.24, -90 },
	{ "tree-large", 260.06, -92.54, -90 },
	{ "tree-small", -40.85, -211.94, 0 },
	{ "tree-small", -79.87, -300.34, -90 },
	{ "tree-small", -269.05, 220.64, 0 },
	{ "tree-small", 260.67, -41.5, 180 },
	{ "tree-large", -104.34, 293.44, 90 },
	{ "tree-small", -269.11, -291.42, 0 },
	{ "tree-small", 246.0, -250.03, 180 },
	{ "tree-large", 243.99, -97.74, 90 },
	{ "tree-small", 93.02, 276.59, -90 },
	{ "tree-small", -216.84, -194.26, 90 },
	{ "tree-large", -72.07, -180.19, 180 },
	{ "tree-large", 175.19, 292.38, 0 },
	{ "tree-small", 306.17, 255.73, 180 },
	{ "tree-large", 294.59, 177.39, 90 },
	{ "tree-large", -134.09, -206.25, 0 },
	{ "tree-large", -237.32, -285.96, 90 },
	{ "tree-small", -197.11, -304.85, 0 },
	{ "tree-large", -83.09, -274.15, -90 },
	{ "tree-small", -94.13, -267.13, 0 },
	{ "tree-large", -106.49, -218.34, 90 },
	{ "tree-large", 253.07, -288.07, 180 },
	{ "tree-large", 282.16, -203.84, -90 },
	{ "tree-small", -198.08, -85.51, 90 },
	{ "tree-small", -255.56, -308.97, 0 },
	{ "tree-small", -142.19, -256.52, 180 },
	{ "tree-large", 303.7, -82.73, -90 },
	{ "tree-large", -200.58, -262.64, -90 },
	{ "tree-small", -101.66, -208.0, 180 },
	{ "tree-small", 273.14, -43.97, -90 },
	{ "tree-small", -73.84, -195.92, 180 },
	{ "tree-large", 237.77, -282.45, 0 },
	{ "tree-large", 238.52, -43.46, 180 },
	{ "tree-large", 159.48, 309.14, 90 },
	{ "tree-large", -117.24, -253.11, 90 },
	{ "tree-large", -310.16, -216.49, 90 },
	{ "tree-large", -202.09, -287.5, 90 },
	{ "tree-large", 305.41, 239.55, 90 },
	{ "tree-small", -80.25, -217.79, -90 },
	{ "tree-small", 276.73, 291.24, 180 },
	{ "tree-large", -241.05, 102.9, 180 },
	{ "tree-large", 251.65, -267.54, 90 },
	{ "tree-small", -260.23, 180.08, -90 },
	{ "tree-large", 310.42, -100.24, -90 },
	{ "tree-large", -210.55, -72.89, 0 },
	{ "tree-small", -292.53, -308.2, 90 },
	{ "tree-large", -304.57, -61.15, 180 },
	{ "tree-large", 292.72, -55.92, 90 },
	{ "tree-large", -62.33, 295.93, -90 },
	{ "tree-large", -72.71, 290.64, 90 },
	{ "tree-large", -225.19, -304.76, -90 },
	{ "tree-large", -274.33, 102.15, -90 },
	{ "tree-small", -305.88, 215.52, 180 },
	{ "tree-small", -302.62, -297.24, 0 },
	{ "tree-small", -310.77, -37.65, 180 },
	{ "tree-small", 156.42, 293.42, 180 },
	{ "tree-small", 294.54, 209.0, 0 },
	{ "tree-large", 295.24, -94.46, -90 },
	{ "tree-small", -67.09, -266.72, 90 },
	{ "tree-large", -119.72, 291.58, 180 },
	{ "tree-large", 301.4, -69.29, 90 },
	{ "tree-small", -43.18, -249.42, -90 },
	{ "tree-small", -298.99, -43.31, 90 },
	{ "tree-small", -123.52, -210.38, 90 },
	{ "tree-small", -208.46, -227.87, -90 },
	{ "tree-large", -207.72, -217.84, 0 },
	{ "tree-large", -225.48, -291.42, 180 },
	{ "tree-small", -285.29, 101.75, 0 },
	{ "tree-large", -296.44, 101.32, 0 },
	{ "tree-small", 108.11, 304.48, 90 },
	{ "tree-large", 309.29, 291.22, 0 },
	{ "tree-small", 273.3, 224.67, 180 },
	{ "tree-large", 178.22, 305.15, 90 },
	{ "tree-small", -306.38, -285.81, 90 },
	{ "tree-small", -61.92, -213.12, 90 },
	{ "tree-large", 244.59, 226.55, 180 },
	{ "tree-small", -90.96, 310.5, 180 },
	{ "tree-large", -255.46, 164.28, 90 },
	{ "tree-large", 305.59, -58.07, 0 },
	{ "tree-small", 121.46, 292.79, 180 },
	{ "dumpster", 252, 234, 90 },
	{ "dumpster", 288, 266, 0 },
	{ "dumpster", -150, -190, 90 },
	{ "construction-cone", 232, -40, 0 },
	{ "construction-cone", 236, -40, 0 },
	{ "construction-cone", 240, -40, 0 },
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
	-- meio das ruas largas: asfalto por cima das calçadas do meio + faixa dupla amarela (só visual, sem colisão)
	local meio = Instance.new("Model")
	meio.Name = "MeioDasRuas"
	for _, f in MEIO_RUAS do
		local p = Instance.new("Part")
		p.Name = if f[5] == 1 then "FaixaAmarela" else "AsfaltoMeio"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local alto = if f[5] == 1 then 0.47 else 0.45
		p.Size = Vector3.new(f[3], 0.1, f[4])
		p.CFrame = CFrame.new(f[1], alto - 0.05, f[2])
		p.Color = if f[5] == 1 then Color3.fromRGB(240, 186, 60) else Color3.fromRGB(56, 56, 59)
		p.Parent = meio
	end
	meio.Parent = pasta
	local Fachadas = ServerStorage:FindFirstChild("Fachadas")
	if Fachadas then
		local ok, erro = pcall(function()
			require(Fachadas).montar(LOJAS, CALCADAS, PLACAS_P, pasta, verAgora)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar as lojas: " .. tostring(erro))
		end
	end
	local CasasEUA = ServerStorage:FindFirstChild("CasasEUA")
	if CasasEUA then
		local ok, erro = pcall(function()
			require(CasasEUA).montar(CASAS_EUA, EXTRAS_BAIRRO, pasta, verAgora)
		end)
		if not ok then
			warn("[Cidade] Erro ao montar as casas: " .. tostring(erro))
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
	print(("[Cidade] Cidade montada: %d peças, %d lojas, %d casas."):format(colocadas, #LOJAS, #CASAS_EUA))
	return true
end

return MontarCidade
