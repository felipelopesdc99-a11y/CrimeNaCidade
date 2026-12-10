--[[
	CONFIG — todos os números do jogo ficam aqui.
	Quer balancear? Mude só este arquivo.
]]

local Config = {}

Config.NomeDataStore = "CrimeCidade_v2" -- trocar o nome zera os saves (útil em testes)

-- NOME NO JOGO (Sistemas/NomeRP.lua): escolhido na tela de entrada / 👕 Estilo, passa no filtro de texto da Roblox
Config.NomeRP = { min = 3, max = 16, espera = 300 } -- letras; `espera` = segundos entre uma troca e outra
Config.DinheiroInicial = 0 -- começa sem nada: trabalhe no posto ou no restaurante
Config.TempoRespawn = 5 -- segundos depois de morrer

-- OFERTA AO MORRER (Cliente/OfertaMorte.lua): janelinha com um kit barato de Robux (Config.LojaRobux, chave `produto`).
-- Só quando morre por outro jogador, no máximo uma vez a cada `intervalo` segundos; fica `duracao` s (passa do renascer).
-- Sem id do produto (jogo não publicado) não aparece.
Config.OfertaMorte = { produto = "KitRevanche", atraso = 1.2, duracao = 20, intervalo = 600, soAbatido = true }

-- COMBATE (tela de morte, indicador de dano, "Em Combate"): Cliente/Combate.lua
Config.Combate = {
	duracao = 15, -- segundos marcado "EM COMBATE" depois de bater ou apanhar
	indicadorTempo = 1.6, -- segundos que a seta vermelha de dano fica na tela
	corProtecao = Color3.fromRGB(60, 160, 255), -- contorno do boneco durante a proteção de quando nasce
}

--[[
	CAÍDO E FINALIZAÇÃO (Sistemas/Caido.lua, ReplicatedStorage/Finalizacao.lua, Cliente/FinalizacaoCliente.lua).
	Pedido do Felipe (07/12/2026): "Você fica 30 segundos caído, se ninguém te matar, você pode levantar; o inimigo
	precisa te finalizar com um golpe especial animado ou dar mais alguns tiros".
	- Vida zerada POR OUTRO JOGADOR = caído (não morre): deita, rasteja devagar, sem arma, contagem na tela.
	- Mais tiros/golpes tiram da `vidaCaido` (colete não protege); zerou = morre.
	- Quem chega perto segura E: finalização animada escolhida pelo que tem na mão (arma de fogo = tiro na cabeça,
	  arma branca = golpe de cima para baixo, mãos vazias/estilingue = pisão). Sem sangue (regras da Roblox).
	- Passou `tempo` sem ninguém finalizar = levanta com `vidaAoLevantar` da vida máxima.
	- A morte de verdade (tela de morte, mochila no chão, recompensa, lista de abates, missões, ranking) só acontece
	  na finalização ou nos tiros a mais. Queda, afogamento e morte sem atacante continuam matando direto.
]]
Config.Caido = {
	tempo = 30, -- segundos caído; ninguém finalizou = levanta
	vidaCaido = 45, -- "vida de caído": tiros e golpes a mais tiram daqui (sem colete/capacete)
	vidaAoLevantar = 0.3, -- fração da vida máxima ao levantar
	velocidade = 2.6, -- rastejando (studs/s)
	quedaQuadril = 0.95, -- o quadril desce quase até o chão (o boneco fica deitado)
	alturaCorpo = 0.55, -- centro do quadril acima do chão, deitado
	finalizar = {
		distancia = 7, -- alcance do E
		segurar = 0.6, -- segundos segurando o E
		distanciaMax = 10, -- o servidor confere de novo (folga do ping)
	},
	-- cada tipo: duracao (s), impacto (s depois do início: é quando morre)
	tipos = {
		pisao = { nome = "Pisão", duracao = 1.8, impacto = 0.95, som = "rbxassetid://109316755832781", volume = 1.3, tom = 0.7 },
		tiro = { nome = "Execução", duracao = 1.7, impacto = 0.85, distancia = 3.2 },
		golpe = { nome = "Golpe final", duracao = 1.9, preparo = 0.35 }, -- o impacto vem do golpe da arma (GolpeBranco)
	},
	camera = { distancia = 10, altura = 5.5, lado = 3 }, -- câmera de cinema durante a finalização
	cameraCaido = { distancia = 9, altura = 6.5 }, -- câmera de quem está caído (por trás e de cima)
}

-- Salário que cada policial recebe periodicamente
Config.SalarioPolicia = 100
Config.IntervaloSalario = 60

-- Por enquanto só existem criminosos. A polícia vai entrar no futuro como NPCs.
-- (Quando entrar: Policia = { nome = "Polícia", cor = "Bright blue", spawn = "SpawnPolicia" },
--                 Presos  = { nome = "Presos",  cor = "Bright orange", spawn = "SpawnPresos" })
Config.Times = {
	Ladroes = { nome = "Criminosos", cor = "Bright red", spawn = "SpawnLadroes" },
}

-- Cor da etiqueta acima da cabeça ("05 | Nick") por lado
Config.CorEtiqueta = {
	Ladroes = Color3.fromRGB(255, 70, 70), -- bandido: vermelho
	Policia = Color3.fromRGB(80, 160, 255), -- policial: azul
	Presos = Color3.fromRGB(255, 160, 60),
}

Config.Assalto = {
	estoqueCofre = 3000, -- quanto dinheiro o cofre tem
	valorPorSegundo = 100, -- quanto entra na bolsa por segundo
	maxBolsa = 10000, -- limite de dinheiro sujo que dá para carregar (cresce com o nível: "carga"). 0 = sem limite
	distanciaMax = 14, -- se afastar mais que isso do cofre interrompe o assalto
	recargaCofre = 1800, -- segundos para o cofre do banco encher de novo (abre com esmerilhadeira: Config.Caixas)
}

-- Movimento: correr com Shift gasta energia
-- Felipe (08/12/2026): "deixa o boneco um pouco mais rápido nativamente no servidor e com um pulo mais rápido":
-- andar 16 → 18, correr 26 → 29 (o servidor já põe o WalkSpeed ao nascer: Times.lua). PULO: mesma altura, mas
-- sobe e desce mais rápido (`pulo.gravidade` × a gravidade só no boneco no ar, Cliente/Movimento.lua): ~0,44 s no ar (era 0,54).
Config.Movimento = {
	velocidadeNormal = 18,
	velocidadeCorrida = 29,
	-- `altura` é a da conta (JumpPower = raiz de 2·g·gravidade·altura); o Roblox pula ~45% acima disso. Medido no Play
	-- (08/12/2026): 5,2 → sobe 7,6 studs em 0,23 s; o pulo padrão do Roblox subia 7,3 em 0,27 s.
	pulo = { altura = 5.2, gravidade = 1.5 },
	energiaMax = 100,
	gastoPorSegundo = 12, -- ~8 s de corrida com a barra cheia
	recargaPorSegundo = 9, -- era 16 (Felipe 04/12: "energia tem que demorar um pouco mais pra subir"): 0 → 100 em ~11 s
	atrasoRecarga = 1.5, -- segundos sem gastar (correr, atirar, pular) antes de começar a recarregar (era 1)
	energiaMinima = 20, -- se zerar, só volta a correr depois de recarregar até aqui
	fovNormal = 70,
	fovCorrida = 82,

	-- Rolagem = CAMBALHOTA no Ctrl (Felipe 04/12/2026: "ctrl dá uma cambalhota da mesma distância da rolagem")
	rolagemCusto = 35, -- pontos de energia por rolagem (barra cheia = 2 rolagens seguidas; era 20)
	rolagemVelocidade = 33, -- 33 x 0,55 s = uns 18 studs, o mesmo que o deslize (34 freando até 10 em 0,7 s)
	rolagemDuracao = 0.55, -- segundos (a pose da cambalhota, Poses.lua, gira nesse tempo)
	rolagemEspera = 0.5, -- segundos depois que uma rolagem acaba até poder rolar de novo

	-- Agachar (C): mais lento, mira mais firme
	velocidadeAgachado = 9,
	alturaCameraAgachado = 0, -- extra na câmera (0 = só o corpo abaixa, a câmera acompanha)
	recuoAgachado = 0.6, -- agachado, o recuo cai para 60%

	-- MOVIMENTO ESTILO PVP (04/12/2026)
	aceleracao = 42, -- studs/s²: o boneco ARRANCA em vez de sair na velocidade máxima
	velocidadeInicio = 0.45, -- começa a andar com 45% da velocidade
	fatorLado = 0.9, -- andando de lado: 90%
	fatorTras = 0.72, -- andando para trás: 72% (e não dá para correr para trás nem de lado)
	puloCusto = 8, -- energia por pulo
	puloEspera = 0.45, -- segundos entre um pulo e outro (sem "pula-pula"; era 0,6)
	aterrissagem = { lenta = 0.6, tempo = 0.25 }, -- ao cair no chão anda a 60% por 0,25 s
	-- DESLIZAR: correndo, aperte C -> desliza agachado e vai freando
	deslizar = { velocidade = 34, final = 10, duracao = 0.7, custo = 15, espera = 1.2 },
	-- câmera em 1ª pessoa: balanço ao andar/correr, inclina de leve andando de lado, afunda ao cair
	balanco = { andar = 0.045, correr = 0.085, lado = 0.03, inclinacao = 1.6, queda = 0.35, mirando = 0.2 },
}

Config.Protecao = {
	duracao = 60, -- 1 minuto de proteção ao entrar no servidor (Felipe 08/12/2026; era 5 min) (acaba se atirar, assaltar ou algemar)
}

Config.Procurado = {
	duracao = 180, -- segundos sem cometer crime (e sem bolsa) para deixar de ser procurado
}

Config.Prisao = {
	tempo = 45, -- segundos na cadeia
	distanciaAlgemar = 10,
	recompensaMin = 150, -- policial ganha no mínimo isso por prisão
	porcentagemBolsa = 0.5, -- ...ou 50% da bolsa do ladrão, o que for maior
}

-- RECEPTADORES ESCONDIDOS (Sistemas/Roubos.lua, 04/12/2026): sem ícone no mapa, o jogador precisa achar.
-- pos = ponto no chão (o y é achado por raio); ele vira sozinho para a saída do beco.
Config.Receptadores = {
	distanciaNome = 14, -- o nome em cima da cabeça só aparece de perto
	lugares = {
		{ nome = "Zé Sombra", pos = Vector3.new(152, 0, 252), pele = Color3.fromRGB(161, 102, 64), camisa = Color3.fromRGB(35, 35, 40), calca = Color3.fromRGB(45, 50, 70) }, -- beco no sudeste
		{ nome = "Magrão", pos = Vector3.new(-266, 0, -97), pele = Color3.fromRGB(224, 172, 126), camisa = Color3.fromRGB(70, 30, 30), calca = Color3.fromRGB(30, 30, 35) }, -- beco no oeste
		{ nome = "Dona Cida", pos = Vector3.new(303, 0, -262), pele = Color3.fromRGB(125, 78, 48), camisa = Color3.fromRGB(40, 60, 45), calca = Color3.fromRGB(35, 35, 40) }, -- beco no nordeste
		{ nome = "Velho Tonho", pos = Vector3.new(134, 0, -296), pele = Color3.fromRGB(241, 194, 155), camisa = Color3.fromRGB(80, 70, 55), calca = Color3.fromRGB(55, 50, 45) }, -- praça do parque (chafariz)
	},
}

-- COMUNIDADES / BAIRROS POBRES (ServerStorage/Favela.lua, 05/12/2026; pedido do Felipe: "um bairro pobre ou mais de
-- um, lá vai ter mais coisas para roubar"). A área de cada uma vem do MapaCidade.favelas (gerar_cidade.py: FAVELAS).
-- ruaPrincipal = os 2 becos largos que cortam a comunidade (z de um, x do outro); banca = onde fica o FORNECEDOR
-- (x, z do meio da banca, ao lado do beco largo de z; lado = -1 norte / 1 sul); livres = áreas sem barraco (prédios
-- do jogo e a passagem até eles); campinho = campo de terra com traves.
Config.Favelas = {
	semente = 2605,
	andar = 8, -- altura de cada andar dos barracos
	barracosAbertos = 8, -- por comunidade: barracos que dá para entrar, com caixa e baú (Config.Caixas.tipos.Barraco)
	margemJogo = 6, -- studs livres em volta dos prédios do jogo
	comunidades = {
		MorroVelho = {
			ruaPrincipal = { z = -410, x = -392 },
			banca = { x = -264, lado = -1 },
			livres = { { -357, -243, -355, -269 } }, -- Prisão (desligada) com passagem até a avenida x = -200
			campinho = { -447, -407, -300, -240 },
			pichacoes = { "MORRO VELHO", "PAZ NA QUEBRADA", "FÉ EM DEUS", "RESPEITA", "MV 2026", "SÓ OS CRIA", "VAI DAR CERTO" },
		},
		VilaEsperanca = {
			ruaPrincipal = { z = 404, x = 424 },
			banca = { x = 300, lado = -1 },
			-- concessionária, spawn e esconderijo ficam no canto noroeste: tudo livre até eles (a porta do esconderijo
			-- dá para a avenida x = 240)
			livres = { { 283, 360, 223, 350 } },
			pichacoes = { "VILA ESPERANÇA", "AQUI É NÓIS", "FAVELA VENCEU", "AMOR E PAZ", "VE", "NUNCA DESISTA", "DEUS É FIEL" },
		},
	},
}

-- CONTRABANDO (Sistemas/Contrabando.lua, 05/12/2026; pedido do Felipe: comprar na comunidade e revender nos bairros
-- ricos). As mercadorias são itens tipo "contrabando" em Config.Itens (preço do pacote no fornecedor, valor de cada
-- uma no comprador, máximo que dá para carregar). O FORNECEDOR fica na banca de cada comunidade e cobra primeiro do
-- dinheiro SUJO da bolsa (o que faltar sai do banco). Os COMPRADORES pagam em dinheiro SUJO; cada um tem um
-- multiplicador e o preço de cada mercadoria muda a cada `intervaloPreco` (igual para o servidor todo).
-- (Mercadoria pirata/falsificada e não droga: as regras da Roblox proíbem mostrar compra e venda de drogas.)
Config.Contrabando = {
	mercadorias = { "CelularPirata", "TenisReplica", "RelogioFalso", "PerfumeContrabando", "VideogamePirata", "EletronicosSemNota" },
	intervaloPreco = 600, -- 10 min: sorteia a variação de novo
	variacao = { 0.8, 1.3 }, -- preço do comprador = valor × multiplicador do comprador × isso
	distanciaNome = 18, -- nome e preços em cima do comprador só aparecem de perto
	fornecedores = {
		MorroVelho = { nome = "Tio Juca", pele = Color3.fromRGB(125, 84, 58), camisa = Color3.fromRGB(210, 170, 40), calca = Color3.fromRGB(40, 45, 70) },
		VilaEsperanca = { nome = "Dona Rô", pele = Color3.fromRGB(96, 62, 42), camisa = Color3.fromRGB(190, 60, 90), calca = Color3.fromRGB(35, 35, 40) },
	},
	-- pos = ponto no chão (o y é achado por raio); multiplicador = paga mais longe da comunidade.
	-- Centro: no beco ao lado do Banco. Bairro Nobre: na calçada da Alameda dos Reis, logo depois do portal.
	compradores = {
		{ nome = "Doutor Lauro", lugar = "Centro", pos = Vector3.new(-147, 0, -92), multiplicador = 1.0,
			pele = Color3.fromRGB(234, 190, 150), camisa = Color3.fromRGB(30, 35, 50), calca = Color3.fromRGB(25, 25, 30) },
		{ nome = "Madame Celine", lugar = "Bairro Nobre", pos = Vector3.new(762, 0, -14.5), multiplicador = 1.25,
			pele = Color3.fromRGB(241, 205, 170), camisa = Color3.fromRGB(150, 30, 60), calca = Color3.fromRGB(240, 235, 230) },
	},
	xpPor100 = 2, -- XP do personagem a cada $100 vendidos
}

-- PROCURADOS / RECOMPENSA PELA CABEÇA (Sistemas/Recompensas.lua, 04/12/2026). Só vale neste servidor.
Config.Recompensas = {
	estrelas = { 3, 5, 8, 12, 17 }, -- abates (sem morrer) para ter 1, 2, 3, 4 e 5 estrelas
	base = 500, -- cada abate desde que virou procurado soma base + porAbate x estrelas na recompensa
	porAbate = 300,
	maximo = 100000, -- recompensa máxima
	repetido = 120, -- matar o MESMO jogador de novo antes disso não conta
	esfria = 180, -- sem matar ninguém, perde 1 abate a cada X segundos (online)
	-- quadro "MAIS PROCURADOS" na frente da delegacia (studs): afastar = da fachada para a rua, lado = para o lado
	quadro = { afastar = 8, lado = 10, largura = 12, altura = 8, alturaDoChao = 2.5 },
}

Config.Morte = {
	porcentagemPolicia = 0.25, -- (futuro, polícia NPC) parte da bolsa para quem abate
}

-- COLETE e CAPACETE: loja de armas, caros, sorteiam raridade (pontos × Config.Raridades[x].protecao).
-- Ficam salvos ao sair do jogo; somem ao morrer ou quando os pontos acabam. Aparecem no boneco.
Config.Colete = {
	preco = 25000,
	protecao = 50, -- pontos de colete (comum)
	absorcao = 0.6, -- colete absorve 60% de cada tiro no corpo enquanto durar
}
--[[
	UTILITÁRIOS (Sistemas/Utilitarios.lua + Cliente/UtilitariosCliente.lua, 04/12/2026)
	Pedido do Felipe: "guerra de gangues dentro de uma cidade" — granada, molotov, bandagem e blindagem.
	Granada e molotov são jogados para onde a mira aponta (física de verdade, quicam). Bandagem e blindagem
	levam um tempo usando ("canal"): andar devagar continua, mas atirar/levar o golpe não cancela.
]]
Config.Utilitarios = {
	ordem = { "Granada", "Molotov", "Bandagem", "Blindagem" },
	teclas = { Granada = "G", Molotov = "T", Bandagem = "H", Blindagem = "B" },
	espera = 1.2, -- s entre um arremesso e outro
	arremesso = { velocidade = 70, subida = 14 }, -- studs/s para a frente da mira e para cima
	Granada = {
		pavio = 2.8, raio = 18, dano = 90, danoMin = 12, -- dano cai com a distância até danoMin na borda
		tremor = 70, -- até quantos studs a câmera treme
		somExplosao = "rbxassetid://107446906998691", volumeExplosao = 1.6,
		somPino = "rbxassetid://9114659833",
	},
	Molotov = {
		raio = 11, duracao = 8, intervalo = 0.5, dano = 6, quebraEm = 4, -- quebra ao bater ou depois de quebraEm s
		somVidro = "rbxassetid://113127656562744", somFogo = "rbxassetid://111280053910468",
	},
	Bandagem = { cura = 35, tempo = 2.5, lento = 0.55, som = "rbxassetid://9113836270" },
	Blindagem = { porcento = 0.4, tempo = 2, lento = 0.55, som = "rbxassetid://130090184642358" },
}

-- SONS DE RETORNO (Cliente/SonsJogo.lua): levar dano, morrer, comprar
Config.SonsJogo = {
	dano = { id = "rbxassetid://9113568338", volume = 0.55, espera = 0.25, minimo = 3 }, -- só se perdeu >= minimo de vida
	morte = { id = "rbxassetid://9113473788", volume = 0.8 },
	compra = { id = "rbxassetid://134810204798705", volume = 0.6 },
}

-- SOM DOS PASSOS (Cliente/Passos.lua, 09/12/2026 — "o som do andar tá bem repetitivo e chato"):
-- o som "Running" do Roblox fica mudo; cada passada toca um som curto sorteado pelo chão, sem repetir o anterior.
-- Sons "Black Laboratory ... footstep" (Diman_x86, Creator Store, grátis), conferidos carregando no Studio.
Config.Passos = {
	volume = 0.5,
	volumeCorrendo = 1.25, volumeAgachado = 0.45, volumeOutros = 0.9,
	volumeGrupo = { concreto = 1, grama = 1.1, madeira = 0.9, metal = 0.75 },
	variacaoTom = 0.07, -- ±7% de tom a cada passo
	variacaoVolume = 0.2, -- até 20% mais baixo a cada passo
	passada = 6, passadaCorrendo = 7.5, -- studs andados por passo (andar 18/s ≈ 3 passos/s)
	velocidadeCorrida = 24, velocidadeMinima = 2.5,
	folgaChao = 1.6, -- até quanto abaixo do pé ainda conta como "no chão"
	distanciaMin = 6, distanciaMax = 60, -- ouvir os passos dos outros até 60 studs
	padrao = "concreto",
	materiais = {
		Grass = "grama", LeafyGrass = "grama", Ground = "grama", Mud = "grama", Sand = "grama", Snow = "grama", Fabric = "grama",
		Wood = "madeira", WoodPlanks = "madeira", Carpet = "madeira", Cardboard = "madeira",
		Metal = "metal", DiamondPlate = "metal", CorrodedMetal = "metal", Foil = "metal",
	},
	sons = {
		concreto = {
			"rbxassetid://104345504554799", "rbxassetid://70639393862430", "rbxassetid://108290664490396", "rbxassetid://96955798612091",
			"rbxassetid://120195545352847", "rbxassetid://78982375383648", "rbxassetid://112000835797556", "rbxassetid://106961831442199",
		},
		grama = {
			"rbxassetid://73076319380473", "rbxassetid://112985133441607", "rbxassetid://115438917666178",
			"rbxassetid://100787344013219", "rbxassetid://92061301674605", "rbxassetid://92614595247225",
		},
		madeira = {
			"rbxassetid://136507037003210", "rbxassetid://95897689644876", "rbxassetid://86757586209661",
			"rbxassetid://85890435849962", "rbxassetid://102979601052590", "rbxassetid://137526436035209",
		},
		metal = {
			"rbxassetid://121329929601153", "rbxassetid://111413836819298", "rbxassetid://114246762368685", "rbxassetid://132729689652587",
			"rbxassetid://94370940944537", "rbxassetid://113703432248314", "rbxassetid://118710443991059", "rbxassetid://93715746384734",
		},
	},
}

Config.Capacete = {
	preco = 15000,
	protecao = 35, -- pontos de capacete (comum)
	absorcao = 0.65, -- só tiro/golpe na CABEÇA: absorve 65% enquanto durar
}

--[[
	ARMAS
	dano          dano por projétil
	cadencia      segundos entre tiros
	automatica    segura o botão para atirar sem parar
	pente         balas por pente
	recarga       segundos para recarregar
	alcance       distância máxima do tiro (studs)
	espalhamento  imprecisão em graus. 0 = a bala vai exatamente no centro da mira
	projeteis     quantos projéteis por tiro (escopeta > 1)
	multCabeca    multiplicador de headshot
	preco         preço na loja de armas
	municao       qual item de munição a arma usa (ver Config.Itens)
	cor           cor do modelo provisório (só aparece se o modelo 3D não for achado)
	modelo        nome do modelo 3D em ServerStorage > Armas (Quaternius)
	comprimento   tamanho da arma na mão (studs)
	giroModelo    graus extras para virar o modelo (0 = normal; 180 se o cano apontar para trás)
	recuo         (só AK-47 e Uzi; a Glock e a 12 não têm) quanto a mira sobe a cada tiro:
	                vertical     graus que a mira sobe por tiro
	                horizontal   graus de tremida para os lados (aleatório, pra esquerda ou direita)
	                maximo       limite de quanto a mira pode subir somando os tiros
	                recuperacao  graus por segundo que a mira volta quando você para de atirar
	                crescimento  segurando o tiro, cada bala seguida chuta +X a mais (0.10 = +10% por bala)
	                crescimentoMax  limite desse aumento (3.0 = no máximo 3x o recuo da primeira bala)
	A pistola é semiautomática: 1 clique = 1 tiro, com intervalo mínimo (cadencia) para não virar spray.
]]
-- PREÇOS (Felipe, 04/12/2026): armas boas exigem dedicação e munição pesa no bolso, MAS sem exagero: a arma cai
-- ao morrer e perder uma muito cara frustra. Glock $600 (iniciante) ... AK $100 mil, AWP $350 mil; 5.56 ~$20 a bala.
Config.Armas = {
	Pistola = {
		nome = "Glock",
		dano = 15, cadencia = 0.36, automatica = false, pente = 12, recarga = 1.4,
		alcance = 300, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 600, cor = "Dark stone grey", ordem = 1, municao = "Municao9mm",
		modelo = "Real_Glock", comprimento = 1.2, giroModelo = 0,
		-- como segura (ver "COMO A ARMA É SEGURADA" abaixo)
		mundo = { 0.2, 0.45, -1.45 }, vista = { 0.64, -0.97, -1.6 }, vistaGiro = { 2, 12, -5 }, tamanhoVista = 1.1, miraDist = 1.5, zoom = 58,
		apoio = 0.02, apoioLado = -0.12, chute = 0.7, capsula = 0.6, espalhamentoQuadril = 0.6, tremor = 0.5,
		-- som: tiro de pistola "meia distância" (menos seco). Outras opções: 140323511940486, 92011177452282
		som = "rbxassetid://73444384934536", volume = 0.45, tom = 1, somDuracao = 1.3,
	},
	Escopeta = {
		nome = "Escopeta 12",
		dano = 7, cadencia = 0.9, automatica = false, pente = 6, recarga = 2.4,
		alcance = 120, espalhamento = 6, projeteis = 8, multCabeca = 1.5,
		preco = 25000, cor = "Reddish brown", ordem = 2, municao = "Cartucho12",
		modelo = "Real_Escopeta", comprimento = 3.3, giroModelo = 0,
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.7, -0.78, -1.35 }, vistaGiro = { 2, 6, -4 }, miraDist = 0.8, zoom = 60,
		apoio = 0.36, chute = 1.6, capsula = 1.4, espalhamentoQuadril = 0, tremor = 1.6,
		som = "rbxassetid://82651111765871", volume = 0.6, tom = 1, somDuracao = 1.5,
	},
	Submetralhadora = {
		nome = "Uzi",
		dano = 7, cadencia = 0.07, automatica = true, pente = 25, recarga = 1.8,
		alcance = 200, espalhamento = 0, projeteis = 1, multCabeca = 1.8,
		preco = 35000, cor = "Dark grey", ordem = 3, municao = "Municao9mm",
		modelo = "Real_Uzi", comprimento = 1.4, giroModelo = 0,
		mundo = { 0.3, 0.3, -0.85 }, vista = { 0.78, -1.0, -1.75 }, vistaGiro = { 0, 14, -4 }, tamanhoVista = 1.2, miraDist = 0.9, zoom = 55,
		apoio = 0.3, chute = 0.45, capsula = 0.6, espalhamentoQuadril = 1.4, tremor = 0.35,
		som = "rbxassetid://136659495852659", volume = 0.42, tom = 1, somDuracao = 0.4,
		recuo = { vertical = 0.35, horizontal = 0.4, crescimento = 0.10, crescimentoMax = 3.0, maximo = 14, recuperacao = 16,
			padrao = { 0.3, -0.4, 0.5, -0.5, 0.6, -0.6, 0.4, -0.3 } }, -- zigue-zague
	},
	Fuzil = {
		nome = "AK-47",
		dano = 12, cadencia = 0.11, automatica = true, pente = 30, recarga = 2.2,
		alcance = 500, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 100000, cor = "Black", ordem = 4, municao = "Municao556",
		modelo = "AK47_Real", comprimento = 3.0, giroModelo = 0, -- modelo realista (13 peças) da Creator Store (8974619704)
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.7, -0.75, -1.3 }, vistaGiro = { 1, 6, -4 }, apoioVista = { -0.045, 0.37, -1.1 }, apoioRaio = { 0.07, 0.055 }, giroMaoVista = { -121, 23, 147 }, pegaVista = { -0.045, 0.072, -0.124 }, miraDist = 0.75, zoom = 45,
		apoio = 0.3, chute = 0.6, capsula = 1, espalhamentoQuadril = 1, tremor = 0.5,
		-- som: tiro de AK de verdade. Outras opções: 76727380063178, 113450029049580, 844448660 (o anterior)
		som = "rbxassetid://134752009268778", volume = 0.5, tom = 1, somDuracao = 0.9,
		recuo = { vertical = 0.6, horizontal = 0.25, crescimento = 0.12, crescimentoMax = 3.0, maximo = 18, recuperacao = 12,
			padrao = { 0, 0.4, 0.8, 1, 0.6, -0.3, -0.8, -1, -0.7, -0.2, 0.4, 0.8 } }, -- sobe, puxa p/ direita e depois p/ esquerda
	},
	-- EXCLUSIVA DE ROBUX (loja 💎, Sistemas/LojaRobux.lua): mesma força da AK-47 lendária (a melhor que a loja dá),
	-- toda dourada. soRobux = não vende na loja de armas; naoCai = não cai ao morrer nem dá para largar (é do jogador).
	AKDourada = {
		nome = "AK-47 Dourada",
		soRobux = true, naoCai = true, dourada = true, raridadeFixa = "lendario",
		dano = 12, cadencia = 0.11, automatica = true, pente = 30, recarga = 2.2,
		alcance = 500, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 0, cor = "Bright yellow", ordem = 4.5, municao = "Municao556",
		modelo = "AK47_Real", comprimento = 3.0, giroModelo = 0, -- modelo realista (13 peças) da Creator Store (8974619704)
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.7, -0.75, -1.3 }, vistaGiro = { 1, 6, -4 }, apoioVista = { -0.045, 0.37, -1.1 }, apoioRaio = { 0.07, 0.055 }, giroMaoVista = { -121, 23, 147 }, pegaVista = { -0.045, 0.072, -0.124 }, miraDist = 0.75, zoom = 45,
		apoio = 0.3, chute = 0.6, capsula = 1, espalhamentoQuadril = 1, tremor = 0.5,
		-- som: tiro de AK de verdade. Outras opções: 76727380063178, 113450029049580, 844448660 (o anterior)
		som = "rbxassetid://134752009268778", volume = 0.5, tom = 1, somDuracao = 0.9,
		recuo = { vertical = 0.6, horizontal = 0.25, crescimento = 0.12, crescimentoMax = 3.0, maximo = 18, recuperacao = 12,
			padrao = { 0, 0.4, 0.8, 1, 0.6, -0.3, -0.8, -1, -0.7, -0.2, 0.4, 0.8 } }, -- sobe, puxa p/ direita e depois p/ esquerda
	},
	-- ===== ARMAS DE FOGO NOVAS (03/12/2026) =====
	Beretta = {
		nome = "Beretta 9mm",
		dano = 13, cadencia = 0.3, automatica = false, pente = 15, recarga = 1.4,
		alcance = 280, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 2500, cor = "Dark stone grey", ordem = 5, municao = "Municao9mm",
		modelo = "Real_Beretta", comprimento = 1.25, giroModelo = 0,
		mundo = { 0.2, 0.45, -1.45 }, vista = { 0.63, -0.9, -1.58 }, vistaGiro = { 2, 12, -5 }, tamanhoVista = 1.1, miraDist = 1.5, zoom = 58,
		apoio = 0.02, apoioLado = -0.12, capsula = 0.6, chute = 0.6, espalhamentoQuadril = 0.7, tremor = 0.4,
		som = "rbxassetid://73444384934536", volume = 0.42, tom = 1.12, somDuracao = 1.1,
	},
	Revolver = {
		nome = "Revólver .38",
		dano = 28, cadencia = 0.6, automatica = false, pente = 6, recarga = 2.2,
		alcance = 320, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 6000, cor = "Dark stone grey", ordem = 6, municao = "Municao45",
		modelo = "Real_Revolver", comprimento = 1.3, giroModelo = 0,
		mundo = { 0.2, 0.45, -1.45 }, vista = { 0.63, -0.9, -1.58 }, vistaGiro = { 2, 12, -5 }, tamanhoVista = 1.15, miraDist = 1.5, zoom = 58,
		apoio = 0.02, apoioLado = -0.12, capsula = 0.6, chute = 1.2, espalhamentoQuadril = 0.9, tremor = 0.9,
		semCapsula = true, -- revólver de verdade não joga a cápsula fora (fica no tambor)
		som = "rbxassetid://3102797479", volume = 0.42, tom = 1.1, somDuracao = 1.4,
	},
	DesertEagle = {
		nome = "Desert Eagle",
		dano = 33, cadencia = 0.55, automatica = false, pente = 7, recarga = 2.0,
		alcance = 340, espalhamento = 0, projeteis = 1, multCabeca = 2,
		preco = 18000, cor = "Medium stone grey", ordem = 7, municao = "Municao45",
		modelo = "Real_Deagle", comprimento = 1.5, giroModelo = 0,
		mundo = { 0.2, 0.45, -1.45 }, vista = { 0.63, -0.9, -1.58 }, vistaGiro = { 2, 12, -5 }, tamanhoVista = 1.2, miraDist = 1.5, zoom = 58,
		apoio = 0.02, apoioLado = -0.12, capsula = 0.6, chute = 1.6, espalhamentoQuadril = 1.2, tremor = 1.2,
		som = "rbxassetid://3102797479", volume = 0.3, tom = 0.95, somDuracao = 1.6,
	},
	CanoSerrado = {
		nome = "Cano Serrado",
		dano = 7, cadencia = 0.45, automatica = false, pente = 2, recarga = 2.0,
		alcance = 70, espalhamento = 9, projeteis = 8, multCabeca = 1.5,
		preco = 9000, cor = "Reddish brown", ordem = 8, municao = "Cartucho12",
		modelo = "Real_CanoSerrado", comprimento = 2.0, giroModelo = 0,
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.7, -0.8, -1.3 }, vistaGiro = { 2, 6, -4 }, tamanhoVista = 1.6, miraDist = 0.8, zoom = 50,
		apoio = 0.3, capsula = 1, chute = 1.8, espalhamentoQuadril = 0, tremor = 1.8,
		semCapsula = true, -- cano serrado de 2 canos só solta os cartuchos ao abrir para recarregar
		som = "rbxassetid://82651111765871", volume = 0.6, tom = 0.92, somDuracao = 1.5,
	},
	MP5 = {
		nome = "MP5",
		dano = 9, cadencia = 0.095, automatica = true, pente = 30, recarga = 2.0,
		alcance = 230, espalhamento = 0, projeteis = 1, multCabeca = 1.8,
		preco = 55000, cor = "Dark grey", ordem = 9, municao = "Municao9mm",
		modelo = "Real_MP5", comprimento = 2.4, giroModelo = 0,
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.72, -0.85, -1.5 }, vistaGiro = { 1, 8, -4 }, tamanhoVista = 1.6, miraDist = 0.8, zoom = 50,
		apoio = 0.3, capsula = 1, chute = 0.4, espalhamentoQuadril = 1.2, tremor = 0.3,
		som = "rbxassetid://136659495852659", volume = 0.42, tom = 0.9, somDuracao = 0.4,
		recuo = { vertical = 0.3, horizontal = 0.3, crescimento = 0.08, crescimentoMax = 2.5, maximo = 12, recuperacao = 16,
			padrao = { 0.2, -0.3, 0.4, -0.4, 0.5, -0.5, 0.3, -0.2 } },
		lado = { giro = 38, cabo = { 0.3, 0.35, 0.4 } },
	},
	Sniper = {
		nome = "Sniper .308",
		dano = 60, cadencia = 1.5, automatica = false, pente = 5, recarga = 3.0,
		alcance = 1000, espalhamento = 0, projeteis = 1, multCabeca = 2.5,
		preco = 150000, cor = "Black", ordem = 10, municao = "Municao762",
		modelo = "Real_Sniper", comprimento = 3.8, giroModelo = 0,
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.72, -0.8, -1.6 }, vistaGiro = { 1, 6, -4 }, miraDist = 0.8, zoom = 50,
		apoio = 0.3, capsula = 1, chute = 2, espalhamentoQuadril = 7, tremor = 2,
		acessoriosFixos = { mira = "Luneta" }, zoomLuneta = 12, -- já vem com luneta (zoom bem forte)
		-- coice de verdade (pedido do Felipe, 04/12/2026: "fica com a mira aberta" = dava para atirar sem sair do alvo):
		-- cada tiro joga a mira ~2,5° para cima na luneta (vertical × Config.Mira.recuo) e ela desce devagar (~0,6 s)
		recuo = { vertical = 5, horizontal = 0.8, maximo = 12, recuperacao = 4 },
		som = "rbxassetid://844448660", volume = 0.6, tom = 0.8, somDuracao = 1.6,
		lado = { giro = 38, cabo = { 0.3, 0.35, 0.4 } },
	},
	-- AWP (04/12/2026, pedido do Felipe): sniper de FERROLHO. Depois de cada tiro sai da luneta, puxa o ferrolho
	-- (`ferrolho`: espera, duração e som) e volta a mirar sozinha se o botão direito continua apertado.
	AWP = {
		nome = "AWP",
		dano = 85, cadencia = 1.6, automatica = false, pente = 5, recarga = 3.4,
		alcance = 1200, espalhamento = 0, projeteis = 1, multCabeca = 2.5,
		preco = 350000, cor = "Olive", ordem = 10.5, municao = "Municao338",
		modelo = "AWP", comprimento = 4.0, giroModelo = 0,
		mundo = { 0.35, 0.25, -0.6 }, vista = { 0.72, -0.8, -1.55 }, vistaGiro = { 1, 6, -4 }, tamanhoVista = 3.0, miraDist = 0.8, zoom = 50,
		apoio = 0.32, capsula = 1.1, chute = 2.4, espalhamentoQuadril = 10, tremor = 2.6,
		acessoriosFixos = { mira = "Luneta" }, zoomLuneta = 10, lunetaPropria = true, -- o modelo já tem luneta
		ferrolho = { atraso = 0.25, tempo = 0.95, som = "rbxassetid://99473608044731", volume = 0.7, tom = 1 },
		-- QUICKSCOPE (Felipe, 08/12/2026): a luneta abre quase na hora (`zoom` = rapidez do zoom; o normal é 16) e a
		-- mira já é precisa no instante em que abre. Abate até `janela` s depois de abrir a luneta = "⚡ QUICKSCOPE!".
		quickscope = { zoom = 45, janela = 0.45 },
		-- coice (pedido do Felipe, 05/12/2026: "precisa ter recoil após cada tiro, a mira subindo um pouco"): mirando
		-- cada tiro sobe ~2° na luneta (vertical × Config.Mira.recuo, 1/5 da tela com zoom 10) e desce sozinho em ~0,6 s
		recuo = { vertical = 4, horizontal = 0.6, maximo = 10, recuperacao = 3.5 },
		som = "rbxassetid://98063753863205", volume = 0.55, tom = 1, somDuracao = 2.5,
	},
	Estilingue = {
		nome = "Estilingue",
		dano = 9, cadencia = 0.9, automatica = false, pente = 1, recarga = 0.6,
		alcance = 120, espalhamento = 0, projeteis = 1, multCabeca = 1.5,
		preco = 100, cor = "Brown", ordem = 11, municao = "Pedras",
		construir = "estilingue", comprimento = 1.0, -- montado por código (forquilha + elástico)
		mundo = { 0.2, 0.45, -1.45 }, vista = { 0.55, -0.75, -1.4 }, vistaGiro = { 4, 8, 0 }, miraDist = 1.5, zoom = 58,
		apoio = 0.02, apoioLado = -0.12, capsula = 0.6, chute = 0.3, espalhamentoQuadril = 2.5, tremor = 0.2, semClarao = true, semCapsula = true,
		som = "rbxasset://sounds/swordslash.wav", volume = 0.35, tom = 1.6, somDuracao = 0.5,
		tamanhoVista = 0.5, vistaMedida = "maior",
		rastroPedra = true,
	},

	-- ===== ARMAS BRANCAS (golpe com clique; modelos em ServerStorage > ArmasBrancas) =====
	-- dano por golpe, cadencia = segundos entre golpes, alcance = studs à frente, comprimento = tamanho na mão
	FacaCozinha = { tipo = "branca", golpe = "faca", acerto = "lamina", nome = "Faca de cozinha", modelo = "KitchenKnife", dano = 10, cadencia = 0.55, alcance = 5, preco = 100, comprimento = 1.7, ordem = 20, inverter = true },
	Adaga = { tipo = "branca", golpe = "faca", acerto = "lamina", nome = "Adaga", modelo = "Dagger", dano = 12, cadencia = 0.55, alcance = 5, preco = 300, comprimento = 1.25, ordem = 21 },
	Kunai = { tipo = "branca", golpe = "faca", acerto = "lamina", nome = "Kunai", modelo = "Kunai", dano = 12, cadencia = 0.5, alcance = 5, preco = 350, comprimento = 1.15, ordem = 22 },
	FacaCombate = { tipo = "branca", golpe = "faca", acerto = "lamina", nome = "Faca de combate", modelo = "Combat_Knife", dano = 13, cadencia = 0.6, alcance = 5.5, preco = 700, comprimento = 1.35, ordem = 23 },
	CanoEnferrujado = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Cano enferrujado", modelo = "RustyPipe", dano = 12, cadencia = 0.8, alcance = 6, preco = 80, comprimento = 2.2, ordem = 24 },
	Martelo = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Martelo", modelo = "Hammer", dano = 12, cadencia = 0.85, alcance = 5.5, preco = 150, comprimento = 1.3, ordem = 25 },
	ChaveDeRoda = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Chave de roda", modelo = "TireIron", dano = 12, cadencia = 0.8, alcance = 6, preco = 200, comprimento = 1.8, ordem = 26 },
	Pa = { tipo = "branca", golpe = "taco", acerto = "contundente", nome = "Pá", modelo = "Spade", dano = 13, cadencia = 1.0, alcance = 6.5, preco = 150, comprimento = 2.6, ordem = 27, inverter = true },
	PeDeCabra = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Pé de cabra", modelo = "Crowbar", dano = 15, cadencia = 0.9, alcance = 6, preco = 350, comprimento = 2.2, ordem = 28 },
	Cassetete = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Cassetete", modelo = "PoliceBaton", dano = 13, cadencia = 0.75, alcance = 6, preco = 500, comprimento = 2.0, ordem = 29, inverter = true },
	Machadinha = { tipo = "branca", golpe = "umaMao", acerto = "lamina", nome = "Machadinha", modelo = "Tomahawk", dano = 16, cadencia = 0.85, alcance = 6, preco = 1500, comprimento = 1.6, ordem = 30, giroEixo = -90 },
	MachadinhaTatica = { tipo = "branca", golpe = "umaMao", acerto = "lamina", nome = "Machadinha tática", modelo = "Tomahawk_Modern", dano = 17, cadencia = 0.8, alcance = 6, preco = 2500, comprimento = 1.6, ordem = 31, giroEixo = 90 },
	TacoPregos = { tipo = "branca", golpe = "taco", acerto = "contundente", nome = "Taco com pregos", modelo = "NailBat", dano = 18, cadencia = 1.0, alcance = 6.5, preco = 1800, comprimento = 2.4, ordem = 32 },
	Machete = { tipo = "branca", golpe = "umaMao", acerto = "lamina", nome = "Machete", modelo = "Machete", dano = 17, cadencia = 0.8, alcance = 6.5, preco = 3000, comprimento = 2.2, ordem = 33, inverter = true },
	Lanca = { tipo = "branca", golpe = "lanca", acerto = "lamina", nome = "Lança", modelo = "Spear", dano = 18, cadencia = 1.05, alcance = 8.5, preco = 3500, comprimento = 4.0, ordem = 34 },
	Maca = { tipo = "branca", golpe = "umaMao", acerto = "contundente", nome = "Maça", modelo = "MedievalMace", dano = 21, cadencia = 1.2, alcance = 6.5, preco = 4500, comprimento = 2.4, ordem = 35 },
	MachadoBombeiro = { tipo = "branca", golpe = "pesado", acerto = "lamina", nome = "Machado de bombeiro", modelo = "FireAxe", dano = 23, cadencia = 1.2, alcance = 6.5, preco = 4000, comprimento = 2.8, ordem = 36, fioInvertido = true },
	Marreta = { tipo = "branca", golpe = "pesado", acerto = "contundente", nome = "Marreta", modelo = "SledgeHammer", dano = 26, cadencia = 1.45, alcance = 6.5, preco = 5000, comprimento = 3.0, ordem = 37 },
	MarteloGuerra = { tipo = "branca", golpe = "pesado", acerto = "contundente", nome = "Martelo de guerra", modelo = "MedievalWarhammer", dano = 24, cadencia = 1.3, alcance = 6.5, preco = 6000, comprimento = 2.8, ordem = 38 },
	MachadoGrande = { tipo = "branca", golpe = "pesado", acerto = "lamina", nome = "Machado grande", modelo = "TwoHandedAxe", dano = 29, cadencia = 1.55, alcance = 7, preco = 7500, comprimento = 3.4, ordem = 39 },
	Katana = { tipo = "branca", golpe = "katana", acerto = "lamina", nome = "Katana", modelo = "Katana", dano = 22, cadencia = 0.75, alcance = 7, preco = 20000, comprimento = 3.4, ordem = 40 },
}
--[[
	COMO A ARMA É SEGURADA (ReplicatedStorage/PoseArma.lua e Cliente/VistaArma.lua)
	mundo     = posição do cabo em relação ao peito (direita, cima, frente negativa) - o que os OUTROS veem e a 3ª pessoa
	vista     = posição do cabo em relação à câmera na 1ª pessoa (direita, baixo, frente negativa)
	vistaGiro = graus {cima (+)/baixo, cano para o centro (+), inclinada de lado} da arma na 1ª pessoa sem mirar.
	            ESTILO TÁTICO (Felipe, 04/12/2026: "em primeira pessoa queria que a arma ficasse parecida com jogo de tiro
	            tático"): arma grande no canto de baixo à direita, cano quase reto para a frente apontando para perto da
	            mira (fuzis: cabo em ~70% x 87% da tela, cano em ~56% x 63%; pistolas mais no meio, com as duas mãos)
	            08/12/2026 (Felipe: "armas mais pra direita parecendo viewmodel do CS e não tão pra cima"): todas mais à
	            direita e mais baixas, cano apontando para o meio; pistolas à direita (não mais no meio da tela)
	miraDist  = distância da massa de mira até o olho quando mira com o botão direito
	zoom      = campo de visão (FOV) mirando: menor = mais zoom
	apoio     = onde a mão esquerda segura, em fração do comprimento à frente do cabo (apoioLado = para o lado)
	apoioVista = {x, y, z} no Handle: mão esquerda na 1ª pessoa (ex. guarda-mão da AK); sem ele usa o `apoio`
	pegaVista = {x, y, z} no Handle: centro do cabo do modelo (a luva da 1ª pessoa fecha os dedos em volta dele)
	pegaRaio / apoioRaio = {meia grossura, meia profundidade} do que a mão direita / esquerda segura na 1ª pessoa
	tamanhoVista = comprimento da arma inteira na 1ª pessoa (studs); sem ele usa Config.Mira.tamanhoVista (longa/pistola)
	chute     = força do coice visual da arma a cada tiro; capsula = tamanho da cápsula que voa
	som/volume/tom = som do tiro (id do Roblox), volume e tom (maior = mais agudo)
	espalhamentoQuadril = graus de imprecisão atirando SEM mirar (cresce andando/pulando/atirando: Config.Mira.bloom)
	tremor    = tremida da câmera a cada tiro (graus; volta sozinha, não muda a mira)
	recuo.padrao = lado para onde cada tiro seguido puxa a mira (repete): sempre igual, dá para aprender a compensar
	somDuracao = corta o eco do som depois de X segundos (nas automáticas evita embolar muitos sons)
	nome      = nome que aparece para o jogador (a chave, ex. "Pistola", continua igual por causa do salvamento)
]]
--[[
	EFEITOS DO TIRO (Felipe, 05/12/2026: "melhora o brilho que sai da arma quando atira e cria as cápsulas dos tiros
	saindo, igual na vida real, fica no chão alguns segundos"). Tudo SÓ NO CLIENTE (VistaArma.lua): a luz não tem
	sombra e as cápsulas não usam física (o script calcula a queda e os quiques), nem batem em jogador.
	No modo leve (Desempenho.leve(): celular / gráfico baixo) sem faíscas/fumaça e com metade das cápsulas.
	Arma com `semClarao` não solta clarão; com `semCapsula` não solta cápsula (revólver, cano serrado, estilingue).
]]
Config.EfeitosTiro = {
	clarao = {
		duracao = 0.05, -- o clarão dura 1–3 quadros, como na vida real (s)
		bola = 0.5, -- bola do meio (× tamanho da arma)
		petalas = 4, -- pontas da "estrela" em volta do cano (giram a cada tiro)
		petala = 0.75, -- comprimento de cada ponta
		chama = 1.25, -- comprimento da chama para a frente
		mirando = 0.6, -- mirando o clarão fica menor (não tampa o alvo)
		luz = { brilho = 10, alcance = 18, duracao = 0.07, cor = Color3.fromRGB(255, 186, 100) },
		faiscas = 5, -- faíscas por tiro (0 = sem)
		fumaca = 1, -- baforadas de fumaça por tiro (0 = sem; em 1ª pessoa mirando não solta)
	},
	capsulas = {
		maximo = 40, -- cápsulas na tela ao mesmo tempo (as mais velhas somem primeiro); modo leve = metade
		porAtirador = 15, -- de um mesmo jogador
		tempoChao = 6, -- quanto tempo fica no chão (s)
		sumir = 1, -- tempo apagando antes de sumir
		quiques = 2, -- quantas vezes quica no chão
		distanciaOutros = 60, -- cápsula do tiro dos outros só aparece até X studs
		lado = { 6, 9 }, -- força para a direita (studs/s, sorteada entre os dois)
		cima = { 5, 8 }, -- força para cima
		tamanho = { 0.22, 0.08 }, -- comprimento e grossura (× `capsula` da arma)
	},
}
--[[
	QUEDA DE DANO COM A DISTÂNCIA (Felipe, 04/12/2026: "as armas acertam de longe, só vão dando menos dano").
	Por arma (chave de Config.Armas): dano cheio até `inicio` studs, cai em linha reta até `minimo` (fração do dano)
	em `fim` studs e fica nisso até o alcance. A distância conta de quem atira até onde a bala acertou.
	Sniper e AWP quase não caem. Arma sem linha aqui usa `padrao`.
]]
Config.QuedaDano = {
	-- 07/12/2026 (Felipe: "Uzi quase não dá dano de um pouco longe, 2 e 4 no HS"): começa a cair mais longe e cai menos
	padrao = { inicio = 60, fim = 220, minimo = 0.55 },
	Pistola = { inicio = 60, fim = 220, minimo = 0.55 }, -- Glock
	Beretta = { inicio = 60, fim = 220, minimo = 0.55 },
	Revolver = { inicio = 80, fim = 280, minimo = 0.65 },
	DesertEagle = { inicio = 90, fim = 300, minimo = 0.65 },
	Escopeta = { inicio = 25, fim = 90, minimo = 0.25 }, -- chumbo espalha: continua arma de perto
	CanoSerrado = { inicio = 15, fim = 60, minimo = 0.15 },
	Submetralhadora = { inicio = 60, fim = 220, minimo = 0.5 }, -- Uzi
	MP5 = { inicio = 70, fim = 250, minimo = 0.55 },
	Fuzil = { inicio = 120, fim = 400, minimo = 0.7 }, -- AK-47
	AKDourada = { inicio = 120, fim = 400, minimo = 0.7 },
	Sniper = { inicio = 200, fim = 900, minimo = 0.85 },
	AWP = { inicio = 250, fim = 1100, minimo = 0.9 },
	Estilingue = { inicio = 30, fim = 110, minimo = 0.5 },
}

-- fração do dano que chega a `dist` studs (1 = dano cheio)
function Config.quedaDano(arma: string, dist: number): number
	local q = Config.QuedaDano[arma] or Config.QuedaDano.padrao
	if dist <= q.inicio then
		return 1
	end
	local t = math.clamp((dist - q.inicio) / math.max(1, q.fim - q.inicio), 0, 1)
	return 1 - (1 - q.minimo) * t
end
--[[
	ACESSÓRIOS DE ARMA (Sistemas/Acessorios.lua): 1 por encaixe (mira, cano, pente, empunhadura).
	Cada acessório é um item da mochila: comprado na loja de armas, instalado/tirado pelo app Mochila.
	Cai no chão junto com tudo quando o jogador morre (o que está instalado também).
	armas = em quais armas encaixa (chave de Config.Armas).
]]
Config.Acessorios = {
	MiraHolo = { encaixe = "mira", armas = { Pistola = true, Escopeta = true, Submetralhadora = true, Fuzil = true, AKDourada = true, Beretta = true, Revolver = true, DesertEagle = true, CanoSerrado = true, MP5 = true }, zoomExtra = 8 },
	Luneta = { encaixe = "mira", armas = { Fuzil = true, AKDourada = true }, zoom = 22 }, -- campo de visão mirando (menor = mais zoom)
	Silenciador = { encaixe = "cano", armas = { Pistola = true, Submetralhadora = true, Fuzil = true, AKDourada = true, Beretta = true, DesertEagle = true, MP5 = true, Sniper = true, AWP = true }, volume = 0.3, alcanceSom = 70 },
	PenteEstendido = { encaixe = "pente", armas = { Pistola = true, Escopeta = true, Submetralhadora = true, Fuzil = true, AKDourada = true, Beretta = true, DesertEagle = true, MP5 = true, Sniper = true, AWP = true }, pente = 1.5 },
	Empunhadura = { encaixe = "empunhadura", armas = { Escopeta = true, Submetralhadora = true, Fuzil = true, AKDourada = true, MP5 = true, Sniper = true }, recuo = 0.75, espalhamento = 0.8 },
}

Config.Mira = {
	tempo = 0.16, -- segundos para levantar a arma até o olho (botão direito)
	-- comprimento da arma INTEIRA na 1ª pessoa (studs, coronha até a ponta); a escala de cada modelo sai disso
	-- (longa = duas mãos: fuzis, escopetas, SMGs, snipers). `tamanhoVista` na arma passa por cima.
	tamanhoVista = { longa = 2.4, pistola = 1.1 },
	escalaVista = 0.9, -- tamanho da arma na 1ª pessoa (1 = tamanho real; menor = ocupa menos a tela). Era 0,7; 0,9 desde o estilo tático
	-- luvas táticas na 1ª pessoa (VistaArma): cor, material e tamanho da mão copiada (nil = mão do boneco)
	luvas = { cor = Color3.fromRGB(46, 46, 50), material = Enum.Material.SmoothPlastic, escala = 0.7 }, -- mão menor (0,7 desde 08/12: não tampa a arma); cor era 32: preto demais, os dedos sumiam
	-- luva com dedos na 1ª pessoa (VistaArma, no lugar do bloco da mão): dedos fechados em volta do que a mão segura.
	-- raio = {meia grossura, meia profundidade} do cabo (cada arma pode ter `pegaRaio` / `apoioRaio` para a outra mão)
	luva = { dedo = 0.04, espacoDedos = 0.08, grossuraPalma = 0.1, raio = { 0.045, 0.085 } },
	-- braço "de jogo de tiro" na 1ª pessoa (VistaArma): manga redonda (grossura do braço e do antebraço); nil = blocos do boneco
	bracoEstilizado = { braco = 0.32, antebraco = 0.26 }, -- era 0,5/0,42 e 0,4/0,32: o braço grosso cobria a mão e a arma
	grossuraBracos = 0.6, -- braços copiados na 1ª pessoa (1 = igual ao boneco)
	mangas = { cor = Color3.fromRGB(58, 62, 52), material = Enum.Material.SmoothPlastic }, -- nil = camisa do boneco
	-- ombroD/ombroE = ponto na câmera (direita, cima, trás) para onde o braço aponta saindo do pulso (o antebraço
	-- vem do canto de baixo da tela); poloD/poloE = para onde o cotovelo dobra
	bracosVista = {
		ombroD = Vector3.new(0.9, -1.8, 0.6), poloD = Vector3.new(1, -1, 0.3),
		ombroE = Vector3.new(-0.35, -2.6, 0.2), poloE = Vector3.new(-1, -1, 0.2),
	},
	-- mirar (botão direito) na 1ª pessoa: true = só aproxima, a arma fica no canto igual (estilo CS, pedido do Felipe
	-- 04/12/2026); false = a arma vai para o meio da tela (mira holográfica / distanciaSemOtica abaixo)
	armaParadaMirando = true,
	distanciaSemOtica = 1.4, -- mirando SEM mira holográfica/luneta: distância da coronha até o olho (maior = arma menor)
	velocidade = 0.6, -- andar mirando: 60% da velocidade (e não corre)
	-- mirar x quadril (pedido do Felipe 04/12/2026: "mais fácil de controlar mirando, mais recuo e dispersão sem mirar")
	recuo = 0.5, -- mirando, o recuo é 50% do normal (era 65%)
	recuoQuadril = 1.35, -- sem mirar (do quadril), o recuo é 135% do normal
	tremorMirando = 0.35, -- tremida da câmera a cada tiro mirando (×; do quadril = 1)
	-- dentro da LUNETA (AWP, Sniper, luneta instalada) a tela está com zoom de 10–12°: a mesma tremida parecia
	-- a mira "subindo muito" (pedido do Felipe, 04/12/2026). Multiplica por cima do tremorMirando.
	tremorLuneta = 0.15,
	-- SENSIBILIDADE MIRANDO (Felipe, 04/12/2026: "difícil de controlar a sensibilidade da AWP"): mirando, o giro do
	-- mouse cai junto com o zoom (tan(FOV/2) ÷ tan(fovNormal/2), como nos jogos de tiro): luneta 12 → ~15%,
	-- mira normal (FOV 45–60) → 60–85%. × `sensibilidadeMirando`; nunca abaixo de `sensibilidadeMinima`.
	sensibilidadeMirando = 1,
	sensibilidadeMinima = 0.1,
	-- energia por tiro (pedido do Felipe): atirando a energia não volta (Config.Movimento.atrasoRecarga depois do último tiro).
	-- Sem energia a arma continua atirando. Uma arma pode ter o próprio valor com `energia = X` em Config.Armas.
	-- 3ª pessoa "meio de lado": graus que o tronco gira para a direita e ajuste do cabo {direita, cima, frente negativa}
	-- 04/12/2026 (Felipe: "em 3ª pessoa quero que a arma fique visível"): o fuzil foi para o OMBRO DIREITO, na altura
	-- do rosto (antes ficava na frente do peito e de costas o corpo escondia a arma toda)
	lado = {
		fuzil = { giro = 38, cabo = { 0.3, 0.6, 0.4 } }, -- armas de duas mãos (apoio longe do cabo). Era { -0.12, 0.05, 0.1 }
		pistola = { giro = 18, cabo = { 0.4, 0.35, 0.1 } }, -- era { -0.05, 0, 0 }: braços esticados mais para a direita
	},
	-- 3ª pessoa com arma na mão: a câmera vai mais para a direita (studs a mais + por stud de distância)
	-- (2ª versão, Felipe: "fica mais de lado mostrando mais a arma"): ladoArma era 1,2; distanciaMax = mais longe que a
	-- câmera vai com arma na mão (a rodinha continua aproximando)
	camera3p = { ladoArma = 2.0, ladoPorDistancia = 0.1, distanciaMax = 9 },
	-- Felipe (08/12/2026): "atirar gasta um pouco menos de estamina": 6 → 4,5 e 2,5 → 1,8
	energiaTiro = 4.5, -- semiautomáticas (pistolas, escopetas, sniper). Era 2; ×3 (Felipe 04/12: "atirar tem que gastar bem mais energia")
	energiaTiroAutomatica = 1.8, -- automáticas (era 0,8): um pente da AK (30) gasta 75 de 100; ~23 de energia por segundo atirando
	espalhamento = 0.6, -- escopeta mirando espalha 60%
	somAcerto = "rbxassetid://138148057831879", -- "tic" do marcador de acerto (hitmarker)
	somRecarga = "rbxassetid://139048584127232",
	somVazio = "rbxasset://sounds/clickfast.wav",
	somAbate = "rbxassetid://75881627871349", -- "tic" mais forte quando você mata
	esperaAposCorrer = 0.2, -- segundos para levantar a arma depois de parar de correr (correndo não atira)
	multPerna = 0.75, -- tiro na perna/pé tira 75%
	-- ESPALHAMENTO sem mirar (graus somados ao espalhamentoQuadril da arma). A cruz da mira abre e fecha mostrando isso.
	-- O 1º tiro parado (sem andar e sem ter atirado agora) vai sempre no centro.
	bloom = {
		andando = 1.5, correndo = 3, pulando = 5, -- pular espalha mais que andar
		porTiro = 0.5, -- cada tiro seguido abre mais...
		maximo = 6, -- ...até este limite
		volta = 7, -- graus por segundo que fecha quando para de atirar
		agachado = 0.6, -- agachado espalha 60%
		mirando = 0.05, -- mirando com o botão direito quase não espalha (era 0,1)
		quadrilMinimo = 1.2, -- do quadril (sem mirar) nem o 1º tiro parado vai exatamente no centro: no mínimo isso (graus)
		quadril = 1.3, -- do quadril tudo espalha 30% a mais (o limite `maximo` vale antes disso)
	},
	-- REGISTRO DE ACERTO: o seu jogo diz o que acertou e o servidor confere (com folga para o lag)
	conferir = {
		angulo = 8, -- graus de diferença aceitos entre a direção do tiro e o ponto acertado
		folgaParte = 7, -- studs: o alvo pode ter andado isso desde o tiro (ping)
	},
}

--[[
	CAIXAS, BAÚS E COFRES (Sistemas/Saque.lua): caixas e baús espalhados pelos lugares + cofres
	- Caixa/baú: segure E para revirar. Dá itens roubados (venda no receptador) e tem chance pequena
	  de dar uma CHAVE DE COFRE (1%) ou uma ESMERILHADEIRA (0,1%). Some e volta em outro canto depois de um tempo.
	- Cofre (boate, restaurante, posto): precisa de 1 chave (gasta). Dá dinheiro SUJO direto na bolsa
	  (pode passar do limite da bolsa) e dispara o alarme para o servidor inteiro.
	- Cofre do BANCO (Assalto.lua): precisa de 1 esmerilhadeira (gasta) e dá 2 a 3x um cofre normal.
]]
Config.Caixas = {
	-- prédio no Workspace -> quantas caixas, baús e se tem cofre
	-- NO MÁXIMO 3 por lugar (caixas + baús), pelo tamanho (pedido do Felipe 04/12/2026).
	-- itens = o que dá para achar ALI (ids de Config.Itens; cada item tem a raridade dele);
	-- dinheiro = {mín, máx} de dinheiro SUJO que conta como um achado comum.
	lugares = {
		Clube = { caixas = 2, baus = 1, cofre = true, dinheiro = { 40, 120 },
			itens = { "GarrafaVodka", "Narguile", "Champanhe", "CaixaDeSom", "RelogioLuxoClube" } },
		Restaurante = { caixas = 2, baus = 1, cofre = true, dinheiro = { 30, 90 },
			itens = { "Talheres", "VinhoBarato", "VinhoCaro", "FacaChef", "Caviar" } },
		-- alturaRaio: o chão é achado por um raio que começa X studs acima do Piso (padrão 8). A loja do posto
		-- ficou baixa (teto a 5,7) e o raio de 8 batia no telhado: caixa, baú e cofre às vezes não nasciam.
		Posto = { caixas = 2, baus = 1, cofre = true, dinheiro = { 30, 90 }, alturaRaio = 5,
			itens = { "OleoMotor", "Cigarros", "BateriaCarro", "RadioCarro", "CartaoCombustivel" } },
		LavaJato = { caixas = 2, baus = 1, dinheiro = { 20, 70 },
			itens = { "CeraCarro", "ShampooCarro", "Aspirador", "LavadoraPressao", "ChaveEsportivo" } },
		Lavanderia = { caixas = 1, baus = 1, dinheiro = { 10, 50 }, -- é pequena
			itens = { "SabaoEmPo", "Amaciante", "RoupaMarca", "JaquetaCouro", "CasacoPele" } },
		Joalheria = { caixas = 2, baus = 1, dinheiro = { 40, 120 },
			itens = { "Brinco", "AnelPrata", "Joia", "CorrenteOuro", "Relogio", "Colar", "DiamanteRosa", "RelogioCravejado" } },
		Banco = { caixas = 2, baus = 1, dinheiro = { 80, 250 },
			itens = { "Carimbo", "Calculadora", "MacoNotas", "BarraOuro", "Titulos" } },
		Barbearia = { caixas = 2, dinheiro = { 20, 80 },
			itens = { "Hidratante", "GelCabelo", "Tesoura", "Maquininha", "Secador", "NavalhaOuro" } },
		LojaDeArmas = { caixas = 2, dinheiro = { 40, 120 },
			-- item que não é "roubado" pode vir com raridade e quantidade próprias: { id, raridade, qtd }
			itens = { { id = "Municao9mm", qtd = 15 }, "Coldre", { id = "Municao556", raridade = "raro", qtd = 15 }, "Binoculo",
				{ id = "MiraHolo", raridade = "lendario" } } },
		Concessionaria = { caixas = 2, baus = 1, dinheiro = { 50, 150 },
			itens = { "Chaveiro", "Aromatizante", "Calota", "CentralMultimidia", "VolanteEsportivo" } },
		Delegacia = { caixas = 2, dinheiro = { 20, 60 },
			itens = { "Cafe", "Rosquinha", "Algemas", "RadioPolicia", "DistintivoOuro" } },
		Esconderijo = { caixas = 1, dinheiro = { 10, 40 },
			itens = { "Cigarros", "Fone", "Celular", "Notebook" } },
	},
	-- LUGARES ABERTOS (ServerStorage.LugaresAbertos, Config.LugaresAbertos): casas abandonadas, depósitos, oficinas
	-- e trailers no lote de algumas casas do bairro. Mesmas regras de cima, por TIPO (vale para todos daquele tipo).
	tipos = {
		CasaAbandonada = { caixas = 2, baus = 1, dinheiro = { 20, 80 },
			itens = { "RadioVelho", "FerroPassar", "Celular", "Videogame", "JoiasVovo", "QuadroRaro" } },
		Deposito = { caixas = 2, baus = 1, dinheiro = { 20, 70 },
			itens = { "FiosCobre", "CaixaFerramentas", "Furadeira", { id = "Municao556", raridade = "raro", qtd = 10 }, "Gerador", "CargaEletronicos" } },
		Oficina = { caixas = 2, baus = 1, dinheiro = { 30, 90 },
			itens = { "OleoMotor", "Pneu", "BateriaCarro", "Catalisador", "KitTurbo", "RodasCromadas" } },
		Trailer = { caixas = 1, baus = 1, dinheiro = { 40, 150 }, -- pequeno, mas o dono escondia dinheiro no colchão
			itens = { "Latinhas", "Cigarros", { id = "Municao9mm", qtd = 10 }, "RadioAmador", "ColecaoMoedas", "PepitaOuro" } },
		-- barracos abertos das comunidades (ServerStorage/Favela.lua): muitos, pequenos, com mercadoria esquecida.
		-- alturaRaio: o teto de dentro fica a ~8 do chão (o raio do chão começa abaixo dele).
		Barraco = { caixas = 1, baus = 1, dinheiro = { 20, 90 }, alturaRaio = 6,
			itens = { "BotijaoGas", "TVTubo", "Ventilador", "Latinhas", { id = "CelularPirata", qtd = 2 }, { id = "TenisReplica", qtd = 2 },
				"CaixaSomParedao", { id = "Municao9mm", qtd = 10 }, "CorrentePrata", "DolaresEscondidos" } },
		-- 07/12/2026: lojinha "24/7" dos postos de esquina e a casa de penhores dos strip malls (ServerStorage/ComercioEUA.lua)
		Conveniencia = { caixas = 2, baus = 1, dinheiro = { 30, 100 },
			itens = { "Cafe", "Rosquinha", "Latinhas", "Fone", "Celular", "RadioCarro", "CartaoCombustivel" } },
		Penhores = { caixas = 2, baus = 1, dinheiro = { 40, 140 },
			itens = { "AnelPrata", "Brinco", "RadioVelho", "Videogame", "CorrenteOuro", "JoiasVovo", "ColecaoMoedas", "Relogio", "QuadroRaro" } },
	},
	-- chance de cada raridade (%): comum = 95% de tudo que sai; o resto dividido entre as outras.
	-- Se o lugar não tiver item daquela raridade, cai para a de baixo.
	raridades = { comum = 95, raro = 3.5, epico = 1.2, lendario = 0.3 },
	caixa = {
		tempo = 2.5, -- segundos segurando E
		reposicao = 600, -- segundos para aparecer outra (10 min, pedido do Felipe 04/12/2026; era 5)
		sorteios = 1, -- quantos itens dá
		premios = { { id = "Fone", peso = 30 }, { id = "Perfume", peso = 25 }, { id = "Celular", peso = 30 }, { id = "Tenis", peso = 15 } },
	},
	bau = {
		tempo = 4,
		reposicao = 900, -- 15 min: o baú dá 2 achados, volta mais devagar que a caixa (era 10)
		sorteios = 2,
		premios = { { id = "Celular", peso = 20 }, { id = "Tenis", peso = 25 }, { id = "Notebook", peso = 30 }, { id = "BolsaGrife", peso = 20 }, { id = "BarraOuro", peso = 5 } },
	},
	chanceChave = 0.01, -- 1% por caixa/baú
	chanceEsmerilhadeira = 0.001, -- 0,1% por caixa/baú
	cofre = {
		tempo = 6, -- segundos segurando E para abrir com a chave
		valor = { 50000, 100000 }, -- dinheiro sujo sorteado entre esses valores
		reposicao = 1200, -- segundos para o cofre encher de novo
	},
	banco = {
		tempo = 12, -- segundos cortando a porta com a esmerilhadeira
		multiplicador = { 2, 3 }, -- o cofre do banco dá 2 a 3x um cofre normal
	},
	xpCaixa = 5,
	xpCofre = 150,
}

--[[
	LUGARES ABERTOS (ServerStorage.LugaresAbertos, pedido do Felipe 04/12/2026: "casas ou lugares que dê pra entrar
	e tenha baús ou coisas para lootear"). Algumas casas do bairro viram lugares que dá para entrar, com caixas e
	baús (Config.Caixas.tipos; chave de cofre 1% como em toda caixa). Escolhidas bem espalhadas pela cidade e sempre
	as mesmas. Tipos na ordem da lista (repete se quantidade for maior).
]]
Config.LugaresAbertos = {
	-- 30 desde a cidade maior (04/12/2026: 332 casas; pedido do Felipe "mais lugares para lootear"). A escolha começa
	-- na casa mais perto do centro e vai pegando a mais longe das já escolhidas (ficam espalhadas pela cidade).
	quantidade = 30,
	ordem = { "CasaAbandonada", "Deposito", "Oficina", "Trailer", "CasaAbandonada", "CasaAbandonada",
		"Deposito", "Trailer", "Oficina", "CasaAbandonada", "Trailer", "CasaAbandonada" },
	nomes = { CasaAbandonada = "Casa abandonada", Deposito = "Depósito", Oficina = "Oficina", Trailer = "Trailer" },
}

-- SOCO (mãos vazias): clique esquerdo sem nenhuma arma na mão
Config.Soco = {
	dano = 9,
	alcance = 5.5, -- studs à frente do personagem
	intervalo = 0.55, -- segundos entre socos
	custoEnergia = 8, -- energia por soco (pedido do Felipe: gastar mais; ~12 socos com a energia cheia)
	empurrao = 18, -- força do empurrão em quem apanha
	duracaoAnimacao = 0.4, -- preparo + estalo + segura + volta (o braço chega esticado em ~0,15 s)
	-- POSES DOS BRAÇOS (graus, braço direito; o esquerdo é o espelho). ombro = {x, y, z} da junta do ombro,
	-- cotovelo = dobra, pulso = giro do punho em volta do antebraço, tronco = giro da cintura, inclinar = tronco
	-- para frente. Medidas no boneco: guarda = punhos na frente do queixo; estendido = braço esticado no meio.
	-- O braço passa de uma pose para outra girando direto (CFrame:Lerp), sem dar volta.
	-- pulso: com +85 a palma fica para baixo/para dentro e os nós para a frente (Felipe 07/12: "palma da mão pra
	-- baixo"). Os números antigos (−95 / −165) deixavam a palma para fora/para cima, o punho parecia ao contrário.
	guarda = { ombro = { 60, 15, -56 }, cotovelo = 75, pulso = 85 },
	guarda1p = { ombro = { 45, 0, -44 }, cotovelo = 65, pulso = 90 }, -- só o que você vê em 1ª pessoa (cantos de baixo)
	-- SOCO DE VERDADE: o braço recua (preparo), sai rápido girando o tronco e o punho (palma para baixo),
	-- segura no ponto do impacto e volta para a guarda. Fases em fração da duração.
	golpe = {
		fasePreparo = 0.14, faseEstalo = 0.36, faseSegura = 0.5,
		preparo = { ombro = { 50, 45, -56 }, cotovelo = 110, pulso = 85, tronco = -12 },
		estendido = { ombro = { 50, 70, 36 }, cotovelo = 0, pulso = 15, tronco = 25, inclinar = -4 },
		outraMao = 12, -- o outro braço fecha mais a guarda (cotovelo) durante o soco
	},
	-- PUNHO CERRADO no lugar da mão (malha "Clenched Fist" da Creator Store, em ServerStorage > Punhos)
	punhoCerrado = { escala = 1.15, deslocamento = Vector3.new(-0.03, -0.06, 0.03) },
	-- sons: vento do soco (todo mundo ouve perto) e pancada quando acerta
	somVento = { id = "rbxassetid://132176641904643", volume = 0.55, tom = 1.05 },
	somPancada = { id = "rbxassetid://109316755832781", volume = 0.9, tom = 1 },
	tranco = { cima = 1.1, lado = 0.8, acerto = 2.2 }, -- tranco da câmera em 1ª pessoa (graus)
}

--[[
	GOLPES DAS ARMAS BRANCAS (ReplicatedStorage/GolpeBranco.lua; pedido do Felipe 04/12/2026: "as armas brancas
	precisam fazer barulho também e a animação de golpe parecida com a da vida real").
	Cada arma tem `golpe` (estilo abaixo) e `acerto` (som quando pega: "lamina" ou "contundente") em Config.Armas.
	Golpes de verdade (pesquisa): faca = estocada reta e corte de lado (ângulos de ataque do manual do exército);
	martelo/cano/machadinha = golpe diagonal de cima para baixo e de lado; taco/pá = giro na horizontal com as duas
	mãos e o tronco girando; marreta/machado grande = por cima da cabeça, a mão de cima desliza até a de baixo no
	impacto; lança = estocada, a mão de trás empurra e a da frente guia; katana = kesa-giri (do ombro direito até o
	quadril esquerdo) e o corte subindo de volta.
	COMO OS NÚMEROS FUNCIONAM (tudo no espaço do tronco, a partir do OMBRO DIREITO; x = direita, y = cima,
	z = trás, então a frente é z negativo; 1 = o braço esticado inteiro):
	  mao = onde fica o cabo · ponta = para onde a arma aponta · braco = para onde os nós dos dedos apontam
	  (sem `braco`: segue o braço) · esq = mão esquerda no cabo (fração do comprimento da arma a partir da mão
	  direita; negativo = mais para baixo; sem `esq` = uma mão só) · tronco = giro da cintura (graus, + = vira para a
	  esquerda) · inclinar = tronco para a frente (graus) · polo = para onde aponta o cotovelo direito.
	  t = momento (0 a 1 da duração do golpe); o 1º e o último quadro são a pose de descanso. `impacto` = quadro em
	  que o golpe acerta: o servidor só dá o dano nesse momento e o som do vento toca logo antes.
	A duração do golpe = cadencia da arma × `fracaoCadencia`. Variantes se alternam a cada golpe.
]]
Config.GolpesBrancos = {
	fracaoCadencia = 0.92,
	-- 1ª pessoa (só para quem segura, câmera na cabeça): o descanso sobe/vem para a frente para a arma aparecer na tela
	-- (mao = {lado, cima, frente negativa} em "braços"; `repouso1p` na arma passa por cima)
	-- (Felipe, 08/12/2026: "armas brancas mais pra direita como as armas"): mão no canto de baixo à direita e a ponta
	-- quase em pé, um pouco para a frente (`ponta` = direção, no lugar da do estilo). Conferido: katana, faca, marreta.
	repouso1p = { mao = { 0.55, 0.34, -0.3 }, ponta = { 0.05, 0.8, -0.6 } },
	duracaoMin = 0.3,
	duracaoMax = 1.3,
	estilos = {
		-- FACAS (faca de cozinha, adaga, kunai, faca de combate): estocada e corte de lado, rápidos
		faca = {
			peso = "leve",
			repouso = { mao = { -0.1, -0.5, -0.55 }, ponta = { 0, 0.6, -1 } },
			variantes = {
				{ -- estocada reta no peito
					impacto = 2,
					quadros = {
						{ t = 0.25, mao = { 0, -0.55, -0.05 }, ponta = { 0, 0.3, -1 }, tronco = -15 },
						{ t = 0.45, mao = { -0.25, -0.2, -0.9 }, ponta = { -0.1, 0.25, -1 }, tronco = 20, inclinar = 8 },
						{ t = 0.6, mao = { -0.25, -0.22, -0.86 }, ponta = { -0.1, 0.2, -1 }, tronco = 18, inclinar = 7 },
					},
				},
				{ -- corte de lado (da direita para a esquerda, na altura do peito)
					impacto = 2,
					quadros = {
						{ t = 0.25, mao = { 0.25, -0.2, -0.45 }, ponta = { 0.7, 0.3, -0.7 }, tronco = -25 },
						{ t = 0.45, mao = { -0.5, -0.25, -0.75 }, ponta = { -0.6, 0.15, -0.8 }, tronco = 22 },
						{ t = 0.62, mao = { -0.72, -0.35, -0.45 }, ponta = { -1, 0, 0.1 }, tronco = 35 },
					},
				},
			},
		},
		-- UMA MÃO (martelo, chave de roda, pé de cabra, cano, cassetete, machadinhas, machete, maça):
		-- de cima para baixo na diagonal e de lado na altura da cabeça
		umaMao = {
			peso = "medio",
			repouso = { mao = { 0, -0.62, -0.35 }, ponta = { 0.1, 0.9, -0.5 } },
			variantes = {
				{ -- diagonal de cima (por cima do ombro direito até o quadril esquerdo)
					impacto = 2,
					quadros = {
						{ t = 0.35, mao = { 0.05, 0.55, 0.15 }, ponta = { 0.2, 0.15, 1 }, braco = { 0, 1, 0 }, tronco = -20, inclinar = -5, polo = { 1, 0.2, 0.3 } },
						{ t = 0.55, mao = { -0.35, -0.12, -0.9 }, ponta = { -0.3, 0.5, -0.8 }, tronco = 20, inclinar = 10 },
						{ t = 0.72, mao = { -0.55, -0.55, -0.45 }, ponta = { -0.5, -0.6, -0.6 }, tronco = 30, inclinar = 12 },
					},
				},
				{ -- de lado, na altura da cabeça
					impacto = 2,
					quadros = {
						{ t = 0.33, mao = { 0.35, 0.1, 0.1 }, ponta = { 0.3, 0.5, 0.8 }, tronco = -30, polo = { 1, -0.3, 0.5 } },
						{ t = 0.52, mao = { -0.4, -0.05, -0.9 }, ponta = { -0.7, 0.25, -0.65 }, tronco = 20 },
						{ t = 0.7, mao = { -0.75, -0.2, -0.4 }, ponta = { -0.7, 0, 0.7 }, tronco = 38 },
					},
				},
			},
		},
		-- TACO / PÁ: giro na horizontal com as duas mãos (o tronco gira junto), o taco descansa no ombro
		taco = {
			peso = "pesado",
			repouso = { mao = { 0.15, -0.75, -0.55 }, ponta = { 0.55, 0.6, -0.6 }, esq = -0.13 }, -- taco/pá baixos e à direita (antes cruzavam o rosto)
			variantes = {
				{
					impacto = 2,
					quadros = {
						{ t = 0.35, mao = { -0.35, -0.3, 0.05 }, ponta = { 0.4, 0.75, 0.6 }, esq = -0.13, tronco = -35 },
						{ t = 0.55, mao = { -0.5, -0.4, -0.6 }, ponta = { -0.2, 0.1, -1 }, esq = -0.13, tronco = 15 },
						{ t = 0.74, mao = { -0.7, -0.3, -0.35 }, ponta = { -0.7, 0.4, 0.6 }, esq = -0.13, tronco = 45 },
					},
				},
			},
		},
		-- PESADO (marreta, machado grande, machado de bombeiro, martelo de guerra): por cima da cabeça com as
		-- duas mãos (a mão de cima desliza até a de baixo no impacto) e, alternando, o giro de lado
		pesado = {
			peso = "pesado",
			repouso = { mao = { -0.15, -0.65, -0.4 }, ponta = { -0.55, 0.8, -0.25 }, esq = 0.35 },
			variantes = {
				{ -- por cima da cabeça
					impacto = 2,
					quadros = {
						{ t = 0.4, mao = { -0.45, 0.7, 0.1 }, ponta = { 0.05, 0.1, 1 }, braco = { 0, 1, 0 }, esq = 0.15, tronco = -10, inclinar = -10, polo = { 1, 0.5, 0 } },
						{ t = 0.6, mao = { -0.45, -0.38, -0.72 }, ponta = { 0, 0.4, -1 }, esq = -0.12, tronco = 5, inclinar = 18 },
						{ t = 0.78, mao = { -0.55, -0.65, -0.4 }, ponta = { 0, -0.8, -0.6 }, esq = -0.12, inclinar = 25 },
					},
				},
				{ -- de lado (como o taco, mais devagar)
					impacto = 2,
					quadros = {
						{ t = 0.4, mao = { -0.3, -0.3, 0.05 }, ponta = { 0.4, 0.7, 0.6 }, esq = -0.13, tronco = -40 },
						{ t = 0.6, mao = { -0.5, -0.42, -0.6 }, ponta = { -0.2, 0.05, -1 }, esq = -0.13, tronco = 15, inclinar = 8 },
						{ t = 0.78, mao = { -0.7, -0.35, -0.35 }, ponta = { -0.7, 0.3, 0.6 }, esq = -0.13, tronco = 45 },
					},
				},
			},
		},
		-- LANÇA: estocada com as duas mãos; a de trás empurra e passa pela da frente
		lanca = {
			peso = "medio",
			repouso = { mao = { -0.4, -0.6, -0.05 }, ponta = { 0, 0.12, -1 }, braco = { 0, -1, 0 }, esq = 0.25 },
			variantes = {
				{
					impacto = 2,
					quadros = {
						{ t = 0.3, mao = { -0.2, -0.6, 0.25 }, ponta = { -0.18, 0.12, -1 }, braco = { 0, -1, 0 }, esq = 0.27, tronco = -10 },
						{ t = 0.5, mao = { -0.58, -0.4, -0.5 }, ponta = { 0.27, 0.08, -1 }, braco = { 0, -1, 0 }, esq = 0.1, tronco = 15, inclinar = 12 },
						{ t = 0.62, mao = { -0.58, -0.42, -0.46 }, ponta = { 0.25, 0.06, -1 }, braco = { 0, -1, 0 }, esq = 0.12, tronco = 14, inclinar = 10 },
					},
				},
			},
		},
		-- KATANA: kesa-giri (do alto do ombro direito até o quadril esquerdo) e o corte subindo de volta
		katana = {
			peso = "medio",
			repouso = { mao = { -0.5, -0.5, -0.5 }, ponta = { -0.1, 0.55, -1 }, esq = -0.12 },
			variantes = {
				{ -- kesa-giri, descendo
					impacto = 2,
					quadros = {
						{ t = 0.35, mao = { -0.3, 0.6, -0.05 }, ponta = { 0.3, 0.5, 0.8 }, braco = { 0, 1, 0 }, esq = -0.12, tronco = -15, polo = { 1, 0.3, 0 } },
						{ t = 0.52, mao = { -0.6, -0.2, -0.65 }, ponta = { -0.4, -0.1, -1 }, esq = -0.12, tronco = 15, inclinar = 8 },
						{ t = 0.7, mao = { -0.55, -0.6, -0.45 }, ponta = { -0.6, -0.6, -0.3 }, esq = -0.12, tronco = 25, inclinar = 12 },
					},
				},
				{ -- subindo (do quadril esquerdo até o alto, à direita)
					impacto = 2,
					quadros = {
						{ t = 0.3, mao = { -0.6, -0.6, -0.45 }, ponta = { -0.5, -0.6, 0.4 }, esq = -0.12, tronco = 25 },
						{ t = 0.5, mao = { -0.42, -0.1, -0.82 }, ponta = { 0.4, 0.5, -0.8 }, esq = -0.12, tronco = -5 },
						{ t = 0.68, mao = { -0.25, 0.4, -0.6 }, ponta = { 0.6, 0.7, 0.2 }, esq = -0.12, tronco = -20 },
					},
				},
			},
		},
	},
	-- SONS (todos da Creator Store, conferidos carregando no Studio em 04/12/2026)
	vento = { -- toca em quem golpeia, logo antes do impacto (todo mundo perto ouve)
		leve = { id = "rbxassetid://107298977365340", volume = 0.6, tom = 1.1 },
		medio = { id = "rbxassetid://81539192980480", volume = 0.6, tom = 1 },
		medioLamina = { id = "rbxassetid://5789211405", volume = 0.55, tom = 1 },
		pesado = { id = "rbxassetid://87839434436077", volume = 0.75, tom = 0.8 },
	},
	acerto = { -- toca no corpo de quem apanhou (sorteia um da lista)
		lamina = {
			{ id = "rbxassetid://137196621007562", volume = 0.9, tom = 1 },
			{ id = "rbxassetid://82617264345550", volume = 0.7, tom = 1.05 },
		},
		contundente = {
			{ id = "rbxassetid://9113502635", volume = 0.9, tom = 1.05 },
			{ id = "rbxassetid://9113489105", volume = 0.8, tom = 1 },
		},
	},
}

Config.ArmaInicial = nil -- ninguém começa armado: compre a pistola com o dinheiro do trabalho

--[[
	ITENS (aparecem no inventário, tecla TAB)
	tipo: "municao" (usada ao recarregar), "roubado" (vende no receptador),
	      "consumivel" (usa pelo inventário)
	pacote: quantas unidades vêm numa compra
]]
Config.Itens = {
	Municao9mm = { nome = "Munição 9mm", emoji = "🔹", tipo = "municao", pacote = 30, preco = 150, ordem = 1 },
	Cartucho12 = { nome = "Cartucho calibre 12", emoji = "🔸", tipo = "municao", pacote = 12, preco = 300, ordem = 2 },
	Municao556 = { nome = "Munição 5.56", emoji = "🔺", tipo = "municao", pacote = 30, preco = 600, ordem = 3 },
	Municao45 = { nome = "Munição .45/.38", emoji = "🔶", tipo = "municao", pacote = 14, preco = 350, ordem = 4 },
	Municao762 = { nome = "Munição 7.62 (sniper)", emoji = "🔻", tipo = "municao", pacote = 10, preco = 1200, ordem = 5 },
	Municao338 = { nome = "Munição .338 (AWP)", emoji = "🔻", tipo = "municao", pacote = 10, preco = 3000, ordem = 5.5 },
	Pedras = { nome = "Pedras (estilingue)", emoji = "🪨", tipo = "municao", pacote = 20, preco = 20, ordem = 6 },
	-- itens roubados (joalheria), por raridade: comum < normal < raro < lendário
	Brinco = { nome = "Brinco de prata", emoji = "✨", tipo = "roubado", raridade = "comum", valor = 50, ordem = 8 },
	AnelPrata = { nome = "Anel de prata", emoji = "💍", tipo = "roubado", raridade = "comum", valor = 70, ordem = 9 },
	Joia = { nome = "Anel de ouro", emoji = "💍", tipo = "roubado", raridade = "raro", valor = 220, ordem = 10 },
	CorrenteOuro = { nome = "Corrente de ouro", emoji = "📿", tipo = "roubado", raridade = "raro", valor = 260, ordem = 11 },
	Relogio = { nome = "Relógio de luxo", emoji = "⌚", tipo = "roubado", raridade = "epico", valor = 450, ordem = 12 },
	Colar = { nome = "Colar de diamante", emoji = "💎", tipo = "roubado", raridade = "epico", valor = 600, ordem = 13 },
	DiamanteRosa = { nome = "Diamante rosa", emoji = "💎", tipo = "roubado", raridade = "lendario", valor = 1200, ordem = 14 },
	RelogioCravejado = { nome = "Relógio cravejado", emoji = "⌚", tipo = "roubado", raridade = "lendario", valor = 1400, ordem = 15 },
	Marmita = { nome = "Marmita", emoji = "🍱", tipo = "consumivel", cura = 40, preco = 40, pacote = 1, ordem = 20 },
	Energetico = { nome = "Energético", emoji = "🥤", tipo = "consumivel", energia = true, preco = 30, pacote = 1, ordem = 21 },
	-- UTILITÁRIOS (loja de armas): G granada · T molotov · H bandagem · B blindagem (números em Config.Utilitarios)
	-- max = quantos dá para carregar (a loja recusa passar disso). Caem ao morrer, como os outros itens.
	Granada = { nome = "Granada", emoji = "💣", tipo = "utilitario", preco = 4000, pacote = 1, max = 3, ordem = 22, descricao = "Tecla G: joga e explode em 2,8 s (até 90 de dano)" },
	Molotov = { nome = "Coquetel molotov", emoji = "🔥", tipo = "utilitario", preco = 2000, pacote = 1, max = 3, ordem = 23, descricao = "Tecla T: quebra e deixa o chão pegando fogo por 8 s" },
	Bandagem = { nome = "Bandagem", emoji = "🩹", tipo = "utilitario", preco = 600, pacote = 1, max = 5, ordem = 24, descricao = "Tecla H: +35 de vida em 2,5 s (anda devagar enquanto usa)" },
	Blindagem = { nome = "Placa de blindagem", emoji = "🛡", tipo = "utilitario", preco = 5000, pacote = 1, max = 3, ordem = 25, descricao = "Tecla B: recupera 40% do colete (precisa estar de colete)" },
	-- peixes (pesqueiro): vendidos na peixaria, dinheiro limpo
	Lambari = { nome = "Lambari", emoji = "🐟", tipo = "peixe", valor = 25, ordem = 30 },
	Tilapia = { nome = "Tilápia", emoji = "🐟", tipo = "peixe", valor = 45, ordem = 31 },
	Tucunare = { nome = "Tucunaré", emoji = "🐠", tipo = "peixe", raridade = "raro", valor = 90, ordem = 32 },
	Dourado = { nome = "Dourado", emoji = "🐡", tipo = "peixe", raridade = "epico", valor = 250, ordem = 33 },
	-- achados em caixas e baús (Config.Caixas): vendidos no receptador
	Fone = { nome = "Fone de ouvido", emoji = "🎧", tipo = "roubado", raridade = "comum", valor = 90, ordem = 50 },
	Perfume = { nome = "Perfume importado", emoji = "🧴", tipo = "roubado", raridade = "comum", valor = 120, ordem = 51 },
	Celular = { nome = "Celular", emoji = "📱", tipo = "roubado", raridade = "raro", valor = 150, ordem = 52 },
	Tenis = { nome = "Tênis de marca", emoji = "👟", tipo = "roubado", raridade = "raro", valor = 250, ordem = 53 },
	Notebook = { nome = "Notebook", emoji = "💻", tipo = "roubado", raridade = "epico", valor = 900, ordem = 54 },
	BolsaGrife = { nome = "Bolsa de grife", emoji = "👜", tipo = "roubado", raridade = "epico", valor = 1200, ordem = 55 },
	BarraOuro = { nome = "Barra de ouro", emoji = "🧈", tipo = "roubado", raridade = "lendario", valor = 3000, ordem = 56 },
	-- ferramentas de roubo (raras): abrem os cofres
	-- achados das caixas de cada lugar (Config.Caixas.lugares[x].itens), 04/12/2026
	GarrafaVodka = { nome = "Garrafa de vodka", emoji = "🍾", tipo = "roubado", raridade = "comum", valor = 40, ordem = 70 },
	Narguile = { nome = "Narguilé", emoji = "💨", tipo = "roubado", raridade = "comum", valor = 60, ordem = 71 },
	Champanhe = { nome = "Champanhe", emoji = "🍾", tipo = "roubado", raridade = "raro", valor = 260, ordem = 72 },
	CaixaDeSom = { nome = "Caixa de som", emoji = "🔊", tipo = "roubado", raridade = "epico", valor = 900, ordem = 73 },
	RelogioLuxoClube = { nome = "Relógio do DJ", emoji = "⌚", tipo = "roubado", raridade = "lendario", valor = 4000, ordem = 74 },
	Talheres = { nome = "Talheres", emoji = "🍴", tipo = "roubado", raridade = "comum", valor = 30, ordem = 75 },
	VinhoBarato = { nome = "Vinho barato", emoji = "🍷", tipo = "roubado", raridade = "comum", valor = 45, ordem = 76 },
	VinhoCaro = { nome = "Vinho caro", emoji = "🍷", tipo = "roubado", raridade = "raro", valor = 300, ordem = 77 },
	FacaChef = { nome = "Faca de chef", emoji = "🔪", tipo = "roubado", raridade = "epico", valor = 800, ordem = 78 },
	Caviar = { nome = "Caviar", emoji = "🥫", tipo = "roubado", raridade = "lendario", valor = 3500, ordem = 79 },
	OleoMotor = { nome = "Óleo de motor", emoji = "🛢", tipo = "roubado", raridade = "comum", valor = 35, ordem = 80 },
	Cigarros = { nome = "Maço de cigarros", emoji = "🚬", tipo = "roubado", raridade = "comum", valor = 25, ordem = 81 },
	BateriaCarro = { nome = "Bateria de carro", emoji = "🔋", tipo = "roubado", raridade = "raro", valor = 240, ordem = 82 },
	RadioCarro = { nome = "Rádio de carro", emoji = "📻", tipo = "roubado", raridade = "epico", valor = 750, ordem = 83 },
	CartaoCombustivel = { nome = "Cartão de combustível", emoji = "💳", tipo = "roubado", raridade = "lendario", valor = 3000, ordem = 84 },
	CeraCarro = { nome = "Cera automotiva", emoji = "🧽", tipo = "roubado", raridade = "comum", valor = 30, ordem = 85 },
	ShampooCarro = { nome = "Shampoo automotivo", emoji = "🧴", tipo = "roubado", raridade = "comum", valor = 25, ordem = 86 },
	Aspirador = { nome = "Aspirador", emoji = "🌀", tipo = "roubado", raridade = "raro", valor = 280, ordem = 87 },
	LavadoraPressao = { nome = "Lavadora de alta pressão", emoji = "💦", tipo = "roubado", raridade = "epico", valor = 850, ordem = 88 },
	ChaveEsportivo = { nome = "Chave de carro esportivo", emoji = "🔑", tipo = "roubado", raridade = "lendario", valor = 4500, ordem = 89 },
	SabaoEmPo = { nome = "Sabão em pó", emoji = "🧼", tipo = "roubado", raridade = "comum", valor = 20, ordem = 90 },
	Amaciante = { nome = "Amaciante", emoji = "🧴", tipo = "roubado", raridade = "comum", valor = 20, ordem = 91 },
	RoupaMarca = { nome = "Roupa de marca", emoji = "👕", tipo = "roubado", raridade = "raro", valor = 220, ordem = 92 },
	JaquetaCouro = { nome = "Jaqueta de couro", emoji = "🧥", tipo = "roubado", raridade = "epico", valor = 700, ordem = 93 },
	CasacoPele = { nome = "Casaco de pele", emoji = "🧥", tipo = "roubado", raridade = "lendario", valor = 3200, ordem = 94 },
	Carimbo = { nome = "Carimbo do banco", emoji = "🗳", tipo = "roubado", raridade = "comum", valor = 30, ordem = 95 },
	Calculadora = { nome = "Calculadora", emoji = "🧮", tipo = "roubado", raridade = "comum", valor = 40, ordem = 96 },
	MacoNotas = { nome = "Maço de notas marcadas", emoji = "💵", tipo = "roubado", raridade = "raro", valor = 350, ordem = 97 },
	Titulos = { nome = "Títulos ao portador", emoji = "📜", tipo = "roubado", raridade = "lendario", valor = 6000, ordem = 98 },
	Hidratante = { nome = "Hidratante", emoji = "🧴", tipo = "roubado", raridade = "comum", valor = 25, ordem = 100 },
	GelCabelo = { nome = "Gel de cabelo", emoji = "💈", tipo = "roubado", raridade = "comum", valor = 20, ordem = 101 },
	Tesoura = { nome = "Tesoura de barbeiro", emoji = "✂", tipo = "roubado", raridade = "comum", valor = 45, ordem = 102 },
	Maquininha = { nome = "Maquininha de cortar", emoji = "💈", tipo = "roubado", raridade = "raro", valor = 260, ordem = 103 },
	Secador = { nome = "Secador profissional", emoji = "💨", tipo = "roubado", raridade = "epico", valor = 700, ordem = 104 },
	NavalhaOuro = { nome = "Navalha de ouro", emoji = "🪒", tipo = "roubado", raridade = "lendario", valor = 3500, ordem = 105 },
	Coldre = { nome = "Coldre de couro", emoji = "🧷", tipo = "roubado", raridade = "comum", valor = 50, ordem = 106 },
	Binoculo = { nome = "Binóculo", emoji = "🔭", tipo = "roubado", raridade = "epico", valor = 900, ordem = 107 },
	Chaveiro = { nome = "Chaveiro", emoji = "🔑", tipo = "roubado", raridade = "comum", valor = 20, ordem = 108 },
	Aromatizante = { nome = "Aromatizante", emoji = "🌲", tipo = "roubado", raridade = "comum", valor = 15, ordem = 109 },
	Calota = { nome = "Calota cromada", emoji = "⚙", tipo = "roubado", raridade = "raro", valor = 300, ordem = 110 },
	CentralMultimidia = { nome = "Central multimídia", emoji = "📺", tipo = "roubado", raridade = "epico", valor = 1100, ordem = 111 },
	VolanteEsportivo = { nome = "Volante esportivo", emoji = "🏎", tipo = "roubado", raridade = "lendario", valor = 5000, ordem = 112 },
	Cafe = { nome = "Garrafa de café", emoji = "☕", tipo = "roubado", raridade = "comum", valor = 15, ordem = 113 },
	Rosquinha = { nome = "Caixa de rosquinhas", emoji = "🍩", tipo = "roubado", raridade = "comum", valor = 20, ordem = 114 },
	Algemas = { nome = "Algemas", emoji = "⛓", tipo = "roubado", raridade = "raro", valor = 250, ordem = 115 },
	RadioPolicia = { nome = "Rádio da polícia", emoji = "📻", tipo = "roubado", raridade = "epico", valor = 1000, ordem = 116 },
	DistintivoOuro = { nome = "Distintivo de ouro", emoji = "🎖", tipo = "roubado", raridade = "lendario", valor = 4000, ordem = 117 },
	-- achados dos LUGARES ABERTOS (Config.Caixas.tipos), 04/12/2026
	RadioVelho = { nome = "Rádio velho", emoji = "📻", tipo = "roubado", raridade = "comum", valor = 30, ordem = 118 },
	FerroPassar = { nome = "Ferro de passar", emoji = "🔌", tipo = "roubado", raridade = "comum", valor = 25, ordem = 119 },
	Videogame = { nome = "Videogame", emoji = "🎮", tipo = "roubado", raridade = "raro", valor = 300, ordem = 120 },
	JoiasVovo = { nome = "Joias da vovó", emoji = "💍", tipo = "roubado", raridade = "epico", valor = 850, ordem = 121 },
	QuadroRaro = { nome = "Quadro raro", emoji = "🖼", tipo = "roubado", raridade = "lendario", valor = 3800, ordem = 122 },
	FiosCobre = { nome = "Fios de cobre", emoji = "🔌", tipo = "roubado", raridade = "comum", valor = 40, ordem = 123 },
	CaixaFerramentas = { nome = "Caixa de ferramentas", emoji = "🧰", tipo = "roubado", raridade = "comum", valor = 50, ordem = 124 },
	Furadeira = { nome = "Furadeira", emoji = "🔧", tipo = "roubado", raridade = "raro", valor = 280, ordem = 125 },
	Gerador = { nome = "Gerador a diesel", emoji = "⚡", tipo = "roubado", raridade = "epico", valor = 950, ordem = 126 },
	CargaEletronicos = { nome = "Carga de eletrônicos", emoji = "📦", tipo = "roubado", raridade = "lendario", valor = 4200, ordem = 127 },
	Pneu = { nome = "Pneu", emoji = "⚫", tipo = "roubado", raridade = "comum", valor = 45, ordem = 128 },
	Catalisador = { nome = "Catalisador", emoji = "🔩", tipo = "roubado", raridade = "raro", valor = 320, ordem = 129 },
	KitTurbo = { nome = "Kit turbo", emoji = "🏁", tipo = "roubado", raridade = "epico", valor = 950, ordem = 130 },
	RodasCromadas = { nome = "Rodas cromadas", emoji = "💿", tipo = "roubado", raridade = "lendario", valor = 4000, ordem = 131 },
	Latinhas = { nome = "Saco de latinhas", emoji = "🥫", tipo = "roubado", raridade = "comum", valor = 10, ordem = 132 },
	RadioAmador = { nome = "Rádio amador", emoji = "📡", tipo = "roubado", raridade = "raro", valor = 260, ordem = 133 },
	ColecaoMoedas = { nome = "Coleção de moedas", emoji = "🏅", tipo = "roubado", raridade = "epico", valor = 900, ordem = 134 },
	PepitaOuro = { nome = "Pepita de ouro", emoji = "💰", tipo = "roubado", raridade = "lendario", valor = 3600, ordem = 135 },
	-- achados dos barracos das comunidades (Config.Caixas.tipos.Barraco)
	BotijaoGas = { nome = "Botijão de gás", emoji = "🛢", tipo = "roubado", raridade = "comum", valor = 45, ordem = 136 },
	TVTubo = { nome = "TV de tubo", emoji = "📺", tipo = "roubado", raridade = "comum", valor = 35, ordem = 137 },
	Ventilador = { nome = "Ventilador", emoji = "🌀", tipo = "roubado", raridade = "comum", valor = 30, ordem = 138 },
	CaixaSomParedao = { nome = "Caixa de som de paredão", emoji = "🔊", tipo = "roubado", raridade = "raro", valor = 320, ordem = 139 },
	CorrentePrata = { nome = "Corrente de prata grossa", emoji = "⛓", tipo = "roubado", raridade = "epico", valor = 850, ordem = 140 },
	DolaresEscondidos = { nome = "Maço de dólares escondido", emoji = "💵", tipo = "roubado", raridade = "lendario", valor = 3800, ordem = 141 },
	-- MERCADORIA DE CONTRABANDO (Config.Contrabando): compra com o fornecedor das comunidades, vende nos compradores do
	-- Centro e do Bairro Nobre. preco = o pacote no fornecedor; valor = quanto vale CADA UMA no comprador (antes da
	-- variação do dia); max = quanto dá para carregar (cai ao morrer, como todo item).
	CelularPirata = { nome = "Celular paraguaio", emoji = "📱", tipo = "contrabando", raridade = "comum", preco = 200, pacote = 5, valor = 75, max = 20, ordem = 150 },
	TenisReplica = { nome = "Tênis réplica", emoji = "👟", tipo = "contrabando", raridade = "comum", preco = 300, pacote = 5, valor = 115, max = 20, ordem = 151 },
	RelogioFalso = { nome = "Relógio falsificado", emoji = "⌚", tipo = "contrabando", raridade = "raro", preco = 500, pacote = 5, valor = 190, max = 20, ordem = 152 },
	PerfumeContrabando = { nome = "Perfume contrabandeado", emoji = "🧴", tipo = "contrabando", raridade = "raro", preco = 750, pacote = 5, valor = 290, max = 20, ordem = 153 },
	VideogamePirata = { nome = "Videogame desbloqueado", emoji = "🎮", tipo = "contrabando", raridade = "epico", preco = 1250, pacote = 5, valor = 480, max = 15, ordem = 154 },
	EletronicosSemNota = { nome = "Caixa de eletrônicos sem nota", emoji = "📦", tipo = "contrabando", raridade = "epico", preco = 2000, pacote = 5, valor = 780, max = 10, ordem = 155 },
	Chave = { nome = "Chave de cofre", emoji = "🔑", tipo = "ferramenta", raridade = "epico", ordem = 60 },
	Esmerilhadeira = { nome = "Esmerilhadeira", emoji = "⚙", tipo = "ferramenta", raridade = "lendario", ordem = 61 },
	VaraDePesca = { nome = "Vara de pescar", emoji = "🎣", tipo = "ferramenta", ordem = 62 },
	-- acessórios de arma (Config.Acessorios): compra na loja de armas, instala pelo app Mochila
	MiraHolo = { nome = "Mira holográfica", emoji = "🔴", tipo = "acessorio", preco = 5000, pacote = 1, ordem = 70,
		descricao = "Ponto vermelho: mira mais limpa e um pouco mais de zoom" },
	Luneta = { nome = "Luneta 4x", emoji = "🔭", tipo = "acessorio", preco = 15000, pacote = 1, ordem = 71,
		descricao = "Zoom forte para longe (só AK-47)" },
	Silenciador = { nome = "Silenciador", emoji = "🔇", tipo = "acessorio", preco = 10000, pacote = 1, ordem = 72,
		descricao = "Tiro baixinho e sem clarão no cano" },
	PenteEstendido = { nome = "Pente estendido", emoji = "📦", tipo = "acessorio", preco = 6000, pacote = 1, ordem = 73,
		descricao = "+50% de balas no pente" },
	Empunhadura = { nome = "Empunhadura", emoji = "✊", tipo = "acessorio", preco = 8000, pacote = 1, ordem = 74,
		descricao = "-25% de recuo e espalha menos" },
}

-- O que cada balcão vende. tipo: "arma", "item" ou "colete"
Config.Lojas = {
	BalcaoLoja = {
		titulo = "🔫 LOJA DE ARMAS",
		produtos = {
			{ tipo = "arma", id = "Pistola" }, { tipo = "arma", id = "Escopeta" },
			{ tipo = "arma", id = "Submetralhadora" }, { tipo = "arma", id = "Fuzil" },
			{ tipo = "item", id = "Municao9mm" }, { tipo = "item", id = "Cartucho12" },
			{ tipo = "item", id = "Municao556" }, { tipo = "colete" }, { tipo = "capacete" },
			{ tipo = "item", id = "Municao45" }, { tipo = "item", id = "Municao762" }, { tipo = "item", id = "Municao338" }, { tipo = "item", id = "Pedras" },
			{ tipo = "arma", id = "Beretta" }, { tipo = "arma", id = "Revolver" }, { tipo = "arma", id = "DesertEagle" }, { tipo = "arma", id = "CanoSerrado" }, { tipo = "arma", id = "MP5" }, { tipo = "arma", id = "Sniper" }, { tipo = "arma", id = "AWP" }, { tipo = "arma", id = "Estilingue" }, { tipo = "arma", id = "FacaCozinha" }, { tipo = "arma", id = "Adaga" }, { tipo = "arma", id = "Kunai" }, { tipo = "arma", id = "FacaCombate" }, { tipo = "arma", id = "CanoEnferrujado" }, { tipo = "arma", id = "Martelo" }, { tipo = "arma", id = "ChaveDeRoda" }, { tipo = "arma", id = "Pa" }, { tipo = "arma", id = "PeDeCabra" }, { tipo = "arma", id = "Cassetete" }, { tipo = "arma", id = "Machadinha" }, { tipo = "arma", id = "MachadinhaTatica" }, { tipo = "arma", id = "TacoPregos" }, { tipo = "arma", id = "Machete" }, { tipo = "arma", id = "Lanca" }, { tipo = "arma", id = "Maca" }, { tipo = "arma", id = "MachadoBombeiro" }, { tipo = "arma", id = "Marreta" }, { tipo = "arma", id = "MarteloGuerra" }, { tipo = "arma", id = "MachadoGrande" }, { tipo = "arma", id = "Katana" },
			{ tipo = "item", id = "MiraHolo" }, { tipo = "item", id = "Luneta" }, { tipo = "item", id = "Silenciador" },
			{ tipo = "item", id = "PenteEstendido" }, { tipo = "item", id = "Empunhadura" },
			{ tipo = "item", id = "Granada" }, { tipo = "item", id = "Molotov" }, { tipo = "item", id = "Bandagem" }, { tipo = "item", id = "Blindagem" },
			{ tipo = "caixa", id = "CaixaRua" }, { tipo = "caixa", id = "CaixaCrime" }, { tipo = "caixa", id = "CaixaChefe" },
			{ tipo = "conserto" }, -- aba 🔧 Consertar (Config.Durabilidade)
		},
	},
	BalcaoConveniencia = {
		titulo = "⛽ CONVENIÊNCIA DO POSTO",
		produtos = { { tipo = "item", id = "Energetico" }, { tipo = "item", id = "Marmita" } },
	},
	BalcaoRestaurante = {
		titulo = "🍽 RESTAURANTE",
		produtos = { { tipo = "item", id = "Marmita" } },
	},
	-- bancas dos fornecedores de contrabando (montadas pelo Favela.lua; o Contrabando.lua registra na Loja).
	-- pagaSujo = cobra primeiro do dinheiro sujo da bolsa, o que faltar sai do banco. semBalcao = não procura no mapa.
	FornecedorMorroVelho = {
		titulo = "📦 BANCA DO TIO JUCA", pagaSujo = true, semBalcao = true,
		produtos = { { tipo = "item", id = "CelularPirata" }, { tipo = "item", id = "TenisReplica" }, { tipo = "item", id = "RelogioFalso" },
			{ tipo = "item", id = "PerfumeContrabando" }, { tipo = "item", id = "VideogamePirata" }, { tipo = "item", id = "EletronicosSemNota" } },
	},
	FornecedorVilaEsperanca = {
		titulo = "📦 BANCA DA DONA RÔ", pagaSujo = true, semBalcao = true,
		produtos = { { tipo = "item", id = "CelularPirata" }, { tipo = "item", id = "TenisReplica" }, { tipo = "item", id = "RelogioFalso" },
			{ tipo = "item", id = "PerfumeContrabando" }, { tipo = "item", id = "VideogamePirata" }, { tipo = "item", id = "EletronicosSemNota" } },
	},
}

--[[
	MERCADO NEGRO (pedido do Felipe, 05/12/2026: "dinheiro sujo não dá pra gastar com nada"): um vendedor escondido
	num barraco de cada comunidade (Favela.lua monta, Contrabando.lua põe o NPC) vende TUDO da loja de armas
	(armas, munição, colete, capacete, acessórios, utilitários) SÓ por dinheiro SUJO, com o preço × multiplicador.
	Sem ícone no mapa (como os receptadores). A lavagem continua valendo a pena: o banco compra mais barato.
]]
Config.MercadoNegro = {
	multiplicador = 1.3, -- 30% mais caro que a loja de armas
	vendedores = {
		MorroVelho = { nome = "Zé Pólvora", pele = Color3.fromRGB(150, 102, 70), camisa = Color3.fromRGB(30, 30, 32), calca = Color3.fromRGB(45, 55, 40) },
		VilaEsperanca = { nome = "Sombra", pele = Color3.fromRGB(90, 58, 40), camisa = Color3.fromRGB(110, 20, 25), calca = Color3.fromRGB(28, 28, 30) },
	},
}
for id in Config.MercadoNegro.vendedores do
	Config.Lojas["MercadoNegro" .. id] = {
		titulo = "🔫 MERCADO NEGRO", soSujo = true, semBalcao = true, multiplicador = Config.MercadoNegro.multiplicador,
		produtos = Config.Lojas.BalcaoLoja.produtos,
	}
end

-- preço de um produto naquela loja (o mercado negro cobra mais caro)
function Config.precoLoja(lojaId: string?, preco: number): number
	local loja = lojaId and Config.Lojas[lojaId]
	local mult = loja and loja.multiplicador or 1
	return math.floor(preco * mult + 0.5)
end

-- tipo de arma (abas da loja, durabilidade): pistolas / automaticas / escopetas / snipers / brancas
function Config.categoriaArma(id: string): string
	local a = Config.Armas[id]
	if not a then
		return "pistolas"
	elseif a.tipo == "branca" then
		return "brancas"
	elseif (a.projeteis or 1) > 1 then
		return "escopetas"
	elseif a.municao == "Municao762" or a.municao == "Municao338" then
		return "snipers"
	elseif a.automatica then
		return "automaticas"
	end
	return "pistolas"
end

--[[
	DURABILIDADE DAS ARMAS (Felipe, 08/12/2026: "as armas irem quebrando ou sumirem, ter algum lugar para consertar,
	mas depois de alguns consertos ela simplesmente quebrar por muito uso (AK-47 dourada comprada por Robux não se
	perde... as do pacote caem normalmente)"). Cada tiro/golpe gasta 1 uso (`usos` por tipo; `durabilidade` na arma
	passa por cima). Acabou: a arma fica QUEBRADA (não atira/golpeia) até consertar na loja de armas (aba 🔧 Consertar,
	`precoConserto` × preço da arma). Quem já foi consertada `maxConsertos` vezes e quebra de novo some para sempre.
	Exclusivas de Robux (`naoCai`/`raridadeFixa`/sem preço) nunca gastam. O desgaste vai junto quando a arma cai no chão.
]]
Config.Durabilidade = {
	-- Felipe (08/12/2026): "armas não devem quebrar muito rápido, devem durar um bom tempo por enquanto".
	-- Tiros (ou golpes que acertam) até quebrar: Glock ~ 250 pentes, AK ~ 330 pentes, AWP ~ 160 pentes.
	usos = { pistolas = 3000, automaticas = 10000, escopetas = 1500, snipers = 800, brancas = 2500 },
	maxConsertos = 3,
	precoConserto = 0.2, -- 20% do preço da arma
	precoMinimo = 50,
	aviso = 0.15, -- avisa quando passa a ter menos que isso
}

function Config.armaInquebravel(id: string): boolean
	local a = Config.Armas[id]
	return not a or a.naoCai == true or a.raridadeFixa ~= nil or (a.preco or 0) <= 0
end

function Config.durabilidadeMax(id: string): number
	local a = Config.Armas[id]
	return (a and a.durabilidade) or Config.Durabilidade.usos[Config.categoriaArma(id)] or 500
end

function Config.precoConserto(id: string): number
	local a = Config.Armas[id]
	local D = Config.Durabilidade
	return math.max(D.precoMinimo, math.floor((a and a.preco or 0) * D.precoConserto / 10 + 0.5) * 10)
end

--[[
	CAIXAS DE ARMAS na loja de armas (Felipe, 08/12/2026: "caixas que dá pra comprar na loja de armas, com elas dá
	grandes chances de vir arma branca e uma pequena chance de vir arma (porcentagens tipo 5% dividido de acordo com a
	arma mais barata até mais cara)"). `fogo` = % de vir arma de fogo; o resto é arma branca. Dentro de cada grupo a
	chance de cada arma é proporcional a 1 / preço^`curva` (a mais barata sai mais, a mais cara quase nunca).
	`brancasMin`/`brancasMax` = faixa de preço das brancas daquela caixa. A arma ainda sorteia a raridade normal
	(Config.RaridadeCompra); se já tiver a arma, fica a melhor. As chances aparecem na loja (botão "Chances").
]]
Config.CaixasArmas = {
	curva = 0.5,
	foraDoSorteio = { Estilingue = true, AKDourada = true }, -- estilingue é brinquedo; a dourada é só de Robux
	CaixaRua = { nome = "Caixa de Rua", emoji = "📦", preco = 1500, fogo = 5, brancasMax = 2000,
		desc = "Brancas baratas." },
	CaixaCrime = { nome = "Caixa do Crime", emoji = "🎁", preco = 6000, fogo = 8, brancasMin = 500, brancasMax = 8000,
		desc = "Brancas melhores." },
	CaixaChefe = { nome = "Caixa do Chefe", emoji = "💼", preco = 20000, fogo = 12, brancasMin = 2000,
		desc = "Brancas top (até Katana)." },
}

-- chances de uma caixa: lista { { arma, chance (%) } } da maior chance para a menor (servidor sorteia, loja mostra)
local cacheChances = {}
function Config.chancesCaixa(caixaId: string)
	if cacheChances[caixaId] then
		return cacheChances[caixaId]
	end
	local C = Config.CaixasArmas
	local caixa = C[caixaId]
	if type(caixa) ~= "table" then
		return {}
	end
	local fogo, brancas = {}, {}
	for id, a in Config.Armas do
		if (a.preco or 0) > 0 and not C.foraDoSorteio[id] then
			if a.tipo == "branca" then
				if a.preco >= (caixa.brancasMin or 0) and a.preco <= (caixa.brancasMax or math.huge) then
					table.insert(brancas, id)
				end
			else
				table.insert(fogo, id)
			end
		end
	end
	local lista = {}
	local function dividir(ids, total)
		local soma = 0
		for _, id in ids do
			soma += 1 / Config.Armas[id].preco ^ C.curva
		end
		for _, id in ids do
			table.insert(lista, { arma = id, chance = total * (1 / Config.Armas[id].preco ^ C.curva) / soma })
		end
	end
	dividir(brancas, 100 - caixa.fogo)
	dividir(fogo, caixa.fogo)
	table.sort(lista, function(x, y)
		return x.chance > y.chance
	end)
	cacheChances[caixaId] = lista
	return lista
end

--[[
	NPCs (vendedores e atendentes). Cada um fica atrás do balcão "alvo", de frente para a entrada.
	O "E" daquele lugar (Comprar, Lavar...) passa a ficar no NPC, com o nome dele.
	Cores: pele, camisa e calça (Color3). Não levam dano.
]]
Config.NPCs = {
	{ alvo = "BalcaoLoja", nome = "Zé Bala", papel = "Loja de armas", pele = Color3.fromRGB(150, 100, 70), camisa = Color3.fromRGB(70, 80, 50), calca = Color3.fromRGB(35, 35, 40) },
	{ alvo = "BalcaoConveniencia", nome = "Dona Cida", papel = "Conveniência", pele = Color3.fromRGB(230, 190, 160), camisa = Color3.fromRGB(200, 40, 40), calca = Color3.fromRGB(40, 50, 90) },
	{ alvo = "BalcaoRestaurante", nome = "Chef Juca", papel = "Restaurante", pele = Color3.fromRGB(200, 150, 110), camisa = Color3.fromRGB(240, 240, 240), calca = Color3.fromRGB(30, 30, 30) },
	{ alvo = "BalcaoConcessionaria", nome = "Ricardo", papel = "Vendedor de carros", pele = Color3.fromRGB(240, 200, 170), camisa = Color3.fromRGB(40, 70, 140), calca = Color3.fromRGB(30, 30, 40) },
	{ alvo = "BalcaoBanco", nome = "Sr. Almeida", papel = "Caixa do banco", pele = Color3.fromRGB(110, 75, 55), camisa = Color3.fromRGB(230, 230, 235), calca = Color3.fromRGB(30, 35, 50) },
	{ alvo = "Lavagem_LavaJato", nome = "Tonhão", papel = "Lava-jato", pele = Color3.fromRGB(120, 80, 55), camisa = Color3.fromRGB(30, 120, 200), calca = Color3.fromRGB(50, 50, 55) },
	{ alvo = "Lavagem_Lavanderia", nome = "Dona Rosa", papel = "Lavanderia", pele = Color3.fromRGB(235, 195, 165), camisa = Color3.fromRGB(220, 120, 170), calca = Color3.fromRGB(60, 60, 70) },
	{ alvo = "Lavagem_Clube", nome = "DJ Kiko", papel = "Clube noturno", pele = Color3.fromRGB(90, 60, 45), camisa = Color3.fromRGB(120, 40, 160), calca = Color3.fromRGB(20, 20, 25) },
	{ alvo = "BalcaoBarbearia", nome = "Neco", papel = "Barbeiro", pele = Color3.fromRGB(140, 95, 65), camisa = Color3.fromRGB(245, 245, 245), calca = Color3.fromRGB(35, 35, 45) },
	-- `depois`: o balcão é montado depois da cidade (Sistemas/LojasVisual.lua chama NPCs.criarUm)
	{ alvo = "BalcaoRoupas", nome = "Duda", papel = "Vendedora", depois = true, pele = Color3.fromRGB(198, 134, 92), camisa = Color3.fromRGB(60, 140, 230), calca = Color3.fromRGB(30, 30, 40) },
	{ alvo = "BalcaoTatuagem", nome = "Tatu", papel = "Tatuador", depois = true, pele = Color3.fromRGB(224, 172, 126), camisa = Color3.fromRGB(25, 25, 28), calca = Color3.fromRGB(40, 40, 50) },
	{ alvo = "BalcaoJoias", nome = "Seu Jair", papel = "Joalheiro", depois = true, pele = Color3.fromRGB(125, 78, 48), camisa = Color3.fromRGB(240, 240, 240), calca = Color3.fromRGB(20, 20, 25) },
	{ alvo = "BalcaoPeixaria", nome = "Seu Bené", papel = "Peixaria", pele = Color3.fromRGB(170, 115, 80), camisa = Color3.fromRGB(60, 110, 160), calca = Color3.fromRGB(70, 60, 45) },
}

-- FACÇÕES (criadas pelos jogadores, app 👥 Facção do celular). Valem para todos os servidores.
Config.Faccoes = {
	preco = 5000, -- custo para criar (dinheiro do banco)
	-- VAGAS (pedido do Felipe, 04/12/2026: "começa com 3 vagas e pode até 10, precisa comprar mais vagas"):
	-- o líder compra cada vaga a mais no app 👥 Facção; paga com o CAIXA da facção e, se não der, com o banco dele.
	vagasIniciais = 3,
	maxMembros = 10,
	maxComRobux = 15, -- com a loja de Robux (+1 vaga por compra) a facção passa de 10 até aqui
	precoVagas = { 25000, 50000, 100000, 175000, 275000, 400000, 600000 }, -- 4ª, 5ª, ... 10ª vaga
	minNome = 3,
	maxNome = 20,
	versao = "v1", -- trocar zera todas as facções (nome dos DataStores)
}

-- TERRITÓRIOS (Sistemas/Territorios.lua, pedido do Felipe 04/12/2026: "gangues brigarem pelos bairros e ganharem
-- dinheiro passivo, direto pro caixa da gangue"; estilo escolhido: INFLUÊNCIA). A cidade tem 9 bairros (divididos
-- pelo meio das avenidas). Membros de uma facção ganham influência para ela no bairro onde estão: ficando lá,
-- abatendo gente e ganhando dinheiro (crimes, trabalhos). A facção com mais influência (acima do mínimo) domina o
-- bairro e recebe `renda` por minuto no CAIXA da facção (o líder saca ou manda para membros no app 👥 Facção).
-- Vale por servidor (cada servidor tem a sua disputa); o caixa é da facção (vale em todos).
Config.Territorios = {
	bairros = { -- id, nome, caixa {xmin, xmax, zmin, zmax}, renda por minuto para o caixa do dono
		-- 04/12/2026 (cidade maior, ruas internas em x -200/240 e z -180/180; chão até ±700)
		{ id = "Centro", nome = "Centro", area = { -200, 240, -180, 180 }, renda = 600 },
		{ id = "JardimNorte", nome = "Jardim Norte", area = { -200, 240, -700, -180 }, renda = 300 },
		{ id = "VilaSul", nome = "Vila Sul", area = { -200, 240, 180, 700 }, renda = 300 },
		{ id = "PortoLeste", nome = "Porto Leste", area = { 240, 700, -180, 180 }, renda = 250 },
		{ id = "VilaOeste", nome = "Vila Oeste", area = { -700, -200, -180, 180 }, renda = 200 },
		{ id = "AltoDaSerra", nome = "Alto da Serra", area = { 240, 700, -700, -180 }, renda = 250 },
		{ id = "BoaVista", nome = "Boa Vista", area = { 240, 700, 180, 700 }, renda = 250 },
		{ id = "MorroVelho", nome = "Morro Velho", area = { -700, -200, -700, -180 }, renda = 200 },
		{ id = "BeiraLago", nome = "Beira-Lago", area = { -700, -200, 180, 700 }, renda = 150 },
		{ id = "BairroNobre", nome = "Bairro Nobre", area = { 700, 970, -330, 330 }, renda = 450 },
	},
	-- Felipe 04/12/2026: "revirar caixas, matar jogadores naquele bairro, ficar no bairro, roubar lojas no bairro,
	-- tudo isso faz a influência aumentar relevantemente" (valores subiram ~2,5×) e logo depois "tá dando muita
	-- influência nas ações, assim alguém perde muito rápido o bairro" → valores no meio do caminho, a rival só tira
	-- METADE do dono (`contestacao`) e precisa passar o dono com folga (`margemTomar`).
	pontos = {
		presenca = 8, -- por membro, a cada `intervaloPresenca` segundos (vivo, fora de zona segura) = 48 por minuto
		crime = { caixa = 25, vitrine = 30, cofre = 75, banco = 150, outro = 20 }, -- crime no bairro (Ranking.crime); caixa/baú = "caixa"
		porDolar = 1 / 25, -- dinheiro ganho no bairro (crime, trabalho): 1 ponto a cada $25
		abate = 50, -- abater alguém no bairro
		perdaMorte = 30, -- a facção de quem morreu perde isso no bairro
	},
	avisoGanho = true, -- mostra "🚩 +60 de influência · Centro" para quem ganhou com crime ou abate
	intervaloPresenca = 10,
	minuto = 60, -- a cada quantos segundos: perde influência, decide os donos e paga a renda
	decaimento = 0.97, -- influência multiplicada por isso a cada minuto (parou de agir, perde o bairro aos poucos)
	minimo = 200, -- influência mínima para dominar um bairro SEM dono (era 120)
	contestacao = 0.5, -- num bairro COM dono, cada ponto que uma rival ganha lá tira isso do dono (era 1)
	margemTomar = 1.25, -- a rival toma o bairro na hora quando tiver 25% A MAIS que o dono (e pelo menos o `minimo`)
	rendaSoComMembro = true, -- só paga se tiver alguém da facção dona neste servidor
	cores = { -- cor de cada facção no mapa (escolhida pelo id)
		Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 120, 230), Color3.fromRGB(60, 180, 90), Color3.fromRGB(230, 170, 40),
		Color3.fromRGB(160, 70, 210), Color3.fromRGB(40, 190, 190), Color3.fromRGB(230, 110, 40), Color3.fromRGB(220, 80, 160),
		Color3.fromRGB(140, 140, 150), Color3.fromRGB(120, 200, 60),
	},
}

-- IMÓVEIS (Sistemas/Imoveis.lua + Cliente/ImoveisCliente.lua; desenho em ReplicatedStorage/BairroNobre.lua).
-- Pedido do Felipe (04/12/2026): "bairros com mansões, casas que vai poder alugar ou comprar"; a casa serve para
-- NASCER nela, COFRE de dinheiro sujo (sem ratos), GARAGEM (tirar o veículo) e DECORAR com móveis.
-- O jogador tem 1 imóvel (um TIPO): em cada servidor ele ganha um lote livre desse tipo no Bairro Nobre.
-- Compra e aluguel saem do BANCO. Aluguel = 1 dia real (renova pelo app 🏠 Casa, até `maxDiasAluguel` adiantados).
Config.Imoveis = {
	tipos = {
		casa = { nome = "Casa", preco = 250000, aluguel = 2500, cofre = 50000, moveis = 30 },
		mansao = { nome = "Mansão", preco = 5000000, aluguel = 60000, cofre = 1000000, moveis = 90 },
		-- exclusiva da loja de Robux: mora num lote de mansão com enfeites dourados (heliponto, letreiro, tapete)
		mansaoVip = { nome = "Mansão VIP", preco = 0, aluguel = 0, cofre = 5000000, moveis = 150, lote = "mansao", vip = true, soRobux = true },
	},
	diaAluguel = 86400, -- segundos de cada aluguel (1 dia real)
	maxDiasAluguel = 7,
	venda = 0.5, -- vender devolve isso do preço
	reembolsoMovel = 0.5, -- tirar um móvel devolve isso do preço dele
	distanciaCompra = 40, -- precisa estar perto da placa do lote para comprar/alugar
	-- catálogo de decoração: modelo = ServerStorage.Moveis.<nome>; feito = montado por código (Imoveis.lua)
	moveis = {
		{ id = "Sofa", nome = "Sofá", preco = 1500, modelo = "loungeSofa", cat = "Sala" },
		{ id = "MesaCentro", nome = "Mesa de centro", preco = 600, modelo = "tableCoffeeGlass", cat = "Sala" },
		{ id = "TV", nome = "TV de tela grande", preco = 3000, feito = "tv", cat = "Sala" },
		{ id = "Tapete", nome = "Tapete", preco = 500, feito = "tapete", cat = "Sala" },
		{ id = "Estante", nome = "Estante de livros", preco = 900, feito = "estante", cat = "Sala" },
		{ id = "CaixaSom", nome = "Caixa de som", preco = 800, modelo = "speaker", cat = "Sala" },
		{ id = "Luminaria", nome = "Luminária de chão", preco = 400, modelo = "lampSquareFloor", cat = "Sala" },
		{ id = "Planta", nome = "Vaso de planta", preco = 250, modelo = "pottedPlant", cat = "Sala" },
		{ id = "CamaCasal", nome = "Cama de casal", preco = 2500, feito = "camaCasal", cat = "Quarto" },
		{ id = "CamaSolteiro", nome = "Cama de solteiro", preco = 1200, feito = "camaSolteiro", cat = "Quarto" },
		{ id = "GuardaRoupa", nome = "Guarda-roupa", preco = 1800, feito = "guardaRoupa", cat = "Quarto" },
		{ id = "Geladeira", nome = "Geladeira", preco = 2000, modelo = "kitchenFridge", cat = "Cozinha" },
		{ id = "Fogao", nome = "Fogão", preco = 1500, modelo = "kitchenStove", cat = "Cozinha" },
		{ id = "Balcao", nome = "Balcão", preco = 700, modelo = "kitchenBar", cat = "Cozinha" },
		{ id = "BalcaoPonta", nome = "Ponta do balcão", preco = 300, modelo = "kitchenBarEnd", cat = "Cozinha" },
		{ id = "Banqueta", nome = "Banqueta", preco = 200, modelo = "stoolBar", cat = "Cozinha" },
		{ id = "Mesa", nome = "Mesa", preco = 800, modelo = "table", cat = "Cozinha" },
		{ id = "MesaVidro", nome = "Mesa de vidro", preco = 1100, modelo = "tableGlass", cat = "Cozinha" },
		{ id = "Cadeira", nome = "Cadeira", preco = 250, modelo = "chair", cat = "Cozinha" },
		{ id = "Escrivaninha", nome = "Escrivaninha", preco = 900, modelo = "desk", cat = "Escritório" },
		{ id = "CadeiraEscritorio", nome = "Cadeira de escritório", preco = 600, modelo = "chairDesk", cat = "Escritório" },
		{ id = "Monitor", nome = "Computador", preco = 1500, modelo = "computerScreen", cat = "Escritório" },
		{ id = "Lixeira", nome = "Lixeira", preco = 80, modelo = "trashcan", cat = "Outros" },
		{ id = "Caixa", nome = "Caixa de papelão", preco = 30, modelo = "cardboardBoxClosed", cat = "Outros" },
	},
}

-- RANKING MUNDIAL (app 🏆 Ranking): vale para todos os servidores (precisa do jogo publicado
-- e de "Enable Studio Access to API Services" ligado para funcionar no Studio).
Config.Ranking = {
	top = 10, -- quantos aparecem em cada lista
	atualizarListas = 60, -- segundos entre cada busca das listas
	enviarDados = 120, -- segundos entre cada envio das pontuações dos jogadores
	versao = "v1", -- trocar zera o ranking
	-- 👑 REIS DA CIDADE (Felipe: "um dos objetivos do jogo é dominância de bairros pelas gangues"): a cada minuto, cada
	-- facção dona de um bairro (com membro online) ganha renda do bairro ÷ reiDivisor pontos no ranking mundial
	-- (Centro 12, Beira-Lago 3). A facção em 1º leva a 👑 na etiqueta de todos os membros.
	reiDivisor = 50,
}

-- CELULAR: folha de ícones (entregas/IconesCelular.png, montada por ferramentas/assets/montar_icones.py
-- com ícones do Material Icons do Google, licença Apache 2.0). Cada ícone é uma célula de 128 px, 4 por linha.
Config.Celular = {
	folhaIcones = "rbxassetid://93338824675209",
	celula = 128,
	colunas = 4,
	-- posição de cada ícone na folha (0 = primeiro, mesma ordem da lista ORDEM do montar_icones.py)
	icones = {
		mochila = 0, skills = 1, missoes = 2, guia = 3, garagem = 4, faccao = 5,
		ranking = 6, mapa = 7, lugar = 8, alvo = 9, seta = 10, fogo = 11,
		vida = 12, escudo = 13, energia = 14, banco = 15, dinheiro = 16, homem = 17, mulher = 18, rosto = 19,
		roupa = 20, cabelo = 21, paleta = 22, pessoa = 23, carrinho = 24, ferramenta = 25, fechar = 26, sino = 27,
		casa = 28, tempo = 29, cadeado = 30, girar = 31,
	},
}

-- VISUAL DO PERSONAGEM (menu inicial e app 👕 Estilo do celular). Itens do catálogo da própria Roblox,
-- grátis, conferidos no Studio em 02/12/2026 (AvatarEditorService:SearchCatalogAsync + GetProductInfo).
-- A escolha fica salva (Dados "Visual"). "Usar meu avatar" usa o avatar do Roblox do jogador.
Config.Visual = {
	-- CORPOS: partes de pacotes grátis da Roblox (o campo da escolha chama "genero" por causa dos saves antigos).
	-- `pacote` = id do pacote (foto no menu); `mulher` = troca o rosto padrão para o de mulher.
	corpos = {
		Homem = { Torso = 86500008, RightArm = 86500036, LeftArm = 86500054, LeftLeg = 86500064, RightLeg = 86500078 },
		Mulher = { Torso = 86499666, RightArm = 86499698, LeftArm = 86499716, LeftLeg = 86499753, RightLeg = 86499793 },
		-- corpos R15 que aceitam camisa/calça clássica (os Rthro e os "Corpo base" vêm com a roupa pintada no corpo)
		Atletico = { Torso = 301826032, RightArm = 301825492, LeftArm = 301824684, LeftLeg = 301825699, RightLeg = 301825891 }, -- pacote John (mãos com dedos)
		Esguio = { Torso = 4637290950, RightArm = 4637286849, LeftArm = 4637157175, LeftLeg = 4637285693, RightLeg = 4637289137 }, -- pacote Kenneth
		Forte = { Torso = 4637244207, RightArm = 4637242874, LeftArm = 4637116155, LeftLeg = 4637242166, RightLeg = 4637243648 }, -- pacote Dennis (largo)
		Atletica = { Torso = 301824116, RightArm = 301822975, LeftArm = 301822804, LeftLeg = 301823492, RightLeg = 301823806 }, -- pacote Lin
		Forte2 = { Torso = 4637265517, RightArm = 4637263998, LeftArm = 4637262680, LeftLeg = 4637263492, RightLeg = 4637264878 }, -- pacote Lindsey (larga)
	},
	listaCorpos = { -- ordem e nome no menu
		{ id = "Homem", nome = "Homem", pacote = 238 },
		{ id = "Atletico", nome = "Atlético", pacote = 126 },
		{ id = "Esguio", nome = "Esguio", pacote = 608 },
		{ id = "Forte", nome = "Forte", pacote = 605 },
		{ id = "Mulher", nome = "Mulher", pacote = 239, mulher = true },
		{ id = "Atletica", nome = "Atlética", pacote = 130, mulher = true },
		{ id = "Forte2", nome = "Forte", pacote = 607, mulher = true },
	},
	peles = {
		Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 155), Color3.fromRGB(224, 172, 126), Color3.fromRGB(198, 134, 92),
		Color3.fromRGB(161, 102, 64), Color3.fromRGB(125, 78, 48), Color3.fromRGB(92, 58, 36), Color3.fromRGB(62, 42, 30),
	},
	cabelos = { -- id 0 = careca
		{ id = 0, nome = "Careca" },
		{ id = 62234425, nome = "Castanho" },
		{ id = 63690008, nome = "Parceiro" },
		{ id = 9243992729, nome = "Curto preto" },
		{ id = 9243987340, nome = "Curto loiro" },
		{ id = 9244021842, nome = "Pro lado" },
		{ id = 3814474927, nome = "Raspado" },
		{ id = 376524487, nome = "Espetado" },
		{ id = 9174353649, nome = "Surfista" },
		{ id = 9174355709, nome = "Dreads" },
		{ id = 7193450455, nome = "Afro" },
		{ id = 7193452166, nome = "Cacheado" },
		{ id = 9244089488, nome = "Médio" },
		{ id = 62724852, nome = "Coque" },
		{ id = 7193442167, nome = "Rabo preto" },
		{ id = 9244095135, nome = "Rabo loiro" },
		{ id = 2956239660, nome = "Ruivo longo" },
		{ id = 376526888, nome = "Loiro liso" },
		{ id = 7193448258, nome = "Ondulado" },
		{ id = 6993754725, nome = "Franja" },
		{ id = 7193454569, nome = "Trançado" },
		{ id = 3814476174, nome = "Tranças" },
		{ id = 451220849, nome = "Lavanda" },
		{ id = 451221329, nome = "Azul" },
	},
	rostos = { -- cabeças com rosto (tipo "DynamicHead"; o rosto 2D antigo não gruda na cabeça nova da Roblox)
		{ id = 10725826963, nome = "Homem" },
		{ id = 10725626210, nome = "Mulher" },
		{ id = 11308945948, nome = "Saca só" },
		{ id = 15938951781, nome = "Pateta" },
		{ id = 10723855306, nome = "Devon" },
		{ id = 10687288296, nome = "Dylan" },
		{ id = 10638267973, nome = "Stevie" },
		{ id = 11572085825, nome = "Anime 1" },
		{ id = 11584333045, nome = "Anime 2" },
		{ id = 11702291006, nome = "Addison" },
		{ id = 11702751287, nome = "Harper" },
		{ id = 11709148634, nome = "Robin" },
		{ id = 11709871094, nome = "Dawson" },
		{ id = 11714044513, nome = "Rene" },
		{ id = 11715265417, nome = "Andi" },
		{ id = 11740063830, nome = "Jordan" },
		{ id = 11748988354, nome = "Billie" },
	},
	-- PREÇOS (Felipe, 07/12/2026: "roupa inicial padrão e para liberar roupas melhores, loja de roupas / tatuador /
	-- joias e acessórios"). `preco` = custo no BANCO na loja (Config.LojasVisual); sem `preco` = grátis (roupa
	-- inicial). O que o jogador compra fica dele para sempre (Visual.lua, salvo junto do visual). A loja de cada
	-- lista está em Config.LojasVisual.campos.
	camisas = { -- camisa 2D (clássica): as básicas são grátis
		{ id = 0, nome = "Nenhuma" },
		{ id = 607785314, nome = "Jaqueta" },
		{ id = 144076358, nome = "Motoqueiro", preco = 1250 },
		{ id = 398633584, nome = "Jeans e moletom" },
		{ id = 382538059, nome = "Blusão verde", preco = 750 },
		{ id = 398635081, nome = "Flanela", preco = 1000 },
		{ id = 398634295, nome = "Top e jaqueta", preco = 1250 },
		{ id = 4047886060, nome = "Roxa", preco = 750 },
		{ id = 144076436, nome = "Listrada" },
		{ id = 4047884046, nome = "Guitarra", preco = 1000 },
		{ id = 382537702, nome = "Verde-azulada", preco = 750 },
	},
	-- TATUAGENS (salão de tatuagem): camisas 2D com a parte sem tinta transparente (aparece a pele). Ficam no lugar
	-- da camisa 2D; a camiseta/casaco 3D vai por cima normalmente.
	tatuagens = {
		{ id = 0, nome = "Nenhuma" },
		{ id = 137333825337276, nome = "Poucas", preco = 5000 },
		{ id = 87553118312988, nome = "Braços fechados", preco = 18000 },
		{ id = 122799083103924, nome = "Braço e peito", preco = 15000 },
		{ id = 115824355354599, nome = "Peito e braços", preco = 21000 },
		{ id = 91394061998869, nome = "Old school", preco = 23000 },
		{ id = 102162647840216, nome = "Colorida", preco = 26000 },
		{ id = 138841467204790, nome = "Regata tatuada", preco = 24000 },
		{ id = 123670141852646, nome = "Dragão vermelho", preco = 33000 },
		{ id = 98275519072508, nome = "Tatuado total", preco = 39000 },
		{ id = 122512727187653, nome = "Corpo inteiro", preco = 44000 },
	},
	calcas = { -- calça 2D (clássica): as básicas são grátis
		{ id = 0, nome = "Nenhuma" },
		{ id = 382537569, nome = "Jeans preto" },
		{ id = 398633812, nome = "Jeans e tênis" },
		{ id = 398635338, nome = "Rasgada", preco = 1000 },
		{ id = 144076760, nome = "Jeans verde", preco = 600 },
		{ id = 382538503, nome = "Esportiva", preco = 750 },
		{ id = 382537806, nome = "Shorts", preco = 500 },
		{ id = 398634487, nome = "Jeans claro" },
	},
	-- ROUPAS 3D (layered, por cima da roupa 2D). Itens do catálogo: o jogo só VESTE o boneco com eles pelo id
	-- (o jogador não ganha o item na conta). tipo = Enum.AccessoryType. Conferidos no Studio em 07/12/2026.
	blusas = { -- camisetas e camisas 3D
		{ id = 0, nome = "Nenhuma" },
		{ id = 7178736794, nome = "Camiseta preta", tipo = "TShirt", preco = 1500 },
		{ id = 7178737816, nome = "Camiseta branca", tipo = "TShirt", preco = 1500 },
		{ id = 9112474888, nome = "Camiseta cinza", tipo = "TShirt", preco = 1500 },
		{ id = 9119670803, nome = "Listrada preta", tipo = "TShirt", preco = 2250 },
		{ id = 9112483644, nome = "Listrada branca", tipo = "TShirt", preco = 2250 },
		{ id = 9120031517, nome = "Beisebol P&B", tipo = "TShirt", preco = 3000 },
		{ id = 7178740556, nome = "Beisebol vermelha", tipo = "TShirt", preco = 3000 },
		{ id = 7178744611, nome = "Flanela vermelha", tipo = "Shirt", preco = 4000 },
		{ id = 7178743190, nome = "Flanela verde", tipo = "Shirt", preco = 4000 },
		{ id = 9620950227, nome = "Social cinza", tipo = "Shirt", preco = 5000 },
		{ id = 9728271806, nome = "Social verde", tipo = "Shirt", preco = 5000 },
		{ id = 9728267998, nome = "Floral", tipo = "Shirt", preco = 6000 },
		{ id = 109215896514952, nome = "Camuflada", tipo = "Shirt", preco = 7000 },
		{ id = 103419607039205, nome = "Estampa preta", tipo = "Shirt", preco = 7500 },
		{ id = 133385812692078, nome = "Jersey c/ corrente", tipo = "TShirt", preco = 11500 },
		{ id = 136776480646651, nome = "Jersey azul", tipo = "TShirt", preco = 11500 },
	},
	calcas3d = { -- calças e bermudas 3D
		{ id = 0, nome = "Nenhuma" },
		{ id = 9174391966, nome = "Bermuda preta", tipo = "Shorts", preco = 2000 },
		{ id = 7192687500, nome = "Short jeans", tipo = "Shorts", preco = 2000 },
		{ id = 7192689453, nome = "Short basquete", tipo = "Shorts", preco = 2500 },
		{ id = 7192688494, nome = "Short azul", tipo = "Shorts", preco = 2500 },
		{ id = 6984740059, nome = "Cargo marrom", tipo = "Pants", preco = 4000 },
		{ id = 9178382609, nome = "Cargo preta", tipo = "Pants", preco = 5000 },
		{ id = 18474457684, nome = "Cargo camuflada", tipo = "Pants", preco = 7000 },
		{ id = 8721985925, nome = "Calça de moto", tipo = "Pants", preco = 6000 },
		{ id = 7192681239, nome = "Couro branca", tipo = "Pants", preco = 7500 },
		{ id = 15773854307, nome = "Jeans de gangster", tipo = "Pants", preco = 8000 },
		{ id = 94077699740919, nome = "Skate larga preta", tipo = "Pants", preco = 9000 },
		{ id = 137146416353285, nome = "Skate larga clara", tipo = "Pants", preco = 9000 },
		{ id = 16817213433, nome = "Baggy urbana", tipo = "Pants", preco = 10000 },
		{ id = 130216127035940, nome = "Cargo com tênis", tipo = "Pants", preco = 11000 },
		{ id = 86187501834798, nome = "Jeans com botas", tipo = "Pants", preco = 12000 },
	},
	-- `escondeCabelo` = tira o cabelo (capuz, máscara, durag: o cabelo atravessava).
	casacos = { -- roupa 3D (layered): veste por cima da camisa. tipo = "Jacket" ou "Sweater"
		{ id = 0, nome = "Nenhum" },
		{ id = 7192553841, nome = "Moletom preto", tipo = "Jacket", preco = 4000 },
		{ id = 16094950806, nome = "Capuz na cabeça", tipo = "Jacket", escondeCabelo = true, preco = 6000 },
		{ id = 16985777994, nome = "Moletom capuz", tipo = "Jacket", preco = 5000 },
		{ id = 18513379473, nome = "Zíper preto", tipo = "Jacket", preco = 5000 },
		{ id = 12444039569, nome = "Moletom vermelho", tipo = "Sweater", preco = 4500 },
		{ id = 13000326136, nome = "Moletom azul", tipo = "Sweater", preco = 4500 },
		{ id = 110152135097779, nome = "Vermelho rachado", tipo = "Jacket", preco = 7500 },
		{ id = 92815266996044, nome = "Grunge", tipo = "Sweater", preco = 7500 },
		{ id = 7192549218, nome = "Jaqueta de couro", tipo = "Jacket", preco = 13000 },
		{ id = 8516620262, nome = "Jaqueta c/ capuz", tipo = "Jacket", preco = 9000 },
		{ id = 8516609675, nome = "Jaqueta jeans", tipo = "Jacket", preco = 9000 },
		{ id = 9240757332, nome = "Tricô preto", tipo = "Sweater", preco = 6000 },
		{ id = 6984767443, nome = "Couro marrom", tipo = "Jacket", preco = 13000 },
		{ id = 8648397446, nome = "Parka marrom", tipo = "Jacket", preco = 14000 },
		{ id = 9245463297, nome = "Puffer escura", tipo = "Jacket", preco = 16500 },
		{ id = 9245468609, nome = "Puffer vermelha", tipo = "Jacket", preco = 16500 },
		{ id = 9039676988, nome = "Puffer c/ capuz", tipo = "Jacket", preco = 18500 },
		{ id = 79457056256714, nome = "Puffer oversized", tipo = "Jacket", preco = 20500 },
		{ id = 8516638468, nome = "Paletó cinza", tipo = "Jacket", preco = 17500 },
	},
	chapeus = { -- boné, gorro, durag, capuz e máscara (só 1 de cada vez)
		{ id = 0, nome = "Nenhum" },
		{ id = 18950002897, nome = "Boné preto", preco = 1250 },
		{ id = 85616560284508, nome = "Boné escuro", preco = 1500 },
		{ id = 17859991502, nome = "Boné NY", preco = 3000 },
		{ id = 12894428975, nome = "Gorro preto", preco = 1250 },
		{ id = 90311209417270, nome = "Gorro vermelho", preco = 1500 },
		{ id = 117209057273302, nome = "Gorro cinza", preco = 1500 },
		{ id = 16150927739, nome = "Gorro estampado", preco = 2250 },
		{ id = 12805077075, nome = "Durag preto", escondeCabelo = true, preco = 2000 },
		{ id = 87886998949752, nome = "Durag vermelho", escondeCabelo = true, preco = 2000 },
		{ id = 88850298571552, nome = "Durag branco", escondeCabelo = true, preco = 2000 },
		{ id = 120179376700582, nome = "Durag paisley", escondeCabelo = true, preco = 3000 },
		{ id = 96087706219507, nome = "Bandana preta", escondeCabelo = true, preco = 1000 },
		{ id = 71093541199689, nome = "Bandana vermelha", escondeCabelo = true, preco = 1000 },
		{ id = 115221246586019, nome = "Bandana amarrada", escondeCabelo = true, preco = 1500 },
		{ id = 124910041238126, nome = "Capuz preto", escondeCabelo = true, preco = 3000 },
		{ id = 108704603556627, nome = "Capuz e gorro", escondeCabelo = true, preco = 4000 },
		{ id = 13621691283, nome = "Capuz tubarão", escondeCabelo = true, preco = 6000 },
		{ id = 82118550637286, nome = "Capuz e máscara", escondeCabelo = true, preco = 6000 },
		{ id = 102406711512569, nome = "Máscara de esqui", escondeCabelo = true, preco = 5000 },
		{ id = 14074670578, nome = "Balaclava", escondeCabelo = true, preco = 6000 },
		{ id = 90001040249317, nome = "Máscara tática", escondeCabelo = true, preco = 7500 },
		{ id = 15685478235, nome = "Máscara camuflada", escondeCabelo = true, preco = 7500 },
	},
	bandanas = { -- bandana no rosto (loja de roupas; vai junto com os óculos)
		{ id = 0, nome = "Nenhuma" },
		{ id = 72770082507551, nome = "Bandana preta", preco = 1000 },
		{ id = 108210247582433, nome = "Bandana vermelha", preco = 1000 },
		{ id = 83252900208687, nome = "Bandana escura", preco = 1250 },
		{ id = 91878493153332, nome = "Bandana paisley", preco = 1500 },
	},
	-- JOIAS E ACESSÓRIOS (loja de joias)
	faces = { -- óculos
		{ id = 0, nome = "Nenhum" },
		{ id = 86770275822745, nome = "Óculos pretos", preco = 4000 },
		{ id = 95751166636215, nome = "Óculos quadrados", preco = 6000 },
		{ id = 99118213784520, nome = "Aviador preto", preco = 12000 },
		{ id = 113649029902559, nome = "Aviador", preco = 15000 },
		{ id = 122786120888780, nome = "Redondo dourado", preco = 26000 },
		{ id = 13395223818, nome = "Óculos brancos", preco = 8000 },
	},
	pescocos = { -- correntes
		{ id = 0, nome = "Nenhuma" },
		{ id = 13905724564, nome = "Corrente de ouro", preco = 46000 },
		{ id = 12419967185, nome = "Cubana grossa", preco = 175000 },
		{ id = 72077516621155, nome = "Cubana", preco = 91000 },
		{ id = 89387655114556, nome = "Duas correntes", preco = 59000 },
		{ id = 115498700166240, nome = "Com cruz", preco = 35000 },
		{ id = 136348472295789, nome = "Dupla com $", preco = 130000 },
		{ id = 95691449492966, nome = "Ouro e prata $", preco = 110000 },
		{ id = 17275644062, nome = "Corrente preta", preco = 8000 },
		{ id = 13905362287, nome = "Prata", preco = 20000 },
		{ id = 116200814676938, nome = "Prata dupla", preco = 28000 },
	},
	brincos = { -- nas orelhas (acessório de cabeça: vai junto com o boné)
		{ id = 0, nome = "Nenhum" },
		{ id = 4440648072, nome = "Brinco preto", preco = 6000 },
		{ id = 4300266038, nome = "Argolas", preco = 15000 },
		{ id = 6202810255, nome = "Cruz de prata", preco = 23000 },
		{ id = 4508445398, nome = "Diamante", preco = 59000 },
		{ id = 5410220703, nome = "Cachos de diamante", preco = 100000 },
	},
	grillz = { -- dentes (acessório de rosto: vai junto com os óculos)
		{ id = 0, nome = "Nenhum" },
		{ id = 18252073593, nome = "Grillz de prata", preco = 39000 },
		{ id = 18251989037, nome = "Grillz de ouro", preco = 75000 },
		{ id = 11198617641, nome = "Grillz de diamante", preco = 195000 },
	},
	relogios = { -- no pulso (acessório de ombro)
		{ id = 0, nome = "Nenhum" },
		{ id = 73198248269794, nome = "Relógio de diamante", preco = 120000 },
		{ id = 17652885791, nome = "Relógio cravejado", preco = 160000 },
	},
	-- escolha de quem ainda não personalizou (índices das listas acima)
	padrao = {
		genero = "Homem", pele = 3, cabelo = 2, rosto = 1, camisa = 2, calca = 2, casaco = 1, chapeu = 1, face = 1, pescoco = 1,
		tatuagem = 1, blusa = 1, calca3d = 1, bandana = 1, orelha = 1, dente = 1, pulso = 1, avatar = false,
	},
	-- campo da escolha -> lista de itens (ordem das seções no menu)
	campos = {
		camisa = "camisas", tatuagem = "tatuagens", calca = "calcas", blusa = "blusas", calca3d = "calcas3d",
		casaco = "casacos", chapeu = "chapeus", bandana = "bandanas", face = "faces", pescoco = "pescocos",
		orelha = "brincos", dente = "grillz", pulso = "relogios",
	},
}

-- MOCHILA DO CELULAR em grade de quadradinhos (Cliente/GradeItens.lua + app Mochila do InventarioUI).
-- O dinheiro sujo aparece como item, em pilhas de `pilhaSujo` (Felipe: "stackado de 5 em 5 mil").
Config.Mochila = {
	pilhaSujo = 5000,
	colunas = 4, -- quadrados por fileira
	tamanho = 62, -- lado de cada quadrado (px, antes da escala do celular)
	espaco = 6,
	minimo = 16, -- quadrados mostrados mesmo com a mochila vazia (os que sobram ficam vazios)
	fileirasVisiveis = 4, -- altura da grade; mais que isso rola dentro dela
}

-- CONVIDAR AMIGOS / CÓDIGO DE AMIGO (Sistemas/Indicacoes.lua + app 🤝 Convidar do celular).
-- Quem usa o código de um amigo (ou entra pelo convite dele) ganha `bonus` no BANCO, e quem indicou também.
-- CELULAR / TABLET (05/12/2026, Felipe: "o mobile vai ser o dispositivo mais usado"). Só vale com a tela de toque.
-- HUD: o JogoHUD inteiro encolhe (UI.escalaHUD) = altura da tela ÷ alturaReferencia, entre escalaMinima e 1.
-- Botões (Cliente/ControlesToque.lua): posição e tamanho medidos em "pulos" (o botão de pular do Roblox, que muda de
-- tamanho com a tela), a partir do centro dele: { dx, dy, tamanho }. dy negativo = para cima.
Config.Toque = {
	alturaCompacta = 560, -- tela mais baixa que isso (px) usa o HUD compacto mesmo com mouse (celular no emulador)
	alturaReferencia = 680, -- HUD compacto: escala = altura da tela ÷ isto (era 545; 08/12: "mais espaço de visão")
	larguraPainel = 200, -- painel de dinheiro e barras no celular (PC: 252/270); colete/capacete zerados somem
	escalaMinima = 0.5, -- celular pequeno (Galaxy A06/A16: 338 px de altura); era 0,62
	minimapa = 130, -- tamanho do minimapa no celular (era 150) (no PC: Config.Mapa.minimapa)
	margemMinimapa = 12, -- distância do minimapa até a borda direita
	-- celular do jogo aberto na tela compacta (09/12): escala NA TELA (HUD × aparelho). Com o aparelho em 320×600 ficava
	-- 0,45 (letra de ~6 px); agora o aparelho fica mais baixo (a grade de apps rola) e a letra maior
	escalaAparelho = 0.7,
	unidadeMin = 56, unidadeMax = 84, -- limites do "pulo" (no tablet o pulo do Roblox é enorme)
	sensibilidade = 0.0065, -- giro da câmera (radianos por pixel) arrastando o dedo no botão ATIRAR
	repetirSoco = 0.12, -- s: segurando o 👊, soca de novo a cada X (o Socos.lua respeita o tempo do soco)
	botoes = {
		acao = { -1.42, -0.05, 1.2 }, -- ATIRAR / golpear / 👊 (segurar atira, arrastar gira a câmera)
		mirar = { -1.55, -1.35, 0.72 }, -- 🎯 liga/desliga a mira
		agachar = { -0.3, -1.1, 0.62 }, -- 🧎
		recarregar = { -2.5, -1.35, 0.62 }, -- 🔄
		correr = { -2.5, -0.6, 0.62 }, -- 🏃 liga/desliga
		rolar = { -2.5, 0.15, 0.62 }, -- 🤸 (correndo = desliza)
		-- dirigindo (o PC usa H / L / N): buzina, cadeado e neon
		buzina = { -1.42, -0.05, 0.85 }, -- 📯
		trancar = { -1.55, -1.3, 0.62 }, -- 🔒
		neon = { -0.3, -1.1, 0.62 }, -- 🌈
	},
}

-- DESEMPENHO (05/12/2026, Felipe: "deixar o jogo leve" — a maioria joga no celular). Medido no Play: 59 mil peças,
-- 946 luzes (164 com sombra, a parte mais pesada), 678 fios (Beam) e 347 letreiros.
-- Servidor (ServerScriptService/Desempenho.server.lua): luz NENHUMA faz sombra (`sombrasLuzes`). O sol continua.
-- Cliente (Cliente/Desempenho.lua), para todos: só ficam acesas as luzes FIXAS (peça ancorada) a até `raioLuzes` de você
-- (as de poste, tag "LuzNoite", seguem também o horário: Config.Ruas.luzLigaAntes/Depois) e só aparecem os fios a
-- até `raioFios`. A lente do poste continua brilhando (Neon), então de longe a rua continua "acesa".
-- MODO LEVE (celular/tablet, ou gráfico do Roblox em `qualidadeLeve` ou menos): sem Bloom e letreiros só a até
-- `distanciaLetreiros`.
Config.Desempenho = {
	sombrasLuzes = false,
	raioLuzes = 200,
	raioFios = 240,
	intervalo = 0.5, -- s entre uma conferência e outra
	pastas = { "CidadeGerada", "BairroNobre", "LugaresAbertos", "Comunidades", "Pesqueiro" }, -- fios (Beam) só destas
	qualidadeLeve = 4, -- nível 1–10 do "Qualidade gráfica" do Roblox (Automático = só o celular entra no modo leve)
	distanciaLetreiros = 260,
}

-- 🛡 ANTITRAPAÇA DE MOVIMENTO (05/12/2026, lançamento). Servidor: Servicos/AntiCheat.lua. O boneco é movido pelo
-- celular/PC do jogador (é assim no Roblox), então um programa de trapaça pode correr rápido, teleportar ou voar.
-- A cada `intervalo` o servidor confere quanto ele andou: passou do limite = PUXA DE VOLTA para o último ponto bom
-- (não expulsa: lag também dá pulos). Dirigindo não confere (o veículo tem velocidade própria). Teleporte feito pelo
-- próprio servidor (nascer, casa, borda do mapa, zona segura) chama `AntiCheat.liberar(player, s)`.
-- Velocidades normais: andar 20, correr 32,5 (nível 100), cambalhota 33, deslize 34.
Config.AntiCheat = {
	ligado = true,
	intervalo = 0.5,
	velocidadeMax = 60, -- studs/s na horizontal (média do intervalo); passou disso 2 vezes seguidas = volta
	folga = 6, -- studs a mais por conferência (lag)
	teleporte = 140, -- andou mais que isso de uma vez (na horizontal) = volta na hora
	subidaMax = 30, -- studs para CIMA numa conferência (pulo normal ~7)
	vooSegundos = 3.5, -- no ar, sem cair, a mais de `vooAltura` do chão por tanto tempo = volta para o último chão
	vooAltura = 14,
	nascerLivre = 4, -- s livres depois de nascer
	sairVeiculoLivre = 2.5, -- s livres depois de descer do veículo (ainda vem embalado)
	avisarACada = 10, -- escreve na Saída a cada N puxões do mesmo jogador
}

Config.Indicacoes = {
	versao = "v1", -- DataStore "Indicacoes_v1" (trocar zera os códigos usados)
	bonus = 1000, -- $ no banco para os dois
	nivelMaximo = 0, -- só quem está até este nível pode usar um código (0 = qualquer nível; Felipe 05/12: vale para todos)
	diasNovato = 0, -- ... e só nos primeiros X dias desde a 1ª vez que entrou no jogo (0 = sem limite)
	idadeContaMinima = 0, -- dias de conta do Roblox para poder usar (0 = qualquer conta)
	maxPorDia = 5, -- indicações PAGAS por dia para quem indicou (dia em UTC)
	maxTotal = 50, -- indicações pagas na vida para quem indicou
	conferirPendentes = 90, -- s: procura bônus de quem indicou e está em outro servidor
	letras = "23456789ABCDEFGHJKMNPQRSTUVWXYZ", -- letras dos códigos (sem 0/O e 1/I/L). NÃO mudar depois de publicar
	mensagemConvite = "Vem jogar comigo! Nós dois ganhamos $1.000 no banco.",
}

-- BARRA DE AÇÃO (Cliente/BarraAcao.lua; Felipe 07/12/2026: barra horizontal que carrega com o tempo da ação, no lugar
-- da tecla que enchia de baixo para cima). Segurar E/F, bandagem/blindagem, pesca (a boia afundou).
Config.BarraAcao = {
	largura = 360, -- px (no celular o HUD inteiro encolhe junto)
	altura = 0.72, -- posição na tela (0 = topo, 1 = embaixo)
	tempoConcluido = 0.35, -- s que a barra cheia fica na tela depois de terminar
	esperaAposFim = 1.5, -- s depois do fim sem ninguém avisar: some sozinha
}

-- DICAS para quem está começando (Sistemas/Dicas.lua + Cliente/DicaMira.lua).
-- "mira": atirando SEM mirar (sem o botão direito), aparece um aviso meio transparente dizendo que mirando o tiro
-- é mais preciso. Só no PRIMEIRO DIA desde a 1ª vez que o jogador entrou, no máximo `maxVezes` vezes, e o
-- jogador pode clicar em "Não mostrar mais" (segurando ALT para soltar o mouse). Fica salvo (Dados "Dicas").
Config.Dicas = {
	mira = {
		primeiroDia = 24 * 3600, -- segundos desde a 1ª entrada em que a dica ainda aparece
		maxVezes = 5, -- no máximo quantas vezes no total
		tiros = 4, -- quantos tiros sem mirar (em `janela` segundos) para mostrar
		janela = 6,
		intervalo = 120, -- segundos entre um aviso e outro
		duracao = 7, -- segundos na tela
	},
}

-- BARBEARIA (Sistemas/Barbearia.lua): o único lugar para TROCAR o cabelo depois que o personagem foi criado
-- (o 👕 Estilo e a tela de entrada não mexem mais no cabelo de quem já tem visual salvo).
-- Fale com o barbeiro (E) → abre a tela só com os cabelos → CORTAR cobra do banco (o mesmo cabelo não cobra).
-- O prédio é montado por código; o lote fica reservado no gerar_cidade.py (ao lado da loja de armas).
Config.Barbearia = {
	centro = Vector3.new(168, 0, -125), -- meio do prédio (x, z); a frente olha para a rua z = -180 (norte)
	giro = 0, -- graus (0 = frente para o -Z)
	largura = 40,
	fundo = 22,
	altura = 13,
	preco = 250, -- preço do corte (dinheiro do BANCO)
	tempoLiberado = 180, -- segundos: depois de falar com o barbeiro, a tela de corte vale por esse tempo
	distancia = 30, -- precisa estar a até essa distância do balcão para cortar
	nome = "BARBEARIA DO NECO",
}

-- LOJAS DE VISUAL (Sistemas/LojasVisual.lua, pedido do Felipe 07/12/2026): loja de roupas, salão de tatuagem e
-- loja de joias/acessórios, todas ZONA SEGURA. Ficam no térreo de 3 fachadas da Avenida Principal (Fachadas.lua
-- abre o térreo: `fachada` = x, z da vitrine na tabela LOJAS do gerador). Falou com o vendedor → o menu de visual
-- abre só com a aba daquela loja; o que não é do jogador mostra o preço e COMPRAR cobra do BANCO.
-- Fora das lojas (👕 Estilo, tela inicial) só dá para vestir o que já é seu ou é grátis.
Config.LojasVisual = {
	tempoLiberado = 300, -- segundos: depois de falar com o vendedor, a tela de compra vale por esse tempo
	distancia = 40, -- precisa estar a até essa distância do balcão para comprar
	-- campo da escolha (Config.Visual.campos) -> loja onde é vendido
	campos = {
		camisa = "roupas", calca = "roupas", blusa = "roupas", calca3d = "roupas", casaco = "roupas", chapeu = "roupas",
		bandana = "roupas", tatuagem = "tatuagem", face = "joias", pescoco = "joias", orelha = "joias", dente = "joias",
		pulso = "joias",
	},
	lojas = {
		roupas = {
			nome = "MODA JOVEM", titulo = "LOJA DE ROUPAS", aba = "Roupa", modelo = "LojaRoupas", balcao = "BalcaoRoupas",
			fachada = Vector2.new(-268, 69), cor = Color3.fromRGB(60, 140, 230), emoji = "👕",
			subtitulo = "Experimente e compre roupas novas",
		},
		tatuagem = {
			nome = "INK TATTOO", titulo = "ESTÚDIO DE TATUAGEM", aba = "Tattoo", modelo = "EstudioTatuagem", balcao = "BalcaoTatuagem",
			fachada = Vector2.new(468, 69), cor = Color3.fromRGB(200, 50, 140), emoji = "🖋",
			subtitulo = "Escolha a tatuagem e veja na prévia",
		},
		joias = {
			nome = "OURO & PRATA", titulo = "JOIAS E ACESSÓRIOS", aba = "Joias", modelo = "LojaJoias", balcao = "BalcaoJoias",
			fachada = Vector2.new(296, 69), cor = Color3.fromRGB(230, 175, 40), emoji = "💎",
			subtitulo = "Correntes, brincos, grillz, relógios e óculos",
		},
	},
}

-- MAPA: minimapa (canto superior direito) e app 🗺 Mapa do celular, com GPS.
-- As ruas e prédios vêm de ReplicatedStorage.MapaCidade (gerado). Aqui ficam os lugares marcados.
Config.Mapa = {
	minimapa = 190, -- tamanho em pixels
	studsNoMinimapa = 260, -- quantos studs de cidade cabem de um lado a outro do minimapa
	chegou = 18, -- studs: GPS some quando você chega
	-- alvo = nome do prédio no Workspace (a posição é lida dele); pos = posição reserva (x, z)
	lugares = {
		{ id = "BairroNobre", nome = "Bairro Nobre (casas)", emoji = "🏡", cor = Color3.fromRGB(200, 160, 60), alvo = "BairroNobre", pos = Vector2.new(836, 0) },
		{ id = "Concessionaria", nome = "Concessionária", emoji = "🏎", cor = Color3.fromRGB(150, 70, 200), alvo = "Concessionaria", pos = Vector2.new(309, 252) },
		{ id = "Esconderijo", nome = "Esconderijo", emoji = "🏚", cor = Color3.fromRGB(120, 90, 60), alvo = "Esconderijo", pos = Vector2.new(329, 322) },
		{ id = "Posto", nome = "Posto + Conveniência", emoji = "⛽", cor = Color3.fromRGB(40, 160, 80), alvo = "Posto", pos = Vector2.new(120, 102) },
		{ id = "Restaurante", nome = "Restaurante", emoji = "🍳", cor = Color3.fromRGB(40, 160, 80), alvo = "Restaurante", pos = Vector2.new(-100, 102) },
		{ id = "LojaDeArmas", nome = "Loja de armas", emoji = "🔫", cor = Color3.fromRGB(90, 110, 140), alvo = "LojaDeArmas", pos = Vector2.new(91, -100) },
		{ id = "Banco", nome = "Banco", emoji = "🏦", cor = Color3.fromRGB(200, 60, 60), alvo = "Banco", pos = Vector2.new(-90, -100) },
		{ id = "Joalheria", nome = "Joalheria", emoji = "💍", cor = Color3.fromRGB(200, 60, 60), alvo = "Joalheria", pos = Vector2.new(-120, -255) },
		-- (Receptador saiu do mapa em 04/12/2026: agora são 4 escondidos, ver Config.Receptadores)
		{ id = "LavaJato", nome = "Lava-jato (lava 30%)", emoji = "🧼", cor = Color3.fromRGB(60, 140, 220), alvo = "LavaJato", pos = Vector2.new(322, -104) },
		{ id = "Lavanderia", nome = "Lavanderia (lava 20%)", emoji = "👕", cor = Color3.fromRGB(60, 140, 220), alvo = "Lavanderia", pos = Vector2.new(-282, 263) },
		{ id = "Clube", nome = "Clube noturno (lava 10%)", emoji = "🍸", cor = Color3.fromRGB(60, 140, 220), alvo = "Clube", pos = Vector2.new(98, 282) },
		{ id = "Barbearia", nome = "Barbearia (cabelo)", emoji = "💈", cor = Color3.fromRGB(200, 50, 90), alvo = "Barbearia", pos = Vector2.new(168, -125) },
		{ id = "LojaRoupas", nome = "Loja de roupas", emoji = "👕", cor = Color3.fromRGB(60, 140, 230), alvo = "LojaRoupas", pos = Vector2.new(-268, 80) },
		{ id = "EstudioTatuagem", nome = "Estúdio de tatuagem", emoji = "🖋", cor = Color3.fromRGB(200, 50, 140), alvo = "EstudioTatuagem", pos = Vector2.new(468, 80) },
		{ id = "LojaJoias", nome = "Joias e acessórios", emoji = "💎", cor = Color3.fromRGB(230, 175, 40), alvo = "LojaJoias", pos = Vector2.new(296, 80) },
		{ id = "Pesqueiro", nome = "Pesqueiro (pesca)", emoji = "🎣", cor = Color3.fromRGB(40, 150, 200), alvo = "Pesqueiro", pos = Vector2.new(-352, 396) },
		{ id = "Delegacia", nome = "Delegacia", emoji = "👮", cor = Color3.fromRGB(40, 70, 150), alvo = "Delegacia", pos = Vector2.new(-327, 92) },
		{ id = "Prisao", nome = "Prisão", emoji = "⛓", cor = Color3.fromRGB(90, 90, 100), alvo = "Prisao", pos = Vector2.new(-312, -312) },
		-- comunidades (bairros pobres): o GPS leva até a banca do fornecedor de contrabando (Config.Favelas / Contrabando)
		{ id = "MorroVelho", nome = "Morro Velho (banca do Tio Juca)", emoji = "📦", cor = Color3.fromRGB(170, 110, 70), alvo = "FornecedorMorroVelho", pos = Vector2.new(-264, -420) },
		{ id = "VilaEsperanca", nome = "Vila Esperança (banca da Dona Rô)", emoji = "📦", cor = Color3.fromRGB(170, 110, 70), alvo = "FornecedorVilaEsperanca", pos = Vector2.new(300, 393) },
	},
}

-- Iluminação da cidade (Sistemas/Ambiente.lua aplica ao ligar o servidor). Pedido do Felipe (03/12/2026):
-- "mais cara de cidade" — céu nublado, neblina no fundo, cores mais frias, sombras suaves.
Config.Ambiente = {
	hora = 14.5, -- ClockTime
	brilho = 2.2,
	exposicao = -0.15,
	ambiente = Color3.fromRGB(70, 74, 84), -- luz em lugares fechados/sombra
	ambienteFora = Color3.fromRGB(118, 124, 136),
	difusoAmbiente = 0.55, -- EnvironmentDiffuseScale
	especularAmbiente = 0.45, -- EnvironmentSpecularScale
	sombras = true,
	maciezSombra = 0.45,
	-- névoa de longe (pedido do Felipe, 03/12/2026): perto nítido, ~150 studs pela metade, ~300 some — troca de tiro
	-- mais de perto, sem virar muro. Tom cinza levemente esverdeado. Mais fechada = densidade/offset maiores.
	-- névoa clássica (usada quando existe): perto nítido, ~150 studs meio apagado, some em `fim`. Menos densa = `fim` maior.
	nevoa = { inicio = 30, fim = 420, cor = Color3.fromRGB(168, 174, 172) },
	-- (a Atmosphere abaixo só vale se `nevoa` for apagada)
	atmosfera = { densidade = 0.5, offset = 0.34, cor = Color3.fromRGB(186, 192, 190), decaimento = Color3.fromRGB(106, 114, 112), brilho = 0, neblina = 2.4 },
	nuvens = { cobertura = 0.82, densidade = 0.55, cor = Color3.fromRGB(205, 208, 214) },
	correcao = { saturacao = -0.12, contraste = 0.08, brilho = 0, tom = Color3.fromRGB(236, 240, 250) },
	bloom = { intensidade = 0.35, tamanho = 22, limite = 1.4 },
	-- CICLO DIA/NOITE (pedido do Felipe, 03/12/2026): 1 hora de verdade por dia do jogo, ~45 min de dia e ~15 de noite.
	-- `hora` acima é onde o servidor começa. Os números de cima são os do DIA; `noite` são os do meio da noite;
	-- no nascer/pôr do sol eles se misturam e a névoa puxa para o laranja.
	ciclo = {
		ligado = true,
		amanhecer = 5.8, -- de amanhecer até anoitecer o relógio anda na velocidade do dia
		anoitecer = 18.6,
		minutosDia = 45,
		minutosNoite = 15,
		nascer = 6, -- o sol do Roblox nasce ~6h e se põe ~18h (é aqui que as cores mudam)
		por = 18,
		noite = {
			brilho = 1.4,
			exposicao = 0.15,
			ambiente = Color3.fromRGB(46, 50, 66),
			ambienteFora = Color3.fromRGB(84, 92, 120), -- não deixar a noite preta: ainda dá para ver quem atira
			nevoa = Color3.fromRGB(30, 35, 48),
			tom = Color3.fromRGB(205, 215, 245), -- ColorCorrection azulada
		},
		corCrepusculo = Color3.fromRGB(214, 146, 104), -- névoa no nascer/pôr do sol
	},
}

-- RUAS COM CARA DE CIDADE (ServerStorage/RuasReais.lua, roda depois do MontarCidade): asfalto e calçada com
-- material de verdade no lugar das peças da Kenney, remendos, bueiros, faixas de pedestre gastas, sem faixa
-- pintada no meio; postes de madeira com fios e postes de luz curvos. Pedido do Felipe (03/12/2026).
Config.Ruas = {
	corAsfalto = Color3.fromRGB(84, 84, 86),
	corCalcada = Color3.fromRGB(168, 166, 160),
	corGrama = Color3.fromRGB(80, 118, 62), -- canteiro do meio das avenidas
	larguraCalcada = 7, -- da beira do asfalto até o fim da rua (MapaCidade.meiaRua); 04/12: calçada larga
	meioCanteiro = 4, -- meia largura do canteiro de concreto no meio das avenidas
	faixasPorSentido = 3, -- faixas pintadas em cada sentido
	tracejado = { 6, 8 }, -- tamanho do traço e do vão das linhas entre as faixas
	altCalcada = 0.2, -- quanto a calçada fica acima do asfalto (guia)
	remendosPor1000 = 1.6, -- remendos de asfalto a cada 1000 studs² de rua
	bueiroCada = 110, -- studs entre bueiros
	faixaPedestre = true,
	-- postes de madeira (um lado de cada rua) com 3 fios em cima e 1 cabo mais baixo
	distPostes = 48,
	altPoste = 28,
	flechaFio = 2.6, -- quanto o fio "embarriga" no meio
	transformadorCada = 3, -- 1 a cada N postes tem transformador
	-- postes de luz curvos (trocam os "light-square" da Kenney)
	altLuz = 21,
	corLuz = Color3.fromRGB(255, 186, 110), -- amarelo de sódio
	brilhoLuz = 7, -- SpotLight (2,4 quase não aparecia no asfalto)
	alcanceLuz = 56,
	luzLigaAntes = 6.4, -- liga se ClockTime < isso (combina com Config.Ambiente.ciclo)
	luzLigaDepois = 17.9, -- ou > isso
	-- SEMÁFOROS de braço por cima da avenida (pedido do Felipe 04/12/2026: "farol" = semáforo). 2 postes por cruzamento,
	-- cada um com um braço sobre cada rua; todos os cruzamentos trocam juntos: rua H verde → amarelo → todos vermelhos →
	-- rua V verde → amarelo → todos vermelhos.
	semaforo = { verde = 14, amarelo = 3, todosVermelhos = 1.5, altura = 19, recuo = 2.5 },
}

-- OUTDOORS (ServerStorage/Outdoors.lua, pedido do Felipe 04/12/2026): placas de propaganda na beira das ruas grandes.
-- Marcas inventadas; algumas anunciam lugares do próprio jogo. Para trocar um anúncio, mude a lista `anuncios`.
Config.Outdoors = {
	maximo = 22, -- quantos no máximo
	distancia = 40, -- studs entre candidatos ao longo da rua
	distanciaMinima = 90, -- entre dois outdoors
	afastamento = 7, -- da beira da rua (fim da calçada) até o outdoor
	folgaCruzamento = 25, -- não põe tão perto de cruzamento
	altura = 16, -- altura dos postes (base do painel)
	largura = 30,
	alturaPainel = 11,
	anuncios = {
		{ emoji = "🏎", titulo = "HIPERCARRO X", frase = "0 a 100 antes do semáforo abrir · Concessionária", cor1 = Color3.fromRGB(20, 20, 30), cor2 = Color3.fromRGB(200, 30, 60) },
		{ emoji = "🍔", titulo = "TIO BETO BURGER", frase = "O hambúrguer mais suculento da cidade", cor1 = Color3.fromRGB(255, 170, 30), cor2 = Color3.fromRGB(220, 60, 20) },
		{ emoji = "💈", titulo = "BARBEARIA DO NECO", frase = "Corte na régua por $250 · perto da loja de armas", cor1 = Color3.fromRGB(30, 60, 160), cor2 = Color3.fromRGB(200, 40, 50) },
		{ emoji = "📻", titulo = "REIS FM 98.7", frase = "O som que manda nas ruas", cor1 = Color3.fromRGB(120, 30, 200), cor2 = Color3.fromRGB(255, 60, 170) },
		{ emoji = "🎣", titulo = "PESQUEIRO SEU BENÉ", frase = "Vara de pescar por $250 · Beira-Lago", cor1 = Color3.fromRGB(20, 120, 200), cor2 = Color3.fromRGB(40, 200, 170) },
		{ emoji = "🏦", titulo = "BANCO DA CIDADE", frase = "Seu dinheiro guardado com segurança*", cor1 = Color3.fromRGB(10, 70, 60), cor2 = Color3.fromRGB(40, 160, 90) },
		{ emoji = "🥤", titulo = "BOLHAS COLA", frase = "Gelada de verdade", cor1 = Color3.fromRGB(180, 10, 20), cor2 = Color3.fromRGB(255, 70, 60) },
		{ emoji = "💪", titulo = "ACADEMIA FORÇA TOTAL", frase = "Primeiro mês grátis", cor1 = Color3.fromRGB(30, 30, 30), cor2 = Color3.fromRGB(255, 200, 0), corTexto = Color3.new(1, 1, 1) },
		{ emoji = "🏡", titulo = "MORE COMO UM REI", frase = "Mansões e casas para comprar ou alugar", cor1 = Color3.fromRGB(150, 110, 40), cor2 = Color3.fromRGB(240, 200, 90) },
		{ emoji = "📱", titulo = "CELULAR NOVO", frase = "Aperte TAB e veja tudo da cidade", cor1 = Color3.fromRGB(60, 40, 140), cor2 = Color3.fromRGB(40, 160, 255) },
		{ emoji = "🚗", titulo = "LAVA-JATO BOLHA AZUL", frase = "Seu carro brilhando em minutos", cor1 = Color3.fromRGB(0, 110, 200), cor2 = Color3.fromRGB(120, 220, 255) },
		{ emoji = "🍕", titulo = "PIZZA DA NONNA", frase = "Entrega em 30 minutos ou é de graça", cor1 = Color3.fromRGB(30, 130, 50), cor2 = Color3.fromRGB(210, 40, 40) },
	},
}

-- GRAMADO (04/12/2026, "melhora visual da grama da cidade"): manchas de grama por cima do workspace.Chao, onde o chão
-- está livre (ServerStorage/Gramado.lua, roda depois da cidade). Cada tipo aparece numa faixa do ruído (`ruido`);
-- fora das faixas fica a grama do próprio chão. corChao/corGramaTerreno = cor da grama lisa e dos morros.
Config.Gramado = {
	corChao = Color3.fromRGB(92, 128, 60),
	corGramaTerreno = Color3.fromRGB(92, 128, 60),
	decoracaoTerreno = true, -- grama 3D que balança nos morros do Terreno
	limite = 700, -- metade do chão
	passo = 18, -- distância entre as tentativas
	tamanho = { 12, 26 }, -- lado de cada mancha (studs)
	escalaRuido = 120, -- tamanho das "regiões" de cada tipo
	semente = 1204,
	tipos = {
		{ ruido = { -1, -0.22 }, material = Enum.Material.Grass, cor = Color3.fromRGB(70, 104, 46), variacao = 0.025, altura = 0 },
		{ ruido = { -0.22, -0.06 }, material = Enum.Material.LeafyGrass, cor = Color3.fromRGB(84, 116, 50), variacao = 0.025, altura = 0.015 },
		{ ruido = { 0.08, 0.26 }, material = Enum.Material.Grass, cor = Color3.fromRGB(112, 140, 70), variacao = 0.025, altura = 0.03 },
		{ ruido = { 0.26, 0.32 }, material = Enum.Material.Ground, cor = Color3.fromRGB(116, 102, 70), variacao = 0.02, altura = 0.045 },
		{ ruido = { 0.32, 1 }, material = Enum.Material.LeafyGrass, cor = Color3.fromRGB(122, 132, 68), variacao = 0.025, altura = 0.06 },
	},
}

-- ÍCONES FLUTUANTES acima dos lugares (Cliente/Marcadores.lua): meio transparentes, dá para ver de longe.
-- Folha entregas/IconesLugares.png (game-icons.net, CC BY 3.0 — crédito em CREDITOS.md),
-- montada por ferramentas/assets/montar_icones_lugares.py. Índice = posição na folha.
Config.Marcadores = {
	folha = "rbxassetid://105166073883988", -- 07/12/2026: + camiseta, pena com tinta, colar (lojas de visual)
	celula = 128,
	colunas = 4,
	icones = { banco = 0, armas = 1, joalheria = 2, posto = 3, restaurante = 4, concessionaria = 5, clube = 6, lavajato = 7,
		lavanderia = 8, receptador = 9, esconderijo = 10, pesqueiro = 11, delegacia = 12, prisao = 13, barbearia = 14,
		roupas = 15, tatuagem = 16, joias = 17 },
	-- lugar (id do Config.Mapa.lugares) -> ícone
	porLugar = {
		Banco = "banco", LojaDeArmas = "armas", Joalheria = "joalheria", Posto = "posto", Restaurante = "restaurante",
		Concessionaria = "concessionaria", Clube = "clube", LavaJato = "lavajato", Lavanderia = "lavanderia",
		Receptador = "receptador", Esconderijo = "esconderijo", Pesqueiro = "pesqueiro", Delegacia = "delegacia", Prisao = "prisao",
		Barbearia = "barbearia", LojaRoupas = "roupas", EstudioTatuagem = "tatuagem", LojaJoias = "joias",
	},
	acima = 24, -- studs acima do telhado
	tamanho = 46, -- pixels na tela (todos do mesmo tamanho, a qualquer distância)
	tamanhoNome = 15, -- pixels do nome escrito ao lado do ícone
	larguraNome = 130, -- espaço reservado para o nome (pixels)
	transparencia = 0.35, -- 0 = sólido, 1 = invisível
	pertoSome = 30, -- studs: perto do lugar o ícone some (não atrapalha a visão)
	longeMax = 260, -- studs: só aparecem os lugares perto de você (antes era a cidade toda e poluía a tela)
	-- o lugar marcado no GPS aparece sempre, de qualquer distância
}

-- Trabalhos honestos: dinheiro vai direto para o banco (seguro)
Config.Trabalhos = {
	Posto = { pagamento = 35, tempoAbastecer = 3 },
	Restaurante = { pagamento = 45, tempoCozinhar = 4, tempoServir = 1 },
	-- PESCA (no lago do pesqueiro): com a vara de pescar na mão, clique perto da água para jogar a linha; quando a
	-- boia afundar, clique de novo para puxar. Os peixes vão para a mochila e são vendidos na peixaria (dinheiro
	-- limpo, direto no banco).
	Pesca = {
		espera = { 4, 9 }, -- o peixe morde entre esses segundos (diminui com o nível de Pescador)
		distanciaMax = 10, -- se andar para longe do ponto, a linha solta
		-- chance de cada peixe (somam 1); o valor de venda está em Config.Itens
		mordida = 1.6, -- segundos para clicar de novo quando a boia afunda (senão o peixe escapa)
		alcance = { 6, 16 }, -- a boia cai na água entre essas distâncias na frente do jogador
		-- raro = true: a chance aumenta com o bônus "raro" do Pescador (Config.Habilidades.marcos.Pesca)
		peixes = { { id = "Lambari", chance = 0.45 }, { id = "Tilapia", chance = 0.32 }, { id = "Tucunare", chance = 0.17, raro = true }, { id = "Dourado", chance = 0.06, raro = true } },
	},
}

-- PESQUEIRO / LAGO (Sistemas/Pesqueiro.lua monta; a área fica reservada em ferramentas/gerar_cidade.py).
-- Canto sudoeste, passando da última rua até a beira do chão. A área inteira é zona segura (Config.ZonasSeguras).
-- Pesca com a VARA DE PESCAR (item VaraDePesca, comprada no expositor da peixaria): clique perto da água.
Config.Pesqueiro = {
	area = { -452, -248, 304, 472 }, -- xmin, xmax, zmin, zmax de tudo (zona segura)
	buraco = { -448, -288, 324, 472 }, -- buraco no chão onde fica o lago (múltiplos de 4: blocos do terreno)
	lago = Vector3.new(-368, 0, 398), -- centro do lago
	circulos = { -- forma do lago: círculos { x, z, raio } relativos ao centro (somados)
		{ 0, 0, 44 }, { 30, -12, 32 }, { -32, 12, 34 }, { 8, 30, 30 }, { -10, -30, 28 }, { -40, -18, 22 }, { 26, 24, 24 },
	},
	-- a água vai até y = 0 (rente à grama) e tem 12 de fundo no meio; o terreno usa blocos de 4 studs
	praia = 9, -- faixa de areia em volta da água
	agua = { cor = Color3.fromRGB(38, 96, 104), transparencia = 0.55, reflexo = 0.55, onda = 0.12, velocidade = 6 },
	entrada = Vector3.new(-248, 0, 392), -- onde o caminho encontra a calçada da avenida x = -200
	piers = { { 0, 40 }, { 95, 34 }, { 250, 36 } }, -- { ângulo a partir do centro (0 = leste, 90 = sul), comprimento }
	cadeiras = { -40, -25, 25, 40, 55, 120, 135, 150 }, -- ângulos das duplas de cadeiras de praia com guarda-sol
	precoVara = 250,
	-- peixaria de verdade (ServerStorage > PrediosNovos > Predio_Peixaria): pos = meio da frente, virada para a
	-- avenida x = -200 (+X); escala do molde; calcada = comprimento do caminho até a calçada da avenida
	peixaria = { pos = Vector3.new(-269, 0, 345), escala = 0.6, calcada = 27 },
}

-- PORTAS (Sistemas/Portas.lua): portas marcadas com a tag "Porta" são de vai e vem: abrem quando o boneco empurra
Config.Portas = {
	angulo = 95, -- graus máximos que a porta gira (para cada lado)
	raio = 2.3, -- "tamanho" do boneco para empurrar (um pouco maior que o corpo: a porta abre antes de travar)
	velocidadeMax = 400, -- graus por segundo no máximo ao empurrar
	volta = 70, -- graus por segundo voltando a fechar sozinha
}

-- ZONAS SEGURAS: dentro destes lugares ninguém leva nem causa dano de outro jogador (tiro ou soco).
-- alvo = nome do prédio no Workspace (a área é a caixa do prédio + margem).
Config.ZonasSeguras = {
	margem = 6,
	-- quem está EM COMBATE (Config.Combate.duracao) não entra: barreira vermelha só para ele + aviso
	combate = {
		alturaBarreira = 60, -- studs acima do prédio (não dá para pular por cima)
		distanciaAviso = 4, -- a menos disso da borda aparece "saia do PvP..."
		intervaloAviso = 4, -- segundos entre um aviso e outro
		distanciaVer = 30, -- a parede vermelha aparece a menos disso (studs)
		cor = Color3.fromRGB(255, 60, 60),
	},
	lugares = {
		{ alvo = "LojaDeArmas", nome = "Loja de armas" },
		{ alvo = "Delegacia", nome = "Delegacia" },
		{ alvo = "Prisao", nome = "Prisão" },
		{ alvo = "Concessionaria", nome = "Concessionária" },
		{ alvo = "Pesqueiro", nome = "Pesqueiro" },
		{ alvo = "LojaRoupas", nome = "Loja de roupas" },
		{ alvo = "EstudioTatuagem", nome = "Estúdio de tatuagem" },
		{ alvo = "LojaJoias", nome = "Joias e acessórios" },
	},
}

-- PROFISSÕES (Servicos/Habilidades.lua guarda o XP; contas em ReplicatedStorage/Niveis.lua).
-- Cada trabalho é uma profissão com nível próprio (1 a maxNivel). Cada tarefa feita dá XP; cada nível paga um pouco
-- mais e deixa o serviço mais rápido; nos MARCOS (abaixo) a profissão ganha um bônus temático novo.
-- O save guarda só o XP TOTAL de cada profissão: mudar a curva aqui recalcula o nível de todo mundo sozinho.
Config.Habilidades = {
	maxNivel = 50,
	xpPorTarefa = 10, -- por carro abastecido / prato servido / peixe pescado
	xpBase = 50, -- XP para ir do nível 1 ao 2
	xpCrescimento = 15, -- cada nível pede +15 XP a mais que o anterior (nível 50 = ~2.000 tarefas)
	bonusPagamentoPorNivel = 0.03, -- +3% de pagamento por nível acima do 1 (nível 50 = +147%)
	reducaoTempoPorNivel = 0.012, -- -1,2% no tempo de segurar E por nível acima do 1
	tempoMinimo = 0.4, -- nunca fica mais rápido que 40% do tempo original
	nomes = { Posto = "⛽ Frentista", Restaurante = "🍳 Cozinheiro", Pesca = "🎣 Pescador" },
	ordem = { "Restaurante", "Posto", "Pesca" }, -- ordem na tela do celular
	onde = { Posto = "Posto de gasolina", Restaurante = "Restaurante", Pesca = "Lago do pesqueiro" },
	-- título por faixa de nível (o último cujo nível já foi alcançado)
	titulos = {
		{ nivel = 1, nome = "Aprendiz" },
		{ nivel = 10, nome = "Ajudante" },
		{ nivel = 20, nome = "Profissional" },
		{ nivel = 30, nome = "Experiente" },
		{ nivel = 40, nome = "Especialista" },
		{ nivel = 50, nome = "Mestre" },
	},
	gorjetaValor = 0.5, -- gorjeta = +50% do pagamento daquela tarefa
	ricoMultiplicador = 3, -- cliente rico do posto paga 3x
	avisoDuracao = 4.5, -- segundos do aviso grande "SUBIU DE NÍVEL" (TrabalhoCliente)
	-- como cada bônus aparece na tela; "%d" recebe o valor (x100 se porcento = true)
	tipos = {
		gorjeta = { emoji = "💵", texto = "%d%% de chance de gorjeta (+50%%)", porcento = true },
		rico = { emoji = "🏎", texto = "%d%% de chance de cliente rico (paga 3x)", porcento = true },
		brinde = { emoji = "🥤", texto = "%d%% de chance de ganhar um Energético", porcento = true },
		pratoExtra = { emoji = "🍱", texto = "%d%% de chance de levar uma Marmita", porcento = true },
		comidaCura = { emoji = "❤", texto = "Comida cura +%d%% para você", porcento = true },
		raro = { emoji = "🐠", texto = "+%d%% de chance de peixe raro", porcento = true },
		dobro = { emoji = "🐟", texto = "%d%% de chance de pegar 2 peixes", porcento = true },
		mordida = { emoji = "⏱", texto = "+%.1f s para puxar o peixe", porcento = false },
	},
	-- MARCOS: no nível indicado o bônus passa a valer esse valor (o do mesmo tipo de antes é trocado, não soma)
	marcos = {
		Restaurante = {
			{ nivel = 5, tipo = "gorjeta", valor = 0.10 },
			{ nivel = 10, tipo = "pratoExtra", valor = 0.10 },
			{ nivel = 15, tipo = "gorjeta", valor = 0.20 },
			{ nivel = 20, tipo = "comidaCura", valor = 0.25 },
			{ nivel = 25, tipo = "pratoExtra", valor = 0.20 },
			{ nivel = 30, tipo = "gorjeta", valor = 0.30 },
			{ nivel = 35, tipo = "comidaCura", valor = 0.50 },
			{ nivel = 40, tipo = "pratoExtra", valor = 0.30 },
			{ nivel = 45, tipo = "gorjeta", valor = 0.40 },
			{ nivel = 50, tipo = "comidaCura", valor = 1.00 },
		},
		Posto = {
			{ nivel = 5, tipo = "gorjeta", valor = 0.10 },
			{ nivel = 10, tipo = "rico", valor = 0.05 },
			{ nivel = 15, tipo = "gorjeta", valor = 0.20 },
			{ nivel = 20, tipo = "brinde", valor = 0.10 },
			{ nivel = 25, tipo = "rico", valor = 0.10 },
			{ nivel = 30, tipo = "gorjeta", valor = 0.30 },
			{ nivel = 35, tipo = "brinde", valor = 0.20 },
			{ nivel = 40, tipo = "rico", valor = 0.15 },
			{ nivel = 45, tipo = "gorjeta", valor = 0.40 },
			{ nivel = 50, tipo = "brinde", valor = 0.30 },
		},
		Pesca = {
			{ nivel = 5, tipo = "raro", valor = 0.25 },
			{ nivel = 10, tipo = "dobro", valor = 0.10 },
			{ nivel = 15, tipo = "raro", valor = 0.50 },
			{ nivel = 20, tipo = "mordida", valor = 0.4 },
			{ nivel = 25, tipo = "dobro", valor = 0.20 },
			{ nivel = 30, tipo = "raro", valor = 1.00 },
			{ nivel = 35, tipo = "mordida", valor = 0.8 },
			{ nivel = 40, tipo = "dobro", valor = 0.30 },
			{ nivel = 45, tipo = "raro", valor = 1.50 },
			{ nivel = 50, tipo = "mordida", valor = 1.2 },
		},
	},
}

-- NÍVEL DO PERSONAGEM: qualquer atividade dá XP. Cada nível melhora um pouco TODOS os atributos
-- (vida, energia, recarga da energia, velocidade e carga da bolsa), sem precisar escolher nada.
-- Do nível 1 ao maxNivel cada atributo cresce aos poucos até o bônus de bonusNoMaximo
-- (1.0 = +100%, dobra; 0.25 = +25%; 0 = não muda com o nível).
Config.Personagem = {
	maxNivel = 100,
	bonusNoMaximo = { vida = 1.0, energia = 1.0, folego = 1.0, velocidade = 0.25, carga = 1.0 },
	xpBase = 100, -- XP para ir do nível 1 ao 2
	xpCrescimento = 20, -- cada nível pede +20 XP a mais que o anterior
	xp = {
		trabalho = 10, -- por carro abastecido / prato servido
		vitrine = 25, -- por vitrine da joalheria
		bancoPorSegundo = 3, -- enquanto enche a bolsa no cofre
		abate = 40, -- por jogador abatido
		vendaPor100 = 2, -- a cada $100 vendidos no receptador
		lavagemPor100 = 2, -- a cada $100 lavados
	},
	-- como cada atributo aparece no app Skills do celular
	exibicao = {
		{ id = "vida", emoji = "❤", nome = "Vida máxima" },
		{ id = "energia", emoji = "⚡", nome = "Energia máxima" },
		{ id = "folego", emoji = "💨", nome = "Recarga da energia" },
		{ id = "velocidade", emoji = "👟", nome = "Velocidade" },
		{ id = "carga", emoji = "🎒", nome = "Carga da bolsa" },
	},
}

-- ESCONDERIJO: guarda dinheiro sujo, mas é precário — os ratos vão comendo.
Config.Esconderijo = {
	intervaloRatos = 600, -- a cada 10 minutos...
	perdaRatos = 0.05, -- ...os ratos comem 5% do que está guardado
}

-- MISSÕES (aparecem no celular). Uma de cada vez, em ordem.
-- tipo: "trabalho" (tarefas), "compraArma", "vitrine", "venda", "lavagem" ($ sujo lavado),
--       "banco" ($ tirado do cofre), "abate"
-- 🎓 TUTORIAL GUIADO (05/12/2026, Felipe: "tutorial bem detalhado... coloca no início para ele fazer uns trabalhos, umas
-- missões, assim ele vai entender a mecânica do jogo"). Servidor: Sistemas/Tutorial.lua; cliente: Cliente/Tutorial.lua.
-- Só para quem está começando (sem save); quem já jogava não vê, mas pode refazer pelo app 📖 Guia do celular.
-- Cada passo: `tipo` = "info" (texto + botão), "cliente" (o próprio jogo do jogador confere: andar, abrir o celular...),
-- "chegar" (chegar perto do lugar `lugar` de Config.Mapa.lugares: o GPS liga sozinho) ou "evento" (o servidor conta
-- `evento` até `meta`: trabalho, boneco, caixa...). `texto` = PC, `textoToque` = celular (se for diferente).
-- `premio` = { dinheiro (banco), xp } ao terminar o passo; `presente` = arma + munição dada ao COMEÇAR o passo.
Config.Tutorial = {
	distanciaChegar = 12, -- studs da BORDA do prédio do lugar para contar como "chegou"
	premioFinal = { dinheiro = 300, xp = 150 },
	-- JOGÁVEL (08/12/2026, Felipe: "tutorial escrito sem ser jogado é horrível, é melhor um tutorial jogável" e "se o
	-- jogador quiser pode pular o tutorial"). As telas de texto do começo saíram; tudo é feito jogando, com um cartão
	-- pequeno de dica. Vale só para quem faz pela 1ª VEZ (atributo EmTutorial):
	--   * `podePular`: botão "Pular tutorial" (toque 2 vezes) para todo mundo;
	--   * "Pular este passo" só aparece depois de `pularPassoDepois` s no mesmo passo (para ninguém ficar preso por bug);
	--   * `telaCheia` = passos "info" numa tela no meio com o boneco parado (false = cartão normal, sem prender);
	--   * enquanto faz, fica na área do tutorial (spawn + `area.lugares` + bonecos + `area.margem`): volta para dentro;
	--   * `protegido`: ninguém fere ele e ele não fere jogadores; ao terminar ganha os 5 min de proteção de novo.
	podePular = true,
	telaCheia = false,
	pularPassoDepois = 150,
	letrasPorSegundo = 32, leituraMin = 2.5, leituraMax = 7,
	area = { margem = 60, lugares = { "Posto", "LojaDeArmas" } },
	protegido = true,
	passos = {
		{ id = "andar", tipo = "cliente", titulo = "Ande e corra",
			texto = "Bem-vindo à cidade! Aqui todo mundo é do crime. Ande com W A S D e CORRA segurando SHIFT (gasta ENERGIA, a barra amarela).",
			textoToque = "Bem-vindo à cidade! Aqui todo mundo é do crime. Ande com o direcional (canto esquerdo) e toque em 🏃 para CORRER (gasta ENERGIA)." },
		{ id = "celular", tipo = "cliente", titulo = "Seu celular",
			texto = "Aperte TAB (ou clique no ícone do celular, na direita da tela). Lá ficam Mochila, Missões, Mapa, GPS, Garagem, Facção e muito mais.",
			textoToque = "Toque no ícone do CELULAR, na direita da tela. Lá ficam Mochila, Missões, Mapa, GPS, Garagem, Facção e muito mais." },
		{ id = "irPosto", tipo = "chegar", lugar = "Posto", titulo = "Vá até o posto",
			texto = "Siga a LINHA VERMELHA do GPS (no chão e no minimapa) até o Posto de gasolina. Trabalhar é o jeito mais seguro de começar." },
		{ id = "trabalhar", tipo = "evento", evento = "trabalho", meta = 2, titulo = "Trabalhe no posto", premio = { dinheiro = 100, xp = 40 },
			texto = "Segure E na BOMBA para pegar a mangueira e depois segure E no CARRO destacado. Faça 2 abastecimentos. Trabalho paga dinheiro LIMPO, direto no BANCO.",
			textoToque = "Chegue perto da BOMBA: aparece um cartão com 👆. Toque e SEGURE nele para pegar a mangueira, depois faça o mesmo no CARRO destacado. Faça 2 abastecimentos. Trabalho paga dinheiro LIMPO, direto no BANCO." },
		{ id = "dinheiro", tipo = "info", titulo = "Dinheiro limpo × sujo", botao = "ENTENDI",
			texto = "Trabalho paga no 🏦 BANCO (seguro). Crime paga 💰 SUJO, que CAI NO CHÃO se você morrer: lave no lava-jato, lavanderia ou clube." },
		{ id = "irLoja", tipo = "chegar", lugar = "LojaDeArmas", titulo = "Vá até a loja de armas",
			texto = "Siga o GPS até a loja de armas. Ela é ZONA SEGURA: lá dentro ninguém leva dano. Tem um presente esperando você!" },
		{ id = "equipar", tipo = "cliente", titulo = "Pegue sua arma", presente = { arma = "Pistola", municao = "Municao9mm", qtd = 30 },
			texto = "🎁 Você ganhou uma GLOCK e 30 balas! Aperte 2 para pegar a arma (1 = punhos). Aperte o mesmo número de novo para guardar.",
			textoToque = "🎁 Você ganhou uma GLOCK e 30 balas! Toque nela na barra de armas (embaixo) para pegar." },
		{ id = "treino", tipo = "evento", evento = "tiro", meta = 3, titulo = "Treine a mira", premio = { xp = 40 },
			texto = "Segure o BOTÃO DIREITO para mirar (o tiro fica bem mais certeiro) e clique para atirar. Dê 3 tiros. R recarrega.",
			textoToque = "Toque em 🎯 para mirar e SEGURE o botão vermelho para atirar. Dê 3 tiros. 🔄 recarrega." },
		{ id = "caixa", tipo = "evento", evento = "caixa", meta = 1, titulo = "Reviste uma caixa", premio = { xp = 30 },
			texto = "Caixas 📦 e baús 🧰 ficam DENTRO das lojas e de casas abandonadas (tem dentro da loja de armas). Segure E para revirar: sai dinheiro sujo, itens para vender e, com sorte, uma CHAVE de cofre (1%).",
			textoToque = "Caixas 📦 e baús 🧰 ficam DENTRO das lojas (tem dentro da loja de armas). Chegue perto: aparece um cartão com 👆. Toque e SEGURE nele para revirar: sai dinheiro sujo, itens para vender e, com sorte, uma CHAVE de cofre (1%)." },
		{ id = "missoes", tipo = "cliente", titulo = "Veja suas missões",
			texto = "Abra o celular e toque no app MISSÕES. São objetivos em sequência (trabalhar, roubar a joalheria, lavar dinheiro...) que pagam dinheiro e XP. Siga elas para aprender o resto do jogo!",
			textoToque = "Toque no ícone do CELULAR e depois no app MISSÕES. São objetivos em sequência que pagam dinheiro e XP. Siga elas para aprender o resto do jogo!" },
		{ id = "final", tipo = "info", titulo = "Pronto para as ruas!", botao = "CONCLUIR",
			texto = "A cidade é sua! +1 min de PROTEÇÃO. Faça dinheiro, crie uma FACÇÃO e domine os bairros para virar 👑 REI DA CIDADE." },
	},
}

Config.Missoes = {
	{ titulo = "Primeiro emprego", texto = "Faça 3 trabalhos no posto ou no restaurante.", tipo = "trabalho", meta = 3, dinheiro = 60, xp = 50 },
	{ titulo = "Ferramenta de trabalho", texto = "Compre uma arma na loja de armas.", tipo = "compraArma", meta = 1, dinheiro = 0, xp = 60 },
	{ titulo = "Brilho fácil", texto = "Quebre 2 vitrines da joalheria (segurando a arma).", tipo = "vitrine", meta = 2, dinheiro = 0, xp = 80 },
	{ titulo = "Conhecendo o receptador", texto = "Ache um dos 4 receptadores escondidos (becos e praça) e venda itens roubados.", tipo = "venda", meta = 1, dinheiro = 0, xp = 80 },
	{ titulo = "Dinheiro limpo", texto = "Lave $300 sujos (lava-jato, lavanderia ou clube).", tipo = "lavagem", meta = 300, dinheiro = 100, xp = 100 },
	{ titulo = "O grande golpe", texto = "Tire $500 do cofre do banco.", tipo = "banco", meta = 500, dinheiro = 0, xp = 150 },
	{ titulo = "Lei da rua", texto = "Abata 3 jogadores.", tipo = "abate", meta = 3, dinheiro = 0, xp = 200 },
}

-- LAVAGEM DE DINHEIRO: o único jeito de o dinheiro sujo virar dinheiro do banco.
-- Fique perto do balcão enquanto lava; se sair, morrer ou o dinheiro acabar, para.
-- Mais rápido = taxa maior.
Config.Lavagem = {
	distanciaMax = 14,
	locais = {
		LavaJato = { nome = "Lava-jato", taxa = 0.30, porSegundo = 80 },
		Lavanderia = { nome = "Lavanderia", taxa = 0.20, porSegundo = 50 },
		Clube = { nome = "Clube noturno", taxa = 0.10, porSegundo = 30 },
	},
}

-- Joalheria: só dá para roubar segurando uma arma de fogo
Config.Joalheria = {
	tempoQuebrar = 1.5, -- segundos segurando E na vitrine
	reposicao = 180, -- segundos para a vitrine voltar
	-- sorteio por vitrine: primeiro a RARIDADE (chance), depois um item dela. Quanto mais raro, mais vale
	-- (o valor de cada item está em Config.Itens; o receptador paga esse valor em dinheiro sujo).
	premios = {
		{ raridade = "comum", chance = 0.55, itens = { { item = "Brinco", quantidade = 2 }, { item = "AnelPrata", quantidade = 2 } } },
		{ raridade = "raro", chance = 0.28, itens = { { item = "Joia", quantidade = 1 }, { item = "CorrenteOuro", quantidade = 1 } } },
		{ raridade = "epico", chance = 0.13, itens = { { item = "Relogio", quantidade = 1 }, { item = "Colar", quantidade = 1 } } },
		{ raridade = "lendario", chance = 0.04, itens = { { item = "DiamanteRosa", quantidade = 1 }, { item = "RelogioCravejado", quantidade = 1 } } },
	},
}

-- RARIDADES de TODOS os itens (pedido do Felipe, 04/12/2026): comum < raro < épico < lendário.
-- Itens de pilha (munição, comida, roubados, peixes, ferramentas) têm a raridade fixa em Config.Itens (sem campo = comum).
-- Armas, acessórios, colete e capacete SORTEIAM a raridade na compra (Config.RaridadeCompra) e ficam melhores:
--   dano      = multiplica o dano da arma (de fogo e branca)
--   protecao  = multiplica os pontos do colete/capacete
--   acessorio = "força" do acessório (empunhadura tira mais recuo, pente estendido cabe mais bala)
-- cores (Felipe, 04/12/2026): comum VERDE, raro AZUL, épico ROXO, lendário LARANJA
Config.Raridades = {
	-- PENTE (Felipe 04/12/2026): cada raridade soma 10% do pente (no mínimo 1 bala) e a lendária +1 a mais:
	-- AK 30 → 33 → 36 → 40; pente de 10 → 11 → 12 → 14. pentePassos = quantos 10%; penteExtra = balas a mais.
	-- A conta está em Config.penteComRaridade (logo abaixo).
	comum = { nome = "Comum", cor = Color3.fromRGB(85, 200, 95), ordem = 1, dano = 1, protecao = 1, acessorio = 1, pentePassos = 0 },
	raro = { nome = "Raro", cor = Color3.fromRGB(60, 140, 255), ordem = 2, dano = 1.08, protecao = 1.2, acessorio = 1.3, pentePassos = 1 },
	epico = { nome = "Épico", cor = Color3.fromRGB(170, 80, 255), ordem = 3, dano = 1.16, protecao = 1.4, acessorio = 1.6, pentePassos = 2 },
	-- corAbate = cor na lista de abates (Felipe: "lendária vai ser dourado" lá)
	lendario = { nome = "Lendário", cor = Color3.fromRGB(255, 140, 30), corAbate = Color3.fromRGB(255, 205, 40), ordem = 4, dano = 1.25, protecao = 1.7, acessorio = 2, pentePassos = 3, penteExtra = 1 },
}
-- balas no pente de uma arma desta raridade (base = pente da arma, já com o pente estendido)
function Config.penteComRaridade(base: number, raridade: string?): number
	local R = Config.Raridades[raridade or "comum"] or Config.Raridades.comum
	if base <= 0 then
		return base
	end
	local passo = math.max(1, math.floor(base * 0.1 + 0.5))
	return base + passo * (R.pentePassos or 0) + (R.penteExtra or 0)
end
-- chance (%) de cada raridade ao COMPRAR arma, acessório, colete ou capacete (aparece na loja).
-- Comprar de novo o que já tem sorteia outra vez e fica com a MELHOR.
Config.RaridadeCompra = { { id = "comum", chance = 95 }, { id = "raro", chance = 4 }, { id = "epico", chance = 0.9 }, { id = "lendario", chance = 0.1 } }

-- Saque que cai no chão quando alguém morre (ou larga itens)
-- Saque no chão (Itens.lua): uma mochila 3D; o que cai a até `raioJuntar` studs de outra mochila entra nela
Config.Saque = {
	duracao = 180, -- segundos até sumir (volta a contar quando entra saque novo)
	raioJuntar = 12,
	distanciaMexer = 11, -- até onde dá para abrir a janela / pegar (studs do centro da mochila)
	distanciaMarca = 60, -- até onde aparece o ícone 🎒 em cima dela
	cor = Color3.fromRGB(62, 74, 52), -- verde militar
	corEscura = Color3.fromRGB(38, 44, 34),
	corDetalhe = Color3.fromRGB(150, 130, 90),
	corLuz = Color3.fromRGB(255, 210, 120),
}

--[[
	VEÍCULOS (compra na concessionária, chama pelo app Garagem do celular)
	modelo = nome do modelo em ServerStorage > VeiculosCompraveis (sem ele, a própria chave).
	tipo         "carro", "moto" ou "bike"
	preco        pago com o dinheiro do banco
	velocidade   velocidade máxima (studs/s ≈ km/h no velocímetro)
	aceleracao   quanto ganha de velocidade por segundo
	re           velocidade máxima de ré
	comprimento  tamanho do veículo no jogo (studs). Um boneco tem ~5 de altura.
	giro         graus extras se o modelo aparecer de costas (180) ou de lado (90)
	direcao      ângulo máximo das rodas da frente ao virar (graus)
]]
-- POSE DE QUEM DIRIGE (Poses.lua; 04/12/2026, pedido do Felipe: "posição para parecer que está na moto da vida real").
-- Juntas em graus {x, y, z} (lado direito; o esquerdo é o espelho). cintura x negativo = deita para frente;
-- ombro x = braço para a frente; quadril x = coxa para a frente; joelho x negativo = dobra a perna para trás.
Config.PosePilotar = {
	moto = {
		cintura = { -32, 0, 0 }, pescoco = { 20, 0, 0 },
		ombro = { 72, 0, 6 }, cotovelo = { 20, 0, 0 },
		quadril = { 62, 0, 10 }, joelho = { -125, 0, 0 }, tornozelo = { 35, 0, 0 },
	},
	bike = {
		cintura = { -22, 0, 0 }, pescoco = { 14, 0, 0 },
		ombro = { 62, 0, 6 }, cotovelo = { 18, 0, 0 },
		quadril = { 60, 0, 6 }, joelho = { -95, 0, 0 }, tornozelo = { 20, 0, 0 },
	},
	carro = { -- só os braços: mãos no volante (as pernas ficam na pose sentada do Roblox)
		ombro = { 55, 0, -12 }, cotovelo = { 35, 0, 0 }, -- z negativo = braço para dentro (a mão saía pela porta)
	},
}

-- ATIRAR PILOTANDO (pedido do Felipe 04/12/2026: "mirar em 3ª pessoa pilotando a moto e atirar"). Só nos tipos
-- abaixo (no carro não). Com arma de fogo na mão a mira aparece, o mouse mira e a câmera não volta sozinha para trás;
-- botão direito = câmera por cima do ombro + zoom da arma. O braço direito aponta a arma, o esquerdo fica no guidão.
Config.TiroVeiculo = {
	tipos = { moto = true, bike = true },
	distancia = 10, -- câmera atrás com arma na mão (studs; sem arma vale a distância do veículo)
	lado = 3.6, -- câmera para a direita com arma na mão (o corpo não tampa o meio da tela)
	altura = 1.3, -- acima da cabeça
	distanciaMirando = 6, -- mirando (botão direito)
	ladoMirando = 3,
	pitchMin = -60, pitchMax = 55, -- até quantos graus a câmera olha para baixo/cima com arma na mão
	giroCintura = 0.45, -- quanto do giro da mira a cintura acompanha (o resto é o braço)
	cinturaMax = 70, -- graus
	folgaOrigem = 0.35, -- servidor: segundos de movimento do veículo aceitos a mais na origem do tiro (ping)
}

-- 1ª PESSOA DIRIGINDO (V ou rodinha dentro do veículo; pedido do Felipe 04/12/2026). Câmera nos olhos, o mouse
-- olha em volta e depois de `voltar` segundos parado ela volta a olhar para a frente.
Config.DirigirPrimeiraPessoa = {
	olharMax = 120, -- graus para cada lado
	frente = 0.35, -- studs à frente do centro da cabeça
	altura = 0.25,
	voltar = 1.5,
	-- CARRO = câmera de capô (os modelos são só a casca: de dentro dava para ver através deles)
	capoFrente = 2.5, -- studs à frente da cabeça do motorista
	capoAltura = 0.75, -- acima da lataria naquele ponto
	olharMaxCarro = 75, -- graus para cada lado (mais que isso veria o carro "oco" por dentro)
}

Config.Veiculos = {
	-- (04/12/2026) modelos realistas da Creator Store em ServerStorage > VeiculosCompraveis, limpos.
	-- modelo = nome do modelo na pasta; neon = luz colorida embaixo (cor em Config.Neon, tecla N)
	Bicicleta = { nome = "Bicicleta Fat", modelo = "Real_BikeFat", tipo = "bike", preco = 800, velocidade = 30, aceleracao = 16, re = 8, comprimento = 6.5, giro = 0, direcao = 30, ordem = 1 },
	BicicletaSpeed = { nome = "Bicicleta Speed", modelo = "Real_BikeSpeed", tipo = "bike", preco = 1500, velocidade = 36, aceleracao = 18, re = 8, comprimento = 6.5, giro = 0, direcao = 28, ordem = 2 },
	Moto150 = { nome = "Moto 150", modelo = "Real_Moto150", tipo = "moto", preco = 12000, velocidade = 62, aceleracao = 30, re = 10, comprimento = 7.5, giro = 0, direcao = 28, ordem = 3 },
	SedanVelho = { nome = "Sedã Velho", modelo = "Real_SedanVelho", tipo = "carro", preco = 18000, velocidade = 56, aceleracao = 20, re = 16, comprimento = 15, giro = 0, direcao = 32, ordem = 4 },
	SUV = { nome = "SUV Urbano", modelo = "Real_SUV", tipo = "carro", preco = 45000, velocidade = 66, aceleracao = 24, re = 18, comprimento = 16, giro = 0, direcao = 30, ordem = 5 },
	MotoCustom = { nome = "Moto Custom", modelo = "Real_MotoCustom", tipo = "moto", preco = 60000, velocidade = 78, aceleracao = 38, re = 12, comprimento = 8.5, giro = 0, direcao = 28, ordem = 6 },
	Picape = { nome = "Picape Lifted", modelo = "Real_Picape", tipo = "carro", preco = 75000, velocidade = 68, aceleracao = 26, re = 18, comprimento = 18, giro = 0, direcao = 30, ordem = 7 },
	MotoEsportiva = { nome = "Moto Esportiva", modelo = "Real_MotoEsportiva", tipo = "moto", preco = 95000, velocidade = 96, aceleracao = 48, re = 12, comprimento = 8, giro = 0, direcao = 28, neon = true, ordem = 8 },
	MuscleClassico = { nome = "Muscle Clássico", modelo = "Real_Muscle1", tipo = "carro", preco = 120000, velocidade = 84, aceleracao = 34, re = 20, comprimento = 16.5, giro = 0, direcao = 30, neon = true, ordem = 9 },
	Muscle67 = { nome = "Muscle 67", modelo = "Real_Muscle2", tipo = "carro", preco = 160000, velocidade = 88, aceleracao = 36, re = 20, comprimento = 16.5, giro = 0, direcao = 30, neon = true, ordem = 10 },
	SedanEsportivo = { nome = "Sedã Esportivo RS", modelo = "Real_SedanRS", tipo = "carro", preco = 250000, velocidade = 94, aceleracao = 40, re = 20, comprimento = 16, giro = 0, direcao = 30, neon = true, ordem = 11 },
	EsportivoV8 = { nome = "Esportivo V8", modelo = "Real_EsportivoV8", tipo = "carro", preco = 480000, velocidade = 104, aceleracao = 46, re = 20, comprimento = 16, giro = 0, direcao = 30, neon = true, ordem = 12 },
	Peragrine = { nome = "Peragrine HS7", modelo = "Real_Peragrine", tipo = "carro", preco = 850000, velocidade = 112, aceleracao = 50, re = 20, comprimento = 16, giro = 0, direcao = 30, neon = true, ordem = 13 },
	Hipercarro = { nome = "Hipercarro X", modelo = "Real_Hipercarro", tipo = "carro", preco = 1600000, velocidade = 124, aceleracao = 56, re = 22, comprimento = 16.5, giro = 0, direcao = 28, neon = true, ordem = 14 },
	-- EXCLUSIVO da loja de Robux (soRobux: não aparece na concessionária). Molde = Hipercarro pintado de ouro.
	HipercarroOuro = { nome = "Hipercarro Dourado", modelo = "Real_HipercarroOuro", tipo = "carro", preco = 0, velocidade = 132, aceleracao = 62, re = 22, comprimento = 16.5, giro = 0, direcao = 28, neon = true, ordem = 15, soRobux = true },
}

-- DIREÇÃO DE JOGO (04/12/2026, pedido do Felipe: "qualquer relevo ele acaba empacando... física mais de jogo").
-- Sem roda física: cada roda é uma esfera lançada para baixo que empurra o carro como mola (VeiculosCliente.lua,
-- roda em quem dirige). Velocidade/aceleração/ré/giro de cada veículo continuam em Config.Veiculos.
Config.Direcao = {
	curso = 0.6, -- curso da mola = raio da roda × isso (limitado a cursoMin..cursoMax studs)
	cursoMin = 0.5,
	cursoMax = 1.2,
	apoio = 0.5, -- parado, a mola fica comprimida nessa fração do curso
	amortecer = 0.6, -- 0 = pula sem parar, 1 = sem quique nenhum
	forcaMax = 3.5, -- força máxima de uma mola (× o peso que ela segura)
	aderencia = 9, -- quanto o pneu segura de lado (por segundo; menor = derrapa mais)
	aderenciaDuasRodas = 14, -- moto e bicicleta
	freio = 95, -- studs/s² freando (apertou o contrário ou ninguém dirigindo)
	solto = 9, -- studs/s² perdendo velocidade com o acelerador solto
	subida = 0.85, -- quanto da gravidade da ladeira é cancelada (sobe morro e não desce sozinho parado)
	giroMax = 2.6, -- giro máximo (rad/s) em curva devagar
	giroMaxRapido = 1.3, -- giro máximo na velocidade máxima (curva mais aberta e controlável)
	giroResposta = 9, -- rapidez com que o carro chega no giro do volante
	volanteRapido = 0.6, -- na velocidade máxima o volante vira só (1 - isso) do total
	volanteSuave = 8, -- rapidez do volante (por segundo)
	distanciaVisual = 300, -- até onde os outros jogadores veem as rodas dos carros girando/subindo
}

-- NEON embaixo dos veículos com neon = true. A cor é do jogador (salva); N dirigindo ou o app Garagem trocam.
Config.Neon = {
	alcance = 14, -- até onde a luz pinta o chão (studs)
	brilho = 4,
	cores = {
		{ nome = "roxo", cor = Color3.fromRGB(170, 60, 255) },
		{ nome = "azul", cor = Color3.fromRGB(40, 140, 255) },
		{ nome = "verde", cor = Color3.fromRGB(40, 255, 110) },
		{ nome = "vermelho", cor = Color3.fromRGB(255, 40, 60) },
		{ nome = "rosa", cor = Color3.fromRGB(255, 70, 200) },
		{ nome = "ciano", cor = Color3.fromRGB(40, 240, 255) },
		{ nome = "amarelo", cor = Color3.fromRGB(255, 220, 40) },
		{ nome = "branco", cor = Color3.fromRGB(235, 240, 255) },
	},
}

-- SONS DOS VEÍCULOS (Cliente/SonsVeiculos.lua, 05/12/2026, pedido do Felipe: "moto e carro estão sem som, sons
-- genéricos por enquanto, individual para cada carro e moto"). Cada cliente toca, no chassi de cada veículo perto,
-- o motor em loop: o TOM sobe com a rotação (troca de marcha simulada pela velocidade) e o volume sobe acelerando.
-- motor = som em loop (gravado numa rotação fixa); tom = {parado, rotação máxima}; marchas = quantas trocas até a
-- velocidade máxima; partida = som ao sentar; buzina = som da tecla H dirigindo (tomBuzina muda o timbre).
-- Bicicleta: `pedal` em vez de motor (só toca andando), buzina = campainha. Sons grátis da Creator Store
-- (conferidos carregando no Studio); para trocar: search_asset tipo Audio e conferir TimeLength.
Config.SonsVeiculos = {
	distancia = 260, -- até onde se ouve um motor (studs); mais longe o som nem é criado
	volumeParado = 0.55, -- fração do volume com o motor em marcha lenta / sem acelerar
	suavizar = 6, -- rapidez com que a rotação acompanha a velocidade (por segundo)
	trocaMarcha = 0.18, -- segundos de "queda" de rotação na troca de marcha
	derrapagem = { som = "rbxassetid://73429750798250", volume = 0.5, minimo = 14 }, -- só carros; minimo = studs/s de lado
	partidaCarro = "rbxassetid://912961304",
	partidaMoto = "rbxassetid://2128805780",
	buzinaCarro = "rbxassetid://127513531122725",
	buzinaMoto = "rbxassetid://98887155647851",
	campainha = "rbxassetid://130596202107609", -- (provisória: buzina fina com tom alto até achar uma campainha)
	esperaBuzina = 0.6,
	duracaoBuzina = 0.8, -- segundos de buzina por toque (as gravações são compridas)
	veiculos = {
		Bicicleta = { pedal = "rbxassetid://7453582428", volume = 0.5, tom = { 0.8, 1.25 }, tomBuzina = 2.2 },
		BicicletaSpeed = { pedal = "rbxassetid://7453582428", volume = 0.45, tom = { 0.95, 1.45 }, tomBuzina = 2.5 },
		Moto150 = { motor = "rbxassetid://106535478991540", volume = 0.55, tom = { 0.9, 2.1 }, marchas = 4, tomBuzina = 1.25 },
		MotoCustom = { motor = "rbxassetid://95861625173344", volume = 0.75, tom = { 0.75, 1.7 }, marchas = 5,
			partida = "rbxassetid://132012479627692", tomBuzina = 0.9 },
		MotoEsportiva = { motor = "rbxassetid://6667206432", volume = 0.7, tom = { 0.9, 2.4 }, marchas = 6,
			partida = "rbxassetid://116586327098782", tomBuzina = 1.15 },
		SedanVelho = { motor = "rbxassetid://6593564565", volume = 0.6, tom = { 0.65, 1.45 }, marchas = 4, tomBuzina = 0.85 },
		SUV = { motor = "rbxassetid://97524379306964", volume = 0.65, tom = { 0.35, 1.15 }, marchas = 5,
			partida = "rbxassetid://105441819832255", tomBuzina = 0.95 },
		Picape = { motor = "rbxassetid://106671333492343", volume = 0.75, tom = { 0.3, 1.0 }, marchas = 5,
			partida = "rbxassetid://105441819832255", tomBuzina = 0.8 },
		MuscleClassico = { motor = "rbxassetid://72313412983055", volume = 0.85, tom = { 0.4, 1.45 }, marchas = 4,
			partida = "rbxassetid://88378021885683", tomBuzina = 0.85 },
		Muscle67 = { motor = "rbxassetid://96696023596925", volume = 0.85, tom = { 0.55, 1.5 }, marchas = 4,
			partida = "rbxassetid://131065304569931", tomBuzina = 0.8 },
		SedanEsportivo = { motor = "rbxassetid://93053081729071", volume = 0.75, tom = { 0.3, 1.1 }, marchas = 6,
			partida = "rbxassetid://99989796601740", tomBuzina = 1.05 },
		EsportivoV8 = { motor = "rbxassetid://76816757966116", volume = 0.85, tom = { 0.35, 1.3 }, marchas = 6,
			partida = "rbxassetid://131065304569931", tomBuzina = 1 },
		Peragrine = { motor = "rbxassetid://83133365463189", volume = 0.85, tom = { 0.25, 1.0 }, marchas = 7,
			partida = "rbxassetid://99989796601740", tomBuzina = 1.1 },
		Hipercarro = { motor = "rbxassetid://116815666457202", volume = 0.9, tom = { 0.35, 1.45 }, marchas = 7,
			partida = "rbxassetid://99989796601740", tomBuzina = 1.15 },
		HipercarroOuro = { motor = "rbxassetid://97906086586772", volume = 0.9, tom = { 0.3, 1.1 }, marchas = 7,
			partida = "rbxassetid://99989796601740", tomBuzina = 1.2 },
	},
}

-- Concessionária: o prédio é montado pelo servidor (Sistemas/Veiculos.lua) neste ponto do mapa.
-- giro = 90 deixa a frente virada para a rua x = 210.
Config.Concessionaria = {
	posicao = Vector3.new(309, 0, 252),
	giro = 90,
	vitrine = { "Hipercarro", "EsportivoV8", "MotoEsportiva" }, -- modelos expostos no salão (só enfeite)
	-- onde fica cada um da vitrine (mesma ordem): { x, z, giro } no espaço do lote. O vidro da frente do prédio
	-- fica em x = 14,3 e o salão vai de x -13,5 a 14,3 e de z -17,9 a ~40 (porta em z 9..12, balcão em z 14).
	-- Medido no Studio em 04/12/2026: antes a moto saía 1,3 stud para fora do vidro.
	vitrinePos = { { 6, -7, -25 }, { 6, 29, -25 }, { 9, 17, -25 } },
	esperaChamar = 4, -- segundos entre um "Chamar" e outro
	-- prédio de verdade (ServerStorage > PrediosNovos > Predio_Concessionaria): giro extra e tamanho máximo (largura, fundo)
	modeloGiro = 180,
	modeloTamanho = Vector2.new(52, 60),
}

-- a concessionária vende todos os veículos acima, em ordem
do
	local produtos = {}
	for id, v in Config.Veiculos do
		if not v.soRobux then
			table.insert(produtos, { tipo = "veiculo", id = id, ordem = v.ordem })
		end
	end
	table.sort(produtos, function(a, b)
		return a.ordem < b.ordem
	end)
	Config.Lojas.BalcaoConcessionaria = { titulo = "🏎 CONCESSIONÁRIA", produtos = produtos }
end

--[[
	LOJA DE ROBUX (Sistemas/LojaRobux.lua + Cliente/LojaRobuxUI.lua, botão 💎 LOJA na tela).
	Pedido do Felipe (04/12/2026): "coisas para os players gastarem robux... a minha maior fonte de renda".
	- passes   = GAME PASSES (compra 1 vez, vale para sempre). Criar no Creator Hub > Monetização > Passes.
	- produtos = DEVELOPER PRODUCTS (compra quantas vezes quiser). Creator Hub > Monetização > Produtos.
	`id` = número que o Creator Hub dá depois de criar (só dá para criar com o jogo PUBLICADO). Com id = 0 o item
	aparece "Em breve" no jogo de verdade; NO STUDIO ele é "comprado" na hora de graça (para testar).
	`robux` é só o preço mostrado na tela: o preço de verdade é o que for posto no Creator Hub (deixe igual).
	aba: exclusivos / dinheiro / boosts / pacotes
	Felipe (04/12/2026): itens PERMANENTES (passes, casas, vaga) são os mais caros e exclusivos — Mansão VIP 4.999, carro 2.499,
	AK Dourada 1.999, VIP 999 (3ª versão, "aumenta mais o preço das coisas em robux": nos jogos grandes de cidade os pacotes
	grandes passam de 1.250 e os passes pequenos ficam entre 19 e 199). Aluguel mínimo 7 dias.
	ALUGUEL dos exclusivos (Felipe: "comprar por 1 mês por um valor menor... 7 dias mínimo"): `aluguel` = opções de
	7 e 30 dias; cada uma é um DEVELOPER PRODUCT próprio (id próprio no Creator Hub). O tempo soma se alugar de novo,
	conta mesmo offline e, quando acaba, o item sai (a Mansão VIP devolve a casa que a pessoa tinha antes).
]]
Config.LojaRobux = {
	testeNoStudio = false, -- true = no Studio o item com id 0 sai de graça (só para testar; deixe false no lançamento)
	-- VIP (Felipe, 08/12/2026): "VIP agora 1.5xp 1.5dinheiro todas atividades" (o XP em dobro saiu da loja).
	-- `xp` multiplica todo XP; `dinheiro` multiplica o dinheiro GANHO em atividades (trabalhos, missões, caixas, cofres,
	-- banco, receptador, contrabando, pesca, recompensa) — Config.ganhoVip. Lavar/guardar/pegar do chão não multiplica.
	vip = { xp = 1.5, dinheiro = 1.5 },
	passes = {
		{ chave = "MansaoVIP", nome = "Mansão VIP", robux = 3499, id = 2118414351, aba = "exclusivos", emoji = "🏰", efeito = "imovel", imovel = "mansaoVip",
			aluguel = { { dias = 7, robux = 419, id = 3742239672 }, { dias = 30, robux = 1049, id = 3742239676 } },
			desc = "Mansão EXCLUSIVA com heliponto, letreiro dourado e tapete vermelho. Cofre de $5 milhões e 150 móveis. Nasce nela." },
		{ chave = "CarroOuro", nome = "Hipercarro Dourado", robux = 1749, id = 2117274395, aba = "exclusivos", emoji = "🏎", efeito = "veiculo", veiculo = "HipercarroOuro",
			aluguel = { { dias = 7, robux = 239, id = 3742239684 }, { dias = 30, robux = 559, id = 3742239736 } },
			desc = "O carro mais rápido da cidade, todo dourado com neon. Só existe na loja de Robux." },
		{ chave = "AKDourada", nome = "AK-47 Dourada", robux = 1399, id = 2117076393, aba = "exclusivos", emoji = "🔫", efeito = "arma", arma = "AKDourada", raridade = "lendario",
			aluguel = { { dias = 7, robux = 209, id = 3742239741 }, { dias = 30, robux = 449, id = 3742239748 } },
			desc = "AK-47 toda em ouro, sempre LENDÁRIA. Nunca cai quando você morre." },
		-- VIP (Felipe, 08/12/2026: "29,90 reais por mes ou 299,90 anual ou 999,90 permanente (ganha algumas armas, dinheiro
		-- como recompensa, apenas o pacote anual)"). Em Robux: o menor pacote oficial no Brasil é 500 Robux por R$ 29,90
		-- (~R$ 0,06 cada) → mês 499, ano 4.999, para sempre 16.699. NÃO renova sozinho (é compra de Robux, não assinatura).
		-- `brinde` = entregue junto (como um pacote) só no plano anual. `rotulo` = texto do botão.
		{ chave = "VIP", nome = "VIP", robux = 11689, id = 2116662393, aba = "exclusivos", emoji = "💎", efeito = "vip",
			aluguel = {
				{ dias = 30, robux = 349, id = 3742239829, rotulo = "1 MÊS" },
				{ dias = 365, robux = 3499, id = 3742239834, rotulo = "1 ANO 🎁",
					brinde = { armas = { "Fuzil", "DesertEagle" }, raridade = "epico", dinheiro = 500000,
						itens = { Municao556 = 5, Municao45 = 5 }, protecao = { Colete = "raro", Capacete = "raro" } } },
			},
			desc = "+50% de XP e +50% de dinheiro em TUDO (trabalhos, missões, caixas, cofres, roubos, vendas), 💎 no nome e acesso aos SERVIDORES VIP. Plano de 1 ano vem com brinde: AK-47 e Desert Eagle ÉPICAS, colete e capacete raros, munição e $500.000." },
		{ chave = "Bolsa", nome = "Bolsa grande", robux = 309, id = 2116320394, aba = "exclusivos", emoji = "👜", efeito = "bolsa",
			aluguel = { { dias = 7, robux = 59, id = 3742239841 }, { dias = 30, robux = 129, id = 3742239925 } },
			desc = "Carrega o DOBRO de dinheiro sujo nos assaltos." },
		{ chave = "SemRatos", nome = "Esconderijo blindado", robux = 239, id = 2118336365, aba = "exclusivos", emoji = "🐀", efeito = "ratos",
			desc = "Os ratos nunca mais comem o dinheiro guardado no esconderijo." },
	},
	produtos = {
		{ chave = "Dinheiro25k", nome = "$25.000", robux = 59, id = 3742239931, aba = "dinheiro", emoji = "💵", efeito = "dinheiro", valor = 25000 },
		{ chave = "Dinheiro150k", nome = "$150.000", robux = 209, id = 3742239943, aba = "dinheiro", emoji = "💵", efeito = "dinheiro", valor = 150000, selo = "+50%" },
		{ chave = "Dinheiro500k", nome = "$500.000", robux = 559, id = 3742239984, aba = "dinheiro", emoji = "💰", efeito = "dinheiro", valor = 500000, selo = "+100%" },
		{ chave = "Dinheiro2M", nome = "$2.000.000", robux = 1749, id = 3742240050, aba = "dinheiro", emoji = "💰", efeito = "dinheiro", valor = 2000000, selo = "MAIS VENDIDO" },
		{ chave = "Dinheiro6M", nome = "$6.000.000", robux = 3499, id = 3742240132, aba = "dinheiro", emoji = "🏦", efeito = "dinheiro", valor = 6000000, selo = "MELHOR VALOR" },
		-- XP 2× por 1 h / 6 h SAÍRAM (Felipe, 08/12/2026: "tirar esse xp dobrado"). O VIP dá +50% de XP.
		{ chave = "Protecao1h", nome = "Inventário protegido 1 hora", robux = 89, id = 3742240135, aba = "boosts", emoji = "🛡", efeito = "protecaoTempo", segundos = 3600,
			desc = "Por 1 hora, ao morrer você NÃO perde armas, munição e itens (o dinheiro sujo continua caindo)." },
		{ chave = "Vaga", nome = "+1 vaga na facção", robux = 169, id = 3742240141, aba = "boosts", emoji = "👥", efeito = "vaga",
			desc = "Mais um membro na sua facção (só o líder). Passa do limite de 10: até 15." },
		-- KIT REVANCHE (Felipe, 04/12/2026: "pop-up quando morre apresentando um kit de armas barato"): oferecido na tela
		-- de morte (Config.OfertaMorte, Cliente/OfertaMorte.lua) e também na aba Pacotes. `protecao` = colete/capacete entregues.
		{ chave = "KitRevanche", nome = "Kit Revanche", robux = 59, id = 3742240205, aba = "pacotes", emoji = "🎒", efeito = "pacote", raridade = "raro",
			armas = { "Pistola", "CanoSerrado" }, itens = { Municao9mm = 3, Cartucho12 = 2 }, protecao = { Colete = "comum" },
			desc = "Glock e Cano Serrado RAROS + colete + munição. Volte para a briga!" },
		-- Felipe (04/12/2026): "pacote iniciante é alguma pistola, pacote médio é alguma smg, e pacote pesado vira ak",
		-- cada um com colete + munição (arma, colete e munição caem ao morrer, como qualquer outro).
		{ chave = "PacoteIniciante", nome = "Pacote Iniciante", robux = 169, id = 3742240209, aba = "pacotes", emoji = "🔫", efeito = "pacote", raridade = "raro",
			armas = { "Pistola" }, itens = { Municao9mm = 4 }, protecao = { Colete = "comum" },
			desc = "Glock RARA + colete + 4 pacotes de 9mm." },
		{ chave = "PacoteMedio", nome = "Pacote Médio", robux = 349, id = 3742240211, aba = "pacotes", emoji = "🔥", efeito = "pacote", raridade = "raro",
			armas = { "Submetralhadora" }, itens = { Municao9mm = 6 }, protecao = { Colete = "comum" },
			desc = "Uzi RARA + colete + 6 pacotes de 9mm." },
		{ chave = "PacotePesado", nome = "Pacote Pesado", robux = 559, id = 3742240278, aba = "pacotes", emoji = "💥", efeito = "pacote", raridade = "epico",
			armas = { "Fuzil" }, itens = { Municao556 = 5 }, protecao = { Colete = "comum" },
			desc = "AK-47 ÉPICA + colete + 5 pacotes de 5.56." },
		{ chave = "PacoteSniper", nome = "Pacote Sniper", robux = 909, id = 3742240281, aba = "pacotes", emoji = "🎯", efeito = "pacote", raridade = "lendario",
			armas = { "AWP" }, itens = { Municao338 = 4 }, desc = "AWP LENDÁRIA + 4 pacotes de .338." },
		-- KITS (Felipe, 04/12/2026: "pacote 7 dias com tudo... mansão + hipercarro + ak dourada + xp + bolsa, coloca um
		-- desconto, cria pacote 30 dias e permanente, aba KITS"). `passes` = chaves dos passes de cima; `dias` = aluguel de
		-- cada um (soma no prazo que já tiver); sem `dias` = PARA SEMPRE (fica salvo no DataStore da loja, conta como dono).
		-- A tela mostra a soma avulsa riscada e o % de desconto.
		{ chave = "Kit7", nome = "Kit Rei da Cidade · 7 dias", robux = 769, id = 3742240286, aba = "kits", emoji = "👑", efeito = "kit", dias = 7,
			passes = { "MansaoVIP", "CarroOuro", "AKDourada", "VIP", "Bolsa" },
			desc = "Mansão VIP + Hipercarro Dourado + AK-47 Dourada + VIP + Bolsa grande por 7 dias." },
		{ chave = "Kit30", nome = "Kit Rei da Cidade · 30 dias", robux = 1749, id = 3742240341, aba = "kits", emoji = "👑", efeito = "kit", dias = 30,
			passes = { "MansaoVIP", "CarroOuro", "AKDourada", "VIP", "Bolsa" },
			desc = "Mansão VIP + Hipercarro Dourado + AK-47 Dourada + VIP + Bolsa grande por 30 dias." },
		{ chave = "KitPermanente", nome = "Kit Rei da Cidade · Para sempre", robux = 5599, id = 3742240345, aba = "kits", emoji = "👑", efeito = "kit",
			passes = { "MansaoVIP", "CarroOuro", "AKDourada", "VIP", "Bolsa" }, selo = "MELHOR VALOR",
			desc = "Mansão VIP + Hipercarro Dourado + AK-47 Dourada + VIP + Bolsa grande PARA SEMPRE." },
		{ chave = "Casa", nome = "Casa no Bairro Nobre", robux = 559, id = 3742240351, aba = "pacotes", emoji = "🏡", efeito = "imovel", imovel = "casa",
			desc = "Uma casa comprada (não alugada) para nascer, guardar dinheiro e decorar." },
		{ chave = "Mansao", nome = "Mansão no Bairro Nobre", robux = 1399, id = 3742240369, aba = "pacotes", emoji = "🏛", efeito = "imovel", imovel = "mansao",
			desc = "Mansão comprada com piscina, garagem para 2 e cofre de $1 milhão." },
	},
}

-- SERVIDORES VIP (Sistemas/ServidoresVip.lua): servidores reservados só para quem tem o VIP.
Config.ServidoresVip = {
	mapa = "ServidoresVIP_v1", -- MemoryStore com os servidores VIP abertos
	folga = 2, -- vagas deixadas livres (amigos entrando junto)
	validade = 90, -- s sem notícia = o servidor fechou
	intervalo = 20, -- s entre as atualizações do servidor VIP
	esperaConferir = 20, -- s depois do save carregar para conferir se quem entrou é VIP
}

-- VIP: dinheiro ganho numa atividade × Config.LojaRobux.vip.dinheiro (1,5) para quem tem o VIP (atributo PassVIP).
function Config.ganhoVip(player, valor: number): number
	if player and player:GetAttribute("PassVIP") then
		return math.floor(valor * (Config.LojaRobux.vip.dinheiro or 1) + 0.5)
	end
	return valor
end

-- NOME DO JOGO (pedido do Felipe, 04/12/2026): quem joga com o Roblox em português vê "pt", o resto vê "en".
Config.NomeJogo = { pt = "REIS DA CIDADE", en = "KINGS OF THE CITY" }

-- MÚSICA DA TELA INICIAL (toca só na tela de entrada, para ao clicar JOGAR)
-- Batidas de rap grátis da loja da Roblox (DistrokidOfficial). Para trocar: ponha outro id de "alternativas".
Config.MusicaMenu = {
	-- 07/12/2026 (Felipe: "música mais gangster EUA"): G-funk da Costa Oeste dos EUA (anos 90).
	-- Começa JÁ na tela de carregamento (ReplicatedFirst/TelaCarregamento, que tem o MESMO id escrito lá:
	-- trocou aqui, troque lá) e continua sem cortar na criação do personagem; some ao apertar JOGAR.
	id = 98844814917524, -- "Golden Era G-Funk" (4 min 14 s)
	volume = 0.45,
	entrada = 2, -- segundos para o som subir
	saida = 1.5, -- segundos para sumir depois do JOGAR
	alternativas = {
		1842771788, -- "G Funkin" (APM, 2 min 37 s, instrumental)
		73708280361606, -- "Westwave Legacy" (2 min 28 s)
		74848802860951, -- "G-Funk Style No. 4" (3 min 35 s)
		93671724863114, -- "Low and Slow Road" (4 min)
		1836378522, -- "Gangster" (APM, 4 min 14 s)
		74707859574076, -- a antiga: "Base de Rap Agresivo (EL Gangster)"
	},
}

return Config
