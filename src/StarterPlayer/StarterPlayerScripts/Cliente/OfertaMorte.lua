--[[
	OFERTA AO MORRER (pedido do Felipe, 04/12/2026: "pop-up quando morre apresentando um kit de armas barato para
	quem quiser comprar e ter chances no jogo").
	- Morreu (por outro jogador, se Config.OfertaMorte.soAbatido) → depois de `atraso` s aparece um cartão embaixo
	  da tela de morte com o kit (Config.LojaRobux, chave Config.OfertaMorte.produto): itens, preço em Robux, COMPRAR
	  e "Agora não". Continua na tela depois de renascer até `duracao` s, comprar ou fechar.
	- No máximo uma vez a cada `intervalo` s (não vira propaganda a cada morte).
	- Compra pelo mesmo remote da loja (LojaRobux "comprar"): no jogo publicado abre a janela da Roblox; no Studio,
	  com id 0, entrega de graça (teste). Sem id e fora do Studio a oferta não aparece.
	Iniciado pelo Combate.lua.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local C = UI.CORES
local ROBUX = utf8.char(0xE002) -- ícone do Robux nas fontes do Roblox
local OURO = Color3.fromRGB(255, 196, 60)

local OfertaMorte = {}

local function acharProduto()
	local cfg = Config.OfertaMorte
	for _, lista in { Config.LojaRobux.produtos, Config.LojaRobux.passes } do
		for _, item in lista or {} do
			if item.chave == cfg.produto then
				return item
			end
		end
	end
	return nil
end

-- "Glock e Cano Serrado RAROS" a partir da lista do kit
local function linhasDoKit(item): { string }
	local r = {}
	local raridade = item.raridade and Config.Raridades[item.raridade]
	local nomes = {}
	for _, arma in item.armas or {} do
		local info = Config.Armas[arma]
		table.insert(nomes, info and info.nome or arma)
	end
	if #nomes > 0 then
		table.insert(r, "🔫 " .. table.concat(nomes, " + ") .. (if raridade then " (" .. (raridade.nome or item.raridade) .. ")" else ""))
	end
	for tipo in item.protecao or {} do
		table.insert(r, "🦺 " .. tipo)
	end
	local mun = 0
	for _, pacotes in item.itens or {} do
		mun += pacotes
	end
	if mun > 0 then
		table.insert(r, ("📦 %d pacotes de munição"):format(mun))
	end
	return r
end

function OfertaMorte.iniciar()
	local cfg = Config.OfertaMorte
	local item = cfg and acharProduto()
	if not item then
		return
	end
	if (not item.id or item.id <= 0) and not RunService:IsStudio() then
		return -- produto ainda não criado no Creator Hub: sem oferta
	end
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("LojaRobux") :: RemoteFunction

	local tela = Instance.new("ScreenGui")
	tela.Name = "OfertaMorte"
	tela.IgnoreGuiInset = true
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 55 -- por cima da tela de morte (50)
	tela.Enabled = false
	tela.Parent = player:WaitForChild("PlayerGui")

	local cartao = UI.painel({
		Size = UDim2.fromOffset(440, 150), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -104), Parent = tela,
	})
	UI.borda(cartao, OURO, 0.15, 2)
	local selo = UI.texto({
		Size = UDim2.fromOffset(150, 22), Position = UDim2.fromOffset(14, -11), BackgroundTransparency = 0, BackgroundColor3 = OURO,
		Text = "OFERTA", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(30, 20, 0), Parent = cartao,
	})
	UI.cantos(selo, 6)
	UI.texto({ Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(14, 22), Text = item.emoji or "🎒", Parent = cartao })
	UI.texto({
		Size = UDim2.new(1, -110, 0, 26), Position = UDim2.fromOffset(96, 18), Text = "VOLTE MAIS FORTE: " .. string.upper(item.nome),
		Font = Enum.Font.GothamBlack, TextColor3 = OURO, TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao,
	})
	local linhas = linhasDoKit(item)
	UI.texto({
		Size = UDim2.new(1, -110, 0, 54), Position = UDim2.fromOffset(96, 46), Text = table.concat(linhas, "\n"), TextScaled = false,
		TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = C.texto, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Parent = cartao,
	})
	local comprar = UI.botao({
		Size = UDim2.fromOffset(200, 36), Position = UDim2.new(1, -214, 1, -46), BackgroundColor3 = C.verde,
		Text = "COMPRAR · " .. ROBUX .. " " .. tostring(item.robux), Font = Enum.Font.GothamBlack, Parent = cartao,
	})
	local depois = UI.botao({
		Size = UDim2.fromOffset(120, 36), Position = UDim2.new(1, -344, 1, -46), BackgroundColor3 = C.linha,
		Text = "Agora não", TextColor3 = C.cinza, Parent = cartao,
	})
	local tempo = UI.novo("Frame", {
		Size = UDim2.new(1, -16, 0, 3), Position = UDim2.new(0, 8, 1, -6), BackgroundColor3 = OURO, BorderSizePixel = 0, Parent = cartao,
	})

	local ultima = -math.huge -- os.clock da última oferta
	local abertaEm = nil
	local ultimaMorte = nil -- os.clock do remote "Morte" (morto por outro jogador)
	local ocupado = false

	local function fechar()
		tela.Enabled = false
		abertaEm = nil
	end

	local function abrir()
		ultima = os.clock()
		abertaEm = os.clock()
		comprar.Text = "COMPRAR · " .. ROBUX .. " " .. tostring(item.robux)
		cartao.Position = UDim2.new(0.5, 0, 1, 200)
		tela.Enabled = true
		TweenService:Create(cartao, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 1, -104),
		}):Play()
	end

	remotes:WaitForChild("Morte").OnClientEvent:Connect(function(dados)
		if typeof(dados) == "table" then
			ultimaMorte = os.clock()
		end
	end)

	local function aoMorrer()
		local morreuEm = os.clock()
		task.wait(cfg.atraso or 1)
		if tela.Enabled or os.clock() - ultima < (cfg.intervalo or 600) then
			return
		end
		if cfg.soAbatido and not (ultimaMorte and ultimaMorte > morreuEm - 3) then
			return -- caiu, afogou etc.: sem oferta
		end
		abrir()
	end

	local function ligar(personagem: Model)
		local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(aoMorrer)
		end
	end
	if player.Character then
		task.spawn(ligar, player.Character)
	end
	player.CharacterAdded:Connect(ligar)

	depois.MouseButton1Click:Connect(fechar)
	comprar.MouseButton1Click:Connect(function()
		if ocupado then
			return
		end
		ocupado = true
		comprar.Text = "..."
		local ok, certo, msg = pcall(function()
			return remote:InvokeServer("comprar", item.chave)
		end)
		ocupado = false
		if ok and certo then
			fechar() -- a janela da Roblox (ou o aviso do teste) cuida do resto
		else
			comprar.Text = tostring(if ok then msg or "Tente de novo" else "Tente de novo")
			task.delay(2, function()
				if tela.Enabled then
					comprar.Text = "COMPRAR · " .. ROBUX .. " " .. tostring(item.robux)
				end
			end)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if abertaEm then
			local falta = (cfg.duracao or 20) - (os.clock() - abertaEm)
			tempo.Size = UDim2.new(math.clamp(falta / (cfg.duracao or 20), 0, 1), -16, 0, 3)
			if falta <= 0 then
				fechar()
			end
		end
	end)
end

return OfertaMorte
