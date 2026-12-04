-- Iluminação da cidade e CICLO DIA/NOITE (Config.Ambiente.ciclo): céu nublado, neblina (Atmosphere), nuvens de verdade (Terrain.Clouds), sombras suaves e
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

	if K.ciclo and K.ciclo.ligado then
		Ambiente.iniciarCiclo(cc)
	end
end

------------------------------------------------------------------------ ciclo dia/noite
-- 1 = dia claro, 0 = noite fechada; no meio = nascer/pôr do sol
function Ambiente.luzDoDia(h: number): number
	local C = Config.Ambiente.ciclo
	if h >= C.nascer + 1 and h <= C.por - 0.5 then
		return 1
	end
	if h <= C.nascer - 0.5 or h >= C.por + 1 then
		return 0
	end
	if h < 12 then
		return (h - (C.nascer - 0.5)) / 1.5
	end
	return ((C.por + 1) - h) / 1.5
end

-- cores do Lighting para a hora `h` (dia = números normais do Config.Ambiente; noite = ciclo.noite)
function Ambiente.aplicarHora(h: number, cc: ColorCorrectionEffect?)
	local K = Config.Ambiente
	local N = K.ciclo.noite
	local f = Ambiente.luzDoDia(h)
	local crepusculo = 1 - math.abs(2 * f - 1) -- 1 bem no meio da passagem
	Lighting.Brightness = N.brilho + (K.brilho - N.brilho) * f
	Lighting.ExposureCompensation = N.exposicao + (K.exposicao - N.exposicao) * f
	Lighting.Ambient = N.ambiente:Lerp(K.ambiente, f)
	Lighting.OutdoorAmbient = N.ambienteFora:Lerp(K.ambienteFora, f)
	if K.nevoa then
		Lighting.FogColor = N.nevoa:Lerp(K.nevoa.cor, f):Lerp(K.ciclo.corCrepusculo, crepusculo * 0.5)
	end
	if cc then
		cc.TintColor = N.tom:Lerp(K.correcao.tom, f)
	end
end

local relogio = 12

-- pula o relógio para a hora `h` (testes / menu de dev); o ciclo continua andando dali
function Ambiente.definirHora(h: number)
	relogio = h % 24
end

function Ambiente.iniciarCiclo(cc: ColorCorrectionEffect?)
	local C = Config.Ambiente.ciclo
	local horasDia = C.anoitecer - C.amanhecer
	local porSegundoDia = horasDia / (C.minutosDia * 60)
	local porSegundoNoite = (24 - horasDia) / (C.minutosNoite * 60)
	relogio = Config.Ambiente.hora
	Ambiente.aplicarHora(relogio, cc)
	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			local dia = relogio >= C.amanhecer and relogio < C.anoitecer
			relogio = (relogio + dt * (if dia then porSegundoDia else porSegundoNoite)) % 24
			Lighting.ClockTime = relogio
			Ambiente.aplicarHora(relogio, cc)
		end
	end)
end

return Ambiente
