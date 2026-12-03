--[[
	DADOS DO MAPA DA CIDADE — gerado por ferramentas/gerar_cidade.py (não edite à mão: rode o gerador).
	Usado pelo minimapa e pelo app 🗺 Mapa do celular (Cliente/Mapa.lua).
	Coordenadas em studs (x, z). Norte do mapa = -Z.
]]
return {
	limite = 310, -- a cidade vai de -limite a +limite
	larguraPista = 20, -- cada pista tem esta largura
	ruasH = { -120, 0, 120 }, -- centro das ruas leste-oeste (z)
	ruasV = { -160, 0, 200 }, -- centro das ruas norte-sul (x)
	meiaRua = { [-160] = 12, [-120] = 12, [0] = 32, [120] = 12, [200] = 12 }, -- meia largura com calçada, por centro de rua
	pistasH = { -120, -20, 20, 120 }, -- z de cada pista
	pistasV = { -160, -20, 20, 200 }, -- x de cada pista
	canteirosH = { 0 }, -- avenidas duplas: canteiro no centro
	canteirosV = { 0 },
	-- { x, z, largura, profundidade, tipo } · tipo 1 comercial, 2 arranha-céu, 3 casa
	predios = {
		{ -259.0, -71.0, 62, 66, 1 },
		{ 127.0, -85.5, 38, 37, 3 },
		{ -271.0, -154.5, 38, 37, 3 },
		{ -227.0, -154.5, 38, 37, 3 },
		{ 67.5, -160.5, 59, 49, 3 },
		{ 143.5, -179.5, 81, 87, 3 },
		{ 251.0, -169.0, 62, 66, 1 },
		{ -250.5, 66.5, 79, 61, 3 },
		{ 244.5, 60.5, 59, 49, 3 },
		{ -269.0, 157.0, 42, 42, 1 },
		{ -101.0, 169.0, 62, 66, 1 },
		{ -119.5, -260.5, 49, 59, 3 },
		{ -123.0, -204.0, 42, 42, 1 },
		{ -125.5, 242.0, 37, 38, 3 },
		{ -194.5, -81.0, 37, 38, 3 },
		{ 54.5, -271.0, 37, 38, 3 },
		{ 54.5, -227.0, 37, 38, 3 },
		{ 54.5, 267.0, 37, 38, 3 },
		{ -54.5, -271.0, 37, 38, 3 },
		{ -54.5, -227.0, 37, 38, 3 },
		{ -57.0, -181.0, 42, 42, 1 },
		{ -54.5, 255.0, 37, 38, 3 },
		{ 159.5, -260.5, 49, 59, 3 },
		{ 159.5, 184.5, 49, 59, 3 },
		{ 159.5, 249.5, 49, 59, 3 },
	},
	-- prédios do jogo { xmin, xmax, zmin, zmax }
	areasJogo = {
		{ -105, -35, -107, -55 },
		{ 44, 96, -104, -40 },
		{ -131, -69, 50, 90 },
		{ 235, 265, 217, 243 },
		{ 212, 228, 222, 238 },
		{ -277, -203, -255, -185 },
		{ 35, 115, 47, 102 },
		{ 121, 179, 60, 108 },
		{ -145, -105, -166, -134 },
		{ 251, 299, -298, -237 },
		{ 213, 251, -72, -48 },
		{ -216, -184, 138, 186 },
		{ 35, 121, 153, 239 },
		{ 34, 66, 34, 46 },
		{ 210, 264, 130, 190 },
	},
}
