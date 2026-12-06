import os, sys
from PIL import Image, ImageFilter
exec(open('titulo.py').read().split("if __name__")[0])
F = 'final'; S = 'entrega'
os.makedirs(S, exist_ok=True)
def salvar(im, nome): im.convert('RGB').save(os.path.join(S, nome), optimize=True)
# miniaturas: logo pequeno no canto superior esquerdo (a principal já tem o logo grande)
lg = logo(0.55)
salvar(Image.open('miniatura_gangue.png'), '01_miniatura_gangue.png')
for i, n in enumerate(['banco', 'carros', 'mansao', 'posto', 'bairros'], start=2):
    p = os.path.join(F, n + '.png')
    if not os.path.exists(p): continue
    im = Image.open(p).convert('RGBA')
    im.alpha_composite(lg, (28, 18))
    salvar(im, '%02d_miniatura_%s.png' % (i, n))
# ícone: limpo e com "REIS"
p = os.path.join(F, 'icone.png')
if os.path.exists(p):
    ic = Image.open(p).convert('RGBA')
    salvar(ic.resize((512, 512), Image.LANCZOS), '07_icone_A_sem_texto.png')
    a = palavra('REIS', 'fonts/LilitaOne-Regular.ttf', 230,
                [hexc('#fff3b0'), hexc('#ffc93c'), hexc('#f29a12'), hexc('#d9700a')], 20)
    ic.alpha_composite(a, ((ic.width - a.width) // 2, ic.height - a.height - 20))
    salvar(ic.resize((512, 512), Image.LANCZOS), '08_icone_B_com_REIS.png')
for i, n in enumerate(['item_mansao', 'item_carro', 'item_fuzil', 'item_xp', 'item_bolsa', 'item_kit'], start=9):
    p = os.path.join(F, n + '.png')
    if os.path.exists(p):
        salvar(Image.open(p).resize((512, 512), Image.LANCZOS), '%02d_loja_%s.png' % (i, n.replace('item_', '')))
print(sorted(os.listdir(S)))
