"""
Monta as CAPAS da página do jogo (ícone 512x512 e miniaturas 1920x1080) a partir de prints do Studio.
Estilo das capas dos jogos de cidade mais jogados: personagem grande com arma, cores fortes, título gordo
com contorno preto e sombra 3D colorida, levemente inclinado, e uma coroa (o jogo é "Reis da Cidade").

Uso:  python -X utf8 ferramentas/capas/montar_capas.py <pasta_prints> <pasta_saida>
Na pasta de prints (PNG/JPG), os nomes dizem o uso:
  icone_*.png      -> vira ícone (corta quadrado no centro do personagem: veja FOCO)
  miniatura_*.png  -> vira miniatura 16:9
Gera cada um em pt ("REIS DA CIDADE") e en ("KINGS OF THE CITY").
Só usa fontes do Windows (Impact / Arial Black).
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageChops

FONTES = "C:/Windows/Fonts"
F_TITULO = os.path.join(FONTES, "impact.ttf")
F_FAIXA = os.path.join(FONTES, "ariblk.ttf")

TITULOS = {
    "pt": ("REIS DA", "CIDADE"),
    "en": ("KINGS OF", "THE CITY"),
}
FAIXAS = {
    "pt": "ROUBE · DOMINE · REINE",
    "en": "ROB · RULE · REIGN",
}
# ponto de interesse (0..1) de cada print para o corte quadrado do ícone: nome do arquivo -> (x, y)
FOCO = {}

VERMELHO = (214, 32, 38)
VERMELHO_ESCURO = (120, 10, 16)
OURO = (255, 196, 40)
OURO_ESCURO = (170, 104, 0)


def tratar_fundo(img):
    """Contraste e cor mais fortes + vinheta (cara de capa, não de print)."""
    img = img.convert("RGB")
    img = ImageEnhance.Contrast(img).enhance(1.18)
    img = ImageEnhance.Color(img).enhance(1.35)
    img = ImageEnhance.Sharpness(img).enhance(1.3)
    w, h = img.size
    vinheta = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(vinheta)
    for i in range(60):
        k = i / 60
        d.ellipse((-w * 0.35 + k * w * 0.3, -h * 0.35 + k * h * 0.3, w * 1.35 - k * w * 0.3, h * 1.35 - k * h * 0.3),
                  fill=int(255 * k))
    vinheta = vinheta.filter(ImageFilter.GaussianBlur(w / 20))
    escuro = ImageEnhance.Brightness(img).enhance(0.35)
    return Image.composite(img, escuro, vinheta)


def coroa(tam, cor=OURO, cor2=OURO_ESCURO):
    """Coroa de 5 pontas desenhada (sem precisar de imagem de fora)."""
    W, H = tam, int(tam * 0.72)
    img = Image.new("RGBA", (W + 40, H + 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    o = 20
    base_y = o + H
    pts = [(o, base_y), (o, o + H * 0.25), (o + W * 0.22, o + H * 0.55), (o + W * 0.5, o),
           (o + W * 0.78, o + H * 0.55), (o + W, o + H * 0.25), (o + W, base_y)]
    contorno = Image.new("RGBA", img.size, (0, 0, 0, 0))
    dc = ImageDraw.Draw(contorno)
    dc.polygon(pts, fill=(0, 0, 0, 255))
    contorno = contorno.filter(ImageFilter.MaxFilter(15))
    img.alpha_composite(contorno)
    d.polygon(pts, fill=cor2)
    pts2 = [(x, y - H * 0.06) for x, y in pts]
    d.polygon(pts2, fill=cor)
    d.rectangle((o, base_y - H * 0.22, o + W, base_y), fill=cor2)
    for k in (0.0, 0.5, 1.0):  # bolinhas nas pontas
        cx = o + W * k
        cy = o + (0 if k == 0.5 else H * 0.25) - H * 0.06
        r = W * 0.07
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=cor, outline=(0, 0, 0), width=4)
    for k in (0.25, 0.5, 0.75):  # joias na faixa
        cx, cy, r = o + W * k, base_y - H * 0.11, W * 0.055
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=VERMELHO, outline=(60, 0, 0), width=3)
    return img


def texto_capa(texto, tam, cor_topo=(255, 255, 255), cor_base=(222, 226, 236), extrusao=VERMELHO,
               extrusao2=VERMELHO_ESCURO, contorno=0.11, prof=0.12, fonte=F_TITULO):
    """Uma linha de título: miolo com degradê, contorno preto grosso e 'bloco 3D' para baixo/direita."""
    f = ImageFont.truetype(fonte, tam)
    l, t, r, b = f.getbbox(texto)
    tw, th = r - l, b - t
    c = int(tam * contorno)
    p = int(tam * prof)
    W, H = tw + 2 * c + p + 40, th + 2 * c + p + 40
    ox, oy = 20 + c - l, 20 + c - t

    def mascara(dx=0, dy=0, engorda=0):
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).text((ox + dx, oy + dy), texto, font=f, fill=255,
                               stroke_width=engorda, stroke_fill=255)
        return m

    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # bloco 3D: várias cópias andando na diagonal (escuro atrás, claro na frente)
    for i in range(p, 0, -1):
        k = i / p
        cor = tuple(int(extrusao2[j] * k + extrusao[j] * (1 - k)) for j in range(3))
        camada = Image.new("RGBA", (W, H), cor + (255,))
        img.paste(camada, (0, 0), mascara(i * 0.55, i, c))
    # contorno preto
    preto = Image.new("RGBA", (W, H), (12, 12, 16, 255))
    img.paste(preto, (0, 0), mascara(0, 0, c))
    # miolo com degradê vertical
    grad = Image.new("RGBA", (W, H))
    gd = ImageDraw.Draw(grad)
    for y in range(H):
        k = min(max((y - oy) / max(th, 1), 0), 1)
        gd.line([(0, y), (W, y)], fill=tuple(int(cor_topo[j] * (1 - k) + cor_base[j] * k) for j in range(3)) + (255,))
    img.paste(grad, (0, 0), mascara())
    # brilho no topo das letras
    mb = ImageChops.multiply(mascara(), Image.linear_gradient("L").resize((W, H)).point(lambda v: 255 if v < 110 else 0))
    brilho = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    brilho.putalpha(mb.point(lambda v: v * 70 // 255))
    img.alpha_composite(brilho)
    return img.crop(img.getbbox())


def titulo(lang, largura, girar=-4, cor_extrusao=VERMELHO):
    """Bloco do título: linha pequena em cima, linha GRANDE embaixo, coroa em cima, levemente girado."""
    l1, l2 = TITULOS[lang]
    grande = texto_capa(l2, 400, extrusao=cor_extrusao)
    pequena = texto_capa(l1, 230, cor_topo=(255, 236, 140), cor_base=OURO, extrusao=(60, 40, 0), extrusao2=(20, 10, 0))
    esc = largura / grande.width
    grande = grande.resize((int(grande.width * esc), int(grande.height * esc)), Image.LANCZOS)
    pequena = pequena.resize((int(pequena.width * esc), int(pequena.height * esc)), Image.LANCZOS)
    cr = coroa(int(grande.height * 0.62))
    W = max(grande.width, pequena.width)
    H = cr.height + pequena.height + grande.height
    bloco = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # coroa centrada em cima da linha pequena, encostando nela
    y_peq = int(cr.height * 0.78)
    bloco.alpha_composite(cr, ((W - cr.width) // 2, 0))
    bloco.alpha_composite(pequena, ((W - pequena.width) // 2, y_peq))
    bloco.alpha_composite(grande, ((W - grande.width) // 2, y_peq + pequena.height - int(grande.height * 0.12)))
    bloco = bloco.crop(bloco.getbbox())
    bloco = bloco.rotate(-girar, resample=Image.BICUBIC, expand=True)
    # sombra suave atrás do título (destaca do fundo)
    sombra = Image.new("RGBA", bloco.size, (0, 0, 0, 0))
    sombra.paste((0, 0, 0, 170), (0, 0), bloco.split()[3])
    sombra = sombra.filter(ImageFilter.GaussianBlur(18))
    final = Image.new("RGBA", bloco.size, (0, 0, 0, 0))
    final.alpha_composite(sombra, (0, 0))
    final.alpha_composite(bloco)
    return final


def faixa(texto, altura):
    f = ImageFont.truetype(F_FAIXA, int(altura * 0.55))
    l, t, r, b = f.getbbox(texto)
    W = r - l + altura * 1.2
    img = Image.new("RGBA", (int(W) + 8, altura + 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((4, 4, W + 4, altura + 4), radius=altura // 4, fill=(16, 16, 20, 230), outline=OURO, width=max(3, altura // 14))
    d.text((4 + (W - (r - l)) / 2 - l, 4 + (altura - (b - t)) / 2 - t), texto, font=f, fill=(255, 255, 255))
    return img


def cortar(img, proporcao, foco=(0.5, 0.5)):
    w, h = img.size
    if w / h > proporcao:
        nw = int(h * proporcao)
        x = int(min(max(foco[0] * w - nw / 2, 0), w - nw))
        return img.crop((x, 0, x + nw, h))
    nh = int(w / proporcao)
    y = int(min(max(foco[1] * h - nh / 2, 0), h - nh))
    return img.crop((0, y, w, y + nh))


def fazer_icone(fundo, lang, saida, foco=(0.5, 0.5), cor=VERMELHO):
    base = tratar_fundo(cortar(fundo, 1, foco)).resize((1024, 1024), Image.LANCZOS).convert("RGBA")
    # escurece a parte de baixo, onde fica o título
    grad = Image.linear_gradient("L").resize((1024, 1024)).point(lambda v: max(0, v - 120) * 2)
    base.paste((0, 0, 0, 255), (0, 0), grad.point(lambda v: int(v * 0.75)))
    t = titulo(lang, 900, cor_extrusao=cor)
    # título baixo e compacto: o rosto e a arma ficam livres em cima
    if t.height > 370:
        t = t.resize((int(t.width * 370 / t.height), 370), Image.LANCZOS)
    base.alpha_composite(t, ((1024 - t.width) // 2, 1024 - t.height - 26))
    base.convert("RGB").resize((512, 512), Image.LANCZOS).save(saida, quality=95)


def fazer_miniatura(fundo, lang, saida, foco=(0.5, 0.5), lado="esquerda", cor=VERMELHO):
    base = tratar_fundo(cortar(fundo, 16 / 9, foco)).resize((1920, 1080), Image.LANCZOS).convert("RGBA")
    # escurece o lado do título
    g = Image.linear_gradient("L").rotate(90 if lado == "esquerda" else -90).resize((1920, 1080))
    base.paste((0, 0, 0, 255), (0, 0), g.point(lambda v: int(max(0, v - 90) * 0.9)))
    t = titulo(lang, 820, cor_extrusao=cor)
    x = 70 if lado == "esquerda" else 1920 - t.width - 70
    base.alpha_composite(t, (x, 80))
    fx = faixa(FAIXAS[lang], 78)
    base.alpha_composite(fx, (x + (t.width - fx.width) // 2, 80 + t.height + 20))
    base.convert("RGB").save(saida, quality=95)


if __name__ == "__main__":
    entrada, saida = sys.argv[1], sys.argv[2]
    os.makedirs(saida, exist_ok=True)
    cores = [VERMELHO, (30, 110, 230), (140, 40, 200), (230, 120, 0)]
    n = 0
    for nome in sorted(os.listdir(entrada)):
        if not nome.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        img = Image.open(os.path.join(entrada, nome))
        base = os.path.splitext(nome)[0]
        foco = FOCO.get(base, (0.5, 0.45))
        cor = cores[n % len(cores)]
        for lang in TITULOS:
            if base.startswith("icone"):
                fazer_icone(img, lang, os.path.join(saida, f"{base}_{lang}.png"), foco, cor)
            elif base.startswith("miniatura"):
                lado = "direita" if base.endswith("_d") else "esquerda"
                fazer_miniatura(img, lang, os.path.join(saida, f"{base}_{lang}.png"), foco, lado, cor)
        n += 1
    print("capas prontas em", saida)
