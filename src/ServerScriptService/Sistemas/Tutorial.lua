--[[
	🎓 TUTORIAL GUIADO (Config.Tutorial). Cliente: Cliente/Tutorial.lua (cartão na tela + GPS automático).
	- Quem entra pela 1ª vez (sem save) começa no passo 1. Quem já jogava fica com o tutorial concluído
	  (pode refazer pelo app 📖 Guia: "reiniciar"; refazendo, não ganha prêmio nem presente de novo).
	- Atributos no jogador: TutorialPasso (0 = desligado) e TutorialProgresso.
	- Passos "evento" contam pelo Eventos (trabalho, boneco, caixa...); "chegar" o servidor confere a distância;
	  "info" e "cliente" o cliente avisa pelo remote Tutorial ("ok" / "cliente", id) — só valem no passo certo.
	- Salvo em Dados "Tutorial" = { passo, progresso, feito, premiado, presente, pago }.
	- ANTI-FARM (07/12/2026): o presente (Glock + balas) sai UMA vez na vida (`presente`) e o prêmio de cada passo
	  só uma vez (`pago` = último passo já pago). Antes dava para "Refazer" + "Pular passo" em loop e ganhar balas.
	- MEIO OBRIGATÓRIO na 1ª vez (07/12/2026, ver Config.Tutorial): atributo EmTutorial (protegido e sem ferir
	  jogadores: Estado.protegido / Armas.podeDanificar), sem "Pular tutorial", "Pular este passo" só depois de
	  `pularPassoDepois` (atributo TutorialPularEm = hora do servidor; 0 = já pode) e preso na área do tutorial.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Dados = require(ServerScriptService.Servicos.Dados)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Eventos = require(ServerScriptService.Servicos.Eventos)
local Armas = require(ServerScriptService.Sistemas.Armas)
local Estado = require(ServerScriptService.Servicos.Estado)
local AntiCheat = require(ServerScriptService.Servicos.AntiCheat)

local T = Config.Tutorial
local Tutorial = {}
local estado = {} -- [Player] = { passo, progresso, feito, premiado, presente, pago }

-- índice do passo que dá o presente (para saves antigos, que não tinham o campo `presente`)
local PASSO_PRESENTE = math.huge
for i, passo in T.passos do
	if passo.presente then
		PASSO_PRESENTE = i
		break
	end
end

-- 1ª vez fazendo o tutorial (quem refaz pelo app Guia já ganhou o prêmio final: fica livre)
local function primeiraVez(e): boolean
	return not e.feito and not e.premiado
end

local function publicar(player: Player)
	local e = estado[player]
	if not e then
		return
	end
	player:SetAttribute("TutorialPasso", if e.feito then 0 else e.passo)
	player:SetAttribute("TutorialProgresso", e.progresso)
	player:SetAttribute("EmTutorial", primeiraVez(e) or nil)
	player:SetAttribute("TutorialPularEm", if primeiraVez(e) then e.pularEm or 0 else 0)
end

-- marca o começo do passo atual (conta o tempo para liberar o "Pular este passo")
local function marcarInicio(e)
	e.inicio = os.clock()
	e.pularEm = workspace:GetServerTimeNow() + (T.pularPassoDepois or 0)
end

local function lugarPorId(id: string)
	for _, l in Config.Mapa.lugares do
		if l.id == id then
			return l
		end
	end
	return nil
end

-- distância (na horizontal) do jogador até a BORDA do lugar (caixa do prédio); sem prédio, até a posição do Config
local function distanciaLugar(l, pos: Vector3): number
	local obj = workspace:FindFirstChild(l.alvo)
	local cf, tam
	if obj and obj:IsA("Model") then
		cf, tam = obj:GetBoundingBox()
	elseif obj and obj:IsA("BasePart") then
		cf, tam = obj.CFrame, obj.Size
	end
	if not cf then
		return Vector2.new(pos.X - l.pos.X, pos.Z - l.pos.Y).Magnitude
	end
	local local_ = cf:PointToObjectSpace(pos)
	local dx = math.max(0, math.abs(local_.X) - tam.X / 2)
	local dz = math.max(0, math.abs(local_.Z) - tam.Z / 2)
	return Vector2.new(dx, dz).Magnitude
end

local function darPresente(player: Player, presente)
	if presente.arma then
		if not Inventario.temArma(player, presente.arma) then
			Inventario.adicionarArma(player, presente.arma)
		end
		Armas.darArma(player, presente.arma)
	end
	if presente.municao then
		Inventario.adicionar(player, presente.municao, presente.qtd or 1)
	end
	task.spawn(Dados.salvar, player)
end

local function comecarPasso(player: Player)
	local e = estado[player]
	local passo = e and not e.feito and T.passos[e.passo]
	if not passo then
		return
	end
	if passo.presente and not e.premiado and not e.presente then
		e.presente = true -- uma vez na vida (Refazer/Pular passo não dão de novo)
		darPresente(player, passo.presente)
	end
end

local function concluir(player: Player)
	local e = estado[player]
	local eraPrimeira = primeiraVez(e)
	e.feito = true
	if not e.premiado then
		e.premiado = true
		local p = T.premioFinal
		if p.dinheiro and p.dinheiro > 0 then
			Dados.addDinheiro(player, p.dinheiro)
		end
		if p.xp then
			Personagem.ganhar(player, p.xp)
		end
		Remotes.notificar(player, ("🎓 Tutorial completo! +$%d no banco e +%d XP. Agora siga as MISSÕES do celular."):format(p.dinheiro or 0, p.xp or 0), Remotes.Cores.Verde)
	else
		Remotes.notificar(player, "🎓 Tutorial completo!", Remotes.Cores.Verde)
	end
	publicar(player)
	if eraPrimeira then
		-- saiu da proteção do tutorial: ganha os 5 min de proteção de quem acabou de chegar
		player:SetAttribute("ProtegidoAte", workspace:GetServerTimeNow() + Config.Protecao.duracao)
		Estado.conferirEscudo(player)
	end
	task.spawn(Dados.salvar, player)
end

-- termina o passo atual (com prêmio, se pular = false) e começa o próximo
local function avancar(player: Player, pulou: boolean?)
	local e = estado[player]
	if not e or e.feito then
		return
	end
	local passo = T.passos[e.passo]
	if passo and passo.premio and not pulou and not e.premiado and e.passo > (e.pago or 0) then
		e.pago = e.passo -- cada passo paga uma vez só
		if passo.premio.dinheiro and passo.premio.dinheiro > 0 then
			Dados.addDinheiro(player, passo.premio.dinheiro)
		end
		if passo.premio.xp then
			Personagem.ganhar(player, passo.premio.xp)
		end
	end
	e.passo += 1
	e.progresso = 0
	marcarInicio(e)
	if e.passo > #T.passos then
		concluir(player)
		return
	end
	publicar(player)
	comecarPasso(player)
end

function Tutorial.carregar(player: Player, salvo, temSave: boolean)
	local e
	if typeof(salvo) == "table" then
		e = {
			passo = math.clamp(math.floor(tonumber(salvo.passo) or 1), 1, #T.passos),
			progresso = math.max(0, math.floor(tonumber(salvo.progresso) or 0)),
			feito = salvo.feito == true,
			premiado = salvo.premiado == true,
		}
		-- saves antigos (sem os campos): já recebeu o que vem antes do passo em que parou
		e.presente = if salvo.presente ~= nil then salvo.presente == true else (e.premiado or e.feito or e.passo > PASSO_PRESENTE)
		e.pago = math.floor(tonumber(salvo.pago) or (if e.premiado or e.feito then #T.passos else e.passo - 1))
	elseif temSave then
		e = { passo = 1, progresso = 0, feito = true, premiado = true, presente = true, pago = #T.passos } -- já jogava antes do tutorial existir
	else
		e = { passo = 1, progresso = 0, feito = false, premiado = false, presente = false, pago = 0 } -- jogador novo
	end
	marcarInicio(e)
	estado[player] = e
	publicar(player)
end

local function aoEvento(player: Player, nome: string, quantidade: number)
	local e = estado[player]
	local passo = e and not e.feito and T.passos[e.passo]
	if not passo or passo.tipo ~= "evento" or passo.evento ~= nome then
		return
	end
	e.progresso = math.min(passo.meta, e.progresso + math.max(1, math.floor(quantidade)))
	if e.progresso >= passo.meta then
		avancar(player)
	else
		publicar(player)
	end
end

local ACOES = {}
function ACOES.ok(player: Player)
	local e = estado[player]
	local passo = e and not e.feito and T.passos[e.passo]
	if passo and passo.tipo == "info" then
		avancar(player)
	end
end
function ACOES.cliente(player: Player, id)
	local e = estado[player]
	local passo = e and not e.feito and T.passos[e.passo]
	if passo and passo.tipo == "cliente" and passo.id == id then
		avancar(player)
	end
end
function ACOES.pularPasso(player: Player)
	local e = estado[player]
	if e and not e.feito then
		-- na 1ª vez só depois de um tempo travado no mesmo passo (2 s de folga pelo relógio do cliente)
		if primeiraVez(e) and os.clock() - (e.inicio or 0) < (T.pularPassoDepois or 0) - 2 then
			return
		end
		avancar(player, true)
	end
end
function ACOES.pular(player: Player)
	local e = estado[player]
	if e and not e.feito and (T.podePular or not primeiraVez(e)) then
		e.feito = true
		publicar(player)
		Remotes.notificar(player, "🎓 Tutorial pulado. Dá para refazer no app 📖 Guia do celular.", Remotes.Cores.Amarelo)
		task.spawn(Dados.salvar, player)
	end
end
function ACOES.reiniciar(player: Player)
	local e = estado[player]
	if e and e.feito then -- só refaz quem já terminou ou pulou (app 📖 Guia)
		e.passo, e.progresso, e.feito = 1, 0, false
		marcarInicio(e)
		publicar(player)
	end
end

-- ÁREA DO TUTORIAL: retângulo (x, z) com o spawn, os lugares de Config.Tutorial.area e os bonecos de treino
local area = nil
local function calcularArea()
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	local function somar(p: Vector3)
		x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
	end
	local function somarObjeto(obj: Instance?)
		if obj and obj:IsA("Model") then
			local cf, tam = obj:GetBoundingBox()
			somar(cf.Position - tam / 2)
			somar(cf.Position + tam / 2)
		elseif obj and obj:IsA("BasePart") then
			somar(obj.Position)
		end
	end
	for _, time in Config.Times or {} do
		if typeof(time) == "table" and time.spawn then
			somarObjeto(workspace:FindFirstChild(time.spawn, true))
		end
	end
	for _, id in T.area.lugares do
		local l = lugarPorId(id)
		somarObjeto(l and workspace:FindFirstChild(l.alvo))
	end
	for _, filho in workspace:GetChildren() do
		if filho.Name == "Boneco de treino" then
			somarObjeto(filho)
		end
	end
	if x0 == math.huge then
		return nil
	end
	local m = T.area.margem
	return { x0 = x0 - m, x1 = x1 + m, z0 = z0 - m, z1 = z1 + m }
end

local function dentroDaArea(p: Vector3): boolean
	return p.X >= area.x0 and p.X <= area.x1 and p.Z >= area.z0 and p.Z <= area.z1
end

-- quem faz o tutorial pela 1ª vez não sai da área: volta para o último ponto de dentro
local function prenderNaArea(player: Player, e, raiz: BasePart)
	if not area then
		area = calcularArea()
		if not area then
			return
		end
	end
	local hum = raiz.Parent and raiz.Parent:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.SeatPart then
		return
	end
	if dentroDaArea(raiz.Position) then
		e.dentro = raiz.CFrame
		return
	end
	local volta = e.dentro
	if not volta then
		local p = raiz.Position
		volta = CFrame.new(math.clamp(p.X, area.x0 + 8, area.x1 - 8), p.Y + 3, math.clamp(p.Z, area.z0 + 8, area.z1 - 8))
	end
	AntiCheat.liberar(player, 2)
	raiz.AssemblyLinearVelocity = Vector3.zero
	raiz.Parent:PivotTo(volta)
	if os.clock() - (e.avisoArea or 0) > 4 then
		e.avisoArea = os.clock()
		Remotes.notificar(player, "🎓 Termine o tutorial antes de explorar o resto da cidade!", Remotes.Cores.Amarelo)
	end
end

function Tutorial.iniciar()
	Dados.registrar("Tutorial", function(player)
		local e = estado[player]
		return e and { passo = e.passo, progresso = e.progresso, feito = e.feito, premiado = e.premiado, presente = e.presente, pago = e.pago } or nil
	end)
	Eventos.ouvir(aoEvento)
	Remotes.Tutorial.OnServerEvent:Connect(function(player, acao, arg)
		local f = typeof(acao) == "string" and ACOES[acao]
		if f then
			f(player, arg)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.delay(10, function() -- depois do salvamento
			estado[player] = nil
		end)
	end)
	-- passos "chegar": confere a distância
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local e = estado[player]
				local passo = e and not e.feito and T.passos[e.passo]
				local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if passo and raiz and primeiraVez(e) then
					prenderNaArea(player, e, raiz)
				end
				if passo and passo.tipo == "chegar" and raiz then
					local l = lugarPorId(passo.lugar)
					if l then
						if distanciaLugar(l, raiz.Position) <= T.distanciaChegar then
							avancar(player)
						end
					else
						avancar(player, true) -- lugar sumiu do Config: não trava o jogador
					end
				end
			end
		end
	end)
end

return Tutorial
