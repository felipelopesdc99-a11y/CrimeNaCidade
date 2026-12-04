--[[
	SOCO — sem nenhuma arma na mão, o clique esquerdo dá um soco (no celular: botão 👊).
	Alterna as mãos, gasta um pouco de energia. O servidor confere o alcance e aplica o dano.
	PUNHOS: tecla 1 (ou o 1º espaço da barra de armas) guarda a arma e levanta a guarda (punhos na
	frente do rosto, todo mundo vê). Apertar 1 de novo abaixa a guarda. Socar também levanta a guarda.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)
local Movimento = require(script.Parent.Movimento)

local player = Players.LocalPlayer
local Socos = {}
local ultimo = 0
local mao = "Direita"

local function podeSocar(): boolean
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.SeatPart or personagem:FindFirstChildOfClass("Tool") then
		return false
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
	if not hum or hum.Health <= 0 or hum.SeatPart then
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
	ReplicatedStorage.Remotes.Socar:FireServer()
end

-- GOLPE com arma branca na mão (chamado pelo ArmasCliente): mesmo esquema do soco, com o tempo da arma
local ultimoGolpe = 0
function Socos.golpear(info)
	local personagem = player.Character
	local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if not info or not hum or hum.Health <= 0 or player:GetAttribute("UIAberta") or player:GetAttribute("Rolando") then
		return
	end
	if os.clock() - ultimoGolpe < info.cadencia or not Movimento.gastar(info.energia or 4) then
		return
	end
	ultimoGolpe = os.clock()
	personagem:SetAttribute("SocoMao", "Direita")
	personagem:SetAttribute("SocoEm", workspace:GetServerTimeNow())
	ReplicatedStorage.Remotes.Socar:FireServer()
end

function Socos.iniciar(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("Socar")
	remotes:WaitForChild("Guarda")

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

	if UserInputService.TouchEnabled then
		local botao = UI.botao({
			Size = UDim2.fromOffset(70, 70), Position = UDim2.new(1, -90, 1, -250),
			BackgroundColor3 = Color3.fromRGB(60, 60, 72), Text = "👊", Visible = false, Parent = gui,
		})
		botao.MouseButton1Click:Connect(Socos.socar)
		task.spawn(function()
			while true do
				local personagem = player.Character
				botao.Visible = personagem ~= nil and personagem:FindFirstChildOfClass("Tool") == nil
				task.wait(0.25)
			end
		end)
	end
end

return Socos
