--[[
	DESEMPENHO (05/12/2026, pedido do Felipe: "deixar o jogo leve" — a maioria dos jogadores está no celular).
	Sombra de luz (PointLight/SpotLight/SurfaceLight com Shadows) é a parte mais pesada da iluminação: o jogo tinha
	164 (Bairro Nobre 60, lugares abertos 53, posto 22...). Aqui TODA luz que existe ou que aparecer no workspace fica
	sem sombra (Config.Desempenho.sombrasLuzes). A sombra do sol (Lighting.GlobalShadows) continua.
	O resto (luzes e fios só perto de você, modo leve no celular) fica no cliente: Cliente/Desempenho.lua.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

if Config.Desempenho.sombrasLuzes == false then
	local function semSombra(d: Instance)
		if d:IsA("Light") and d.Shadows then
			d.Shadows = false
		end
	end
	workspace.DescendantAdded:Connect(semSombra)
	for _, d in workspace:GetDescendants() do
		semSombra(d)
	end
end
