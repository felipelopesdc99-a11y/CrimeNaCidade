--[[
	BAIRRO NOBRE — desenho (pedido do Felipe, 04/12/2026: "bairros com mansões, casas que vai poder alugar ou comprar").
	Fica a LESTE da cidade (fora do chão dela: x 700..970, z -320..320), ligado pela Avenida Principal z = 0.
	Usado pelo servidor (Sistemas/Imoveis.lua monta tudo) e pelo mapa do celular (Cliente/Mapa.lua desenha).
	- Alameda dos Reis: z = 0, de x 648 (anel da cidade) até 962.
	- Rua das Palmeiras: x = 836, de z -312 a 312.
	- Ao norte da Alameda: 4 MANSÕES; ao sul: 12 CASAS. Todas de frente para a Rua das Palmeiras.
	Cada lote: CFrame `cf` com a origem no meio da frente (beira da calçada) e o -Z local apontando para dentro do lote.
	Coordenadas locais de um lote: lat (lado, X local) e prof (profundidade, para dentro = -Z local).
]]
local B = {}

B.area = { 700, 970, -320, 320 } -- xmin, xmax, zmin, zmax (chão de grama do bairro)
B.meiaRua = 17 -- asfalto ±12 + calçada 5
B.asfalto = 12
B.ruas = {
	{ nome = "Alameda dos Reis", x0 = 648, x1 = 962, z0 = -17, z1 = 17, eixo = "H", c = 0 },
	{ nome = "Rua das Palmeiras", x0 = 819, x1 = 853, z0 = -312, z1 = 312, eixo = "V", c = 836 },
}

-- partes de cada tipo de imóvel, em coordenadas locais do lote { lat0, lat1, prof0, prof1 }
B.planta = {
	casa = {
		corpo = { -10, 18, 16, 46 },
		garagem = { -23, -11, 16, 40 },
	},
	mansao = {
		corpo = { -40, 24, 24, 68 },
		garagem = { 25, 55, 24, 52 },
		piscina = { -30, 10, 80, 100 },
	},
}

B.lotes = {}
local function lote(id, tipo, frenteX, zc, dentroX, largura, profundidade)
	local frente = Vector3.new(frenteX, 0, zc)
	table.insert(B.lotes, {
		id = id,
		tipo = tipo,
		cf = CFrame.lookAt(frente, frente + Vector3.new(dentroX, 0, 0)),
		largura = largura,
		profundidade = profundidade,
	})
end
-- mansões (norte da Alameda): 2 de cada lado da Rua das Palmeiras
for i, faixa in { { -312, -166 }, { -162, -17 } } do
	local zc = (faixa[1] + faixa[2]) / 2
	local larg = faixa[2] - faixa[1]
	lote("M" .. (2 * i - 1), "mansao", 819, zc, -1, larg, 115)
	lote("M" .. (2 * i), "mansao", 853, zc, 1, larg, 115)
end
-- casas (sul da Alameda): 6 de cada lado
local Z0, Z1, N = 17, 312, 6
local passo = (Z1 - Z0) / N
for i = 1, N do
	local zc = Z0 + (i - 0.5) * passo
	lote("C" .. (2 * i - 1), "casa", 819, zc, -1, passo, 115)
	lote("C" .. (2 * i), "casa", 853, zc, 1, passo, 115)
end

-- ponto do mundo a partir de coordenadas locais do lote (y = altura acima do chão)
function B.ponto(l, lat: number, y: number, prof: number): Vector3
	return (l.cf * CFrame.new(lat, y, -prof)).Position
end

-- retângulo { xmin, xmax, zmin, zmax } no mundo de uma parte da planta (para o mapa)
function B.retMundo(l, r)
	local a = B.ponto(l, r[1], 0, r[3])
	local b = B.ponto(l, r[2], 0, r[4])
	return { math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z) }
end

function B.porId(id: string)
	for _, l in B.lotes do
		if l.id == id then
			return l
		end
	end
	return nil
end

return B
