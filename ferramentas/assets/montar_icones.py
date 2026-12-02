"""Monta a folha de ícones do celular (entregas/IconesCelular.png) a partir dos PNG do Material Icons.

Uso: python ferramentas/assets/montar_icones.py <pasta com os png baixados>
Ícones: https://github.com/google/material-design-icons (Apache 2.0) — pasta png/<categoria>/<nome>/materialicons/48dp/2x.
A ordem da lista ORDEM é a ordem na folha (4 colunas, células de 128 px); o Lua usa a mesma ordem
(Config.Celular.icones -> índice da célula).
"""
import os, sys, site
sys.path.append(site.getusersitepackages())
from PIL import Image

ORDEM = ["backpack", "star", "assignment", "explore", "directions_car", "groups",
         "emoji_events", "map", "place", "my_location", "navigation", "whatshot",
         # 12 em diante: HUD, menu inicial e janelas (02/12/2026). Só ACRESCENTE no fim: o índice é a posição.
         "favorite", "shield", "bolt", "account_balance", "payments", "male", "female", "face",
         "checkroom", "content_cut", "palette", "person", "shopping_cart", "build", "close", "notifications",
         "home", "timer", "lock", "refresh"]
CEL, COLS = 128, 4
pasta = sys.argv[1]
linhas = (len(ORDEM) + COLS - 1) // COLS
folha = Image.new("RGBA", (CEL * COLS, CEL * linhas), (0, 0, 0, 0))
for i, nome in enumerate(ORDEM):
    img = Image.open(os.path.join(pasta, nome + ".png")).convert("RGBA")
    img = img.resize((104, 104), Image.LANCZOS)
    alfa = img.getchannel("A")
    branco = Image.new("RGBA", img.size, (255, 255, 255, 255))
    branco.putalpha(alfa)  # deixa o desenho branco (o jogo pinta com ImageColor3)
    x, y = (i % COLS) * CEL + 12, (i // COLS) * CEL + 12
    folha.alpha_composite(branco, (x, y))
saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "entregas", "IconesCelular.png")
folha.save(saida)
print("ok", os.path.abspath(saida), folha.size)
