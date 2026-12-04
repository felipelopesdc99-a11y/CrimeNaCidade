-- Iluminação da cidade: céu nublado, neblina (Atmosphere), nuvens de verdade (Terrain.Clouds), sombras suaves e
-- cores um pouco mais frias. Os números ficam em Config.Ambiente. Roda no servidor: o Lighting é replicado.
-- Obs.: "Technology" (Future/ShadowMap) não pode ser mudado por script; ele é ajustado direto no Studio (Lighting).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local Ambiente = {}

local function pegar(classe: string, nome: string, pai: Instance): any
	local obj = pai:FindFirstChild(nome)
	if not (obj and obj:IsA(classe)) then
		if obj then
			obj:Destroy()
		end
		obj = Instance.new(classe)
		obj.Name = nome
		obj.Parent = pai
	end
	return obj
end

function Ambiente.iniciar()
	local K = Config.Ambiente
	Lighting.ClockTime = K.hora
	Lighting.Brightness = K.brilho
	Lighting.ExposureCompensation = K.exposicao
	Lighting.Ambient = K.ambiente
	Lighting.OutdoorAmbient = K.ambienteFora
	Lighting.EnvironmentDiffuseScale = K.difusoAmbiente
	Lighting.EnvironmentSpecularScale = K.especularAmbiente
	Lighting.GlobalShadows = K.sombras
	Lighting.ShadowSoftness = K.maciezSombra
	if K.nevoa then
		-- NÉVOA CLÁSSICA (começa e termina numa distância exata; o céu continua visível). O Roblox ignora
		-- Fog* quando existe uma Atmosphere no Lighting, então ela é tirada. Mesmo a Atmosphere no máximo
		-- (densidade 1) não deixava a 150 studs tão apagado quanto o Felipe queria (testado no Play, 03/12/2026).
		for _, d in Lighting:GetChildren() do
			if d:IsA("Atmosphere") then
				d:Destroy()
			end
		end
		Lighting.FogStart = K.nevoa.inicio
		Lighting.FogEnd = K.nevoa.fim
		Lighting.FogColor = K.nevoa.cor
	else
		Lighting.FogEnd = 100000 -- quem faz a neblina é a Atmosphere
		local a = pegar("Atmosphere", "AtmosferaCidade", Lighting)
		a.Density = K.atmosfera.densidade
		a.Offset = K.atmosfera.offset
		a.Color = K.atmosfera.cor
		a.Decay = K.atmosfera.decaimento
		a.Glare = K.atmosfera.brilho
		a.Haze = K.atmosfera.neblina
	end

	local terreno = workspace:FindFirstChildOfClass("Terrain")
	if terreno then
		local n = pegar("Clouds", "NuvensCidade", terreno)
		n.Cover = K.nuvens.cobertura
		n.Density = K.nuvens.densidade
		n.Color = K.nuvens.cor
	end

	local cc = pegar("ColorCorrectionEffect", "CorCidade", Lighting)
	cc.Saturation = K.correcao.saturacao
	cc.Contrast = K.correcao.contraste
	cc.Brightness = K.correcao.brilho
	cc.TintColor = K.correcao.tom

	local b = pegar("BloomEffect", "BrilhoCidade", Lighting)
	b.Intensity = K.bloom.intensidade
	b.Size = K.bloom.tamanho
	b.Threshold = K.bloom.limite
end

return Ambiente
