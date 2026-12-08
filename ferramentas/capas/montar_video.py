"""
Monta o VÍDEO DEMONSTRATIVO a partir dos trechos gravados no Studio (video_capture do MCP).

Uso:  python -X utf8 ferramentas/capas/montar_video.py <roteiro.txt> <saida.mp4> <lang pt|en> [capa.png]
roteiro.txt, uma cena por linha:   arquivo.mp4 | início_s | duração_s | LEGENDA
Linhas vazias e começando com # são ignoradas. A capa (miniatura 1920x1080 com o título) abre e fecha o vídeo.
Saída 1920x1080, 30 fps, H.264, sem som (a página do jogo toca o vídeo sem som).
Precisa do ffmpeg no PATH. Usa o desenho de título do montar_capas.py.
"""
import os
import subprocess
import sys
import tempfile
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_capas as mc  # noqa: E402

W, H, FPS = 1920, 1080, 30
TRANS = 0.4  # segundos de transição entre as cenas


def legenda_png(texto, caminho):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # estilo das capas novas: letra branca grossa inclinada numa faixa vermelha
    t = mc.faixa_vermelha(mc.inclinar(mc.palavra(texto, 96))).rotate(2, expand=True, resample=Image.BICUBIC)
    esc = min(1.0, 1100 / t.width)
    t = t.resize((int(t.width * esc), int(t.height * esc)), Image.LANCZOS)
    # em cima, no meio, logo abaixo da pílula do bairro: não cobre o personagem nem o HUD de baixo
    img.alpha_composite(t, ((W - t.width) // 2, int(H * 0.17)))
    img.save(caminho)


def cartela(capa, caminho, texto_extra=None):
    img = Image.open(capa).convert("RGBA").resize((W, H), Image.LANCZOS)
    if texto_extra:
        fx = mc.faixa(texto_extra, 96)
        # no alto, no meio: embaixo já tem a pílula "ROUBE · DOMINE · REINE" da capa
        img.alpha_composite(fx, ((W - fx.width) // 2, 60))
    img.convert("RGB").save(caminho)


def duracao(arq):
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", arq],
                       capture_output=True, text=True, check=True)
    return float(r.stdout.strip())


def rodar(args):
    print(" ".join(args[:6]), "...")
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


def main():
    roteiro, saida, lang = sys.argv[1], sys.argv[2], sys.argv[3]
    capa = sys.argv[4] if len(sys.argv) > 4 else None
    tmp = tempfile.mkdtemp(prefix="video_")
    partes = []
    if capa:
        c1 = os.path.join(tmp, "abre.png")
        cartela(capa, c1)
        p = os.path.join(tmp, "p00.mp4")
        rodar(["ffmpeg", "-y", "-loop", "1", "-framerate", str(FPS), "-t", "2.6", "-i", c1, "-vf",
               f"scale={W}:{H},zoompan=z='min(zoom+0.0009,1.06)':d=1:s={W}x{H}:fps={FPS},format=yuv420p",
               "-r", str(FPS), "-c:v", "libx264", "-crf", "18", p])
        partes.append((p, 2.6))
    with open(roteiro, encoding="utf-8") as f:
        linhas = [l.strip() for l in f if l.strip() and not l.strip().startswith("#")]
    for i, l in enumerate(linhas, 1):
        arq, ini, dur, leg = [c.strip() for c in l.split("|")]
        ini, dur = float(ini), float(dur)
        p = os.path.join(tmp, f"p{i:02d}.mp4")
        filtro = f"scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},fps={FPS},eq=contrast=1.08:saturation=1.25"
        if leg:
            lp = os.path.join(tmp, f"leg{i:02d}.png")
            legenda_png(leg, lp)
            rodar(["ffmpeg", "-y", "-ss", str(ini), "-t", str(dur), "-i", arq, "-i", lp, "-filter_complex",
                   f"[0:v]{filtro}[v];[v][1:v]overlay=0:0:enable='gte(t,0.15)',format=yuv420p",
                   "-an", "-c:v", "libx264", "-crf", "18", p])
        else:
            rodar(["ffmpeg", "-y", "-ss", str(ini), "-t", str(dur), "-i", arq, "-vf", filtro + ",format=yuv420p",
                   "-an", "-c:v", "libx264", "-crf", "18", p])
        partes.append((p, dur))
    if capa:
        c2 = os.path.join(tmp, "fecha.png")
        cartela(capa, c2, "JOGUE AGORA NO ROBLOX" if lang == "pt" else "PLAY NOW ON ROBLOX")
        p = os.path.join(tmp, "p99.mp4")
        rodar(["ffmpeg", "-y", "-loop", "1", "-framerate", str(FPS), "-t", "3.0", "-i", c2, "-vf", f"scale={W}:{H},fps={FPS},format=yuv420p",
               "-c:v", "libx264", "-crf", "18", p])
        partes.append((p, 3.0))
    partes = [(p, duracao(p)) for p, _ in partes]  # a duração de verdade (o ffmpeg arredonda quadros)
    # junta com transição (xfade) entre cada parte
    args = ["ffmpeg", "-y"]
    for p, _ in partes:
        args += ["-i", p]
    filtros, anterior, t = [], "[0:v]", partes[0][1]
    for i in range(1, len(partes)):
        rot = f"[x{i}]"
        efeito = "fade" if i in (1, len(partes) - 1) else "slideleft"
        filtros.append(f"{anterior}[{i}:v]xfade=transition={efeito}:duration={TRANS}:offset={t - TRANS:.3f}{rot}")
        anterior = rot
        t += partes[i][1] - TRANS
    args += ["-filter_complex", ";".join(filtros), "-map", anterior, "-r", str(FPS), "-c:v", "libx264",
             "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart", saida]
    rodar(args)
    print(f"vídeo pronto: {saida} ({t:.1f} s)")


if __name__ == "__main__":
    main()
