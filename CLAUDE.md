# Crime na Cidade — jogo de Roblox do Felipe

**Nome do jogo (04/12/2026): "Reis da Cidade" (pt-BR) / "Kings of the City" (inglês)** — `Config.NomeJogo`; a tela de
entrada mostra o nome em pt para quem tem o Roblox em português (`LocalizationService.RobloxLocaleId`), senão em inglês.
A pasta/projeto continuam com o nome antigo (CrimeNaCidade).
**Página do jogo (08/12/2026, decisão do Felipe): idioma ORIGINAL = INGLÊS** ("Kings of the City", capas `_en`) e
português/espanhol como TRADUÇÃO no Creator Hub (Localização). Captura e tradução automáticas da Roblox DESLIGADAS: o
texto do jogo é escrito em pt no código e traduzido pelo nosso `Traducao.lua`. Passo a passo em `entregas/GuiaDePublicacao.md`.

Leia este arquivo inteiro antes de mexer em qualquer coisa. Ele resume tudo que foi decidido e construído
numa conversa longa no app do Claude (claude.ai), de onde o projeto veio.

## Quem é o usuário e como falar com ele
- Felipe, do Brasil. Fale sempre em **português do Brasil**, simples e direto; ele não é programador profissional.
- O **Roblox Studio dele está em português**: diga os caminhos de menu em pt-BR (ex.: "Assistente",
  "Gerenciar Servidores MCP", "Ativar Studio como servidor MCP", "Exibir > Saída").
- Windows. Testa no Studio (botão Jogar/Play).
- **Pode parar o Play do Studio sempre, sem pedir** (autorização do Felipe, 03/12/2026). O que foi feito só no
  Play some ao parar: leve tudo para o modo Edição.
- Ele pede mudanças em mensagens curtas, às vezes várias seguidas. Aplique todas, entregue e explique em
  poucas linhas o que mudou e como testar.
- Não cite o jogo de referência pelo nome em nada do projeto (ele pediu para tirar todas as menções).

## Como trabalhar daqui pra frente
- **Fonte da verdade do código = a pasta `src/`.** A estrutura já é compatível com o **Rojo**
  (`*.server.lua` = Script, `*.client.lua` = LocalScript, `init.client.lua` = o próprio LocalScript, `*.lua` = ModuleScript).
  `default.project.json` sincroniza só os scripts (não mexe no mapa nem na pasta KitCidade).
- **Studio MCP** (confirmado na doc oficial em 01/12/2026 — https://create.roblox.com/docs/studio/mcp):
  o servidor MCP é embutido no Studio. Ligar: **Assistente > … > Gerenciar Servidores MCP >
  Ativar Studio como servidor MCP**. O **Claude Code está na lista de "Quick connect"**, então NÃO precisa
  digitar comando: em **Configurações do Assistente > Servidores MCP**, abra **Quick connect** e ligue o Claude Code.
  Depois **reinicie o Claude Code**. Confirmação = indicador verde com o número de clientes conectados.
  (Se algum dia precisar da forma manual, o comando atual é `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`
  — o comando com `cd /d ... && .\mcp.bat` que estava aqui antes está desatualizado.)

  **O que o MCP permite fazer** (muito mais do que se supunha; é o ciclo de teste completo):
  - `start_stop_play` aperta Play / para · `get_console_output` lê a Saída · `get_studio_state` diz se está rodando
  - `execute_luau` roda Luau (datamodel Edit, Client ou Server) · `script_read`, `multi_edit` (CRIA o script se
    o caminho não existir), `script_search`, `script_grep` leem e editam os scripts
  - `screen_capture` tira print do viewport — e grava **vídeo** durante o playtest
  - `user_keyboard_input` e `user_mouse_input` simulam teclado e mouse · `character_navigation` move o personagem
    → dá para testar de verdade o I do celular, o V da câmera, o Shift de correr e o tiro
  - `search_game_tree`, `inspect_instance` exploram a hierarquia · `insert_asset`, `search_asset` trazem modelos
  - `save_place` salva como File > Save (nunca publica) · `subagent` tipo `playtest` roda cenários
  - Todo tool call leva um `studio_id`; use `list_roblox_studios` para descobrir o ID do Studio aberto.
  Pré-requisito: Studio na última versão. Aviso da Roblox: cliente MCP lê e modifica o lugar aberto — só conecte
  clientes de confiança.
- **Não mande mais arquivos .rbxlx inteiros**: eles substituem o lugar dele e apagam os modelos importados
  (KitCidade). Edite os scripts no Studio em vez disso. Com o MCP, o `multi_edit` cria/edita script por script,
  então **o Rojo é opcional** — serve para a primeira carga dos 38 arquivos e para manter `src/` em sincronia.
- `build.py` gera um .rbxlx do zero a partir de `src/` + um mapa provisório de blocos (usado no começo,
  antes do MCP). `python build.py saida.rbxlx`. Se a variável `KIT_RBXMX` apontar para um .rbxmx da pasta
  KitCidade, ela entra no arquivo.
- **Testado no Studio pelo Claude via MCP em 01/12/2026**: Play sobe limpo (`[Jogo] Servidor pronto ✔` e
  `[Cidade] Cidade montada: 661 peças.`, nenhum erro na Saída). JOGAR faz nascer no SpawnLadroes; **I abre o celular
  sem Shift** (bug antigo resolvido); V troca para 3ª pessoa (Scriptable); Shift corre (16 → 26, gasta energia).
  Os 38 scripts do Studio conferem byte a byte com `src/`.
- No PC do Felipe o MCP foi configurado no Claude Code com
  `claude mcp add --scope user --transport stdio Roblox_Studio -- cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"`.
  O lugar aberto é o arquivo local `JogoCrime_v0.4.5.rbxlx` (save_place grava nele).
- **`ferramentas/verificar.py`** confere o código sem abrir o Studio (`python ferramentas/verificar.py`).
  Checa 5 coisas: (1) `Modulo.funcao()` que não existe no módulo, (2) `Config.Chave` não definida em Config.lua,
  (3) `Remotes.Canal` fora da lista EVENTOS/FUNCOES, (4) API do Roblox — `Instance.new`, `GetService`, `IsA`,
  `FindFirstChildOfClass` e todo `Enum.X.Y` — validada contra o `ferramentas/API-Dump.json` oficial
  (baixa sozinho se faltar), (5) `%%` fora de string (erro de sintaxe Luau) e `%%d` dentro de string
  (imprime `%d` literal) — foi exatamente o bug que travava a cidade, ver abaixo. Rode isso SEMPRE depois de mexer no código: pega erro de digitação de API e de
  nome de função, que são a maior parte do que quebra no Play.
  O verificador foi validado com erros injetados de propósito (pega todos). **Em 01/12/2026 passou com 0 problemas
  nos 38 arquivos / 5.833 linhas.** Isso NÃO substitui rodar no Studio: ele não pega erro de lógica, de ordem de
  execução nem peça faltando no mapa.

## Visão do jogo
Cidade moderna. **Todo jogador é criminoso** (não existe civil). Polícia de jogadores foi retirada por enquanto;
o Felipe disse que quer **criar uma mecânica de policial** (ainda não definiu se é time de jogadores ou "emprego").
O código da polícia antiga está dormente (ver "Polícia" abaixo). O perigo são os outros jogadores.
Documento de design (privado do Felipe, no claude.ai): https://claude.ai/artifact/KMwYRGBczhbHXX617RjHMx

## Sistemas prontos (todos os números em `src/ReplicatedStorage/Config.lua`)
- **Entrada**: tela "CRIME NA CIDADE" com personalização do boneco e botão JOGAR (Menu.lua, ver seção "Visual"). Personagem só nasce depois.
- **Proteção inicial 1 min** (Estado.lua; era 5 min, Felipe 09/12/2026 — `Config.Protecao.duracao = 60`): escudo + contador; acaba se atirar, assaltar, algemar ou socar.
  Pendente: sair e voltar renova (ideia: só renovar após 1 h).
- **Câmera FPS** (Camera.lua): 1ª pessoa travada (LockFirstPerson); **V** alterna 3ª pessoa por cima do ombro
  (câmera própria Scriptable, segue o mouse, não atravessa parede). **Rodinha do mouse = zoom** (04/12/2026): rodar para trás
  na 1ª pessoa sai para a 3ª pessoa colada no ombro (`DIST_MIN` 3,5), continua afastando até `DIST_MAX` 18 (passo 1,5)
  e qualquer meio-termo fica; rodar para frente no mínimo volta à 1ª pessoa. O V lembra a última distância.
  Testado no Play com `user_mouse_input` scrollDown/scrollUp.
  **Mouse solto na 3ª pessoa** (04/12/2026, pedido do Felipe: "no outro jogo consigo usar o mouse mais fácil"):
  o mouse só trava mirando (LockCenter) ou segurando o botão direito sem arma (LockCurrentPosition, gira a câmera);
  setas também giram. Com arma e mouse solto: cursor `GunCursor.png`, o boneco vira para o cursor e
  `ArmasCliente.pontoDaMira` usa o raio do cursor (ViewportPointToRay). 1ª pessoa continua travada. Corpo visível em 1ª pessoa (só cabeça/acessórios escondidos).
  Mira desenhada numa ScreenGui com IgnoreGuiInset (centro exato).
- **Movimento** (Movimento.lua): Shift corre (gasta energia), **Ctrl = cambalhota** (04/12/2026: "da mesma distância" do deslize = ~18 studs: `rolagemVelocidade` 33 × `rolagemDuracao` 0,55; o deslize ficou no correndo + C),
  **C agacha** (mais lento, recuo ×0,6). **Atirar com o Ctrl apertado** (07/12/2026): o Roblox NÃO dispara o `Tool.Activated` no clique com
  Ctrl segurado; o ArmasCliente aciona a ferramenta da mão (`tool:Activate()`/`Deactivate()`) nesse caso (testado: Glock e rajada da Uzi). Poses de agachar/rolar/soco feitas por código em `Poses.lua`
  (Motor6D.Transform no Stepped, aplicadas no servidor também para o hitbox). Faltam animações de verdade (Animation Editor).
  Shift Lock padrão desligado (`DevEnableMouseLock = false`).
- **Armas** (Armas.lua servidor / ArmasCliente.lua): tiro hitscan validado no servidor (munição, cadência, origem perto da cabeça).
  O tiro vai no centro exato da mira (raycast da câmera). **Pistola** semiautomática sem recuo (0,42 s entre tiros).
  **Fuzil e submetralhadora** com recuo progressivo (`recuo.crescimento`, aplicado como diferença por quadro via `Camera.girar`).
  Escopeta espalha chumbos. Munição por tipo (9mm, calibre 12, 5.56) vem do inventário ao recarregar (R).
  Ninguém começa armado (pistola custa $300).
- **Soco** (Socos.lua + Armas.lua): clique sem arma na mão; 9 de dano, alcance 5,5, 0,55 s, 5 de energia, empurrão.
- **Inventário/Celular** (InventarioUI.lua): fechado, é só um **ícone de celular no meio da lateral direita**
  (`IconeCelular`, desenhado com Frames, bolinha vermelha com convite de facção; desde 04/12/2026 — a "ponta" do aparelho
  aparecendo na borda foi tirada, pedido do Felipe). Aberto, o aparelho (320×600) entra deslizando da direita. Abre com
  **TAB ou M** (desde 07/12/2026; o I não funcionava para o Felipe; o TAB do Roblox abria a lista de jogadores e foi "afundado" pela prioridade; lido por UserInputService e ContextActionService prioridade 100000, com trava de 0,25 s) ou clicando no ícone.
  **ALT segurado solta o mouse** (botão Modal invisível) para clicar. Com o celular aberto a câmera continua girando.
  Linhas dos apps (`linha`/`secao`, 04/12/2026, "melhore para ficar melhor de ler"): letra de TAMANHO FIXO (título 16,
  detalhe 13 claro, seção 13) em vez de TextScaled, texto comprido quebra e o cartão cresce (AutomaticSize); 1 botão
  fica à direita, 2 ou mais numa fileira embaixo. A munição do HUD some com o celular aberto (ficava por cima).
  Apps: Mochila, Skills, Missões, Guia.
  Bug antigo (o I só abria com Shift apertado) **confirmado corrigido** no teste de 01/12/2026.
- **Dinheiro**: Banco (seguro, salvo, leaderstats "Banco") × **Dinheiro sujo** (atributo "Bolsa", cai ao morrer).
  **Receptadores** (desde 04/12/2026: 4 NPCs escondidos, 3 em becos e 1 na praça do parque, SEM ícone no mapa;
  `Config.Receptadores`) compram itens roubados e pagam **sujo**. A van antiga foi apagada.
  **Lavagem** (Lavagem.lua) é o único jeito de sujo virar banco: Lava-jato 30%/rápido, Lavanderia 20%, Clube noturno 10%/lento;
  precisa ficar perto do balcão. **Esconderijo** = cofre de sujo (E guarda, F pega); **ratos comem 5% a cada 10 min** (só online).
- **Morte**: tudo que carrega (sujo, armas, munição, itens) cai numa mochila no chão (Itens.lua), qualquer um pega com E.
  Desde 04/12/2026 ("saque no chão muito feio, não ficar acumulando"): a mochila é o modelo 3D `ServerStorage >
  MochilaSaque` (mochila de trilha marrom da Creator Store, MeshPart; o CFrame do molde guarda o giro "em pé") com
  ícone 🎒 redondo em cima; sem o molde, monta uma por peças. Saque que cai a até `Config.Saque.raioJuntar` (12) de
  outra mochila ENTRA nela (arma repetida fica com a raridade melhor) e o tempo de sumir volta a contar.
  **Toque no E abre / segurar pega tudo** (Felipe, 04/12/2026): `Cliente/SaqueChaoUI.lua` detecta o toque
  (ProximityPromptService HoldBegan → HoldEnded antes do HoldDuration, sem Triggered) e abre a janela (UI.janela) com
  a MESMA GRADE de quadradinhos da Mochila do celular (`Cliente/GradeItens`, sessão do celular): clicar num quadrado
  pega aquilo (sujo em pilhas de `Config.Mochila.pilhaSujo`, cada pilha só o valor dela), passar o mouse mostra nome e
  raridade embaixo, arma tem o nome escrito na cor da raridade, botão PEGAR TUDO; o servidor devolve o conteúdo no
  formato do inventário ({sujo, itens, armas, raridades}); RemoteFunction `SaqueChao`
  ("ver" | "pegar", tipo, id | "tudo") em Itens.lua, com as mesmas regras do pegar tudo (bolsa cheia, arma repetida)
  e `Config.Saque.distanciaMexer`. `InventarioAcao("largar", "sujo", valor)` larga só esse valor (pilhas do celular).
- **Sensibilidade mirando** (Camera.lua, a cada quadro): `UserInputService.MouseDeltaSensitivity` = tan(FOV/2) ÷
  tan(fovNormal/2) × `Config.Mira.sensibilidadeMirando` (mínimo `sensibilidadeMinima`); vale para a câmera do Roblox
  (1ª pessoa) e o GetMouseDelta (3ª). AWP na luneta (FOV 10) = 12,5% do giro; sem mirar = 1.
- **Queda de dano com a distância** (`Config.QuedaDano` + `Config.quedaDano(arma, dist)`, usado em Armas.lua): por arma,
  dano cheio até `inicio`, cai em linha até `minimo` em `fim`. Glock 35→150 studs até 40%, escopeta 15→70 até 15%,
  AK 70→280 até 55%, Sniper/AWP quase nada (85%/90% só depois de 900/1100). Antes: só depois da metade do alcance.
  **07/12/2026** (Felipe: "Uzi quase não dá dano de um pouco longe, 2 e 4 no HS" + "aumenta um pouco o dano das armas"):
  dano base de TODAS as armas de fogo +25% (Glock 16, Beretta 14, Revólver 30, Deagle 36, Escopeta 8 por chumbo, Cano
  Serrado 8, Uzi 8, MP5 10, AK 13, Sniper 65, AWP 92, Estilingue 10) e queda bem menor: pistolas 60→220 até 55%, Uzi
  60→220 até 50%, MP5 70→250 até 55%, AK 120→400 até 70%, revólver/Deagle até 65%; escopetas continuam de perto.
  Uzi a 150 studs: 5,8 (cabeça 10,4); antes 2,1 (3,8). Armas brancas não mudaram.
- **Lugares**: Banco (cofre, exige arma na mão), Joalheria (6 vitrines, exige arma na mão), Posto (trabalho: abastecer carro),
  Restaurante (trabalho: cozinhar e servir), Loja de armas, Conveniência, Lava-jato, Lavanderia, Clube, Esconderijo, Receptador.
  Delegacia e Prisão existem no mapa mas estão desativadas.
- **Alarmes** (Alertas.lua + AlertasCliente.lua): todo assalto avisa o servidor inteiro (faixa vermelha + marcador 🚨 com distância).
  Roubo novo só chama `Alertas.disparar(id, titulo, texto, posicao)`.
- **Habilidades de trabalho** (Habilidades.lua): nível 1–10 por trabalho (Frentista, Cozinheiro): +12% pagamento e −7% tempo por nível.
- **Nível do personagem** (Personagem.lua + Niveis.lua): XP de toda atividade; níveis 1–100. Sem pontos para escolher:
  cada nível melhora tudo sozinho até `Config.Personagem.bonusNoMaximo` (vida, energia, fôlego e carga dobram no 100;
  velocidade só +25%, pedido do Felipe). Testado: nível 100 = vida 200, energia 200, bolsa $3.000, andar 20, correr 32,5.
- **Energia** (02/12/2026): correr gasta 12/s (~8 s), rolar 20, soco 8 (era 3; 04/12 o Felipe pediu para gastar mais),
  tiro 6 (semi) / 2,5 por bala (automáticas; ×3 desde 04/12, pedido do Felipe); recarga 9/s depois de 1,5 s sem gastar (era 16/s e 1 s) e atirando a energia NÃO recarrega (`Config.Mira.energiaTiro*`, `Movimento.cansar`).
- **Menu de dev: APAGADO** (08/12/2026, lançamento). Para testar no Studio, dê dinheiro/armas/itens com um `Script`
  temporário no ServerScriptService (`Inventario.adicionarArma` + `Armas.darArma`, `Inventario.adicionar`, `Dados.addDinheiro`).
- **Missões** (Missoes.lua): 7 missões em cadeia (Config.Missoes), mostradas no celular e no painel.
- **Etiqueta acima da cabeça** (Etiquetas.lua): "05 | Nick", vermelho bandido / azul policial (Config.CorEtiqueta).
- **Salvamento** (Dados.lua, DataStore "CrimeCidade_v2"): banco, inventário, sujo, esconderijo, habilidades, personagem, missões
  (outros módulos registram com `Dados.registrar`). Pendente: sair do jogo no meio de tiroteio salva o que carrega (combat log).

## Cidade (modelos da Kenney, CC0)
- Kits usados: City Kit Roads, Commercial, Suburban (Industrial e Car Kit ainda não baixados).
- `entregas/KitCidade.zip`: 58 .glb **com textura embutida** (a Kenney deixa a textura em arquivo externo e o Roblox importava branco).
  O Felipe importou no Studio (Importar 3D). Os modelos devem ficar em **ServerStorage > KitCidade**.
- `src/ServerStorage/MontarCidade.lua` (gerado por `ferramentas/gerar_cidade.py`): coloca 661 peças (ruas em grade
  x = -170/0/210 e z = -130/0/130 desde 03/12/2026 — antes -160/0/200 e -120/0/120 —, postes, semáforos, 94 prédios/casas, árvores, horizonte). Roda no Play
  (chamado no Main) ou no editor: `require(game.ServerStorage.MontarCidade).montar(true)`.
  ESCALA = 20 studs por bloco Kenney. **FRENTE** (giro das fachadas) não confirmado: se os prédios ficarem de costas, use 180.
  As reservas de área (prédios do jogo) estão no topo de `gerar_cidade.py`; `ver_mapa.py` desenha a vista de cima.
- **BUG ACHADO E CORRIGIDO em 01/12/2026** — motivo pelo qual a cidade nunca apareceu:
  `MontarCidade.lua` tinha `if verAgora == nil and i %% 60 == 0 then` (linha 847). Em Luau, `%%` fora de string
  é **erro de sintaxe**: o módulo não compilava, então `require(...MontarCidade)` falhava e a cidade nunca era
  montada. Como a chamada no `Main` está dentro de um `task.spawn`, o erro ficava isolado nessa thread e o resto
  do servidor subia normalmente — por isso o sintoma era "a cidade simplesmente não aparece", sem quebrar o jogo.
  Havia um segundo caso na linha 855 (`"%%d peças"`), que imprimia `%d` literal justo na linha de diagnóstico.
  **Causa raiz:** em `gerar_cidade.py`, o bloco da linha 179 usa `''' % S` (aí `%%` vira `%` certo), mas o bloco
  da linha 213 é string literal — o `%%` passava direto. Corrigidos **o gerador e o arquivo gerado**; conferido
  que `python ferramentas/gerar_cidade.py <saida>` agora produz arquivo idêntico ao que está em `src/`.
  O verificador passou a checar isso (checagem 5).
- Status (01/12/2026): **a cidade monta e aparece** (661 peças). Os modelos importados no PC antigo se perderam;
  foram reimportados neste PC a partir de `entregas/KitCidade.zip` (Importar 3D com os 58 .glb, todos chegaram com
  textura) e movidos para ServerStorage > KitCidade, ancorados. O lugar no Studio ainda tinha o MontarCidade com o
  bug do `%%`; foi trocado pela versão de `src/`.
  Se sair `[Cidade] Pasta ServerStorage > KitCidade não encontrada ou vazia`, os modelos não estão no lugar certo.
- Detalhe visto no teste: o indicador "📷 3ª pessoa [V] trocar" (canto superior direito) fica parcialmente
  escondido atrás da ponta do celular fechado.

## Modelos 3D extras (importados em 01/12/2026, ainda NÃO usados pelo código)
Todos em **ServerStorage**, ancorados e sem scripts. Créditos/licenças em `CREDITOS.md` (motos e bikes são CC-BY: crédito obrigatório).
- `CarrosCenario` (14, Kenney Car Kit) — só enfeite de rua, o Felipe achou feios para comprar.
- `VeiculosCompraveis` (18) — o que o jogador vai **comprar e dirigir**: 10 da rgsdev (Sports, Roadster, Muscle, Muscle2,
  Limousine, Hatchback, Pickup, SUV, MonsterTruck, PoliceSports) com **carroceria + 4 rodas como MeshParts separados**
  (`<Nome> wheel front left` etc.); 4 Quaternius (RaceCar, BasicCar, CopCar, Taxi, peça única); motos Moto_jeremy e
  Moto_CorentinFatus (3 partes); bicicletas Bike_Zsky e Bike_jeremy. Tamanhos de importação variados: escalar ao usar.
- `Armas` (9, Quaternius: pistolas, revólver, escopetas, submetralhadoras, fuzis) — para trocar os modelos de bloco das armas.
- `ArmasBrancas` (21, 3DModelsCC0, com textura) — ideia do Felipe: **caixas** compradas pelo jogador com chance (não garantida)
  de tirar arma boa. Se a caixa puder ser paga com Robux (direto ou indireto), a Roblox OBRIGA mostrar a chance de cada item.
- `Comida` (12), `Moveis` (18), `Palmeiras` (5, gigantes: escalar), `KitIndustrial` (26, nomes `industrial-*`).
- **Cuidado com nomes**: `MontarCidade.acharKit` puxa para o KitCidade qualquer coisa solta no Workspace com nome da tabela
  LARGURA (ex.: `building-a`). Por isso os industriais foram renomeados com prefixo.
- **Importar no Studio**: o Felipe faz o Importar 3D (Início > Importar, Ctrl+A na pasta, Abrir, Iniciar importação) — o
  controle de tela pelo Claude abre uma 2ª janela do Studio e se perde. Os modelos chegam no Workspace ~1–3 min depois.
- **Cor no Roblox**: o importador ignora cor por material (FBX/OBJ/glTF baseColorFactor) e deixa cinza. Solução usada:
  converter para .glb com a cor numa textura-paleta embutida — scripts em `ferramentas/assets/`
  (`obj_para_glb.py`, `glb_cor_para_textura.py [--por-no]` mantém rodas separadas; `blender_exportar.py`/`blender_melee.py`
  rodam no Blender 5.3 instalado em `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`).
  Arquivos-fonte e pastas ParaImportar* ficam em `C:\Users\Lucas\Documents\AssetsCidade`.
- Próximo passo combinado: sistema de caixas de armas (com chances na tela).

## Veículos (feito em 01/12/2026, testado no Play)
- `Sistemas/Veiculos.lua` (servidor) + `Config.Veiculos` (13 veículos: preço, velocidade, aceleração, ré, comprimento,
  giro, direção) + `Config.Concessionaria`. A concessionária é **montada por código** em (237, 0, 160), frente para a
  avenida x = 200; o lote está reservado em `gerar_cidade.py`. O balcão `BalcaoConcessionaria` usa a Loja normal
  (`Config.Lojas.BalcaoConcessionaria`, produtos tipo "veiculo"). Compras salvas via `Dados.registrar("Veiculos")`;
  atributos do jogador `VeiculosComprados` ("id,id") e `VeiculoAtivo`.
- Celular: app **🚗 Garagem** (Chamar / Guardar) → remote `Veiculo` ("chamar", id) / ("guardar").
- Física: chassi invisível (casco de colisão) + 4 rodas cilíndricas com HingeConstraint Motor; as da frente viram
  girando o **Attachment** do encaixe no chassi (servo com peça intermediária ficou instável — não voltar a ele).
  AlignOrientation (PrimaryAxisParallel) mantém em pé (motos/bikes usam 4 rodas invisíveis). Dono da rede = motorista.
  `SINAL_MOTOR = -1` e `SINAL_DIRECAO = -1` conferidos no teste (W anda para frente, A vira à esquerda).
- Câmera: `Camera.lua` tem modo de direção (atrás do veículo, mouse olha em volta). `VeiculosCliente.lua` = velocímetro.
- Testado: compra ($ certo, recusa repetida), Chamar, Esportivo 127 studs reto a 71 km/h, curva A/D, moto em pé.
- **Cadeado** (04/12/2026, pedido "ninguém consegue roubar, evita rage quit"): o veículo chega TRANCADO (só o dono
  senta; quem sentar é tirado com `tirarDoBanco` = task.defer + Sit false + apaga a SeatWeld — Sit = false no mesmo
  instante não funciona). Destrancado, qualquer um dirige (dono da rede = quem dirige). Tecla **L** (VeiculosCliente)
  ou botão Abrir/Trancar no app Garagem → `Veiculo("trancar")`. Trancar com alguém dentro tira a pessoa. Atributos
  `Trancado` no modelo e `VeiculoTrancado` no jogador; o prompt mostra 🔒/🔓. Testado no Play com um boneco.
  Obs.: `Veiculos.chamar` falha com "Espere um pouco" nos primeiros segundos do servidor (os.clock baixo).
  NÃO testado ainda: o visual na tela (o Studio não desenhava o 3D enquanto estava atrás de outra janela), bicicletas,
  limusine e monster truck. Só o dono dirige; roubar carro de outro jogador pode virar mecânica no futuro.
- Testar pelo MCP: `require` no execute_luau gera cópia separada dos módulos; para mexer no estado do jogo rodando,
  crie um `Script` temporário em ServerScriptService com o código (some ao parar o Play).
- O gerador da cidade agora só usa modelos que existem em `entregas/KitCidade.zip` (antes sorteava modelos fora do kit).

## Cidade v2 e NPCs (02/12/2026)
- `gerar_cidade.py`: avenidas DUPLAS em z = 0 e x = 0 (duas pistas a ±20, canteiro com `light-square-double` e
  árvores), faixas de pedestre (`road-crossing`) ao lado de todo cruzamento, `CHANCE_LOTE_VAZIO = 0.2` (menos casas),
  e só usa modelos que estão em `entregas/KitCidade.zip`. Peças novas entram no zip com
  `ferramentas/assets/adicionar_ao_kit.py` (e o Felipe importa no Studio para ServerStorage > KitCidade).
  O Banco foi movido 10 studs para oeste no lugar (cabia na avenida dupla). Vista: `entregas/VistaDeCima_Cidade.png`.
  road-crossing e light-square-double importados em 02/12/2026: KitCidade tem 60 modelos e a cidade monta **680 peças**
  sem aviso de modelo faltando.
- `Sistemas/NPCs.lua` + `Config.NPCs`: 8 atendentes R15 atrás dos balcões (armas, conveniência, restaurante,
  concessionária, banco, lava-jato, lavanderia, clube). O ProximityPrompt do balcão é movido para o NPC.
  NPC tem atributo `NPC` no Humanoid e `Armas.aplicarDano` ignora. Se houver parede atrás do balcão, fica ao lado.
- Armas: `Config.Armas[x].modelo` = modelo Quaternius em ServerStorage > Armas; `giroModelo = 180` (o pacote vem
  com o cano para trás). Barra de armas própria (`Cliente/BarraArmas.lua`), a do Roblox fica desligada.
- CUIDADO no PowerShell 5.1: `Get-Content`/`Set-Content` sem `-Encoding` estraga acentos (já aconteceu). Edite
  arquivos com a ferramenta de edição ou com Python.

## Facções e Ranking mundial (02/12/2026, testado no Play)
- `Sistemas/Faccoes.lua` + `Config.Faccoes`: **criadas pelos jogadores** (custa $5.000 do banco, nome 3–20 letras sem
  acento, passa pelo filtro de texto da Roblox, não repete). Líder convida (só quem está no mesmo servidor), expulsa;
  sair passa a liderança; último que sai apaga a facção. DataStores `Faccoes_v1` / `FaccoesNomes_v1` (UpdateAsync).
  RemoteFunction `Faccao` (criar, convidar, aceitar, recusar, sair, expulsar, info). Atributos no jogador:
  Faccao, FaccaoId, FaccaoLider, FaccaoMembros, ConvitesFaccao. Etiqueta mostra `[Facção] 05 | Nick`.
- `Sistemas/Ranking.lua` + `Config.Ranking`: OrderedDataStores `Rank_<lista>_v1` — jogadores (dinheiro no banco,
  abates, nível/XP) e facções (abates e dinheiro GANHO pelos membros: `Ranking.ganho` em Trabalhos, Missoes,
  cofre do banco, receptador; `Ranking.abate` em Times). Envia a cada 120 s e ao sair; busca o top 10 a cada 60 s.
  RemoteFunction `Ranking`. Stats salvos em `Dados.registrar("Stats")`.
- Celular: apps **👥 Facção** e **🏆 Ranking**.
- **Só vira mundial com o jogo publicado** e, para testar no Studio, "Permitir acesso do Studio aos serviços de API"
  ligado (Configurações do jogo > Segurança). Sem isso tudo funciona só na memória do servidor ("⚠ Modo de teste").
- **Bug corrigido** (Etiquetas.lua): o Roblox troca a cabeça do boneco ao carregar o avatar, e a etiqueta sumia
  junto — nunca aparecia. Agora ela é recriada quando entra uma Head nova.
- Testar clique pelo MCP: as coordenadas do `user_mouse_input` são as do `AbsolutePosition` da GUI (sem somar o
  inset de 58 px). Segure LeftAlt (keyDown) antes para soltar o mouse.

## Celular novo, minimapa e GPS (02/12/2026, testado no Play)
- **Ícones**: Material Icons do Google (Apache 2.0, crédito em CREDITOS.md) numa folha só,
  `entregas/IconesCelular.png` (`ferramentas/assets/montar_icones.py <pasta dos png>`), enviada ao Roblox pelo
  `upload_image` do MCP → `Config.Celular.folhaIcones = rbxassetid://75011794399551`. `UI.icone(nome, props)` e
  `UI.mudarIcone` recortam a célula (índices em `Config.Celular.icones`). Para trocar/adicionar ícone: baixe o png,
  ponha na lista ORDEM do script, gere a folha, suba de novo (servidor local `python -m http.server` + `upload_image`)
  e troque o id no Config.
- **Celular** (InventarioUI.lua): papel de parede roxo (o fundo da tela é BRANCO de propósito: a cor vem do UIGradient),
  data em português, cartão com banco/sujo/guardado/missão, grade de 4 colunas com ícones de imagem, bolinha vermelha
  no 👥 quando há convite, cabeçalho do app com ícone, app entra deslizando. O "✕" não existe na fonte: use "X".
- **Mapa** (`Cliente/Mapa.lua` + `Config.Mapa` + `ReplicatedStorage/MapaCidade.lua`):
  - `MapaCidade.lua` é GERADO pelo `gerar_cidade.py` (ruas, canteiros, prédios, áreas do jogo). Mexeu no layout,
    rode o gerador: ele reescreve MontarCidade.lua e MapaCidade.lua juntos.
  - Minimapa no canto superior direito (190 px, ~260 studs), **gira com a câmera** (CanvasGroup + Frame "pivo"
    rotacionado; ícones contra-giram), "N" na borda, 🚨 dos alarmes, 📍 do GPS (na borda quando está longe).
    O indicador da câmera (📷 V) foi para baixo do minimapa (não fica mais atrás da ponta do celular).
  - App 🗺 Mapa: cidade inteira (norte para cima), botão Aproximar (2,5×, segue o jogador), lista de lugares com
    distância e botão GPS. Tocar no ícone do lugar no mapa também marca.
  - GPS: placa 📍 3D vista através das paredes + linha "📍 Banco · 109 m" embaixo do minimapa; some ao chegar (18 studs).
  - Lugares em `Config.Mapa.lugares` (alvo = nome do prédio no Workspace; `pos` é a reserva).

## Visual do personagem e tema novo das telas (02/12/2026, testado no Play)
- **Personalizar boneco** (`Sistemas/Visual.lua` + `Cliente/Menu.lua` + `Config.Visual`): menu inicial com abas
  Corpo (Homem/Mulher = partes dos pacotes 238/239 da Roblox, 8 tons de pele) · Cabelo (24) · Rosto · Roupa
  (camisa e calça 2D), fotos via `rbxthumb://type=Asset&id=...`, prévia 3D girando (arraste) e "Usar meu avatar do Roblox".
  Todos os itens são grátis e da própria Roblox, achados com `AvatarEditorService:SearchCatalogAsync` (CreatorName
  "Roblox", MaxPrice 0) e conferidos com `GetProductInfo`/`GetBundleDetailsAsync` no Studio.
  - **Rosto = cabeça inteira** (`HumanoidDescription.Head`, tipo DynamicHead 79): com `Head = 0` a Roblox usa a
    cabeça nova e o rosto 2D antigo (`Face`) NÃO aparece. As 17 cabeças vêm dos pacotes de rosto/corpo base.
  - Servidor: RemoteFunction `Visual` ("pegar" / "previa" / "salvar"); a escolha é validada (índices) e salva em
    `Dados.registrar("Visual")`. `Times` faz o boneco nascer com `Visual.carregarPersonagem` (LoadCharacterWithHumanoidDescription).
    Atributo `TemVisual`. Salvar no meio do jogo aplica na hora (`ApplyDescription`).
  - Prévia: `CreateHumanoidModelFromDescription` só roda no servidor → o modelo vai para `PlayerGui.PreviaVisual`
    (só o dono vê) e o menu copia para a ViewportFrame. **Cabelos 3D (WrapLayer) só encaixam no Workspace**: montado
    fora dele, o cabelo ficava ~2 studs abaixo da cabeça (bug relatado pelo Felipe). Por isso a prévia passa 6 Heartbeats
    no Workspace em (0, 3000, 0) e só depois é ancorada e movida. Conferido: 46 combinações cabelo × corpo, nascer com o
    visual e trocar no meio do jogo.
  - App **👕 Estilo** no celular (ícone com `acao`) abre a mesma tela com SALVAR/Cancelar (`Menu.personalizar()`).
- **Música da tela inicial** (03/12/2026, pedido "música meio de gangster quando abre o jogo"): `Config.MusicaMenu`
  (id, volume, entrada/saída em s, `alternativas`). `Menu.lua` cria um Sound "MusicaMenu" no SoundService (só no
  cliente, em loop, sobe o volume em 2 s) quando a tela abre no modo "entrar" e some em 1,5 s ao JOGAR. Abrir o
  👕 Estilo no meio do jogo não toca. Batidas de rap grátis (DistrokidOfficial), todas conferidas carregando no Studio.
- **Tema** (`UI.lua`): `UI.CORES`, `UI.painel` (vidro com borda), `UI.brilho`, `UI.borda`, `UI.selo(icone, cor, tam)`,
  `UI.janela({titulo, subtitulo, icone, cor, tamanho})` = janela com cabeçalho colorido e X (usada na Loja e no Dev).
  Folha de ícones nova com 32 ícones: `rbxassetid://93338824675209` (índices novos em `Config.Celular.icones`;
  `montar_icones.py` só ACRESCENTA no fim da lista).
- **HUD** (`HUD.lua`): selo de nível + barra de XP, linhas com ícone (banco, sujo, proteção, missão); barras de vida,
  colete e energia com ícone, "rastro" branco quando cai, coração pulsa com <30% de vida, bordas vermelhas ao levar dano;
  munição à esquerda da ponta do celular; avisos com faixa colorida e sino.
- **Loja** (cor e ícone por balcão, saldo no cabeçalho, cartões), **Dev** (roxo, botões com selo) e **barra de armas**
  (número em selo, arma na mão em amarelo) no tema novo.
- Sincronizar com o Studio sem colar código: `python -m http.server 8766 --directory src` e, no `execute_luau` (Edit),
  `HttpService:GetAsync("http://127.0.0.1:8766/<caminho>")` → `.Source` (funciona; conferir o hash depois).

## Armas, mira e tiro (02/12/2026 — sessão "armas"; o Felipe deixou essa área com ela)
- **Rig novo do Roblox**: o boneco R15 agora usa **AnimationConstraint** no lugar de Motor6D (Avatar Joint Upgrade).
  Toda pose por código tem de aceitar os dois (`IsA("AnimationConstraint") or IsA("Motor6D")`; C0/C1/Part0/Part1 são
  só leitura) e escrever `Transform` em **RunService.PreSimulation**. Era por isso que agachar/rolar "não animavam".
- **Pose de duas mãos** (`ReplicatedStorage/PoseArma.lua`, chamada no fim de `Poses.aplicar`): IK de dois ossos; mão
  direita no cabo (`mão = cabo * RightGrip.C1 * C0:Inverse()`), esquerda no Attachment **"Apoio"** do Handle; tronco e
  cabeça inclinam com a mira (atributo `MiraPitch`, remote `Mirar`, 10x/s). `Config.Armas[x].mundo` = cabo em relação ao peito.
- **Visão em 1ª pessoa** (`Cliente/VistaArma.lua`): cópia dos braços (mais finos, `FINO`) + arma presa à câmera; com ela
  ativa (`player:GetAttribute("VistaArma")`) a Camera.lua esconde braços, tronco e arma de verdade. Balanço ao girar,
  bob ao andar, abaixa correndo/recarregando, sobe ao sacar, coice. `vista` = cabo em relação à câmera.
- **Botão direito = mirar** (`Mirando`, `MiraFov`): arma no meio da tela (Attachment "Mira"), zoom por arma, recuo ×0,65,
  andar ×0,6 e não corre. Celular: botão 🎯.
- **Tiro**: espalhamento do quadril (`Config.Mira.bloom`, cruz da mira abre: `Camera.abrirMira`), 1º tiro parado no centro;
  padrão de recuo fixo (`recuo.padrao`); tremida de câmera (`tremor`); correndo não atira (0,2 s); perna ×0,75.
  **Registro de acerto**: o cliente manda `{parte, pos}` por bala e o servidor confere (`conferirAlegado` em Armas.lua:
  ângulo, distância, folga de ping, linha de visão); se falhar usa o próprio raio.
- **Retorno**: clarão + luz, som por arma (`som/volume/tom/somDuracao`), cápsula, marcador de acerto (amarelo cabeça,
  vermelho abate) e número de dano (remote `Acerto` com dano e ponto), som de abate, **lista de abates** (remote `Abate`),
  faísca e marca de bala.
- Nomes para o jogador: `Config.Armas[x].nome` = Glock / Escopeta 12 / Uzi / AK-47 (a chave "Pistola" etc. NÃO muda:
  está nos saves). Dano ~25% menor (pedido do Felipe). Recuo da AK/Uzi = o combinado de antes (o Felipe aprovou).
- Sons do Creator Store conferidos no Play (carregam). Para trocar: `search_asset` tipo Audio e conferir `TimeLength`.
- **Testado no Play em 02/12/2026**: AK em 1ª pessoa (braços finos + arma, tronco escondido), 3ª pessoa com as duas mãos
  (cabo e Apoio medidos no peito; print feito com uma cópia congelada do boneco de frente), rajada com clarão/rastro/marcas,
  boneco de treino levou 14 por tiro, lista de abates "p4st0rzin [AK-47] BonecoTeste", cofre do clube com chave (+$79.632),
  cofre do banco com esmerilhadeira (+$278.567). Sem erros dos scripts na Saída. Ainda falta ver a mão esquerda em 1ª pessoa
  (fica atrás do corpo da AK) e testar com 2 jogadores (MiraPitch, registro de acerto com ping).
- Testar pelo MCP: ProximityPrompt só ativa se estiver NA TELA; vire a câmera (`camera.CFrame = lookAt`) e use
  `prompt:InputHoldBegin()`/`InputHoldEnd()` no Client. Clique sintético no mouse não gira a câmera em 1ª pessoa.
- Sincronizar sem colar código: `python -m http.server` numa pasta temporária + `HttpService:GetAsync("http://127.0.0.1:...")`
  no execute_luau (Edit) e `ScriptEditorService:UpdateSourceAsync`. Em arquivo compartilhado (Config/Main/InventarioUI),
  leve só os seus trechos por cima da versão do Studio.

## Acessórios de arma e arma menor na 1ª pessoa (03/12/2026, testado no Play)
- `Sistemas/Acessorios.lua` + `Config.Acessorios` + itens tipo "acessorio" (loja de armas): Mira holográfica, Luneta 4x
  (só AK), Silenciador, Pente estendido (+50%), Empunhadura (recuo ×0,75). 1 por encaixe (mira/cano/pente/empunhadura).
  Instala/tira no app Mochila (embaixo de cada arma) → remote `Acessorio`. Instalados: atributo JSON
  `AcessoriosInstalados` + `Dados.registrar("Acessorios")` (carregado em Times). Só vale se o item ainda estiver na mochila.
  Na arma: pasta "Acessorios" com peças soldadas no Handle (a VistaArma copia) e atributos Silenciador, Empunhadura,
  MiraTipo, ZoomMira, Pente (`Armas.pente(tool)`); trocar acessório = `Armas.recriarArma` (mantém as balas).
  Luneta: mirando em 1ª pessoa a tela vira a lente (Frame redondo com UIStroke de 3000 px preto) e a arma some.
  Testado: holo com ponto vermelho no centro ao mirar, luneta, silenciador sem clarão, pente 45 na AK, Mochila.
- Pedidos do Felipe: arma da 1ª pessoa **menor** (`Config.Mira.escalaVista = 0.7`, só a cópia da visão) e virada
  para baixo/fora sem mirar (`vistaGiro`) — o centro da tela fica livre (prints das 4 armas conferidos);
  Glock 0,36 s entre tiros; sons ~30% mais baixos; tronco de cima escondido em 1ª pessoa (aparecia o "pescoço").

## 32 armas: brancas, estilingue, sniper (03/12/2026, testado no Play)
- Pedido do Felipe: "umas 30 armas". `Config.Armas` tem **11 de fogo** (Glock, Beretta, Revólver .38, Desert Eagle,
  Escopeta 12, Cano Serrado, Uzi, MP5, AK-47, Sniper .308, Estilingue) e **21 brancas** (`tipo = "branca"`: facas,
  kunai, cano, martelo, chave de roda, pá, pé de cabra, cassetete, machadinhas, taco com pregos, machete, lança, maça,
  machado de bombeiro, marreta, martelo de guerra, machado grande, katana). Todas na loja de armas.
  Munições novas: `Municao45` (revólver/deagle), `Municao762` (sniper), `Pedras` (estilingue).
- Modelos: fogo em ServerStorage > Armas (9 Quaternius; Deagle = Pistol_1 maior, Sniper = AssaultRifle2_1),
  brancas em ServerStorage > ArmasBrancas (montadas com o lado comprido para CIMA da mão, cabo a 18% da ponta;
  `inverter = true` vira 180° se alguma ficar de cabeça para baixo). Estilingue montado por código (`montarEstilingue`).
- **Arma branca**: atributo `Branca` na Tool; clique (segurar repete) → `Socos.golpear(info)` (energia, tempo) →
  remote `Socar`; o servidor (`socar` em Armas.lua) usa dano/alcance/cadência da arma, manda `Acerto` e entra na lista
  de abates. Sem cópia na câmera (VistaArma ignora): aparece o braço de verdade segurando.
- **Sniper**: `acessoriosFixos = { mira = "Luneta" }` + `zoomLuneta = 12` (Acessorios.enfeitar junta os fixos).
- **Barra de armas**: no máximo 9 espaços (teclas 1–9); a arma da mão sempre aparece (no 9º se for de fora).
  As outras se pegam no app Mochila (botão **Pegar**). Nomes em maiúsculas com acento (`maiusculas` em BarraArmas/HUD).
- Testado: as 32 aparecem; Katana tirou 38 do boneco, Desert Eagle 42; sniper com luneta zoom 12; machado com a lâmina
  para cima; nenhum erro na Saída. Não testado: cada arma branca uma a uma (orientação), Cano Serrado e MP5 atirando.

## Movimento estilo PvP (04/12/2026, `Cliente/Movimento.lua` + `Config.Movimento`)
- Pedido do Felipe: "corrida e movimentação mais no estilo PVP (realista)". Tudo no cliente (WalkSpeed do Humanoid).
- **Aceleração**: o boneco arranca com `velocidadeInicio` (45%) da velocidade e sobe `aceleracao` studs/s².
  De lado anda `fatorLado` (90%), para trás `fatorTras` (72%); **só corre para a FRENTE** (Shift andando de lado/para trás não corre).
- **Pulo**: gasta `puloCusto` de energia e tem `puloEspera` (sem pula-pula, liga/desliga o estado Jumping).
  Cair de mais de 0,25 s no ar: anda a `aterrissagem.lenta` por `aterrissagem.tempo` e a câmera afunda (`balanco.queda`).
- **Deslizar**: correndo + C = desliza agachado (LinearVelocity de `deslizar.velocidade` freando até `final` em
  `duracao` s, custa `custo` de energia, espera `espera`). Atributo `Deslizando` no jogador.
- **Balanço da câmera** (só 1ª pessoa, RenderStep "BalancoCorpo" em Camera+2, antes da VistaArma): sobe e desce no
  ritmo dos passos (`balanco.andar`/`correr`), vai de um lado para outro (`lado`), inclina andando de lado
  (`inclinacao` graus); mirando fica em `balanco.mirando` (20%) para não atrapalhar a pontaria.

## Carros realistas e neon (04/12/2026, testado no Play)
- Pedido do Felipe: "carros mais estilo vida real, bem fodas, alguns mais simples, bicicleta, moto, com aquelas luz
  embaixo". SUBSTITUI os modelos da seção "Veículos" (física, cadeado e Garagem continuam iguais).
- 14 modelos grátis da Creator Store em **ServerStorage > VeiculosCompraveis** com nome `Real_*` (IDs em CREDITOS.md);
  os 18 antigos foram para `ServerStorage > VeiculosAntigos`. `Config.Veiculos[id].modelo` = nome do molde.
  Preços de $800 (bicicleta) a $1,6 milhão (Hipercarro X), economia lenta. Nomes sem marca (Sedã Esportivo RS etc.).
- Moldes limpos por `ferramentas/studio/normalizar_veiculos.lua` (rodar no execute_luau, Edição, com os modelos em
  `ServerStorage.ImportCarros`): apaga scripts/sons/juntas/efeitos/peças invisíveis, bancos visíveis viram Part, as
  peças de cada roda (perto das peças FL/FR/RL/RR do chassi A-Chassis ou `Suspension??.Wheel`) viram um Model
  `wheel_XX` e gira a FRENTE para −Z pelas rodas. Sem rodas nomeadas (motos, bikes, sedã velho, Audi) a frente foi
  acertada à mão por foto. Nome com "wheel" fora dos grupos é trocado ("Rod"), senão o Veiculos.lua se confunde.
- `Veiculos.lua`: roda do modelo = peça OU grupo com "wheel" no nome (o grupo inteiro gira na roda física); sem
  exatamente 4, as rodas são calculadas (as do modelo ficam paradas). `lixoDoModelo` limpa de novo ao clonar.
- **Neon embaixo** (`info.neon`, `Config.Neon`): faixa Neon + SurfaceLight para baixo + 2 PointLights, cor por jogador
  (atributo `CorNeon`, salvo em `Dados "Veiculos"` = `{lista, neon}`; o formato antigo, só a lista, ainda carrega).
  Tecla **N** (VeiculosCliente) ou botão Trocar no app Garagem → `Veiculo("neon")`; a última opção desliga.
- Testado: os 14 chamados um a um (todos em pé, sem cair), Hipercarro andou 129 studs em 3,5 s, N trocou roxo → azul,
  L destrancou. NÃO testado: comprar na concessionária com dinheiro (a lógica da Loja não mudou) e a vitrine.

## Combate: tela de morte, seta de dano, Em Combate, contorno (04/12/2026, testado no Play)
- `Cliente/Combate.lua` + `Config.Combate`. Servidor em `Armas.aplicarDano`: atributo `EmCombateAte` (quem bate e quem
  apanha, 15 s), remote `Dano` (posição de quem atirou → faixa vermelha na borda de um círculo no meio da tela) e
  remote `Morte` (nome, foto, arma, vida que sobrou no matador, distância em m) → tela "VOCÊ FOI ABATIDO" com
  contagem de `Config.TempoRespawn`. Morte sem matador = "VOCÊ MORREU".
- Proteção de quem nasce: ForceField invisível + Highlight azul "ContornoProtecao" (todo mundo vê). Em 1ª pessoa e
  morto o contorno some só para o próprio jogador (cobria os braços).

## Punhos (04/12/2026, testado no Play)
- Pedido do Felipe: "libera para ter como bater com as mãos". Barra de armas: **1º espaço = PUNHOS (tecla 1)**, as
  armas foram para 2–9 (máximo 8). Tecla 1 guarda a arma e levanta a guarda; de novo abaixa. Socar também levanta.
  Sentar (carro/cadeira) ou pegar arma abaixa. Atributo `Guarda` no personagem (remote `Guarda`, o servidor repete).
- **Soco de verdade e punho cerrado** (pedido do Felipe: "punho muito feio, mais energia, punho cerrado"):
  - `Poses.lua` + `Config.Soco` (`guarda`, `guarda1p`, `golpe`): cada pose = `ombro {x,y,z}`, `cotovelo`, `pulso`
    (giro no antebraço), `tronco`, `inclinar` em graus (braço direito; o esquerdo é o espelho: y, z, pulso e tronco
    trocam de sinal). Entre poses o braço gira direto com `CFrame:Lerp` (ângulos de Euler davam voltas estranhas).
    Soco = preparo (recua, tronco −12°) → estalo (sai rápido, braço esticado, tronco +25°, punho vira palma para
    baixo) → segura → volta para a guarda; `duracaoAnimacao = 0.4`. O outro braço fecha a guarda.
  - **Palma para baixo** (07/12/2026, "punhos ao contrário"): o `pulso` antigo (−95 guarda, −165 soco) deixava a
    palma para fora/para cima. Agora guarda 85, guarda1p 90, preparo 85, estendido 15 (= +180°): no soco esticado
    nós para a frente, palma para baixo e polegar para dentro, nas duas mãos (medido pelas juntas e visto em print).
    Na mão, −Y = nós dos dedos, −Z = polegar, palma = −X na direita e +X na esquerda.
  - Os números foram ACHADOS POR BUSCA no boneco (cadeia LowerTorso → Waist → Shoulder → Elbow → Wrist com os
    C0/C1 das juntas): guarda = punhos na frente do queixo (~0,4 do centro, 1,3 à frente). A antiga
    (ombro 45, fechar −28, cotovelo 115) deixava as mãos AO LADO da cabeça ("mãos para cima"). Para mexer, refaça a busca.
  - CUIDADO ao testar Transform pelo execute_luau: os handlers de PreSimulation não rodam na ordem em que foram
    ligados; com a guarda ligada o Poses sobrescreve o seu teste.
  - `Sistemas/Punhos.lua` (iniciado no `Armas.iniciar`): de mãos vazias a mão fica invisível e um MeshPart
    "PunhoCerrado" vai soldado nela (cor da pele, segue a troca de visual). Com Tool volta a mão normal. Moldes em
    **ServerStorage > Punhos** (`PunhoDireito`/`PunhoEsquerdo`, malha "Clenched Fist" de mboy789, 2686025446/2686025370).
    A malha direita tem os nós para −Z; a ESQUERDA vem virada ao contrário (nós para +Z) — por isso o giro a mais
    de 180° (sem ele o esquerdo ficava "torto").
  - Sons (`somVento` em todos os socos de mão vazia, tocado pelo cliente quando o `SocoEm` muda; `somPancada` no
    servidor quando acerta) e tranco da câmera (`tranco`, mais forte no acerto). O cliente manda a mão do soco
    (`Socar:FireServer(mao)`) para a animação não trocar de mão no meio.

## Caixas, baús e cofres (02/12/2026, `Sistemas/Saque.lua` + `Config.Caixas`)
- Revirada, a caixa some e volta em outro canto depois de `Config.Caixas.caixa.reposicao` = 10 min (baú 15 min; pedido do Felipe 04/12).
- Caixas/baús montados por código no chão de cada lugar (`Config.Caixas.lugares`): dão itens roubados novos (Fone,
  Perfume, Celular, Tênis, Notebook, Bolsa de grife, Barra de ouro → receptador), **Chave 1%** e **Esmerilhadeira 0,1%**
  (tipo "ferramenta", seção nova na Mochila). Somem e voltam em outro canto.
- Cofres na boate, restaurante e posto: gastam 1 chave, $50–100 mil SUJO direto na bolsa (passa do limite), alarme.
- Cofre do **banco** (Assalto.lua) agora precisa de esmerilhadeira (gasta), 12 s cortando, paga 2–3× um cofre. A missão
  "O grande golpe" (tirar $500 do banco) ficou muito difícil por isso — decidir com o Felipe.
- O chão de verdade é achado por raycast (o prédio novo fica em `<Lugar>.Visual` e pode estar acima do `Piso` invisível).
- Economia: o Felipe decidiu manter os preços de hoje e só o que é novo fica caro (meta: mansão de $5 milhões no futuro).
- **Não confundir**: `Config.Saque` é o tempo da mochila caída ao morrer (Itens.lua).

## Prédios de verdade, pesqueiro, zonas seguras, portas e GPS com trajeto (02/12/2026, testado no Play)
- **Prédios dos lugares** = modelos grátis da Creator Store em `Workspace.<Lugar>.Visual` (LojaDeArmas, Joalheria,
  Restaurante (Cafe Czech), Banco, Delegacia, Prisao, Posto, Clube (Wave Nightclub), Lavanderia, LavaJato) +
  `Workspace.ReceptadorGalpao`. A casca antiga (Piso, Teto, Parede*, Fachada) ficou INVISÍVEL e sem colisão, mas
  continua lá (Saque.lua e NPCs.lua usam Piso/ParedeFundo/Fachada). Placas antigas viraram `PlacaAntiga_*`.
  As peças do jogo (balcões, vitrines, cofre, fogão, mesas, bombas, carros do posto, spawns) continuam no lugar
  (algumas invisíveis, com o "E"). Moldes em `ServerStorage.PrediosNovos`.
  **Todos os scripts, sons e humanoides dos modelos grátis foram APAGADOS** (vários tinham scripts "Runtime /
  ScreenBuilder" escondidos, padrão de backdoor). Ao inserir modelo novo: sempre limpar antes de usar.
  A **concessionária** é montada por código (Veiculos.lua): usa `PrediosNovos.Predio_Concessionaria` como casca
  (`Config.Concessionaria.modeloGiro/modeloTamanho`); a fachada de vidro ficou virada para a rua z = 120.
  Lava-jato ainda sem modelo bom (os grátis são enormes ou cheios de scripts).
  Limite de dinheiro sujo: `Config.Assalto.maxBolsa = 10000` (0 = sem limite).
- **Pesqueiro** = LAGO desde 03/12/2026 (ver "Lago, vara de pescar, portas de empurrar" abaixo).
- **Zonas seguras** (`Sistemas/ZonasSeguras.lua`, `Config.ZonasSeguras`): loja de armas, delegacia, prisão,
  concessionária e pesqueiro — `Armas.aplicarDano` não dá dano se atacante ou vítima estiver dentro; aviso verde no
  topo ("ZONA SEGURA"). Atributo do jogador "ZonaSegura".
- **Portas** = de empurrar desde 03/12/2026 (ver "Lago, vara de pescar, portas de empurrar" abaixo).
- **Botões E/F** (`Cliente/Prompts.lua`): todos os ProximityPrompt viram Style Custom com cartão do tema (tecla,
  ação, cor pela ação, barra de segurar, toque no celular). Atributo "Cor" no prompt força a cor.
- **GPS**: o botão GPS do app Mapa não redesenha mais a lista a cada 2 s (o clique se perdia). Trajeto pelas ruas
  (Dijkstra nos cruzamentos de `MapaCidade`): linha vermelha no minimapa/mapa e faixa neon no chão; distância "pelas ruas".
- **Raridade na joalheria** (`Config.Joalheria.premios` por raridade + `Config.Raridades`); itens novos no Config.Itens.
- **Ícones flutuantes acima dos lugares** (`Cliente/Marcadores.lua`, `Config.Marcadores`): folha
  `entregas/IconesLugares.png` (game-icons.net, CC BY — crédito em CREDITOS.md) = rbxassetid://83376847252141 (desde 04/12, com a tesoura);
  círculo na cor do lugar, meio transparente, balança devagar, some a 30 studs. Pedido do Felipe (03/12): mais alto
  (24 studs acima do telhado), todos do MESMO tamanho (46 px fixos) e só os lugares a até 260 studs aparecem (a cidade
  toda poluía a tela); o lugar marcado no GPS aparece sempre. O **nome do lugar** fica escrito ao lado direito
  do ícone (pílula escura, `tamanhoNome`/`larguraNome` no Config). Delegacia e Prisão entraram em `Config.Mapa.lugares`.
- Sincronizar `src/` → Studio em lote: `python -I -m http.server 8791 --bind 127.0.0.1 --directory src` e, no
  execute_luau (Edit), `HttpService:GetAsync("http://127.0.0.1:8791/<caminho>")` → `.Source` (normalizar \r\n).
  (A porta 8766 pode estar ocupada por outro processo.)

## Lugares maiores, parque, bairros de casas (03/12/2026, testado no Play)
- Pedido do Felipe: lugares onde mal passava 1 pessoa na porta. Os 10 prédios do jogo foram ESCALADOS no Studio
  (Visual com ScaleTo; casca invisível e peças do jogo reposicionadas): Posto ×1,5, LavaJato ×1,5, Lavanderia ×1,45,
  Receptador ×1,4, Restaurante ×1,35, Banco ×1,3, Clube/Joalheria ×1,25, Loja de armas/Delegacia ×1,2. As reservas no
  topo do `gerar_cidade.py` e `Config.Mapa.lugares` têm as caixas novas. Bonecos de treino em x 145–165, z −70 (desde o 2º aumento).
- Interiores (03/12): Lavanderia só com as máquinas das paredes (12 de 24) e 2 bancos; Restaurante com 7 das 13 mesas;
  loja do posto sem as caixas de papelão do corredor (apagados no Studio, dentro de `<Lugar>.Visual`).
- **Parque da cidade** (`ServerStorage/Parque.lua`, tabela PARQUE gerada): quarteirão x 36..186, z −296..−134 com
  gramado, cerca viva com 4 entradas, caminhos em cruz, praça com chafariz (água do TERRENO numa bacia oca, com
  ParticleEmitter), bancos (Seat), postes, canteiros de flores, lixeiras, quadra de basquete e portais "PARQUE DA CIDADE".
  Aparece verde no mapa do celular (`MapaCidade.parques`).
- **Bairros de casas**: `BAIRROS` no gerador = quarteirões sem prédio colado; as casas da CasasCidade ficam de frente
  para as ruas em volta.
- **Árvores realistas** (`ServerStorage/Arvores.lua` + moldes em `ServerStorage > ArvoresReais`): 11 modelos grátis da
  Creator Store (PBR Tree Pack 123392790826318: bétulas, pinheiros, palmeiras; Realistic Oak Tree 128707014921507;
  Foliage Pack 7990107300: salgueiro e arbusto), limpos, pivô na base, folhas sem colisão e um "Tronco" invisível com
  colisão. Atributo "Uso": rua / parque / praia / arbusto. O MontarCidade troca toda árvore da Kenney ("tree-small" →
  rua, "tree-large" → parque). CUIDADO: os moldes já estão escalados; para variar use `ScaleTo(GetScale() * x)`.

## Ruas de 4 faixas (03/12/2026, testado no Play)
- Pedido do Felipe: "ruas mais espaçadas, rua quádrupla, precisa passar 2 carros ida e volta" (os tiroteios são na rua).
- `gerar_cidade.py`: as ruas simples viraram **LARGAS** (`LARGAS`, `PISTA_LARGA = 10`): duas pistas Kenney coladas em
  c ± 10 (40 studs de asfalto, meia faixa 22). As avenidas duplas x = 0 e z = 0 continuam iguais.
  Para os quarteirões não encolherem a grade abriu 20 studs para fora: ruas em **x = -170/0/210, z = -130/0/130**, `LIM = 320`.
- **Regra do deslocamento** (pela posição ANTIGA): x < -160 → x − 20; x > 200 → x + 20; z < -120 → z − 20; z > 120 → z + 20
  (`desloca_x/desloca_z` no gerador). Aplicada às reservas, aos enfeites, ao Config (Pesqueiro, Concessionária,
  `Config.Mapa.lugares`) e aos modelos do Workspace no Studio (Delegacia, Prisão, Lavanderia, Joalheria, Clube,
  LavaJato, Esconderijo, SpawnLadroes, Receptador + placa + galpão, Predio antigos). Mexeu em coordenada antiga? Use a regra.
- O meio das duas pistas mostrava as calçadas (faixa clara): `MEIO_RUAS` (gerado) põe uma tira de asfalto por cima e
  a **faixa dupla amarela** fora dos cruzamentos (pasta `CidadeGerada.MeioDasRuas`, só visual, sem colisão).
- Corrigido junto: os ícones de Restaurante e Delegacia apareciam no lugar errado (o `WorldPivot` dos modelos ficou no
  quarteirão antigo; `Mapa.posicaoLugar` usa `GetPivot`). Pivôs acertados no Studio para o centro dos prédios.

## Avenidas de 84 studs em todas as ruas grandes (04/12/2026, testado no Play)
- Pedido do Felipe: "ruas mais espaçosas no estilo avenidas, ainda estão bem pequenas" (referência: jogo de cidade
  aberto no Roblox dele — avenidas enormes de 3 faixas por sentido, canteiro de concreto, linhas brancas, semáforo
  em braço por cima da rua, lojas baixas com estacionamento, palmeiras; rua de bairro com faixa amarela e esquina
  arredondada). SUBSTITUI "Ruas de 4 faixas".
- `gerar_cidade.py`: ruas em **x = -200/0/240, z = -160/0/160**, `MEIA_AV = 42` (canteiro 4 + 3 faixas de ~10,3 +
  calçada 7), `LIM = 372`, anel em `ANEL = 390`, lotes até ±450, chão ±452 (`workspace.Chao` 904 × 904).
  As peças `road-*` da Kenney não são mais colocadas. Canteiro sem árvore, com poste duplo a cada 60.
- **Regra do deslocamento 2** (pela posição de ANTES, ruas -170/0/210 e -130/0/130): entre a avenida do meio e a rua de
  fora anda 10; depois da rua de fora anda 52 (`desloca2_x/z`). Aplicada às reservas (por cima da regra 1), parque,
  lago, ruazinhas, enfeites, Config (Mapa.lugares, Concessionária, Barbearia, Pesqueiro), Bonecos e aos prédios do
  Studio (Banco, LojaDeArmas, Delegacia, Esconderijo, SpawnLadroes, Prisao, Posto, ReceptadorGalpao, Joalheria,
  LavaJato, Lavanderia, Clube, Receptador, Placa_RECEPTADOR, Restaurante).
- `RuasReais`: canteiro de concreto com guia (`Config.Ruas.meioCanteiro`), `faixasPorSentido` linhas brancas
  tracejadas (`tracejado`), linha amarela junto do canteiro, branca junto da calçada, linha de parada antes da faixa
  de pedestre (mão direita). `larguraCalcada = 7`. MapaCidade: todas as ruas em `canteirosH/V`, `limite = 452`.
- Resultado: 103 casas, 9 lojas, 198 postes curvos. LavaJato e Barbearia encostam ~3 studs na calçada (não no asfalto).

## Bairros americanos: casas em vez de prédios (03/12/2026, testado no Play)
- Pedido do Felipe: "muitos prédios, prefiro casas também e menos prédios, que pareça uma cidade dos EUA".
  SUBSTITUI a "cidade toda urbana" (fileiras de prédio em todas as ruas) da seção "Cara de cidade".
- **Lojas** (Fachadas) só nas duas avenidas: no centro ("downtown", entre as ruas de fora) com 2–4 andares; fora
  dele só perto das esquinas (`ESQUINA_LOJAS = 70`) e baixas, de 1–2 andares (Fachadas aceita `andares = 1`).
  Resultado: 16 lojas (eram 151 prédios).
- **Casas** (`ServerStorage/CasasEUA.lua`, tabela `CASAS_EUA` gerada): em todas as outras frentes de rua. Casa
  montada por código (~45 peças): fundação, corpo de "siding" colorido ou tijolo (8 estilos), telhado de duas águas
  (WedgePart: a rampa sobe do −Z para o +Z), garagem de 1 andar com portão, porta com moldura, varanda (às vezes
  coberta), janelas com persianas, cerca-viva e às vezes chaminé. 1 ou 2 andares, largura 30–36. A frente é o −Z
  local e aponta para a rua. Sólidas (não dá para entrar).
- **Bairro** (`EXTRAS_BAIRRO`): calçada de concreto na beira da rua (`CAL_RES = 4,5`), gramado na frente
  (`RECUO = 15`), entrada de carro até a garagem, caminho até a porta, caixa de correio e árvore no gramado.
  12% dos lotes tentam uma casa grande da CasasCidade (canada/palm).
- **Ruas de bairro** (`RUAS_BAIRRO`, 16 de asfalto, faixa amarela tracejada): z = −236 e z = 236, de x = −148 a −32,
  cortando os quarteirões grandes. São Parts (tipo 5) com remendo de asfalto por cima da guia na junção (tipo 6).
  Reservadas ANTES das fileiras de lojas. Aparecem no mapa do celular (`MapaCidade.ruasBairro`); o GPS não usa.
- **Anel de bairro** (pedido "mais casas", 03/12/2026): ruazinha em volta da cidade com centro em ±338 (`ANEL`,
  asfalto de ±330 a ±346) nos 4 lados; o sul e o oeste param no lago. As ruas grandes agora terminam RETAS em ±330
  (sem `road-end`) e encostam no anel; as reservas das ruas vão só até ±330. Lotes podem ir até ±398 (`LIM_LOTE`):
  casas dos dois lados do anel, com os fundos na beira do chão. Postes `light-square` a cada 48 studs nas ruazinhas.
  Resultado: **102 casas** (781 peças da Kenney, 16 lojas).
- Mapa do celular: `MapaCidade.limite = 400` (mostra o chão inteiro) e `fimRuas = 330` (até onde vão as ruas grandes
  e o GPS); `Mapa.lua` desenha as ruas grandes até `R = fimRuas` e o anel/ruazinhas por `ruasBairro`.

## Lago, vara de pescar, portas de empurrar (03/12/2026, testado no Play)
- **Lago** (`Sistemas/Pesqueiro.lua`, `Config.Pesqueiro`): canto sudoeste, passa da última rua até a beira do chão
  (área −380..−176 × 212..396, reservada no gerador). Abre um BURACO no `workspace.Chao` (troca a peça por 4 pedaços;
  o maior continua "Chao") e faz o lago com o Terreno: grama, areia na beira, lama no fundo, água em degraus de 4 até
  y = 0. ATENÇÃO Terreno: tudo em múltiplos de 4; **água não substitui terra** — cave com Air antes de pôr Water.
  Forma = soma de círculos (`Config.Pesqueiro.circulos`). Cor/onda da água em `Config.Pesqueiro.agua`.
  3 píeres, 16 cadeiras de praia (Seat) com guarda-sol, palmeiras, postes, peixaria maior (Seu Bené) com o
  **ExpositorVaras**. A peça invisível "Area" cobre tudo: a área inteira é ZONA SEGURA.
- **Vara de pescar** (`Sistemas/Pesca.lua`): item `VaraDePesca` (tipo ferramenta, $250 = `Config.Pesqueiro.precoVara`,
  comprada no expositor). Quem tem o item ganha a Tool "Vara de pescar" (um laço de 3 s sincroniza item ↔ Tool).
  Clique olhando para a água (raio de cima acha Terreno Water entre `alcance` 6–16 studs) → boia + linha (Beam) →
  espera 4–9 s → a boia afunda e o jogador tem `mordida` = 1,6 s para clicar de novo; senão o peixe escapa.
  Os PontoPesca/E antigos saíram. Grip da vara = Angles(−40°) (conferido: sobe ~38°). Testado: pescou um dourado.
- **Portas de empurrar** (`Sistemas/Portas.lua`, `Config.Portas`): sem E. Tag "Porta" → porta de vai e vem, sólida e
  ancorada; a cada Heartbeat, para cada boneco perto, calcula o menor giro que tira a folha de um círculo de
  `raio` = 2,3 em volta dele; volta a fechar a 70°/s. Porta dupla (2 folhas marcadas no mesmo modelo) põe a dobradiça
  na ponta de fora. Marcadas: lavanderia (2), posto (2), loja de armas, joalheria (a folha era sem colisão = fantasma).
  Testado: andando para dentro da joalheria a porta abriu até ~76° e fechou sozinha.
- `require` no execute_luau gera cópia dos módulos: para mexer no estado do jogo rodando (dar item etc.) use um
  `Script` temporário em ServerScriptService.

## Prédios flutuando, peças enterradas e lugares apertados (03/12/2026, testado no Play)
- Pedido do Felipe: "o posto e o restaurante estão flutuando e você não melhorou os ambientes apertados".
  Tudo feito direto no Studio (o lugar é salvo no .rbxlx; nada disso está em `src/`).
- **Flutuando**: a loja do posto (`Posto.Visual."Store Small"`) estava 4,3 studs acima do chão (piso interno em 4,4)
  → desceu 4,3; o `BalcaoConveniencia` foi apoiado no piso. Restaurante: prédio desceu 0,68 e fogão/balcão/mesas
  (flutuavam 2,5–3,8 acima do piso) foram apoiados nele. As Mesas 1 e 2 ficam do lado de FORA, na calçada da frente.
- **Enterrados**: `CofreBanco`/`PortaCofre` estavam 3–4 studs dentro do pódio do banco (piso em 4,6) → subiram e
  recuaram 2,9 (frente do cofre com 5,3 studs livres; antes 2,4). `BalcaoBanco` continua enterrado de propósito (só
  posição do NPC). Balcões `Lavagem_*` (lavanderia, boate, lava-jato) e `CarroLavando` apoiados no piso.
- **Entradas que não deixavam entrar** (teste com PathfindingService, boneco de 3–4 studs de largura):
  - Restaurante NÃO tinha porta (a "porta" era uma vitrine de vidro inteiriça, em cima de mureta): abertura de 6
    studs na ponta da vitrine diagonal mais perto da rua (8 peças encurtadas).
  - Banco: 1º degrau da escada com 2 studs → rampa invisível (`Banco.Visual.RampaEscada` + `RampaPatamar`) por cima
    da escada inteira. Balcão de atendimento + vidro encurtados 6 studs na ponta leste = passagem para o cofre.
  - Lavanderia: piso 1,55 acima da calçada e soleira sólida de 1,3 nas 2 portas → soleiras sem colisão + rampas
    invisíveis (`RampaPortaFrente`/`RampaPortaFundos`).
  - Loja do posto: corredores de 2 studs → tirada a fileira do meio de prateleiras (e os produtos em cima): 45% de
    piso livre (era 32%), corredor central de 12 studs.
- Testado no Play andando com `Humanoid:MoveTo` + PathfindingService (portas de empurrar abrem sozinhas): chega no
  balcão do posto, do restaurante, da lavanderia e na frente do cofre do banco. Edit: todos os 9 pontos de interação
  alcançáveis da rua com boneco de 4 studs. Para repetir o teste: deixe as peças com a tag "Porta" sem colisão só
  durante o `ComputeAsync` (o cálculo de caminho acha que porta de empurrar é parede).
- Há um poste (`light-square`) bem no meio da frente do banco; dá para passar dos lados.

## Estudo do visual do jogo de referência (03/12/2026, jogado pelo Claude no Roblox Player com a conta do Felipe)
- Não citar o nome do jogo no projeto. O que faz ele "parecer cidade" e o nosso não:
  1. **Mapa pequeno e DENSO** (poucos quarteirões, detalhe em todo canto); a névoa esconde a borda do mapa.
  2. **Texturas realistas** (asfalto rachado com remendos e sem faixa pintada, concreto, tijolo com relevo, grama alta)
     × o nosso visual low-poly de cores chapadas (Kenney).
  3. **Postes de madeira com fios em todo lugar**, postes de rua curvos ("cobra"), lixeiras pretas em fila, grade de ferro,
     alambrado, cerca de madeira, guard-rail, mato e papel/lixo no chão, caminhão baú parado, carros realistas.
  4. **Prédios de tijolo de 2–3 andares colados na calçada**, lojas no térreo com cartazes na vitrine e portas de aço;
     casas térreas de madeira branca; **becos atrás das casas com fileira de garagens**; terrenos baldios; estacionamentos
     com faixa amarela e canteiro.
  5. **Muitas árvores grandes e realistas** (copas por cima da rua).
  6. Luz: nublado, cores dessaturadas, **névoa forte** (perto nítido, ~100–150 studs some), **ciclo dia/noite** rápido com
     entardecer laranja e luz de poste amarela (sódio).
  7. HUD mostra o **endereço da rua** onde você está (ex.: "7916 S Maryland Ave").
- Feito: névoa (ver abaixo) e "Texturas e postes" (escolha do Felipe, ver abaixo). O resto é proposta.

## Névoa clássica, ruas de verdade e postes (03/12/2026, testado no Play)
- **Névoa**: a Atmosphere (mesmo densidade 0,95) não deixava a névoa visível ("Aqui não vi nada de névoa"). Agora é a
  névoa clássica do Lighting: `Config.Ambiente.nevoa = { inicio = 30, fim = 420, cor }`. O Roblox IGNORA Fog* quando
  existe uma Atmosphere no Lighting: Ambiente.lua apaga as Atmosphere. Apagar `nevoa` do Config volta à Atmosphere.
  Menos densa = `fim` maior.
- **`ServerStorage/RuasReais.lua`** (chamado no Main logo depois do MontarCidade, dentro de pcall; números em
  `Config.Ruas`). Lê as ruas do `MapaCidade` (ruasH/ruasV, meiaRua, canteiros, ruasBairro, fimRuas) e:
  - põe asfalto (material Asphalt) de `c − asf` a `c + asf` (asf = meiaRua − 4) e calçada de concreto com guia de
    asf até meiaRua (0,2 acima do asfalto). Rua H inteira; rua V só entre as H (não sobrepõe). Canteiro de grama nas
    avenidas duplas, parando antes da faixa de pedestre. Onde uma ruazinha de bairro encosta, a calçada abre e vira asfalto;
  - **APAGA as 360 peças `road-*` da Kenney** e a pasta `MeioDasRuas` (sem faixa pintada no meio, como na referência);
  - remendos de asfalto, bueiros (DiamondPlate) e faixas de pedestre gastas logo depois de cada cruzamento;
  - troca os 159 `light-square`/`light-square-double` por **postes curvos** (pescoço de cobra) com SpotLight amarela
    de sódio que só liga de noite (`luzLigaAntes/luzLigaDepois`, segue o `ClockTime`); os que caíam na boca de uma
    ruazinha somem;
  - **postes de madeira** (68) num lado de cada rua (sul nas H, oeste nas V), a cada `distPostes`, com cruzeta,
    isoladores, transformador (1 a cada 3) e **fios = Beam** entre postes vizinhos (Attachment com eixo X para baixo,
    CurveSize0 = +flecha, CurveSize1 = −flecha). Desviam (GetPartBoundsInBox) de árvore, placa, poste e prédio.
- CasasEUA: parede de "siding" agora WoodPlanks (as de tijolo continuam Brick); ruazinhas de bairro com material
  Asphalt e sem tracejado amarelo.
- O mapa/GPS não mudou (continuam usando o MapaCidade). Mexeu no layout das ruas no gerador? O RuasReais acompanha sozinho.
- Ainda não feito da lista da referência: lixeiras/grades/mato/lixo, prédios de tijolo colados, becos com garagens,
  endereço da rua no HUD.
- Cada cruzamento ganhou 2 postes curvos (cantos {1,−1} e {−1,1}: os semáforos da Kenney ocupam os outros dois);
  sem eles o cruzamento ficava escuro de noite. SpotLight: `Config.Ruas.brilhoLuz = 7`, `alcanceLuz = 56` (2,4 não aparecia).

## Ciclo dia/noite (03/12/2026, testado no Play)
- Pedido do Felipe: "uns 15 min de noite, 45 min de dia". `Config.Ambiente.ciclo` + `Ambiente.iniciarCiclo` (servidor,
  o Lighting replica): 1 hora real = 1 dia. Entre `amanhecer` (5,8) e `anoitecer` (18,6) o relógio anda na velocidade
  do dia (45 min); o resto na da noite (15 min). Começa em `Config.Ambiente.hora` (14,5). Conferido: +0,047 h a cada 10 s.
- Cores: os números de cima do `Config.Ambiente` são os do DIA; `ciclo.noite` (brilho, exposição, ambiente, névoa,
  tom do ColorCorrection) são os do meio da noite; `Ambiente.luzDoDia(h)` mistura entre `nascer`/`por`
  e a névoa puxa para `corCrepusculo` (laranja) no nascer/pôr do sol. Noite azulada mas dá para ver.
- Postes de luz acendem com `Config.Ruas.luzLigaAntes/luzLigaDepois` (6,4 / 17,9): ~20 min acesos por hora.
- `Ambiente.definirHora(h)` pula o relógio (testes; dá para pôr num botão do menu de dev). Para testar pelo MCP:
  `Script` temporário no ServerScriptService fazendo `require(Sistemas.Ambiente).definirHora(23)` (o require do
  execute_luau é outra cópia do módulo e não mexe no relógio de verdade).
- CUIDADO ao conferir por print do Studio: com a janela em segundo plano, as luzes às vezes não aparecem até algo
  mudar na cena (criar uma luz qualquer faz redesenhar). No jogo de verdade elas aparecem.

## Cidade maior, Avenida Principal, grama e cadeiras (04/12/2026, testado no Play)
- Pedidos do Felipe: "essa cidade tá meio pequena, aumenta ela", "precisa ter uma avenida principal maior que todas e com
  conexão com a maioria dos bairros e ruas", "posto de gasolina está flutuando ainda", "melhora visual da grama" e "as
  cadeiras ficam sentando quando passa perto... deixa sentar só nas casas". SUBSTITUI as coordenadas de "Avenidas de 84 studs".
- `gerar_cidade.py`: chão **±700** (`workspace.Chao` 1400 × 1400, `LIM = 622`, `LIM_LOTE = 698`), ruas em
  **x = -480/-200/0/240/520** e **z = -500/-180/0/180/500**. As de fora (`RUAS_EXTERNAS_H/V`) têm 52 de largura
  (`MEIA_EXTERNA = 26`, 2 faixas por sentido, sem canteiro); as do meio continuam com 84. **Avenida Principal = z = 0**:
  124 studs (`MEIA_PRINCIPAL = 62`, canteiro de 20, 4 faixas por sentido), cruza todas as ruas norte-sul, termina no anel
  leste e continua como Alameda dos Reis até o Bairro Nobre. Anel de bairro em **±640** (inteiro nos 4 lados), 2 ruas de
  bairro em z = ∓308 entre x = -200 e 0. Resultado: 43 lojas, 332 casas americanas + 12 grandes, 1029 peças.
- `MapaCidade` ganhou `meiaRuaH/meiaRuaV`, `faixasH/V`, `canteiroH` e `principal`; `meiaRua` ficou só para código antigo
  (o maior dos dois eixos). RuasReais, Mapa.lua e Outdoors leem a largura por eixo. `limite = 836`, `centroX = 135`.
- **Regra do deslocamento 3** (pela posição de antes): z > 0 → +20, z < 0 → −20 (a avenida do meio ficou 20 mais larga
  de cada lado). Aplicada ao Config (Receptadores, Barbearia, Pesqueiro, Concessionária, Mapa.lugares), ao parque/lago/
  enfeites do gerador e aos 13 lugares do Workspace no Studio. Territórios: caixas internas em x -200/240, z -180/180 e as
  de fora até ±700. Bonecos de treino em z = -100.
- **Bairro Nobre** foi 250 para o leste: `BairroNobre.area = { 700, 970, -320, 320 }`, Rua das Palmeiras x = 836
  (Imoveis.lua agora usa `B.ruas` em vez de números fixos). `LimitesMapa` com `MEIO_CIDADE = 700`.
- **Montanhas** refeitas com `montanhas.lua` (AREAS = cidade ±700 + bairro 700..970); antes o Terreno de dentro foi
  limpo (as montanhas velhas ficavam onde agora é cidade). `Terrain.Decoration = true` (grama 3D que balança nos morros).
- **Grama** (`ServerStorage/Gramado.lua` + `Config.Gramado`, no Main depois dos Outdoors): cor do chão e do Terreno
  (92, 128, 60) e ~870 manchas finas (grama escura/clara, grama alta, um pouco de terra) seguindo um ruído. O chão tem o
  topo em y = 0 e tudo que é construído fica a 0,2 ou mais: as manchas (topo até ~0,13) ficam escondidas debaixo de
  calçada/casa, então só precisam ter chão embaixo (não cai no buraco do lago).
- **Posto**: o que flutuava era a cobertura das bombas (`Posto.Visual.CoberturaBombas`, 2,4 acima do piso) e os dois
  "carros do cliente" (blocos azul/amarelo 3,5 no ar). Cobertura, `Bomba1/2` e `Cabine` desceram; os blocos `CarroPosto1/2`
  ficaram invisíveis no chão (o E continua neles) com um carro de verdade em cima (`Posto.Visual.CarrosClientes`, clones
  de Real_SedanRS e Real_SUV), entre as ilhas das bombas.
- **Cadeiras** (`ServerScriptService/Assentos.server.lua`): todo `Seat` fora de `workspace.BairroNobre` fica
  `Disabled` (encostar não senta): restaurante, parque, pesqueiro, barbearia... Banco de veículo é VehicleSeat (não muda).
  Conferido no Play: 120 desligados, 12 ligados (todos nas casas).
- Backup do lugar antes: `entregas/JogoCrime_v0.4.5_antes_cidade_maior.rbxlx` (na pasta do .rbxlx do Studio).
- Não visto em print (o Studio não desenhava o 3D atrás de outra janela): conferido por raios (lugares fora do asfalto,
  avenida ligada à Alameda, posto apoiado em y 0,5, montanhas na borda). Só 5 outdoors couberam (casas em toda frente de rua).

## Comunidades (bairros pobres) e contrabando (05/12/2026, testado no Play)
- Pedido do Felipe: "um bairro pobre ou mais de um... mais coisas para roubar, lugar para comprar drogas e revender
  em bairros nobres, NPC de compra no bairro pobre e NPC de venda no bairro nobre/centro". **Droga virou mercadoria
  pirata/falsificada** (as regras da Roblox proíbem mostrar compra/venda de drogas, mesmo 17+); nomes no Config.
- `gerar_cidade.py`: `FAVELAS` = 2 quarteirões inteiros reservados (sem casa/loja): **Comunidade do Morro Velho**
  (x -453..-243, z -473..-223, em volta da Prisão) e **Vila Esperança** (x 283..493, z 223..473: concessionária,
  spawn e esconderijo ficam no canto noroeste, livre). Vão para `MapaCidade.favelas` ({id, nome, x0, x1, z0, z1});
  o app Mapa pinta cor de tijolo com os becos largos. Regerar mudou o sorteio das casas da cidade inteira (normal).
- `ServerStorage/Favela.lua` + `Config.Favelas` (Main: depois do RuasReais, antes dos Outdoors/Gramado): chão de
  terra (topo 0,1: o Gramado não põe mancha), 2 becos largos de concreto (`ruaPrincipal`), quadras com 2 fileiras de
  barracos costas com costas e vielas atravessando; barraco = 1–3 andares de tijolo/pintado (`andar` 8), laje com
  caixa d'água, mureta/ferro aparente, antena, varal; porta, janelas com grade/cortina, toldo, pichação
  (Font PermanentMarker, `pichacoes`); postes de madeira nos cruzamentos com fios e "gatos" (Beam); lixo, carcaças de
  carro, campinho com traves (Morro Velho). Evita `areasJogo` + `margemJogo`, as áreas `livres` e confere o mundo
  (GetPartBoundsInBox). Simulação do layout: ~166 + 158 barracos.
- **Barracos abertos** (`barracosAbertos` = 8 por comunidade, os maiores e bem espalhados): Model `Barraco_<id>_<n>`
  com `Piso`, `Visual` (paredes com porta, teto a 8), `Moveis`, tag "LugarSaque", TipoSaque "Barraco" →
  `Config.Caixas.tipos.Barraco` (1 caixa + 1 baú, `alturaRaio = 6`; o Saque.lua agora lê o alturaRaio também dos tipos).
  Itens novos: Botijão de gás, TV de tubo, Ventilador, Caixa de som de paredão, Corrente de prata, Maço de dólares.
- **Contrabando** (`Sistemas/Contrabando.lua` + `Config.Contrabando`): 6 mercadorias tipo "contrabando" em
  `Config.Itens` (preço do PACOTE de 5 no fornecedor, `valor` de cada uma, `max` para carregar; caem ao morrer).
  **Fornecedor** na banca de cada comunidade (Tio Juca / Dona Rô; a mesa "Fornecedor<id>" tem a tag "BancaFornecedor"):
  abre a Loja normal (`Config.Lojas.Fornecedor<id>`, `pagaSujo`: cobra do dinheiro SUJO e o que faltar do banco;
  `semBalcao` + `Loja.registrarBalcao`). **Compradores** (Doutor Lauro no Centro ×1, Madame Celine no Bairro Nobre
  ×1,25): segurar E vende tudo e paga SUJO (até encher a bolsa); preço varia a cada 10 min (`variacao` 0,8–1,3, igual
  no servidor) e a tabela aparece em cima da cabeça de perto. Conta para `Ranking.ganho/crime` (influência do bairro).
  GPS: `Config.Mapa.lugares` MorroVelho/VilaEsperanca levam até as bancas. Lucro de um pacote: ~2× o que pagou.
- Barraco aberto por dentro: colchão no fundo, geladeira no canto, TV numa prateleira na parede (sem colisão no chão):
  a frente e o meio ficam livres para caixa + baú. Só lotes com `w >= 11,5` e `d >= 11` viram abertos. O Saque.lua
  agora, sem espaço livre, NÃO desiste: avisa uma vez e tenta de novo a cada 30 s (a outra caixa muda de lugar).
- Compradores esperam ter chão embaixo (o Bairro Nobre é montado depois, no Imoveis.iniciar) e os NPCs ficam com os
  pés no chão pela caixa do boneco.
- Testado no Play (05/12): `[Favela] 2 comunidades: 329 barracos (16 abertos)`, 32 de 32 caixas/baús, sem erro na
  Saída. Banca do Tio Juca: $300 sujo + $1.000 no banco → comprou relógios ($500: sujo 0, banco 800) e recusou a
  caixa de eletrônicos ("Dinheiro insuficiente (sujo + banco)"). Doutor Lauro pagou $895 sujo pelos 5 relógios.
  Prints da banca e de um barraco aberto conferidos. NÃO visto: o app Mapa desenhando as comunidades, 2 jogadores.
- **Mercado negro** (Felipe, 05/12: "dinheiro sujo não dá pra gastar com nada"; escolheu esta opção entre "lojas aceitam
  sujo" e "lojas com taxa no sujo"): `Config.MercadoNegro` (multiplicador 1,3 + vendedor por comunidade: Zé Pólvora no
  Morro Velho, Sombra na Vila Esperança). `Config.Lojas.MercadoNegro<id>` = os MESMOS produtos da `BalcaoLoja`,
  `soSujo = true` (o `cobrar` do Loja.lua só tira da bolsa, nunca do banco) e `multiplicador`; `Config.precoLoja(lojaId,
  preco)` aplica o multiplicador no servidor (cobrar) e na tela (LojaUI: cabeçalho cinza, "Só aceita dinheiro SUJO · 30%
  mais caro", saldo só do sujo). Favela.lua: o candidato a barraco aberto MAIS LONGE da banca (que não foi sorteado
  para saque) vira `MercadoNegro_<id>` (barracoAberto com `mercado = true`: balcão "MercadoNegro<id>" com atributos
  Favela/Frente e tag "MercadoNegro", armas no balcão, painel de fuzis na parede, caixas de munição, luz vermelha; sem
  caixa/baú). Contrabando.lua (`ligarMercado`) põe o vendedor atrás do balcão e o E "Mercado negro". Sem ícone no mapa.
  Testado no Play (05/12): os 2 mercados nascem (Zé Pólvora e Sombra atrás do balcão, pés no chão); com $1.000 sujo e
  $100 mil no banco a Glock custou $780 e a 9mm $195, só do sujo (banco intacto); o colete foi recusado com "Dinheiro
  SUJO insuficiente (aqui só aceita sujo)"; janela cinza "🔫 MERCADO NEGRO" mostra "Sujo $25" e os preços ×1,3. Sem erro na Saída.

## Polícia (dormente)
- `Prisao.lua` (algemas + cadeia, não iniciado no Main), algemas em `Armas.criarAlgemas`, times Policia/Presos comentados no Config,
  balanceamento e salário antigos foram removidos de Times.lua (ver histórico no documento).
- Antes de codar, pergunte ao Felipe como ele imagina o policial (time escolhido no início × emprego dentro da cidade × NPC).

## Mapa de arquivos
- `src/ServerScriptService/Main.server.lua` — liga tudo na ordem.
- `src/ServerScriptService/Servicos/` — Remotes, Dados, Estado, Inventario, Habilidades, Personagem, Missoes, Alertas.
- `src/ServerScriptService/Sistemas/` — Times, Armas, Assalto (banco + esconderijo + ratos), Roubos (joalheria + receptador), Saque (caixas/cofres),
  Itens (saque no chão, usar/largar), Loja, Trabalhos, Lavagem, Etiquetas, Prisao (desligado).
- `src/ServerScriptService/` — MovimentoServidor (agachar/rolar/poses), Placas (texto das placas), Bonecos (bonecos de treino).
- `src/StarterPlayer/StarterPlayerScripts/Cliente/` — init (liga tudo), UI, HUD, Menu, Camera, Movimento, ArmasCliente, Socos,
  InventarioUI (celular), LojaUI, TrabalhoCliente, AlertasCliente.
- `src/ReplicatedStorage/` — Config (todos os números), Niveis (contas de nível), Poses, PoseArma (duas mãos).
- `ferramentas/` — scripts Python da cidade (medir modelos, gerar layout, embutir texturas, desenhar mapa).
- `entregas/` — último .rbxlx (v0.4.5), KitCidade.zip, vista de cima.

## Casas novas da cidade (03/12/2026, testado no Play)
- O Felipe não gostou das casas da Kenney: a cidade agora usa 7 modelos grátis da Creator Store em
  **ServerStorage > CasasCidade** (limpos: sem scripts, sons, humanoides): `casa-canada-1` (127340966876926),
  `casa-canada-2` (125443645311849), `casa-palm` (14685436459), `casa-moderna` (18902234051), `predio-moderno`
  ("Modern Suburban Residential Building", 93118425784624), `predio-loja` (Shop Apartment, 16438425152),
  `predio-esquina` (NYC Corner Apartment, 14243660153). Sem arranha-céus e sem horizonte (pedido dele).
- `ferramentas/medidas_casas.json`: por modelo `tipo` (casa/predio), `w`/`d` (studs JÁ com a escala e a frente em +Z),
  `giro` (graus para a frente ir para +Z), `escala`, `peso` (chance relativa), `max` (limite na cidade), `partes`.
  Se o arquivo existir, o `gerar_cidade.py` troca as casas Kenney por esses modelos; o MontarCidade aplica giro e
  `ScaleTo(escala)` no molde. Escalas 0,6–0,8 porque os modelos vêm em tamanho Roblox e os quarteirões são pequenos.
  Frentes conferidas por foto: canadás/loja/esquina/moderno = +X (giro −90), palm = +Z (0), moderna = −Z (180).
- O gerador tenta 6 modelos por lote antes de andar 4 studs; fora do centro 25% vira prédio de loja/apto; lotes vazios 8%.
  Resultado: 25 casas/prédios, ~14.600 partes (o `predio-esquina` sozinho tem 2.568; por isso `max`).
- As **reservas** no topo do gerador agora são as medidas REAIS dos prédios do jogo (conferidas no Studio).
  Trocou/aumentou um prédio do jogo: meça e atualize a reserva antes de gerar.
- `ver_mapa.py` desenha os modelos novos (os retângulos vermelhos de "lugares do jogo" dele ainda são os antigos).

## Cara de cidade: iluminação nublada e fileiras de lojas (03/12/2026, testado no Play)
- Pedido do Felipe (com prints de um jogo de referência — só a ideia): rua comercial com lojas de tijolo coladas,
  calçada larga, placas "P", árvores na calçada, céu nublado com neblina.
- **Iluminação** (`Sistemas/Ambiente.lua` + `Config.Ambiente`, roda primeiro no Main): Atmosphere (neblina), nuvens de
  verdade (`Terrain.Clouds`), sombras suaves, ColorCorrection um pouco mais fria e Bloom leve. `Lighting.Technology`
  NÃO pode ser mudado por script nem pelo MCP (falta permissão): se o Felipe quiser sombras melhores, ele troca à mão
  no Studio (Lighting > Propriedades > Technology = Future).
- **Lojas** (`ServerStorage/Fachadas.lua`, montado pelo MontarCidade com as tabelas LOJAS/CALCADAS/PLACAS_P que o
  `gerar_cidade.py` gera): 44 lojas em 8 fileiras nas duas avenidas duplas (x = 0 e z = 0), só FORA do centro. Cada
  uma: 2–4 andares (térreo 13, andar 11 studs), vitrine com prateleiras e luz dentro, letreiro com nome em português
  (lista NOMES_LOJA no gerador), toldo (70%), janelas com moldura (18% "acesas"), cornijas, platibanda.
  Calçada de 9,2 studs na frente (cobre a grama entre o asfalto e a vitrine) com árvores e placas P alternadas.
  As lojas entram no `MapaCidade` como prédio comercial. Cores/estilos em ESTILOS e CORES_LETREIRO do Fachadas.
- Os letreiros (SurfaceGui) demoram alguns segundos para aparecer na primeira vez que o jogo abre (é a fonte carregando).
- Ainda não feito: manchas no asfalto, esquinas arredondadas.
- **Cidade toda urbana** (escolha do Felipe, 03/12/2026, depois de mandar o link do jogo de referência): as fileiras
  de prédios colados agora vão em TODAS as ruas (avenidas primeiro, depois as ruas simples), só param nos lugares
  do jogo e nos cruzamentos: 151 prédios em 40 fileiras. Nas avenidas 15% são só residenciais, nas ruas 40%
  (nome vazio "" na tabela LOJAS → `terreoResidencial`: parede cheia, porta de madeira com marquise, luminária e
  janelas no térreo). As casas da Creator Store (CasasCidade) praticamente não entram mais (não sobra frente de rua);
  os moldes continuam em ServerStorage caso o Felipe queira um bairro de casas depois.
- **Asfalto escuro**: a paleta da Kenney das ruas foi recolorida (asfalto cinza-escuro neutro, calçada cor de concreto,
  faixas off-white) = `entregas/PaletaRuaEscura.png` → rbxassetid://119707905118280; o MontarCidade troca o TextureID
  dos moldes `road-*` (TEXTURA_RUA). Neblina um pouco mais densa (Config.Ambiente.atmosfera).
- Não abri o jogo de referência para olhar (exigiria controlar o app do Roblox com a conta do Felipe); usei os prints.

## Lugares ainda maiores — 2º aumento (03/12/2026, testado no Play)
- Pedido do Felipe: "ainda está com pouco espaço nos lugares que dá pra entrar, precisa ter um espaço legal".
  Quase todo prédio já ocupa o quarteirão de fundo a fundo, então eles cresceram para os LADOS e para CIMA
  (pé-direito), e só um pouco para trás. Script usado (rodar no execute_luau, Edição): `ferramentas/studio/escalar_lugares.lua`
  (O = ponto parado na frente, K = fator por eixo do mundo; casca/Visual escalam, peças do jogo só mudam de posição e
  voltam a ficar apoiadas no piso). Fatores (x, y, z): Loja de armas 1,4/1,25/1 · Banco 1,4/1,2/1 · Joalheria 1,5 ·
  Restaurante 1,35/1,3/1,06 · Posto 1,25/1,2/1,06 · Lavanderia 1,5/1,25/1,07 · Lava-jato 1,6 · Esconderijo 1,5.
- Reservas novas no topo do `gerar_cidade.py` (cidade regerada: 764 peças, 13 lojas, 95 casas) e `pos` novos em
  `Config.Mapa.lugares`; o WorldPivot de cada lugar foi para o centro do prédio novo. Bonecos de treino foram para x 145–165.
- `Saque.lua`: caixas/baús/cofres só nascem em ponto COBERTO pelo prédio (raio para cima acerta o `Visual`) e a área de
  busca é a caixa do `Visual` (a casca antiga do posto fica atrás da loja: o cofre nascia na rua).
- Teste (Play, PathfindingService com boneco de raio 1,6 e portas sem colisão durante o cálculo): da rua dá para chegar
  em TODOS os pontos de interação — joalheria 9/9, restaurante 11/11, banco 4/4, posto 9/9, lavanderia 3/3,
  lava-jato 4/4, esconderijo 2/2, clube 6/6, NPC da loja de armas.
- Backup do lugar antes do aumento: `entregas/JogoCrime_v0.4.5_antes_lugares_maiores.rbxlx` (na pasta do .rbxlx do Studio).

## Barbearia (04/12/2026, testado no Play)
- Pedido do Felipe: "um barbeiro para conseguir personalizar o cabelo dentro do jogo".
- `Sistemas/Barbearia.lua` + `Config.Barbearia`: prédio MONTADO POR CÓDIGO em (158, −95), lote ao lado da loja de
  armas (atrás dos bonecos de treino), frente para a rua z = −130; reserva `(136, 180, -108, -82)` no gerador.
  Piso xadrez, vitrine com porta aberta de 9 studs, 3 cadeiras de barbeiro (Seat) de frente para espelhos, cartazes
  com fotos de cortes do `Config.Visual.cabelos`, banco de espera, balcão, letreiro "BARBEARIA DO NECO", toldo
  listrado e poste de barbeiro. NPC **Neco** (`Config.NPCs`, alvo `BalcaoBarbearia`). `Barbearia.iniciar()` roda no Main
  antes da Loja/NPCs. Prateleira colada na parede de propósito: o NPC acha o chão por raio de cima (flutuava).
- Fluxo: E no barbeiro → remote `Barbearia` (preço) → `Menu` abre no modo **"barbeiro"** (só aba Cabelo, botão
  CORTAR · $250, sem "usar meu avatar") → Visual `"cortar"`: só vale até `tempoLiberado` (180 s) depois de falar com o
  barbeiro e a até `distancia` (30) do balcão; cobra `preco` (250) do BANCO; mesmo cabelo = grátis; sai do modo avatar.
- **Cabelo só muda na barbearia** para quem já tem visual salvo: o `"salvar"` (👕 Estilo e tela de entrada) mantém o
  cabelo antigo e a aba Cabelo mostra o aviso da barbearia. Personagem novo (sem `TemVisual`) escolhe livre.
- Mapa: `Config.Mapa.lugares` (💈 Barbearia) e ícone de tesoura nos Marcadores (célula 14 da folha).
- Testado: sem dinheiro recusa ("Você precisa de $250 no banco"); com $1000 clicando na tela → careca, banco 750, tela
  fecha; cortar de novo sem falar com o barbeiro recusa; 👕 Estilo trocando cabelo manteve o do barbeiro.

## Bairros das facções — disputa por influência (04/12/2026, testado no Play)
- Pedido do Felipe: "gangues brigarem pelos bairros e ganharem dinheiro passivo, direto pro caixa da gangue".
  Escolhas dele: estilo **Influência**; o dinheiro vai para o **caixa** e o **líder decide** (saca ou manda para membros).
- `Config.Territorios`: 9 bairros (caixas x/z divididas pelas avenidas x = -200/240 e z = -160/160): Centro ($600/min),
  Jardim Norte, Vila Sul ($300), Porto Leste, Alto da Serra, Boa Vista ($250), Vila Oeste, Morro Velho ($200), Beira-Lago ($150).
- `Sistemas/Territorios.lua` (servidor, iniciado no Main depois do Ranking): influência[bairro][facção] só na memória
  (cada servidor tem a sua disputa). Ganha: presença (+2 a cada 10 s por membro vivo fora de zona segura), dinheiro ganho
  no bairro (1 ponto a cada $25, gancho `Ranking.aoGanhar`), abate no bairro onde a vítima caiu (+40; a facção da vítima
  perde 25; gancho `Ranking.aoAbate(assassino, vitima)` — Times passa a vítima). A cada 60 s: ×0,97, dono = maior acima de
  120 (empate fica com o atual), aviso para o servidor todo e a renda vai para o caixa (só se houver membro online).
  Estado publicado em `ReplicatedStorage.Territorios` atributo "Estado" (JSON: dono, nome, cor, top 3).
- **Caixa da facção** (`Faccoes.lua`): `doc.caixa` no DataStore (UpdateAsync), `Faccoes.depositar`, ações `sacar` (líder →
  banco dele) e `enviar` ({alvo, valor} → banco de membro no mesmo servidor); atributo `FaccaoCaixa`; `info` devolve caixa.
- Cliente: `Cliente/TerritoriosCliente.lua` = pílula no alto da tela (bairro, dono, sua influência / quanto falta) e
  aviso grande ao entrar num bairro; desce para y = 52 quando o aviso de zona segura está na tela. App 🗺 Mapa pinta os
  bairros com a cor do dono (`Mapa.lua`, só no mapa grande). App 👥 Facção: seção 💰 CAIXA (campo de valor, Sacar, Enviar
  ao lado de cada membro online) e 🚩 BAIRROS. **O emoji 🏴 não existe na fonte do Roblox** (aparece "|"): use 🚩.
- Testado: criou facção, +$5.000 ganhos na Vila Sul → 204 de influência → dominou no fechamento do minuto, caixa $300,
  sacar acima do caixa recusa, sacar $100 e enviar $50 foram para o banco, valor negativo recusado; pílula e mapa conferidos.
  Não testado: abate entre 2 jogadores de facções diferentes, DataStore de verdade (jogo publicado).
- Achado no teste: o módulo `Sistemas.Barbearia` NÃO estava no Studio (Main parava na linha 48). Recolocado a partir de src.

## Semáforos e outdoors (04/12/2026, testado no Play)
- Pedido do Felipe: "farol, outdoors". **"Farol" = semáforo** (ele confirmou).
- **Semáforos** (`RuasReais.lua`, `Config.Ruas.semaforo`): os `traffic-light` da Kenney são apagados; em cada cruzamento
  2 postes (cantos {1,1} e {−1,−1}, na calçada a `recuo` da guia) com 2 braços cada (um sobre as faixas da rua H daquele
  lado, outro sobre as da rua V), uma luz de 3 cores por faixa. Todos os cruzamentos trocam juntos (servidor, `ligarCiclo`):
  H verde 14 s → amarelo 3 → todos vermelhos 1,5 → V verde... Luz acesa = Neon. 18 postes, 108 luzes acesas por vez.
  Só visual (não há trânsito de NPC).
- **Outdoors** (`ServerStorage/Outdoors.lua`, `Config.Outdoors`, chamado no Main logo depois do RuasReais): painel de
  30×11 em 2 postes a 16 studs, refletores com SpotLight, arte em SurfaceGui (degradê, emoji, título, frase; LightInfluence 0).
  Candidatos a cada `distancia` atrás da calçada das ruas grandes; só põe onde a caixa (painel + 12 studs atrás) está livre
  (não cola em prédio) e a `distanciaMinima` de outro. Resultado: 10 outdoors. Anúncios inventados + lugares do jogo
  (barbearia, pesqueiro, concessionária, "casas para comprar ou alugar").

## Bairro Nobre: casas e mansões para comprar ou alugar (04/12/2026, testado no Play)
- Pedido do Felipe: "bairros com mansões, casas que vai poder alugar ou comprar"; casa serve para **nascer nela, cofre e
  garagem, decorar com móveis**. Desenho em `ReplicatedStorage/BairroNobre.lua` (x 452..720, a LESTE do chão da cidade,
  Alameda dos Reis z = 0 + Rua das Palmeiras x = 586; 4 mansões M1–M4 ao norte, 12 casas C1–C12 ao sul).
  `gerar_cidade.py` reserva (399, 460, -32, 32) e o MapaCidade tem `limite = 586`, `centroX = 134` (Mapa.lua usa CX).
- `Sistemas/Imoveis.lua` monta tudo por código (chão, ruas, palmeiras, postes que acendem de noite, portal, casas com
  interior, mansão de 2 andares com escada, garagem e piscina). `Config.Imoveis`: casa $250 mil / aluguel $2.500 por dia /
  cofre $50 mil / 30 móveis; mansão $5 mi / $60 mil / $1 mi / 90 móveis; venda devolve 50%; 24 móveis no catálogo.
  1 imóvel por jogador (um TIPO): em cada servidor ele ganha um lote livre desse tipo; ao sair o lote volta À VENDA.
  Salvo em `Dados.registrar("Imovel")`. Remote `Imovel` (info, comprar, alugar, renovar, vender, colocar, remover).
  Aluguel vencido: perde a casa e o cofre vai para o esconderijo. Nasce em casa (CharacterAdded → PivotTo).
- Cliente `ImoveisCliente.lua`: janela de compra pela placa (E "Ver imóvel"), porta que só o dono atravessa (CanCollide
  local), MODO DECORAR (catálogo embaixo, fantasma verde/vermelho no piso, R gira, Tirar, Q sai). App 🏠 Casa no celular.
- Testado: comprar M1 (longe da placa recusa, 2º imóvel recusa), nasceu dentro da mansão, 7 móveis colocados (fora da casa
  recusa), app Casa e painel Decorar abrem. NÃO testado: cofre/garagem pelos botões E/F, aluguel vencendo, 2 jogadores.
  Visto: miniaturas de alguns móveis da Kenney saem vazias no painel; a tela "VOCÊ MORREU" ficou presa depois de matar o
  boneco pelo servidor com a GUI desligada (pode ser só do teste).

## Armas e combate, rodada de 04/12/2026 (sessão de armas, testado no Play)
- **Dano de todas as armas −30%** (pedido "personagens mais tank"): os números em `Config.Armas` já estão reduzidos.
  Desert Eagle com volume 0,3.
- **AWP** (`Config.Armas.AWP`, munição nova `Municao338`, $25.000): modelo da Creator Store 2420641880 (limpo, só as
  20 peças visuais, cano para −Z) em **ServerStorage > Armas > AWP**. `lunetaPropria = true` (o modelo já tem luneta:
  o Acessorios só liga a mira de luneta). **Ferrolho** (`ferrolho = {atraso, tempo, som}`): depois do tiro sai da luneta,
  a arma gira puxando o ferrolho (som 99473608044731) e volta a mirar sozinha se o botão direito continua apertado.
- **1ª pessoa** (VistaArma.lua): molas (a arma atrasa ao girar e passa do ponto), inclina andando de lado, sobe caindo
  e afunda ao pousar, respiração leve, cada tiro torce a arma (`chuteRoll`), **encostado na parede a arma recua e abaixa**.
- **3ª pessoa "meio de lado"** (PoseArma.lua, `Config.Mira.lado`): tronco gira 38° (fuzis) / 18° (pistolas), cabeça
  volta para a frente e a arma é posta pelo tronco SEM o giro (continua apontando para a mira). Roda no servidor também.
- **Procurados / recompensa pela cabeça** (`Sistemas/Recompensas.lua`, `Config.Recompensas`): abates sem morrer viram
  estrelas (3/5/8/12/17); a recompensa vai para o BANCO de quem matar o procurado (mesma facção não leva). Matar o mesmo
  jogador de novo em 120 s não conta; matar procurado não conta; esfria 1 abate a cada 180 s. Atributos Estrelas,
  Recompensa, AbatesProcurado; salvo em Dados "Recompensa" (carregado no Times). Etiqueta mostra "⭐⭐ PROCURADO · $".
  **Quadro "MAIS PROCURADOS"** (top 10 do servidor) montado na frente da `Delegacia` (pela Fachada/ParedeFundo);
  app **🎯 Procurados** no celular lista todos do servidor (lê atributos). Testado com 5 abates simulados (2⭐, $2.700).
  NÃO testado: abate de verdade entre 2 jogadores.
- **Caixas por lugar** (Saque.lua, `Config.Caixas.lugares[x].itens/dinheiro`, no máximo 3 por lugar): cada lugar tem
  os seus achados (barbearia = hidratante, gel, tesoura, maquininha, secador, navalha de ouro...) + dinheiro sujo.
  Raridade sorteada primeiro: `Config.Caixas.raridades` = comum 95 / normal 3,5 / raro 1,2 / lendário 0,3 (sem item
  daquela raridade, cai para a de baixo). Item não "roubado" aceita `{ id, raridade, qtd }` (munição na loja de armas).
  12 lugares com caixas: Clube, Restaurante, Posto, LavaJato, Lavanderia, Joalheria, Banco, Barbearia, LojaDeArmas,
  Concessionaria, Delegacia, Esconderijo. ~45 itens novos em `Config.Itens` (ordem 70–117).
- Achado de becos: varredura por raio no Play (chão fora do asfalto, paredes dos dois lados, céu aberto).

## Raridade em tudo, colete e capacete, preços das armas (04/12/2026, sessão de armas)
- Pedidos do Felipe: "armas têm raridade (comum, rara, épica, lendária), cada uma dá mais dano, chance ao comprar",
  "todos os itens vão ter raridade", "colete e capacete com raridade, caros, na loja de armas", "armas melhores mais caras,
  a maioria dos noobs vai ficar com pistolinha".
- **Escala única** `Config.Raridades` = comum / raro / epico / lendario (as chaves antigas "normal"/"raro" dos itens
  roubados viraram "raro"/"epico"; cores branco/azul/roxo/dourado). Cada uma tem `dano`, `protecao`, `acessorio`.
- **Sorteio na compra** (`Config.RaridadeCompra`: 95 / 4 / 0,9 / 0,1%): armas, acessórios, colete e capacete. Comprar de
  novo sorteia outra vez e fica a MELHOR (arma lendária não deixa comprar). As chances aparecem no topo da loja.
  Itens de pilha (munição, comida, roubados, peixes, ferramentas) têm raridade FIXA em `Config.Itens[x].raridade`.
- **Inventário**: campo novo `raridades = { [idDaArmaOuAcessorio] = "raro" }` (salvo junto; save antigo = tudo comum).
  `Inventario.raridade/definirRaridade/sortearRaridade`; `adicionarArma(player, nome, raridade)` e
  `adicionar(player, id, n, raridade)` (só acessório). Morrer/largar leva a raridade para a mochila no chão
  (`c.raridades` no Itens.lua); pegar arma repetida de raridade melhor troca a sua.
- **Arma**: atributo `Raridade` na Tool; `Armas.lua` multiplica o dano (tiro e arma branca) por `Raridades[r].dano`
  (1 / 1,08 / 1,16 / 1,25). Barra de armas: nome na cor + faixinha. Mochila: nome colorido e "Raro · dano X".
- **Acessório**: força = `Raridades[r].acessorio` (1 / 1,3 / 1,6 / 2): pente estendido +50% × força, empunhadura
  (atributos `EmpunhaduraRecuo/EmpunhaduraEspalhamento` na Tool). `Armas.acessorioMudou` remonta as armas.
- **Colete e capacete** (`Sistemas/Protecao.lua`, `Config.Colete` / `Config.Capacete`): pontos ×
  `Raridades[r].protecao` (1 / 1,2 / 1,4 / 1,7). Colete protege o corpo, capacete só a CABEÇA (`aplicarDano(..., cabeca)`).
  Atributos `Colete/ColeteMax/ColeteRaridade` e `Capacete/...`. Somem ao morrer ou quando os pontos acabam; salvos ao
  sair (`Dados "Protecao"`, o Times não zera mais o colete ao nascer). Visual no boneco (peças com atributo `Protecao`,
  sem colisão e sem CanQuery; a Camera.lua esconde na 1ª pessoa). HUD: barra nova do capacete, ícone na cor da raridade.
- **Preços** (3ª versão, 04/12/2026: a 2ª ficou cara demais — "elas podem dropar e isso pode frustrar muito o jogador"):
  Estilingue $100, Glock 600, Beretta 2.500, Revólver 6.000, Cano serrado 9.000, Desert Eagle 18.000, Escopeta 25.000,
  Uzi 35.000, MP5 55.000, AK-47 100.000, Sniper 150.000, AWP 350.000; brancas 80–7.500, Katana 20.000; acessórios
  5.000–15.000; colete 25.000, capacete 15.000. Munição por pacote: 9mm $150 (30), 12 $300 (12), 5.56 $600 (30),
  .45 $350 (14), 7.62 $1.200 (10), .338 $3.000 (10), pedras $20.
- `Ranking.crime(player, posicao, tipo)` chamado em Saque ("caixa", "cofre") e Roubos ("vitrine") para a influência dos bairros.


## Vagas de facção e disputa de bairro por crimes (04/12/2026, testado no Play)
- Pedido do Felipe: "Facção começa com 3 vagas e pode até 10 (precisa comprar com dinheiro mais vagas)".
  `Config.Faccoes.vagasIniciais = 3`, `maxMembros = 10`, `precoVagas` (4ª…10ª vaga, $25 mil → $600 mil). Ação
  `Faccao("vaga")` (só o líder): paga com o CAIXA da facção e, se não der, com o banco dele. `doc.vagas` no DataStore,
  atributo `FaccaoVagas`. App 👥 Facção: "membros / vagas" + linha "➕ Vaga N de 10 · $X" com Comprar.
- Pedido: "influência sobe mais rápido enquanto está lá, ou quando comete crimes na região; para contestar basta
  estar numa gangue, cometer crimes e ficar na região; a sua cai e a dele sobe; quando passar, o território muda".
  `Config.Territorios.pontos.presenca = 6`, `pontos.crime = { caixa 20, vitrine 25, cofre 60, banco 120, outro 20 }`.
  Gancho `Ranking.crime(player, posicao, tipo)` → `Territorios` soma no bairro da posição. Num bairro COM dono, cada
  ponto que uma rival ganha tira `contestacao` (1) do dono e, passando o dono, o bairro muda NA HORA (aviso geral);
  sem dono precisa de `minimo` (120). Pílula mostra "⚔ Contestando". O cofre do banco já chama `Ranking.crime`;
  caixas/cofres (Saque) e vitrines (Roubos) ficaram com a sessão de armas (pedido enviado).
- **Pontos** (Felipe 04/12: "revirar caixas, matar jogadores, ficar no bairro, roubar lojas... faz a influência aumentar
  relevantemente" e logo depois "tá dando muita influência, alguém perde muito rápido o bairro"): presença 8 a cada 10 s,
  caixa/baú 25, vitrine 30, cofre 75, banco 150, abate 50 (vítima perde 30); `minimo` 200; `contestacao` 0,5 (a rival tira
  só metade do dono); `margemTomar` 1,25 (para tomar precisa de 25% A MAIS que o dono e do mínimo — passar sem a folga
  não toma). Quem ganha com crime ou abate vê "🚩 +25 de influência · Centro" (`avisoGanho`). Testado no Play: dominar
  um bairro vazio = 8 caixas; rival contra um dono recém-chegado (200) passou na 6ª caixa e só tomou na 8ª.
- Testado: vagas 3 → 10 (banco e depois caixa, "máximo de 10"); banco tomou o Centro; rival com crimes empatou
  (fica com o dono) e depois tomou. Facção apagada que é dona aparece "?" (detalhe).

## Lugares no meio da rua, esconderijo de verdade e lugares menores (04/12/2026, só no lugar do Studio)
- Pedido: "Clube noturno tá no meio da estrada, esconderijo também... o esconderijo é um caixote ainda".
  O lugar tinha voltado a um estado antigo (Chao 800, prédios nas posições de antes da desloca2). Corrigido no Studio:
  `workspace.Chao` 904×904 e 13 lugares movidos pela regra desloca2 (Banco, LojaDeArmas, Delegacia, Esconderijo,
  SpawnLadroes, Prisao, Posto, Restaurante, Joalheria, ReceptadorGalpao, LavaJato, Lavanderia, Clube). Conferido: nenhum
  em cima do asfalto e todos batendo com `Config.Mapa.lugares`. Se algum lugar "voltar para a rua", é save antigo.
- **Esconderijo** = prédio abandonado de tijolo com janelas tapadas (Creator Store 9040395729, 3 andares com escada e
  móveis, sem scripts) em `Workspace.Esconderijo.Visual`, porta virada para a avenida x = 240; molde em
  `ServerStorage.PrediosNovos.Predio_Esconderijo`. Casca antiga invisível/sem colisão; `PontoEsconderijo` (caixote do
  cofre, E guarda / F pega) em (332, 4.2, 298), no térreo. O lava-jato já tinha modelo (túnel com escovas): ficou.
- Pedido: "a loja de arma ficou muito grande e estou parecendo uma criança, diminua um pouco os ambientes".
  O teto estava a ~27 studs (loja de armas, banco) e ~30 (joalheria) para um boneco de ~6. `ferramentas/studio/escalar_lugares.lua`
  (agora aceita `O = nil` = meio do Visual) rodou com K (x, y, z): LojaDeArmas 0,8/0,58/1 · Banco 0,8/0,65/1 ·
  Joalheria 0,75/0,58/1 · Restaurante 0,85/0,7/1 · Posto 0,9/0,72/1 · Lavanderia 0,85/0,72/1. Teto agora 15–18.
  Clube, Delegacia, Lava-jato e Receptador não mudaram. Backup antes: `entregas/JogoCrime_v0.4.5_antes_diminuir.rbxlx`
  (na pasta do .rbxlx do Studio). Play sobe sem erro; prompts do esconderijo e NPC da loja ok.

## Loja de Robux, borda do mapa e rede contra queda (04/12/2026, testado no Play)
- Pedidos do Felipe: "coisas para os players gastarem robux, pacote de armas, dinheiro por robux, mansão por robux,
  xp 2.0, vaga de gangue... se espelhe em outros jogos", "crie algum carro/arma/casa exclusiva de robux",
  "inventário protegido por 1 hora (robux)" e "ROBUX é importante... a minha maior fonte de renda".
- `Sistemas/LojaRobux.lua` + `Cliente/LojaRobuxUI.lua` (botão dourado **💎 LOJA** na barra de cima do Roblox, ao lado do chat — ScreenGui `LojaRobuxTopo` posicionada por
  `GuiService.TopbarInset` —, abas Exclusivos /
  Dinheiro / Boosts / Pacotes, preço com o ícone do Robux `utf8.char(0xE002)`) + `Config.LojaRobux` + RemoteFunction `LojaRobux`.
  - **Game passes** (`passes`): Mansão VIP 1499, Hipercarro Dourado 799, AK-47 Dourada 699 (arma da sessão de armas,
    `Config.Armas.AKDourada`, nunca cai), VIP 399 (💎 e nome dourado na etiqueta + $15.000 a cada 20 min), XP em dobro 299,
    Bolsa grande 199 (dobro de sujo), Esconderijo blindado 149 (sem ratos). Atributos PassVIP/PassXP2/PassBolsa/PassSemRatos.
  - **Developer products** (`produtos`): dinheiro no banco ($25 mil a $6 milhões), XP 2× por 1 h / 6 h (`XPBoostAte`,
    soma com o passe = 4×), inventário protegido 1 h (`InventarioProtegidoAte`, lido pelo Itens.lua da sessão de armas),
    +1 vaga na facção (líder; passa de 10 até `Config.Faccoes.maxComRobux` = 15), pacotes de armas (Iniciante raro,
    Pesado épico, Sniper lendário), Casa e Mansão compradas.
  - Recibos guardados no DataStore `LojaRobux_v1` (nunca entrega 2×). Antes de abrir a compra o servidor confere se dá
    para receber (`Imoveis.podeRobux`, `Faccoes.podeVagaRobux`); se mesmo assim não der, imóvel vira $ e vaga fica pendente.
  - **IDs**: todos `id = 0` porque o jogo não está publicado (passes/produtos só são criados no Creator Hub de um jogo
    publicado). Com id 0: NO STUDIO o item é entregue de graça na hora (teste); no jogo publicado aparece "EM BREVE".
    Depois de publicar: criar cada passe/produto com o mesmo preço e pôr o número em `id`.
  - **Mansão VIP** (`Config.Imoveis.tipos.mansaoVip`, `lote = "mansao"`, `vip`, `soRobux`): mora num lote de mansão;
    `enfeitarVip` no Imoveis.lua põe faixa dourada no telhado, heliponto, letreiro "💎 MANSÃO VIP · NOME", tapete vermelho,
    colunas douradas e borda da piscina. Cofre $5 mi, 150 móveis, não pode ser vendida. `Imoveis.darPorRobux` troca o
    imóvel que tinha (o cofre vai junto; móveis de outro tamanho de casa voltam em $).
  - **Hipercarro Dourado** (`Config.Veiculos.HipercarroOuro`, `soRobux` = fora da concessionária): molde
    `ServerStorage.VeiculosCompraveis.Real_HipercarroOuro` = Hipercarro com a lataria vermelha pintada de ouro (Foil).
- **Borda do mapa** (`ServerScriptService/LimitesMapa.server.lua`): 8 paredes invisíveis (CanQuery = false: bala e câmera
  passam) em volta do chão da cidade (±452) e do Bairro Nobre (`BairroNobre.area`). **Rede de segurança**: guarda o último
  chão firme de cada jogador; abaixo de y = −40 ele (e o carro, se dirigindo) volta para lá. Testado: parou em x = −451 e
  voltou depois de cair. Varredura de 39.545 raios (grade de 5 studs, cidade + Bairro Nobre): nenhum buraco no chão.

## Aluguel dos exclusivos e ranking 👑 Reis da Cidade (04/12/2026, testado no Play)
- Pedidos do Felipe (passados pela sessão de armas): "precisa aumentar o preço em ROBUX, esses itens permanentes devem
  ser caros e exclusivos" (os preços mudaram várias vezes: os ATUAIS estão só em `Config.LojaRobux`; 3ª versão no
  commit a19e4df, comparada com jogos grandes de cidade). E "o que pode é comprar por 1 dia, 1 mês por um valor
  menor... 7 dias mínimo".
- **Aluguel**: cada passe exclusivo pode ter `aluguel = { {dias = 7, robux, id}, {dias = 30, robux, id} }` em
  `Config.LojaRobux.passes` (Mansão VIP, Hipercarro, AK Dourada, VIP, XP, Bolsa). Cada opção é um DEVELOPER PRODUCT próprio, chave `<passe>_<dias>d` (criar no Creator Hub e pôr o `id`).
  `LojaRobux.lua`: `d.alugados[passe] = os.time()` do fim (salvo no DataStore `LojaRobux_v1`, soma se alugar de novo,
  conta offline, no máximo ~90 dias adiantados). Ativo = passe OU aluguel no prazo. Ao acabar (laço de 30 s e ao entrar)
  o efeito sai: atributo, carro (`Veiculos.remover`, guarda se estiver na rua), AK (`Armas.tirarFerramenta` +
  `Inventario.removerArma`). **Mansão VIP alugada**: `Imoveis.darPorRobux(player, tipo, ate)` guarda a casa de antes em
  `d.antes` (salvo em Dados "Imovel") e põe `vence = ate`; quando vence, o `vencer` devolve a casa de antes (cofre acima
  do limite dela vai para o esconderijo; móveis de outro tamanho de casa se perdem). Imóvel `soRobux` não renova com $.
  Suporte/testes: `LojaRobux.definirAluguel(player, passe, ate)` (0 = acaba agora), por um Script temporário.
- Tela: cartões dos exclusivos com 3 botões (7 DIAS · 30 DIAS · PARA SEMPRE) e "ALUGADO: faltam X d Y h".
- Testado: Casa comprada → Mansão VIP 7 dias → aluguéis zerados = voltou para a casa comprada, VIP/Bolsa/carro/AK sumiram.
- **👑 Reis da Cidade** (Felipe: "um dos objetivos do jogo é dominância de bairros pelas gangues... rankings de
  gangues, dinheiro, mortes (baseado em todos os servidores)"): lista nova `facBairros` em 1º no app 🏆 Ranking
  (OrderedDataStore `Rank_facBairros_v1`). A cada minuto (`Territorios.fecharMinuto`) cada facção dona de bairro com
  membro online ganha `renda ÷ Config.Ranking.reiDivisor` (50) pontos via `Ranking.dominio` (Centro 12, Beira-Lago 3).
  A facção em 1º ganha o atributo `ReiDaCidade` nos membros e a etiqueta mostra "👑". Testado no modo sem DataStore
  (só a memória do servidor): dominou o Centro → "OsReis 👑 12 pts" e a coroa na etiqueta.

## Oferta ao morrer: Kit Revanche (04/12/2026, testado no Play)
- Pedido do Felipe: "pop-up quando morre apresentando um kit de armas barato para quem quiser comprar e ter chances no jogo".
- Produto `KitRevanche` em `Config.LojaRobux.produtos` (79 Robux, aba Pacotes): Glock + Cano Serrado RAROS, colete comum
  (`protecao = { Colete = "comum" }`, novo no efeito "pacote") e 5 pacotes de munição.
- `Cliente/OfertaMorte.lua` (iniciado no fim do `Combate.iniciar`) + `Config.OfertaMorte`: cartão "OFERTA" embaixo da tela
  de morte (acima da barra de armas), só quando morre POR OUTRO JOGADOR (chegou o remote `Morte`), no máximo 1 vez a cada
  `intervalo` (600 s), fica `duracao` (20 s, passa do renascer). COMPRAR usa o remote `LojaRobux("comprar")`. Sem `id` do
  produto a oferta só aparece no Studio. Para mudar o kit: troque `Config.OfertaMorte.produto` ou os itens do KitRevanche.
- Corrigido junto: o efeito "pacote" só punha a arma no inventário (aparecia na barra ao renascer); agora vai na hora
  (`Armas.darArma`, ou `recriarArma` se já tinha e a raridade melhorou).
- Testado: morrer sem matador não mostra; abatido mostra e continua depois de renascer; comprar deu Glock/Cano raros na barra,
  colete 50 e munição. Depois de publicar: criar o developer product e pôr o número em `id`.

## Preços em Robux — 3ª versão (04/12/2026)
- Pedido do Felipe: "aumenta mais o preço das coisas em robux" (antes: 1º aumento, depois metade). Comparado com jogos de cidade
  grandes (pacotes de 1.250–2.500, passes pequenos de 19–199). SUBSTITUI os números das seções da Loja de Robux e do aluguel:
  Mansão VIP 4.999 (7 dias 599 / 30 dias 1.499) · Hipercarro Dourado 2.499 (349/799) · AK Dourada 1.999 (299/649) ·
  VIP 999 (149/349) · XP 2× 699 (129/279) · Bolsa 449 (79/179) · Esconderijo blindado 349 · Dinheiro $25 mil 79, $150 mil 299,
  $500 mil 799, $2 mi 2.499, $6 mi 4.999 · XP 1 h 79, 6 h 299 · Inventário protegido 129 · Vaga 249 · Kit Revanche 79 ·
  Pacote Iniciante 249, Pesado 799, Sniper 1.299 · Casa 799 · Mansão 1.999.

## IDs da loja de Robux: tudo pronto para criar ao publicar (04/12/2026, testado no Play)
- Pedido do Felipe: "todos os itens da loja serem funcionais e criados de verdade com ID individual e tudo mais, para
  conseguirmos gerenciar no futuro". O jogo NÃO está publicado (PlaceId 0, GameId 0): game passes e developer products só
  podem ser criados num jogo publicado. Então ficou tudo pronto para o dia da publicação.
- **34 itens**, cada um com `chave` única: 7 game passes + 27 developer products (15 produtos + 12 aluguéis
  `<passe>_<dias>d`). Lista com nome, preço e descrição: `entregas/LojaRobux_Itens.md` e `ferramentas/loja_robux_catalogo.json`.
- `python ferramentas/loja_robux.py catalogo` (lê o Config e regera a lista) · `conferir` (quem está sem id, ids
  repetidos) · `preencher ids.json` (`{ "chave": id }` → escreve cada id no lugar certo do Config, inclusive nos
  aluguéis; testado com 34 ids falsos). `ferramentas/studio/loja_robux_catalogo.lua` faz a mesma lista no Studio.
- **Como criar (depois de publicar)**: pelo `open_cloud_invoke` do MCP do Studio (skill `rbx-open-cloud-usage`; o token
  é do Studio, não precisa de API key). Escopos `game-pass:write` e `developer-product:write` ligados em Assistente >
  Configurações > Permissões do MCP. Endpoints (multipart, um campo por propriedade): `POST /game-passes/v1/universes/
  {universeId}/game-passes` (name, description, price, isForSale) e `POST /developer-products/v2/universes/{universeId}/
  developer-products` (idem). Resposta: `gamePassId` / `productId`. Limite 3 por segundo. **Passes e produtos NÃO podem
  ser apagados**: confirmar com o Felipe antes (lista + preços) e criar tudo de uma vez; depois `preencher` e commit.
- `LojaRobux.lua` ao iniciar (`conferirIds`): com o jogo publicado avisa na Saída quem está sem id; ids repetidos;
  busca o preço REAL de cada item no Creator Hub (`GetProductInfo`) e a loja mostra esse (dá para mudar preço só
  no Creator Hub; avisa se for diferente do Config ou se estiver fora de venda).
- **Teste de todos os efeitos**: `ferramentas/studio/testar_loja_robux.lua` (execute_luau no Client, com o boneco em
  jogo) compra os 34 em ordem e confere cada efeito. Resultado: 34/34 (a vaga testada como líder: 3 → 4 vagas).
  Achado e corrigido: arma de pacote que o jogador já tinha só na mochila do celular (sem a ferramenta) não ia para a
  barra — agora `Armas.darArma` depois do `recriarArma`.

## Prazo do aluguel gravado no item e XP 2× permanente mais caro (04/12/2026)
- Pedido do Felipe: "coloca um boost de xp permanente mais caro" e depois "xp 2x permanente, 3x não" → o passe
  **XP em dobro** para sempre foi de 699 para **1.499 Robux** (aluguéis de 7/30 dias continuam 129/279). Não existe XP 3×.
  Catálogo: 34 itens.
- Pedido do Felipe: "tempo de vida naquele item independente do jogador estar online ou offline... comprou dia 1,
  aquele item vai morrer dia 8, sem chance para bugs" e "o item fica com um countdown e o servidor tem essa informação".
  - O FIM do aluguel (os.time() do SERVIDOR) fica gravado no PRÓPRIO item e salvo junto:
    arma → `Inventario` campo `vence[nome]` (`definirVence`, `venceEm`, `limparVencidas`; `temArma` dá false se venceu;
    `Inventario.criar` nem carrega arma vencida; morrer mantém o prazo); carro → `Veiculos` `vence[id]` (salvo em
    Dados "Veiculos" = {lista, neon, vence}; `Veiculos.adicionar(player, id, ate)`, `tem` dá false se venceu,
    `carregar` pula o vencido, `limparVencidos`); casa → `Imoveis` (`vence`, já era assim).
  - `LojaRobux.aplicarPasse` grava o prazo no item (nil = comprou para sempre). Duas garantias a cada 30 s e ao entrar:
    `conferirAlugueis` (pelo `d.alugados`, só depois que o save carregou) e `limparItensVencidos` (pelo prazo do item).
    `varrerExclusivos` tira arma/carro exclusivo de quem a Roblox confirma que não é dono.
  - Contagem na tela (o fim vem do servidor; o cliente usa `workspace:GetServerTimeNow()`): barra de armas "⏳6d"
    (atributo `VenceEm` na Tool), Mochila "ALUGADA ⏳ 6d 23h", Garagem "ALUGADO ⏳ ..." (atributo JSON
    `VeiculosVence`), app Casa "vence em ⏳ ..." e loja 💎 "⏳ ALUGADO: faltam Xd Yh".
  - Testado no Play (04/12): alugar AK/carro grava `VenceEm`/`VeiculosVence`; prazo do item vencido online → o laço
    de 30 s tirou a arma da barra e o carro da garagem; save com prazo vencido não carrega; aluguel vencido pela loja
    → morrer, Pegar do celular e Chamar não trazem de volta. (Para testar, mude o prazo pela LOJA —
    `LojaRobux.definirAluguel` — senão o `d.alugados` ainda no prazo devolve o item ao nascer.)

## Kits, pacotes de 1 arma e VIP fora da loja de Robux (04/12/2026)
- "tira esse VIP, depois vejo outra coisa": o passe VIP (e os aluguéis VIP_7d/30d) saiu do `Config.LojaRobux`. O código
  do efeito "vip" (💎 na etiqueta, salário) ficou no LojaRobux/Etiquetas caso ele volte.
- "pacote iniciante é alguma pistola, pacote médio é alguma smg, e pacote pesado vira ak", com colete + munição:
  Iniciante = Glock rara (249) · **Médio (novo) = Uzi rara (499)** · Pesado = AK épica (799), todos com colete comum.
  Arma, colete e munição caem ao morrer como qualquer outro. O Pacote Sniper (AWP) continua.
- Aba **👑 Kits** ("pacote 7 dias com tudo... coloca um desconto, cria 30 dias e permanente"): `efeito = "kit"`,
  `passes = { MansaoVIP, CarroOuro, AKDourada, XP2, Bolsa }`. Kit7 1.099 (soma avulsa 1.455) · Kit30 2.499 (3.405) ·
  KitPermanente 7.999 (10.645). A tela calcula a soma avulsa pelo Config e mostra riscada + "-X%".
  - Kit de dias = o mesmo `alugar()` de cada passe (soma no prazo que já tiver; o prazo vai para o item).
  - Kit para sempre é developer product (não dá posse de game pass): grava `d.permanentes[passe] = true` no DataStore
    `LojaRobux_v1` e `possui()`/`donoCerteza()` olham isso. Passe que o jogador já tem para sempre é pulado.
  - `aplicarPasse` do imóvel agora também age quando já mora na Mansão VIP alugada e ela vira para sempre (ou o prazo cresce).
- Testado no Play pela sessão de armas com `testar_loja_robux.lua`: 3 kits completos, 5 pacotes com as armas, aluguéis
  OK; os passes recusados com "já tem" depois do KitPermanente agora contam como esperado.
- Catálogo: 35 itens (6 passes + 29 produtos). `loja_robux.py` só reconhece `passes = {` / `produtos = {` como seção
  quando a linha é SÓ isso (a lista `passes = {...}` dos kits confundia).

## Utilitários, sons, carros por dentro e 1ª pessoa (04/12/2026, sessão de armas, testado no Play)
- **Utilitários** (`Sistemas/Utilitarios.lua` + `Cliente/UtilitariosCliente.lua` + `Config.Utilitarios`; itens tipo
  "utilitario" na loja de armas, `max` = quanto dá para carregar, a Loja recusa passar): **G granada** ($4.000, pavio 2,8 s,
  raio 18, até 90 de dano caindo com a distância, parede no meio protege) · **T molotov** ($2.000, quebra ao bater, chão
  pega fogo 8 s, 6 de dano a cada 0,5 s) · **H bandagem** ($600, +35 de vida em 2,5 s) · **B blindagem** ($5.000, +40%
  do colete em 2 s, precisa estar de colete). Remotes `Utilitario` ("usar", id, direção / "cancelar") e `Explosao`
  (tremor de câmera + empurrão no cliente). O dano passa por `Armas.aplicarDano` (exportado): zona segura, proteção,
  colete, lista de abates ("Granada"/"Molotov"). Bandagem/blindagem = atributos `UsandoUtil`/`UsandoAte` (barra no meio
  da tela, anda devagar via Movimento.lua, apertar a tecla de novo cancela sem gastar). Quadradinhos G/T/H/B no canto
  de baixo à direita (só os que tem; clicar também usa). Mochila: seção 💣 UTILITÁRIOS.
  Testado: granada tirou 33/19/18 dos 3 bonecos, molotov 48 em 4 s, bandagem +35, blindagem 10 → 30, limite de 5 bandagens.
- **Sons** (todos conferidos carregando): `Cliente/SonsJogo.lua` + `Config.SonsJogo` = levar dano (HealthChanged, ≥3 de
  vida, 0,25 s de espera), morrer, comprar (LojaUI chama `SonsJogo.tocar("compra")`). Explosão, vidro, fogo, pino,
  bandagem e velcro da blindagem em `Config.Utilitarios`. Tiro já tinha (conferido tocando na Glock).
- **Mouse nos menus em 1ª pessoa**: Camera.lua solta o mouse e mostra o cursor (e esconde a mira) quando
  `UI.janelaAberta()`; o celular marca a janela "Celular" e tem um botão Modal invisível.
- **Braços da 1ª pessoa**: mangas/antebraço em cilindro + mãos de verdade na cor da luva; o ombro é posto na direção
  do pulso para um ponto fixo da câmera (`Config.Mira.bracosVista.ombroD/ombroE`).
- **Carros por dentro** (Veiculos.lua): a altura do banco sai do teto do modelo em cima do motorista
  (`teto − CABECA_SENTADO 4,55`, mínimo `BANCO_MINIMO −0,3`); quem está sentado vai para o grupo de colisão "Sentado"
  (não bate no carro). Conferido em 9 carros: cabeça e cabelo abaixo do teto, nada sai por baixo (no Hipercarro o
  motorista fica escondido atrás do vidro escuro). **Sobe meio-fio** (VeiculosCliente.lua): roda encostando num degrau
  baixo dá um pulinho do tamanho do degrau (Sedã Velho subiu/desceu 8 de 8 calçadas).
  **Pose de quem dirige** (`Config.PosePilotar` + `Poses.aplicarPilotando`, atributo "Pose" no banco = tipo do
  veículo): moto inclinada com pés na pedaleira, bike, carro só os braços no volante. Neon de moto/bike = faixa fina.
- **Árvores dos quintais** (gerar_cidade.py): sempre a pequena, na esquina do lote junto da calçada (a grande tampava a
  porta). O sorteio do resto da cidade continua igual (só 70 linhas de árvore mudaram no MontarCidade).
- Tradução automática da Roblox: NÃO usar (o idioma de origem da página ficou inglês em 08/12/2026 e o texto do jogo é
  pt; o jogo tem a própria tradução, ver "Idiomas"). Texto montado por partes (`("%s ..."):format`) traduz mal.

## Luva com dedos e pegada da AK na 1ª pessoa (04/12/2026, sessão de armas, testado no Play)
- Pedido do Felipe: "mãos parecendo de boneco" e, para a AK, "na vida real segura embaixo, na frente do carregador".
- `VistaArma.lua` (`enfeitarBracos` → `luva`) + `Config.Mira.luva` (dedo, espacoDedos, grossuraPalma, raio): no lugar
  do bloco da mão, luva montada com peças: miolo + 1 "osso" por dedo até os nós, 4 dedos com 3 falanges FECHADOS em
  volta do que a mão segura (o mínimo menor), polegar dando a volta e punho da luva. Espaço da mão: centro = GripAttachment,
  +X = costas da mão, −Y = frente (dedos), +Z = eixo do que segura (a esquerda é o espelho em X). Cor = `Config.Mira.luvas.cor`.
- Por arma: `pegaVista` = centro do cabo de verdade no Handle (a mão direita vai para lá; AK = cabo do modelo), `pegaRaio` /
  `apoioRaio` = {meia grossura, meia profundidade} do que cada mão segura, `apoioVista` + `giroMaoVista` = mão esquerda.
  O `giroMaoVista` agora é no espaço da MÃO, aplicado depois da pegada padrão (antes era no espaço da arma).
- AK e AK Dourada: mão esquerda embaixo do guarda-mão logo à frente do carregador (`apoioVista {−0,045, 0,37, −1,1}`),
  na diagonal: pulso para baixo/esquerda/trás (`giroMaoVista {−121, 23, 147}`), polegar do lado esquerdo e as pontas
  dos dedos por cima. Medido por raycast no modelo: guarda-mão x −0,11..0,02, y 0,30..0,53 entre z −1,0 e −1,3.
- Mangas mais finas (`bracoEstilizado` 0,4 / 0,32; eram 0,5 / 0,42 e cobriam a mão). Glock e escopeta conferidas por print.
- Testar ajustes sem reiniciar o Play: LocalScript temporário que dá `require` no Config de verdade e muda os campos
  (o `require` do execute_luau é outra cópia); a VistaArma lê apoioVista/giro a cada quadro e o resto ao equipar.

## Mira estilo CS, arma visível na 3ª pessoa, quadril × mira (04/12/2026, sessão de armas, testado no Play)
- Pedido do Felipe: "manter a 1ª pessoa do jeito padrão e quando clicar para mirar apenas aproximar... igual CS 100%
  das vezes". `Config.Mira.armaParadaMirando = true`: o botão direito só faz o zoom (FOV da arma) e a arma fica no canto,
  do mesmo jeito (VistaArma zera o `m` da mira). A luneta (Sniper/AWP/luneta instalada) continua virando a lente; com a
  holográfica a cruz continua na tela (Camera.lua só esconde a cruz na luneta). `false` volta ao jeito antigo.
- "Em 3ª pessoa quero que a arma fique visível": de costas o corpo escondia a arma toda (ficava na frente do peito).
  `Config.Mira.lado.fuzil.cabo = { 0.3, 0.6, 0.4 }` (fuzil no ombro direito, na altura do rosto) e
  `lado.pistola.cabo = { 0.4, 0.35, 0.1 }` (braços esticados à direita); vale para todos (servidor e outros jogadores).
  `Config.Mira.camera3p` (ladoArma 1,2 + 0,1 por stud de distância): com arma na mão a câmera da 3ª pessoa vai mais
  para a direita; mirando quase não soma (senão o boneco sai da tela).
  2ª versão ("fica mais de lado mostrando mais a arma"): `ladoArma` 2,0 e `distanciaMax` 9 (com arma na mão a câmera
  não passa de 9 studs, a rodinha só aproxima; sem arma vai até 18). Boneco à esquerda da tela, visto meio de lado.
- "Mais fácil de controlar mirando, mais recoil e dispersão sem mirar": `recuo` 0,5 mirando (era 0,65),
  `recuoQuadril` 1,35, `tremorMirando` 0,35; `bloom.mirando` 0,05, `bloom.quadrilMinimo` 1,2° (do quadril nem o 1º tiro
  parado vai no centro) e `bloom.quadril` ×1,3. A cruz da mira abre mostrando isso.
- Teste pelo MCP: com o Studio sem foco o mouse não trava (MouseBehavior Default) e a cruz se esconde — é do teste.
- "Recoil da AWP tá subindo muito": AWP e Sniper não têm `recuo`, o que subia era a tremida (`tremor`), que com o zoom
  da luneta (FOV 10–12) parecia enorme. `Config.Mira.tremorLuneta = 0.15` multiplica a tremida mirando de luneta
  (atributo `MiraTipo` = "luneta"): AWP 0,91° → 0,14° por tiro. Medido no Play: sobe ~0,04–0,08° e volta.
  "A AWP puxa pra cima pós tiro": medido em 1ª e 3ª pessoa (3 tiros, com a tremida antiga e a nova), a câmera
  volta EXATAMENTE ao ponto de antes depois do ferrolho; o que se via era a tremida antiga (já reduzida).
- Sniper .308 "fica com a mira aberta" (quase sem coice, dava para atirar sem sair do alvo): ganhou `recuo`
  (vertical 5, recuperacao 4): mirando cada tiro sobe 2,5° na luneta (~1/5 da tela) e desce sozinho em ~0,7 s.
- AWP (05/12/2026, "ficou sem recoil, era apenas para diminuir... a mira subindo um pouco"): ganhou `recuo`
  (vertical 4, recuperacao 3,5): mirando sobe 2° na luneta (zoom 10, ~1/5 da tela) e desce em ~0,6 s, quase todo
  durante o ferrolho. A `tremorLuneta` 0,15 continua. Medido no Play: −24,26° → −22,21° no tiro e de volta a
  −24,26° em ~0,7 s; ao voltar a mirar a mira está no ponto de antes. A luneta sai logo no tiro (o `atraso` do
  ferrolho é só do som/animação), então o pulo aparece junto com o zoom saindo.

## Zona segura em combate, lista de abates colorida e pente por raridade (04/12/2026, sessão de armas, testado no Play)
- "Jogador em combate não pode entrar em área protegida, aparece um aviso": `ZonasSeguras.lua` cria
  `workspace.BarreirasZonaSegura` (1 peça invisível por zona, sem colisão/CanQuery). O cliente em combate
  (`EmCombateAte`) liga a colisão SÓ PARA ELE das zonas onde não está (Combate.lua, 10x/s) e mostra a parede
  vermelha (ForceField) a menos de `distanciaVer`; a pé e de carro. Perto da borda o servidor avisa "⚔ Você está em
  combate: saia do PvP para entrar em <zona> (Xs)". Se entrar mesmo assim (lag/exploit) volta para o último ponto fora.
  Quem já estava dentro não é tirado e sai livre. Números em `Config.ZonasSeguras.combate`.
- Lista de abates: o nome da arma (não muda) sai na cor da raridade da arma na mão de quem matou (remote `Abate`
  com 4º argumento `raridade`): comum verde, raro azul, épico roxo, lendário DOURADO (`corAbate` no lendário; o
  resto do jogo continua laranja). Granada, molotov e soco ficam cinza.
- Pente por raridade (vale para todas as armas de fogo): `Config.penteComRaridade(base, r)` = base + 10% da base
  (mínimo 1) por nível (`pentePassos` 0/1/2/3) + `penteExtra` 1 na lendária. AK 30/33/36/40, Glock 12/13/14/16,
  pente de 10 → 10/11/12/14. Aplicado em `Armas.criarArma` no atributo "Pente" (por cima do pente estendido).

## Lugares que dá para entrar, com caixas e baús (04/12/2026, sessão de armas)
- Pedido do Felipe: "casas ou lugares que dê pra entrar e tenha baús ou coisas para lootear; todas essas caixas têm que
  dar chance de vir chave para abrir cofre 1%".
- `ServerStorage/LugaresAbertos.lua` + `Config.LugaresAbertos` (`quantidade`, `ordem` dos tipos): **30 das 332 casas**
  desde a cidade maior (eram 12 das ~100; pedido "a cidade cresceu, mais lugares para lootear") do
  bairro (CasasEUA) viram lugares abertos NO MESMO LOTE (o mapa, as ruas e o gerador não mudam). `CasasEUA.montar`
  chama `LugaresAbertos.escolher` (sempre as mesmas: começa na casa mais perto do centro e vai pegando a mais longe das já
  escolhidas, então ficam espalhadas, quase todas na beira da cidade) e `LugaresAbertos.montar` no lugar da casa.
  Tipos, montados por código: **Casa abandonada** (janelas tapadas com tábuas, porta da frente e dos fundos, 2 cômodos,
  sofá, mesa, colchão, lixo, lâmpada, pichação) · **Depósito** (galpão de metal, portão de enrolar meio aberto,
  prateleiras com caixas de papelão, pallets) · **Oficina** ("AUTO MECÂNICA", 2 portões, elevador, pneus, bancada) ·
  **Trailer** (em cima de blocos, degraus, cama, pia; tambor com fogo no quintal). A porta fica no x do caminho do jardim.
- Cada um: Model em `workspace.LugaresAbertos` (`<Tipo>_<nº da casa>`) com `Piso` invisível no chão, `Visual`
  (paredes/chão/teto), `Moveis`, `Quintal`, atributo `TipoSaque` e tag **"LugarSaque"**. O `Saque.lua` escuta a tag e
  põe as caixas/baús de `Config.Caixas.tipos[tipo]` (itens próprios: ~18 itens novos em `Config.Itens`, ordem 118–135).
  Teto de dentro sempre acima de 8 studs do chão de fora (o Saque acha o chão com um raio que começa 8 acima do Piso).
  Lugar do jogo com teto mais baixo: `Config.Caixas.lugares[x].alturaRaio` (Posto = 5; a loja do posto ficou com teto a
  5,7 e o raio batia no telhado — às vezes o baú e o cofre não nasciam). Cofre sem lugar agora avisa na Saída.
  Distribuição dos 30 (simulada com a CASAS_EUA): de 281 a 943 studs do centro, em todos os bairros de fora, menor distância entre dois 210;
  13 casas abandonadas, 7 trailers, 5 depósitos, 5 oficinas.
- **Chave de cofre 1%**: o sorteio (`Config.Caixas.chanceChave`) fica no `revirar` do Saque.lua, que é usado por TODA
  caixa e baú (lugares do jogo e lugares abertos). O cartão do E agora mostra "Caixa · 🔑 1%" / "Baú · 🔑 1%".

## Montanhas na borda, peixaria de verdade, vitrine da concessionária (04/12/2026, testado no Play)
- Pedido do Felipe: "umas montanhas... que não fique essa borda sem nada, está muito feio um quadradão flutuante".
  `ferramentas/studio/montanhas.lua` (rodar no execute_luau, EDIÇÃO, e salvar o lugar: o Terreno fica no .rbxlx):
  anel de Terreno de 360 studs em volta do chão da cidade (±452) e do Bairro Nobre (x 452..720, z -320..320).
  Começa rente ao chão, sobe em morros de grama e vira montanha de pedra/ardósia com neve acima de ~215.
  Só escreve colunas FORA do chão do jogo (lago e resto do Terreno ficam). `FAIXA = {a, b}` roda só alguns blocos
  (1..56). Feito: 48 blocos, 116 mil colunas, ~2 s. A grama do Terreno tem a cor do `workspace.Chao`.
- Pedido: "modelo de pesqueiro no lugar da peixaria do Seu Bené que está um quadradão". Molde
  `ServerStorage.PrediosNovos.Predio_Peixaria` (Freds Fishing, Creator Store 7950355552; sem scripts, letreiro
  em inglês e porta de vidro baixa tirados; frente = −Z, pivô embaixo no meio). `Pesqueiro.peixariaModelo` monta
  com `Config.Pesqueiro.peixaria` (pos = meio da frente, escala 0,6, virada para a avenida x = −200) e põe letreiros
  em português ("🐟 PEIXARIA DO SEU BENÉ", "🎣 VARAS", "ISCAS"), balcão, isopores, ExpositorVaras na ala das varas,
  caminho até a calçada e uma peça invisível "Fachada" (o NPCs.lua usa ela para pôr o Seu Bené ATRÁS do balcão).
  Sem o molde volta à peixaria antiga de blocos.
- Placa "🎣 PESQUEIRO · LAGO": os postes tampavam o nome; agora ficam fora do painel.
- Outdoors.lua não põe outdoor na área do pesqueiro (a peixaria é montada depois e ficava atrás de um).
- Concessionária: `Config.Concessionaria.vitrinePos` = { x, z, giro } de cada carro da vitrine no espaço do lote
  (vidro em x = 14,3, porta em z 9..12). Antes a moto saía 1,3 stud para fora do vidro.

## Golpes e sons das armas brancas (04/12/2026, sessão de armas, testado no Play)
- Pedido do Felipe: "armas brancas precisam fazer barulho e a animação de golpe parecida com a da vida real... reveja cada uma".
- `Config.GolpesBrancos` + `ReplicatedStorage/GolpeBranco.lua` (chamado no fim de `Poses.aplicar`, servidor e clientes).
  O golpe é desenhado pelo CAMINHO DA ARMA: cada quadro diz onde fica o cabo (`mao`, em "braços" a partir do ombro
  direito, no espaço do tronco) e para onde a ponta aponta (`ponta`; `braco` = para onde vão os nós dos dedos), mais
  `tronco` (giro), `inclinar` e `esq` (mão esquerda no cabo, em comprimentos da arma). O braço vai até lá por IK
  (`PoseArma.posicionarBraco`). Cada arma tem `golpe` (estilo) e `acerto` ("lamina"/"contundente") no `Config.Armas`.
  Estilos (com pesquisa de técnica real): **faca** (estocada curta / corte), **umaMao** (diagonal de cima / de lado:
  cano, martelo, pé de cabra, machadinha, machete...), **taco** (pá e taco: armado atrás do ombro, giro na horizontal),
  **pesado** (marreta e machados: por cima da cabeça / de lado, duas mãos, a de trás desliza no cabo), **lanca**
  (estocada com as duas mãos), **katana** (kesa-giri descendo na diagonal / subindo). Os golpes alternam a cada clique
  (atributo `GolpeVar`, o cliente manda no `Socar:FireServer(var)`).
- **Dano só no impacto**: o servidor (`socar` em Armas.lua) espera `GolpeBranco.tempos(info, var)` e confere de novo
  (vivo, mesma arma). Medido nos bonecos: faca ~0,2 s, katana ~0,3, lança/taco ~0,4, marreta ~0,7 depois do clique.
- **Fio da lâmina**: armas "lamina" giram o pulso durante o golpe para o fio ir na frente (`fioDaArma` acha a espessura
  da lâmina pela maior peça do `Modelo`; o lado do fio = onde está a cabeça do machado). Antes os machados batiam de chapa.
- Braço nunca "estica": se a mão não alcança, a esquerda desliza pelo cabo e, em último caso, solta um pouco dele
  (`noAlcance`). Conferido nas 21 armas, quadro a quadro.
- **Sons** (`Config.GolpesBrancos.vento` por peso: leve/medio/medioLamina/pesado, no cliente logo antes do impacto —
  `Socos.lua ventoBranco`; `acerto.lamina`/`acerto.contundente` no servidor, no corpo de quem apanhou). Créditos em CREDITOS.md.
- Teste/print: atributo `GolpeCongelar` (0..1) no personagem trava o golpe naquele momento; `GolpeVar` escolhe a variante.
  Para testar dano pelo MCP: `hum.AutoRotate = false` e forçar o CFrame do HRP num RenderStep (a câmera vira o boneco).
- **Revisão arma por arma (07/12/2026, pedido do Felipe, testado no Play)**: `inverter = true` em Faca de cozinha, Pá,
  Cassetete e Machete (o cabo ficava na ponta de cima); **`giroEixo`** novo (graus em volta do cabo, em
  `montarDoModelo3D`): Machadinha −90 e Machadinha tática +90 (a lâmina ficava de lado); **`fioInvertido`** novo no
  `fioDaArma` (malha de peça única: o centro fica no cabo e o lado do fio sai errado): Machado de bombeiro. Conferido
  medindo por raio de que lado está a lâmina larga e se ela vai NA FRENTE do movimento até o impacto (as 3 batem com o fio).
  Repouso do estilo `taco` (taco e pá) baixo e à direita (antes o cabo cruzava o rosto); `info.repouso` na arma passa
  por cima do estilo. Tamanhos: faca de cozinha 1,7, adaga 1,25, kunai 1,15, faca de combate 1,35, taco 2,4.
  Brancas mais lentas e com menos dano (ex.: Katana 22 a cada 0,75 s, Marreta 26 / 1,45 s); armas de fogo −8%.
  MP5 e Sniper seguram mais baixo na 3ª pessoa (`lado = { giro, cabo }` na arma). **Estilingue**: na 1ª pessoa o
  tamanho é medido pelo maior lado (`vistaMedida = "maior"`, o "Y" é fino para a frente e a escala batia no máximo)
  e o tiro é uma pedrinha voando com rastro cinza (`rastroPedra`, `pedraVoando` no ArmasCliente) em vez do traço de bala.
- Preços de `Config.Visual` acima de $20 mil comprimidos (`20000 × (p/20000)^0,6`): relógio de $650 mil → $160 mil,
  grillz de diamante $900 mil → $195 mil; até $20 mil não mudou.
- Depois (07/12, "diminui preço de todas as roupas uns 50%"): tudo da LOJA DE ROUPAS pela metade (camisas, calças,
  blusas, calças 3D, casacos, chapéus, bandanas; arredondado a $50). Joias e tatuagens não mudaram nessa vez.

## Física de jogo dos carros: suspensão por raio (04/12/2026, testado no Play)
- Pedido do Felipe: "qualquer relevo ele acaba empacando... precisa se comportar mais como um carro de jogo".
  SUBSTITUI a física das seções "Veículos" e "Carros realistas" (rodas cilíndricas com HingeConstraint, servo/attachment
  da direção, SINAL_MOTOR/SINAL_DIRECAO e o "pulinho" de meio-fio do VeiculosCliente — tudo isso saiu).
- Do jeito que os jogos de carro do Roblox fazem (suspensão por raio, DevForum): **não há roda física**. Cada `RodaN`
  é uma peça invisível sem colisão presa no chassi por um Motor6D "Eixo" (atributos Raio/Frente; a roda do modelo vai
  soldada nela). O casco de colisão fica a `raio × 1,05` do chão.
- `VeiculosCliente.passo` (PreSimulation) roda no cliente cujo UserId está no atributo **"Simulador"** do modelo (o
  servidor põe = dono da rede: o dono, ou quem está dirigindo). Por roda, `workspace:Spherecast` (esfera 0,7 × raio,
  saindo 1 raio ACIMA do topo da mola — se nascer dentro do asfalto o Spherecast não vê o chão e o carro fica preso no
  casco) → mola + amortecedor em `VectorForce "Suspensao"` e `Torque "SuspensaoGiro"` do chassi. Motor, freio, aderência
  lateral e giro de curva mudam a velocidade DIRETO (AssemblyLinearVelocity / AngularVelocity), estável a qualquer FPS.
  Ladeira: cancela `subida` (85%) da gravidade no sentido do carro (sobe morro de ~45° e não desce sozinho parado).
  Curva = modelo de bicicleta pelo atributo `EntreEixos`, limitada de `giroMax` (devagar) a `giroMaxRapido` (na máxima).
  O AlignOrientation do chassi mira a normal do chão (no ar, o céu). Todos os clientes animam as rodas dos carros a até
  `distanciaVisual` (Transform do Eixo: sobe/desce com a mola, vira, gira).
- Números em **`Config.Direcao`** (curso, apoio, amortecer, forcaMax, aderencia, freio, solto, subida, giroMax, ...);
  velocidade/aceleração/ré/direção de cada veículo continuam em `Config.Veiculos`.
- `Veiculos.lua` (servidor) não dirige mais nada: o `dirigir` só guarda o veículo que caiu do mapa.
- Testado: Sedã Velho 0 → 56 em ~4 s, curvas dos dois lados a 50, passou por cima do canteiro e subiu/desceu calçada
  devagar; hipercarro a 124 com curva suave; morro das montanhas até ~45°; moto, bicicleta e hipercarro ficam em pé e no
  nível certo parados. Para testar pelo MCP: `banco.ThrottleFloat/SteerFloat` escritos a cada PreSimulation no Client.
  NÃO testado: 2 jogadores (um vendo o carro do outro), passageiro trocando o dono da rede no meio da corrida.

## Atirar pilotando e 1ª pessoa dirigindo (04/12/2026, sessão de armas, testado no Play)
- Pedidos do Felipe: "mirar em 3ª pessoa pilotando a moto e que dê pra atirar" e "dirigir em primeira pessoa na moto
  e no carro".
- **Atirar pilotando** (`Config.TiroVeiculo`, só `tipos` moto e bike; no carro NÃO atira — cliente e servidor recusam):
  a barra de armas continua na moto (BarraArmas), com arma de fogo na mão a mira aparece e a câmera (Camera.lua,
  ramo de direção) fica atrás do ombro direito (`distancia`/`lado`/`altura`), sem voltar sozinha para trás do veículo;
  botão direito = mira (VistaArma deixa `Mirando` pilotando) → `distanciaMirando`/`ladoMirando` + zoom da arma.
  Minha etiqueta de nome some nesse modo (ficava em cima da mira). `Camera.armadoNoVeiculo()`.
- Tiro: o raio ignora o próprio veículo (`ignorarNoTiro` no ArmasCliente; `veiculo` no Disparar e no
  `conferirAlegado` do Armas.lua); a origem do tiro aceita folga a mais = velocidade do banco × `folgaOrigem`.
- Pose (`PoseArma.aplicarVeiculo`, chamada pelo Poses depois da pose de pilotar): cintura gira `giroCintura` da mira
  (até `cinturaMax`), braço direito esticado apontando a arma (uma mão), esquerdo no guidão. A mira para os lados vai
  no remote `Mirar(pitch, yaw)` → atributo `MiraYaw` (relativo ao HumanoidRootPart).
- **1ª pessoa dirigindo** (`Config.DirigirPrimeiraPessoa`): dentro do veículo o V e a rodinha trocam
  `primeiraDirigindo` (separado da câmera de andar: o veículo sempre começa em 3ª pessoa). Câmera nos olhos, mouse
  olha até `olharMax` para os lados e volta para a frente depois de `voltar` s; só a cabeça e os acessórios somem.
- Testado no Play: Glock e AK atirando da moto parada (acertou o boneco, "EM COMBATE"), 1ª pessoa na moto com a Glock;
  o Felipe pilotou e atirou de AK nos bonecos. Não testado: 1ª pessoa no carro, 2 jogadores (MiraYaw do outro).

## Sons dos veículos (05/12/2026, testado no Play)
- Pedido do Felipe: "moto e carro estão sem som, sons genéricos por enquanto, individual para cada carro e moto".
- `Cliente/SonsVeiculos.lua` + `Config.SonsVeiculos` (um som de motor por veículo em `veiculos[id]`: `motor`, `volume`,
  `tom = {parado, máximo}`, `marchas`, `partida`, `tomBuzina`; bicicletas usam `pedal`). Cada cliente toca no `Chassi` de
  todo veículo de `workspace.Veiculos` a até `distancia`: motor em loop com o tom pela rotação (marchas simuladas pela
  velocidade, cai na troca), volume sobe acelerando, partida ao sentar no `Banco`, pneu cantando de lado (só carro).
- **Buzina = H dirigindo** (sentado os utilitários não funcionam, então o H da bandagem não briga): `Veiculo("buzina")` →
  servidor confere o banco e a espera → remote `Buzina` para todos. Moto = buzina fina, bicicleta = buzina bem aguda (provisória).
- Sons grátis da Creator Store escolhidos pelo nome (motores gravados numa rotação fixa, ex. "s55_eng_accel_6220").
  Os 26 conferidos carregando no Studio. As buzinas gravadas têm ~5 s: cada toque é cortado em `duracaoBuzina` (0,8 s).
- Testado (Muscle 67 e Bicicleta): partida ao sentar, marcha lenta, tom subindo 0,55 → 1,4 com quedas nas trocas de
  marcha, volume maior acelerando, pneu cantando de lado, buzina/campainha pelo servidor, pedal só andando.
  Falta ajustar `tom`/`volume` de ouvido (pedir ao Felipe).
- CUIDADO ao testar pelo MCP: escrever `banco.ThrottleFloat` no Client (mesmo em RenderStepped + PreSimulation) NÃO fez
  o carro andar neste teste (o controle do VehicleSeat parece sobrescrever); para testar o som, mova o carro pondo
  `Chassi.AssemblyLinearVelocity` a cada PreSimulation.


## Convidar amigos / código de amigo (05/12/2026, testado no Play)
- `Sistemas/Indicacoes.lua` + `Config.Indicacoes` + app 🤝 Convidar: quem usa o código de um amigo ganha `bonus` ($1.000)
  no banco e quem indicou também (mesmo offline; até `maxPorDia` 5 por dia e `maxTotal` 50 na vida).
- Pedido do Felipe: "se você não utilizou o código ainda fica liberado até usar". `nivelMaximo`, `diasNovato` e
  `idadeContaMinima` = 0 (sem limite): QUALQUER jogador usa, 1 código na vida, não vale o próprio.
- O Studio estava com o Indicacoes.lua antigo (checava o nível sem o "0 = sem limite") e barrava todo mundo com
  "Só para quem está começando (até o nível 0)". Corrigido no Studio; testado com personagem nível 80 (passa).
- Achado na conferência src × Studio: Inventario, LojaRobux, Utilitarios, SonsJogo e UtilitariosCliente também diferem
  (trabalho de outras sessões; não mexi).

## Celular: HUD menor, botão ATIRAR e controles de toque (05/12/2026, testado no simulador de celular)
- Felipe: "coloca o botão de atirar no celular" e "melhorias para o celular em questão de jogabilidade... o mobile vai
  ser o dispositivo mais usado" (~75% dos jogadores do Roblox). Base: `entregas/RevisaoCelular/RELATORIO.md` (Prioridade 1).
- **Tela de toque** = `UI.toque()` (`UserInputService.PreferredInput == Touch`; o simulador do Studio também dá Touch,
  mas lá TouchEnabled/MouseEnabled/KeyboardEnabled são todos true — não use esses).
- **HUD encolhe**: `UI.criarTela` põe um UIScale "EscalaCelular" no JogoHUD = `UI.escalaHUD()` (altura da tela ÷
  `Config.Toque.alturaReferencia` 545, mínimo `escalaMinima` 0,62; PC = 1). Janelas que se ajustam sozinhas (UI.janela,
  celular, menu) usam `UI.tamanhoTela()` (tela em "pixels do HUD", sem a barra do Roblox) para não encolher duas vezes.
  Celular aberto ocupa a altura toda no toque. Minimapa no toque: `Config.Toque.minimapa` 150 e encostado na borda
  (`UI.minimapa()`); 📷 vira botãozinho "📷 1ª/3ª" ao lado do canto de baixo do minimapa. Barras de vida vão para baixo
  do painel de dinheiro (o canto de baixo à esquerda é do direcional); barra de armas em x = 40%; DEV ao lado do
  painel; dicas de teclado somem (HUD e Guia mostram "👆 CONTROLES").
- **`Cliente/ControlesToque.lua`** (tela própria, NÃO encolhe): botões num arco em volta do pulo do Roblox, posição e
  tamanho em "pulos" (`Config.Toque.botoes`). AÇÃO (vermelho, o maior): arma de fogo = ATIRAR com o desenho da pistola
  (o emoji 🔫 do Roblox é pistola d'água) e a munição "30/90" (o painel de munição do HUD some no toque); arma branca 🔪;
  mãos vazias 👊 (repete `Socos.socar`). Segurar = `tool:Activate()`/`Deactivate()` (mesmo caminho do clique);
  ARRASTAR o dedo nele gira a câmera (`Camera.girarToque`, `Config.Toque.sensibilidade`). 🎯 (`VistaArma.alternarMiraToque`)
  e 🔄 só com arma de fogo; 🏃 (`Movimento.alternarCorrida`), 🤸, 🧎. Somem com janela aberta, morto ou sentado (na moto
  armado ficam AÇÃO e 🎯). Janela aberta no toque também desliga o direcional/pulo do Roblox (`GuiService.TouchControlsEnabled`).
  Os botões antigos de Movimento/Socos/ArmasCliente/VistaArma (que ficavam um em cima do outro e atrás do minimapa) saíram.
- Testado no Play com o simulador (Galaxy A16): de dia e de noite (`Ambiente.definirHora(22.5)`), AK segurando o AÇÃO =
  16 tiros, arrastando girou 14°; celular aberto sem o pulo por cima; 3ª pessoa; menu inicial igual. Nenhum erro na Saída.
- Testar pelo MCP com o simulador: o clique do `user_mouse_input` chega com o X escalado (x da GUI ÷ ~0,92 no A16):
  confira com um `UserInputService.InputBegan` temporário. Ligar: `StudioDeviceSimulatorService:SetDeviceAsync("samsung_galaxy_a16")`
  no modo Edição ANTES do Play; desligar com `StopSimulationAsync()`.
- Falta (RELATORIO): telas da loja/celular por dentro com letra ≥14 e botões ≥44 px; desempenho (sombras das luzes,
  postes, StreamingEnabled); botões 🔒/🌈 dirigindo; testar num celular de verdade depois de publicar.

## Jogo mais leve (05/12/2026, testado no simulador de celular)
- Pedido do Felipe: "deixar o jogo leve" (a maioria joga no celular). Medido no Play: 59 mil peças, 946 luzes (164 com
  sombra), 678 fios (Beam), 347 letreiros; de noite ~600 luzes acesas na cidade inteira. `Config.Desempenho`.
- `ServerScriptService/Desempenho.server.lua`: nenhuma luz faz sombra (`sombrasLuzes = false`; o sol continua).
- `Cliente/Desempenho.lua`: toda luz presa numa peça ANCORADA (cidade, lugares do jogo, casas) só fica acesa a até
  `raioLuzes` (200) da câmera; as de poste (tag **"LuzNoite"**, posta no RuasReais e no Imoveis) seguem também o horário;
  as outras acompanham o que o servidor fizer (sinal de Enabled). Luz de arma/carro/boneco não entra. Fios das pastas
  `pastas` só até `raioFios` (240). **Modo leve** (`Desempenho.leve()` = tela de toque ou "Qualidade gráfica" ≤ 4):
  sem Bloom e letreiros (SurfaceGui) só até `distanciaLetreiros` (260).
- Testado às 22h30 no Galaxy A16: 0 sombras, 84 luzes acesas e nenhuma a mais de 200 studs, Bloom desligado,
  325/325 letreiros limitados, sem erro na Saída.
- Não feito (propostas): StreamingEnabled (arriscado: muitos scripts do cliente esperam o mapa inteiro; usar modo
  Persistent nos lugares do jogo), diminuir a loja do posto (2.780 peças), testar num celular de verdade.

## HUD do celular mais limpo (05/12/2026, testado no simulador de celular)
- Pedido do Felipe: "tem muita informação na tela no mobile, precisa melhorar aquela hud". Só muda na tela de toque
  (`UI.toque()`); no PC fica tudo igual.
- Painel de dinheiro e barras com `Config.Toque.larguraPainel` (200): sem a linha da missão (está no app Missões), sujo
  só com o valor (sem "/ limite"); barras de colete e capacete SOMEM quando estão zeradas e as barras ficam mais juntas
  (`arrumarBarras` no HUD.lua: o painel encolhe sozinho).
- Pílula do bairro (TerritoriosCliente): só a linha de cima (bairro e dono), 250×26; o aviso grande ao entrar num
  bairro com letra menor. Minimapa sem a linha "GPS: marque no app Mapa" (o 📍 continua quando há destino).
  Ícone do celular sem a palavra "toque" embaixo.
- Conferido no Galaxy A16: painel de ~124×86 px e barras de ~124×40 px (antes ocupavam quase 1/3 da altura);
  colete aparece quando ganha 50 pontos; de noite legível; sem erro na Saída.

## Clarão do tiro e cápsulas no chão (05/12/2026, sessão de armas, testado no Play)
- Pedido do Felipe: "melhora o brilho que sai da arma quando atira e cria as cápsulas dos tiros saindo, igual na vida
  real, fica no chão alguns segundos". `Cliente/EfeitosTiro.lua` + `Config.EfeitosTiro`, chamado pela VistaArma
  (o meu tiro e o dos outros). Tudo SÓ NO CLIENTE.
- **Clarão**: bola quente + estrela de `petalas` pontas (gira a cada tiro) + chama para a frente, ~0,05 s; PointLight
  SEM sombra que dura `luz.duracao`; faíscas e uma baforada de fumaça por um Attachment REAPROVEITADO no Terrain
  (ParticleEmitter:Emit). Mirando fica `mirando` × menor; 1ª pessoa mirando sem fumaça. `semClarao` (estilingue) não solta.
- **Cápsulas**: Part cilindro ancorada, sem colisão/CanQuery/física; o script faz a queda (workspace.Gravity), até
  `quiques` quiques por raio (ignora os personagens) e deita no chão; `tempoChao` 6 s + `sumir` 1 s. Limites: `maximo`
  40 na tela (modo leve = metade, via `Desempenho.leve()`), `porAtirador` 15, dos outros só a até `distanciaOutros`.
  Sai junto com a velocidade de quem atira. AWP: a cápsula só sai no ferrolho (atraso + 35% do tempo).
  `semCapsula` no Revólver .38 e no Cano Serrado (não ejetam ao atirar), além do estilingue. Escopeta = cartucho vermelho.
- Testado: rajada de 12 tiros da AK = 12 cápsulas deitadas no chão ~3 studs à direita, somem em ~7 s; AWP soltou a
  cápsula ~0,6 s depois do tiro; print do clarão congelado; sem erro na Saída. Não testado: 2 jogadores, celular.

## Ícones dos itens e navegação do celular (05/12/2026, testado no Play e no simulador de celular)
- Pedido do Felipe: "melhora os ícones dos itens do inventário, pode refazer todos; revise a navegação dos apps do
  celular; quero uma rede social dentro do jogo (invente um nome): foto em 3ª ou 1ª pessoa, postar com legenda, seguir
  outros players (mundial, não só no servidor)".
- **Ícones dos itens**: `ferramentas/assets/icones_itens.py` (lista ITENS = id, desenho do game-icons.net, cor; 159
  entradas: todas as armas, munições, utilitários, peixes, roubados, contrabando, ferramentas, acessórios, Colete, Capacete
  (as células 154–158 da folha eram do Flagra e ficaram sem uso)) baixa os PNG, monta a folha
  `entregas/IconesItens.png` (16 colunas × 64 px) e GERA `ReplicatedStorage/IconesItens.lua`
  (`FOLHA = rbxassetid://85998017578824`, `IconesItens.aplicar(img, id)`). Item novo: põe na lista, roda
  `python -I -X utf8 ferramentas/assets/icones_itens.py <pasta de trabalho>`, sobe a folha (upload_image) e troca o FOLHA
  no script. GradeItens (Mochila e saque no chão) e LojaUI usam o ícone; sem ícone volta à foto 3D/emoji. Créditos no CREDITOS.md.
- **Navegação do celular** (InventarioUI): no toque os botões das linhas ficam 92×40 e o X/voltar maiores; deslizar o
  dedo para a direita dentro de um app volta (TouchSwipe), Backspace no PC também; tocar fora do celular fecha (`foraCelular`).
  App com `iconeItem` usa o desenho da folha de itens (grade e cabeçalho).
- **📸 Flagra (rede social) foi REMOVIDO** (Felipe, 07/12/2026: "Tira esse app flagra do jogo e de qualquer dados
  interno"): saíram Config.Flagra, remotes Flagra/FlagraAviso, Sistemas/Flagra.lua, Cliente/Flagra.lua, Cliente/FotoCena.lua,
  Visual.escolhaDe/modeloDe, o atributo Fotografando e o app do celular. Os DataStore/MemoryStore dele nunca chegaram a
  existir (o jogo não foi publicado). Testar pelo MCP sem clicar no JOGAR: `EscolherTime:FireServer()` e
  `workspace.CurrentCamera.CameraType = Custom` num `task.delay`.

## Pronto para lançar: salvamento, antitrapaça, carregamento e tutorial (05/12/2026, testado no Play)
- Pedido do Felipe: "quero lançar o jogo... banco de dados, tudo para funcionar 100% online, testes de segurança
  contra cheaters" + "não precisa estar 100%, mas jogável e com tudo que é necessário, desde compra com Robux".
  Depois: "tela de carregamento", "documento pedindo imagens para o GPT para a página do jogo" e "tutorial bem
  detalhado... no início fazer uns trabalhos, umas missões".
- **Salvamento** (`Servicos/Dados.lua`, mesma chave "jogador_<id>" e mesmo formato — saves antigos carregam):
  trava de sessão `_sessao = {job = JobId, em}` gravada com UpdateAsync ao entrar (outro servidor com a trava há
  menos de 180 s = espera 6 s e tenta de novo, até 6 vezes); erro da Roblox = tenta de novo com espera crescente;
  publicado e não carregou = `Kick` "nada foi perdido" (Studio sem API = só memória, como antes). Só grava quem
  carregou E foi liberado (`Dados.liberar`, chamado no FIM do `aoEntrar` do Times, depois de todos os módulos
  carregarem; põe o atributo **DadosProntos**). `Dados.salvar` junta pedidos (1 gravação a cada 7 s);
  `Dados.salvarAgora(player): boolean` grava já. Gravar confere que a trava ainda é nossa (senão para de gravar).
  Ao sair: o pacote é montado ANTES de qualquer espera e a trava é solta; BindToClose salva todos em paralelo.
  Autosave 60 s. `Dados._usarStore(falso)` troca o DataStore (testes). O `EscolherTime` espera DadosProntos.
  Testado com DataStore falso (cópia do módulo): espera o outro servidor soltar, grava, aguenta 2 falhas, e não grava
  por cima quando outro servidor pegou o jogador.
- **LojaRobux**: carregar tenta 5 vezes; falhou = `d.falhou` (não grava, não vende, não entrega compra, não tira
  exclusivos; tenta carregar de novo a cada 30 s). `processarRecibo` espera DadosProntos, aplica 1 vez (recibo na
  memória) e só responde PurchaseGranted depois de `Dados.salvarAgora` E `salvar` da loja darem certo
  (senão NotProcessedYet: a Roblox chama de novo). BindToClose da loja. **Faccoes**: se não deu para conferir a
  facção no DataStore, o save continua com ela (`pendente`).
- **Remotes protegidos** (`Servicos/Remotes.lua`): `Remotes.X` agora é um "procurador" (FireClient, FireAllClients,
  OnServerEvent:Connect, OnServerInvoke continuam iguais; `.Instancia` = o remote de verdade). Todo pedido do cliente
  passa por limite por jogador/canal (balde de fichas: `LIMITES`, padrão eventos 15/s pico 30, funções 6/s pico 20;
  Disparar 30/s), tamanho (texto até 8.000, 4.000 valores, 8 níveis, sem NaN/infinito) e pcall nas funções.
  Ignorado → função devolve false, "Muitos pedidos. Espere um pouco."; 600 ignorados em 60 s = Kick (fora do Studio).
  Testado: 200 Guarda seguidos (aviso na Saída), 40 Ranking de uma vez = 20 passam e 20 barrados.
- **Antitrapaça de movimento** (`Servicos/AntiCheat.lua` + `Config.AntiCheat`, no Main depois do Dados): a cada 0,5 s
  confere velocidade na horizontal (>60 studs/s 2 vezes), teleporte (>140 de uma vez), subida (>30) e voo (no ar sem
  cair por 3,5 s) → PUXA DE VOLTA (não expulsa). Não confere sentado/dirigindo, morto, nascendo, descendo do carro.
  **Teleporte feito pelo servidor precisa de `AntiCheat.liberar(player, s)`** (já em LimitesMapa, Imoveis/nascer em
  casa, ZonasSeguras, explosão da granada). Testado: teleporte de cliente e voo lento puxados; andar, correr,
  MoveTo e trabalhar não puxam.
- **Eventos** (`Servicos/Eventos.lua`): `Eventos.disparar(player, nome, qtd)` / `Eventos.ouvir(f)`. Tudo do
  `Missoes.registrar` passa por ele, mais "tiro" (cada tiro válido no Disparar do Armas.lua; os bonecos de treino
  foram apagados em 08/12/2026) e "caixa" (Saque.revirar).
- **Tela de carregamento** (`src/ReplicatedFirst/TelaCarregamento.client.lua`, novo no default.project.json):
  some quando game:IsLoaded + `workspace.CidadeGerada` + a TelaInicial do menu existem (máx. 35 s, mín. 3 s);
  nome pt/en, barra por etapas, prédios em silhueta, dicas trocando a cada 5 s. Sem Config (ainda não chegou).
- **Tutorial guiado** (`Config.Tutorial`, `Sistemas/Tutorial.lua`, `Cliente/Tutorial.lua`): 12 passos — boas-vindas,
  correr, abrir o celular, ir ao posto (GPS sozinho), 2 trabalhos no posto (+$100), dinheiro limpo × sujo, ir à loja
  de armas, **Glock + 30 balas de presente** e pegar com a tecla 2, 3 acertos nos bonecos, revirar uma caixa, abrir o
  app Missões, final (+$300 e 150 XP). Só para conta nova (sem save); quem já jogava fica concluído. App 📖 Guia tem
  "Refazer" (sem prêmio nem presente: `premiado`). Cartão: PC à esquerda no meio, celular no alto no meio; "Pular
  este passo" e "Pular tutorial" (toque 2 vezes). Passo "chegar" = 12 studs da BORDA do prédio (GetBoundingBox).
  Atributos TutorialPasso (0 = desligado) / TutorialProgresso; o celular publica `CelularApp`. Salvo em Dados "Tutorial".
  Testado no Play do começo ao fim (trabalho de verdade pelas bombas, tiro com o mouse, caixa, clique no app).
- `ferramentas/verificar.py`: módulos com o mesmo nome (Tutorial do servidor e do cliente) juntam as funções.
- **Tutorial JOGÁVEL e pulável** (08/12/2026, Felipe: "tutorial escrito sem ser jogado é horrível, é melhor um
  tutorial jogável" e "se o jogador quiser pode pular o tutorial"; SUBSTITUI o "meio obrigatório" de 07/12). 11 passos,
  começa direto em "Ande e corra" (a frase de boas-vindas está no cartão); as 4 telas de texto do começo saíram e os
  passos "info" que sobraram (dinheiro limpo × sujo, final) são o cartão pequeno com botão, sem prender o boneco
  (`Config.Tutorial.telaCheia = false`; `true` volta à tela no meio com o boneco parado e leitura mínima).
  `podePular = true`: "Pular tutorial" (toque 2 vezes) para todo mundo, inclusive na 1ª vez. Na 1ª vez (atributo
  **EmTutorial**) continua: preso na ÁREA do tutorial (SpawnLadroes, Posto, Loja de armas, bonecos + `area.margem` 60;
  saiu = volta com aviso, `AntiCheat.liberar`), protegido (`Estado.protegido`, `Armas.podeDanificar`; HUD "Proteção
  (tutorial)"), "Pular este passo" só depois de `pularPassoDepois` (150 s). Pulando ou terminando ganha os 5 min
  normais de proteção (`Estado.conferirEscudo`). Testado no Play: começa no passo 1 com o cartão, pular desliga tudo.
- Entregas: `entregas/GuiaDePublicacao.md` (passo a passo para o Felipe publicar, configurações, questionário,
  criar os itens de Robux, teste, descrição pt/en) e `entregas/PedidosDeImagem_PaginaDoJogo.md` (prompts para o GPT:
  ícone, 6 miniaturas, imagens da loja, regras da Roblox).
- NÃO testado (só com o jogo publicado): DataStore de verdade, ProcessReceipt de verdade, 2 jogadores, celular real.

## Lojas de roupas, tatuagem e joias (07/12/2026, testado no Play)
- Pedido do Felipe: "roupas melhores... roupa inicial padrão e para liberar roupas melhores (loja de roupas) / fazer
  tatuagens (salão de tatuador) / loja de joias/acessórios (apenas para compra)", todas protegidas do PvP.
- **3 lojas** na Avenida Principal (fachadas que já existiam, z = 69): `LojaRoupas` "MODA JOVEM" (x −268, vendedora Duda),
  `EstudioTatuagem` "INK TATTOO" (x 468, Tatu), `LojaJoias` "OURO & PRATA" (x 296, Seu Jair). `Config.LojasVisual.lojas[x].fachada`
  aponta a loja da tabela LOJAS do MontarCidade; `Fachadas.lua` monta essa fachada com o TÉRREO ABERTO (`terreoAberto`: piso,
  vidro com porta de 7, letreiro, toldo; nome do modelo = `modelo`). **Se a cidade for regerada e a loja mudar de lugar,
  troque o `fachada` (precisa de largura ≥ 20)**: sem a fachada sai um aviso "[LojasVisual] Fachada ... não encontrada".
- `Sistemas/LojasVisual.lua` (Main, depois do NPCs; espera o atributo `CidadeMontada` do workspace): tira o modelo da
  CidadeGerada para o Workspace (zona segura/mapa acham pelo nome), mobilia (araras, manequins, provadores / cadeiras de
  tatuagem, quadros, neon / vitrines, busto, espelho), apaga árvores cuja copa entrava na loja, põe o balcão e o vendedor
  (`Config.NPCs` com `depois = true` + `NPCs.criarUm`). E "Ver itens" (alcance 10, perto do balcão) → remote `LojaVisual` →
  `Menu` no modo **"loja"** (só a aba daquela loja, preço em cada item, ✔ no que já é seu, botão COMPRAR · $X / VESTIR).
- **Compra** (`Visual` ação `"comprar"`, {loja, escolha}): só vale até `tempoLiberado` (300 s) depois de falar com o vendedor
  e a até `distancia` (40); soma o preço do que ainda não é seu SÓ nos campos daquela loja (`Config.LojasVisual.campos`),
  cobra do BANCO, grava a posse e veste (sai do avatar do Roblox). O que é comprado é para sempre: `comprados` (chaves
  "campo:id") salvo junto do Visual (Dados "Visual"); save antigo = o que já vestia vira seu. Item grátis = sem `preco`.
  👕 Estilo e a tela de entrada só deixam vestir o que é seu (item pago fica com 🔒 e o nome da loja).
- `Config.Visual` novo: blusas 3D (16, `tipo` TShirt/Shirt), calças 3D (15, Pants/Shorts), +7 casacos (puffer, couro,
  paletó...), bandanas, brincos (HatAccessory), grillz (FaceAccessory), relógios (ShouldersAccessory), tatuagens viraram lista
  própria (no lugar da camisa 2D). Roupa inicial grátis: camisas/calças 2D básicas. Preços de $1.500 (camisa 2D) a $900 mil
  (grillz de diamante). As listas que já existiam mantiveram a ORDEM (o save guarda o índice): item novo vai no FIM.
  Camadas: calça 3D Order 2, blusa 3, casaco 5. Todos os ids conferidos (`GetProductInfo`, tipo certo) e vistos em manequins
  Homem/Mulher. O "grillz de diamante" 82338340697822 era uma MÁSCARA com outro rosto e cor: trocado por 11198617641.
  Casacos abertos (puffer, couro) mostram o peito sem blusa embaixo (é o modelo).
- Ícones no mapa: folha `IconesLugares.png` = rbxassetid://105166073883988 com camiseta (15), pena com tinta (16) e colar (17).
- Testado: 3 lojas montadas sem erro, vendedores atrás do balcão, zona segura "Loja de roupas", menu da loja pelo E e pelo
  clique (COMPRAR · $4.500), sem dinheiro recusa "Você precisa de $13000 no banco", outra loja recusa "Fale com o vendedor",
  compra cobra uma vez só, joia não passa pela loja de roupas, 👕 Estilo não deixa vestir casaco não comprado, joias
  cobraram $260 mil (corrente + grillz de ouro) e apareceram no boneco. NÃO testado: salvar/carregar de verdade (DataStore),
  celular, 2 jogadores vendo a roupa nova.

## Música G-funk, becos, postos e strip malls estilo EUA (07/12/2026)
- Pedido do Felipe: "música inicial mais gangster EUA na tela de carregamento/criação de personagens, alguns becos
  estreitos onde só passa 1 carro e moto conectando ruas igual nos EUA... posto de gasolinas, lojas, dê uma repaginada".
- **Música**: `Config.MusicaMenu.id = 98844814917524` ("Golden Era G-Funk", 4 min 14 s). Começa JÁ na
  `ReplicatedFirst/TelaCarregamento` (que tem o MESMO id escrito em `MUSICA_ID`: trocou num, troque no outro), o
  `Menu.lua` reaproveita o Sound "MusicaMenu" do SoundService (atributo "Menu") e ela some ao apertar JOGAR. Se o menu
  não abrir em 25 s depois da tela de carregamento, ela some sozinha. `alternativas` = outras batidas conferidas.
- **Gerador** (`gerar_cidade.py`, bloco depois das fileiras de lojas, sorteio próprio `rng_eua` — a tabela LOJAS não muda):
  - `COMERCIOS`: lote na ESQUINA de duas ruas grandes, encostado nas duas calçadas. 4 postos (`POSTO_L/D` 80 × 66,
    nomes `NOMES_POSTO`) e 5 strip malls (104 × 70, `NOMES_STRIP`), espalhados (posto a 380+ de outro posto).
    Espaço do lote: canto junto do cruzamento, u = ao longo da rua da frente (a mais larga), v = para dentro.
  - `BECOS`: ruela de 12 studs (`MEIA_BECO` 6) logo atrás das casas de uma rua (`FUNDO_LOTE` 42), ligando as duas ruas
    que cruzam o quarteirão; até `N_BECOS`. Fica fora da faixa das casas das ruazinhas de bairro (`_ZONAS_RUAZINHA`).
    Entra no `MapaCidade.ruasBairro` (mapa do celular; o RuasReais abre a guia da calçada e tira poste da boca dele).
    `GARAGENS` (fileira de 2–4 portões de enrolar virados para o beco) só onde sobra quintal do lado SEM casas;
    `CERCAS` dos dois lados (madeira, alambrado, muro), abertas nas garagens.
  - Resultado: 4 postos, 5 strip malls, 11 becos (quase todos nas faixas de fora, entre a rua de fora e o anel),
    1 fileira de garagens, 119 trechos de cerca, 292 casas.
- **`ServerStorage/Becos.lua`**: asfalto escuro com canaleta de concreto no meio e remendos; do lado das casas latões,
  até 2 caçambas pichadas com sacos de lixo, caixas em palete, pneus, poças; postes de madeira com fios
  (`RuasReais.posteMadeira`/`RuasReais.fio`, exportados) e uma luz amarela a cada 2 (tag "LuzNoite"). Pichação com
  Font PermanentMarker em muros, cercas e portões. Tudo encostado na beira: no meio sobram ~8,5 studs.
- **`ServerStorage/ComercioEUA.lua`**:
  - Posto: chão de concreto no nível da calçada, cobertura branca com faixa e nome da bandeira, 3 ilhas × 2 bombas,
    painéis de luz embaixo (LuzNoite), placa alta de preço "REGULAR $3.xx" na esquina, gelo, calibrador, vagas, caçamba
    e a **lojinha "24/7 MART" que dá para entrar** (Model `Conveniencia_<nome>`: Piso + Visual, tag "LugarSaque",
    TipoSaque "Conveniencia" → `Config.Caixas.tipos.Conveniencia`).
  - Strip mall: estacionamento com vagas e travas, calçada, 5 lojinhas de 1 andar (letreiro aceso, toldo, vitrine
    escura com prateleiras, nomes em `LOJINHAS`), torre com o nome do centro, placa alta com os inquilinos, 2 postes de
    luz. Uma das lojinhas é a **casa de penhores aberta** (`Penhores_<nome>`, grade na vitrine, guitarras, TVs, vitrine
    de joias; TipoSaque "Penhores" → `Config.Caixas.tipos.Penhores`).
  - Carros parados = cópias (ancoradas, sem banco) dos carros de `Workspace.Posto.Visual.CarrosClientes`, se existirem.
  - Lugar com saque: cobertura, toldo e letreiros ficam FORA do `Visual` (o Saque.lua procura na caixa do Visual e só
    aceita ponto com o teto do Visual em cima). Teto a 11 do piso (o raio do chão começa 8 acima do Piso).

## Música G-funk, capas e vídeo de divulgação (07/12/2026)
- Música (Felipe: "mais gangster EUA"): `Config.MusicaMenu.id = 98844814917524` ("Golden Era G-Funk"). Começa JÁ na
  tela de carregamento (`TelaCarregamento.client.lua` tem o MESMO id em `MUSICA_ID`: trocou num, troque no outro) e o
  `Menu.lua` continua o mesmo Sound "MusicaMenu" (atributo "Menu"); se ninguém adotar em 25 s ela some.
- **Capas** em `entregas/Capas/`: `icone_pt/en.png` (512) e `miniatura_1_rua / 2_noite / 3_gangue _pt/_en.png`
  (1920×1080), título "REIS DA CIDADE"/"KINGS OF THE CITY" com coroa e "ROUBE · DOMINE · REINE". Gerador:
  `python -X utf8 ferramentas/capas/montar_capas.py <pasta de prints> <saída>` (print `icone_*` = ícone,
  `miniatura_*` = miniatura; `_d` no fim põe o título à direita).
- **Vídeo** `video_demo_pt/en.mp4` (32 s, sem som): capa → tiro na AK nos bonecos → posto (mangueira + abastecer,
  +$35) → joalheria (alarme) → carro com neon a 104 km/h → "JOGUE AGORA NO ROBLOX". Gerador:
  `python -X utf8 ferramentas/capas/montar_video.py <roteiro.txt> <saída.mp4> <pt|en> [capa.png]`
  (roteiro: `arquivo.mp4 | início | duração | LEGENDA` por linha; legenda em cima no meio).
- Como as fotos foram feitas (no Play, some ao parar): "estátua" = clone do boneco com todas as peças ancoradas
  (sem juntas) posto onde quiser; câmera própria `BindToRenderStep` Scriptable; `video_capture` do MCP grava a 15 fps.
  Arma de Uzi/Escopeta não vai junto no clone (só o Handle): copiar as peças visíveis da arma pela mão.
- Onde subir: Creator Hub > o jogo > Configurações > Ícone / Miniaturas (por idioma em Localização). O vídeo vai como
  miniatura de vídeo (a Roblox pede vídeo aprovado/conta verificada para isso).
- Cuidados: a tag "LugarSaque" só depois de o modelo estar no Workspace (o Saque.lua procura o chão com raios assim que
  a tag chega; antes disso dava "Sem espaço livre"). O RuasReais pula o poste curvo cuja BASE cai num beco (6 caíam na
  boca deles) e o gerador não põe poste das ruazinhas na boca de um beco. Texto de placa com TextScaled: para não
  quebrar a linha use espaço que não quebra (`\u{A0}`); `TextWrapped = false` deixa o texto minúsculo.
- Testado no Play (07/12/2026): 4 postos, 5 strip malls, 11 becos (~1.260 peças) e o comércio (~3.900 peças) montam sem
  erro; as 27 caixas/baús (3 em cada lojinha 24/7 e casa de penhores) nascem lá dentro; nos 11 becos sobra uma faixa
  livre de 7,6 studs de ponta a ponta (carro passa); prints do posto, da lojinha por dentro, do strip mall, do beco e
  das garagens conferidos. NÃO testado: dirigir um carro de verdade pelo beco, de noite (luzes), celular.

## Caído e finalização (07/12/2026, testado no Play)
- Pedido do Felipe: "Você fica 30 segundos caído, se ninguém te matar, você pode levantar; o inimigo precisa te finalizar
  com um golpe especial animado (esmagar a cabeça, tiro na cabeça) ou dar mais alguns tiros". `Config.Caido`.
- `Sistemas/Caido.lua` (servidor, iniciado no `Armas.iniciar` com callbacks `anunciar`/`podeDanificar` — não dá
  require no Armas): em `Armas.aplicarDano`, dano de JOGADOR que zeraria a vida de outro jogador (sem ForceField) deixa
  a vida em 1 e chama `Caido.derrubar`: atributos no personagem `Caido`, `CaidoAte`, `CaidoVida`/`CaidoVidaMax`
  (45: "vida de caído", colete não protege), solta a arma, sai do banco, ProximityPrompt **"Finalizar"** (E, 0,6 s,
  alcance 7, vermelho) no HumanoidRootPart. Laço de 0,1 s: vida presa em 1, continua "em combate" (não entra em zona
  segura), sem arma/banco; passou `tempo` (30 s) = levanta com `vidaAoLevantar` (30%) da vida.
- Mais dano de jogador num caído → `Caido.ferir` (tira da vida de caído; zerou = morre). **Morte de verdade** =
  `UltimoAtacante` + `anunciarAbate` (lista de abates + tela de morte) + `Health = 0`: o Humanoid.Died de sempre faz
  o resto (mochila no chão, XP, missões, ranking/territórios, recompensa, Kit Revanche). Queda, afogamento, molotov
  em si mesmo e morte sem atacante matam direto. Zona segura/proteção inicial: `podeDanificar` já barra.
- **Finalização** (pelo que o finalizador tem na mão): arma de fogo = `tiro` (execução, `VistaArma.tiroDeOutro` no
  impacto), arma branca = `golpe` (agacha e usa o golpe da própria arma: GolpeBranco), mãos vazias/estilingue = `pisao`
  (som + poeira). O servidor ancora a vítima (`SendoFinalizado`), põe o finalizador no lugar e escreve no personagem
  dele `Finalizando` (tipo), `FinalizandoEm`, `FinalizarAlvo` (cabeça), `FinalizarImpacto`; no impacto mata (se quem
  finaliza morreu/caiu no meio, cancela e a vítima continua caída). Lista de abates: nome da arma ou "Pisão".
- Poses (`ReplicatedStorage/Finalizacao.lua`, chamado pelo Poses.lua): caído = deitado de bruços pela junta Root,
  rastejando (braços e pernas alternando pela velocidade); finalizador = pisão (perna sobe e desce), tiro (braço por IK
  apontando para a cabeça, coice), golpe (tronco inclinado por cima do golpe da arma).
- Cliente `Cliente/FinalizacaoCliente.lua` (iniciado no `Combate.iniciar`): tela vermelha "VOCÊ ESTÁ CAÍDO" com
  contagem e barra da vida de caído, plaquinha "CAÍDO 23s" em cima dos outros, botões E desligados e sem sentar
  enquanto caído, câmera por `Camera.forcar(f)` (caído: por trás e de cima; finalização: de cinema girando, para os
  dois), efeitos do impacto para todo mundo. Movimento: caído rasteja a `velocidade` 2,6, sem pular/correr/rolar;
  Socos, ArmasCliente, Utilitarios e Itens recusam ação de quem está caído/finalizando.
- `Camera.forcar` põe `camera.Focus` 8 studs à frente: sem isso o Roblox acha que é 1ª pessoa e esconde corpo e arma.
- Testado no Play (07/12): derrubar (deita, 2,6 de velocidade, tela, E desligado), levantar em 30 s com vida 31,
  tiros a mais (45 → 25 → morte com tela de morte, Kit Revanche e lista de abates), pisão, execução com a Glock
  ("Finalizou Boneco!", "[Glock]") e golpe com a Katana num boneco de treino (fingindo ser jogador), e
  `aplicarDano` 30 + 500 = caído com vida 1. NÃO testado: 2 jogadores de verdade (ver o outro caído/finalizando),
  celular (ControlesToque não esconde os botões quando caído), print da câmera de cinema (o Studio parou de desenhar).
  Sair do jogo caído não larga a mochila (combat log, pendente).

## Revisão geral, antifarm do tutorial, recibos de Robux e câmera de capô (07/12/2026, testado no Play)
- Pedido do Felipe: "teste todas as funções do jogo e do celular... tutorial, compra de armas e carros, database,
  principalmente se a LOJA de ROBUX está protegida de hacks e se o aluguel funciona (item de 1 minuto)".
- **Loja de Robux contra hack** (testado no Play): ação inválida, argumento nil/tabela/número infinito/texto de 100 mil
  letras/tabela muito funda = "Pedido inválido." ou barrado pelo Remotes; 50 pedidos seguidos = 20 passam e 30 barrados;
  item inexistente e item exclusivo pela loja normal recusados; o cliente não consegue disparar o sinal de compra. No jogo
  publicado só o ProcessReceipt / PromptGamePassPurchaseFinished (servidor) entregam; id 0 = "Em breve".
- **Aluguel de 1 minuto** (AK Dourada, Hipercarro Dourado com o carro NA RUA, XP 2×, Bolsa, Mansão VIP): alugar 7 dias
  pela loja (modo teste) → `LojaRobux.definirAluguel(p, passe, os.time() + 60)` num Script temporário → ~1,5 min depois
  tudo saiu (arma da barra e do inventário, carro da rua e da garagem, atributos, mansão). Chamar o carro vencido = "Você
  não tem esse veículo"; morrer e renascer não devolve nada.
- **Recibos de Robux também no save principal** (Dados "RecibosLoja", `LojaRobux.carregarRecibos` chamado no Times):
  antes, se o save da loja falhasse depois do save principal e o jogador trocasse de servidor, a compra podia ser
  entregue de novo. `jaRecebido` olha os dois. (Não dá para testar no Studio sem DataStore.)
- **Tutorial sem farm** (`Tutorial.lua`): o presente (Glock + 30 balas) sai UMA vez na vida (`presente`) e o prêmio de
  cada passo só uma vez (`pago` = último passo pago); "reiniciar" só para quem já terminou. Testado: 1ª vez +$300 e
  +30 balas; 3× Refazer + pular tudo = nada a mais. Save antigo: quem já passou do presente fica com `presente = true`.
- Compras testadas: Glock, munição, colete e AWP na loja de armas; SUV na concessionária; recusa longe do balcão, sem
  dinheiro, item de outra loja, carro repetido e o Hipercarro Dourado (só Robux). Os 12 apps do celular abrem sem erro.
- **Câmera de capô** (Felipe: "visão em primeira pessoa no carro dourado está toda ruim"): os carros da Creator Store são
  só a casca (sem painel/assoalho) e nos olhos do motorista se via através deles (rodas, neon, pedaços pretos).
  Agora, na 1ª pessoa num CARRO (`Pose = "carro"` no banco), a câmera fica no meio do carro, `capoFrente` (2,5) studs à
  frente da cabeça e `capoAltura` (0,75) acima da lataria ali (medida 1 vez por carro em `Camera.lua posicaoCapo`, com
  CanQuery ligado só no cliente durante os raios), o boneco some só para quem dirige e o olhar vai até `olharMaxCarro`
  (75°). Moto e bicicleta continuam nos olhos. Conferido em print: Hipercarro Dourado, Sedã Velho, Picape e Muscle 67.

## Idiomas: português, inglês e espanhol (07/12/2026, testado no Play)
- Pedido do Felipe: "tudo em inglês e em português: nome dos lugares, ícones, botões do celular... e outras línguas
  mais jogadas". O texto do jogo continua ESCRITO EM PORTUGUÊS no código; a tradução é feita na tela, no cliente.
- `ReplicatedStorage/Traducao.lua`: `Traducao.t(texto, idioma?)`. Dicionários em `ReplicatedStorage/Idiomas/en.lua` e
  `es.lua` (chave = texto em pt), **GERADOS** por `python -I -X utf8 ferramentas/traducoes.py` a partir das planilhas
  `ferramentas/traducoes/*.tsv` (colunas pt / en / es; `\n` = quebra de linha; es vazio = usa o en). NÃO edite os .lua
  dos idiomas à mão. `python -I -X utf8 ferramentas/traducoes.py faltando` lista textos do src sem tradução.
  - Moldes: chave com `%s`/`%d`/`%.1f` vira padrão ("Nível %d de %d" → "Level %d of %d"); as partes `%s` são traduzidas
    também; `{1}{2}` no valor troca a ordem ("%s, %d de %s" → "{1}, {3} {2}"). O gerador avisa se o número de `%` não bate.
  - Procura: igual → sem maiúsculas (devolve EM MAIÚSCULAS se o original era) → moldes → pedaços entre marcas rich text →
    pedaços separados por "\n", " · ", " | ", " — " → sem emoji/símbolos nas pontas → sem o que vem antes da 1ª letra.
    Molde que não muda nada passa para o próximo. Inglês: "$1.234.567" vira "$1,234,567".
  - Nomes de pessoas (NPCs, jogadores), pichações e marcas em inglês não são traduzidos (não estão nas planilhas).
- `Cliente/Idioma.lua` (iniciado no topo do init): vigia TODO TextLabel/TextButton (`Text`) e TextBox
  (`PlaceholderText`) do PlayerGui e do workspace (letreiros, placas, etiquetas). Guarda o texto original em pt e troca
  pela tradução; quando o script muda o texto, traduz de novo; trocar de idioma retraduz tudo. Atributo `SemTraducao`
  num objeto = não traduz. Ignora as telas do Roblox (Chat, BubbleChat). **CUIDADO**: código que COMPARA o texto de um
  label (`if label.Text == "..."`) quebra em outro idioma — guarde o estado numa variável (feito no Mapa e no SaqueChaoUI).
- Idioma do jogador: atributo `Idioma` ("pt"/"en"/"es") escolhido no app 📖 Guia (seção 🌐 IDIOMA, remote `Idioma`,
  `Sistemas/IdiomaJogador.lua`, salvo em Dados "Idioma"); sem escolha = idioma do Roblox (`LocalizationService.RobloxLocaleId`):
  pt → português, es → espanhol, qualquer outro → inglês. A tela de carregamento (ReplicatedFirst) tem os 3 idiomas escritos
  nela mesma. O nome do jogo vem de `Config.NomeJogo` (o dicionário traduz "REIS DA CIDADE").
- **Texto novo no jogo**: escreva em pt como sempre e ponha a linha na planilha (06_botoes_palavras.tsv serve para tudo),
  rode o gerador e sincronize Traducao/Idiomas. No Studio, `Traducao.faltando` junta o que apareceu na tela sem tradução:
  LocalScript temporário no PlayerGui com `for s in require(game.ReplicatedStorage.Traducao).faltando do print(s) end`
  (o require do execute_luau é outra cópia). **Outro idioma** (ex.: francês): nova coluna nas planilhas + o código no
  `traducoes.py` e em `Traducao.IDIOMAS`.
- Testado no Play: HUD, tutorial, celular (12 apps), Guia trocando pt → en → es pelo botão, letreiros das lojas
  (PIZZARIA → PIZZERIA), missões "First job (0/3)", skills, tabela do comprador de contrabando. 1.602 textos.
  NÃO testado: num servidor publicado com o Roblox em inglês/espanhol de verdade, celular de verdade.

## Armas realistas, 1ª pessoa estilo CS e bolsa de grana (08/12/2026, testado no Play)
- Pedido do Felipe (últimas mudanças antes do lançamento): "melhora esses modelos de armas, ícones, mochila que cai no
  chão (para ser mais gangster)"; depois "a mão não pode atrapalhar a visão da arma, mas deve segurar na posição da vida
  real" e "armas mais pra direita parecendo viewmodel do CS e não tão pra cima".
- **Modelos**: 9 armas de fogo trocadas por modelos realistas da Creator Store (IDs em CREDITOS.md), limpos (só peças
  visuais), em `ServerStorage > Armas > Real_<Arma>` (Glock, Beretta, Revolver, Deagle, Escopeta, CanoSerrado, Uzi,
  MP5, Sniper); `Config.Armas[x].modelo = "Real_..."`, `giroModelo = 0`. AK, AK Dourada e AWP continuam como antes.
  Molde com atributo `Real = true`: cano para −Z, WorldPivot no centro da caixa e pontos marcados (Vector3 a partir do
  centro da caixa): `Pega` (onde a mão direita fecha → vai no Handle), `Cano`, `Mira`, `Apoio` (mão esquerda) → viram
  Attachments do Handle (`montarVariasPecas` em Armas.lua; escala = `comprimento` ÷ tamanho em Z, porque o pente da Uzi
  é mais comprido que a arma). **SpecialMesh com Scale desenha maior que a caixa**: a Uzi foi convertida em MeshPart
  (`AssetService:CreateMeshPartAsync`, Size = tamanho nativo × Scale) antes de marcar os pontos.
- **1ª pessoa estilo CS**: todas as armas mais à direita e mais baixas, cano apontando para o meio (pistolas
  `vista {0.62, -0.8, -1.55}`, giro `{2, 12, -5}`; fuzis/escopetas ~`{0.7, -0.78, -1.3}`, giro `{1..2, 6, -4}`; Uzi
  `{0.78, -1.0, -1.75}`). Luva menor (`Config.Mira.luvas.escala` 0,7), braço mais fino (`bracoEstilizado` 0,32/0,26) e
  o braço esquerdo vem de baixo (`bracosVista.ombroE {-0.35, -2.6, 0.2}`), sem cruzar a arma. Prints conferidos:
  Glock, Deagle, Uzi, MP5, Escopeta, AK, AWP.
- Ajustar a 1ª pessoa sem reiniciar o Play: LocalScript temporário no PlayerGui que dá `require` no Config e copia
  atributos do jogador (ex. `AjN`/`AjV`/`AjG`/`AjT`) para `Config.Armas[n].vista/vistaGiro/tamanhoVista`; re-equipar
  a arma aplica (o `_G` do execute_luau NÃO é o mesmo dos LocalScripts).
- **Bolsa de saque**: `ServerStorage > MochilaSaque` agora é um MODEL (bolsa preta com maços de dinheiro em cima,
  escala 0,85, ~3 × 1,75 × 1,6); a mochila de trilha antiga ficou como `MochilaSaque_Trilha`. `montarMochila` (Itens.lua)
  aceita Model (clona, ancora, apoia pela caixa no chão — o pivô do Model segue o PrimaryPart) e ainda aceita BasePart.
  Ícone em cima: 💰.
- **Ícones**: na Mochila do celular e no saque do chão (GradeItens) a arma usa a FOTO 3D do modelo de verdade
  (ViewportFrame) antes do desenho da folha IconesItens. A loja continua com o desenho (o cliente não tem a Tool).
- Lugar limpo: pastas de importação apagadas; varredura achou 117 scripts, todos os de `src/` (nenhum escondido).

## HUD compacto também por tamanho de tela (08/12/2026, testado no simulador de iPhone 14)
- Felipe mandou prints do emulador de celular com o HUD do PC em tamanho cheio ("não dá nem pra ver o jogo... precisa
  dar mais espaço de visão"). Causa: o HUD compacto só ligava com `PreferredInput == Touch`, e no emulador de iPhone
  do Studio o PreferredInput é **Gamepad** até o primeiro toque.
- `UI.compacto()` = tela de toque OU altura da tela < `Config.Toque.alturaCompacta` (560). Tudo que é LAYOUT usa
  `UI.compacto()` (escala do HUD, minimapa, painel/barras, barra de armas, DEV, botão da câmera, pílula do bairro,
  celular, menu, mapa); o que é CONTROLE de toque continua em `UI.toque()` (ControlesToque, texto do tutorial
  `textoToque`, munição no botão AÇÃO, Desempenho).
- Mais visão: `alturaReferencia` 545 → 680 e `escalaMinima` 0,62 → 0,5 (iPhone 14 deitado = 388 px → HUD a 0,57),
  minimapa 150 → 130. Cartão do tutorial no compacto vai para a coluna da esquerda, embaixo das barras, com 250 de
  largura (antes ficava no alto, no meio da tela). Botão 💎 LOJA da barra do Roblox encolhe junto (mínimo 0,72).
- Simulador pelo MCP: `StudioDeviceSimulatorService:SetDeviceAsync("iphone_14")` no modo Edição antes do Play;
  `StopSimulationAsync()` desliga.

## VIP novo, servidores VIP, durabilidade, caixas de armas, abas da loja, pulo e quickscope (08/12/2026, testado no Play)
SUBSTITUI o que as seções antigas da Loja de Robux dizem sobre XP em dobro e VIP.
- **XP em dobro saiu de vez** (passe XP2, aluguéis XP2_7d/30d e os boosts XP 2× 1 h / 6 h: "tirar esse xp dobrado").
  O atributo `XPBoostAte` ainda é lido no Personagem.lua, mas nada mais o liga.
- **VIP** (Felipe: "1.5 xp, 1.5 dinheiro em todas atividades", "R$ 29,90 por mês, 299,90 anual, 999,90 permanente, brinde só no
  anual, tudo em Robux"): `Config.LojaRobux.vip = { xp = 1.5, dinheiro = 1.5 }`. 500 Robux ≈ R$ 29,90 → **1 MÊS 499**,
  **1 ANO 🎁 4.999** (aluguel de 365 dias com `brinde`: AK-47 e Desert Eagle ÉPICAS, colete e capacete raros, munição e
  $500.000), **PARA SEMPRE 16.699** (game pass). Não renova sozinho. XP: `Personagem` × `vip.xp` com `PassVIP`.
  Dinheiro: `Config.ganhoVip(player, valor)` em Missões, Trabalhos, Pesca, Recompensas, cofre do banco (Assalto),
  Contrabando, Roubos e Saque (caixas e cofres). O salário de $15.000 a cada 20 min SAIU. Os kits usam "VIP" no lugar de "XP2".
  Aluguel com `rotulo` = texto do botão; o `loja_robux.py` agora lê opção de aluguel com mais campos e em várias linhas.
  Catálogo: 33 itens (6 passes + 27 produtos).
- **Servidores VIP exclusivos** (`Sistemas/ServidoresVip.lua` + `Config.ServidoresVip`; botão "🌐 SERVIDOR VIP" no cartão
  do VIP da loja 💎, ações `servidorVip`/`sairVip` do remote LojaRobux): TeleportService com `TeleportOptions.ReservedServerId`
  (GUID; o mesmo id cai no mesmo servidor; `ReserveServerAsync` está obsoleto). Os servidores VIP abertos ficam num
  MemoryStore sorted map (`mapa`, publicam a lotação a cada `intervalo` s, somem ao fechar); entra no que tem vaga
  (`folga`) ou cria outro. Quem entra sem VIP é levado para um servidor normal (`ForcePublicServer`) depois de
  `esperaConferir` s. **Só funciona com o jogo publicado** (no Studio avisa "Os servidores VIP só funcionam com o jogo publicado.").
- **Durabilidade das armas** (Felipe: "armas irem quebrando... consertar na loja... depois de alguns consertos quebra de vez";
  "devem durar um bom tempo por enquanto"): `Config.Durabilidade` (usos por categoria: pistolas 3.000, automáticas 10.000,
  escopetas 1.500, snipers 800, brancas 2.500 golpes que acertam; `maxConsertos` 3; conserto = 20% do preço, mínimo $50;
  aviso abaixo de 15%). `Config.categoriaArma/armaInquebravel/durabilidadeMax/precoConserto`. Inquebrável = `naoCai`,
  `raridadeFixa` ou sem preço (AK Dourada). Inventário: campo `uso = { [arma] = { g = gastos, c = consertos } }`
  (`Inventario.durabilidade/uso/definirUso/gastar/consertar`), cai junto na mochila do chão. Quebrada = não atira (só o
  "clic") e não bate; quebrar com 3 consertos = some ("💥 quebrou DE VEZ"). Tool: atributos Durabilidade/Consertos/Quebrada
  (`Armas.marcarDurabilidade`) → barrinha na barra de armas, "🔧 QUEBRADA", e "🔧 X%" na Mochila.
- **Loja de armas com abas** (pedido "ordem de estilo do item"): LojaUI `ABAS` = Pistolas, Automáticas, Escopetas, Snipers,
  Brancas, Caixas, Munição, Equipamento, Consertar, Produtos; cada aba em ordem de preço. **Consertar**: uma linha por arma
  do jogador (as mais gastas primeiro), produto `{ tipo = "conserto" }` na BalcaoLoja.
- **Caixas de armas** (pedido "grandes chances de arma branca e pequena de arma de fogo, ~5% dividido da mais barata à mais
  cara"): `Config.CaixasArmas` (CaixaRua $1.500 fogo 5% · CaixaCrime $6.000 fogo 8% · CaixaChefe $20.000 fogo 12%; faixa de
  preço das brancas; `curva` 0,5 = a chance de cada arma cai com o preço) e `Config.chancesCaixa(id)` (lista com %, soma 100).
  Botão "Chances" na linha mostra a tabela (exigência da Roblox para sorteio). Depois da arma a raridade é sorteada como numa
  compra; se já tinha, fica a melhor. Arma de fogo tirada avisa o servidor todo.
- **Movimento** (pedido "um pouco mais rápido nativamente no servidor, pulo mais rápido"): andar 18, correr 29, agachado 9;
  Times.lua põe WalkSpeed/JumpPower ao nascer. **Pulo**: `pulo = { altura = 5.2, gravidade = 1.5 }` → `UseJumpPower` e
  JumpPower = raiz(2·g·gravidade·altura) + VectorForce "GravidadeExtra" no HumanoidRootPart (só no ar, não sentado/caído).
  Medido: sobe 7,6 em 0,23 s (o padrão do Roblox: 7,3 em 0,27 s); aceleração no ar conferida = 1,5 g.
- **Energia do tiro** menor: `energiaTiro` 4,5 e `energiaTiroAutomatica` 1,8.
- **Quickscope da AWP** (`Config.Armas.AWP.quickscope = { zoom = 45, janela = 0.45 }`): a luneta abre em ~0,1 s
  (atributo `MiraRapidez` lido pelo Movimento) e abate com tiro dado até 0,45 s depois de abrir mostra "⚡ QUICKSCOPE!".
- **1ª pessoa limpa** (Camera.lua, 2ª versão — Felipe: "feio de olhar, dando pra ver as pernas e o dorso meio invisível"):
  o boneco INTEIRO some na 1ª pessoa, como nos jogos de tiro. Só antebraços e mãos (`BRACO_1P`, + punho cerrado e relógio)
  aparecem, e só com a guarda levantada (`Guarda`) ou ferramenta sem cópia na câmera (arma branca, vara). Arma de fogo =
  cópia da VistaArma (o corpo todo some). Conferido em print: olhando para baixo (nada), guarda (2 punhos), Katana, AK.
- **Relógio no pulso** (Visual.lua `prenderNoPulso`): o relógio do catálogo é acessório de OMBRO preso no tronco e ficava
  parado no ar quando o braço mexia. Todo acessório pequeno que em repouso fica no antebraço/mão tem o Attachment do
  `AccessoryRigidConstraint` trocado por um "PulsoAcessorio" na peça do braço (ou, no jeito antigo, o AccessoryWeld vira
  Weld "SoldaPulso"). Atributo `NoPulso` no acessório. Conferido: na guarda o relógio acompanha o antebraço.
- Armas mais baixas na 1ª pessoa: Glock `vista {0.64, -0.97, -1.6}`, Beretta/Revólver/Deagle `{0.63, -0.9, -1.58}`;
  MP5 `cadencia` 0,095; armas brancas aparecem na 1ª pessoa (`GolpesBrancos.repouso1p`): desde 08/12
  ("mais pra direita como as armas") no canto de baixo à direita, `mao {0.55, 0.34, -0.3}`, `ponta {0.05, 0.8, -0.6}`
  (o `ponta` troca a direção do estilo); conferido em print com katana, faca de combate e marreta.

## Capas estilo 2, vídeo novo e página do jogo (08/12/2026)
- Pedido do Felipe: capas "inspiradas" nas 3 que ele mandou (jogos de cidade do Roblox: 1 personagem de perto
  apontando a arma, fundo desfocado quente, título enorme branco inclinado com contorno preto e a 2ª palavra numa
  faixa vermelha). SUBSTITUI as capas de 07/12 (que foram para `entregas/Capas/v1_antigas/`).
- `entregas/PaginaDoJogo.md`: título "Reis da Cidade [BETA]" e descrição em pt/en/es (até 1000 letras, escrita
  "humana"). `entregas/PedidosDeImagem_PaginaDoJogo.md`: prompts para o GPT no estilo novo, anexando os prints de
  `entregas/Capas/referencia_gpt/` como referência do personagem. A regra "não apontar arma para a câmera" é de
  OUTRA plataforma, não da Roblox.
- `montar_capas.py` estilo 2 (padrão; `--estilo1` = o antigo): `palavra`, `inclinar`, `faixa_vermelha`, `titulo2`,
  `tratar2`. FOCO por print = (x, y[, zoom]); sufixo `_t` no nome do print = título no alto (sem a pílula),
  `_d` = à direita. `python -X utf8 ferramentas/capas/montar_capas.py entregas/Capas/prints_v2 entregas/Capas`.
- Prints em `entregas/Capas/prints_v2/`, tirados no Play com "estátuas" (clone do boneco ancorado, arma copiada à mão),
  câmera Scriptable própria, luz/névoa/DepthOfField/ColorCorrection/SunRays SÓ no cliente. Receita do "apontando
  para a câmera": Desert Eagle, pose de pistola com `cabo {0.1, 0.35, -0.4}`, pitch 0,05, estátua girada +27°, câmera
  a 4,45 da cabeça, FOV 60. O Studio só desenha o 3D com a janela NA FRENTE (clicar nela pelo computer-use; NÃO usar
  open_application, abre um 2º Studio).
- Vídeo `video_demo_pt/en.mp4` (42,6 s, sem som): capa → câmera chegando no personagem ao pôr do sol → tiro → posto →
  joalheria → carro neon → noite com o hipercarro → gangue no Bairro Nobre → "JOGUE AGORA NO ROBLOX" (no alto).
  Legendas do `montar_video.py` agora no estilo 2 (faixa vermelha). Clipes ficam fora do repositório.
- **Estilo 3** (08/12/2026, Felipe: "muito agressivo e parecendo muito IA, quero mais de boa", com mais capas de
  referência): cena com historinha e humor, luz de dia, bonecos clássicos do Roblox, arma apontada para outro boneco
  e o nome PEQUENO no canto de baixo à esquerda (palavra de cima branca, de baixo vermelha, contorno preto). É o padrão
  do `montar_capas.py` (`logo3`, `tratar3` quase sem mexer na cor; `--estilo2` = o anterior; `--logo` grava só o logo
  em `entregas/Capas/logo/logo_pt/en.png`; imagem com outro nome vira ícone se for quadrada). Os pedidos ao GPT foram
  reescritos assim (8 cenas: rolê com 2 carros, assalto à conveniência, lavagem na máquina de lavar, pescaria, posto,
  briga de bairro, barbearia) e pedem a imagem SEM texto: eu ponho o logo.
- **Prints do estilo 3** (08/12/2026) em `entregas/Capas/prints_v3/`: icone_sorriso (Bairro Nobre, maço na mão),
  miniatura_assalto (caixa da lojinha do posto com as mãos para cima), _pesca (lago, amigo dormindo com "Zzz"),
  _role (dinheiro voando entre o hipercarro dourado e o Muscle no strip mall PLAZA DO SOL), _barbearia (cliente de
  durag na cadeira, clone do Neco com tesoura) e _briga (rua de bairro z = 308, de costas atirando de AK, 3 rivais de
  vermelho atrás de um carro). As capas feitas com eles estão em `entregas/Capas/` (PROVISÓRIAS); as do estilo 2
  foram para `v2_antigas/`. **O Felipe explicou que as capas de referência NÃO são prints, são arte simulada**: as
  definitivas saem do GPT, anexando as capas de referência (estilo) + os prints_v3 (personagem e cenário);
  `PedidosDeImagem_PaginaDoJogo.md` diz qual print anexar em cada pedido e pede para recriar, não copiar o print.
  Dicas das "estátuas" para foto: roupa 3D em camadas NÃO acompanha o braço girado no clone ancorado (use roupa
  clássica); no clone de um NPC o sinal do giro do braço é o contrário do clone do jogador; `screen_capture` às vezes
  trava e o relógio do dia anda (prenda a hora a cada 8 s); `Terrain.Decoration = false` no cliente; os marcadores
  dos lugares (`PlayerGui.Marcador_*`) voltam sozinhos: apague-os no cliente antes do print.
- **Capas DEFINITIVAS do GPT** (08/12/2026): originais sem texto em `entregas/Capas/gpt/` (ícone + 7 miniaturas:
  assalto, barbearia, briga, lavagem, pesca, posto, rolê); com o logo (`montar_capas.py entregas/Capas/gpt
  entregas/Capas`) = `entregas/Capas/icone_sorriso_pt/en.png` e `miniatura_*_pt/en.png`. As feitas com prints foram
  para `provisorias_prints/`. Imagens da loja de Robux (sem logo, 512×512) em `entregas/Capas/gpt_loja/`
  (ak47_dourada, bolsa_grande, hipercarro_dourado, kit_revanche, mansao_vip, vip). Cuidado: a fachada da loja no
  fundo do rolê e da lavagem tem listras verde/laranja/vermelha parecidas com uma rede real de conveniência (sem logo).

## Pronto para lançar 2: sem DEV, sem bonecos, nome no jogo, peixes (08/12/2026, testado no Play)
- Pedido do Felipe: "libera para escolher um nome ingame, tira o painel dev... tira os 3 bonecos de treino, deixa o
  jogo pronto para lançamento com os peixes, podendo vender peixes... deixe só o jogo como é pra ser jogado".
- **Apagados**: `Sistemas/Dev.lua`, `Cliente/DevUI.lua`, remote `Dev`, `Config.Dev` e `Bonecos.server.lua` (no `src/` e
  no Studio). `Config.LojaRobux.testeNoStudio = false` (item de Robux com id 0 não sai mais de graça nem no Studio; para
  testar a loja, ponha `true` só durante o teste). A oferta do Kit Revanche só aparece com o id do produto criado.
- **Tutorial**: o passo "Treine a mira" agora conta **3 tiros** (evento "tiro") em vez de acertos nos bonecos; a área do
  tutorial é o spawn + posto + loja de armas + `area.margem`.
- **Nome no jogo** (`Sistemas/NomeRP.lua` + `ReplicatedStorage/NomeJogador.lua` + `Config.NomeRP` + RemoteFunction
  `Nome`): campo ✏ em cima da prévia do boneco na tela de entrada e no 👕 Estilo (não aparece na barbearia/lojas); vale
  ao apertar JOGAR/SALVAR. 3–16 letras (com acento), números, espaço, `_ - .`; passa no **filtro de texto da Roblox**
  (se o filtro mexer em algo, recusa); trocar de novo só depois de 300 s. Atributo `NomeRP`, salvo em Dados "NomeRP" e
  filtrado de novo ao entrar. **Todo lugar que mostra nome usa `NomeJogador.de(player)`** (etiqueta, lista de abates,
  tela de morte, caído/finalização, procurados, facção, ranking, imóveis, avisos): código novo que mostra o nome de um
  jogador deve usar isso, não `DisplayName`. Testado: "ab" recusado, "x@y" recusado, "Zé Pólvora" aceito e na
  etiqueta ("01 | Zé Pólvora"), troca seguida recusada pela espera.
- **Peixes**: vender já existia (E no **Seu Bené**, NPC da peixaria, "Vender peixes": tudo de uma vez, dinheiro LIMPO no
  banco). Testado: 3 lambaris + 1 dourado = +$325.

## Celular de verdade: botão E, seta do tutorial, carro e decorar (09/12/2026)
- Felipe (jogo já com anúncio, ~80% dos jogadores no celular): "não dá pra pegar caixas no celular... os jogadores
  ficaram empacados". **Causa**: o cartão do botão E (`Cliente/Prompts.lua`, BillboardGui no PlayerGui) não tinha
  `Active = true` → o BillboardGui NÃO recebe toque, então NENHUM ProximityPrompt funcionava no celular (caixas,
  trabalho no posto, lojas, saque, finalizar) e o tutorial travava no passo do posto. Corrigido (`bb.Active = true`
  quando o tipo é Touch ou ClickablePrompt). **Todo BillboardGui/SurfaceGui com botão precisa de Active = true.**
- Proteção inicial 1 min (`Config.Protecao.duracao = 60`; textos do tutorial e da tela de carregamento acertados).
- **Seta do tutorial no toque** (`Cliente/Tutorial.lua`, ScreenGui "SetaTutorial" DisplayOrder 60): anel amarelo
  piscando + 👇 em cima do botão que o passo pede — 🏃 (andar), ícone do celular, `Slot_Pistola` da barra de armas
  (equipar), botão ATIRAR (`ControlesToque.Acao`), `App_Missoes` (ou o ícone do celular se fechado). Os espaços da
  barra agora se chamam `Slot_<Arma>` e os apps `App_<id>`. Passos trabalhar/caixa/missões com `textoToque` explicando
  "toque e SEGURE o cartão 👆".
- **Dirigindo no toque** (`ControlesToque`, `Config.Toque.botoes.buzina/trancar/neon`): 📯 buzina, 🔒/🔓 cadeado e 🌈
  neon (no PC H/L/N); velocímetro com a dica do toque.
- **Decorar no toque** (`ImoveisCliente`): o móvel fica no MEIO da tela e os botões ↻ Girar / ✔ Colocar substituem R e o clique.
- **3ª pessoa com arma no toque** (`Camera.lua`): o boneco vira para onde a câmera olha (antes virava para o último toque,
  que podia ser o direcional). Botão AÇÃO mostra 🎣 com a vara.
- **Cartão do tutorial legível no celular** (`Cliente/Tutorial.lua`): na tela compacta ele tem tela própria
  (ScreenGui "TutorialCartao", UIScale = altura ÷ 420, mín. 0,72) em vez de ficar no HUD a 0,5 (letra de ~7 px); fica ao
  lado do painel de dinheiro, embaixo da pílula do bairro. A altura do texto é calculada com `TextService:GetTextSize`
  (AutomaticSize com quebra de linha debaixo de UIScale CORTAVA o texto). Botões OK/Pular maiores para o dedo.
- **Celular do jogo maior no toque** (`InventarioUI.lua`, `Config.Toque.escalaAparelho = 0.7`): escala NA TELA fixa e o
  aparelho fica da altura da tela (mais baixo que 600); a grade de apps virou ScrollingFrame. Antes: escala 0,45 = letra ~6 px.
- **Testado no simulador (Galaxy A16) em 09/12, tutorial INTEIRO só com toques**: correr (🏃 liga e fica amarelo), abrir o
  celular pela seta, ir ao posto, mangueira + abastecer 2× tocando e segurando o cartão (+$35 cada), ENTENDI, presente
  Glock pela seta no `Slot_Pistola`, 3 tiros no ATIRAR, revirar caixa pelo cartão, app Missões pela seta, CONCLUIR (+$300).
  Sem erro na Saída.
- **Como testar no simulador pelo MCP** (achados de 09/12): o `screen_capture` NÃO desenha BillboardGui (nem os cartões
  do E, nem um de teste no Workspace) — confira pelo `Triggered`. O clique do `user_mouse_input` chega com o X **47 px à
  esquerda** no Galaxy A16 (dê x + 47; o Y bate com o AbsolutePosition). Para achar o cartão do E:
  `camera:WorldToViewportPoint(peça + (0, 1.5, 0))` e subtrair o inset do Y. `Humanoid:MoveTo` não mexe no
  `MoveDirection` (o Movimento.lua não acelera): para andar/correr, `BindToRenderStep(..., Last)` com
  `hum:Move(Vector3.new(0,0,-1), true)`. Clique por `instance_path` erra no simulador.
- **O lugar aberto no Studio agora é o da NUVEM** ("Kings of the City [BETA]", place 127317662160630): `save_place` grava
  uma versão na nuvem mas NÃO publica — o Felipe publica (Arquivo > Publicar no Roblox). A sincronização por
  `http.server` local está BLOQUEADA (127.0.0.1 fora da lista de HTTP do Assistente; não contornar): leve as mudanças com
  `multi_edit` (trechos antigo → novo) e confira com o hash (`h = (h*31 + a + b*7 + c*13 + d*17) % 2147483647` em blocos
  de 4 bytes, `
` → `
`) no Studio e no Python.

## Loja de Robux criada de verdade (09/12/2026, testado no Play)
- Felipe: "abaixa o preço em uns 30%" e "Sim, criar os itens". Todos os preços do `Config.LojaRobux` caíram ~30%
  (arredondado para terminar em 9; ex.: VIP para sempre 11.689, 1 ano 3.499, 1 mês 349; Kit Revanche 59; $25 mil 59).
- **Os 33 itens EXISTEM no Creator Hub** (universo 10782377771): 6 game passes + 27 developer products, à venda, criados
  pelo `open_cloud_invoke` do MCP (escopos game-pass:write/developer-product:write ligados pelo Felipe). Todos os `id` estão
  no Config (`loja_robux.py conferir` = 33 com id). NÃO DÁ PARA APAGAR: para mudar, use PATCH
  (`/developer-products/v2/universes/{u}/developer-products/{id}` ou `/game-passes/v1/universes/{u}/game-passes/{id}`, multipart).
- Nome e descrição em INGLÊS (idioma original da página): é o que aparece na janela de compra da Roblox.
  Descrição com valor em dinheiro ("$25,000 straight to your bank") foi CENSURADA pela Roblox ("####"): os 5 pacotes de
  dinheiro usam "In-game cash delivered straight to your bank (clean money)." Tradução pt/es dos nomes: Creator Hub > Localização.
- Testado no Play: `GetProductInfo` dos 33 = preço igual ao Config e à venda; `LojaRobux("info")` devolve os 33 preços reais;
  nenhum "EM BREVE" (id > 0). Lugar salvo na nuvem (versão 8). Publicado pelo Felipe em 09/12.

## Imagens com violação e marcas reais tiradas (09/12/2026, só no lugar do Studio)
- A Roblox marcou 12 imagens do lugar como "Violação" (Kit Kat, Tide, Pepsi, cereais, TV com tela da Netflix, "love wins"
  nos maços, caixa de papelão, textura do RaceCar antigo). Todas vinham dos MODELOS GRÁTIS (lojinha do posto, restaurante,
  predio-loja, VeiculosAntigos). Decalques apagados e TextureID limpo (Paperbox = cor de papelão, Pepsi Old = vermelho).
- Varredura completa pelo nome de cada imagem (`MarketplaceService:GetProductInfo`): apagadas mais 728 imagens de MARCA REAL
  nas lojas do jogo e nos moldes de `ServerStorage.PrediosNovos` (doces, cereais, refrigerantes, Oreo, charutos Cohiba,
  Minute Maid, Sprunk...), 32 logos Gucci nos relógios da joalheria e as texturas de Doritos, Mentos, SPAM, copo do FNAF e
  emblemas de carro (Brembo, Mishimoto, Corvette Stingray). As caixas ficam lisas. Ficaram só imagens genéricas e as da
  própria Roblox (Bloxy Cola, Robux).
- **Regra**: modelo grátis novo = conferir também decalques/texturas de marca real antes de usar (não só scripts).

## Passos variados e botões de trabalho sempre na tela (09/12/2026, testado no Play)
- Felipe: "esse som do andar tá bem repetitivo e chato". `Cliente/Passos.lua` + `Config.Passos`: o som "Running" do
  Roblox (um áudio em repetição no HumanoidRootPart) fica MUDO; a cada passada (`passada` 6 studs andando, 7,5
  correndo) toca um som curto sorteado pelo material do chão (concreto / grama / madeira / metal, 6–8 sons cada, da
  Creator Store), nunca o mesmo duas vezes seguidas, tom ±7% e volume até 20% menor. Mais alto correndo, baixo
  agachado; ouve os passos dos outros até 60 studs. Testado: 5 passos diferentes em 3 s andando, Running com volume 0.
- Felipe: "os carros no posto estão flutuando e por cima de várias coisas, está ruim de enxergar o botão de trabalho
  no posto, esses botões precisam ficar na visão periférica do jogador sempre".
  - Lugar (só no Studio): os 2 carros de `Posto.Visual.CarrosClientes` estavam em cima das ilhas das bombas e da
    lixeira; foram para as pistas entre as ilhas, no chão, junto com os blocos invisíveis `CarroPosto1/2` (o E fica
    neles). Piso de concreto `Posto.Visual.PisoPista` embaixo da cobertura (antes era grama).
  - `Trabalhos.criarPrompt`: o botão fica num Attachment **"PontoBotao"** a 3 studs do chão embaixo da peça (o raio
    pula pecinhas do enfeite: só vale terreno ou peça com os dois lados maiores ≥ 6). Antes ficava no meio da peça (a
    bomba flutuava e o botão ficava acima da cabeça). `TrabalhoCliente` olha a peça do PontoBotao no "SoObjetivo".
  - `Cliente/Prompts.lua`: o cartão do E deixou de ser BillboardGui e virou um quadro numa tela (`BotoesInteracao`)
    que vai para o ponto da peça na tela mas fica preso na faixa `MARGEM` (lados 12 px, entre 36% e 80% da altura:
    abaixo do painel de dinheiro, acima da barra de armas); atrás da câmera vai para a borda do lado. **O Roblox esconde
    e não deixa acionar botão com o ponto fora da tela**: para os botões com atributo "Trabalho", no alcance e fora da
    tela, o PontoBotao vai SÓ NO CLIENTE para o meio da visão (o servidor confere a distância pela posição real);
    o cartão continua desenhado na direção do lugar de verdade. Testado: de costas para a bomba o cartão fica na borda
    esquerda e o E pega a mangueira; de costas para o carro abasteceu (+$53).
- **Um toque basta** (Felipe 09/12/2026: "clicar uma vez e ir sozinho o comando, de pegar caixa, de fazer o trabalho,
  sem precisar segurar"): `Prompts.lua` (`AUTOMATICO`): se o E (ou o dedo no cartão) for solto antes do fim, o
  cliente continua segurando sozinho (`InputHoldBegin`) até o Triggered (aí `InputHoldEnd`); para se o botão sumir
  (afastou-se, morreu). Vale para TODO botão de segurar, menos os com atributo **"SemAutomatico"** (a mochila no chão,
  Itens.lua: lá o toque abre a janela e segurar pega tudo). O tempo continua o mesmo (o toque soma ~0,1 s).
  Testado: mangueira (0,5 s) em 0,6 s, abastecer (3 s) em 3,3 s e pagou, caixa (2,5 s) revirada em 2,6 s.
  Teste pelo MCP: teleporte do cliente longe (>140 studs) é puxado de volta pelo AntiCheat; teleporte por um Script
  temporário no ServerScriptService com `AntiCheat.liberar(p, 5)` + `PivotTo`.
