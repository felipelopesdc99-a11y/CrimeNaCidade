# Guia de publicação — Reis da Cidade

Siga na ordem. Tudo é feito por você no Roblox Studio / Creator Hub (eu nunca publico o jogo).

---

## 1. Publicar pela primeira vez (Studio)

1. Abra o lugar no Studio (`JogoCrime_v0.4.5.rbxlx`).
2. **Arquivo > Publicar no Roblox como...** → **Criar nova experiência**.
3. Nome: **Kings of the City [BETA]** (o original é em INGLÊS; o português entra como tradução no passo 6) ·
   Descrição: o texto em inglês do fim deste guia · Gênero: **Ação** (ou "Simulação/RPG").
4. Dispositivos: marque **Computador, Celular, Tablet** (e Console se quiser — os controles de gamepad ainda não foram testados).
5. Clique em **Criar**. Pronto: o jogo existe, mas ainda está **privado**.

## 2. Configurações do jogo (Studio: Início > Configurações do jogo)

- **Segurança**
  - ✅ **Permitir acesso do Studio aos serviços de API** (para o salvamento funcionar nos testes do Studio).
  - ❌ Permitir solicitações HTTP: pode deixar desligado.
  - ❌ **Permitir acesso a teleportes de terceiros**: desligado.
- **Avatar**: tipo **R15**, escala padrão (o jogo foi feito para R15).
- **Lugares > Servidor**: **máximo de jogadores = 30** (a cidade é grande, 30 é bom; com 40+ pode pesar no celular).
  Deixe "Lotar servidores" como **Roblox otimiza** (o padrão).
- **Permissões**: Público só depois do teste (passo 5).
- **Monetização**: ligue **Itens pagos** se aparecer a opção (para os passes e produtos).

## 3. Questionário de maturidade (Creator Hub) — OBRIGATÓRIO

Creator Hub > seu jogo > **Questionário de maturidade e conformidade**. Responda com sinceridade:
- **Violência**: sim, armas de fogo e armas brancas, sem sangue (o jogo não mostra sangue).
- **Crime**: sim, roubos e "dinheiro sujo" (tema de crime, sem drogas — a mercadoria é "contrabando").
- **Social**: não há rede social interna (o chat é o do Roblox).
- **Compras**: sim, passes e produtos com Robux; **não** há caixas aleatórias pagas com Robux.
O resultado deve ficar **Moderado (9+) ou 13+**. Sem o questionário o jogo não aparece para todo mundo.

## 4. Criar os itens da loja de Robux (comigo)

Os 35 itens (passes, dinheiro, kits, aluguéis) já estão prontos no código, só faltam os números (ids).
1. Me avise quando o jogo estiver publicado.
2. Eu te mostro a lista com nomes e preços (`entregas/LojaRobux_Itens.md`) para você **confirmar** — passes e
   produtos **não podem ser apagados** depois de criados.
3. Você liga em **Assistente > Configurações > Permissões do MCP** os acessos `game-pass:write` e
   `developer-product:write`.
4. Eu crio todos de uma vez pelo Studio, coloco os ids no código e você **publica de novo** (Arquivo > Publicar no Roblox).

Enquanto os ids não existem, a loja mostra "EM BREVE" no jogo publicado (no Studio continua grátis para teste).

## 5. Teste com o jogo publicado (privado)

Entre pelo app do Roblox (não pelo Studio), de preferência no PC **e** no celular, e confira:
- [ ] A tela de carregamento aparece e some sozinha.
- [ ] O tutorial começa (conta nova sem save) e dá para terminar.
- [ ] Saia e entre de novo: o dinheiro, a arma e o nível **voltaram** (salvamento de verdade).
- [ ] Entre com um amigo: os dois se veem atirando, carros andando, facção.
- [ ] Compra com Robux (depois do passo 4): comprar algo barato e ver chegar.
Se algo der errado, a **Saída do servidor** fica no Creator Hub > **Monitoramento > Erros** (ou no jogo: F9).

## 6. Abrir para o público

Creator Hub > seu jogo > **Configurações > Público** e pronto.

**Idiomas da página: inglês original, português tradução** (as imagens estão em `entregas/Capas_ProntasParaSubir.zip`):
1. **Inglês (original)**: Creator Hub > seu jogo > **Configurações > Informações básicas** → nome
   "Kings of the City [BETA]", descrição em inglês; **Ícone / Miniaturas** com as imagens da pasta `ingles/`
   (ícone `icone_sorriso_en.png`; miniatura principal primeiro: `miniatura_role_en.png`).
2. Creator Hub > seu jogo > **Localização > Configurações**: idioma de origem = **Inglês**.
3. **Português (tradução)**: Localização > **Idiomas > Adicionar idioma > Português** → em "Informações do jogo":
   nome "Reis da Cidade [BETA]", descrição em português, ícone e miniaturas da pasta `portugues/`.
   (Espanhol, se quiser: mesmo caminho, nome "Reyes de la Ciudad [BETA]", texto em `entregas/PaginaDoJogo.md`;
   para as imagens use as do inglês.)
4. **Deixe DESLIGADAS a "Captura automática de texto" e a "Tradução automática"** do jogo: os textos de dentro do
   jogo estão escritos em português e o próprio jogo já traduz (inglês para quem não tem o Roblox em português e
   espanhol para quem tem em espanhol). Com o original em inglês, a tradução automática da Roblox ia achar que o
   português é inglês e traduzir errado.
5. Às vezes a imagem traduzida demora a aparecer no site: espere algumas horas antes de achar que deu erro.

## 7. Atualizações diárias (depois de lançado)

- Eu faço as mudanças no Studio, testo e salvo; você só aperta **Arquivo > Publicar no Roblox**.
- Os servidores antigos continuam com a versão velha. Para todo mundo pegar a nova:
  Creator Hub > seu jogo > **⋯ > Reiniciar servidores** (o progresso é salvo antes de fechar).
- Mudanças só de números (preços, dano) também exigem publicar.

---

## O que já está pronto para funcionar online

- **Salvamento seguro**: trava por servidor (ninguém duplica item trocando de servidor), tenta de novo quando a
  Roblox falha, nunca grava por cima de um save que não carregou, salva ao sair e quando o servidor fecha.
  Se a Roblox estiver fora do ar, o jogador é tirado com o aviso "nada foi perdido" em vez de começar do zero.
- **Compras com Robux**: a compra só é confirmada para a Roblox depois que o item e o recibo foram gravados
  (se falhar, a Roblox tenta de novo e não entrega duas vezes).
- **Antitrapaça**: limite de pedidos por segundo em todos os botões/ações (spam é ignorado e quem abusa muito é
  tirado do jogo); velocidade, teleporte e voo conferidos pelo servidor (puxa de volta); tiro, dano, compras,
  dinheiro e itens sempre decididos no servidor; menu de dev só funciona no Studio.
- **Jogador novo**: tela de carregamento, tela de personagem e tutorial guiado de 12 passos.

## Texto para a descrição do jogo

(Versão mais nova e com espanhol: `entregas/PaginaDoJogo.md`.)

**Português (tradução)**
> 👑 REIS DA CIDADE — o crime é o seu emprego.
> Comece do zero trabalhando no posto, revire caixas, roube a joalheria e o cofre do banco, lave o dinheiro sujo e
> suba de nível. Compre armas, carros com neon, motos e mansões. Crie sua facção e domine os bairros: cada bairro paga
> renda para a sua gangue. Cuidado: quem mata demais vira PROCURADO e vale recompensa!
> 🔫 30+ armas com raridade · 🚗 carros e motos · 🏠 casas para decorar · 👥 facções e ranking mundial
> Novo por aqui? O tutorial te ensina tudo em poucos minutos.

**English (original)**
> 👑 KINGS OF THE CITY — crime is your job.
> Start from nothing at the gas station, loot crates, rob the jewelry store and the bank vault, launder your dirty cash
> and level up. Buy guns, neon cars, bikes and mansions. Create your gang and take over districts: each one pays income
> to your crew. Careful: kill too much and you become WANTED with a bounty on your head!
> 🔫 30+ guns with rarities · 🚗 cars and bikes · 🏠 houses to decorate · 👥 gangs and global ranking
> New here? The tutorial teaches you everything in a few minutes.
