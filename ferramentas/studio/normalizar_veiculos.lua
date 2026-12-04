-- Normaliza os modelos de veículo importados da Creator Store (rodar no execute_luau, modo Edição).
-- Para cada modelo em ServerStorage.ImportCarros:
--   1. bancos visíveis viram Part comum (os bancos são apagados no jogo); invisíveis somem
--   2. rodas: cada roda de referência (FL/FR/RL/RR do chassi) vira um Model "wheel_XX" com as peças
--      visíveis que estão dentro dela (o Veiculos.lua solda esse grupo na roda física, que gira)
--   3. apaga scripts, sons, juntas, forças, efeitos, GUIs, valores, câmeras e peças invisíveis
--   4. gira o modelo para a FRENTE ficar no −Z e zera o pivô (o Veiculos.lua usa giro = 0)
-- FRENTE: pelas rodas (frente − trás) ou, sem rodas, pelo ângulo manual em GIRO_MANUAL (graus, em volta de Y)
local ImportCarros = game.ServerStorage.ImportCarros

local GIRO_MANUAL = _G.GIRO_MANUAL or {}

local LIXO = {
	"LuaSourceContainer", "Sound", "JointInstance", "WeldConstraint", "NoCollisionConstraint", "Constraint",
	"BodyMover", "Humanoid", "ProximityPrompt", "ClickDetector", "Camera", "ValueBase", "BindableEvent",
	"BindableFunction", "RemoteEvent", "RemoteFunction", "ParticleEmitter", "Smoke", "Fire", "Sparkles",
	"Trail", "Beam", "PostEffect", "SunRaysEffect", "ScreenGui", "BillboardGui", "Animation",
	"AnimationController", "Animator", "Tool", "Configuration", "ForceField", "Explosion", "Highlight",
}

local function ehLixo(d: Instance): boolean
	for _, c in LIXO do
		if d:IsA(c) then
			return true
		end
	end
	return false
end

local function visivel(p: BasePart): boolean
	return p.Transparency < 0.95
end

-- referências de roda: Part/Model chamada FL/FR/RL/RR (A-Chassis: Wheels.FL ...) ou Suspension<XX>.Wheel
local function referenciasDeRoda(m: Model)
	local refs = {}
	for _, d in m:GetDescendants() do
		local nome = d.Name
		if d:IsA("BasePart") and (nome == "FL" or nome == "FR" or nome == "RL" or nome == "RR") and not refs[nome] then
			refs[nome] = d
		elseif d:IsA("BasePart") and nome == "Wheel" and d.Parent and d.Parent.Name:match("^Suspension(%u%u)$") then
			local k = d.Parent.Name:match("^Suspension(%u%u)$")
			if not refs[k] then
				refs[k] = d
			end
		end
	end
	if refs.FL and refs.FR and refs.RL and refs.RR then
		return refs
	end
	return nil
end

local function normalizar(m: Model)
	local log = {}
	-- 1. bancos
	for _, d in m:GetDescendants() do
		if d:IsA("Seat") or d:IsA("VehicleSeat") then
			if visivel(d) then
				local p = Instance.new("Part")
				p.Name = "Assento"
				p.Size, p.CFrame, p.Color, p.Material = d.Size, d.CFrame, d.Color, d.Material
				p.Transparency, p.Reflectance, p.CastShadow = d.Transparency, d.Reflectance, d.CastShadow
				p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				for _, c in d:GetChildren() do
					c.Parent = p
				end
				p.Parent = d.Parent
			end
			d:Destroy()
		end
	end

	-- frente pelas rodas (antes de mexer nelas)
	local refs = referenciasDeRoda(m)
	local frente = nil
	if refs then
		local f = (refs.FL.Position + refs.FR.Position) / 2 - (refs.RL.Position + refs.RR.Position) / 2
		frente = Vector3.new(f.X, 0, f.Z).Unit
	end

	-- 2. grupos de roda
	local grupos = {}
	if refs then
		for k, ref in refs do
			local g = Instance.new("Model")
			g.Name = "wheel_" .. k
			grupos[k] = g
		end
		local usadas = {}
		for k, ref in refs do
			local lado = math.max(ref.Size.X, ref.Size.Y, ref.Size.Z)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and visivel(p) and not usadas[p] then
					local loc = ref.CFrame:PointToObjectSpace(p.Position)
					local t = math.max(p.Size.X, p.Size.Y, p.Size.Z)
					if loc.Magnitude <= lado * 0.62 and t <= lado * 1.35 then
						usadas[p] = k
					end
				end
			end
		end
		for p, k in usadas do
			for _, c in p:GetChildren() do
				if c:IsA("BasePart") and not usadas[c] then
					c.Parent = p.Parent -- filho que não é roda não vai junto
				end
			end
			p.Parent = grupos[k]
		end
		for k, g in grupos do
			local n = #g:GetChildren()
			table.insert(log, k .. "=" .. n)
			g.Parent = m
		end
	end

	-- 3. lixo e peças invisíveis
	for _, d in m:GetDescendants() do
		if d.Parent and ehLixo(d) then
			d:Destroy()
		end
	end
	for _, d in m:GetDescendants() do
		if d.Parent and d:IsA("BasePart") and not visivel(d) then
			for _, c in d:GetChildren() do
				if c:IsA("BasePart") or c:IsA("Model") or c:IsA("Folder") then
					c.Parent = d.Parent
				end
			end
			d:Destroy()
		end
	end
	-- nomes com "wheel" fora dos grupos (volante, pastas antigas) não podem confundir o Veiculos.lua
	for _, d in m:GetDescendants() do
		if d.Parent and d.Name:lower():find("wheel") and not grupos[d.Name:sub(7)] then
			local dentro = false
			local a = d.Parent
			while a and a ~= m do
				if a:IsA("Model") and a.Name:sub(1, 6) == "wheel_" then
					dentro = true
				end
				a = a.Parent
			end
			if not dentro then
				d.Name = d.Name:gsub("[Ww][Hh][Ee][Ee][Ll]", "Rod")
			end
		end
	end
	-- pastas e modelos vazios
	for _ = 1, 6 do
		for _, d in m:GetDescendants() do
			if d.Parent and (d:IsA("Model") or d:IsA("Folder")) and #d:GetDescendants() == 0 then
				d:Destroy()
			end
		end
	end

	-- 4. girar: frente → −Z
	local giro = 0
	if frente then
		giro = -math.atan2(-frente.X, -frente.Z)
	elseif GIRO_MANUAL[m.Name] then
		giro = math.rad(GIRO_MANUAL[m.Name])
	else
		table.insert(log, "SEM FRENTE")
	end
	m.PrimaryPart = nil
	local cf = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position)
	m:PivotTo(CFrame.new(cf.Position) * CFrame.Angles(0, giro, 0)) -- gira em volta do centro
	m.WorldPivot = CFrame.new(m.WorldPivot.Position) -- pivô sem rotação (o Veiculos.lua faz PivotTo(CFrame.new()))
	m:PivotTo(CFrame.new())
	table.insert(log, ("giro=%d"):format(math.deg(giro)))
	local partes = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			partes += 1
			d.Anchored = true
		end
	end
	table.insert(log, "partes=" .. partes)
	return table.concat(log, " ")
end

local out = {}
for _, m in ImportCarros:GetChildren() do
	if m:IsA("Model") and not m:GetAttribute("Normalizado") then
		local ok, r = pcall(normalizar, m)
		m:SetAttribute("Normalizado", ok)
		table.insert(out, m.Name .. ": " .. tostring(r))
	end
end
return table.concat(out, "\n")
