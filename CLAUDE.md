# Crime na Cidade — jogo de Roblox do Felipe

Leia este arquivo inteiro antes de mexer em qualquer coisa. Ele resume tudo que foi decidido e construído
numa conversa longa no app do Claude (claude.ai), de onde o projeto veio.

## Quem é o usuário e como falar com ele
- Felipe, do Brasil. Fale sempre em **português do Brasil**, simples e direto; ele não é programador profissional.
- O **Roblox Studio dele está em português**: diga os caminhos de menu em pt-BR (ex.: "Assistente",
  "Gerenciar Servidores MCP", "Ativar Studio como servidor MCP", "Exibir > Saída").
- Windows. Testa no Studio (botão Jogar/Play).
- Ele pede mudanças em mensagens curtas, às vezes várias seguidas. Aplique todas, entregue e explique em
  poucas linhas o que mudou e como testar.
- Não cite o jogo de referência pelo nome em nada do projeto (ele pediu para tirar todas as menções).

## Como trabalhar daqui pra frente
- **Fonte da verdade do código = a pasta `src/`.** A estrutura já é compatível com o **Rojo**
  (`*.server.lua` = Script, `*.client.lua` = LocalScript, `init.client.lua` = o próprio LocalScript, `*.lua` = ModuleScript).
  `default.project.json` sincroniza só os scripts (não mexe no mapa nem na pasta KitCidade).
- **Studio MCP**: o Studio tem servidor MCP embutido (Assistente > … > Gerenciar Servidores MCP >
  Ativar Studio como servidor MCP). Use-o para ler o jogo aberto, rodar Luau, apertar Play e ler a Saída (Output).
  Comando para Claude Code no Windows (o próprio Studio mostra):
  `claude mcp add --transport stdio Roblox_Studio -- "cmd.exe" "/c" "cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat"`
- **Não mande mais arquivos .rbxlx inteiros**: eles substituem o lugar dele e apagam os modelos importados
  (KitCidade). Edite os scripts no Studio (via Rojo ou MCP) em vez disso.
- `build.py` gera um .rbxlx do zero a partir de `src/` + um mapa provisório de blocos (usado no começo,
  antes do MCP). `python build.py saida.rbxlx`. Se a variável `KIT_RBXMX` apontar para um .rbxmx da pasta
  KitCidade, ela entra no arquivo.
- **Nada disto foi testado rodando no Studio pelo Claude** (foi escrito sem acesso ao Studio). Ao conectar o MCP,
  a primeira tarefa é: apertar Play, ler a Saída e corrigir os erros que aparecerem.
- **`ferramentas/verificar.py`** confere o código sem abrir o Studio (`python ferramentas/verificar.py`).
  Checa 4 coisas: (1) `Modulo.funcao()` que não existe no módulo, (2) `Config.Chave` não definida em Config.lua,
  (3) `Remotes.Canal` fora da lista EVENTOS/FUNCOES, (4) API do Roblox — `Instance.new`, `GetService`, `IsA`,
  `FindFirstChildOfClass` e todo `Enum.X.Y` — validada contra o `ferramentas/API-Dump.json` oficial
  (baixa sozinho se faltar). Rode isso SEMPRE depois de mexer no código: pega erro de digitação de API e de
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
- **Entrada**: tela "BEM-VINDO À CIDADE" com botão JOGAR (Menu.lua). Personagem só nasce depois.
- **Proteção inicial 5 min** (Estado.lua): escudo + contador; acaba se atirar, assaltar, algemar ou socar.
  Pendente: sair e voltar renova (ideia: só renovar após 1 h).
- **Câmera FPS** (Camera.lua): 1ª pessoa travada (LockFirstPerson); **V** alterna 3ª pessoa por cima do ombro
  (câmera própria Scriptable, segue o mouse, não atravessa parede). Corpo visível em 1ª pessoa (só cabeça/acessórios escondidos).
  Mira desenhada numa ScreenGui com IgnoreGuiInset (centro exato).
- **Movimento** (Movimento.lua): Shift corre (gasta energia), **Ctrl rola** (30 de energia, LinearVelocity),
  **C agacha** (mais lento, recuo ×0,6). Poses de agachar/rolar/soco feitas por código em `Poses.lua`
  (Motor6D.Transform no Stepped, aplicadas no servidor também para o hitbox). Faltam animações de verdade (Animation Editor).
  Shift Lock padrão desligado (`DevEnableMouseLock = false`).
- **Armas** (Armas.lua servidor / ArmasCliente.lua): tiro hitscan validado no servidor (munição, cadência, origem perto da cabeça).
  O tiro vai no centro exato da mira (raycast da câmera). **Pistola** semiautomática sem recuo (0,42 s entre tiros).
  **Fuzil e submetralhadora** com recuo progressivo (`recuo.crescimento`, aplicado como diferença por quadro via `Camera.girar`).
  Escopeta espalha chumbos. Munição por tipo (9mm, calibre 12, 5.56) vem do inventário ao recarregar (R).
  Ninguém começa armado (pistola custa $300).
- **Soco** (Socos.lua + Armas.lua): clique sem arma na mão; 9 de dano, alcance 5,5, 0,55 s, 5 de energia, empurrão.
- **Inventário/Celular** (InventarioUI.lua): celular na lateral direita, centralizado, com a ponta aparecendo; abre com
  **I ou M** (lido por UserInputService e ContextActionService prioridade 100000, com trava de 0,25 s) ou clicando na ponta.
  **ALT segurado solta o mouse** (botão Modal invisível) para clicar. Com o celular aberto a câmera continua girando.
  Apps: Mochila, Skills, Missões, Guia.
  ⚠ Bug relatado: o I só abria com Shift apertado (câmera do Roblox usa I para zoom). Corrigido em tese; confirmar no teste.
- **Dinheiro**: Banco (seguro, salvo, leaderstats "Banco") × **Dinheiro sujo** (atributo "Bolsa", cai ao morrer).
  **Receptador** (van, canto nordeste, longe do esconderijo de propósito) compra itens roubados e paga **sujo**.
  **Lavagem** (Lavagem.lua) é o único jeito de sujo virar banco: Lava-jato 30%/rápido, Lavanderia 20%, Clube noturno 10%/lento;
  precisa ficar perto do balcão. **Esconderijo** = cofre de sujo (E guarda, F pega); **ratos comem 5% a cada 10 min** (só online).
- **Morte**: tudo que carrega (sujo, armas, munição, itens) cai numa mochila no chão (Itens.lua), qualquer um pega com E.
- **Lugares**: Banco (cofre, exige arma na mão), Joalheria (6 vitrines, exige arma na mão), Posto (trabalho: abastecer carro),
  Restaurante (trabalho: cozinhar e servir), Loja de armas, Conveniência, Lava-jato, Lavanderia, Clube, Esconderijo, Receptador.
  Delegacia e Prisão existem no mapa mas estão desativadas.
- **Alarmes** (Alertas.lua + AlertasCliente.lua): todo assalto avisa o servidor inteiro (faixa vermelha + marcador 🚨 com distância).
  Roubo novo só chama `Alertas.disparar(id, titulo, texto, posicao)`.
- **Habilidades de trabalho** (Habilidades.lua): nível 1–10 por trabalho (Frentista, Cozinheiro): +12% pagamento e −7% tempo por nível.
- **Nível do personagem** (Personagem.lua): XP de toda atividade; 1 ponto por nível em Vida, Energia, Fôlego, Velocidade, Carga.
- **Missões** (Missoes.lua): 7 missões em cadeia (Config.Missoes), mostradas no celular e no painel.
- **Etiqueta acima da cabeça** (Etiquetas.lua): "05 | Nick", vermelho bandido / azul policial (Config.CorEtiqueta).
- **Salvamento** (Dados.lua, DataStore "CrimeCidade_v2"): banco, inventário, sujo, esconderijo, habilidades, personagem, missões
  (outros módulos registram com `Dados.registrar`). Pendente: sair do jogo no meio de tiroteio salva o que carrega (combat log).

## Cidade (modelos da Kenney, CC0)
- Kits usados: City Kit Roads, Commercial, Suburban (Industrial e Car Kit ainda não baixados).
- `entregas/KitCidade.zip`: 58 .glb **com textura embutida** (a Kenney deixa a textura em arquivo externo e o Roblox importava branco).
  O Felipe importou no Studio (Importar 3D). Os modelos devem ficar em **ServerStorage > KitCidade**.
- `src/ServerStorage/MontarCidade.lua` (gerado por `ferramentas/gerar_cidade.py`): coloca 661 peças (ruas em grade
  x = -160/0/200 e z = -120/0/120, postes, semáforos, 94 prédios/casas, árvores, horizonte). Roda no Play
  (chamado no Main) ou no editor: `require(game.ServerStorage.MontarCidade).montar(true)`.
  ESCALA = 20 studs por bloco Kenney. **FRENTE** (giro das fachadas) não confirmado: se os prédios ficarem de costas, use 180.
  As reservas de área (prédios do jogo) estão no topo de `gerar_cidade.py`; `ver_mapa.py` desenha a vista de cima.
- Status: o Felipe importou os modelos mas ainda **não confirmou se a cidade apareceu**. Primeiro passo: rodar a montagem e checar a Saída ("[Cidade] ...").

## Polícia (dormente)
- `Prisao.lua` (algemas + cadeia, não iniciado no Main), algemas em `Armas.criarAlgemas`, times Policia/Presos comentados no Config,
  balanceamento e salário antigos foram removidos de Times.lua (ver histórico no documento).
- Antes de codar, pergunte ao Felipe como ele imagina o policial (time escolhido no início × emprego dentro da cidade × NPC).

## Mapa de arquivos
- `src/ServerScriptService/Main.server.lua` — liga tudo na ordem.
- `src/ServerScriptService/Servicos/` — Remotes, Dados, Estado, Inventario, Habilidades, Personagem, Missoes, Alertas.
- `src/ServerScriptService/Sistemas/` — Times, Armas, Assalto (banco + esconderijo + ratos), Roubos (joalheria + receptador),
  Itens (saque no chão, usar/largar), Loja, Trabalhos, Lavagem, Etiquetas, Prisao (desligado).
- `src/ServerScriptService/` — MovimentoServidor (agachar/rolar/poses), Placas (texto das placas), Bonecos (bonecos de treino).
- `src/StarterPlayer/StarterPlayerScripts/Cliente/` — init (liga tudo), UI, HUD, Menu, Camera, Movimento, ArmasCliente, Socos,
  InventarioUI (celular), LojaUI, TrabalhoCliente, AlertasCliente.
- `src/ReplicatedStorage/` — Config (todos os números), Niveis (contas de nível), Poses.
- `ferramentas/` — scripts Python da cidade (medir modelos, gerar layout, embutir texturas, desenhar mapa).
- `entregas/` — último .rbxlx (v0.4.5), KitCidade.zip, vista de cima.
