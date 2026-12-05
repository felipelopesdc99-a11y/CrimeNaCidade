--[[
	ASSENTOS (pedido do Felipe, 04/12/2026): "no restaurante e em outros lugares essas cadeiras ficam sentando quando
	passa perto, isso vai atrapalhar a jogabilidade, deixa sentar só nas casas".
	Todo `Seat` do Workspace fica desligado (Disabled = true: encostar não senta), menos os que estão dentro de
	`workspace.BairroNobre` (casas e mansões, montadas pelo Imoveis.lua). Banco de veículo é `VehicleSeat` (outra
	classe): não é mexido. Vale também para assentos que aparecem depois (DescendantAdded).
]]
local function podeSentar(assento: Seat): boolean
	local bairro = workspace:FindFirstChild("BairroNobre")
	return bairro ~= nil and assento:IsDescendantOf(bairro)
end

local function conferir(obj: Instance)
	if obj.ClassName == "Seat" then
		local seat = obj :: Seat
		local desligar = not podeSentar(seat)
		if seat.Disabled ~= desligar then
			seat.Disabled = desligar
		end
		if desligar and seat.Occupant then
			seat.Occupant.Sit = false
		end
	end
end

for _, obj in workspace:GetDescendants() do
	conferir(obj)
end
workspace.DescendantAdded:Connect(function(obj)
	if obj.ClassName == "Seat" then
		-- espera o objeto ir para o lugar final (pode ser criado antes de entrar na pasta do bairro)
		task.defer(conferir, obj)
	end
end)
