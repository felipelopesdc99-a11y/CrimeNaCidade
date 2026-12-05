--[[
	ZONAS SEGURAS (Config.ZonasSeguras): loja de armas, delegacia, prisão, concessionária e pesqueiro.
	- A área de cada uma é a caixa do prédio no Workspace + margem (recalculada a cada 10 s, porque
	  a concessionária e o pesqueiro são montados por código depois que o servidor liga).
	- ZonasSeguras.bloqueia(atacante, vitima): true se um dos dois estiver numa zona segura → sem dano.
	  Usado em Armas.aplicarDano (tiro e soco).
	- O jogador ganha o atributo "ZonaSegura" (nome do lugar) enquanto está dentro: o cliente mostra o aviso.
	- EM COMBATE NÃO ENTRA (pedido do Felipe, 04/12/2026): cada zona tem uma BARREIRA invisível em
	  workspace.BarreirasZonaSegura (sem colisão no servidor). O cliente de quem está em combate (atributo
	  "EmCombateAte") liga a colisão SÓ PARA ELE e a mostra como parede vermelha (Cliente/Combate.lua): bate e não
	  entra, a pé ou de carro. Chegando perto, o servidor avisa "saia do PvP...". Se mesmo assim entrar (lag, exploit),
	  o servidor devolve para o último ponto fora da zona. Quem já estava dentro quando entrou em combate não é tirado.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local AntiCheat = require(ServerScriptService.Servicos.AntiCheat)

local ZonasSeguras = {}
local zonas = {} -- { nome, cf, tam }
local avisado = {} -- [Player] = os.clock() do último aviso de "zona segura"
local avisadoCombate = {} -- [Player] = os.clock() do último aviso de "saia do PvP"
local zonaAntes = {} -- [Player] = zona onde estava na volta anterior do laço (nil = fora)
local ultimoFora = {} -- [Player] = CFrame da última posição fora de qualquer zona

-- barreiras: 1 peça invisível por zona (o cliente em combate liga a colisão só para ele)
local pastaBarreiras = Instance.new("Folder")
pastaBarreiras.Name = "BarreirasZonaSegura"
pastaBarreiras.Parent = workspace

local function atualizarBarreiras()
	local C = Config.ZonasSeguras.combate
	for i, z in zonas do
		local b = pastaBarreiras:FindFirstChild(z.nome)
		if not b then
			b = Instance.new("Part")
			b.Name = z.nome
			b.Anchored = true
			b.CanCollide = false -- só o cliente de quem está em combate liga
			b.CanQuery = false -- tiro, câmera e raios passam
			b.CanTouch = false
			b.CastShadow = false
			b.Transparency = 1
			b.Parent = pastaBarreiras
		end
		-- do chão (fundo da caixa) até bem alto: não dá para pular por cima
		local baixo = -z.tam.Y / 2 - 6
		local alto = z.tam.Y / 2 + C.alturaBarreira
		b.Size = Vector3.new(z.tam.X, alto - baixo, z.tam.Z)
		b.CFrame = z.cf * CFrame.new(0, (alto + baixo) / 2, 0)
		b:SetAttribute("Ordem", i)
	end
	for _, b in pastaBarreiras:GetChildren() do
		local existe = false
		for _, z in zonas do
			existe = existe or z.nome == b.Name
		end
		if not existe then
			b:Destroy()
		end
	end
end

local function recalcular()
	local novas = {}
	local margem = Config.ZonasSeguras.margem
	for _, z in Config.ZonasSeguras.lugares do
		local obj = workspace:FindFirstChild(z.alvo)
		local cf, tam = nil, nil
		if obj and obj:IsA("Model") then
			cf, tam = obj:GetBoundingBox()
		elseif obj and obj:IsA("BasePart") then
			cf, tam = obj.CFrame, obj.Size
		end
		if cf then
			table.insert(novas, { nome = z.nome, cf = cf, tam = tam + Vector3.new(2 * margem, 0, 2 * margem) })
		end
	end
	zonas = novas
	atualizarBarreiras()
end

-- devolve o nome da zona segura onde a posição está (ou nil)
function ZonasSeguras.em(pos: Vector3): string?
	for _, z in zonas do
		local rel = z.cf:PointToObjectSpace(pos)
		if math.abs(rel.X) <= z.tam.X / 2 and math.abs(rel.Z) <= z.tam.Z / 2 and rel.Y <= z.tam.Y / 2 + 12 and rel.Y >= -z.tam.Y / 2 - 6 then
			return z.nome
		end
	end
	return nil
end

-- distância (no chão, X/Z) da posição até a borda da zona mais perto; 0 = dentro
local function distanciaZona(pos: Vector3): (number, string?)
	local melhor, nome = math.huge, nil
	for _, z in zonas do
		local rel = z.cf:PointToObjectSpace(pos)
		local dx = math.max(math.abs(rel.X) - z.tam.X / 2, 0)
		local dz = math.max(math.abs(rel.Z) - z.tam.Z / 2, 0)
		local d = math.sqrt(dx * dx + dz * dz)
		if d < melhor then
			melhor, nome = d, z.nome
		end
	end
	return melhor, nome
end

function ZonasSeguras.emCombate(player: Player): boolean
	local ate = player:GetAttribute("EmCombateAte")
	return typeof(ate) == "number" and ate > workspace:GetServerTimeNow()
end

function ZonasSeguras.doJogador(player: Player?): string?
	local raiz = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return raiz and ZonasSeguras.em(raiz.Position)
end

-- true = este dano entre jogadores não pode acontecer (um dos dois está numa zona segura)
function ZonasSeguras.bloqueia(atacante: Player?, vitima: Player?): boolean
	if not atacante or not vitima or atacante == vitima then
		return false
	end
	local zona = ZonasSeguras.doJogador(atacante) or ZonasSeguras.doJogador(vitima)
	if zona then
		if not avisado[atacante] or os.clock() - avisado[atacante] > 3 then
			avisado[atacante] = os.clock()
			Remotes.notificar(atacante, ("🛡 %s é zona segura: sem dano entre jogadores aqui."):format(zona), Remotes.Cores.Amarelo)
		end
		return true
	end
	return false
end

function ZonasSeguras.iniciar()
	recalcular()
	task.spawn(function()
		local passos = 0
		while true do
			task.wait(0.5)
			passos += 1
			if passos % 20 == 0 then
				recalcular()
			end
			for _, p in Players:GetPlayers() do
				local zona = ZonasSeguras.doJogador(p)
				local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				local emCombate = ZonasSeguras.emCombate(p)
				if zona and emCombate and not zonaAntes[p] and raiz and hum and not hum.SeatPart and ultimoFora[p] then
					-- entrou na zona em combate (a barreira do cliente não segurou): volta para fora
					AntiCheat.liberar(p, 1.5)
					p.Character:PivotTo(ultimoFora[p])
					zona = nil
				end
				if raiz and not zona then
					ultimoFora[p] = raiz.CFrame
					-- em combate e encostando na zona: avisa (a barreira vermelha segura no cliente)
					if emCombate then
						local d, nome = distanciaZona(raiz.Position)
						if d < Config.ZonasSeguras.combate.distanciaAviso
							and (not avisadoCombate[p] or os.clock() - avisadoCombate[p] > Config.ZonasSeguras.combate.intervaloAviso) then
							avisadoCombate[p] = os.clock()
							local falta = math.ceil(p:GetAttribute("EmCombateAte") - workspace:GetServerTimeNow())
							Remotes.notificar(p, ("⚔ Você está em combate: saia do PvP para entrar em %s (%ds)"):format(nome, falta), Remotes.Cores.Vermelho)
						end
					end
				end
				zonaAntes[p] = zona
				if p:GetAttribute("ZonaSegura") ~= zona then
					p:SetAttribute("ZonaSegura", zona)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		avisado[p] = nil
		avisadoCombate[p] = nil
		zonaAntes[p] = nil
		ultimoFora[p] = nil
	end)
end

return ZonasSeguras
