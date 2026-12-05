--[[
	GRAMADO (pedido do Felipe, 04/12/2026: "melhora visual da grama da cidade").
	O chão da cidade (workspace.Chao) é uma peça de grama de uma cor só, e de longe parecia um tapete liso.
	Este módulo espalha MANCHAS de grama por cima dele (tons mais claros e mais escuros, grama alta e um pouco de
	terra), seguindo um ruído para formar "manchas" grandes e naturais, só onde o chão está livre (sem rua, calçada,
	prédio, casa, árvore; debaixo deles a mancha fica escondida). As manchas não têm colisão nem CanQuery (bala, câmera e raios de chão passam).
	Roda no Main depois da cidade, das ruas e dos outdoors. Números em Config.Gramado.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local Gramado = {}

local function ehChao(inst: Instance?): boolean
	return inst ~= nil and inst:IsA("BasePart") and inst.Name:sub(1, 4) == "Chao"
end

function Gramado.montar()
	local G = Config.Gramado
	if not G then
		return
	end
	local chao = workspace:FindFirstChild("Chao")
	if not chao then
		return
	end
	local cidade = workspace:FindFirstChild("CidadeGerada") or workspace
	local velha = cidade:FindFirstChild("Gramado")
	if velha then
		velha:Destroy()
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Gramado"

	if G.corChao then
		chao.Color = G.corChao
	end
	if G.corGramaTerreno then
		workspace.Terrain:SetMaterialColor(Enum.Material.Grass, G.corGramaTerreno)
	end
	if G.decoracaoTerreno ~= nil then
		pcall(function()
			workspace.Terrain.Decoration = G.decoracaoTerreno
		end)
	end

	local topo = chao.Position.Y + chao.Size.Y / 2
	local raio = RaycastParams.new()
	raio.FilterType = Enum.RaycastFilterType.Exclude
	raio.FilterDescendantsInstances = { pasta }

	local sorte = Random.new(G.semente or 1204)
	local L = G.limite
	local passo = G.passo
	local n = 0
	local lote = 0
	local feitas = {} -- [celula] = { {x, z, r} } para as manchas quase não se sobreporem
	local function celula(ix, iz)
		return ix * 100000 + iz
	end
	for x = -L + passo / 2, L - passo / 2, passo do
		for z = -L + passo / 2, L - passo / 2, passo do
			local cx = x + sorte:NextNumber(-passo * 0.3, passo * 0.3)
			local cz = z + sorte:NextNumber(-passo * 0.3, passo * 0.3)
			local ruido = math.noise(cx / G.escalaRuido, cz / G.escalaRuido, 3.7)
			-- escolhe o tipo pela faixa do ruído (sem tipo = deixa a grama do chão aparecer)
			local tipo = nil
			for _, t in G.tipos do
				if ruido >= t.ruido[1] and ruido < t.ruido[2] then
					tipo = t
					break
				end
			end
			if tipo then
				local w = sorte:NextNumber(G.tamanho[1], G.tamanho[2])
				local d = sorte:NextNumber(G.tamanho[1], G.tamanho[2])
				local giro = CFrame.Angles(0, sorte:NextNumber(0, math.pi), 0)
				local base = CFrame.new(cx, topo, cz) * giro
				-- o meio e os 4 cantos precisam ter o chão embaixo (não cai no buraco do lago nem fora do mapa).
				-- Não precisa estar livre: a mancha é tão fina (topo a ~0,13 do chão) que fica ESCONDIDA debaixo de
				-- calçada, asfalto, casa (tudo fica a 0,2 ou mais). Só não cria se o meio já estiver coberto.
				local livre = true
				for i, o in { { 0, 0 }, { -0.5, -0.5 }, { 0.5, -0.5 }, { -0.5, 0.5 }, { 0.5, 0.5 } } do
					local p = (base * CFrame.new(o[1] * w, 0, o[2] * d)).Position
					local r = workspace:Raycast(Vector3.new(p.X, topo + 60, p.Z), Vector3.new(0, -61, 0), raio)
					local temChao = r ~= nil and r.Instance:IsA("BasePart")
					if not temChao or (i == 1 and not ehChao(r.Instance)) then
						livre = false
						break
					end
				end
				-- longe das outras manchas (os cantos podem encostar)
				local r0 = math.min(w, d) / 2
				local ix, iz = math.floor(cx / passo), math.floor(cz / passo)
				if livre then
					for i = ix - 2, ix + 2 do
						for k = iz - 2, iz + 2 do
							for _, m in feitas[celula(i, k)] or {} do
								if (m[1] - cx) ^ 2 + (m[2] - cz) ^ 2 < (m[3] + r0) ^ 2 then
									livre = false
								end
							end
						end
					end
				end
				if livre then
					local p = Instance.new("Part")
					p.Name = "Mancha"
					p.Anchored = true
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
					p.CastShadow = false
					p.TopSurface = Enum.SurfaceType.Smooth
					p.BottomSurface = Enum.SurfaceType.Smooth
					p.Material = tipo.material
					local c = tipo.cor
					local v = sorte:NextNumber(-tipo.variacao, tipo.variacao)
					p.Color = Color3.new(math.clamp(c.R + v, 0, 1), math.clamp(c.G + v, 0, 1), math.clamp(c.B + v * 0.6, 0, 1))
					-- cada mancha numa altura um pouco diferente (não "piscam" onde os cantos se cruzam)
					p.Size = Vector3.new(w, 0.04, d)
					p.CFrame = base * CFrame.new(0, tipo.altura + (n % 4) * 0.005 + 0.02, 0)
					p.Parent = pasta
					n += 1
					local chave = celula(ix, iz)
					feitas[chave] = feitas[chave] or {}
					table.insert(feitas[chave], { cx, cz, r0 })
				end
			end
			lote += 1
			if lote % 300 == 0 then
				task.wait()
			end
		end
	end
	pasta.Parent = cidade
	print(("[Gramado] %d manchas de grama."):format(n))
end

return Gramado
