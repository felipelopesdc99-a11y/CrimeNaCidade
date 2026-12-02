"""Monta a folha de ícones dos LUGARES (entregas/IconesLugares.png): ícones brancos que flutuam acima dos prédios.

Uso: python ferramentas/assets/montar_icones_lugares.py <pasta com os png>
Ícones: game-icons.net (CC BY 3.0 — crédito em CREDITOS.md). Baixe em
https://game-icons.net/icons/ffffff/transparent/1x1/<autor>/<nome>.png
A ordem da lista ORDEM é a posição na folha (4 colunas, células de 128 px); Config.Mapa.lugares[x].icone
usa o nome da lista.
"""
import os, sys, site
sys.path.append(site.getusersitepackages())
from PIL import Image

ORDEM = ["banco", "armas", "joalheria", "posto", "restaurante", "concessionaria", "clube", "lavajato",
         "lavanderia", "receptador", "esconderijo", "pesqueiro", "delegacia", "prisao"]
CEL, COLS = 128, 4
pasta = sys.argv[1]
linhas = (len(ORDEM) + COLS - 1) // COLS
folha = Image.new("RGBA", (CEL * COLS, CEL * linhas), (0, 0, 0, 0))
for i, nome in enumerate(ORDEM):
    img = Image.open(os.path.join(pasta, nome + ".png")).convert("RGBA").resize((112, 112), Image.LANCZOS)
    x, y = (i % COLS) * CEL + 8, (i // COLS) * CEL + 8
    folha.alpha_composite(img, (x, y))
saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "entregas", "IconesLugares.png")
folha.save(saida)
print("ok", os.path.abspath(saida), folha.size)
