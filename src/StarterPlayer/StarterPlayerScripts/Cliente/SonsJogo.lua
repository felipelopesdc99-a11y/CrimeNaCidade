--[[
	SONS DE RETORNO (Config.SonsJogo, 04/12/2026): levar dano, morrer e comprar.
	Tocam só para o próprio jogador (2D). Tiro, explosão, bandagem e blindagem são 3D e ficam nos seus sistemas.
	SonsJogo.tocar("compra") — chamado pela LojaUI quando a compra dá certo.
]]
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local player = Players.LocalPlayer
local SonsJogo = {}

local sons: { [string]: Sound } = {}

function SonsJogo.tocar(nome: string)
	local c = Config.SonsJogo[nome]
	if not c then
		return
	end
	local s = sons[nome]
	if not s then
		s = Instance.new("Sound")
		s.Name = "SomJogo_" .. nome
		s.SoundId = c.id
		s.Volume = c.volume
		s.Parent = SoundService
		sons[nome] = s
	end
	s.TimePosition = 0
	s:Play()
end

function SonsJogo.iniciar()
	local ultimoDano = 0
	local function aoPersonagem(personagem: Model)
		local hum = personagem:WaitForChild("Humanoid", 10) :: Humanoid?
		if not hum then
			return
		end
		local vidaAntes = hum.Health
		hum.HealthChanged:Connect(function(vida)
			local perdeu = vidaAntes - vida
			vidaAntes = vida
			local C = Config.SonsJogo.dano
			if vida > 0 and perdeu >= C.minimo and os.clock() - ultimoDano > C.espera then
				ultimoDano = os.clock()
				SonsJogo.tocar("dano")
			end
		end)
		hum.Died:Connect(function()
			SonsJogo.tocar("morte")
		end)
	end
	if player.Character then
		task.spawn(aoPersonagem, player.Character)
	end
	player.CharacterAdded:Connect(aoPersonagem)
end

return SonsJogo
