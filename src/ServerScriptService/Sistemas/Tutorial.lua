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

local function publicar(player: Player)
	local e = estado[player]
	if not e then
		return
	end
	player:SetAttribute("TutorialPasso", if e.feito then 0 else e.passo)
	player:SetAttribute("TutorialProgresso", e.progresso)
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
		avancar(player, true)
	end
end
function ACOES.pular(player: Player)
	local e = estado[player]
	if e and not e.feito then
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
		publicar(player)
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
