"""Uma função por arte. Uso: python cenas.py <nome> <saida.png> <largura> <altura> <amostras>"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from lib import *

NOME, SAIDA, W, H, AMOSTRAS = sys.argv[-5], sys.argv[-4], int(sys.argv[-3]), int(sys.argv[-2]), int(sys.argv[-1])
R = math.radians
random.seed(3)
nova_cena()


# ===================================================================== gangue (ícone usa a mesma rua)
def ceu_tarde():
    ceu_degrade([(0.0, '#ffb15c'), (0.07, '#f0628a'), (0.22, '#5a3a8a'), (0.5, '#232455')], 0.9)


def ceu_noite():
    ceu_degrade([(0.0, '#5b2c6f'), (0.06, '#2a2060'), (0.25, '#0f1030'), (0.5, '#07081a')], 0.7)


def luzes_retrato(alvo=(0, 0.5, 0.15), chave_e=22, contra_e=14):
    luz('SUN', (0, 0, 5), 5.0, '#ffb066', tam=1.5, rot=(R(80), 0, R(205)), nome='sol')
    luz('AREA', (0.6, -0.9, 0.5), 7, '#b9c8ff', alvo=alvo, tam=1.2, nome='preench')
    luz('AREA', (-0.55, -0.35, 0.55), chave_e, '#ffd6a8', alvo=alvo, tam=0.8, nome='chave')
    luz('AREA', (0.1, 1.3, 0.35), contra_e, '#ff9a5a', alvo=alvo, tam=0.6, nome='contra')


def icone():
    ceu_tarde()
    avenida()
    luzes_retrato(alvo=(0, 0.3, 0.22), chave_e=10, contra_e=10)
    boneco('lider', (0, 0.3, 0), R(-8), 'clara', '#121316', '#1b1b1d', '#f5f5f5', 'face_confiante.png',
           pose='cruzado', com_coroa=True, com_corrente=True, cabelo='#3b2414', oculos=True)
    carro((0.32, 1.0, 0), R(-55), '#101114', '#9b30ff')
    camera((0.04, -0.12, 0.2), (0, 0.3, 0.225), lente=50, foco=(0, 0.28, 0.23), f=1.8)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.55)


# ===================================================================== banco (cofre)
def banco():
    chao = mat('piso_cofre', '#3a3d44', 0.25)
    parede = mat('parede_cofre', '#6c7078', 0.5, 0.6)
    aco = mat('aco', '#9aa0a8', 0.25, 1.0)
    prat = mat('prateleira', '#4a4e56', 0.4, 0.8)
    bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0.5, 0))
    bpy.context.active_object.data.materials.append(chao)
    caixa('fundo', (2.0, 0.05, 0.7), (0, 0.95, 0.35), parede, 0)
    caixa('dir', (0.05, 2.0, 0.7), (0.62, 0.3, 0.35), parede, 0)
    caixa('esq', (0.05, 2.0, 0.7), (-0.62, 0.3, 0.35), parede, 0)
    caixa('teto', (2.0, 2.0, 0.05), (0, 0.3, 0.6), parede, 0)
    # prateleiras com barras de ouro
    for lado, x in ((0, None),):
        pass
    for zz in (0.1, 0.22, 0.34):
        caixa('prat_fundo', (1.0, 0.12, 0.012), (0.05, 0.86, zz), prat, 0.002)
        for i in range(14):
            g = barra_ouro(None, (0, 0, 0))
            g.scale = (STUD,) * 3
            g.location = (-0.38 + i * 0.065, 0.84 + random.uniform(-0.01, 0.01), zz + 0.016)
            g.rotation_euler = (0, 0, R(random.uniform(-6, 6)))
            if i % 2 == 0:
                g2 = barra_ouro(None, (0, 0, 0))
                g2.scale = (STUD,) * 3
                g2.location = (-0.38 + i * 0.065 + 0.03, 0.84, zz + 0.035)
    for zz in (0.1, 0.22, 0.34):
        caixa('prat_dir', (0.12, 1.0, 0.012), (0.54, 0.35, zz), prat, 0.002)
        for i in range(12):
            g = maco(None, (0, 0, 0))
            g.scale = (STUD,) * 3
            g.location = (0.54, -0.1 + i * 0.08, zz + 0.012)
            g.rotation_euler = (0, 0, R(90 + random.uniform(-8, 8)))
    # porta redonda do cofre, aberta, à esquerda
    dob = vazio('dobradica', (-0.57, 0.6, 0.27))
    dob.rotation_euler = (0, 0, R(-35))
    porta = cilindro('porta', 0.25, 0.08, (0.26, 0, 0), aco, rot=(R(90), 0, 0), pai=dob, vert=64, bevel=0.01)
    for i in range(16):
        a = i / 16 * math.tau
        cilindro('trava', 0.015, 0.12, (0.26 + math.cos(a) * 0.21, 0, math.sin(a) * 0.21), aco,
                 rot=(R(90), 0, 0), pai=dob, vert=12)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.07, minor_radius=0.01, location=(0.26, -0.07, 0),
                                     rotation=(R(90), 0, 0))
    t = bpy.context.active_object
    t.data.materials.append(aco)
    t.parent = dob
    # ladrões
    a = boneco('ladrao1', (-0.12, 0.45, 0), R(15), 'clara', '#1b1c20', '#25272c', '#2b2b2b', mascara='#151515',
               pose='parado', braco_d=(-70, 0, 10), braco_e=(-20, 0, 0))
    b0 = barra_ouro(a['mao_d'], (0, -0.3, -0.3), rot=(R(90), 0, 0))
    s = sacola(a['mao_e'], (0, 0, -1.2), '#2f3324')
    b = boneco('ladrao2', (0.2, 0.55, 0), R(-25), 'escura', '#2a2d33', '#1c1d21', '#e9e9e9', mascara='#2a1d16',
               pose='parado', braco_d=(-35, 0, -10), braco_e=(-60, 0, 30))
    sacola(b['mao_d'], (0, 0, -1.2), '#3a3f2a')
    # saco aberto no chão com ouro e dinheiro
    sc = sacola(None, (0, 0, 0), '#3a3f2a', com_cifrao=False)
    sc.scale = (STUD * 1.3,) * 3
    sc.location = (0.04, 0.3, 0.05)
    for i in range(7):
        g = barra_ouro(None, (0, 0, 0))
        g.scale = (STUD,) * 3
        g.location = (random.uniform(-0.15, 0.25), random.uniform(0.15, 0.4), 0.01)
        g.rotation_euler = (0, 0, R(random.uniform(0, 180)))
    for i in range(6):
        g = maco(None, (0, 0, 0))
        g.scale = (STUD,) * 3
        g.location = (random.uniform(-0.2, 0.25), random.uniform(0.1, 0.4), 0.01)
        g.rotation_euler = (0, 0, R(random.uniform(0, 180)))
    # luzes: alarme vermelho + fluorescente fria fraca
    sirene = mat('sirene', '#ff0000', 0.3, emis='#ff1010', emis_forca=60)
    for x in (-0.45, 0.45):
        cilindro('sirene', 0.03, 0.04, (x, 0.85, 0.56), sirene)
        luz('POINT', (x, 0.8, 0.5), 2.5, '#ff1a1a', tam=0.05, nome='alarme')
    luz('SPOT', (0.0, 0.4, 0.58), 6.0, '#ff2020', alvo=(0.2, 0.5, 0), tam=0.02, nome='giro')
    luz('AREA', (0, 0.4, 0.57), 4, '#a9c4ff', rot=(0, 0, 0), tam=0.6, nome='teto')
    luz('AREA', (-0.25, -0.3, 0.35), 16, '#ffe2b8', alvo=(0.05, 0.5, 0.15), tam=0.6, nome='chave')
    luz('AREA', (0.3, 0.9, 0.3), 6, '#ff3020', alvo=(0, 0.45, 0.15), tam=0.3, nome='contra')
    ceu_degrade([(0, '#000000'), (1, '#000000')], 0)
    camera((0.02, -0.22, 0.1), (0.0, 0.6, 0.15), lente=22, foco=(0.0, 0.5, 0.15), f=2.8)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.6)


# ===================================================================== carros com neon (noite, rua molhada)
def carros():
    ceu_noite()
    avenida(molhada=True, lista=['building-k.glb', 'building-j.glb', 'building-i.glb', 'building-n.glb', 'building-g.glb'])
    carro((0.0, 0.34, 0), R(-62), '#d9a521', '#ffb020', 'classico', metal=1.0)
    carro((-0.33, 1.05, 0), R(25), '#1c2340', '#2f7bff', 'sedan', metal=0.5)
    carro((0.33, 1.25, 0), R(-150), '#16161a', '#ff2fa8', 'sedan')
    boneco('dono', (0.24, 0.12, 0), R(-35), 'escura', '#121316', '#1b1b1d', '#f5f5f5', 'face_confiante.png',
           pose='cruzado', oculos=True, com_corrente=True, cabelo='#111111')
    # placas de neon nas fachadas
    for i, (cor, x, y) in enumerate((('#ff2fa8', -0.79, 1.6), ('#2fd3ff', 0.79, 2.2), ('#9b30ff', -0.79, 3.0))):
        m = mat('placa_neon%d' % i, (0, 0, 0), 0.5, emis=cor, emis_forca=30)
        caixa('placa', (0.02, 0.35, 0.06), (x, y, 0.32), m, 0.005)
        luz('AREA', (x * 0.95, y, 0.32), 3, cor, alvo=(0, y, 0.1), tam=0.3, nome='neonluz')
    luz('AREA', (-0.5, -0.4, 0.45), 14, '#c9d4ff', alvo=(0.05, 0.3, 0.08), tam=0.8, nome='chave')
    luz('AREA', (0.2, 1.8, 0.4), 18, '#ff7ad1', alvo=(0.1, 0.5, 0.08), tam=0.8, nome='contra')
    luz('SUN', (0, 0, 5), 0.3, '#8090ff', rot=(R(60), 0, R(160)), tam=2, nome='lua')
    camera((-0.38, -0.56, 0.17), (0.04, 0.4, 0.06), lente=27, foco=(0.05, 0.3, 0.06), f=4)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.7)


# ===================================================================== mansão
def palmeira(loc, alt=0.55, incl=8, giro=0):
    tronco = mat('tronco', '#8a6a48', 0.8)
    folha = mat('folha', '#3f8f3a', 0.6)
    g = vazio('palmeira', loc, rot=(R(incl), 0, R(giro)))
    n = 9
    for i in range(n):
        cilindro('gomo', 0.022 - i * 0.0012, alt / n * 1.02, (0, 0, alt / n * (i + 0.5)), tronco, pai=g, vert=10)
    for k in range(7):
        a = k / 7 * math.tau
        f = vazio('fol', (0, 0, alt), g, rot=(0, 0, a))
        caixa('folha', (0.03, 0.2, 0.006), (0, 0.1, -0.02), folha, 0.004, f, rot=(R(-25), 0, 0))


def mansao_modelo(pai=None, loc=(0, 0, 0), rot_z=0.0, escala=1.0):
    g = vazio('mansao', loc, pai, (0, 0, rot_z))
    g.scale = (escala,) * 3
    branco = mat('branco', '#f2f1ec', 0.55)
    vidro = mat('vidro_casa', '#1a2533', 0.05, emis='#ffcf8a', emis_forca=1.4)
    ouro_ = ouro()
    cinza = mat('pedra', '#4a4a4e', 0.6)
    caixa('base', (1.7, 1.0, 0.04), (0, 0, 0.02), cinza, 0.005, g)
    caixa('terreo', (1.5, 0.8, 0.28), (0, 0.05, 0.18), branco, 0.008, g)
    caixa('vidro_terreo', (1.2, 0.02, 0.22), (0, -0.36, 0.16), vidro, 0.003, g)
    caixa('laje1', (1.75, 1.0, 0.035), (0, 0.0, 0.335), branco, 0.006, g)
    caixa('superior', (1.1, 0.7, 0.24), (0.25, 0.1, 0.47), branco, 0.008, g)
    caixa('vidro_sup', (0.85, 0.02, 0.18), (0.25, -0.26, 0.47), vidro, 0.003, g)
    caixa('laje2', (1.3, 0.9, 0.035), (0.25, 0.05, 0.605), branco, 0.006, g)
    caixa('friso1', (1.76, 1.01, 0.012), (0, 0.0, 0.355), ouro_, 0.002, g)
    caixa('friso2', (1.31, 0.91, 0.012), (0.25, 0.05, 0.625), ouro_, 0.002, g)
    for x in (-0.6, -0.2, 0.2, 0.6):
        caixa('pilar', (0.03, 0.03, 0.3), (x, -0.42, 0.17), branco, 0.004, g)
    # heliponto
    heli = mat('heli', '#2c2f36', 0.6)
    cilindro('heliponto', 0.2, 0.01, (0.3, 0.07, 0.628), heli, pai=g, vert=48)
    t = texto('H', (0.3, 0.07, 0.636), 0.2, mat('h_branco', '#f5f5f5', 0.5), extr=0.002, rot=(0, 0, 0), pai=g, bevel=0)
    return g


def mansao():
    ceu_tarde()
    grama = mat('grama', '#4f8f3c', 0.8)
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(grama)
    piso = mat('piso_ext', '#d9d2c3', 0.5)
    caixa('deck', (2.2, 0.9, 0.012), (0, -0.25, 0.006), piso, 0.002)
    mansao_modelo(loc=(0.15, 0.55, 0))
    agua = mat('agua', '#1aa3d9', 0.05, emis='#2fc4ff', emis_forca=1.2, transm=0.6)
    caixa('borda_piscina', (0.95, 0.38, 0.02), (0.55, -0.15, 0.01), piso, 0.003)
    caixa('piscina', (0.88, 0.32, 0.012), (0.55, -0.15, 0.017), agua, 0.002)
    luz('AREA', (0.55, -0.15, 0.03), 4, '#2fc4ff', rot=(0, 0, 0), tam=0.8, nome='luz_piscina')
    for loc, alt, inc, gi in (((-0.85, 0.2, 0), 0.6, 6, 30), ((1.15, 0.3, 0), 0.7, -8, 70), ((1.0, -0.6, 0), 0.5, 5, 10),
                              ((-0.95, -0.5, 0), 0.55, -6, 50)):
        palmeira(loc, alt, inc, gi)
    carro((-0.62, -0.2, 0), R(-120), '#d9a521', None, 'esporte', metal=1.0)
    boneco('dono', (-0.12, -0.42, 0), R(-15), 'media', '#17181c', '#17181c', '#111111', 'face_sorriso.png',
           pose='acenar', terno=True, com_coroa=True)
    luz('SUN', (0, 0, 5), 4.5, '#ffb066', rot=(R(78), 0, R(-140)), tam=1.5, nome='sol')
    luz('AREA', (-0.3, -1.3, 0.5), 25, '#ffe0c0', alvo=(-0.1, -0.4, 0.1), tam=1.2, nome='chave')
    luz('AREA', (0.6, -1.2, 0.3), 8, '#b9c8ff', alvo=(0, 0, 0.1), tam=1.2, nome='preench')
    camera((-0.25, -1.75, 0.26), (0.05, 0.2, 0.19), lente=31, foco=(-0.12, -0.42, 0.13), f=5.6)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


# ===================================================================== posto (começar do zero)
def posto():
    ceu_degrade([(0.0, '#ff9a4a'), (0.08, '#c4507a'), (0.25, '#2c2a66'), (0.5, '#12143a')], 0.8)
    asf = mat('asfalto', '#2b2c30', 0.55)
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(asf)
    concreto = mat('concreto', '#8d8a84', 0.8)
    caixa('patio', (1.6, 1.0, 0.01), (0, 0.2, 0.005), concreto, 0)
    branco = mat('branco_p', '#f0f0f0', 0.5)
    verm = mat('vermelho_p', '#d42a2a', 0.45)
    luzteto = mat('luz_teto', (1, 1, 1), 0.3, emis='#fff6e0', emis_forca=2.5)
    caixa('cobertura', (1.2, 0.7, 0.05), (0, 0.2, 0.38), branco, 0.004)
    caixa('faixa', (1.21, 0.71, 0.02), (0, 0.2, 0.39), verm, 0.002)
    caixa('luzes', (1.1, 0.6, 0.004), (0, 0.2, 0.354), luzteto, 0)
    for x in (-0.35, 0.35):
        caixa('pilar', (0.04, 0.04, 0.36), (x, 0.2, 0.18), branco, 0.004)
        caixa('ilha', (0.12, 0.3, 0.02), (x, 0.2, 0.01), concreto, 0.003)
        caixa('bomba', (0.07, 0.05, 0.13), (x, 0.08, 0.085), verm, 0.006)
        tela = mat('tela_bomba', '#101010', 0.3, emis='#7dff9a', emis_forca=4)
        caixa('tela', (0.04, 0.005, 0.025), (x, 0.054, 0.12), tela, 0.001)
    for i in range(4):
        luz('AREA', (-0.35 + i * 0.23, 0.2, 0.35), 2, '#fff1d6', rot=(0, 0, 0), tam=0.15, nome='teto')
    # loja de conveniência ao fundo
    caixa('loja', (0.9, 0.4, 0.26), (0.1, 0.85, 0.13), mat('loja', '#e9e2d3', 0.6), 0.004)
    caixa('vitrine', (0.7, 0.01, 0.16), (0.1, 0.645, 0.1), mat('vitrine', '#22303f', 0.05, emis='#ffe3b0', emis_forca=2.5), 0.002)
    caixa('letreiro', (0.5, 0.02, 0.06), (0.1, 0.64, 0.23), verm, 0.004)
    texto('CONVENIÊNCIA', (0.1, 0.627, 0.23), 0.04, mat('letra_b', '#ffffff', 0.4, emis='#ffffff', emis_forca=3),
          extr=0.002, bevel=0)
    carro((0.0, 0.22, 0), R(0), '#2a5fbf', None, 'sedan', metal=0.5)
    for i, arq in enumerate(['low-detail-building-a.glb', 'low-detail-building-wide-a.glb', 'low-detail-building-d.glb',
                             'low-detail-building-wide-b.glb', 'low-detail-building-b.glb', 'low-detail-building-g.glb',
                             'low-detail-building-wide-a.glb', 'low-detail-building-k.glb']):
        importar(arq, (-2.2 + i * 0.75, 3.2 + (i % 3) * 0.4, 0), escala=0.8)
    importar('tree-large.glb', (-0.75, 0.9, 0))
    importar('tree-large.glb', (0.85, 1.0, 0))
    importar('tree-small.glb', (-0.65, 1.05, 0))
    f = boneco('frentista', (-0.26, 0.1, 0), R(55), 'amarela', '#c42828', '#2a3346', '#202020', 'face_sorriso.png',
               pose='parado', bone='#c42828', braco_d=(-80, 0, -30))
    bico = caixa('bico', (0.3, 1.2, 0.3), (0, -0.6, 0), preto(), 0.05, f['mao_d'])
    b2 = boneco('cozinheiro', (0.35, 0.55, 0), R(-25), 'escura', '#f4f4f4', '#2d2d2d', '#202020', 'face_sorriso.png',
                pose='andar', passo=14, braco_d=(-85, 0, 0))
    prato = cilindro('prato', 0.9, 0.12, (0, -0.4, 0.1), mat('prato', '#ffffff', 0.3), pai=b2['mao_d'], rot=(R(90), 0, 0))
    lanche = caixa('lanche', (1.0, 0.7, 0.5), (0, -0.45, 0.4), mat('lanche', '#c98a3a', 0.6), 0.2, b2['mao_d'],
                   rot=(R(90), 0, 0))
    verde = mat('verde_dinheiro', '#2bd94a', 0.35, emis='#2bd94a', emis_forca=2.5)
    texto('+$35', (-0.45, -0.12, 0.27), 0.1, verde, extr=0.008, rot=(R(90), 0, R(-15)), bevel=0.003)
    luz('AREA', (-0.4, -0.7, 0.45), 18, '#ffe2c0', alvo=(-0.1, 0.2, 0.1), tam=1, nome='chave')
    luz('AREA', (0.6, -0.5, 0.3), 6, '#b8c6ff', alvo=(0, 0.3, 0.1), tam=1, nome='preench')
    camera((-0.55, -1.0, 0.2), (0.02, 0.35, 0.14), lente=28, foco=(-0.2, 0.15, 0.12), f=5.6)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.55)


# ===================================================================== bairros (vista de cima)
def bairros():
    ceu_tarde()
    asf = mat('chao_bairros', '#3b4250', 0.85)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(asf)
    calc = mat('calcada', '#9a968e', 0.9)
    cores = {(-1, 1): '#e03131', (1, 1): '#2f6fff', (-1, -1): '#2fb04a', (1, -1): '#9b30ff'}
    altos = list(DIM.keys())
    random.seed(11)
    for (sx, sy), cor in cores.items():
        cx, cy = sx * 2.4, sy * 2.4
        tint = mat('bairro_' + cor, cor, 0.85)
        caixa('quadra', (3.6, 3.6, 0.02), (cx, cy, 0.01), calc, 0)
        caixa('borda', (3.7, 3.7, 0.008), (cx, cy, 0.004), tint, 0)
        melhor = None
        for i in range(3):
            for j in range(3):
                arq = random.choice(altos)
                x, y = cx - 1.15 + i * 1.15, cy - 1.15 + j * 1.15
                importar(arq, (x, y, 0.02), rot_z=R(random.choice([0, 90, 180, 270])), escala=0.6)
                if 'skyscraper' in arq and (melhor is None or random.random() < 0.5):
                    melhor = (x, y, {'building-skyscraper-a.glb': 2.88, 'building-skyscraper-b.glb': 4.48,
                                      'building-skyscraper-c.glb': 4.08, 'building-skyscraper-d.glb': 5.47,
                                      'building-skyscraper-e.glb': 4.08}[arq] * 0.6)
        if melhor is None:
            importar('building-skyscraper-b.glb', (cx, cy, 0.02), escala=0.6)
            melhor = (cx, cy, 4.48 * 0.6)
        x, y, h = melhor
        mastro = mat('mastro', '#dddddd', 0.3, 0.8)
        cilindro('mastro', 0.04, 1.5, (x, y, h + 0.75), mastro, vert=12)
        band = mat('bandeira_' + cor, cor, 0.6, emis=cor, emis_forca=0.4)
        caixa('bandeira', (1.1, 0.02, 0.66), (x + 0.57, y, h + 1.1), band, 0.005, rot=(0, 0, R(-30)))
    # cidade em volta (prédios baixos)
    baixos = [k for k in os.listdir(KIT) if k.startswith('low-detail')]
    for i in range(45):
        a = random.uniform(0, math.tau)
        r = random.uniform(6.5, 12)
        importar(random.choice(baixos), (math.cos(a) * r, math.sin(a) * r, 0), rot_z=R(random.choice([0, 90])), escala=1.0)
    # praça central dourada com a coroa
    caixa('praca', (1.2, 1.2, 0.03), (0, 0, 0.015), mat('praca_ouro', '#d9a521', 0.3, 0.8), 0.01)
    c = vazio('coroa_gigante', (0, 0, 3.2))
    coroa(c, z=0, raio=0.62)
    c.scale = (2.0,) * 3
    c.rotation_euler = (R(8), 0, R(20))
    luz('POINT', (0, 0, 2.4), 60, '#ffc84a', tam=0.3, nome='brilho_coroa')
    luz('SUN', (0, 0, 5), 4.0, '#ffb066', rot=(R(55), 0, R(210)), tam=2, nome='sol')
    luz('AREA', (-4, -6, 6), 300, '#c9d4ff', alvo=(0, 0, 0), tam=4, nome='preench')
    camera((-7.0, -8.6, 10.5), (0, 0, 0.2), lente=30, foco=(0, 0, 0.6), f=32)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.45)


# ===================================================================== itens da loja (estúdio escuro)
def estudio(alvo=(0, 0, 0.12), dist=0.9, alt=0.25, lente=50):
    ceu_degrade([(0, '#0b0a14'), (1, '#0b0a14')], 0.3)
    fundo = bpy.data.materials.new('fundo_brilho')
    fundo.use_nodes = True
    nt = fundo.node_tree
    nt.nodes.remove(nt.nodes['Principled BSDF'])
    em = nt.nodes.new('ShaderNodeEmission')
    grad = nt.nodes.new('ShaderNodeTexGradient')
    grad.gradient_type = 'SPHERICAL'
    coord = nt.nodes.new('ShaderNodeTexCoord')
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (0.9, 0.9, 0.9)
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (0.004, 0.003, 0.01, 1)
    ramp.color_ramp.elements[1].color = (*srgb('#c98a10'), 1)
    ramp.color_ramp.elements[1].position = 0.85
    e = ramp.color_ramp.elements.new(0.45)
    e.color = (*srgb('#3a1f4f'), 1)
    nt.links.new(coord.outputs['Object'], mp.inputs['Vector'])
    nt.links.new(mp.outputs['Vector'], grad.inputs['Vector'])
    nt.links.new(grad.outputs['Fac'], ramp.inputs['Fac'])
    nt.links.new(ramp.outputs['Color'], em.inputs['Color'])
    em.inputs['Strength'].default_value = 1.0
    nt.links.new(em.outputs['Emission'], nt.nodes['Material Output'].inputs['Surface'])
    cam = camera((0, -dist, alt), alvo, lente=lente)
    d = (Vector(alvo) - cam.location).normalized()
    pos = Vector(alvo) + d * 1.2
    bpy.ops.mesh.primitive_plane_add(size=1, location=pos)
    p = bpy.context.active_object
    p.rotation_euler = (-d).to_track_quat('Z', 'Y').to_euler()
    p.scale = (1.2 + dist * 1.3, 1.2 + dist * 1.3, 1)
    p.data.materials.append(fundo)
    chao = mat('chao_estudio', '#0e0c16', 0.35)
    bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(chao)
    luz('AREA', (-0.6, -0.6, 0.7), 14, '#fff1d8', alvo=alvo, tam=0.6, nome='chave')
    luz('AREA', (0.7, -0.3, 0.4), 6, '#b8a6ff', alvo=alvo, tam=0.6, nome='preench')
    luz('AREA', (0.0, 0.7, 0.6), 14, '#ffc040', alvo=alvo, tam=0.5, nome='contra')


def item_mansao():
    estudio(alvo=(0, 0, 0.17), dist=1.3, alt=0.55, lente=50)
    mansao_modelo(loc=(0, 0.05, 0), rot_z=R(-25), escala=0.55)
    c = vazio('coroa', (0.08, 0.05, 0.52))
    coroa(c, z=0, raio=0.62)
    c.scale = (0.12,) * 3
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


def item_carro():
    estudio(alvo=(0, 0, 0.07), dist=1.35, alt=0.4, lente=55)
    carro((0, 0.02, 0), R(-125), '#d9a521', '#ffb020', 'classico', metal=1.0)
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


def fuzil(pai, loc, rot):
    g = vazio('fuzil', loc, pai, rot)
    O = ouro()
    esc = mat('escuro_arma', '#2a2a2e', 0.4, 0.7)
    caixa('corpo', (6.0, 1.0, 1.4), (0, 0, 0), O, 0.15, g)
    caixa('cano', (4.0, 0.5, 0.5), (4.8, 0, 0.25), O, 0.1, g)
    caixa('guarda', (3.0, 0.9, 0.9), (3.6, 0, -0.05), O, 0.12, g)
    caixa('ponta', (0.6, 0.6, 0.6), (7.0, 0, 0.25), esc, 0.08, g)
    caixa('coronha', (3.2, 0.9, 1.6), (-4.4, 0, -0.3), O, 0.2, g)
    caixa('pente', (1.0, 0.8, 2.4), (1.2, 0, -1.6), O, 0.12, g, rot=(0, R(-12), 0))
    caixa('cabo', (0.8, 0.8, 1.6), (-1.2, 0, -1.2), esc, 0.12, g, rot=(0, R(15), 0))
    caixa('mira', (1.6, 0.4, 0.5), (0.5, 0, 0.95), esc, 0.08, g)
    return g


def item_fuzil():
    estudio(alvo=(0, 0, 0.12), dist=1.0, alt=0.2, lente=55)
    g = fuzil(None, (-0.08, 0, 0.13), (0, R(-10), R(18)))
    bpy.context.scene.camera.location.y -= 0.25
    g.scale = (STUD * 1.25,) * 3
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


def item_xp():
    estudio(alvo=(0, 0, 0.12), dist=1.0, alt=0.15, lente=55)
    import bmesh
    me = bpy.data.meshes.new('estrela')
    bm = bmesh.new()
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r = 0.2 if i % 2 == 0 else 0.085
        pts.append(bm.verts.new((math.cos(a) * r, 0, math.sin(a) * r)))
    f = bm.faces.new(pts)
    bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in bm.verts:
        if abs(v.co.y) < 1e-6 and v not in pts:
            v.co.y += 0.05
    bm.normal_update()
    bm.to_mesh(me)
    est = bpy.data.objects.new('estrela', me)
    bpy.context.scene.collection.objects.link(est)
    est.location = (0.1, 0.06, 0.2)
    est.data.materials.append(ouro())
    md = est.modifiers.new('bev', 'BEVEL')
    md.width = 0.01
    md.segments = 3
    md.limit_method = 'ANGLE'
    t = texto('2x', (-0.02, -0.02, 0.11), 0.26, ouro(), extr=0.04, bevel=0.008)
    t.rotation_euler = (R(90), 0, R(-8))
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


def item_bolsa():
    estudio(alvo=(0, 0.02, 0.09), dist=0.62, alt=0.3, lente=55)
    s = sacola(None, (0, 0.05, 0.08), '#9a8a6a', com_cifrao=False)
    s.scale = (STUD * 1.6,) * 3
    s.rotation_euler = (0, 0, R(-20))
    for i in range(14):
        g = maco(None, (0, 0, 0))
        g.scale = (STUD * 1.2,) * 3
        g.location = (random.uniform(-0.09, 0.09), 0.05 + random.uniform(-0.04, 0.04), 0.115 + random.uniform(0, 0.02))
        g.rotation_euler = (R(random.uniform(-25, 25)), R(random.uniform(-25, 25)), R(random.uniform(0, 180)))
    for i in range(6):
        g = maco(None, (0, 0, 0))
        g.scale = (STUD * 1.2,) * 3
        g.location = (random.uniform(-0.25, 0.25), random.uniform(-0.2, -0.05), 0.012)
        g.rotation_euler = (0, 0, R(random.uniform(0, 180)))
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


def item_kit():
    estudio(alvo=(0.02, 0.04, 0.08), dist=0.8, alt=0.32, lente=50)
    madeira = mat('madeira', '#9b6a3c', 0.7)
    caixa('caixote1', (0.22, 0.22, 0.16), (0.12, 0.15, 0.08), madeira, 0.01)
    caixa('caixote2', (0.18, 0.18, 0.13), (0.15, 0.13, 0.225), madeira, 0.01, rot=(0, 0, R(15)))
    c = vazio('coroa_caixa', (0.12, 0.038, 0.09))
    texto('★', (0.12, 0.035, 0.09), 0.08, ouro(), extr=0.004, bevel=0.001)
    colete_m = mat('colete', '#4a4f57', 0.7)
    caixa('colete', (0.2, 0.06, 0.22), (-0.12, 0.0, 0.03), colete_m, 0.02, rot=(R(80), 0, R(10)))
    for i in range(3):
        caixa('bolso', (0.05, 0.02, 0.05), (-0.18 + i * 0.06, -0.02, 0.07), mat('bolso', '#3a3e45', 0.7), 0.006,
              rot=(R(80), 0, R(10)))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, location=(-0.02, -0.12, 0.0))
    cap = bpy.context.active_object
    cap.data.materials.append(mat('capacete', '#3c4a38', 0.5))
    bpy.ops.object.shade_smooth()
    g = vazio('pistola', (0.06, -0.12, 0.012), rot=(R(90), 0, R(-20)))
    O = mat('pistola_m', '#202226', 0.35, 0.8)
    caixa('ferrolho', (3.0, 0.8, 0.8), (0, 0, 0), O, 0.12, g)
    caixa('punho', (0.9, 0.75, 1.8), (-1.0, 0, -1.0), O, 0.12, g, rot=(0, R(15), 0))
    g.scale = (STUD * 0.9,) * 3
    for i in range(3):
        caixa('municao', (0.06, 0.04, 0.035), (0.2 + i * 0.07, -0.08, 0.018), mat('municao_cx', '#5a6a3a', 0.6), 0.004,
              rot=(0, 0, R(-10)))
    renderizar(SAIDA, W, H, AMOSTRAS, exposicao=0.5)


globals()[NOME]()
