"""Coloca o logo 'REIS DA CIDADE' (feito em camadas, como num editor de imagem) em cima de um render."""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

def gradiente(w, h, cores):
    g = Image.new('RGB', (1, h))
    n = len(cores) - 1
    for y in range(h):
        t = y / max(1, h - 1) * n
        i = min(int(t), n - 1); f = t - i
        a, b = cores[i], cores[i + 1]
        g.putpixel((0, y), tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3)))
    return g.resize((w, h))

def hexc(h): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def palavra(texto, fonte, tam, preenchimento, contorno=16, cor_contorno='#1b0f2e'):
    f = ImageFont.truetype(fonte, tam)
    l, t, r, b = f.getbbox(texto)
    w, h = r - l + contorno * 2 + 20, b - t + contorno * 2 + 30
    m = Image.new('L', (w, h), 0)
    ImageDraw.Draw(m).text((contorno + 10 - l, contorno + 10 - t), texto, font=f, fill=255)
    borda = m.filter(ImageFilter.MaxFilter(contorno * 2 + 1))
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    # sombra
    sombra = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    sombra.paste((10, 5, 25, 170), (0, 0), borda)
    out.alpha_composite(sombra.transform(sombra.size, Image.AFFINE, (1, 0, 0, 0, 1, -10)))
    out.paste(hexc(cor_contorno) + (255,), (0, 0), borda)
    # "volume": faixa mais escura embaixo da letra
    m2 = ImageChops.offset(m, 0, 7)
    out.paste(hexc('#8a4a06') + (255,), (0, 0), m2)
    g = gradiente(w, h, preenchimento).convert('RGBA')
    out.paste(g, (0, 0), m)
    # brilho fino em cima (só na metade de cima das letras)
    luz = Image.new('L', (w, h), 0)
    ImageDraw.Draw(luz).rectangle((0, 0, w, contorno + 10 + (b - t) * 0.42), fill=70)
    luz = ImageChops.multiply(luz, m)
    out.paste((255, 255, 255, 255), (0, 0), luz)
    return out

def coroa(larg):
    h = int(larg * 0.62)
    im = Image.new('RGBA', (larg + 40, h + 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    o = 20
    pts = [(o, o + h), (o, o + h * 0.35), (o + larg * 0.25, o + h * 0.62), (o + larg * 0.5, o + 0),
           (o + larg * 0.75, o + h * 0.62), (o + larg, o + h * 0.35), (o + larg, o + h)]
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    borda = m.filter(ImageFilter.MaxFilter(17))
    im.paste(hexc('#1b0f2e') + (255,), (0, 0), borda)
    im.paste(gradiente(*im.size, [hexc('#fff1a8'), hexc('#f4b326'), hexc('#c2700b')]).convert('RGBA'), (0, 0), m)
    for x, y in ((o, o + h * 0.35), (o + larg * 0.5, o), (o + larg, o + h * 0.35)):
        d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=hexc('#fff1a8'), outline=hexc('#1b0f2e'), width=6)
    return im

def logo(escala=1.0):
    F = 'fonts/LilitaOne-Regular.ttf'
    ouro = [hexc('#fff3b0'), hexc('#ffc93c'), hexc('#f29a12'), hexc('#d9700a')]
    a = palavra('REIS', F, int(210 * escala), ouro, int(18 * escala))
    b = palavra('DA CIDADE', F, int(96 * escala), [hexc('#ffffff'), hexc('#e9e4ff'), hexc('#c9bdf5')], int(13 * escala))
    c = coroa(int(120 * escala))
    W = max(a.width, b.width) + 40
    H = c.height + a.height + b.height - int(70 * escala)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    out.alpha_composite(c, ((W - c.width) // 2, 0))
    ya = c.height - int(48 * escala)
    out.alpha_composite(a, ((W - a.width) // 2, ya))
    out.alpha_composite(b, ((W - b.width) // 2, ya + a.height - int(30 * escala)))
    return out.rotate(3, resample=Image.BICUBIC, expand=True)

if __name__ == '__main__':
    fundo, saida = sys.argv[1], sys.argv[2]
    pos = sys.argv[3] if len(sys.argv) > 3 else 'topo'
    im = Image.open(fundo).convert('RGBA')
    lg = logo(1.0)
    if pos == 'topo':
        im.alpha_composite(lg, ((im.width - lg.width) // 2, 10))
    im.convert('RGB').save(saida, quality=95)
