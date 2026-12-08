--[[
	CAÍDO E FINALIZAÇÃO (Config.Caido). Pedido do Felipe 07/12/2026.
	- Armas.aplicarDano chama Caido.derrubar quando um JOGADOR zeraria a vida de outro: a vítima fica com 1 de
	  vida, atributo "Caido" no personagem, deita e rasteja (Finalizacao.lua), sem arma e sem sentar.
	- Mais dano de jogador num caído vai para Caido.ferir: tira da "vida de caído" (CaidoVida); zerou = morre.
	- E "Finalizar" (ProximityPrompt no HumanoidRootPart da vítima): animação pelo que o finalizador tem na mão
	  (tiro / golpe / pisão). No momento do impacto a vítima morre.
	- Passou Config.Caido.tempo sem morrer = levanta com um pouco de vida.
	A MORTE DE VERDADE é sempre Health = 0 com "UltimoAtacante" = quem finalizou: Times (saque no chão, XP, missões,
	ranking/territórios), Recompensas, Protecao e a tela de morte continuam funcionando pelo Humanoid.Died de sempre.
	Queda, afogamento e outras mortes sem atacante não passam por aqui (matam direto).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local NomeJogador = require(game:GetService("ReplicatedStorage"):WaitForChild("NomeJogador")) -- nome escolhido no jogo

local Config = require(ReplicatedStorage.Config)
local GolpeBranco = require(ReplicatedStorage.GolpeBranco)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Estado = require(ServerScriptService.Servicos.Estado)
local AntiCheat = require(ServerScriptService.Servicos.AntiCheat)
local ZonasSeguras = require(ServerScriptService.Sistemas.ZonasSeguras)

local Caido = {}

-- funções do Armas.lua (passadas no iniciar, para não virar require circular)
local A = {
	anunciar = function(_atacante: Player, _humanoid: Humanoid, _arma: string?) end,
	podeDanificar = function(_a: Player, _b: Player?): boolean
		return true
	end,
}

local caidos: { [Player]: Humanoid } = {}

local function agora(): number
	return workspace:GetServerTimeNow()
end

function Caido.esta(humanoid: Humanoid?): boolean
	local p = humanoid and humanoid.Parent
	return p ~= nil and p:GetAttribute("Caido") == true and humanoid.Health > 0
end

-- tira do banco de carro/moto (Sit = false no mesmo instante não funciona: espera um quadro)
local function tirarDoBanco(hum: Humanoid)
	local banco = hum.SeatPart
	if not banco then
		return
	end
	task.defer(function()
		hum.Sit = false
		local solda = banco:FindFirstChild("SeatWeld")
		if solda then
			solda:Destroy()
		end
	end)
end

local function limpar(personagem: Model)
	for _, n in { "Caido", "CaidoAte", "CaidoVida", "CaidoVidaMax", "SendoFinalizado" } do
		personagem:SetAttribute(n, nil)
	end
	local raiz = personagem:FindFirstChild("HumanoidRootPart")
	local prompt = raiz and raiz:FindFirstChild("Finalizar")
	if prompt then
		prompt:Destroy()
	end
end

-- MORTE DE VERDADE (finalização ou tiros a mais)
local function matar(vitima: Player, hum: Humanoid, atacante: Player, arma: string?)
	if hum.Health <= 0 then
		return
	end
	local personagem = hum.Parent :: Model
	caidos[vitima] = nil
	local raiz = personagem:FindFirstChild("HumanoidRootPart")
	local prompt = raiz and raiz:FindFirstChild("Finalizar")
	if prompt then
		prompt:Destroy()
	end
	personagem:SetAttribute("SendoFinalizado", nil) -- (o "Caido" fica: o corpo cai deitado, sem levantar antes)
	hum:SetAttribute("UltimoAtacante", atacante.UserId)
	A.anunciar(atacante, hum, arma) -- lista de abates e tela de morte da vítima
	hum.Health = 0
end

local function levantar(vitima: Player, hum: Humanoid)
	caidos[vitima] = nil
	local personagem = hum.Parent
	if not personagem or hum.Health <= 0 then
		return
	end
	local raiz = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if raiz then
		raiz.Anchored = false
	end
	limpar(personagem)
	hum.Health = math.max(1, hum.MaxHealth * Config.Caido.vidaAoLevantar)
	Remotes.notificar(vitima, "Você se levantou! Saia daqui antes que voltem", Remotes.Cores.Verde)
end

-- tipo de finalização pelo que está na mão
local function tipoDe(personagem: Model): (string, any)
	local tool = personagem:FindFirstChildOfClass("Tool")
	local info = tool and Config.Armas[tool:GetAttribute("Arma") or ""]
	if info and info.tipo == "branca" then
		return "golpe", info
	elseif info and not info.semClarao then
		return "tiro", info
	end
	return "pisao", info
end

local function nomeDoAbate(tipo: string, info): string
	if (tipo == "tiro" or tipo == "golpe") and info then
		return info.nome
	end
	return Config.Caido.tipos[tipo].nome
end

local function horizontal(v: Vector3): Vector3
	local h = Vector3.new(v.X, 0, v.Z)
	return if h.Magnitude > 0.01 then h.Unit else Vector3.new(0, 0, -1)
end

local function finalizar(quem: Player, vitima: Player)
	local C = Config.Caido
	local pv = vitima.Character
	local pq = quem.Character
	local humV = pv and pv:FindFirstChildOfClass("Humanoid")
	local humQ = pq and pq:FindFirstChildOfClass("Humanoid")
	local raizV = pv and pv:FindFirstChild("HumanoidRootPart") :: BasePart?
	local raizQ = pq and pq:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cabecaV = pv and pv:FindFirstChild("Head") :: BasePart?
	if not (humV and humQ and raizV and raizQ and cabecaV) or quem == vitima then
		return
	end
	if not Caido.esta(humV) or pv:GetAttribute("SendoFinalizado") then
		return
	end
	if humQ.Health <= 0 or Caido.esta(humQ) or humQ.SeatPart or pq:GetAttribute("Finalizando") then
		return
	end
	if Estado.time(quem) ~= "Ladroes" then
		return
	end
	if (raizQ.Position - raizV.Position).Magnitude > C.finalizar.distanciaMax then
		return
	end
	if ZonasSeguras.bloqueia(quem, vitima) or not A.podeDanificar(quem, vitima) then
		Remotes.notificar(quem, "Não dá para finalizar aqui", Remotes.Cores.Vermelho)
		return
	end

	local tipo, info = tipoDe(pq)
	local T = C.tipos[tipo]
	local inicio = agora()
	local cabeca = cabecaV.Position

	-- trava a vítima deitada e põe o finalizador no lugar certo, olhando para a cabeça
	pv:SetAttribute("SendoFinalizado", true)
	raizV.Anchored = true
	local prompt = raizV:FindFirstChild("Finalizar")
	if prompt then
		(prompt :: ProximityPrompt).Enabled = false
	end
	local frente = horizontal(cabeca - raizQ.Position)
	local direita = frente:Cross(Vector3.yAxis)
	local pos
	if tipo == "pisao" then
		pos = cabeca - frente * 0.95 - direita * 0.45 -- o pé direito cai em cima da cabeça
	elseif tipo == "tiro" then
		pos = cabeca - frente * T.distancia
	else
		pos = cabeca - frente * 2.4
	end
	pos = Vector3.new(pos.X, raizQ.Position.Y, pos.Z)
	AntiCheat.liberar(quem, T.duracao + 1)
	raizQ.AssemblyLinearVelocity = Vector3.zero
	raizQ.CFrame = CFrame.lookAt(pos, pos + frente)
	pq:SetAttribute("Guarda", false)
	pq:SetAttribute("FinalizarAlvo", cabeca)
	pq:SetAttribute("Finalizando", tipo)
	pq:SetAttribute("FinalizandoEm", inicio)

	local impacto = T.impacto or 0.8
	if tipo == "golpe" then
		pq:SetAttribute("Agachado", true)
		local _, var = GolpeBranco.variante(info, 1)
		local _, tImpacto = GolpeBranco.tempos(info, var)
		impacto = T.preparo + tImpacto
		task.delay(T.preparo, function()
			if pq.Parent and pq:GetAttribute("FinalizandoEm") == inicio then
				pq:SetAttribute("GolpeVar", var)
				pq:SetAttribute("SocoMao", "Direita")
				pq:SetAttribute("SocoEm", agora())
			end
		end)
	end
	pq:SetAttribute("FinalizarImpacto", impacto)

	local function encerrar()
		if pq.Parent and pq:GetAttribute("FinalizandoEm") == inicio then
			for _, n in { "Finalizando", "FinalizandoEm", "FinalizarAlvo", "FinalizarImpacto" } do
				pq:SetAttribute(n, nil)
			end
			if tipo == "golpe" then
				pq:SetAttribute("Agachado", false)
			end
		end
	end

	task.delay(impacto, function()
		local valido = pq.Parent ~= nil and humQ.Health > 0 and not Caido.esta(humQ) and pq:GetAttribute("FinalizandoEm") == inicio
			and quem.Parent ~= nil
		if valido and Caido.esta(humV) and vitima.Parent ~= nil then
			matar(vitima, humV, quem, nomeDoAbate(tipo, info))
			Remotes.notificar(quem, ("Finalizou %s!"):format(NomeJogador.de(vitima)), Remotes.Cores.Amarelo)
		elseif humV.Health > 0 and pv.Parent then
			-- quem ia finalizar morreu/caiu no meio: a vítima continua caída (e pode ser finalizada por outro)
			pv:SetAttribute("SendoFinalizado", nil)
			raizV.Anchored = false
			local p2 = raizV:FindFirstChild("Finalizar")
			if p2 then
				(p2 :: ProximityPrompt).Enabled = true
			end
			encerrar()
			return
		end
		task.delay(math.max(0, T.duracao - impacto), encerrar)
	end)
end

function Caido.derrubar(vitima: Player, hum: Humanoid, atacante: Player, _arma: string?)
	local personagem = hum.Parent :: Model
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not personagem or not raiz or hum.Health <= 0 then
		return
	end
	local C = Config.Caido
	caidos[vitima] = hum
	personagem:SetAttribute("Caido", true)
	personagem:SetAttribute("CaidoAte", agora() + C.tempo)
	personagem:SetAttribute("CaidoVida", C.vidaCaido)
	personagem:SetAttribute("CaidoVidaMax", C.vidaCaido)
	personagem:SetAttribute("Guarda", false)
	personagem:SetAttribute("Agachado", false)
	hum:UnequipTools()
	tirarDoBanco(hum)

	local prompt = raiz:FindFirstChild("Finalizar") :: ProximityPrompt?
	if not prompt then
		local p = Instance.new("ProximityPrompt")
		p.Name = "Finalizar"
		p.ActionText = "Finalizar"
		p.ObjectText = NomeJogador.de(vitima)
		p.KeyboardKeyCode = Enum.KeyCode.E
		p.HoldDuration = C.finalizar.segurar
		p.MaxActivationDistance = C.finalizar.distancia
		p.RequiresLineOfSight = false
		p:SetAttribute("Cor", Color3.fromRGB(230, 60, 60))
		p.Triggered:Connect(function(quem)
			finalizar(quem, vitima)
		end)
		p.Parent = raiz
	end
	Remotes.notificar(atacante, ("%s caiu! Segure E perto dele para finalizar"):format(NomeJogador.de(vitima)), Remotes.Cores.Amarelo)
end

-- dano de jogador em quem já está caído: devolve quanto tirou
function Caido.ferir(vitima: Player, hum: Humanoid, atacante: Player, dano: number, arma: string?): number
	local personagem = hum.Parent :: Model
	if not personagem or personagem:GetAttribute("SendoFinalizado") then
		return 0
	end
	local vida = personagem:GetAttribute("CaidoVida") or 0
	local tirou = math.min(vida, math.max(0, dano))
	vida -= tirou
	personagem:SetAttribute("CaidoVida", vida)
	hum:SetAttribute("UltimoAtacante", atacante.UserId)
	if vida <= 0 then
		matar(vitima, hum, atacante, arma or "Soco")
	end
	return tirou
end

function Caido.iniciar(funcoes)
	A.anunciar = funcoes.anunciar
	A.podeDanificar = funcoes.podeDanificar

	-- a cada 0,1 s: vida presa em 1 (sem regenerar), continua "em combate" (não entra em zona segura), sem arma,
	-- sem banco; acabou o tempo sem ninguém finalizar = levanta
	local acumulado = 0
	RunService.Heartbeat:Connect(function(dt)
		acumulado += dt
		if acumulado < 0.1 then
			return
		end
		acumulado = 0
		local t = agora()
		for vitima, hum in caidos do
			local personagem = hum.Parent
			if not vitima.Parent or not personagem or hum.Health <= 0 or vitima.Character ~= personagem
				or personagem:GetAttribute("Caido") ~= true then
				caidos[vitima] = nil
				continue
			end
			if hum.Health > 1 then
				hum.Health = 1
			end
			vitima:SetAttribute("EmCombateAte", math.max(vitima:GetAttribute("EmCombateAte") or 0, t + 2))
			if personagem:FindFirstChildOfClass("Tool") then
				hum:UnequipTools()
			end
			if hum.SeatPart then
				tirarDoBanco(hum)
			end
			if not personagem:GetAttribute("SendoFinalizado") and t >= (personagem:GetAttribute("CaidoAte") or 0) then
				levantar(vitima, hum)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		caidos[p] = nil
	end)
end

return Caido
