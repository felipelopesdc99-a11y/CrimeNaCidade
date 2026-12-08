# Pedidos de imagem para o GPT — página do jogo "Reis da Cidade"

Estilo 3 (08/12/2026), pedido do Felipe: "o nosso tá muito agressivo e parecendo muito IA, quero mais de boa", com
as capas de outros jogos de cidade como referência. O que essas capas fazem:

- **Uma cena com uma historinha e um pouco de humor**, não pose de pôster: o caixa assustado com as mãos para cima, o
  faxineiro passando pano enquanto o ladrão passa, o cara pescando de bandana, o cara contando dinheiro na frente da
  loja com 2 carros.
- **Luz de dia normal** (céu azul, sol de tarde) ou luz quente de dentro da loja. Nada de noite escura, neon, fumaça,
  faísca, explosão ou brilho exagerado.
- **Bonecos do Roblox "de verdade"**: blocos de plástico fosco, rosto simples desenhado (sobrancelha e boca mostrando
  a emoção), cabelo e boné de acessório. Nada de pele com poro, músculo ou cara realista.
- **A arma aparece, mas apontada para outro boneco ou segurada para baixo**, quase nunca para quem olha.
- **O nome do jogo pequeno, num canto** (quase sempre embaixo à esquerda): palavra de cima branca, palavra de baixo
  vermelha, contorno preto, um pouco inclinado. O resto da imagem é a cena.
- Poucas coisas na imagem, câmera na altura dos olhos, fácil de entender num relance.

## Como usar

As capas de referência **não são prints do jogo**: são cenas montadas/renderizadas (arte), com pose, luz e enquadramento
de propósito. Então o GPT tem de **SIMULAR** a cena, usando dois tipos de referência:

- **Estilo** = as capas de outros jogos que o Felipe juntou (anexe 2 ou 3 delas em toda conversa).
- **O nosso jogo** = os prints tirados dentro do Reis da Cidade em `entregas/Capas/prints_v3/` (o personagem principal,
  o cenário e a ideia de cada cena). Cada pedido abaixo diz qual print anexar. Para o personagem de perto, anexe
  também `prints_v3/icone_sorriso.jpg`.

1. Abra o ChatGPT (modelo que gera imagem), anexe as capas de estilo + o(s) print(s) do pedido.
2. Cole o bloco **"Contexto"** uma vez e depois **um pedido de cada vez** (anexando o print daquele pedido).
3. **Peça SEM texto** (já está escrito nos pedidos). O GPT erra letra e cada imagem sairia com um letreiro diferente.
   Eu ponho o logo do jogo no canto, igual em todas: os arquivos prontos do logo estão em `entregas/Capas/logo/`.
4. Ficou com cara de print (serrilhado, luz chapada, peças boiando) ou de IA (brilho demais, fumaça, cara realista)?
   Peça: "recrie como capa renderizada, igual às capas de estilo: luz de dia suave, cores menos saturadas, sem
   efeitos, bonecos do Roblox de plástico com rosto simples".
5. Enquanto as do GPT não ficam prontas, já existem **capas provisórias** feitas com esses prints em
   `entregas/Capas/` (`icone_sorriso_*`, `miniatura_*_pt/en.png`).

---

## O que a Roblox deixa e não deixa

- **Ícone**: quadrado, 512 × 512 (pode gerar 1024 × 1024, a Roblox diminui). Aparece pequeno na lista: o rosto e a
  ideia têm de dar para entender num relance.
- **Miniaturas**: 1920 × 1080 (16:9), até 10. A 1ª é a que mais aparece.
- **Não pode**: sangue, drogas, dinheiro de verdade (nota de Real ou Dólar com rosto), marca real (logo de carro,
  salgadinho, refrigerante, loja), logo da Roblox, botão falso ("CLIQUE AQUI"), "Robux grátis", pessoa real,
  personagem de outro jogo, e mostrar coisa que o jogo não tem. Tudo o que está nos pedidos abaixo existe no jogo.

---

## Contexto (cole isto primeiro)

> Vou te pedir imagens para a página de um jogo do Roblox chamado "Reis da Cidade". É um jogo de cidade americana
> ensolarada: avenidas largas com palmeiras, casas de madeira com gramado, postos de gasolina, lojinhas, um lago.
> Os personagens são **bonecos clássicos do Roblox**: corpo de blocos de plástico fosco, cabeça redonda, **rosto
> simples desenhado** mostrando a emoção, cabelo e roupa de acessório. Vou anexar dois tipos de imagem: **capas de
> outros jogos** (copie o ESTILO: enquadramento, luz, clima de cena engraçada) e **prints do meu jogo** (copie o
> personagem, as roupas e o tipo de cenário). Os prints são só referência: **não copie o print, recrie a cena como uma
> capa renderizada**, com pose e câmera melhores. O personagem principal: pele escura, durag preta, óculos escuros de
> aviador, dente de ouro, corrente de ouro grossa, jaqueta jeans azul-clara aberta sobre camiseta branca, calça preta
> e tênis brancos.
> Estilo: **render 3D limpo, igual às capas de jogo do Roblox**, luz de dia natural e suave, cores vivas mas não
> exageradas, fundo um pouco desfocado, cena simples com uma situação engraçada. **Sem fumaça, faíscas, neon, brilhos,
> lens flare, noite escura ou efeitos.** **Sem nenhum texto, letreiro ou logo na imagem** (deixe o canto de baixo à
> esquerda mais vazio: eu ponho o nome do jogo depois). Nada de sangue, marcas reais, dinheiro real ou logo da Roblox.

---

## 1. Ícone (quadrado)

Anexe: `prints_v3/icone_sorriso.jpg`

> Crie o ícone do jogo, quadrado 1024×1024, sem texto. O personagem dos prints, do peito para cima, de frente,
> sorrindo de canto e mostrando o dente de ouro, segurando um maço de dinheiro verde inventado (nota genérica, sem
> rosto) abanado como um leque perto do rosto. Fundo: rua ensolarada com palmeiras e casas, céu azul, desfocado.
> Luz de fim de tarde suave.

---

## 2. Miniatura principal — o rolê (1920 × 1080)

Anexe: `prints_v3/miniatura_role.jpg` (no jogo é um centro de lojinhas; pode ser ele ou a conveniência)

> Imagem 1920×1080, sem texto. Dia de sol num estacionamento de uma loja de conveniência "24/7" (sem marca real). No
> meio, o personagem dos prints, de pé, contando um maço de dinheiro inventado, com cara de satisfeito. Dos dois lados
> dele, dois carros esportivos parados de frente (um dourado e um vermelho, sem logo de marca). Céu azul com nuvens,
> palmeiras atrás. Câmera na altura do peito, um pouco de baixo.

---

## 3. Miniatura — assalto à conveniência (1920 × 1080)

Anexe: `prints_v3/miniatura_assalto.jpg`

> Imagem 1920×1080, sem texto. Dentro de uma lojinha de conveniência com prateleiras de salgadinhos e refrigerantes
> inventados (embalagens coloridas sem marca real). Atrás do balcão, o caixa (boneco Roblox de boné e avental verde)
> com as duas mãos para cima e cara de assustado, suando. Em primeiro plano, à direita, de costas e meio cortado, o
> personagem dos prints apontando uma pistola preta para o caixa. Luz branca de loja, clima engraçado, não violento.

---

## 4. Miniatura — lavagem de dinheiro (1920 × 1080)

Anexe: `prints_v3/icone_sorriso.jpg` (personagem) e `prints_v3/miniatura_role.jpg` (a lavanderia do centro de lojinhas)

> Imagem 1920×1080, sem texto. Uma lavanderia de bairro com fileira de máquinas de lavar. O personagem dos prints,
> tranquilo, enfiando maços de dinheiro verde inventado numa máquina de lavar aberta, com notas girando lá dentro.
> Do lado, a atendente da lavanderia (boneca Roblox de avental) olhando de boca aberta, segurando um cesto de roupa.
> Luz de dia entrando pela vitrine. Engraçado.

---

## 5. Miniatura — pescaria no lago (1920 × 1080)

Anexe: `prints_v3/miniatura_pesca.jpg`

> Imagem 1920×1080, sem texto. Beira de um lago com píer de madeira e palmeiras, dia de sol. Um boneco Roblox de
> bandana no rosto e regata branca, sentado numa cadeira de praia, puxando a vara de pescar com um peixe dourado
> grande pendurado na linha. Do lado, um amigo dormindo numa cadeira debaixo de um guarda-sol listrado, com uma
> pistola no colo. Água azul calma, luz de fim de tarde.

---

## 6. Miniatura — trabalho no posto (1920 × 1080)

Anexe: `prints_v3/icone_sorriso.jpg` (personagem) e `prints_v3/miniatura_assalto.jpg` (a lojinha do posto)

> Imagem 1920×1080, sem texto. Posto de gasolina americano de dia, cobertura branca e bombas. O personagem dos prints
> de boné e colete de frentista, abastecendo um carro popular velho e sorrindo para a câmera com um polegar para cima.
> Dentro do carro, um boneco Roblox de bandana e óculos escuros esperando, com cara de impaciente, braço para fora da
> janela. Céu azul, placa de preço da gasolina ao fundo (sem marca).

---

## 7. Miniatura — briga de bairro (1920 × 1080)

Anexe: `prints_v3/miniatura_briga.jpg`

> Imagem 1920×1080, sem texto. Rua de bairro americano de dia, casas de tijolo e madeira com gramado, palmeiras.
> Em primeiro plano, de costas e de lado, um boneco Roblox de camiseta branca atirando com um fuzil (cápsulas voando).
> Lá no fundo da rua, dois bonecos de outra gangue (roupa vermelha) atirando de volta, escondidos atrás de um carro.
> Sem sangue. Céu azul, luz de tarde.

---

## 8. Miniatura — barbearia (1920 × 1080)

Anexe: `prints_v3/miniatura_barbearia.jpg` (no print ele está de durag: dá para manter a piada do barbeiro sem ter
o que cortar)

> Imagem 1920×1080, sem texto. Barbearia de bairro com piso xadrez, espelhos e cartazes de cortes de cabelo. O
> personagem dos prints sentado na cadeira de barbeiro, coberto com a capa, olhando o espelho. O barbeiro (boneco
> Roblox de bigode e avental) cortando o cabelo com uma máquina, e uma pistola em cima da bancada ao lado dos pentes.
> Um cliente esperando no banco lendo revista. Luz quente de dentro da loja.

---

## 9. Itens da loja de Robux (quadrado, opcional)

Uma de cada vez, **sem texto**, render 3D limpo estilo Roblox, **fundo liso de uma cor clara com um degradê suave**
(sem raios, sem brilho exagerado), o objeto no meio:

- Mansão VIP: mansão branca moderna com piscina e uma coroa dourada pequena no telhado.
- Hipercarro Dourado: carro esportivo dourado, de lado (sem logo de marca).
- AK-47 Dourada: fuzil dourado de lado.
- VIP: um diamante azul com uma coroa dourada pequena em cima.
- Bolsa grande: bolsa preta aberta com maços de dinheiro verde inventado.
- Kit Revanche: pistola, colete à prova de balas e caixas de munição arrumados numa mesa de madeira.

---

## Depois de gerar

1. Confira: sem texto, nada da lista do "não pode", bonecos com cara de Roblox.
2. Salve em `entregas/Capas/gpt/` (ou me mande aqui). Eu ajusto o tamanho e ponho o logo no canto, em português e
   em inglês: `python -X utf8 ferramentas/capas/montar_capas.py entregas/Capas/gpt <saída>`.
3. O ícone e as miniaturas vão no **Creator Hub > seu jogo > Configurações > Ícone / Miniaturas**. Para inglês e
   espanhol, use **Localização** (cada idioma pode ter as suas).
