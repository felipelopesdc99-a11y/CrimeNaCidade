--!strict
-- ÁRVORES REALISTAS (pedido do Felipe, 03/12/2026: "melhore os modelos das árvores, algo mais puxado pra realidade").
-- Os moldes ficam em ServerStorage > ArvoresReais (modelos grátis da Creator Store, limpos: sem scripts; só o
-- "Tronco" invisível tem colisão, as folhas não travam o boneco nem as balas). Cada molde tem o pivô na base e o
-- atributo "Uso": "rua" (calçadas), "parque" (parque e terrenos), "praia" (palmeiras do lago) ou "arbusto".
-- O MontarCidade chama Arvores.colocar no lugar das árvores da Kenney ("tree-small" = rua, "tree-large" = parque).

local ServerStorage = game:GetService("ServerStorage")

local Arvores = {}

local porUso: { [string]: { Model } }? = nil

local function carregar(): { [string]: { Model } }?
	if porUso then
		return porUso
	end
	local pasta = ServerStorage:FindFirstChild("ArvoresReais")
	if not pasta then
		return nil
	end
	local t: { [string]: { Model } } = {}
	for _, m in pasta:GetChildren() do
		if m:IsA("Model") then
			local uso = tostring(m:GetAttribute("Uso") or "parque")
			t[uso] = t[uso] or {}
			table.insert(t[uso], m)
		end
	end
	porUso = t
	return t
end

-- número "aleatório" fixo pela posição (a mesma árvore sai sempre no mesmo lugar)
local function sorte(x: number, z: number, k: number): number
	local v = math.sin(x * 12.9898 + z * 78.233 + k * 37.719) * 43758.5453
	return v - math.floor(v)
end

-- usos: lista de usos aceitos, em ordem de preferência. Devolve o modelo colocado (ou nil se não há moldes).
function Arvores.colocarUso(usos: { string }, x: number, z: number, pai: Instance, y: number?): Model?
	local t = carregar()
	if not t then
		return nil
	end
	local lista: { Model } = {}
	for _, u in usos do
		for _, m in t[u] or {} do
			table.insert(lista, m)
		end
	end
	if #lista == 0 then
		return nil
	end
	local molde = lista[math.floor(sorte(x, z, 1) * #lista) + 1]
	local m = molde:Clone()
	local escala = 0.85 + sorte(x, z, 2) * 0.3
	m:ScaleTo(m:GetScale() * escala) -- (o molde já vem com a escala certa; aqui só varia um pouco)
	m:PivotTo(CFrame.new(x, y or 0, z) * CFrame.Angles(0, sorte(x, z, 3) * math.pi * 2, 0))
	m.Parent = pai
	return m
end

-- troca uma árvore da Kenney pela realista do mesmo tipo
function Arvores.colocar(nomeKenney: string, x: number, z: number, pai: Instance): Model?
	if nomeKenney == "tree-small" then
		return Arvores.colocarUso({ "rua" }, x, z, pai)
	end
	return Arvores.colocarUso({ "parque", "rua" }, x, z, pai)
end

return Arvores
