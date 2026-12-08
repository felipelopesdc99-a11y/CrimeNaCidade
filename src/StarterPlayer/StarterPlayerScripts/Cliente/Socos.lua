--[[
	SOCO — sem nenhuma arma na mão, o clique esquerdo dá um soco (no celular: botão 👊).
	Alterna as mãos, gasta um pouco de energia. O servidor confere o alcance e aplica o dano.
	PUNHOS: tecla 1 (ou o 1º espaço da barra de armas) guarda a arma e levanta a guarda (punhos na
	frente do rosto, todo mundo vê). Apertar 1 de novo abaixa a guarda. Socar também levanta a guarda.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GolpeBranco = require(ReplicatedStorage:WaitForChild("GolpeBranco"))
local UI = require(script.Parent.UI)
local Movimento = require(script.Parent.Movimento)
local Camera = require(script.Parent.Camera)

local player = Players.LocalPlayer
local Socos = {}
local ultimo = 0
local mao = "Direita"

-- TRANCO da câmera: sobe rápido e volta sozinho (não muda a mira de verdade no fim)
local alvoV, alvoH = 0, 0 -- para onde o tranco puxa (cai para zero)
local atualV, atualH = 0, 0 -- quanto já foi aplicado na câmera
local function tranco(cima: number, lado: number)
	alvoV += math.rad(cima)
	alvoH += math.rad(lado)
end

local function podeSocar(): boolean
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.SeatPart or personagem:FindFirstChildOfClass("Tool") or personagem:GetAttribute("Caido") or personagem:GetAttribute("Finalizando") then
		return false -- (caído ou finalizando alguém: Config.Caido)
	end
	if player:GetAttribute("UIAberta") or player:GetAttribute("Rolando") then
		return false
	end
	return os.clock() - ultimo >= Config.Soco.intervalo
end

-- PUNHOS: guarda levantada (atributo "Guarda" no personagem; o servidor repete para os outros verem)
function Socos.guarda(): boolean
	local personagem = player.Character
	return personagem ~= nil and personagem:GetAttribute("Guarda") == true
end

function Socos.definirGuarda(ligada: boolean)
	local personagem = player.Character
	if not personagem or Socos.guarda() == ligada then
		return
	end
	personagem:SetAttribute("Guarda", ligada)
	ReplicatedStorage.Remotes.Guarda:FireServer(ligada)
end

-- tecla 1: guarda a arma e levanta os punhos; de punhos levantados, abaixa
function Socos.alternarPunhos()
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.SeatPart or personagem:GetAttribute("Caido") or personagem:GetAttribute("Finalizando") then
		return
	end
	if personagem:FindFirstChildOfClass("Tool") then
		hum:UnequipTools()
		Socos.definirGuarda(true)
	else
		Socos.definirGuarda(not Socos.guarda())
	end
end

function Socos.socar()
	if not podeSocar() or not Movimento.gastar(Config.Soco.custoEnergia) then
		return
	end
	ultimo = os.clock()
	Socos.definirGuarda(true)
	-- mostra o soco na hora para mim; o servidor repete para os outros verem
	mao = if mao == "Direita" then "Esquerda" else "Direita"
	local personagem = player.Character
	personagem:SetAttribute("SocoMao", mao)
	personagem:SetAttribute("SocoEm", workspace:GetServerTimeNow())
	ReplicatedStorage.Remotes.Socar:FireServer(mao)
	local T = Config.Soco.tranco
	tranco(T.cima, T.lado * (if mao == "Direita" then -1 else 1))
end

-- GOLPE com arma branca na mão (chamado pelo ArmasCliente): mesmo esquema do soco, com o tempo da arma.
-- O movimento é o da arma (Config.GolpesBrancos, GolpeBranco.lua) e as variantes se alternam a cada golpe
-- (faca: estocada / corte; katana: descendo / subindo...). O dano só sai no momento do impacto (servidor).
local ultimoGolpe = 0
local golpeN = 0
function Socos.golpear(info)
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not info or not hum or hum.Health <= 0 or player:GetAttribute("UIAberta") or player:GetAttribute("Rolando") or personagem:GetAttribute("Caido") or personagem:GetAttribute("Finalizando") then
		return
	end
	local tool = personagem:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Quebrada") then
		if os.clock() - ultimoGolpe > 1 then
			ultimoGolpe = os.clock()
			ReplicatedStorage.Remotes.Socar:FireServer(1) -- o servidor só avisa que está quebrada (Durabilidade)
		end
		return
	end
	if os.clock() - ultimoGolpe < info.cadencia or not Movimento.gastar(info.energia or 4) then
		return
	end
	ultimoGolpe = os.clock()
	golpeN += 1
	local _, var = GolpeBranco.variante(info, golpeN)
	personagem:SetAttribute("SocoMao", "Direita")
	personagem:SetAttribute("GolpeVar", var)
	personagem:SetAttribute("SocoEm", workspace:GetServerTimeNow())
	ReplicatedStorage.Remotes.Socar:FireServer(var)
	-- tranco da câmera no momento do impacto (mais forte nas armas pesadas)
	local _, tImpacto = GolpeBranco.tempos(info, var)
	local estilo = GolpeBranco.estilo(info)
	local forca = if estilo and estilo.peso == "pesado" then 1.6 elseif estilo and estilo.peso == "leve" then 0.6 else 1
	task.delay(tImpacto, function()
		tranco(-Config.Soco.tranco.cima * forca, -Config.Soco.tranco.lado * forca)
	end)
end

-- vento do golpe de arma branca: toca logo antes do impacto, mais grave nas armas pesadas
local function ventoBranco(personagem: Model, tool: Tool)
	local raiz = personagem:FindFirstChild("HumanoidRootPart")
	local info = Config.Armas[tool:GetAttribute("Arma") or ""]
	local estilo = GolpeBranco.estilo(info)
	if not raiz or not estilo then
		return
	end
	local var = personagem:GetAttribute("GolpeVar")
	local _, tImpacto = GolpeBranco.tempos(info, var)
	local nome = if estilo.peso == "medio" and info.acerto == "lamina" then "medioLamina" else estilo.peso
	local V = Config.GolpesBrancos.vento[nome] or Config.GolpesBrancos.vento.medio
	task.delay(math.max(0, tImpacto - 0.12), function()
		if not raiz.Parent then
			return
		end
		local som = Instance.new("Sound")
		som.SoundId, som.Volume, som.PlaybackSpeed = V.id, V.volume, V.tom * (0.92 + math.random() * 0.16)
		som.RollOffMaxDistance = 55
		som.Parent = raiz
		som:Play()
		som.Ended:Once(function()
			som:Destroy()
		end)
	end)
end

-- vento do soco: toca em quem soca (eu e os outros), quando o "SocoEm" do boneco muda
local ultimoVento = setmetatable({}, { __mode = "k" })
local function vento(personagem: Model)
	local raiz = personagem:FindFirstChild("HumanoidRootPart")
	local em = personagem:GetAttribute("SocoEm")
	if not raiz or not em or (ultimoVento[personagem] and math.abs(em - ultimoVento[personagem]) < 0.3) then
		return -- o meu soco chega duas vezes (o meu e o repetido pelo servidor): só um vento
	end
	ultimoVento[personagem] = em
	local V = Config.Soco.somVento
	local som = Instance.new("Sound")
	som.SoundId, som.Volume, som.PlaybackSpeed = V.id, V.volume, V.tom * (0.9 + math.random() * 0.2)
	som.RollOffMaxDistance = 50
	som.Parent = raiz
	som:Play()
	som.Ended:Once(function()
		som:Destroy()
	end)
end

function Socos.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("Socar")
	remotes:WaitForChild("Guarda")

	-- vento de todos os socos (de mãos vazias)
	local function vigiar(p: Player)
		local function aoBoneco(personagem: Model)
			personagem:GetAttributeChangedSignal("SocoEm"):Connect(function()
				local tool = personagem:FindFirstChildOfClass("Tool")
				if tool == nil then
					vento(personagem)
				elseif tool:GetAttribute("Branca") then
					-- o meu golpe chega duas vezes (o meu e o repetido pelo servidor): só um vento
					local em = personagem:GetAttribute("SocoEm")
					if em and not (ultimoVento[personagem] and math.abs(em - ultimoVento[personagem]) < 0.3) then
						ultimoVento[personagem] = em
						ventoBranco(personagem, tool)
					end
				end
			end)
		end
		p.CharacterAdded:Connect(aoBoneco)
		if p.Character then
			aoBoneco(p.Character)
		end
	end
	Players.PlayerAdded:Connect(vigiar)
	for _, p in Players:GetPlayers() do
		vigiar(p)
	end

	-- acertou um soco: tranco mais forte
	remotes:WaitForChild("Acerto").OnClientEvent:Connect(function()
		local personagem = player.Character
		if personagem and personagem:FindFirstChildOfClass("Tool") == nil then
			tranco(Config.Soco.tranco.acerto, 0)
		end
	end)

	-- tranco da câmera: aplica só a diferença a cada quadro
	RunService.RenderStepped:Connect(function(dt)
		alvoV *= math.exp(-dt * 14)
		alvoH *= math.exp(-dt * 14)
		local k = 1 - math.exp(-dt * 45)
		local novoV, novoH = atualV + (alvoV - atualV) * k, atualH + (alvoH - atualH) * k
		Camera.girar(novoV - atualV, novoH - atualH)
		atualV, atualH = novoV, novoH
	end)

	-- pegou uma arma ou sentou (carro, cadeira): a guarda abaixa
	local function aoPersonagem(personagem: Model)
		personagem.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				Socos.definirGuarda(false)
			end
		end)
		local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
				if hum.SeatPart then
					Socos.definirGuarda(false)
				end
			end)
		end
	end
	player.CharacterAdded:Connect(aoPersonagem)
	if player.Character then
		task.spawn(aoPersonagem, player.Character)
	end

	UserInputService.InputBegan:Connect(function(input, processado)
		if processado then
			return -- clicou em algum botão da tela
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			Socos.socar()
		end
	end)

	-- celular: o botão de ação do ControlesToque.lua vira 👊 sem arma na mão e chama Socos.socar
end

return Socos
