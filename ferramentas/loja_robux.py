"""
IDs DA LOJA DE ROBUX (pedido do Felipe, 04/12/2026: "todos os itens da loja funcionais e criados de verdade com ID
individual... para conseguirmos gerenciar no futuro").

Cada item da loja (Config.LojaRobux) tem uma `chave` única e um `id` (0 = ainda não criado no Creator Hub).
Game passes e developer products só podem ser criados com o jogo PUBLICADO.

Comandos:
  python ferramentas/loja_robux.py catalogo [catalogo.json]
      Monta a lista de TODOS os itens (passes, produtos e cada aluguel) lendo o Config.lua — ou o JSON que
      ferramentas/studio/loja_robux_catalogo.lua devolve no Studio, se for passado — e escreve
      ferramentas/loja_robux_catalogo.json (usado para criar os itens pelo Open Cloud) e
      entregas/LojaRobux_Itens.md (tabela para o Felipe).
  python ferramentas/loja_robux.py conferir
      Lista os itens do Config que ainda estão com id = 0 e ids repetidos.
  python ferramentas/loja_robux.py preencher <ids.json>
      ids.json = { "MansaoVIP": 123, "MansaoVIP_7d": 456, ... } (chave -> id do Creator Hub).
      Escreve cada id no lugar certo do src/ReplicatedStorage/Config.lua (passes, produtos e aluguéis).
"""
import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CONFIG = RAIZ / "src" / "ReplicatedStorage" / "Config.lua"
CATALOGO = RAIZ / "ferramentas" / "loja_robux_catalogo.json"
TABELA = RAIZ / "entregas" / "LojaRobux_Itens.md"

RE_ITEM = re.compile(r'\{ chave = "(\w+)",.*?\bid = (\d+)')
RE_ALUGUEL = re.compile(r"\{ dias = (\d+), robux = (\d+), id = (\d+) \}")


def ler_config() -> list[str]:
    return CONFIG.read_text(encoding="utf-8").split("\n")


def bloco_loja(linhas: list[str]) -> tuple[int, int]:
    ini = next(i for i, l in enumerate(linhas) if l.startswith("Config.LojaRobux = {"))
    fim = next(i for i in range(ini + 1, len(linhas)) if linhas[i] == "}")
    return ini, fim


def ids_do_config(linhas: list[str]) -> dict[str, int]:
    """chave -> id de tudo que está no bloco Config.LojaRobux (aluguéis como <passe>_<dias>d)."""
    ini, fim = bloco_loja(linhas)
    ids: dict[str, int] = {}
    atual = None
    for l in linhas[ini:fim]:
        m = RE_ITEM.search(l)
        if m:
            atual = m.group(1)
            ids[atual] = int(m.group(2))
        if "aluguel = {" in l and atual:
            for dias, _robux, id_ in RE_ALUGUEL.findall(l):
                ids[f"{atual}_{dias}d"] = int(id_)
    return ids


RE_CAB = re.compile(r'\{ chave = "(\w+)", nome = "([^"]*)", robux = (\d+), id = (\d+).*?efeito = "(\w+)"')
RE_DESC = re.compile(r'desc = "((?:[^"\\]|\\.)*)"')


def catalogo_do_config() -> dict:
    """Mesma lista do loja_robux_catalogo.lua, mas lendo o Config.lua (sem precisar do Studio)."""
    linhas = ler_config()
    ini, fim = bloco_loja(linhas)
    itens, secao, atual, alugueis = [], None, None, []

    def fechar():
        if not atual:
            return
        if not atual["descricao"] and atual["_efeito"] == "dinheiro":
            atual["descricao"] = f"{atual['nome']} direto no seu banco (dinheiro limpo)."
        itens.append(atual)
        for dias, robux, id_ in alugueis:
            itens.append({
                "tipo": "produto", "chave": f"{atual['chave']}_{dias}d", "nome": f"{atual['nome']} ({dias} dias)",
                "descricao": f"Aluguel de {dias} dias: {atual['descricao']}", "robux": int(robux), "id": int(id_),
                "aluguelDe": atual["chave"], "dias": int(dias),
            })

    for l in linhas[ini:fim]:
        if l.strip().startswith("passes = {"):
            secao = "passe"
        elif l.strip().startswith("produtos = {"):
            secao = "produto"
        m = RE_CAB.search(l)
        if m and secao:
            fechar()
            atual = {"tipo": secao, "chave": m.group(1), "nome": m.group(2), "descricao": "", "robux": int(m.group(3)),
                     "id": int(m.group(4)), "_efeito": m.group(5)}
            alugueis = []
        if atual:
            d = RE_DESC.search(l)
            if d:
                atual["descricao"] = re.sub(r"\s+", " ", d.group(1))
            if "aluguel = {" in l:
                alugueis = RE_ALUGUEL.findall(l)
    fechar()
    for i in itens:
        i.pop("_efeito", None)
    vistos, problemas = set(), []
    for i in itens:
        if i["chave"] in vistos:
            problemas.append("chave repetida: " + i["chave"])
        vistos.add(i["chave"])
    return {"itens": itens, "problemas": problemas}


def catalogo(caminho: str | None) -> None:
    dados = json.loads(Path(caminho).read_text(encoding="utf-8")) if caminho else catalogo_do_config()
    if dados.get("problemas"):
        print("PROBLEMAS no catálogo:", *dados["problemas"], sep="\n  ")
    CATALOGO.write_text(json.dumps(dados, ensure_ascii=False, indent=1), encoding="utf-8")
    itens = dados["itens"]
    passes = [i for i in itens if i["tipo"] == "passe"]
    produtos = [i for i in itens if i["tipo"] == "produto"]
    out = [
        "# Loja de Robux — itens para criar no Creator Hub",
        "",
        "Gerado por `ferramentas/loja_robux.py catalogo` a partir do `Config.LojaRobux`. Cada item precisa existir no",
        "Creator Hub com o MESMO preço. A `chave` é como o jogo acha o item; o `id` é o número que o Creator Hub dá.",
        "",
        f"Total: **{len(passes)} game passes** (compra única) e **{len(produtos)} developer products** (compra repetida).",
        "",
        "## Game passes (Creator Hub > Monetização > Passes)",
        "",
        "| Chave | Nome | Robux | ID | Descrição |",
        "|---|---|---|---|---|",
    ]
    for i in passes:
        out.append(f"| {i['chave']} | {i['nome']} | {i['robux']} | {i['id'] or '—'} | {i['descricao']} |")
    out += [
        "",
        "## Developer products (Creator Hub > Monetização > Produtos do desenvolvedor)",
        "",
        "| Chave | Nome | Robux | ID | Descrição |",
        "|---|---|---|---|---|",
    ]
    for i in produtos:
        out.append(f"| {i['chave']} | {i['nome']} | {i['robux']} | {i['id'] or '—'} | {i['descricao']} |")
    TABELA.write_text("\n".join(out) + "\n", encoding="utf-8")
    faltam = sum(1 for i in itens if not i["id"])
    print(f"{len(itens)} itens ({len(passes)} passes, {len(produtos)} produtos); faltam {faltam} ids.")
    print(f"Escrito: {CATALOGO.relative_to(RAIZ)} e {TABELA.relative_to(RAIZ)}")


def conferir() -> int:
    ids = ids_do_config(ler_config())
    faltam = [k for k, v in ids.items() if v == 0]
    vistos: dict[int, str] = {}
    repetidos = []
    for k, v in ids.items():
        if v and v in vistos:
            repetidos.append(f"{k} e {vistos[v]} têm o mesmo id {v}")
        vistos[v] = k
    print(f"{len(ids)} itens no Config.LojaRobux; {len(ids) - len(faltam)} com id, {len(faltam)} sem id.")
    if faltam:
        print("Sem id:", ", ".join(faltam))
    for r in repetidos:
        print("REPETIDO:", r)
    return 1 if repetidos else 0


def preencher(caminho: str) -> None:
    novos: dict[str, int] = {k: int(v) for k, v in json.loads(Path(caminho).read_text(encoding="utf-8")).items()}
    linhas = ler_config()
    ini, fim = bloco_loja(linhas)
    feitos = set()
    atual = None
    for n in range(ini, fim):
        l = linhas[n]
        m = RE_ITEM.search(l)
        if m:
            atual = m.group(1)
            if atual in novos:
                linhas[n] = re.sub(r"\bid = \d+", f"id = {novos[atual]}", l, count=1)
                feitos.add(atual)
        if "aluguel = {" in l and atual:

            def troca(mm: re.Match) -> str:
                chave = f"{atual}_{mm.group(1)}d"
                if chave in novos:
                    feitos.add(chave)
                    return f"{{ dias = {mm.group(1)}, robux = {mm.group(2)}, id = {novos[chave]} }}"
                return mm.group(0)

            linhas[n] = RE_ALUGUEL.sub(troca, linhas[n])
    CONFIG.write_text("\n".join(linhas), encoding="utf-8", newline="\n")
    sobra = set(novos) - feitos
    print(f"{len(feitos)} ids escritos no Config.")
    if sobra:
        print("NÃO achei no Config:", ", ".join(sorted(sobra)))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    cmd = sys.argv[1]
    if cmd == "catalogo":
        catalogo(sys.argv[2] if len(sys.argv) > 2 else None)
    elif cmd == "conferir":
        sys.exit(conferir())
    elif cmd == "preencher":
        preencher(sys.argv[2])
    else:
        print(__doc__)
        sys.exit(1)
