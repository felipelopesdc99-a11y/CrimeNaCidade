--[[
	DESEMPENHO NO CLIENTE (05/12/2026, Felipe: "deixar o jogo leve"; números em Config.Desempenho).
	- Luzes FIXAS (toda luz do workspace presa numa peça ancorada: cidade, lugares do jogo, casas...): só ficam acesas
	  a até `raioLuzes` da câmera. As de poste (tag "LuzNoite") seguem também o horário (Config.Ruas.luzLigaAntes/Depois);
	  as outras ficam como o servidor deixou (se o servidor ligar/desligar uma, a gente acompanha). Luz de arma, carro e
	  boneco (peça solta) não entra. Antes, de noite, ~600 luzes ficavam acesas ao mesmo tempo na cidade inteira.
	- Fios (Beam) do cenário (pastas em Config.Desempenho.pastas): só aparecem a até `raioFios`.
	- MODO LEVE (tela de toque, ou "Qualidade gráfica" do Roblox em `qualidadeLeve` ou menos): sem Bloom e letreiros
	  (SurfaceGui) só a até `distanciaLetreiros`.
	Tudo só no SEU jogo (mudança local, não vai para o servidor nem para os outros).
]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UI = require(script.Parent.UI)

local D = Config.Desempenho
local Desempenho = {}

local luzes = {} -- [Light] = { base = Enabled de quando apareceu, noite = é de poste }
local fios = {} -- [Beam] = Enabled de quando apareceu
local letreiros = {} -- [SurfaceGui] = MaxDistance original

local function posicao(obj: Instance): Vector3?
	local pai = obj.Parent
	if pai and pai:IsA("BasePart") then
		return pai.Position
	elseif pai and pai:IsA("Attachment") then
		return pai.WorldPosition
	end
	return nil
end

local function pecaDa(obj: Instance): BasePart?
	local pai = obj.Parent
	if pai and pai:IsA("Attachment") then
		pai = pai.Parent
	end
	return if pai and pai:IsA("BasePart") then pai else nil
end

local function registrarLuz(d: Instance)
	if not d:IsA("Light") or luzes[d] ~= nil then
		return
	end
	local peca = pecaDa(d)
	if not peca or not peca.Anchored then
		return -- arma, carro, boneco: luz que anda fica como está
	end
	local info = { base = d.Enabled, noite = d:HasTag("LuzNoite"), nosso = d.Enabled }
	luzes[d] = info
	-- o servidor mudou (ex.: alarme, loja que acende): vira a nova base
	d:GetPropertyChangedSignal("Enabled"):Connect(function()
		if d.Enabled ~= info.nosso then
			info.base = d.Enabled
			info.nosso = d.Enabled
		end
	end)
end

local function registrar(d: Instance)
	if d:IsA("Beam") then
		if fios[d] == nil then
			fios[d] = d.Enabled
		end
	end
end

local function registrarLetreiro(d: Instance)
	if d:IsA("SurfaceGui") and letreiros[d] == nil then
		letreiros[d] = d.MaxDistance
	end
end

function Desempenho.leve(): boolean
	if UI.toque() then
		return true
	end
	local ok, nivel = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return ok and nivel > 0 and nivel <= D.qualidadeLeve
end

function Desempenho.iniciar()
	for _, nome in D.pastas do
		task.spawn(function()
			local pasta = workspace:WaitForChild(nome, 120)
			if not pasta then
				return
			end
			pasta.DescendantAdded:Connect(registrar)
			for _, d in pasta:GetDescendants() do
				registrar(d)
			end
		end)
	end
	workspace.DescendantAdded:Connect(function(d)
		registrarLetreiro(d)
		if d:IsA("Light") then
			task.defer(registrarLuz, d) -- espera a peça chegar ancorada
		end
	end)
	for _, d in workspace:GetDescendants() do
		registrarLetreiro(d)
		registrarLuz(d)
	end

	local camera = workspace.CurrentCamera
	local leveAntes: boolean? = nil
	while true do
		task.wait(D.intervalo)
		camera = workspace.CurrentCamera
		local olho = camera.CFrame.Position
		local h = Lighting.ClockTime
		local noite = h < Config.Ruas.luzLigaAntes or h > Config.Ruas.luzLigaDepois
		local r2, f2 = D.raioLuzes * D.raioLuzes, D.raioFios * D.raioFios

		for luz, info in luzes do
			if not luz.Parent then
				luzes[luz] = nil
				continue
			end
			local p = posicao(luz)
			local perto = p ~= nil and (p - olho):Dot(p - olho) <= r2
			local quer = (if info.noite then noite else info.base) and perto
			if luz.Enabled ~= quer then
				info.nosso = quer
				luz.Enabled = quer
			end
		end
		for fio, base in fios do
			if not fio.Parent then
				fios[fio] = nil
				continue
			end
			local a = fio.Attachment0
			local p = a and a.WorldPosition
			local quer = base and p ~= nil and (p - olho):Dot(p - olho) <= f2
			if fio.Enabled ~= quer then
				fio.Enabled = quer
			end
		end

		-- modo leve (confere de novo de vez em quando: o jogador pode mudar o gráfico)
		local leve = Desempenho.leve()
		if leve ~= leveAntes then
			leveAntes = leve
			local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
			if bloom then
				bloom.Enabled = not leve
			end
		end
		for gui, original in letreiros do
			if not gui.Parent then
				letreiros[gui] = nil
				continue
			end
			local alvo = if leve and (original == 0 or original > D.distanciaLetreiros) then D.distanciaLetreiros else original
			if gui.MaxDistance ~= alvo then
				gui.MaxDistance = alvo
			end
		end
	end
end

return Desempenho
