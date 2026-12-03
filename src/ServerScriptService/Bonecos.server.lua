-- Bonecos de treino para testar armas sozinho (pode apagar este script quando lançar o jogo)
local Players = game:GetService("Players")

local POSICOES = {
	-- atrás da loja de armas (o posto cresceu e ocupou o lugar antigo, 03/12/2026)
	Vector3.new(115, 0, -70),
	Vector3.new(125, 0, -70),
	Vector3.new(135, 0, -70),
}

local function criarBoneco(pos: Vector3)
	local ok, boneco = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not boneco then
		warn("[Bonecos] Não consegui criar boneco:", boneco)
		return
	end
	boneco.Name = "Boneco de treino"
	local hum = boneco:FindFirstChildOfClass("Humanoid")
	local raiz = boneco:FindFirstChild("HumanoidRootPart")
	if raiz then
		raiz.Anchored = true
	end
	boneco.Parent = workspace
	boneco:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.rad(180), 0))
	if hum then
		hum.Died:Connect(function()
			task.wait(3)
			boneco:Destroy()
			criarBoneco(pos)
		end)
	end
end

for _, pos in POSICOES do
	task.spawn(criarBoneco, pos)
end
