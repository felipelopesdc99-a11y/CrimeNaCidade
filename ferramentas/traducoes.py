"""Gera os dicionários de idioma do jogo a partir de ferramentas/traducoes/*.tsv.

Cada linha do .tsv:   texto em português <TAB> inglês <TAB> espanhol
  - linha vazia ou começando com # = ignorada
  - \\n no texto = quebra de linha
  - MOLDE: chave com %s / %d / %.1f ("Nível %d de %d"). A tradução usa os mesmos % na mesma ordem
    ("Level %d of %d") ou {1} {2} para trocar a ordem ("{2} {1}").
  - espanhol vazio = usa o inglês

Uso:
  python -I -X utf8 ferramentas/traducoes.py            gera src/ReplicatedStorage/Idiomas/en.lua e es.lua
  python -I -X utf8 ferramentas/traducoes.py faltando   lista textos do src/ que (talvez) ainda não têm tradução
"""
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_TSV = os.path.join(RAIZ, 'ferramentas', 'traducoes')
SAIDA = os.path.join(RAIZ, 'src', 'ReplicatedStorage', 'Idiomas')
IDIOMAS = ['en', 'es']
ESP = re.compile(r'%(?!%)[-+0]*\d*\.?\d*[sdifgx]')


def ler():
    dic = {}
    problemas = []
    for nome in sorted(os.listdir(PASTA_TSV)):
        if not nome.endswith('.tsv'):
            continue
        for n, linha in enumerate(open(os.path.join(PASTA_TSV, nome), encoding='utf-8'), 1):
            linha = linha.rstrip('\n').rstrip('\r')
            if not linha.strip() or linha.startswith('#'):
                continue
            partes = linha.split('\t')
            if len(partes) < 2:
                problemas.append(f'{nome}:{n} sem tradução: {linha!r}')
                continue
            pt = partes[0].replace('\\n', '\n')
            en = partes[1].replace('\\n', '\n')
            es = (partes[2] if len(partes) > 2 and partes[2].strip() else partes[1]).replace('\\n', '\n')
            if pt in dic and (dic[pt]['en'] != en or dic[pt]['es'] != es):
                problemas.append(f'{nome}:{n} repetido com outra tradução: {pt!r}')
            nesp = len(ESP.findall(pt))
            for idi, tr in (('en', en), ('es', es)):
                if nesp and '{1}' not in tr and len(ESP.findall(tr)) != nesp:
                    problemas.append(f'{nome}:{n} [{idi}] número de %s/%d diferente: {pt!r} -> {tr!r}')
            dic[pt] = {'en': en, 'es': es}
    return dic, problemas


def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def gerar():
    dic, problemas = ler()
    for p in problemas:
        print('AVISO', p)
    os.makedirs(SAIDA, exist_ok=True)
    for idi in IDIOMAS:
        linhas = [f'-- GERADO por ferramentas/traducoes.py a partir de ferramentas/traducoes/*.tsv. Não edite aqui.',
                  f'-- Dicionário português -> {idi} ({len(dic)} textos). Usado por ReplicatedStorage.Traducao.',
                  'return {']
        for pt in sorted(dic):
            linhas.append(f'\t[{lua_str(pt)}] = {lua_str(dic[pt][idi])},')
        linhas.append('}')
        with open(os.path.join(SAIDA, f'{idi}.lua'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(linhas) + '\n')
    print(f'{len(dic)} textos -> Idiomas/en.lua e es.lua ({len(problemas)} avisos)')
    return 1 if problemas else 0


# ------------------------------------------------------------------ faltando
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
IGNORAR_ARQ = {'MontarCidade.lua', 'MapaCidade.lua', 'IconesItens.lua', 'en.lua', 'es.lua'}


def faltando():
    dic, _ = ler()
    chaves = set(dic)
    minus = {k.lower() for k in chaves}
    vistos = {}
    for root, _, fs in os.walk(os.path.join(RAIZ, 'src')):
        for f in sorted(fs):
            if not f.endswith('.lua') or f in IGNORAR_ARQ:
                continue
            for i, linha in enumerate(open(os.path.join(root, f), encoding='utf-8'), 1):
                s = linha.strip()
                if s.startswith('--') or 'print(' in s or 'warn(' in s or 'GetAttribute' in s:
                    continue
                for m in LIT.finditer(linha):
                    t = m.group(1).replace('\\n', '\n')
                    if not re.search(r'[a-zà-ú]{3,}', t) or not re.search(r'[A-Za-zÀ-ú] |[À-ú]', t):
                        continue
                    if t.startswith(('rbxasset', 'http', 'Enum', '[')):
                        continue
                    nucleo = re.sub(r'^[^\wÀ-ú$]+|[^\wÀ-ú)!?.]+$', '', t)
                    if t in chaves or t.lower() in minus or nucleo in chaves or nucleo.lower() in minus:
                        continue
                    vistos.setdefault(t, f'{f}:{i}')
    for t, onde in vistos.items():
        print(f'{onde}\t{t!r}')
    print(f'{len(vistos)} textos sem tradução direta (moldes e pedaços podem cobrir parte deles)')


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'faltando':
        faltando()
    else:
        sys.exit(gerar())
