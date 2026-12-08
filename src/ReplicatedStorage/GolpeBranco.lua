--[[
	GOLPE DAS ARMAS BRANCAS (Config.GolpesBrancos; pedido do Felipe 04/12/2026: "animação de golpe parecida com a
	da vida real"). Em vez de girar cada junta, o golpe é desenhado pelo CAMINHO DA ARMA: em cada quadro se diz
	onde fica o cabo e para onde a arma aponta (no espaço do tronco, a partir do ombro direito) e o braço vai até
	lá por IK de dois ossos (PoseArma.posicionarBraco). Armas de duas mãos põem a mão esquerda no cabo também.
	- Segurando a arma parado: pose de descanso do estilo (faca baixa na frente, taco no ombro, marreta atravessada...).
	- Golpe: atributo "SocoEm" (hora do servidor) + "GolpeVar" (qual variante) no personagem, os mesmos do soco.
	Roda em todos os clientes (para ver os outros) e no servidor (Poses.aplicar), como o resto das poses.
	Teste: atributo "GolpeCongelar" (0 a 1) no personagem trava o golpe naquele momento (para tirar print).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PoseArma = require(ReplicatedStorage:WaitForChild("PoseArma"))

local GolpeBranco = {}
local G = Config.GolpesBrancos
local rad = math.rad

local ativos = setmetatable({}, { __mode = "k" }) -- personagem -> true (para soltar as juntas ao guardar a arma)
local alcances = setmetatable({}, { __mode = "k" }) -- personagem -> tamanho do braço (ombro até o cabo)

-- estilo e variante de uma arma (info = Config.Armas[x])
function GolpeBranco.estilo(info)
	return info and info.golpe and G.estilos[info.golpe] or nil
end

function GolpeBranco.variante(info, n: number?)
	local e = GolpeBranco.estilo(info)
	if not e then
		return nil, 1
	end
	local i = ((math.floor(n or 1) - 1) % #e.variantes) + 1
	return e.variantes[i], i
end

-- duração do golpe e momento do impacto (segundos depois do clique)
function GolpeBranco.tempos(info, n: number?): (number, number)
	local d = math.clamp((info and info.cadencia or 0.6) * G.fracaoCadencia, G.duracaoMin, G.duracaoMax)
	local v = GolpeBranco.variante(info, n)
	local tImpacto = if v and v.quadros[v.impacto] then v.quadros[v.impacto].t else 0.5
	return d, d * tImpacto
end

local function v3(t): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- rotação da arma: eixo Y do cabo = ponta; -Z do cabo = para onde os nós dos dedos apontam
local function rotacao(ponta: Vector3, braco: Vector3): CFrame
	local y = ponta.Unit
	local z = -(braco - y * braco:Dot(y))
	if z.Magnitude < 1e-3 then
		z = -(Vector3.new(0, -1, 0) - y * -y.Y)
		if z.Magnitude < 1e-3 then
			z = Vector3.zAxis
		end
	end
	z = z.Unit
	local x = y:Cross(z)
	return CFrame.fromMatrix(Vector3.zero, x, y, z)
end

-- quadro (tabela do Config) -> CFrame do cabo no espaço "ombro direito" (posição em braços) + extras
local function quadro(q)
	local mao = v3(q.mao)
	local braco = if q.braco then v3(q.braco) else (if mao.Magnitude > 0.05 then mao else Vector3.new(0, -1, -0.3))
	return {
		cf = CFrame.new(mao) * rotacao(v3(q.ponta), braco),
		esq = q.esq,
		tronco = q.tronco or 0,
		inclinar = q.inclinar or 0,
		polo = if q.polo then v3(q.polo) else Vector3.new(1, -1, 0.3),
	}
end

local cache = setmetatable({}, { __mode = "k" }) -- tabela do Config -> quadro pronto
local function pronto(q)
	local c = cache[q]
	if not c then
		c = quadro(q)
		cache[q] = c
	end
	return c
end

local function misturar(a, b, k: number)
	return {
		cf = a.cf:Lerp(b.cf, k),
		esq = if a.esq and b.esq then a.esq + (b.esq - a.esq) * k else (b.esq or a.esq),
		tronco = a.tronco + (b.tronco - a.tronco) * k,
		inclinar = a.inclinar + (b.inclinar - a.inclinar) * k,
		polo = a.polo:Lerp(b.polo, k),
	}
end

local function suave(x: number): number
	return x * x * (3 - 2 * x)
end

-- 1ª PESSOA (08/12/2026, Felipe: "armas brancas precisam de mais visibilidade, subir um pouco algumas que não estão
-- visíveis"): só para o PRÓPRIO jogador com a câmera na cabeça, o descanso sobe e vem para a frente
-- (Config.GolpesBrancos.repouso1p, ou `repouso1p` na arma). Os outros jogadores e o servidor continuam com o normal.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local deslocados = setmetatable({}, { __mode = "k" })
local function emPrimeiraPessoa(personagem: Model): boolean
	if not RunService:IsClient() or Players.LocalPlayer.Character ~= personagem then
		return false
	end
	local cabeca = personagem:FindFirstChild("Head")
	local cam = workspace.CurrentCamera
	return cabeca ~= nil and cam ~= nil and (cam.CFrame.Position - cabeca.Position).Magnitude < 1.5
end
local function repousoDe(personagem: Model, info, estilo)
	local base = info.repouso or estilo.repouso
	if not emPrimeiraPessoa(personagem) then
		return base
	end
	local d = info.repouso1p or G.repouso1p
	if not d then
		return base
	end
	local porBase = deslocados[base]
	if not porBase then
		porBase = setmetatable({}, { __mode = "k" })
		deslocados[base] = porBase
	end
	local c = porBase[d]
	if not c then
		c = table.clone(base)
		local m = base.mao or { 0, 0, 0 }
		c.mao = { m[1] + (d.mao[1] or 0), m[2] + (d.mao[2] or 0), m[3] + (d.mao[3] or 0) }
		if d.ponta then
			c.ponta = d.ponta
		end
		porBase[d] = c
	end
	return c
end

-- pose do golpe no momento t (0..1): descanso -> quadros -> descanso; acelera chegando no impacto
local function poseNoTempo(estilo, variante, t: number, repouso: any?)
	local rep = pronto(repouso or estilo.repouso) -- a arma pode ter o próprio descanso (Config.Armas[x].repouso)
	local lista = variante.quadros
	local antT, antQ = 0, rep
	for i, q in lista do
		if t < q.t then
			local k = (t - antT) / math.max(q.t - antT, 1e-3)
			k = if i == variante.impacto then k ^ 1.7 elseif i == variante.impacto + 1 then 1 - (1 - k) ^ 2 else suave(k)
			return misturar(antQ, pronto(q), k)
		end
		antT, antQ = q.t, pronto(q)
	end
	local k = suave(math.clamp((t - antT) / math.max(1 - antT, 1e-3), 0, 1))
	return misturar(antQ, rep, k)
end

-- tamanho de um braço (ombro -> cotovelo -> pulso -> pegada da mão), medido nas juntas do boneco
local function alcance(personagem: Model, j, lado: string): number
	local guardado = alcances[personagem]
	if guardado and guardado[lado] then
		return guardado[lado]
	end
	local s, e, w = if lado == "Right" then j.rs else j.ls, if lado == "Right" then j.re else j.le, if lado == "Right" then j.rw else j.lw
	local mao = personagem:FindFirstChild(lado .. "Hand")
	local pega = mao and mao:FindFirstChild(lado .. "GripAttachment")
	local braco = (e.C0.Position - s.C1.Position).Magnitude
	local ante = (w.C0.Position - e.C1.Position).Magnitude
	local m = if pega then (pega.Position - w.C1.Position).Magnitude else 0.3
	guardado = guardado or {}
	guardado[lado] = braco + ante + m
	alcances[personagem] = guardado
	return guardado[lado]
end

-- FIO DA LÂMINA: para onde o fio aponta, no espaço do Handle (perpendicular ao cabo e à espessura da lâmina).
-- false = arma sem lâmina reconhecível. `certo` = dá para saber qual lado é o fio (cabeça do machado fora do eixo).
local fios = setmetatable({}, { __mode = "k" }) -- tool -> { e, certo } | false
local function fioDaArma(tool: Tool, handle: BasePart)
	local f = fios[tool]
	if f ~= nil then
		return f or nil
	end
	local mod = tool:FindFirstChild("Modelo")
	local maior: BasePart? = nil
	if mod then
		local lista = if mod:IsA("BasePart") then { mod } else mod:GetDescendants()
		for _, x in lista do
			if x:IsA("BasePart") and (maior == nil or x.Size.Magnitude > (maior :: BasePart).Size.Magnitude) then
				maior = x
			end
		end
	end
	if not maior then
		fios[tool] = false
		return nil
	end
	local m = maior :: BasePart
	local sz, cf = m.Size, m.CFrame
	local finoW = if sz.X <= sz.Y and sz.X <= sz.Z then cf.RightVector elseif sz.Y <= sz.Z then cf.UpVector else cf.LookVector
	local fino = handle.CFrame:VectorToObjectSpace(finoW)
	local e = Vector3.yAxis:Cross(fino)
	if e.Magnitude < 0.3 then -- a parte fina é o próprio cabo (lança, cano): sem fio
		fios[tool] = false
		return nil
	end
	e = e.Unit
	local c = handle.CFrame:PointToObjectSpace(m.Position)
	local lado = Vector3.new(c.X, 0, c.Z):Dot(e)
	if lado < 0 then
		e = -e
	end
	-- machado com ponta atrás (bombeiro, machadinhas): a conta acima pode achar o lado errado
	local infoArma = Config.Armas[tool:GetAttribute("Arma") or ""]
	if infoArma and infoArma.fioInvertido then
		e = -e
	end
	f = { e = e, certo = math.abs(lado) > 0.12 }
	fios[tool] = f
	return f
end

-- quanto girar o cabo em volta do próprio eixo para o fio ir NA FRENTE do movimento no impacto (radianos)
local giros = setmetatable({}, { __mode = "k" }) -- tool -> { [variante] = ângulo }
local function giroDoFio(tool: Tool, f, estilo, variante, vi: number, L: number, A: number): number
	local porTool = giros[tool]
	if not porTool then
		porTool = {}
		giros[tool] = porTool
	end
	if porTool[vi] then
		return porTool[vi]
	end
	local imp = variante.quadros[variante.impacto]
	local a = poseNoTempo(estilo, variante, math.max(imp.t - 0.04, 0)).cf
	local b = pronto(imp).cf
	local ponta = Vector3.new(0, L * 0.7, 0)
	local mov = (b.Position * A + b.Rotation * ponta) - (a.Position * A + a.Rotation * ponta)
	local eixo = b.Rotation.UpVector
	local mp = mov - eixo * mov:Dot(eixo)
	local ang = 0
	if mp.Magnitude > 1e-3 then
		local eW = b.Rotation * f.e
		ang = math.atan2(eixo:Dot(eW:Cross(mp)), eW:Dot(mp))
		-- sem saber qual lado é o fio (lâmina reta), gira o mínimo: o fio ou as costas vão na frente, nunca a parte chata
		if not f.certo then
			if ang > math.pi / 2 then
				ang -= math.pi
			elseif ang < -math.pi / 2 then
				ang += math.pi
			end
		end
	end
	porTool[vi] = ang
	return ang
end

-- se o pulso ficaria longe demais do ombro, puxa a mão inteira para perto (o braço nunca "estica" e se solta)
local function noAlcance(mao: CFrame, ombro: Vector3, ombroJ, cotJ, pulsoJ): CFrame
	local lim = ((cotJ.C0.Position - ombroJ.C1.Position).Magnitude + (pulsoJ.C0.Position - cotJ.C1.Position).Magnitude) * 0.995
	local w = mao * pulsoJ.C1.Position
	local d = w - ombro
	if d.Magnitude > lim then
		return mao + (ombro + d.Unit * lim - w)
	end
	return mao
end

local function soltar(j)
	for _, nome in { "waist", "neck", "rs", "re", "rw", "ls", "le", "lw" } do
		if j[nome] then
			j[nome].Transform = CFrame.identity
		end
	end
end

-- chamado a cada quadro (Poses.aplicar), depois da pose de arma de fogo
function GolpeBranco.aplicar(personagem: Model, agora: number, rolando: boolean)
	local tool = personagem:FindFirstChildOfClass("Tool")
	local info = tool and tool:GetAttribute("Branca") and Config.Armas[tool:GetAttribute("Arma") or ""]
	local estilo = GolpeBranco.estilo(info)
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	local hrp = personagem:FindFirstChild("HumanoidRootPart")
	local maoD = personagem:FindFirstChild("RightHand")
	local grip = maoD and maoD:FindFirstChild("RightGrip")
	local handle = tool and tool:FindFirstChild("Handle")
	local j = PoseArma.juntas(personagem)
	if not (j.root and j.waist and j.rs and j.re and j.rw and j.ls and j.le and j.lw) then
		return
	end
	local ativo = estilo ~= nil and hum ~= nil and hum.Health > 0 and hum.SeatPart == nil and not rolando
		and hrp ~= nil and grip ~= nil and grip:IsA("JointInstance") and handle ~= nil
	if not ativo then
		if ativos[personagem] then
			ativos[personagem] = nil
			soltar(j)
		end
		return
	end
	ativos[personagem] = true

	-- em que momento do golpe está (ou descanso)
	local variante, vi = GolpeBranco.variante(info, personagem:GetAttribute("GolpeVar"))
	local congelar = personagem:GetAttribute("GolpeCongelar")
	local t = 1
	if type(congelar) == "number" then
		t = math.clamp(congelar, 0, 0.999)
	else
		local inicio = personagem:GetAttribute("SocoEm")
		if inicio then
			local d = GolpeBranco.tempos(info, personagem:GetAttribute("GolpeVar"))
			t = (agora - inicio) / d
		end
	end
	local rep = repousoDe(personagem, info, estilo)
	local P = if t >= 0 and t < 1 then poseNoTempo(estilo, variante, t, rep) else pronto(rep)

	-- tronco: gira e inclina; a cabeça volta a olhar para a frente
	j.waist.Transform = CFrame.Angles(-rad(P.inclinar), rad(P.tronco), 0)
	if j.neck then
		j.neck.Transform = CFrame.Angles(rad(P.inclinar) * 0.7, -rad(P.tronco) * 0.85, 0)
	end
	local quadril = hrp.CFrame * j.root.C0 * j.root.Transform * j.root.C1:Inverse()
	local tronco = quadril * j.waist.C0 * j.waist.Transform * j.waist.C1:Inverse()
	local ombro = (tronco * j.rs.C0).Position
	local A = alcance(personagem, j, "Right")

	-- cabo no mundo (a posição do quadro está em "braços"; a rotação é a do tronco)
	local local_ = P.cf
	local cabo = CFrame.new(ombro + tronco:VectorToWorldSpace(local_.Position * A)) * tronco.Rotation * local_.Rotation
	-- lâmina: durante o golpe o pulso gira para o fio cortar (e não bater de chapa)
	if info.acerto == "lamina" and t >= 0 and t < 1 then
		local f = fioDaArma(tool, handle)
		if f then
			local q = variante.quadros
			local ini, fim = q[1].t, q[#q].t
			local w = if t < ini then suave(t / ini) elseif t <= fim then 1 else 1 - suave((t - fim) / math.max(1 - fim, 1e-3))
			local ang = giroDoFio(tool, f, estilo, variante, vi, info.comprimento or 2, A)
			cabo *= CFrame.Angles(0, ang * w, 0)
		end
	end
	local g = grip :: any
	local maoDireita = cabo * g.C1 * g.C0:Inverse()
	maoDireita = noAlcance(maoDireita, ombro, j.rs, j.re, j.rw)
	PoseArma.posicionarBraco(tronco, j.rs, j.re, j.rw, maoDireita, tronco:VectorToWorldSpace(P.polo))

	-- duas mãos: a esquerda segura o cabo `esq` × comprimento acima (ou abaixo) da direita
	if P.esq then
		local maoE = personagem:FindFirstChild("LeftHand")
		local pegaE = maoE and maoE:FindFirstChild("LeftGripAttachment")
		local giro = (cabo * g.C1).Rotation
		local L = info.comprimento or 2
		local ponto = cabo * Vector3.new(0, P.esq * L, 0)
		-- a mão esquerda não alcança: ela DESLIZA pelo cabo para mais perto do ombro (como na marreta e na lança),
		-- sem passar por cima da mão direita
		local ombroE = (tronco * j.ls.C0).Position
		local AE = alcance(personagem, j, "Left") * 0.97
		if (ponto - ombroE).Magnitude > AE then
			local eixo = cabo.UpVector
			local perto = (ombroE - cabo.Position):Dot(eixo) / L
			local alvoS = math.clamp(perto, P.esq - 0.4, P.esq + 0.4)
			alvoS = if P.esq < 0 then math.min(alvoS, -0.1) else math.max(alvoS, 0.1)
			for k = 1, 10 do
				local s2 = P.esq + (alvoS - P.esq) * k / 10
				ponto = cabo.Position + eixo * (s2 * L)
				if (ponto - ombroE).Magnitude <= AE then
					break
				end
			end
			-- nem deslizando alcança (no meio do giro): a mão solta um pouco do cabo em vez de o braço "esticar"
			if (ponto - ombroE).Magnitude > AE then
				ponto = ombroE + (ponto - ombroE).Unit * AE
			end
		end
		local alvo = CFrame.new(ponto) * giro
		local maoEsquerda = if pegaE then alvo * pegaE.CFrame:Inverse() else alvo
		maoEsquerda = noAlcance(maoEsquerda, ombroE, j.ls, j.le, j.lw)
		PoseArma.posicionarBraco(tronco, j.ls, j.le, j.lw, maoEsquerda, tronco:VectorToWorldSpace(Vector3.new(-1, -1, 0.3)))
	end
end

return GolpeBranco
