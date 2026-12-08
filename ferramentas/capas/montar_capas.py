"""
Monta as CAPAS da página do jogo (ícone 512x512 e miniaturas 1920x1080) a partir de prints do Studio.
Estilo das capas dos jogos de cidade mais jogados: personagem grande com arma, cores fortes, título gordo
com contorno preto e sombra 3D colorida, levemente inclinado, e uma coroa (o jogo é "Reis da Cidade").

Uso:  python -X utf8 ferramentas/capas/montar_capas.py <pasta_prints> <pasta_saida> [--estilo1 | --estilo2]
      python -X utf8 ferramentas/capas/montar_capas.py <pasta> --logo   (só o logo transparente, pt e en)
Padrão = ESTILO 3 (08/12/2026): a imagem quase sem mexer e o logo pequeno no canto de baixo à esquerda.
--estilo2 = letreiro grande inclinado com faixa vermelha; --estilo1 = o primeiro (07/12).
Imagens com outro nome (as do GPT) viram ícone se forem quadradas e miniatura se não.
Na pasta de prints (PNG/JPG), os nomes dizem o uso:
  icone_*.png      -> vira ícone (corta quadrado no centro do personagem: veja FOCO)
  miniatura_*.png  -> vira miniatura 16:9 (nome terminado em _d = título à direita; _t = título no alto)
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
FOCO = {
    # (x, y[, zoom]): zoom < 1 corta um pedaço menor (aproxima) -> no ícone o rosto e a arma sobem e o título não cobre
    "icone_1_deagle": (0.55, 0.56, 0.8), "icone_2_noite": (0.56, 0.56, 0.8),
    "miniatura_1_deagle": (0.62, 0.5), "miniatura_2_noite": (0.62, 0.5), "miniatura_3_gangue_t": (0.55, 0.5),
}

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



# ---------------------------------------------------------------------------------------------------------------
# ESTILO 2 (08/12/2026, inspirado nas capas que o Felipe mandou): letreiro gordo e INCLINADO, branco com contorno
# preto grosso; a 2ª palavra vai numa FAIXA VERMELHA inclinada; coroinha em cima. O título fica EMBAIXO no ícone.
# ---------------------------------------------------------------------------------------------------------------
INCLINACAO = 0.2  # itálico (quanto a letra deita para a direita)


def inclinar(img, s=INCLINACAO):
    """Deita a imagem para a direita (itálico) sem cortar."""
    w, h = img.size
    extra = int(abs(s) * h)
    nova = Image.new("RGBA", (w + extra, h), (0, 0, 0, 0))
    nova.paste(img, (extra, 0))
    return nova.transform(nova.size, Image.AFFINE, (1, s, 0, 0, 1, 0), resample=Image.BICUBIC)


def palavra(texto, tam, cor=(255, 255, 255), contorno=0.1, fonte=F_TITULO, sombra=(0, 0, 0)):
    """Texto branco com contorno preto grosso e sombra dura para baixo (sem degradê: igual às capas grandes)."""
    f = ImageFont.truetype(fonte, tam)
    l, t, r, b = f.getbbox(texto)
    c = int(tam * contorno)
    sd = int(tam * 0.07)
    W, H = r - l + 2 * c + sd + 20, b - t + 2 * c + sd + 20
    ox, oy = 10 + c - l, 10 + c - t
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.text((ox + sd * 0.6, oy + sd), texto, font=f, fill=sombra + (255,), stroke_width=c, stroke_fill=sombra + (255,))
    d.text((ox, oy), texto, font=f, fill=(10, 10, 12, 255), stroke_width=c, stroke_fill=(10, 10, 12, 255))
    d.text((ox, oy), texto, font=f, fill=cor + (255,))
    # brilho leve no alto das letras
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).text((ox, oy), texto, font=f, fill=255)
    corte = Image.linear_gradient("L").resize((W, H)).point(lambda v: 60 if v < 120 else 0)
    brilho = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    brilho.putalpha(ImageChops.multiply(m, corte))
    img.alpha_composite(brilho)
    return img.crop(img.getbbox())


def faixa_vermelha(conteudo, folga=0.16):
    """Paralelogramo vermelho com borda preta e 'degrau' escuro embaixo, com o conteúdo no meio."""
    w, h = conteudo.size
    px, py = int(h * folga * 1.6), int(h * folga)
    W, H = w + 2 * px, h + 2 * py
    s = int(H * INCLINACAO)
    borda = max(6, H // 14)
    prof = max(8, H // 9)
    img = Image.new("RGBA", (W + s + 2 * borda + 4, H + prof + 2 * borda + 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    o = borda + 2

    def para(dx, dy, cor):
        pts = [(o + s + dx, o + dy), (o + s + W + dx, o + dy), (o + W + dx, o + H + dy), (o + dx, o + H + dy)]
        d.polygon(pts, fill=cor)
        return pts
    pts = para(0, prof, (10, 10, 12))
    d.line(pts + [pts[0]], fill=(10, 10, 12), width=borda * 2)
    para(0, prof * 0.55, VERMELHO_ESCURO)
    pts = para(0, 0, VERMELHO)
    d.line(pts + [pts[0]], fill=(10, 10, 12), width=borda * 2)
    # faixa clara no alto (brilho)
    d.polygon([(o + s, o + borda), (o + s + W, o + borda), (o + s + W - s * 0.18, o + H * 0.18), (o + s * 0.82, o + H * 0.18)],
              fill=(240, 70, 70))
    img.alpha_composite(conteudo, (o + (W + s - w) // 2, o + (H - h) // 2 - prof // 6))
    return img


def titulo2(lang, largura, girar=-3):
    l1, l2 = TITULOS[lang]
    cima = inclinar(palavra(l1, 300))
    baixo = faixa_vermelha(inclinar(palavra(l2, 400)))
    esc = largura / baixo.width
    baixo = baixo.resize((int(baixo.width * esc), int(baixo.height * esc)), Image.LANCZOS)
    cima = cima.resize((int(cima.width * esc * 0.9), int(cima.height * esc * 0.9)), Image.LANCZOS)
    cr = coroa(int(cima.height * 0.62))
    W = max(baixo.width, cima.width)
    y_cima = int(cr.height * 0.62)
    H = y_cima + cima.height + baixo.height
    bloco = Image.new("RGBA", (W + 40, H + 40), (0, 0, 0, 0))
    x_cima = int(W * 0.06)
    bloco.alpha_composite(cr, (x_cima + int(cima.width * 0.12), 0))
    bloco.alpha_composite(baixo, ((W - baixo.width) // 2, y_cima + cima.height - int(baixo.height * 0.12)))
    bloco.alpha_composite(cima, (x_cima, y_cima))
    bloco = bloco.crop(bloco.getbbox()).rotate(-girar, resample=Image.BICUBIC, expand=True)
    sombra = Image.new("RGBA", bloco.size, (0, 0, 0, 0))
    sombra.paste((0, 0, 0, 200), (0, 0), bloco.split()[3])
    sombra = sombra.filter(ImageFilter.GaussianBlur(22))
    final = Image.new("RGBA", bloco.size, (0, 0, 0, 0))
    final.alpha_composite(sombra)
    final.alpha_composite(bloco)
    return final


def tratar2(img):
    """Cor forte e contraste, vinheta leve (o print já vem com a luz de cinema)."""
    img = img.convert("RGB")
    img = ImageEnhance.Contrast(img).enhance(1.12)
    img = ImageEnhance.Color(img).enhance(1.25)
    img = ImageEnhance.Sharpness(img).enhance(1.4)
    w, h = img.size
    vinheta = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(vinheta)
    for i in range(50):
        k = i / 50
        d.ellipse((-w * 0.3 + k * w * 0.25, -h * 0.3 + k * h * 0.25, w * 1.3 - k * w * 0.25, h * 1.3 - k * h * 0.25), fill=int(255 * k))
    vinheta = vinheta.filter(ImageFilter.GaussianBlur(w / 18))
    return Image.composite(img, ImageEnhance.Brightness(img).enhance(0.55), vinheta)


def fazer_icone2(fundo, lang, saida, foco=(0.5, 0.5)):
    base = tratar2(cortar(fundo, 1, foco)).resize((1024, 1024), Image.LANCZOS).convert("RGBA")
    grad = Image.linear_gradient("L").resize((1024, 1024)).point(lambda v: max(0, v - 140) * 2)
    base.paste((0, 0, 0, 255), (0, 0), grad.point(lambda v: int(v * 0.7)))
    t = titulo2(lang, 940)
    if t.height > 380:
        t = t.resize((int(t.width * 380 / t.height), 380), Image.LANCZOS)
    base.alpha_composite(t, ((1024 - t.width) // 2, 1024 - t.height - 6))
    base.convert("RGB").resize((512, 512), Image.LANCZOS).save(saida, quality=95)


def fazer_miniatura2(fundo, lang, saida, foco=(0.5, 0.5), lado="esquerda", topo=False):
    base = tratar2(cortar(fundo, 16 / 9, foco)).resize((1920, 1080), Image.LANCZOS).convert("RGBA")
    g = Image.linear_gradient("L").rotate(90 if lado == "esquerda" else -90).resize((1920, 1080))
    base.paste((0, 0, 0, 255), (0, 0), g.point(lambda v: int(max(0, v - 110) * 0.75)))
    t = titulo2(lang, 640 if topo else 900)
    x = 60 if lado == "esquerda" else 1920 - t.width - 60
    y = 40 if topo else 1080 - t.height - 150
    base.alpha_composite(t, (x, y))
    if not topo:  # no alto a faixa cobriria quem está embaixo
        fx = faixa(FAIXAS[lang], 72)
        base.alpha_composite(fx, (x + (t.width - fx.width) // 2, y + t.height + 12))
    base.convert("RGB").save(saida, quality=95)


# ---------- ESTILO 3 (08/12/2026): "mais de boa", igual às capas de referência do Felipe ----------
# A imagem é a cena; o nome do jogo fica PEQUENO num canto (palavra de cima branca, de baixo vermelha, contorno
# preto, um pouco inclinado), cor quase sem mexer e sem vinheta.

def logo3(lang, largura=1200, coroa_peq=True):
    l1, l2 = TITULOS[lang]
    cima = inclinar(palavra(l1, 260, contorno=0.13))
    baixo = inclinar(palavra(l2, 330, cor=(236, 34, 40), contorno=0.13))
    W = max(cima.width, baixo.width)
    cr = coroa(int(cima.height * 0.45)) if coroa_peq else None
    y0 = int(cr.height * 0.55) if cr else 0
    H = y0 + cima.height + baixo.height
    bloco = Image.new("RGBA", (W + 20, H + 20), (0, 0, 0, 0))
    if cr:
        bloco.alpha_composite(cr, (int(cima.width * 0.06), 0))
    bloco.alpha_composite(baixo, (0, y0 + cima.height - int(baixo.height * 0.2)))
    bloco.alpha_composite(cima, (int(baixo.height * 0.05), y0))
    bloco = bloco.crop(bloco.getbbox()).rotate(4, resample=Image.BICUBIC, expand=True)
    esc = largura / bloco.width
    return bloco.resize((largura, int(bloco.height * esc)), Image.LANCZOS)


def tratar3(img):
    """Quase nada: só um pouco de nitidez e cor (a cena tem de parecer natural)."""
    img = img.convert("RGB")
    img = ImageEnhance.Contrast(img).enhance(1.03)
    img = ImageEnhance.Color(img).enhance(1.06)
    return ImageEnhance.Sharpness(img).enhance(1.2)


def fazer_icone3(fundo, lang, saida, foco=(0.5, 0.5)):
    base = tratar3(cortar(fundo, 1, foco)).resize((1024, 1024), Image.LANCZOS).convert("RGBA")
    lg = logo3(lang, 470)
    base.alpha_composite(lg, (28, 1024 - lg.height - 24))
    base.convert("RGB").resize((512, 512), Image.LANCZOS).save(saida, quality=95)


def fazer_miniatura3(fundo, lang, saida, foco=(0.5, 0.5), lado="esquerda", topo=False):
    base = tratar3(cortar(fundo, 16 / 9, foco)).resize((1920, 1080), Image.LANCZOS).convert("RGBA")
    lg = logo3(lang, 560)
    x = 40 if lado == "esquerda" else 1920 - lg.width - 40
    y = 36 if topo else 1080 - lg.height - 36
    base.alpha_composite(lg, (x, y))
    base.convert("RGB").save(saida, quality=95)


def salvar_logos(pasta):
    os.makedirs(pasta, exist_ok=True)
    for lang in TITULOS:
        logo3(lang, 1200).save(os.path.join(pasta, f"logo_{lang}.png"))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    estilo1 = "--estilo1" in sys.argv
    estilo2 = "--estilo2" in sys.argv
    if "--logo" in sys.argv:  # só os arquivos do logo (fundo transparente)
        salvar_logos(args[0])
        print("logos em", args[0])
        sys.exit()
    entrada, saida = args[0], args[1]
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
            destino = os.path.join(saida, f"{base}_{lang}.png")
            lado = "direita" if base.endswith("_d") else "esquerda"
            tipo = "icone" if base.startswith("icone") else "miniatura" if base.startswith("miniatura") else                 ("icone" if abs(img.width / img.height - 1) < 0.15 else "miniatura")  # imagem do GPT: pela proporção
            if not estilo1 and not estilo2:
                if tipo == "icone":
                    fazer_icone3(img, lang, destino, foco)
                else:
                    fazer_miniatura3(img, lang, destino, foco, lado, base.endswith("_t"))
            elif tipo == "icone":
                if estilo1:
                    fazer_icone(img, lang, destino, foco, cor)
                else:
                    fazer_icone2(img, lang, destino, foco)
            else:
                if estilo1:
                    fazer_miniatura(img, lang, destino, foco, lado, cor)
                else:
                    fazer_miniatura2(img, lang, destino, foco, lado, base.endswith("_t"))
        n += 1
    print("capas prontas em", saida)
