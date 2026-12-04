--[[
	ITENS NO MUNDO
	- Morreu: tudo que carregava (dinheiro sujo, armas, munição, itens) cai no chão numa mochila.
	  Qualquer um pode pegar com E. Some depois de Config.Saque.duracao segundos.
	- Inventário (tecla I): "Usar" (comida, energético) e "Largar" (cai no chão do seu lado).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ServerScriptService.Servicos.Remotes)
local Estado = require(ServerScriptService.Servicos.Estado)
local Inventario = require(ServerScriptService.Servicos.Inventario)
local Personagem = require(ServerScriptService.Servicos.Personagem)
local Armas = require(ServerScriptService.Sistemas.Armas)

local Itens = {}
local conteudos = {} -- [peça da mochila] = { sujo, itens, armas, raridades = { [id] = "raro" } }

-- " [Raro]" depois do nome (comum não mostra)
local function etiquetaRaridade(r: string?): string
	local info = r and r ~= "comum" and Config.Raridades[r]
	return if info then " [" .. info.nome .. "]" else ""
end

local function vazio(c): boolean
	return c.sujo <= 0 and next(c.itens) == nil and #c.armas == 0
end

local function descrever(c): string
	local partes = {}
	if c.sujo > 0 then
		table.insert(partes, ("$%d sujo"):format(c.sujo))
	end
	for id, n in c.itens do
		table.insert(partes, ("%s %s x%d"):format(Config.Itens[id].emoji, Config.Itens[id].nome, n))
	end
	for _, nome in c.armas do
		local info = Config.Armas[nome]
		table.insert(partes, "🔫 " .. (info and info.nome or nome) .. etiquetaRaridade(c.raridades and c.raridades[nome]))
	end
	return table.concat(partes, ", ")
end

function Itens.criarSaque(posicao: Vector3, c)
	if vazio(c) then
		return
	end
	-- procura o chão embaixo de onde a pessoa estava
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filtro = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filtro, p.Character)
		end
	end
	params.FilterDescendantsInstances = filtro
	local chao = workspace:Raycast(posicao + Vector3.new(0, 2, 0), Vector3.new(0, -50, 0), params)
	local y = if chao then chao.Position.Y else posicao.Y - 3

	local mochila = Instance.new("Part")
	mochila.Name = "Saque"
	mochila.Size = Vector3.new(2, 1.6, 1.4)
	mochila.Position = Vector3.new(posicao.X, y + 0.8, posicao.Z)
	mochila.Anchored = true
	mochila.CanCollide = false
	mochila.Color = Color3.fromRGB(120, 80, 40)
	mochila.Material = Enum.Material.Fabric
	mochila.Parent = workspace

	local marca = Instance.new("BillboardGui")
	marca.Size = UDim2.fromOffset(120, 30)
	marca.StudsOffset = Vector3.new(0, 2.2, 0)
	marca.AlwaysOnTop = true
	marca.MaxDistance = 80
	marca.Parent = mochila
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = "🎒 SAQUE"
	texto.TextScaled = true
	texto.Font = Enum.Font.GothamBlack
	texto.TextColor3 = Color3.fromRGB(255, 210, 80)
	texto.TextStrokeTransparency = 0.3
	texto.Parent = marca

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pegar saque"
	prompt.ObjectText = "Mochila no chão"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = mochila

	conteudos[mochila] = c

	prompt.Triggered:Connect(function(player)
		local cont = conteudos[mochila]
		if not cont or Estado.time(player) ~= "Ladroes" then
			return
		end
		local pegou = {}
		-- dinheiro sujo: até encher a bolsa
		local espaco = Personagem.maxBolsa(player) - Estado.getBolsa(player)
		local dinheiro = math.min(espaco, cont.sujo)
		if dinheiro > 0 then
			Estado.setBolsa(player, Estado.getBolsa(player) + dinheiro)
			cont.sujo -= dinheiro
			table.insert(pegou, ("$%d"):format(dinheiro))
		end
		-- itens: tudo
		local rars = cont.raridades or {}
		for id, n in cont.itens do
			Inventario.adicionar(player, id, n, rars[id])
			table.insert(pegou, ("%s x%d%s"):format(Config.Itens[id].nome, n, etiquetaRaridade(rars[id])))
		end
		cont.itens = {}
		-- armas: as que ainda não tem; repetida só se for de raridade MELHOR (fica com a melhor)
		local sobrou = {}
		for _, nome in cont.armas do
			local nomeArma = (Config.Armas[nome] and Config.Armas[nome].nome or nome) .. etiquetaRaridade(rars[nome])
			if Inventario.temArma(player, nome) then
				local _, melhorou = Inventario.definirRaridade(player, nome, rars[nome])
				if melhorou then
					Armas.recriarArma(player, nome) -- a ferramenta na mão passa a ter a raridade nova
					table.insert(pegou, nomeArma)
				else
					table.insert(sobrou, nome)
				end
			elseif Inventario.adicionarArma(player, nome, rars[nome]) then
				Armas.darArma(player, nome)
				table.insert(pegou, nomeArma)
			else
				table.insert(sobrou, nome)
			end
		end
		cont.armas = sobrou

		if #pegou > 0 then
			Remotes.notificar(player, "🎒 Pegou: " .. table.concat(pegou, ", "), Remotes.Cores.Amarelo)
		else
			Remotes.notificar(player, "Nada aqui cabe em você (bolsa cheia ou armas repetidas).", Remotes.Cores.Vermelho)
		end
		if vazio(cont) then
			conteudos[mochila] = nil
			mochila:Destroy()
		else
			prompt.ObjectText = "Ainda tem: " .. descrever(cont)
		end
	end)

	task.delay(Config.Saque.duracao, function()
		conteudos[mochila] = nil
		if mochila.Parent then
			mochila:Destroy()
		end
	end)
end

-- INVENTÁRIO PROTEGIDO (produto de Robux, LojaRobux.lua): até o atributo InventarioProtegidoAte (os.time),
-- morrer não derruba armas, munição, itens, colete nem capacete. O dinheiro SUJO cai do mesmo jeito.
function Itens.protegido(player: Player): boolean
	return (player:GetAttribute("InventarioProtegidoAte") or 0) > os.time()
end

-- Chamado quando o jogador morre: tudo que carregava vira saque no chão
function Itens.aoMorrer(player: Player, posicao: Vector3?)
	local sujo = Estado.getBolsa(player)
	if Itens.protegido(player) then
		Estado.limpar(player)
		if posicao and sujo > 0 then
			Itens.criarSaque(posicao, { sujo = sujo, itens = {}, armas = {} })
		end
		Remotes.notificar(player, "🛡 Inventário protegido: você não perdeu armas nem itens" .. (if sujo > 0 then " (o dinheiro sujo caiu)." else "."), Remotes.Cores.Verde)
		return
	end
	local inv = Inventario.esvaziar(player)
	Estado.limpar(player)
	-- armas que não caem (exclusivas de Robux) voltam para o dono
	local caem = {}
	for _, nome in inv.armas do
		local info = Config.Armas[nome]
		if info and info.naoCai then
			Inventario.adicionarArma(player, nome, inv.raridades and inv.raridades[nome])
		else
			table.insert(caem, nome)
		end
	end
	if posicao then
		Itens.criarSaque(posicao, { sujo = sujo, itens = inv.itens, armas = caem, raridades = inv.raridades })
	end
	if sujo > 0 or next(inv.itens) or #caem > 0 then
		Remotes.notificar(player, "Você morreu e deixou tudo que carregava no chão. Só o banco está seguro.", Remotes.Cores.Vermelho)
	end
end

local function posicaoDe(player: Player): Vector3?
	local raiz = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz.Position + raiz.CFrame.LookVector * 3) or nil
end

function Itens.iniciar()
	Remotes.InventarioAcao.OnServerEvent:Connect(function(player, acao, tipo, id)
		if typeof(acao) ~= "string" or typeof(tipo) ~= "string" or typeof(id) ~= "string" then
			return
		end
		local personagem = player.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end

		if acao == "usar" and tipo == "item" then
			local info = Config.Itens[id]
			if not info or info.tipo ~= "consumivel" or Inventario.tirar(player, id, 1) < 1 then
				return
			end
			if info.cura then
				hum.Health = math.min(hum.MaxHealth, hum.Health + info.cura)
				Remotes.notificar(player, ("%s +%d de vida"):format(info.emoji, info.cura), Remotes.Cores.Verde)
			end
			if info.energia then
				Remotes.Energia:FireClient(player)
				Remotes.notificar(player, info.emoji .. " Energia cheia!", Remotes.Cores.Amarelo)
			end
		elseif acao == "pegar" and tipo == "arma" then
			-- botão Pegar do celular quando a arma está na mochila mas sem a ferramenta (ex.: AK Dourada da loja de Robux)
			if Config.Armas[id] and Inventario.temArma(player, id) then
				Armas.darArma(player, id)
				local t = player.Backpack:FindFirstChild(id)
				if t then
					hum:EquipTool(t)
				end
			end
		elseif acao == "largar" then
			local pos = posicaoDe(player)
			if not pos then
				return
			end
			if tipo == "item" and Config.Itens[id] then
				local rar = Inventario.raridade(player, id) -- antes de tirar (acabou = a raridade some)
				local n = Inventario.tirar(player, id, math.huge)
				if n > 0 then
					Itens.criarSaque(pos, { sujo = 0, itens = { [id] = n }, armas = {}, raridades = { [id] = rar } })
				end
			elseif tipo == "arma" and Config.Armas[id] and Config.Armas[id].naoCai then
				Remotes.notificar(player, "Essa arma é exclusiva: não dá para largar.", Remotes.Cores.Amarelo)
			elseif tipo == "arma" and Config.Armas[id] and Inventario.temArma(player, id) then
				local rar = Inventario.raridade(player, id)
				Inventario.removerArma(player, id)
				Armas.tirarFerramenta(player, id)
				Itens.criarSaque(pos, { sujo = 0, itens = {}, armas = { id }, raridades = { [id] = rar } })
			elseif tipo == "sujo" then
				local sujo = Estado.getBolsa(player)
				if sujo > 0 then
					Estado.setBolsa(player, 0)
					Itens.criarSaque(pos, { sujo = sujo, itens = {}, armas = {} })
				end
			end
		end
	end)
end

return Itens
