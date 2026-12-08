--[[
	SAQUE: caixas e baús espalhados pelos lugares + cofres (números em Config.Caixas)
	- CAIXA / BAÚ: segure E para revirar. Dá itens roubados (venda no receptador) e tem chance pequena de
	  CHAVE DE COFRE (1%) ou ESMERILHADEIRA (0,1%). Depois some e reaparece em outro canto do prédio.
	- Cada lugar tem os SEUS achados (Config.Caixas.lugares[x].itens: barbearia = hidratante, maquininha...)
	  e um pouco de dinheiro sujo. A raridade é sorteada primeiro (Config.Caixas.raridades: comum 95%).
	- COFRE (boate, restaurante, posto): precisa de 1 chave (é gasta). Dá dinheiro SUJO direto na bolsa
	  (pode passar do limite) e dispara o alarme do servidor inteiro. Enche de novo depois de um tempo.
	- O cofre do BANCO fica no Assalto.lua (precisa de esmerilhadeira).
	Tudo é montado por código dentro do prédio (no "Piso"), sem precisar colocar nada à mão no mapa.
	- LUGARES ABERTOS (casas abandonadas, depósitos, oficinas, trailers: ServerStorage.LugaresAbertos) chegam pela
	  tag "LugarSaque" + atributo "TipoSaque" e usam Config.Caixas.tipos[tipo].
	- A CHAVE DE COFRE (Config.Caixas.chanceChave = 1%) vale para TODA caixa e baú, de qualquer lugar (revirar).
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Alertas = require(ServerScriptService.Servicos.Alertas)
local Ranking = require(ServerScriptService.Sistemas.Ranking)
local Eventos = require(ServerScriptService.Servicos.Eventos)

local Saque = {}
local S = Config.Caixas
local rng = Random.new()

local MADEIRA = Color3.fromRGB(150, 105, 60)
local MADEIRA_ESCURA = Color3.fromRGB(95, 62, 35)
local DOURADO = Color3.fromRGB(215, 170, 60)

local function peca(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function sortear(premios)
	local total = 0
	for _, p in premios do
		total += p.peso
	end
	local r = rng:NextNumber() * total
	for _, p in premios do
		r -= p.peso
		if r <= 0 then
			return p.id
		end
	end
	return premios[#premios].id
end

local function piso(predio: Model): BasePart?
	local melhor
	for _, d in predio:GetChildren() do
		if d:IsA("BasePart") and (d.Name == "Piso" or d.Name == "PisoPosto") then
			if not melhor or d.Size.X * d.Size.Z > melhor.Size.X * melhor.Size.Z then
				melhor = d
			end
		end
	end
	return melhor
end

local alturaChao = setmetatable({}, { __mode = "k" })
local alturaRaio = setmetatable({}, { __mode = "k" }) -- Config.Caixas.lugares[x].alturaRaio (padrão 8)

local function raioChao(predio: Model, chao: BasePart): RaycastParams
	local raio = RaycastParams.new()
	raio.FilterType = Enum.RaycastFilterType.Exclude
	raio.FilterDescendantsInstances = { predio:FindFirstChild("Saque") or chao, chao }
	return raio
end

-- y do chão visível naquele ponto (o prédio novo, em Visual, pode ter piso acima do "Piso" antigo)
local function chaoEm(predio: Model, chao: BasePart, pos: Vector3): number
	local topo = chao.Position.Y + chao.Size.Y / 2
	local alto = alturaRaio[predio] or 8
	local hit = workspace:Raycast(Vector3.new(pos.X, topo + alto, pos.Z), Vector3.new(0, -(alto + 4), 0), raioChao(predio, chao))
	return if hit then hit.Position.Y else topo
end

-- onde procurar: a caixa do prédio de verdade (Visual). O "Piso" antigo invisível nem sempre fica embaixo
-- dele (no posto ficava atrás da loja e o cofre ia parar na rua) — corrigido em 03/12/2026.
local function areaBusca(predio: Model, chao: BasePart): (CFrame, number, number)
	local v = predio:FindFirstChild("Visual")
	if v and v:IsA("Model") then
		local cf, s = v:GetBoundingBox()
		return CFrame.new(cf.Position.X, chao.Position.Y, cf.Position.Z) * cf.Rotation, s.X / 2 - 3, s.Z / 2 - 3
	end
	return chao.CFrame, chao.Size.X / 2 - 3, chao.Size.Z / 2 - 3
end

-- tem teto do próprio prédio em cima = está DENTRO dele (não na calçada nem na rua)
local function coberto(predio: Model, pos: Vector3): boolean
	local v = predio:FindFirstChild("Visual")
	if not v then
		return true
	end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { v }
	return workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, 40, 0), p) ~= nil
end

-- altura do chão do prédio: a que mais aparece em vários pontos (mesas e balcões aparecem menos)
local function alturaDoChao(predio: Model, chao: BasePart): number
	if alturaChao[predio] then
		return alturaChao[predio]
	end
	local area, mx, mz = areaBusca(predio, chao)
	local contagem, melhor, vezes = {}, chao.Position.Y + chao.Size.Y / 2, 0
	for _ = 1, 40 do
		local p = (area * CFrame.new(rng:NextNumber(-mx, mx), 0, rng:NextNumber(-mz, mz))).Position
		local yp = chaoEm(predio, chao, p)
		if not coberto(predio, Vector3.new(p.X, yp, p.Z)) then
			continue
		end
		local y = math.round(yp * 4) / 4
		contagem[y] = (contagem[y] or 0) + 1
		if contagem[y] > vezes then
			melhor, vezes = y, contagem[y]
		end
	end
	alturaChao[predio] = melhor
	return melhor
end

-- procura um canto livre no chão do prédio (não encosta em balcão, mesa, parede...)
local function lugarLivre(predio: Model, chao: BasePart, tamanho: Vector3): CFrame?
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { chao }
	local area, mx, mz = areaBusca(predio, chao)
	local chaoY = alturaDoChao(predio, chao)
	for _ = 1, 120 do
		local x, z = rng:NextNumber(-mx, mx), rng:NextNumber(-mz, mz)
		local base = area * CFrame.new(x, 0, z)
		local y = chaoEm(predio, chao, base.Position)
		if math.abs(y - chaoY) > 0.5 then
			continue -- caiu em cima de mesa, balcão, móvel ou fora do piso
		end
		if not coberto(predio, Vector3.new(base.Position.X, y, base.Position.Z)) then
			continue -- fora do prédio
		end
		local cf = CFrame.new(base.Position.X, y + tamanho.Y / 2 + 0.05, base.Position.Z)
			* CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90 + rng:NextNumber(-12, 12)), 0)
		-- confere espaço livre um pouco acima do chão (para não contar o próprio piso)
		local folga = tamanho + Vector3.new(2, -0.3, 2)
		local bate = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 0.2, 0), folga, params)
		local livre = true
		for _, b in bate do
			if b.CanCollide and b.Transparency < 1 then
				livre = false
				break
			end
		end
		if livre then
			return cf
		end
	end
	return nil
end

local function criarPrompt(parte: BasePart, acao: string, objeto: string, segurar: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = acao
	prompt.ObjectText = objeto
	prompt.HoldDuration = segurar
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = parte
	return prompt
end

-- CAIXA (papelão/madeira) e BAÚ (madeira escura com detalhes dourados) ------------------------------
local function montarCaixa(ehBau: boolean): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = if ehBau then "BauSaque" else "CaixaSaque"
	local tam = if ehBau then Vector3.new(3, 1.8, 1.9) else Vector3.new(2.2, 1.7, 2.2)
	local corpo = peca({
		Name = "Corpo", Size = tam, Color = if ehBau then MADEIRA_ESCURA else MADEIRA,
		Material = Enum.Material.WoodPlanks, Parent = m,
	})
	m.PrimaryPart = corpo
	if ehBau then
		-- tampa e faixas douradas
		peca({ Name = "Tampa", Size = Vector3.new(3.05, 0.35, 1.95), Color = MADEIRA, Material = Enum.Material.WoodPlanks,
			CFrame = corpo.CFrame * CFrame.new(0, tam.Y / 2 + 0.17, 0), CanCollide = false, Parent = m })
		for _, x in { -1.1, 1.1 } do
			peca({ Name = "Faixa", Size = Vector3.new(0.25, tam.Y + 0.45, 2), Color = DOURADO, Material = Enum.Material.Metal,
				CFrame = corpo.CFrame * CFrame.new(x, 0.17, 0), CanCollide = false, Parent = m })
		end
		peca({ Name = "Fecho", Size = Vector3.new(0.45, 0.5, 0.15), Color = DOURADO, Material = Enum.Material.Metal,
			CFrame = corpo.CFrame * CFrame.new(0, tam.Y / 2 - 0.2, -tam.Z / 2 - 0.05), CanCollide = false, Parent = m })
	else
		-- ripas mais escuras
		for _, y in { -0.55, 0.55 } do
			peca({ Name = "Ripa", Size = Vector3.new(tam.X + 0.06, 0.2, tam.Z + 0.06), Color = MADEIRA_ESCURA,
				Material = Enum.Material.WoodPlanks, CFrame = corpo.CFrame * CFrame.new(0, y, 0), CanCollide = false, Parent = m })
		end
	end
	return m, corpo
end

-- achados do lugar separados por raridade: { comum = { {id, qtd} ou "dinheiro" }, ... }
local ORDEM_RARIDADE = { "lendario", "epico", "raro", "comum" }
local function poolsDoLugar(lugar)
	local pools = { comum = {}, raro = {}, epico = {}, lendario = {} }
	for _, e in lugar.itens or {} do
		local id = if typeof(e) == "table" then e.id else e
		local info = Config.Itens[id]
		if not info then
			warn("[Saque] item desconhecido nas caixas: " .. tostring(id))
			continue
		end
		local raridade = (typeof(e) == "table" and e.raridade) or info.raridade or "comum"
		table.insert(pools[raridade] or pools.comum, { id = id, qtd = (typeof(e) == "table" and e.qtd) or 1 })
	end
	if lugar.dinheiro then
		table.insert(pools.comum, "dinheiro")
	end
	return pools
end

-- sorteia a raridade (comum 95%...) e depois um achado dela; sem achado nessa raridade, cai para a de baixo
local function sortearDoLugar(lugar, pools)
	local R = S.raridades
	local total = 0
	for _, nome in ORDEM_RARIDADE do
		total += R[nome] or 0
	end
	local r = rng:NextNumber() * total
	local escolhida = "comum"
	for _, nome in ORDEM_RARIDADE do
		r -= R[nome] or 0
		if r <= 0 then
			escolhida = nome
			break
		end
	end
	local inicio = table.find(ORDEM_RARIDADE, escolhida) :: number
	for i = inicio, #ORDEM_RARIDADE do
		local pool = pools[ORDEM_RARIDADE[i]]
		if #pool > 0 then
			return pool[rng:NextInteger(1, #pool)]
		end
	end
	return nil
end

local function revirar(player: Player, ehBau: boolean, lugar, posicao: Vector3?): boolean
	if Estado.time(player) ~= "Ladroes" then
		return false
	end
	local regra = if ehBau then S.bau else S.caixa
	local achados = {}
	local pools = if lugar and lugar.itens then poolsDoLugar(lugar) else nil
	for _ = 1, regra.sorteios do
		local achado = if pools then sortearDoLugar(lugar, pools) else { id = sortear(regra.premios), qtd = 1 }
		if achado == "dinheiro" then
			local valor = Config.ganhoVip(player, rng:NextInteger(lugar.dinheiro[1], lugar.dinheiro[2])) -- VIP +50%
			Estado.setBolsa(player, Estado.getBolsa(player) + valor) -- dinheiro SUJO
			table.insert(achados, ("💵 $%d sujo"):format(valor))
		elseif achado then
			Inventario.adicionar(player, achado.id, achado.qtd)
			local info = Config.Itens[achado.id]
			local raro = if info.raridade and info.raridade ~= "comum" and Config.Raridades[info.raridade]
				then " [" .. Config.Raridades[info.raridade].nome .. "]" else ""
			local qtd = if achado.qtd > 1 then achado.qtd .. "x " else ""
			table.insert(achados, ("%s %s%s%s"):format(info.emoji, qtd, info.nome, raro) .. (if info.valor then (" ($%d)"):format(info.valor) else ""))
		end
	end
	Remotes.notificar(player, (if ehBau then "🧰 Baú: " else "📦 Caixa: ") .. table.concat(achados, ", "), Remotes.Cores.Verde)
	Eventos.disparar(player, "caixa", 1)
	if rng:NextNumber() < S.chanceChave then
		Inventario.adicionar(player, "Chave", 1)
		Remotes.notificar(player, "🔑 VOCÊ ACHOU UMA CHAVE DE COFRE! Use num cofre (boate, restaurante ou posto).", Remotes.Cores.Amarelo)
	end
	if rng:NextNumber() < S.chanceEsmerilhadeira then
		Inventario.adicionar(player, "Esmerilhadeira", 1)
		Remotes.notificar(player, "⚙ VOCÊ ACHOU UMA ESMERILHADEIRA! Com ela dá para abrir o cofre do BANCO.", Remotes.Cores.Amarelo)
	end
	Personagem.ganhar(player, S.xpCaixa)
	Ranking.crime(player, posicao, "caixa") -- crime no bairro: influência da facção (Territorios)
	task.spawn(Dados.salvar, player)
	return true
end

-- uma caixa/baú: aparece, é revirada, some e volta em outro lugar do mesmo prédio
local function ciclo(predio: Model, chao: BasePart, ehBau: boolean, lugar)
	local regra = if ehBau then S.bau else S.caixa
	local pasta = predio:FindFirstChild("Saque") or Instance.new("Folder")
	pasta.Name = "Saque"
	pasta.Parent = predio
	task.spawn(function()
		local avisou = false
		while predio.Parent do
			local m, corpo = montarCaixa(ehBau)
			local cf = lugarLivre(predio, chao, corpo.Size + Vector3.new(0, 0.4, 0))
			if not cf then
				m:Destroy()
				-- lugar pequeno (barraco): a outra caixa pode estar no meio; tenta de novo depois (ela muda de lugar)
				if not avisou then
					avisou = true
					print(("[Saque] Sem espaço livre para %s em %s (tento de novo a cada 30 s)"):format(m.Name, predio.Name))
				end
				task.wait(30)
				continue
			end
			m:PivotTo(cf)
			m.Parent = pasta
			-- o cartão do E já mostra a chance da chave (vale para toda caixa e baú)
			local nome = (if ehBau then "Baú" else "Caixa") .. (" · 🔑 %d%%"):format(math.round(S.chanceChave * 100))
			local prompt = criarPrompt(corpo, if ehBau then "Arrombar baú" else "Revirar caixa", nome, regra.tempo)
			local aberta = false
			prompt.Triggered:Connect(function(player)
				if aberta then
					return
				end
				if revirar(player, ehBau, lugar, corpo.Position) then
					aberta = true
				end
			end)
			repeat
				task.wait(0.5)
			until aberta or not predio.Parent
			m:Destroy()
			task.wait(regra.reposicao)
		end
	end)
end

-- COFRE: caixa de aço encostada na parede do fundo -------------------------------------------------
local function montarCofre(predio: Model, chao: BasePart)
	local fundo = predio:FindFirstChild("ParedeFundo")
	local tam = Vector3.new(3, 4, 2.6)
	local topo = alturaDoChao(predio, chao)
	local cf
	if fundo and fundo:IsA("BasePart") then
		-- encosta na parede do fundo, do lado de dentro, um pouco para o canto
		local dentro = (chao.Position - fundo.Position) * Vector3.new(1, 0, 1)
		local normal = if math.abs(dentro.X) > math.abs(dentro.Z) then Vector3.new(math.sign(dentro.X), 0, 0) else Vector3.new(0, 0, math.sign(dentro.Z))
		local espessura = if normal.X ~= 0 then fundo.Size.X else fundo.Size.Z
		local lado = normal:Cross(Vector3.yAxis)
		local largura = if lado.X ~= 0 then fundo.Size.X else fundo.Size.Z
		local pos = fundo.Position * Vector3.new(1, 0, 1) + normal * (espessura / 2 + tam.Z / 2 + 0.1)
			+ lado * (largura / 2 - 5) + Vector3.new(0, topo + tam.Y / 2, 0)
		cf = CFrame.lookAt(pos, pos + normal)
		-- se a parede antiga ficou dentro de outra coisa do prédio novo, procura um canto livre
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { chao, fundo }
		local livre = coberto(predio, cf.Position - Vector3.new(0, tam.Y / 2, 0))
		for _, b in workspace:GetPartBoundsInBox(cf * CFrame.new(0, 0.2, 0), tam - Vector3.new(0.2, 0.3, 0.2), params) do
			if b.CanCollide and b.Transparency < 1 then
				livre = false
				break
			end
		end
		if not livre then
			cf = lugarLivre(predio, chao, tam)
		end
	else
		cf = lugarLivre(predio, chao, tam)
	end
	if not cf then
		warn(("[Saque] Sem espaço livre para o cofre em %s"):format(predio.Name))
		return
	end
	local m = Instance.new("Model")
	m.Name = "CofreSaque"
	local corpo = peca({ Name = "Corpo", Size = tam, CFrame = cf, Color = Color3.fromRGB(55, 60, 68), Material = Enum.Material.DiamondPlate, Parent = m })
	local porta = peca({ Name = "Porta", Size = Vector3.new(2.4, 3.3, 0.2), CFrame = cf * CFrame.new(0, 0, -tam.Z / 2 - 0.1),
		Color = Color3.fromRGB(80, 86, 96), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local roda = peca({ Name = "Segredo", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.1, 1.1),
		CFrame = porta.CFrame * CFrame.new(0, 0.2, -0.15) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local luz = peca({ Name = "Luz", Size = Vector3.new(0.3, 0.3, 0.1), CFrame = porta.CFrame * CFrame.new(0.85, 1.35, -0.12),
		Color = Color3.fromRGB(60, 220, 90), Material = Enum.Material.Neon, CanCollide = false, Parent = m })
	m.PrimaryPart = corpo
	m.Parent = predio

	local cheio = true
	local prompt = criarPrompt(corpo, "Abrir cofre (🔑 chave)", "Cofre", S.cofre.tempo)
	local function atualizar()
		prompt.Enabled = cheio
		luz.Color = if cheio then Color3.fromRGB(60, 220, 90) else Color3.fromRGB(220, 50, 50)
		roda.Color = if cheio then Color3.fromRGB(200, 200, 205) else Color3.fromRGB(120, 120, 125)
	end
	atualizar()

	prompt.PromptButtonHoldBegan:Connect(function(player)
		if Inventario.qtd(player, "Chave") <= 0 then
			Remotes.notificar(player, "🔑 Você precisa de uma CHAVE DE COFRE. Ache revirando caixas e baús (1% de chance).", Remotes.Cores.Vermelho)
		end
	end)
	prompt.Triggered:Connect(function(player)
		if not cheio or Estado.time(player) ~= "Ladroes" then
			return
		end
		if Inventario.tirar(player, "Chave", 1) < 1 then
			return
		end
		cheio = false
		atualizar()
		local valor = Config.ganhoVip(player, rng:NextInteger(S.cofre.valor[1], S.cofre.valor[2])) -- VIP +50%
		Estado.setBolsa(player, Estado.getBolsa(player) + valor) -- pode passar do limite da bolsa: é uma bolada
		Estado.encerrarProtecao(player)
		Estado.marcarProcurado(player)
		Ranking.ganho(player, valor)
		Ranking.crime(player, corpo.Position, "cofre")
		Personagem.ganhar(player, S.xpCofre)
		Alertas.disparar("Cofre" .. predio.Name, "COFRE ARROMBADO", ("Alguém abriu o cofre do %s!"):format(predio.Name), corpo.Position, 10)
		Remotes.notificar(player, ("💰 Cofre aberto! +$%d SUJO na bolsa. Corra para o esconderijo e lave!"):format(valor), Remotes.Cores.Verde)
		task.spawn(Dados.salvar, player)
		task.delay(S.cofre.reposicao, function()
			cheio = true
			atualizar()
		end)
	end)
end

-- lugar aberto (casa abandonada, depósito...): caixas e baús do tipo dele (Config.Caixas.tipos)
local ligados = setmetatable({}, { __mode = "k" })
local function ligarLugarAberto(predio: Instance)
	if ligados[predio] or not predio:IsA("Model") then
		return
	end
	local regra = S.tipos[predio:GetAttribute("TipoSaque") or ""]
	local chao = piso(predio)
	if not regra or not chao then
		warn(("[Saque] Lugar aberto %s sem tipo/Piso: sem caixas lá"):format(predio:GetFullName()))
		return
	end
	ligados[predio] = true
	alturaRaio[predio] = regra.alturaRaio -- (barraco: teto baixo)
	for _ = 1, regra.caixas or 0 do
		ciclo(predio, chao, false, regra)
	end
	for _ = 1, regra.baus or 0 do
		ciclo(predio, chao, true, regra)
	end
end

function Saque.iniciar()
	CollectionService:GetInstanceAddedSignal("LugarSaque"):Connect(ligarLugarAberto)
	for _, predio in CollectionService:GetTagged("LugarSaque") do
		ligarLugarAberto(predio)
	end
	for nome, regra in S.lugares do
		local predio = workspace:FindFirstChild(nome)
		local chao = predio and piso(predio)
		if not chao then
			warn(("[Saque] Prédio %s sem Piso: sem caixas lá"):format(nome))
			continue
		end
		alturaRaio[predio] = regra.alturaRaio
		for _ = 1, regra.caixas or 0 do
			ciclo(predio, chao, false, regra)
		end
		for _ = 1, regra.baus or 0 do
			ciclo(predio, chao, true, regra)
		end
		if regra.cofre then
			montarCofre(predio, chao)
		end
	end
end

return Saque
