--[[
	TELA DE CARREGAMENTO (05/12/2026, pedido do Felipe). Fica em ReplicatedFirst: roda ANTES de tudo, no lugar da
	tela padrão do Roblox. Mostra o nome do jogo (pt, en ou es), uma barra que anda pelas etapas e dicas que trocam.
	Some (escurece e sai) quando: o jogo carregou (game:IsLoaded), a cidade foi montada (workspace.CidadeGerada) e a
	tela inicial do jogo (TelaInicial, Cliente/Menu.lua) já está pronta por baixo. No máximo MAX_ESPERA segundos.
	Não usa o Config (ele ainda não chegou quando esta tela aparece): textos e cores ficam aqui.
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")
local ContentProvider = game:GetService("ContentProvider")

-- música (a mesma do Config.MusicaMenu.id: trocou lá, troque aqui). Toca desde já e o Menu.lua continua com ela
-- na criação do personagem (procura o Sound "MusicaMenu" no SoundService). Se ninguém pegar, some sozinha.
local MUSICA_ID = 98844814917524
local MUSICA_VOLUME = 0.45

local MIN_TEMPO = 3 -- s na tela, no mínimo (dá tempo de ler o nome)
local MAX_ESPERA = 35 -- s: depois disso sai mesmo sem tudo pronto

local player = Players.LocalPlayer

local SoundService = game:GetService("SoundService")
local musica = Instance.new("Sound")
musica.Name = "MusicaMenu"
musica.SoundId = "rbxassetid://" .. MUSICA_ID
musica.Looped = true
musica.Volume = 0
musica.Parent = SoundService
musica:Play()
TweenService:Create(musica, TweenInfo.new(2.5), { Volume = MUSICA_VOLUME }):Play()
-- idioma do Roblox do jogador: pt, es ou en (o resto). O jogo todo segue a mesma regra (ReplicatedStorage.Traducao).
local idioma = "en"
pcall(function()
	local p = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2)
	if p == "pt" or p == "es" then
		idioma = p
	end
end)
local function T(textoPt, textoEn, textoEs)
	if idioma == "pt" then
		return textoPt
	elseif idioma == "es" then
		return textoEs or textoEn
	end
	return textoEn
end

local DICAS = {
	T("Dinheiro SUJO cai quando você morre. Lave na lavanderia, no lava-jato ou no clube para virar dinheiro do BANCO.",
		"DIRTY cash drops when you die. Launder it at the laundromat, car wash or club to turn it into BANK money.",
		"El dinero SUCIO se cae cuando mueres. Lávalo en la lavandería, el autolavado o el club para que pase al BANCO."),
	T("Comece trabalhando no posto ou no restaurante: é dinheiro limpo e seguro.",
		"Start by working at the gas station or the restaurant: clean, safe money.",
		"Empieza trabajando en la gasolinera o en el restaurante: dinero limpio y seguro."),
	T("Aperte TAB (ou toque no ícone do celular) para ver mochila, missões, mapa e GPS.",
		"Press TAB (or tap the phone icon) for your backpack, missions, map and GPS.",
		"Pulsa TAB (o toca el icono del móvil) para ver la mochila, misiones, mapa y GPS."),
	T("Nos primeiros 5 minutos você está protegido. Atirar ou assaltar tira a proteção.",
		"You are protected for your first 5 minutes. Shooting or robbing removes it.",
		"Durante tus primeros 5 minutos estás protegido. Disparar o robar quita la protección."),
	T("Segure o botão direito para mirar: o tiro fica muito mais preciso.",
		"Hold right click to aim: your shots get much more accurate.",
		"Mantén el clic derecho para apuntar: tus disparos serán mucho más precisos."),
	T("Lojas de armas, delegacia e pesqueiro são ZONAS SEGURAS: ninguém leva dano lá.",
		"Gun stores, the police station and the fishing lake are SAFE ZONES: no damage there.",
		"Las armerías, la comisaría y el lago de pesca son ZONAS SEGURAS: nadie recibe daño allí."),
	T("Caixas e baús escondem itens para vender aos receptadores. Às vezes sai até uma chave de cofre!",
		"Crates and chests hide items to sell to fences. Sometimes even a vault key!",
		"Las cajas y cofres esconden objetos para vender a los peristas. ¡A veces hasta una llave de caja fuerte!"),
	T("Crie uma facção com amigos e dominem os bairros: cada bairro paga renda para o caixa da facção.",
		"Create a gang with friends and take over districts: each one pays income to the gang vault.",
		"Crea una banda con amigos y dominen los barrios: cada barrio paga una renta a la caja de la banda."),
}

-- tela -------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "TelaCarregamento"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local fundo = Instance.new("Frame")
fundo.Size = UDim2.fromScale(1, 1)
fundo.BackgroundColor3 = Color3.fromRGB(10, 11, 18)
fundo.BorderSizePixel = 0
fundo.Parent = gui
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 18, 30)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 13, 22)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 14)),
})
grad.Rotation = 90
grad.Parent = fundo

-- faixas de "luz de cidade" no fundo (prédios em silhueta)
local skyline = Instance.new("Frame")
skyline.BackgroundTransparency = 1
skyline.Size = UDim2.new(1, 0, 0.32, 0)
skyline.Position = UDim2.fromScale(0, 0.68)
skyline.Parent = fundo
local rnd = Random.new(7)
local x = 0
while x < 1 do
	local w = rnd:NextNumber(0.03, 0.07)
	local h = rnd:NextNumber(0.25, 1)
	local predio = Instance.new("Frame")
	predio.BorderSizePixel = 0
	predio.BackgroundColor3 = Color3.fromRGB(18, 19, 30)
	predio.AnchorPoint = Vector2.new(0, 1)
	predio.Position = UDim2.fromScale(x, 1)
	predio.Size = UDim2.fromScale(w - 0.004, h)
	predio.Parent = skyline
	for _ = 1, rnd:NextInteger(1, 5) do
		local janela = Instance.new("Frame")
		janela.BorderSizePixel = 0
		janela.BackgroundColor3 = if rnd:NextNumber() < 0.5 then Color3.fromRGB(255, 196, 90) else Color3.fromRGB(110, 170, 255)
		janela.BackgroundTransparency = rnd:NextNumber(0.35, 0.7)
		janela.Size = UDim2.fromOffset(4, 6)
		janela.Position = UDim2.fromScale(rnd:NextNumber(0.15, 0.8), rnd:NextNumber(0.08, 0.85))
		janela.Parent = predio
	end
	x += w
end

local meio = Instance.new("Frame")
meio.BackgroundTransparency = 1
meio.AnchorPoint = Vector2.new(0.5, 0.5)
meio.Position = UDim2.fromScale(0.5, 0.42)
meio.Size = UDim2.fromOffset(560, 260)
meio.Parent = fundo
local escala = Instance.new("UIScale")
escala.Parent = meio

local coroa = Instance.new("TextLabel")
coroa.BackgroundTransparency = 1
coroa.Size = UDim2.new(1, 0, 0, 56)
coroa.Font = Enum.Font.GothamBlack
coroa.Text = "👑"
coroa.TextSize = 48
coroa.Parent = meio

local titulo = Instance.new("TextLabel")
titulo.BackgroundTransparency = 1
titulo.Position = UDim2.fromOffset(0, 56)
titulo.Size = UDim2.new(1, 0, 0, 64)
titulo.Font = Enum.Font.GothamBlack
titulo.Text = T("REIS DA CIDADE", "KINGS OF THE CITY", "REYES DE LA CIUDAD")
titulo.TextColor3 = Color3.fromRGB(255, 205, 70)
titulo.TextSize = 54
titulo.Parent = meio
local tituloSombra = Instance.new("UIStroke")
tituloSombra.Thickness = 3
tituloSombra.Color = Color3.fromRGB(60, 20, 10)
tituloSombra.Parent = titulo

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Position = UDim2.fromOffset(0, 122)
sub.Size = UDim2.new(1, 0, 0, 22)
sub.Font = Enum.Font.GothamBold
sub.Text = T("Domine as ruas. Construa seu império.", "Rule the streets. Build your empire.", "Domina las calles. Construye tu imperio.")
sub.TextColor3 = Color3.fromRGB(200, 204, 222)
sub.TextSize = 18
sub.Parent = meio

local trilho = Instance.new("Frame")
trilho.Position = UDim2.fromOffset(60, 176)
trilho.Size = UDim2.new(1, -120, 0, 10)
trilho.BackgroundColor3 = Color3.fromRGB(34, 37, 54)
trilho.BorderSizePixel = 0
trilho.Parent = meio
Instance.new("UICorner", trilho).CornerRadius = UDim.new(1, 0)
local barra = Instance.new("Frame")
barra.Size = UDim2.fromScale(0, 1)
barra.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
barra.BorderSizePixel = 0
barra.Parent = trilho
Instance.new("UICorner", barra).CornerRadius = UDim.new(1, 0)
local barraGrad = Instance.new("UIGradient")
barraGrad.Color = ColorSequence.new(Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 220, 90))
barraGrad.Parent = barra

local etapa = Instance.new("TextLabel")
etapa.BackgroundTransparency = 1
etapa.Position = UDim2.fromOffset(60, 192)
etapa.Size = UDim2.new(1, -120, 0, 20)
etapa.Font = Enum.Font.Gotham
etapa.TextColor3 = Color3.fromRGB(160, 166, 188)
etapa.TextSize = 15
etapa.Text = T("Conectando...", "Connecting...", "Conectando...")
etapa.Parent = meio

local dica = Instance.new("TextLabel")
dica.BackgroundTransparency = 1
dica.AnchorPoint = Vector2.new(0.5, 1)
dica.Position = UDim2.new(0.5, 0, 1, -28)
dica.Size = UDim2.new(0.8, 0, 0, 48)
dica.Font = Enum.Font.GothamMedium
dica.TextColor3 = Color3.fromRGB(230, 232, 245)
dica.TextSize = 16
dica.TextWrapped = true
dica.Text = ""
dica.Parent = fundo
local dicaEscala = Instance.new("UIScale")
dicaEscala.Parent = dica

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function ajustar()
	local tela = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	escala.Scale = math.clamp(math.min(tela.X / 640, tela.Y / 420), 0.55, 1.4)
	dicaEscala.Scale = math.clamp(tela.Y / 600, 0.8, 1.2)
end
ajustar()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
end

-- animação: coroa balança, barra anda até o alvo da etapa, dicas trocam -----------------------------
local inicio = os.clock()
local alvo = 0.05
local feito = false
task.spawn(function()
	local i = math.random(1, #DICAS)
	while not feito do
		dica.Text = "💡 " .. DICAS[i]
		i = i % #DICAS + 1
		task.wait(5)
	end
end)
task.spawn(function()
	local atual = 0
	while not feito do
		local dt = task.wait()
		atual += (alvo - atual) * math.min(1, dt * 3)
		barra.Size = UDim2.fromScale(atual, 1)
		coroa.Rotation = math.sin(os.clock() * 2) * 6
	end
end)

local function esperar(condicao, ate)
	while not condicao() and os.clock() - inicio < ate do
		task.wait(0.2)
	end
end

-- 1) arquivos do jogo
etapa.Text = T("Carregando a cidade...", "Loading the city...", "Cargando la ciudad...")
esperar(function()
	alvo = math.min(0.45, 0.05 + 0.4 * (1 - math.min(ContentProvider.RequestQueueSize, 400) / 400))
	return game:IsLoaded()
end, MAX_ESPERA)
alvo = 0.5

-- 2) ruas e prédios (o servidor monta a cidade quando liga)
etapa.Text = T("Montando ruas e prédios...", "Building streets and buildings...", "Construyendo calles y edificios...")
esperar(function()
	return workspace:FindFirstChild("CidadeGerada") ~= nil
end, MAX_ESPERA)
alvo = 0.8

-- 3) tela de entrada do jogo pronta por baixo
etapa.Text = T("Preparando seu personagem...", "Getting your character ready...", "Preparando tu personaje...")
local playerGui = player:WaitForChild("PlayerGui")
esperar(function()
	return playerGui:FindFirstChild("TelaInicial", true) ~= nil
end, MAX_ESPERA)
alvo = 1
etapa.Text = T("Pronto!", "Ready!", "¡Listo!")
while os.clock() - inicio < MIN_TEMPO do
	task.wait(0.1)
end
task.wait(0.4)

-- sai escurecendo
feito = true
local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
for _, d in gui:GetDescendants() do
	if d:IsA("Frame") then
		TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
	elseif d:IsA("TextLabel") then
		TweenService:Create(d, info, { TextTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, info, { Transparency = 1 }):Play()
	end
end
TweenService:Create(fundo, info, { BackgroundTransparency = 1 }):Play()
task.wait(0.7)
gui:Destroy()

-- a tela de entrada adota a música (atributo "Menu"); quem não for para ela (ex.: renasceu direto) perde a música
task.delay(25, function()
	if musica.Parent and not musica:GetAttribute("Menu") then
		local t = TweenService:Create(musica, TweenInfo.new(2), { Volume = 0 })
		t.Completed:Connect(function()
			musica:Destroy()
		end)
		t:Play()
	end
end)
