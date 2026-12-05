#!/usr/bin/env python3
"""
VERIFICAR — confere o codigo de src/ sem precisar abrir o Studio.

Uso:   python ferramentas/verificar.py
       python ferramentas/verificar.py --api caminho/para/API-Dump.json

Checa 3 coisas (todas validadas com erros injetados de proposito):
 1. Modulos:  Modulo.funcao() que nao existe no arquivo do modulo
 2. Config:   Config.Chave que nao esta definida em Config.lua
 3. Remotes:  Remotes.Canal que nao esta na lista EVENTOS/FUNCOES
 4. API Roblox (se o API-Dump.json estiver disponivel):
    Instance.new / GetService / IsA / FindFirstChildOfClass / Enum.X.Y errados
O dump oficial e baixado de:
 https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json
"""
import os, re, sys, json, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
DUMP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "API-Dump.json")
URL = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json"

if "--api" in sys.argv:
    DUMP = sys.argv[sys.argv.index("--api") + 1]

files = {}
for dp, dn, fn in os.walk(SRC):
    for f in sorted(fn):
        if f.endswith(".lua"):
            p = os.path.join(dp, f)
            files[p] = open(p, encoding="utf-8").read()

def rel(p):
    return os.path.relpath(p, ROOT).replace("\\", "/")

def linha(s, pos):
    return s[:pos].count("\n") + 1

erros = []
def erro(p, s, pos, msg):
    erros.append((rel(p), linha(s, pos), msg))

def bloco(src, inicio):
    """pega o {...} balanceado a partir de inicio"""
    i = src.index("{", inicio); d = 0; j = i
    while j < len(src):
        if src[j] == "{": d += 1
        elif src[j] == "}":
            d -= 1
            if d == 0: break
        j += 1
    return src[i + 1:j]

def nome_modulo(p):
    b = os.path.basename(p)
    for suf in (".server.lua", ".client.lua", ".lua"):
        if b.endswith(suf): return b[:-len(suf)]
    return b

# ---------------------------------------------------- 1. modulos
exports = {}
for p, s in files.items():
    if p.endswith(".server.lua") or p.endswith(".client.lua"): continue
    m = nome_modulo(p)
    ret = re.findall(r"^return\s+([A-Za-z_]\w*)\s*$", s, re.M)
    tbl = ret[0] if ret else m
    names = set(re.findall(r"^function\s+" + re.escape(tbl) + r"\.([A-Za-z_]\w*)", s, re.M))
    names |= set(re.findall(r"^\s*" + re.escape(tbl) + r"\.([A-Za-z_]\w*)\s*=", s, re.M))
    lit = re.search(r"local\s+" + re.escape(tbl) + r"\s*=\s*\{", s)
    if lit:
        for k in re.findall(r"^\s*\[?\"?([A-Za-z_]\w*)\"?\]?\s*=", bloco(s, lit.start()), re.M):
            names.add(k)
    exports.setdefault(m, set()).update(names)  # nomes repetidos (ex.: Flagra/Tutorial servidor e cliente): junta

def arg_require(s, i):
    """le o argumento de require( com parenteses balanceados, a partir do '(' em i"""
    d = 0; j = i
    while j < len(s):
        if s[j] == "(": d += 1
        elif s[j] == ")":
            d -= 1
            if d == 0: return s[i + 1:j]
        j += 1
    return ""

def alvo_require(caminho):
    """ultimo nome do caminho: .Modulo  ou  WaitForChild("Modulo")"""
    c = caminho.strip().rstrip(")")
    m = re.findall(r'(?:WaitForChild|FindFirstChild)\(\s*"([^"]+)"', c)
    n = re.findall(r"\.\s*([A-Za-z_]\w*)\s*$", c)
    if n: return n[-1]
    if m: return m[-1]
    n2 = re.findall(r"^([A-Za-z_]\w*)$", c)
    return n2[0] if n2 else None

for p, s in files.items():
    locais = {}
    for mo in re.finditer(r"local\s+([A-Za-z_]\w*)\s*=\s*require\s*(\()", s):
        var = mo.group(1)
        caminho = arg_require(s, mo.start(2))
        alvo = alvo_require(caminho)
        if alvo:
            locais[var] = alvo
            if alvo not in exports and alvo != "MontarCidade":
                erro(p, s, mo.start(), f"require aponta para modulo inexistente: {alvo}")
    for mo in re.finditer(r"\b([A-Za-z_]\w*)\.([A-Za-z_]\w*)\s*\(", s):
        var, membro = mo.group(1), mo.group(2)
        tgt = locais.get(var)
        if tgt in exports and membro not in exports[tgt]:
            erro(p, s, mo.start(), f"{var}.{membro}() nao existe em {tgt}.lua")

# ---------------------------------------------------- 2. Config
cfg_path = os.path.join(SRC, "ReplicatedStorage", "Config.lua")
cfg = files[cfg_path]
chaves = set(re.findall(r"^Config\.([A-Za-z_]\w*)\s*=", cfg, re.M))
chaves |= set(re.findall(r"^function\s+Config\.([A-Za-z_]\w*)", cfg, re.M))
for p, s in files.items():
    if p == cfg_path: continue
    for mo in re.finditer(r"\bConfig\.([A-Za-z_]\w*)", s):
        if mo.group(1) not in chaves:
            erro(p, s, mo.start(), f"Config.{mo.group(1)} nao existe em Config.lua")

# ---------------------------------------------------- 3. Remotes
rem_path = os.path.join(SRC, "ServerScriptService", "Servicos", "Remotes.lua")
rem = files[rem_path]
canais = {"Cores", "notificar", "notificarTodos"}
for lst in re.findall(r"local (?:EVENTOS|FUNCOES)\s*=\s*\{([^}]*)\}", rem):
    canais |= set(re.findall(r'"([^"]+)"', lst))
for p, s in files.items():
    for mo in re.finditer(r"\bRemotes[\.:]([A-Za-z_]\w*)", s):
        if mo.group(1) not in canais:
            erro(p, s, mo.start(), f"Remotes.{mo.group(1)} nao esta na lista de canais")

# ---------------------------------------------------- 3b. %% fora de string
# "%%" so faz sentido DENTRO de uma string Lua (escape de "%" no :format).
# Fora de string, "i %% 60" e ERRO DE SINTAXE e o arquivo nem compila.
# Dentro de string, "%%d" quase sempre e engano: a pessoa queria "%d".
# (Esse bug real existiu em MontarCidade.lua: o gerador escapava %% num
#  bloco de texto que nao passava por formatacao do Python.)
def fora_de_string(linha, pos):
    """True se a coluna pos da linha esta fora de string e fora de comentario"""
    i = 0; q = None
    while i < len(linha):
        c = linha[i]
        if q is None:
            if linha.startswith("--", i): return i > pos
            if c in ('"', "'"): q = c
            elif linha.startswith("[[", i):
                q = "]]"; i += 1
        else:
            if q == "]]":
                if linha.startswith("]]", i): q = None; i += 1
            elif c == "\\": i += 1
            elif c == q: q = None
        if i == pos: return q is None
        i += 1
    return q is None

for p_, s_ in files.items():
    for n, linha in enumerate(s_.split("\n"), start=1):
        for mo in re.finditer(r"%%", linha):
            if fora_de_string(linha, mo.start()):
                erros.append((rel(p_), n,
                    "'%%' FORA de string e erro de sintaxe Luau (o arquivo nao compila). "
                    "Deveria ser '%'?  ->  " + linha.strip()[:70]))
            elif re.match(r"%%[dsfiqxgeEG]", linha[mo.start():]):
                erros.append((rel(p_), n,
                    "'%%" + linha[mo.start()+2] + "' dentro de string imprime literalmente "
                    "'%" + linha[mo.start()+2] + "'. Queria '%" + linha[mo.start()+2] + "'?  ->  " + linha.strip()[:60]))

# ---------------------------------------------------- 4. API do Roblox
api = None
if not os.path.exists(DUMP):
    try:
        print("baixando API-Dump.json do Roblox...")
        urllib.request.urlretrieve(URL, DUMP)
    except Exception as e:
        print("  (nao deu para baixar o dump, pulando a checagem de API:", e, ")")
if os.path.exists(DUMP):
    api = json.load(open(DUMP, encoding="utf-8"))

if api:
    classes = {c["Name"]: c for c in api["Classes"]}
    criaveis = {n for n, c in classes.items() if "NotCreatable" not in (c.get("Tags") or [])}
    servicos = {n for n, c in classes.items() if "Service" in (c.get("Tags") or [])}
    enums = {e["Name"]: {i["Name"] for i in e["Items"]} for e in api["Enums"]}
    for p, s in files.items():
        for mo in re.finditer(r'Instance\.new\(\s*"([^"]+)"', s):
            n = mo.group(1)
            if n not in classes: erro(p, s, mo.start(), f'Instance.new("{n}") — classe nao existe')
            elif n not in criaveis: erro(p, s, mo.start(), f'Instance.new("{n}") — nao e criavel')
        for mo in re.finditer(r'GetService\(\s*"([^"]+)"', s):
            n = mo.group(1)
            if n not in classes: erro(p, s, mo.start(), f'GetService("{n}") nao existe')
            elif n not in servicos: erro(p, s, mo.start(), f'GetService("{n}") nao e servico')
        for mo in re.finditer(r'(?::IsA|FindFirstChildOfClass|FindFirstAncestorOfClass)\(\s*"([^"]+)"', s):
            n = mo.group(1)
            if n not in classes and n not in ("Vector3", "CFrame", "number", "string", "boolean"):
                erro(p, s, mo.start(), f'"{n}" nao e uma classe do Roblox')
        for mo in re.finditer(r"\bEnum\.([A-Za-z_]\w*)\.([A-Za-z_]\w*)", s):
            e, i = mo.group(1), mo.group(2)
            if e not in enums: erro(p, s, mo.start(), f"Enum.{e} nao existe")
            elif i not in enums[e]:
                erro(p, s, mo.start(), f"Enum.{e}.{i} nao existe (validos: {', '.join(sorted(enums[e])[:6])}...)")

# ---------------------------------------------------- resultado
erros = sorted(set(erros))
print()
print(f"{len(files)} arquivos .lua verificados" + ("" if api else "  (sem checagem de API)"))
if not erros:
    print("RESULTADO: nenhum problema encontrado ✔")
else:
    print(f"RESULTADO: {len(erros)} problema(s):\n")
    for f, l, m in erros:
        print(f"  {f}:{l}")
        print(f"      {m}")
sys.exit(1 if erros else 0)
