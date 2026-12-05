--[[
	🛡 ANTITRAPAÇA DE MOVIMENTO (Config.AntiCheat). Iniciado no Main.
	O boneco é simulado no aparelho do jogador; aqui o servidor confere, a cada `intervalo`, se o que chegou faz sentido:
	- velocidade na horizontal acima de `velocidadeMax` (2 vezes seguidas) ou um pulo maior que `teleporte` → volta;
	- subir mais que `subidaMax` de uma vez → volta;
	- ficar no ar (a mais de `vooAltura` do chão) sem cair por `vooSegundos` → volta para o último chão.
	"Volta" = o boneco é posto no último ponto bom e parado. Não expulsa (lag também dá pulos), só escreve na Saída.
	Não confere: morto, sentado (veículo/cadeira), nos segundos depois de nascer/descer do veículo e depois de um
	teleporte do servidor (AntiCheat.liberar).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local AntiCheat = {}
local C = Config.AntiCheat

local estado = {} -- [Player] = { bom, chao, ultimo, emAr, livreAte, avisos, seguidas, puxoes, sentado }

local function novo(player: Player)
	local e = { avisos = 0, puxoes = 0, seguidas = 0, emAr = 0, livreAte = os.clock() + C.nascerLivre }
	estado[player] = e
	return e
end

-- o servidor vai mover o jogador (ou ele pode andar rápido de verdade): não confere por `s` segundos
function AntiCheat.liberar(player: Player, s: number?)
	local e = estado[player] or novo(player)
	e.livreAte = math.max(e.livreAte, os.clock() + (s or 2))
	e.ultimo = nil
end

local parametros = RaycastParams.new()
parametros.FilterType = Enum.RaycastFilterType.Exclude
parametros.IgnoreWater = false

local function alturaDoChao(raiz: BasePart, char: Model): number?
	parametros.FilterDescendantsInstances = { char, workspace:FindFirstChild("Veiculos") }
	local r = workspace:Raycast(raiz.Position, Vector3.new(0, -(C.vooAltura + 6), 0), parametros)
	return r and (raiz.Position.Y - r.Position.Y) or nil
end

local function puxar(player: Player, char: Model, raiz: BasePart, alvo: CFrame, motivo: string)
	local e = estado[player]
	char:PivotTo(alvo)
	raiz.AssemblyLinearVelocity = Vector3.zero
	raiz.AssemblyAngularVelocity = Vector3.zero
	e.ultimo = alvo.Position
	e.seguidas = 0
	e.emAr = 0
	e.puxoes += 1
	if e.puxoes == 1 or e.puxoes % C.avisarACada == 0 then
		warn(("[AntiCheat] %s (%d) puxado de volta: %s (%d vezes)"):format(player.Name, player.UserId, motivo, e.puxoes))
	end
end

local function conferir(player: Player, dt: number)
	local e = estado[player]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not e or not hum or not raiz or hum.Health <= 0 then
		return
	end
	local agora = os.clock()
	local pos = raiz.Position
	if hum.SeatPart or hum.Sit then
		e.sentado = true
		e.ultimo = nil
		return
	end
	if e.sentado then
		e.sentado = false
		e.livreAte = math.max(e.livreAte, agora + C.sairVeiculoLivre)
	end
	local altura = alturaDoChao(raiz, char)
	if agora < e.livreAte or not e.ultimo then
		e.ultimo = pos
		e.bom = raiz.CFrame
		if altura and altura < 8 then
			e.chao = raiz.CFrame
		end
		e.seguidas = 0
		e.emAr = 0
		return
	end

	local d = pos - e.ultimo
	local horizontal = Vector3.new(d.X, 0, d.Z).Magnitude
	local limite = C.velocidadeMax * dt + C.folga
	if horizontal > C.teleporte then
		puxar(player, char, raiz, e.bom, ("teleporte de %d studs"):format(horizontal))
		return
	end
	if d.Y > C.subidaMax then
		puxar(player, char, raiz, e.bom, ("subiu %d studs de uma vez"):format(d.Y))
		return
	end
	if horizontal > limite then
		e.seguidas += 1
		if e.seguidas >= 2 then
			puxar(player, char, raiz, e.bom, ("velocidade %d studs/s"):format(horizontal / dt))
			return
		end
	else
		e.seguidas = 0
	end

	-- voo: no ar, longe do chão, sem cair
	if not altura and d.Y > -2 then
		e.emAr += dt
		if e.emAr >= C.vooSegundos then
			puxar(player, char, raiz, e.chao or e.bom, "voando")
			return
		end
	else
		e.emAr = 0
	end

	e.ultimo = pos
	if e.seguidas == 0 then
		e.bom = raiz.CFrame
	end
	if altura and altura < 8 then
		e.chao = raiz.CFrame
	end
end

function AntiCheat.iniciar()
	if not C.ligado then
		return
	end
	local function entrar(player: Player)
		novo(player)
		player.CharacterAdded:Connect(function()
			AntiCheat.liberar(player, C.nascerLivre)
		end)
	end
	Players.PlayerAdded:Connect(entrar)
	for _, p in Players:GetPlayers() do
		entrar(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		estado[p] = nil
	end)
	task.spawn(function()
		local antes = os.clock()
		while true do
			task.wait(C.intervalo)
			local agora = os.clock()
			local dt = math.max(agora - antes, 0.05)
			antes = agora
			for _, p in Players:GetPlayers() do
				local ok, erro = pcall(conferir, p, dt)
				if not ok then
					warn("[AntiCheat] " .. tostring(erro))
				end
			end
		end
	end)
end

return AntiCheat
