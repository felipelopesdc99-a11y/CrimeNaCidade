--[[
	Aumenta os prédios dos lugares do jogo direto no Studio (rodar no execute_luau, modo Edição).
	Usado em 03/12/2026 (pedido do Felipe: "ainda está com pouco espaço nos lugares que dá pra entrar").
	A profundidade de quase todos já ocupa o quarteirão inteiro (rua na frente e rua atrás): eles crescem
	para os LADOS (k da largura) e para CIMA (pé-direito), e só um pouco para trás quando cabe.

	Para cada lugar: O = ponto que fica parado (a frente do prédio, no chão) e K = fator por eixo do MUNDO.
	  · Visual + casca antiga invisível (Piso, Teto, Parede*, Fachada, PlacaAntiga_*...): posição E tamanho
	    escalam (tamanho por eixo da peça: |eixo ⊙ K|; SpecialMesh.Scale e Attachments acompanham).
	  · Peças do jogo (balcões, vitrines, cofre, mesas, bombas, carros, máquinas, spawns): só a POSIÇÃO muda
	    (tamanho igual) e depois voltam a ficar apoiadas no piso com a mesma folga de antes.
]]
--[[ Rodadas feitas (O = nil usa o meio do Visual no chão):
	03/12/2026 (aumentar): LojaDeArmas (38,0,-33.1) K 1.4/1.25/1 · Banco (-79.6,0,-38.4) 1.4/1.2/1 · Joalheria
	  (-147,0,-152.6) 1.5 · Restaurante (-144,0,38) 1.35/1.3/1.06 · Posto (35,0,38) 1.25/1.2/1.06 · Lavanderia
	  (-196.3,0,154) 1.5/1.25/1.07 · LavaJato (234,0,-61.1) 1.6 · Esconderijo (255,0,250) 1.5
	04/12/2026 (DIMINUIR, pedido "a loja de arma ficou muito grande e estou parecendo uma criança"): o teto estava
	  a ~27 studs (loja de armas/banco) e ~30 (joalheria) para um boneco de ~5,5. Meta: teto de 15–17 studs.
]]
local LUGARES = {
	{ nome = "LojaDeArmas", K = Vector3.new(0.8, 0.58, 1.0) },
	{ nome = "Banco", K = Vector3.new(0.8, 0.65, 1.0) },
	{ nome = "Joalheria", K = Vector3.new(0.75, 0.58, 1.0) },
	{ nome = "Restaurante", K = Vector3.new(0.85, 0.7, 1.0) },
	{ nome = "Posto", K = Vector3.new(0.9, 0.72, 1.0) },
	{ nome = "Lavanderia", K = Vector3.new(0.85, 0.72, 1.0) },
}

local CASCA = { Piso = true, Teto = true, ParedeFundo = true, ParedeEsq = true, ParedeDir = true, Fachada = true,
	PisoPosto = true, Cobertura = true, Pilar = true, Muro = true, PisoPrisao = true }

local function ehCasca(obj: Instance): boolean
	return CASCA[obj.Name] == true or obj.Name:sub(1, 12) == "PlacaAntiga_"
end

local function fatorEixo(eixo: Vector3, K: Vector3): number
	return Vector3.new(eixo.X * K.X, eixo.Y * K.Y, eixo.Z * K.Z).Magnitude
end

local function escalarParte(p: BasePart, O: Vector3, K: Vector3)
	local cf = p.CFrame
	local fx, fy, fz = fatorEixo(cf.RightVector, K), fatorEixo(cf.UpVector, K), fatorEixo(-cf.LookVector, K)
	local rel = cf.Position - O
	local nova = O + Vector3.new(rel.X * K.X, rel.Y * K.Y, rel.Z * K.Z)
	p.Size = Vector3.new(p.Size.X * fx, p.Size.Y * fy, p.Size.Z * fz)
	p.CFrame = cf.Rotation + nova
	for _, d in p:GetChildren() do
		if d:IsA("SpecialMesh") then
			d.Scale = Vector3.new(d.Scale.X * fx, d.Scale.Y * fy, d.Scale.Z * fz)
			d.Offset = Vector3.new(d.Offset.X * fx, d.Offset.Y * fy, d.Offset.Z * fz)
		elseif d:IsA("Attachment") then
			d.Position = Vector3.new(d.Position.X * fx, d.Position.Y * fy, d.Position.Z * fz)
		end
	end
end

local function escalarTudo(raiz: Instance, O: Vector3, K: Vector3)
	local n = 0
	local lista = raiz:IsA("BasePart") and { raiz } or {}
	for _, d in raiz:GetDescendants() do
		table.insert(lista, d)
	end
	for _, d in lista do
		if d:IsA("BasePart") then
			escalarParte(d, O, K)
			n += 1
			if n % 400 == 0 then
				task.wait()
			end
		elseif d:IsA("Model") then
			local pv = d.WorldPivot
			local rel = pv.Position - O
			d.WorldPivot = pv.Rotation + O + Vector3.new(rel.X * K.X, rel.Y * K.Y, rel.Z * K.Z)
		end
	end
	return n
end

local function caixa(obj: Instance): (Vector3, Vector3)
	if obj:IsA("BasePart") then
		local mn, mx = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local w = obj.CFrame * Vector3.new(sx * obj.Size.X / 2, sy * obj.Size.Y / 2, sz * obj.Size.Z / 2)
					mn, mx = mn:Min(w), mx:Max(w)
				end
			end
		end
		return mn, mx
	end
	local cf, s = (obj :: Model):GetBoundingBox()
	return cf.Position - s / 2, cf.Position + s / 2 -- (aproximado para modelos girados)
end

local function pisoEmbaixo(x: number, yTopo: number, z: number, ignorar: { Instance }): number?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignorar
	rp.RespectCanCollide = true
	local r = workspace:Raycast(Vector3.new(x, yTopo, z), Vector3.new(0, -40, 0), rp)
	return r and r.Position.Y
end

local function escalarLugar(info)
	local m = workspace:FindFirstChild(info.nome)
	if not m then
		return info.nome .. ": não achei"
	end
	local O, K = info.O, info.K
	if not O then
		local cfV = (m:FindFirstChild("Visual") :: Model):GetBoundingBox()
		O = Vector3.new(cfV.X, 0, cfV.Z)
	end
	local pecasJogo, cascas = {}, {}
	for _, c in m:GetChildren() do
		if c.Name == "Visual" or ehCasca(c) then
			table.insert(cascas, c)
		elseif c:IsA("BasePart") or c:IsA("Model") then
			table.insert(pecasJogo, c)
		end
	end
	local ignorar = table.clone(pecasJogo)
	for _, c in cascas do
		if c:IsA("BasePart") then
			table.insert(ignorar, c) -- casca antiga é invisível e sem colisão
		end
	end
	-- 1) folga de cada peça do jogo até o piso (antes)
	local folgas = {}
	for _, p in pecasJogo do
		local mn, mx = caixa(p)
		local c = (mn + mx) / 2
		local chao = pisoEmbaixo(c.X, c.Y, c.Z, ignorar) -- (do meio da peça: antes e depois do mesmo jeito)
		folgas[p] = if chao then mn.Y - chao else nil
	end
	-- 2) prédio + casca
	local n = 0
	for _, c in cascas do
		n += escalarTudo(c, O, K)
	end
	-- 3) peças do jogo: só posição, depois apoia no piso
	for _, p in pecasJogo do
		local mn, mx = caixa(p)
		local c = (mn + mx) / 2
		local rel = c - O
		local novo = O + Vector3.new(rel.X * K.X, rel.Y * K.Y, rel.Z * K.Z)
		local delta = novo - c
		if p:IsA("Model") then
			p:PivotTo(p:GetPivot() + delta)
		else
			p.CFrame = p.CFrame + delta
		end
		if folgas[p] ~= nil then
			local mn2, mx2 = caixa(p)
			local c2 = (mn2 + mx2) / 2
			local chao = pisoEmbaixo(c2.X, c2.Y, c2.Z, ignorar)
			if chao then
				local dy = (chao + folgas[p]) - mn2.Y
				if p:IsA("Model") then
					p:PivotTo(p:GetPivot() + Vector3.new(0, dy, 0))
				else
					p.CFrame = p.CFrame + Vector3.new(0, dy, 0)
				end
			end
		end
	end
	-- pivô do lugar (o GPS/ícones usam GetPivot)
	local pv = m.WorldPivot
	local rel = pv.Position - O
	m.WorldPivot = pv.Rotation + O + Vector3.new(rel.X * K.X, rel.Y * K.Y, rel.Z * K.Z)
	return string.format("%s: %d peças escaladas, %d peças do jogo reposicionadas", info.nome, n, #pecasJogo)
end

local saida = {}
for _, info in LUGARES do
	table.insert(saida, escalarLugar(info))
	task.wait()
end
return table.concat(saida, "\n")
