--[[
	MONTANHAS EM VOLTA DO MAPA (pedido do Felipe, 04/12/2026: "umas montanhas... não fique essa borda sem nada
	onde o mapa acaba, está muito feio um quadradão flutuante").
	Rodar no execute_luau (datamodel EDIÇÃO) e depois salvar o lugar: o Terreno fica gravado no .rbxlx, não roda no Play.
	Faz um anel de Terreno em volta de tudo que tem chão (cidade ±700 e Bairro Nobre x 700..970, z -320..320):
	começa rente ao chão (y = 0, cobre a beira da peça Chao), sobe em morros de grama e vira montanha de pedra
	com neve nos picos. Só mexe nas colunas FORA do chão do jogo (o lago e o resto do Terreno ficam como estão).
	Para rodar em partes (se o execute_luau demorar demais), ponha antes do código: FAIXA = { primeiro, ultimo }
	(números dos blocos de 256 × 256 studs, 1..56).
]]
local T = workspace.Terrain
local RES = 4
local AREAS = { { -700, 700, -700, 700 }, { 700, 970, -320, 320 } } -- xmin, xmax, zmin, zmax
local LARGURA = 360 -- até onde as montanhas vão para fora do chão
local Y0, Y1 = -40, 280 -- de onde o Terreno começa (embaixo) até o teto dos picos
local SEMENTE = 7.31
local BLOCO = 256 -- studs por bloco (64 voxels)
local X0 = AREAS[1][1] - LARGURA -- -1060
local Z0 = AREAS[1][3] - LARGURA
local X1 = AREAS[2][2] + LARGURA -- 1330
local Z1 = AREAS[1][4] + LARGURA

local M = Enum.Material

local function distFora(x, z)
	local melhor = math.huge
	for _, a in AREAS do
		local dx = math.max(a[1] - x, 0, x - a[2])
		local dz = math.max(a[3] - z, 0, z - a[4])
		local d = math.sqrt(dx * dx + dz * dz)
		if d < melhor then
			melhor = d
		end
	end
	return melhor
end

local function ruido(x, z, escala, s)
	return math.noise(x / escala + s, z / escala - s, SEMENTE)
end

local function fbm(x, z)
	local v, a, e, tot = 0, 1, 260, 0
	for i = 1, 5 do
		v += ruido(x, z, e, i * 13.7) * a
		tot += a
		a *= 0.5
		e *= 0.5
	end
	return v / tot
end

-- nil = coluna dentro do chão do jogo (ou longe demais): não mexe
local function altura(x, z)
	local d = distFora(x, z)
	if d <= 0 or d > LARGURA then
		return nil
	end
	local t = math.clamp((d - 14) / 230, 0, 1)
	local s = t * t * (3 - 2 * t)
	local crista = 1 - math.abs(ruido(x, z, 140, 3.3) * 2)
	local pico = 150 + fbm(x, z) * 200 + crista * crista * 70
	local beira = math.min(d, 14) * 0.2 -- gramado subindo de leve logo depois da beira
	local detalhe = fbm(x * 1.7 + 50, z * 1.7 - 50) * 16 * math.clamp(d / 50, 0, 1)
	return math.clamp(beira + s * pico + detalhe, 0, Y1 - 8)
end

local function materialTopo(x, z, h, inclinacao)
	if h > 215 + ruido(x, z, 60, 9.1) * 40 and inclinacao < 1.6 then
		return M.Snow
	end
	if inclinacao > 1.5 or (h > 140 and inclinacao > 0.95) then
		return if ruido(x, z, 40, 4.4) > 0 then M.Rock else M.Slate
	end
	if h > 175 then
		return M.Ground
	end
	local n = ruido(x, z, 50, 2.2)
	if n > 0.22 then
		return M.LeafyGrass
	elseif n < -0.3 and h > 30 then
		return M.Ground
	end
	return M.Grass
end

local nx = math.ceil((X1 - X0) / BLOCO)
local nz = math.ceil((Z1 - Z0) / BLOCO)
local ny = (Y1 - Y0) / RES
local feitos, pulados, colunas = 0, 0, 0
local inicio = os.clock()
local faixa = FAIXA or { 1, nx * nz }

local indice = 0
for bi = 0, nx - 1 do
	for bj = 0, nz - 1 do
		indice += 1
		if indice < faixa[1] or indice > faixa[2] then
			continue
		end
		local bx, bz = X0 + bi * BLOCO, Z0 + bj * BLOCO
		local n = BLOCO / RES
		-- alturas do bloco + 1 coluna de borda (para a inclinação)
		local H = {}
		local algum = false
		for i = 0, n + 1 do
			H[i] = {}
			for k = 0, n + 1 do
				local x = bx + (i - 1) * RES + RES / 2
				local z = bz + (k - 1) * RES + RES / 2
				H[i][k] = altura(x, z)
				if H[i][k] and i >= 1 and i <= n and k >= 1 and k <= n then
					algum = true
				end
			end
		end
		if not algum then
			pulados += 1
			continue
		end
		local regiao = Region3.new(Vector3.new(bx, Y0, bz), Vector3.new(bx + BLOCO, Y1, bz + BLOCO))
		local mats, occs = T:ReadVoxels(regiao, RES)
		for i = 1, n do
			for k = 1, n do
				local h = H[i][k]
				if not h then
					continue
				end
				colunas += 1
				local x = bx + (i - 1) * RES + RES / 2
				local z = bz + (k - 1) * RES + RES / 2
				local hx = ((H[i + 1][k] or h) - (H[i - 1][k] or h)) / (2 * RES)
				local hz = ((H[i][k + 1] or h) - (H[i][k - 1] or h)) / (2 * RES)
				local incl = math.sqrt(hx * hx + hz * hz)
				local topo = materialTopo(x, z, h, incl)
				for j = 1, ny do
					local yb = Y0 + (j - 1) * RES
					local occ
					if h >= yb + RES then
						occ = 1
					elseif h <= yb then
						occ = 0
					else
						occ = (h - yb) / RES
					end
					local m
					if occ <= 0 then
						m = M.Air
					else
						local prof = h - (yb + RES)
						if prof < 4 then
							m = topo
						elseif prof < 12 and topo ~= M.Snow then
							m = if topo == M.Rock or topo == M.Slate then topo else M.Ground
						else
							m = M.Rock
						end
					end
					mats[i][j][k] = m
					occs[i][j][k] = if m == M.Air then 0 else occ
				end
			end
		end
		T:WriteVoxels(regiao, RES, mats, occs)
		feitos += 1
	end
end

return string.format(
	"Montanhas: %d blocos escritos, %d pulados (dentro do chão), %d colunas, %.1f s (faixa %d..%d de %d)",
	feitos,
	pulados,
	colunas,
	os.clock() - inicio,
	faixa[1],
	faixa[2],
	nx * nz
)
