# COMECE AQUI — ligar o jogo no Studio pela primeira vez

Felipe: este arquivo é o passo a passo para sair do "código escrito" para o "jogo rodando".
Siga na ordem. Cada passo tem como saber se funcionou.

Tudo aqui foi conferido na documentação oficial em **01/12/2026**. Se algo na tela estiver
diferente, a tela manda — a Roblox e a Anthropic mudam esses menus.

---

## Passo 1 — Instalar o Claude Code no Windows

Abra o **PowerShell** (tecla Windows, digite "powershell", Enter) e cole:

```
irm https://claude.ai/install.ps1 | iex
```

- **Não** precisa ser Administrador.
- **Não** precisa instalar Node.js.
- O comando fica um tempo **sem mostrar nada** enquanto baixa. É normal, espere.
- Se der o erro `The token '&&' is not a valid statement separator`, você está no PowerShell
  mas colou o comando do CMD. Use o de cima.
- Se der `'irm' is not recognized`, você está no CMD, não no PowerShell. Nesse caso, use:
  ```
  curl -fsSL https://claude.ai/install.cmd -o install.cmd && install.cmd && del install.cmd
  ```

**Recomendado:** instale também o **Git para Windows** (https://git-scm.com/download/win).
É opcional, mas sem ele o Claude Code não usa a ferramenta Bash, que ajuda bastante.

### Confirmar que funcionou
Feche o PowerShell, abra **uma janela nova** e rode:

```
claude --version
```

Tem que aparecer um número de versão. Para um diagnóstico completo:

```
claude doctor
```

### Entrar na conta
Rode `claude` e siga o que abrir no navegador.
⚠ **O plano grátis do claude.ai não dá acesso ao Claude Code.** Precisa de Pro, Max, Ultra,
Team, Enterprise ou Console. Se você usa o app do Claude por assinatura, provavelmente já está ok.

---

## Passo 2 — Colocar a pasta do projeto no PC

Descompacte o `CrimeNaCidade` em algum lugar fácil, por exemplo:

```
C:\Users\<seu-usuario>\CrimeNaCidade
```

Dentro tem que ter: `src/`, `CLAUDE.md`, `ferramentas/`, `default.project.json`.

---

## Passo 3 — Ligar o MCP do Studio

O "MCP" é o que deixa o Claude **ver e mexer no seu Studio** — apertar Play, ler a Saída,
tirar print. Sem isso o Claude trabalha às cegas, que é exatamente o problema de hoje.

1. Abra o **Roblox Studio** com o seu lugar do jogo (o que já tem o **KitCidade** importado).
2. Abra o **Assistente**.
3. Clique em **…** > **Gerenciar Servidores MCP**.
4. Ligue **Ativar Studio como servidor MCP**.
5. Ainda nessa tela, abra **Quick connect** e **ligue o Claude Code**.
   → O Claude Code está na lista oficial de quick connect, então **você não precisa digitar comando nenhum**.
   Se ele não aparecer na lista, instale o Claude Code (Passo 1) e reinicie o Studio.
6. **Feche e abra o Claude Code** para valer a configuração.

### Confirmar que funcionou
Volte em **Assistente > … > Gerenciar Servidores MCP**. Embaixo de "Ativar Studio como servidor MCP"
tem que aparecer um **indicador verde** com o número de clientes conectados.

Se não aparecer: reinicie o Studio **e** o Claude Code, nessa ordem.

⚠ **Aviso da própria Roblox:** um cliente MCP consegue ler e modificar o lugar que está aberto.
Só conecte clientes em que você confia.

---

## Passo 4 — Soltar o Claude no projeto

No PowerShell, entre na pasta e abra o Claude:

```
cd C:\Users\<seu-usuario>\CrimeNaCidade
```

```
claude
```

Com o Studio aberto no seu lugar, mande exatamente isto:

> Leia o CLAUDE.md inteiro. O código em src/ nunca rodou. Use o MCP do Studio para carregar os
> scripts no lugar aberto, apertar Play, ler a Saída e corrigir os erros até o jogo subir limpo.
> Me explique cada erro que achar em português simples.

A partir daí o Claude consegue, sozinho:
- criar/atualizar os scripts no Studio (`multi_edit` cria o script se não existir)
- apertar Play e parar (`start_stop_play`)
- ler a Saída (`get_console_output`)
- tirar print e até gravar vídeo do playtest (`screen_capture`)
- apertar teclas e clicar (`user_keyboard_input`, `user_mouse_input`) — dá para testar de verdade
  o **I** do celular, o **V** da câmera, o **Shift** de correr e o tiro
- salvar o lugar sem publicar (`save_place`)

---

## Antes de qualquer coisa: o que já está garantido

Rode isto na pasta do projeto (precisa do Python instalado):

```
python ferramentas/verificar.py
```

Ele confere os 38 arquivos / 5.833 linhas sem abrir o Studio:
nomes de função entre módulos, chaves do `Config`, canais de `Remotes`, e toda API do Roblox
(`Instance.new`, `GetService`, `IsA`, `Enum.X.Y`) contra o dump oficial da Roblox.

**Em 01/12/2026 passou com 0 problemas.** Isso descarta a maior fonte de erro em código que nunca
rodou: API escrita errado e função que não existe.

**Mas ele não pega:** erro de lógica, ordem de execução, conta de dinheiro errada e peça faltando
no mapa. Isso só aparece apertando Play — que é o Passo 4.

---

## As duas coisas mais prováveis de dar errado no primeiro Play

1. **`[Times] SpawnLocation não encontrado no mapa: SpawnLadroes`**
   O código procura no mapa uma peça `SpawnLocation` chamada **SpawnLadroes**. Se o seu lugar não
   tiver, ninguém nasce no lugar certo. Solução: criar um SpawnLocation com esse nome exato.

2. **A cidade não aparecer.** `MontarCidade.lua` espera os modelos em **ServerStorage > KitCidade**.
   Procure na Saída as linhas que começam com `[Cidade]`. Se os prédios nascerem de costas,
   troque o `FRENTE` em `ferramentas/gerar_cidade.py` para 180 e gere de novo.

Fontes conferidas:
- Instalação do Claude Code: https://code.claude.com/docs/en/setup
- MCP do Studio: https://create.roblox.com/docs/studio/mcp
