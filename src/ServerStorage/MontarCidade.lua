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
	["casa-moderna"] = { 180, 0.6 },
	["casa-palm"] = { 0, 0.65 },
	["predio-esquina"] = { -90, 0.8 },
	["predio-loja"] = { -90, 0.8 },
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
	{ "predio-loja", -259.0, -71.0, 180 },
	{ "casa-canada-1", 127.0, -85.5, 180 },
	{ "casa-canada-1", -271.0, -154.5, 0 },
	{ "casa-canada-1", -227.0, -154.5, 0 },
	{ "casa-canada-2", 67.5, -160.5, 0 },
	{ "casa-moderna", 143.5, -179.5, 0 },
	{ "predio-loja", 251.0, -169.0, 0 },
	{ "casa-palm", -250.5, 66.5, 180 },
	{ "casa-canada-2", 244.5, 60.5, 180 },
	{ "predio-esquina", -269.0, 157.0, 180 },
	{ "predio-loja", -101.0, 169.0, 180 },
	{ "casa-canada-2", -119.5, -260.5, -90 },
	{ "predio-esquina", -123.0, -204.0, -90 },
	{ "casa-canada-1", -125.5, 242.0, -90 },
	{ "casa-canada-1", -194.5, -81.0, 90 },
	{ "casa-canada-1", 54.5, -271.0, -90 },
	{ "casa-canada-1", 54.5, -227.0, -90 },
	{ "casa-canada-1", 54.5, 267.0, -90 },
	{ "casa-canada-1", -54.5, -271.0, 90 },
	{ "casa-canada-1", -54.5, -227.0, 90 },
	{ "predio-esquina", -57.0, -181.0, 90 },
	{ "casa-canada-1", -54.5, 255.0, 90 },
	{ "casa-canada-2", 159.5, -260.5, 90 },
	{ "casa-canada-2", 159.5, 184.5, 90 },
	{ "casa-canada-2", 159.5, 249.5, 90 },
	{ "tree-large", 236.94, 262.53, 0 },
	{ "tree-large", 101.24, 264.43, 0 },
	{ "tree-large", -185.15, 45.25, 90 },
	{ "tree-small", -185.48, -291.89, 90 },
	{ "tree-small", 92.16, -279.21, 180 },
	{ "tree-large", 79.82, 140.15, 0 },
	{ "tree-small", 272.87, -68.27, 90 },
	{ "tree-small", -191.96, -205.17, 90 },
	{ "tree-large", -220.28, -282.27, 0 },
	{ "tree-large", 122.84, -255.17, -90 },
	{ "tree-large", 124.73, -235.95, 90 },
	{ "tree-large", 109.4, -266.81, -90 },
	{ "tree-small", 125.54, 256.13, 180 },
	{ "tree-small", 97.39, -239.29, 180 },
	{ "tree-large", 225.83, -219.23, -90 },
	{ "tree-large", -50.43, 204.26, -90 },
	{ "tree-large", 115.46, 272.2, -90 },
	{ "tree-small", 98.33, -290.37, 90 },
	{ "tree-large", -40.62, 223.53, -90 },
	{ "tree-small", -235.01, 155.6, 180 },
	{ "tree-large", 279.07, -216.44, 180 },
	{ "tree-small", 247.16, 93.48, -90 },
	{ "tree-large", -190.81, -143.68, -90 },
	{ "tree-small", 281.75, -50.44, -90 },
	{ "tree-small", -180.67, 276.68, 90 },
	{ "tree-small", 81.02, -233.51, -90 },
	{ "tree-small", -184.65, 238.18, -90 },
	{ "tree-large", 245.67, -91.33, 90 },
	{ "tree-small", 265.08, -211.79, 0 },
	{ "tree-large", 226.06, -272.38, 90 },
	{ "tree-small", -179.68, 73.86, -90 },
	{ "tree-large", 276.99, 260.9, 0 },
	{ "tree-large", 288.97, 140.02, 90 },
	{ "tree-large", -215.4, -50.62, -90 },
	{ "tree-small", 242.33, 273.38, 90 },
	{ "tree-large", 127.37, 291.71, -90 },
	{ "tree-small", -61.26, 151.64, -90 },
	{ "tree-large", 291.15, 186.25, 90 },
	{ "tree-large", -142.46, 203.04, -90 },
	{ "tree-small", -182.96, -37.37, 90 },
	{ "tree-large", -187.1, 218.52, 90 },
	{ "tree-small", -91.51, -202.26, -90 },
	{ "tree-small", 89.1, -266.47, 180 },
	{ "tree-small", 223.51, -85.71, 180 },
	{ "tree-large", -71.59, 221.99, 90 },
	{ "tree-small", -74.22, 288.58, 0 },
	{ "tree-large", -290.3, -238.05, 90 },
	{ "tree-large", -142.81, 179.6, 0 },
	{ "tree-small", -230.6, 143.8, 90 },
	{ "tree-small", 291.54, -63.36, -90 },
	{ "tree-large", -291.12, -250.35, -90 },
	{ "tree-large", 257.81, 266.18, 0 },
	{ "tree-small", -209.34, -271.41, 180 },
	{ "tree-large", 284.37, 160.31, 0 },
	{ "tree-large", -189.1, -156.03, 180 },
	{ "tree-large", -50.55, 142.74, 180 },
	{ "tree-large", -233.47, 173.24, 90 },
	{ "tree-large", 268.22, 274.84, 90 },
	{ "tree-small", 285.96, 291.36, -90 },
	{ "tree-small", -83.25, -276.88, 90 },
	{ "tree-large", -142.13, 142.37, 90 },
	{ "tree-large", -128.78, 283.06, -90 },
	{ "tree-large", -94.94, -154.55, 180 },
	{ "tree-large", -289.23, -213.67, 0 },
	{ "tree-small", -186.06, -177.83, 0 },
	{ "tree-small", -241.03, -274.1, 0 },
	{ "tree-large", -179.58, 198.46, 180 },
	{ "tree-small", 219.67, -230.58, 90 },
	{ "tree-small", 291.63, 262.9, -90 },
	{ "tree-large", -68.53, -142.17, 180 },
	{ "tree-small", 61.29, 140.99, 180 },
	{ "tree-small", -92.87, 255.49, 180 },
	{ "tree-large", -82.19, -248.47, -90 },
	{ "tree-large", 291.78, -171.79, -90 },
	{ "dumpster", 232, 214, 90 },
	{ "dumpster", 268, 246, 0 },
	{ "dumpster", -150, -170, 0 },
	{ "dumpster", 40, 92, 90 },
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
	print(("[Cidade] Cidade montada: %d peças."):format(colocadas))
	return true
end

return MontarCidade
