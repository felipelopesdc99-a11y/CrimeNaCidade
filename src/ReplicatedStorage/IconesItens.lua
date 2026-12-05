--[[
	ÍCONES DOS ITENS (GERADO por ferramentas/assets/icones_itens.py — não edite à mão, rode o script).
	Folha entregas/IconesItens.png (game-icons.net, CC BY 3.0): 16 colunas, células de 64 px.
	IconesItens.de(id) → { celula, cor } (id = chave de Config.Itens, de Config.Armas, "sujo", "Colete" ou "Capacete").
]]
local IconesItens = {}

IconesItens.FOLHA = "rbxassetid://85998017578824"
IconesItens.COLUNAS = 16
IconesItens.CELULA = 64

local LISTA = {
	sujo = { 0, Color3.fromRGB(120, 230, 140) }, -- delapouite/money-stack
	Pistola = { 1, Color3.fromRGB(220, 226, 236) }, -- john-colburn/pistol-gun
	Beretta = { 2, Color3.fromRGB(190, 200, 215) }, -- john-colburn/pistol-gun
	Revolver = { 3, Color3.fromRGB(220, 226, 236) }, -- skoll/revolver
	DesertEagle = { 4, Color3.fromRGB(235, 225, 200) }, -- skoll/desert-eagle
	Escopeta = { 5, Color3.fromRGB(220, 226, 236) }, -- lorc/blunderbuss
	CanoSerrado = { 6, Color3.fromRGB(220, 226, 236) }, -- delapouite/sawed-off-shotgun
	Submetralhadora = { 7, Color3.fromRGB(220, 226, 236) }, -- delapouite/uzi
	MP5 = { 8, Color3.fromRGB(190, 200, 215) }, -- skoll/mp5
	Fuzil = { 9, Color3.fromRGB(220, 226, 236) }, -- skoll/ak47
	AKDourada = { 10, Color3.fromRGB(255, 205, 80) }, -- skoll/ak47
	Sniper = { 11, Color3.fromRGB(220, 226, 236) }, -- skoll/winchester-rifle
	AWP = { 12, Color3.fromRGB(150, 220, 140) }, -- skoll/famas
	Estilingue = { 13, Color3.fromRGB(236, 228, 214) }, -- delapouite/slingshot
	FacaCozinha = { 14, Color3.fromRGB(236, 228, 214) }, -- lorc/curvy-knife
	Adaga = { 15, Color3.fromRGB(236, 228, 214) }, -- skoll/trench-knife
	Kunai = { 16, Color3.fromRGB(236, 228, 214) }, -- lorc/thrown-knife
	FacaCombate = { 17, Color3.fromRGB(236, 228, 214) }, -- skoll/bowie-knife
	CanoEnferrujado = { 18, Color3.fromRGB(215, 150, 100) }, -- delapouite/lead-pipe
	Martelo = { 19, Color3.fromRGB(236, 228, 214) }, -- lorc/claw-hammer
	ChaveDeRoda = { 20, Color3.fromRGB(236, 228, 214) }, -- delapouite/tire-iron
	Pa = { 21, Color3.fromRGB(236, 228, 214) }, -- skoll/trench-spade
	PeDeCabra = { 22, Color3.fromRGB(255, 120, 100) }, -- delapouite/crowbar
	Cassetete = { 23, Color3.fromRGB(236, 228, 214) }, -- skoll/baton
	Machadinha = { 24, Color3.fromRGB(236, 228, 214) }, -- delapouite/hatchet
	MachadinhaTatica = { 25, Color3.fromRGB(236, 228, 214) }, -- lorc/hatchets
	TacoPregos = { 26, Color3.fromRGB(230, 190, 140) }, -- delapouite/baseball-bat
	Machete = { 27, Color3.fromRGB(236, 228, 214) }, -- lorc/machete
	Lanca = { 28, Color3.fromRGB(236, 228, 214) }, -- lorc/barbed-spear
	Maca = { 29, Color3.fromRGB(236, 228, 214) }, -- lorc/spiked-mace
	MachadoBombeiro = { 30, Color3.fromRGB(255, 110, 100) }, -- lorc/fire-axe
	Marreta = { 31, Color3.fromRGB(236, 228, 214) }, -- lorc/flat-hammer
	MarteloGuerra = { 32, Color3.fromRGB(236, 228, 214) }, -- delapouite/warhammer
	MachadoGrande = { 33, Color3.fromRGB(236, 228, 214) }, -- lorc/battle-axe
	Katana = { 34, Color3.fromRGB(236, 228, 214) }, -- delapouite/katana
	Municao9mm = { 35, Color3.fromRGB(232, 182, 92) }, -- lorc/bullets
	Cartucho12 = { 36, Color3.fromRGB(255, 110, 100) }, -- delapouite/shotgun-rounds
	Municao556 = { 37, Color3.fromRGB(232, 182, 92) }, -- delapouite/machine-gun-magazine
	Municao45 = { 38, Color3.fromRGB(232, 182, 92) }, -- delapouite/heavy-bullets
	Municao762 = { 39, Color3.fromRGB(232, 182, 92) }, -- delapouite/bullet-impacts
	Municao338 = { 40, Color3.fromRGB(215, 222, 235) }, -- delapouite/silver-bullet
	Pedras = { 41, Color3.fromRGB(200, 205, 215) }, -- delapouite/stone-pile
	Granada = { 42, Color3.fromRGB(150, 200, 110) }, -- lorc/grenade
	Molotov = { 43, Color3.fromRGB(255, 150, 70) }, -- lorc/molotov
	Bandagem = { 44, Color3.fromRGB(255, 235, 225) }, -- lorc/bandage-roll
	Blindagem = { 45, Color3.fromRGB(130, 180, 255) }, -- skoll/kevlar-vest
	Marmita = { 46, Color3.fromRGB(255, 168, 92) }, -- delapouite/hot-meal
	Energetico = { 47, Color3.fromRGB(120, 230, 255) }, -- guard13007/soda-can
	Lambari = { 48, Color3.fromRGB(130, 205, 255) }, -- delapouite/double-fish
	Tilapia = { 49, Color3.fromRGB(180, 220, 240) }, -- delapouite/clownfish
	Tucunare = { 50, Color3.fromRGB(255, 200, 90) }, -- darkzaitzev/fried-fish
	Dourado = { 51, Color3.fromRGB(255, 205, 80) }, -- delapouite/porcupinefish
	Brinco = { 52, Color3.fromRGB(215, 222, 235) }, -- delapouite/drop-earrings
	AnelPrata = { 53, Color3.fromRGB(215, 222, 235) }, -- delapouite/diamond-ring
	Joia = { 54, Color3.fromRGB(255, 205, 80) }, -- delapouite/ring
	CorrenteOuro = { 55, Color3.fromRGB(255, 205, 80) }, -- lorc/gem-chain
	Relogio = { 56, Color3.fromRGB(255, 205, 80) }, -- delapouite/watch
	Colar = { 57, Color3.fromRGB(170, 230, 255) }, -- lorc/gem-necklace
	DiamanteRosa = { 58, Color3.fromRGB(255, 150, 210) }, -- lorc/gems
	RelogioCravejado = { 59, Color3.fromRGB(255, 205, 80) }, -- skoll/pocket-watch
	Fone = { 60, Color3.fromRGB(150, 220, 255) }, -- delapouite/headphones
	Perfume = { 61, Color3.fromRGB(255, 170, 220) }, -- lorc/perfume-bottle
	Celular = { 62, Color3.fromRGB(150, 220, 255) }, -- delapouite/smartphone
	Tenis = { 63, Color3.fromRGB(205, 160, 255) }, -- delapouite/running-shoe
	Notebook = { 64, Color3.fromRGB(150, 220, 255) }, -- delapouite/laptop
	BolsaGrife = { 65, Color3.fromRGB(255, 150, 200) }, -- delapouite/shopping-bag
	BarraOuro = { 66, Color3.fromRGB(255, 205, 80) }, -- willdabeast/gold-bar
	GarrafaVodka = { 67, Color3.fromRGB(200, 235, 255) }, -- lorc/brandy-bottle
	Narguile = { 68, Color3.fromRGB(215, 150, 255) }, -- lorc/bottle-vapors
	Champanhe = { 69, Color3.fromRGB(255, 205, 80) }, -- delapouite/champagne-cork
	CaixaDeSom = { 70, Color3.fromRGB(150, 220, 255) }, -- delapouite/speaker
	RelogioLuxoClube = { 71, Color3.fromRGB(215, 150, 255) }, -- delapouite/watch
	Talheres = { 72, Color3.fromRGB(215, 222, 235) }, -- delapouite/fork-knife-spoon
	VinhoBarato = { 73, Color3.fromRGB(200, 110, 140) }, -- delapouite/wine-bottle
	VinhoCaro = { 74, Color3.fromRGB(230, 90, 120) }, -- lorc/wine-glass
	FacaChef = { 75, Color3.fromRGB(215, 222, 235) }, -- lorc/curvy-knife
	Caviar = { 76, Color3.fromRGB(120, 120, 140) }, -- delapouite/fish-eggs
	OleoMotor = { 77, Color3.fromRGB(255, 140, 110) }, -- delapouite/oil-can
	Cigarros = { 78, Color3.fromRGB(235, 235, 235) }, -- delapouite/cigarette
	BateriaCarro = { 79, Color3.fromRGB(255, 140, 110) }, -- delapouite/car-battery
	RadioCarro = { 80, Color3.fromRGB(150, 220, 255) }, -- delapouite/pocket-radio
	CartaoCombustivel = { 81, Color3.fromRGB(120, 200, 255) }, -- delapouite/key-card
	CeraCarro = { 82, Color3.fromRGB(255, 140, 110) }, -- lorc/spray
	ShampooCarro = { 83, Color3.fromRGB(150, 230, 255) }, -- delapouite/liquid-soap
	Aspirador = { 84, Color3.fromRGB(200, 205, 215) }, -- delapouite/vacuum-cleaner
	LavadoraPressao = { 85, Color3.fromRGB(120, 200, 255) }, -- delapouite/water-gun
	ChaveEsportivo = { 86, Color3.fromRGB(255, 110, 100) }, -- delapouite/car-key
	SabaoEmPo = { 87, Color3.fromRGB(180, 230, 255) }, -- delapouite/soap
	Amaciante = { 88, Color3.fromRGB(255, 180, 230) }, -- delapouite/liquid-soap
	RoupaMarca = { 89, Color3.fromRGB(205, 160, 255) }, -- delapouite/polo-shirt
	JaquetaCouro = { 90, Color3.fromRGB(190, 140, 100) }, -- delapouite/sleeveless-jacket
	CasacoPele = { 91, Color3.fromRGB(230, 200, 170) }, -- delapouite/fur-shirt
	Carimbo = { 92, Color3.fromRGB(200, 205, 215) }, -- delapouite/stamper
	Calculadora = { 93, Color3.fromRGB(200, 205, 215) }, -- delapouite/calculator
	MacoNotas = { 94, Color3.fromRGB(120, 230, 140) }, -- delapouite/banknote
	Titulos = { 95, Color3.fromRGB(240, 220, 170) }, -- lorc/scroll-unfurled
	Hidratante = { 96, Color3.fromRGB(200, 240, 255) }, -- delapouite/delicate-perfume
	GelCabelo = { 97, Color3.fromRGB(130, 210, 255) }, -- lorc/comb
	Tesoura = { 98, Color3.fromRGB(215, 222, 235) }, -- lorc/scissors
	Maquininha = { 99, Color3.fromRGB(200, 205, 215) }, -- delapouite/razor
	Secador = { 100, Color3.fromRGB(255, 160, 200) }, -- delapouite/handheld-fan
	NavalhaOuro = { 101, Color3.fromRGB(255, 205, 80) }, -- lorc/razor-blade
	Coldre = { 102, Color3.fromRGB(200, 150, 100) }, -- delapouite/cowboy-holster
	Binoculo = { 103, Color3.fromRGB(200, 205, 215) }, -- delapouite/binoculars
	Chaveiro = { 104, Color3.fromRGB(215, 222, 235) }, -- delapouite/keyring
	Aromatizante = { 105, Color3.fromRGB(120, 230, 140) }, -- lorc/pine-tree
	Calota = { 106, Color3.fromRGB(215, 222, 235) }, -- delapouite/car-wheel
	CentralMultimidia = { 107, Color3.fromRGB(150, 220, 255) }, -- delapouite/tv
	VolanteEsportivo = { 108, Color3.fromRGB(255, 110, 100) }, -- delapouite/steering-wheel
	Cafe = { 109, Color3.fromRGB(200, 150, 110) }, -- delapouite/coffee-pot
	Rosquinha = { 110, Color3.fromRGB(255, 170, 200) }, -- delapouite/donut
	Algemas = { 111, Color3.fromRGB(215, 222, 235) }, -- lorc/handcuffs
	RadioPolicia = { 112, Color3.fromRGB(120, 170, 255) }, -- delapouite/pocket-radio
	DistintivoOuro = { 113, Color3.fromRGB(255, 205, 80) }, -- andymeneely/police-badge
	RadioVelho = { 114, Color3.fromRGB(210, 170, 120) }, -- delapouite/pocket-radio
	FerroPassar = { 115, Color3.fromRGB(200, 205, 215) }, -- delapouite/metal-plate
	Videogame = { 116, Color3.fromRGB(150, 220, 255) }, -- delapouite/gamepad
	JoiasVovo = { 117, Color3.fromRGB(255, 180, 200) }, -- delapouite/ring-box
	QuadroRaro = { 118, Color3.fromRGB(255, 205, 80) }, -- delapouite/wood-frame
	FiosCobre = { 119, Color3.fromRGB(230, 140, 80) }, -- delapouite/wire-coil
	CaixaFerramentas = { 120, Color3.fromRGB(255, 110, 100) }, -- delapouite/toolbox
	Furadeira = { 121, Color3.fromRGB(255, 200, 80) }, -- delapouite/drill
	Gerador = { 122, Color3.fromRGB(255, 210, 90) }, -- delapouite/power-generator
	CargaEletronicos = { 123, Color3.fromRGB(220, 180, 130) }, -- delapouite/cardboard-box-closed
	Pneu = { 124, Color3.fromRGB(160, 165, 175) }, -- delapouite/flat-tire
	Catalisador = { 125, Color3.fromRGB(200, 205, 215) }, -- delapouite/pipes
	KitTurbo = { 126, Color3.fromRGB(255, 140, 110) }, -- delapouite/turbine
	RodasCromadas = { 127, Color3.fromRGB(190, 230, 255) }, -- delapouite/car-wheel
	Latinhas = { 128, Color3.fromRGB(215, 222, 235) }, -- guard13007/soda-can
	RadioAmador = { 129, Color3.fromRGB(150, 220, 255) }, -- delapouite/satellite-communication
	ColecaoMoedas = { 130, Color3.fromRGB(255, 205, 80) }, -- delapouite/coins-pile
	PepitaOuro = { 131, Color3.fromRGB(255, 205, 80) }, -- delapouite/gold-nuggets
	BotijaoGas = { 132, Color3.fromRGB(120, 170, 255) }, -- delapouite/fuel-tank
	TVTubo = { 133, Color3.fromRGB(210, 200, 180) }, -- delapouite/tv
	Ventilador = { 134, Color3.fromRGB(180, 230, 255) }, -- delapouite/computer-fan
	CaixaSomParedao = { 135, Color3.fromRGB(215, 150, 255) }, -- delapouite/boombox
	CorrentePrata = { 136, Color3.fromRGB(215, 222, 235) }, -- lorc/gem-chain
	DolaresEscondidos = { 137, Color3.fromRGB(150, 230, 150) }, -- delapouite/money-stack
	CelularPirata = { 138, Color3.fromRGB(215, 150, 255) }, -- delapouite/vibrating-smartphone
	TenisReplica = { 139, Color3.fromRGB(215, 150, 255) }, -- delapouite/converse-shoe
	RelogioFalso = { 140, Color3.fromRGB(215, 150, 255) }, -- skoll/pocket-watch
	PerfumeContrabando = { 141, Color3.fromRGB(215, 150, 255) }, -- lorc/perfume-bottle
	VideogamePirata = { 142, Color3.fromRGB(215, 150, 255) }, -- lorc/gamepad-cross
	EletronicosSemNota = { 143, Color3.fromRGB(215, 150, 255) }, -- delapouite/cardboard-box
	Chave = { 144, Color3.fromRGB(255, 205, 80) }, -- delapouite/house-keys
	Esmerilhadeira = { 145, Color3.fromRGB(255, 150, 80) }, -- sbed/circular-saw
	VaraDePesca = { 146, Color3.fromRGB(150, 220, 255) }, -- delapouite/fishing-pole
	MiraHolo = { 147, Color3.fromRGB(255, 110, 100) }, -- delapouite/crosshair
	Luneta = { 148, Color3.fromRGB(200, 205, 215) }, -- delapouite/telescope
	Silenciador = { 149, Color3.fromRGB(200, 205, 215) }, -- delapouite/straight-pipe
	PenteEstendido = { 150, Color3.fromRGB(200, 205, 215) }, -- delapouite/machine-gun-magazine
	Empunhadura = { 151, Color3.fromRGB(200, 205, 215) }, -- delapouite/hand-grip
	Colete = { 152, Color3.fromRGB(120, 170, 255) }, -- skoll/kevlar-vest
	Capacete = { 153, Color3.fromRGB(120, 170, 255) }, -- delapouite/american-football-helmet
	_camera = { 154, Color3.fromRGB(255, 255, 255) }, -- delapouite/photo-camera
	_coracao = { 155, Color3.fromRGB(255, 80, 110) }, -- skoll/hearts
	_mais = { 156, Color3.fromRGB(255, 255, 255) }, -- zeromancer/heart-plus
	_pessoa = { 157, Color3.fromRGB(255, 255, 255) }, -- delapouite/person
	_compartilhar = { 158, Color3.fromRGB(255, 255, 255) }, -- delapouite/share
}

function IconesItens.de(id: string?)
	local e = id and LISTA[id]
	return if e then { celula = e[1], cor = e[2] } else nil
end

-- recorte da folha para um ImageLabel
function IconesItens.aplicar(img: ImageLabel, id: string?): boolean
	local e = id and LISTA[id]
	if not e then
		return false
	end
	img.Image = IconesItens.FOLHA
	img.ImageRectOffset = Vector2.new((e[1] % IconesItens.COLUNAS) * IconesItens.CELULA, (e[1] // IconesItens.COLUNAS) * IconesItens.CELULA)
	img.ImageRectSize = Vector2.new(IconesItens.CELULA, IconesItens.CELULA)
	img.ImageColor3 = e[2]
	return true
end

return IconesItens
