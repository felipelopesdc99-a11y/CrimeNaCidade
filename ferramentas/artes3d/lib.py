"""Peças reaproveitáveis para as artes do jogo (Blender/bpy): materiais, caixas arredondadas, bonecos estilo
Roblox (R15 em blocos), carros, céu, luzes, câmera e render. Unidade: 1 = 1 bloco do KitCidade = 20 studs."""
import bpy, os, math
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
KIT = os.environ.get('KIT_CIDADE', os.path.join(AQUI, '..', 'kit', 'KitCidade'))
STUD = 0.05


def nova_cena():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


def cena():
    return bpy.context.scene


def srgb(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def mat(nome, cor, rough=0.45, metal=0.0, emis=None, emis_forca=0.0, alpha=1.0, transm=0.0):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    if isinstance(cor, str):
        cor = srgb(cor)
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if transm:
        b.inputs['Transmission Weight'].default_value = transm
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha
    if emis:
        if isinstance(emis, str):
            emis = srgb(emis)
        b.inputs['Emission Color'].default_value = (*emis, 1)
        b.inputs['Emission Strength'].default_value = emis_forca
    return m


def _pai(o, pai):
    if pai:
        o.parent = pai


def caixa(nome, tam, loc, material, bevel=0.08, pai=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        md = o.modifiers.new('bev', 'BEVEL')
        md.width = bevel
        md.segments = 3
        md.limit_method = 'NONE'
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    _pai(o, pai)
    return o


def cilindro(nome, raio, alt, loc, material, rot=(0, 0, 0), pai=None, vert=32, bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vert, radius=raio, depth=alt, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = nome
    o.data.materials.append(material)
    if bevel:
        md = o.modifiers.new('bev', 'BEVEL')
        md.width = bevel
        md.segments = 3
        md.limit_method = 'ANGLE'
    bpy.ops.object.shade_smooth()
    _pai(o, pai)
    return o


def esfera(nome, raio, loc, material, pai=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=raio, location=loc)
    o = bpy.context.active_object
    o.name = nome
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    _pai(o, pai)
    return o


def vazio(nome, loc=(0, 0, 0), pai=None, rot=(0, 0, 0)):
    e = bpy.data.objects.new(nome, None)
    cena().collection.objects.link(e)
    e.location = loc
    e.rotation_euler = rot
    _pai(e, pai)
    return e


def texto(txt, loc, tam, material, fonte='LilitaOne-Regular.ttf', extr=0.1, rot=(math.radians(90), 0, 0), pai=None,
          bevel=0.02):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.data.body = txt
    o.data.font = bpy.data.fonts.load(os.path.join(AQUI, 'fonts', fonte))
    o.data.size = tam
    o.data.extrude = extr
    o.data.bevel_depth = bevel
    o.data.align_x = 'CENTER'
    o.data.align_y = 'CENTER'
    o.data.materials.append(material)
    _pai(o, pai)
    return o


def importar(arquivo, loc, rot_z=0.0, escala=1.0):
    antes = set(cena().objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(KIT, arquivo))
    novos = [o for o in cena().objects if o not in antes]
    raiz = vazio('kit_' + arquivo)
    for o in novos:
        if o.parent is None:
            o.parent = raiz
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    raiz.scale = (escala,) * 3
    return raiz


def luz(tipo, loc, energia, cor='#ffffff', alvo=None, tam=0.5, rot=None, nome='luz'):
    d = bpy.data.lights.new(nome, tipo)
    d.energy = energia
    d.color = srgb(cor)
    if tipo == 'AREA':
        d.size = tam
    elif tipo in ('POINT', 'SPOT'):
        d.shadow_soft_size = tam
    elif tipo == 'SUN':
        d.angle = math.radians(tam)
    o = bpy.data.objects.new(nome, d)
    cena().collection.objects.link(o)
    o.location = loc
    if alvo is not None:
        o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    elif rot is not None:
        o.rotation_euler = rot
    return o


def ceu_degrade(paradas, forca=0.9):
    """paradas = [(posição 0..1 da altura do céu, '#cor'), ...] (0 = horizonte)."""
    mundo = bpy.data.worlds.new('ceu')
    cena().world = mundo
    mundo.use_nodes = True
    nt = mundo.node_tree
    coord = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(coord.outputs['Generated'], sep.inputs[0])
    nt.links.new(sep.outputs['Z'], ramp.inputs['Fac'])
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = paradas[0][0], (*srgb(paradas[0][1]), 1)
    el[1].position, el[1].color = paradas[-1][0], (*srgb(paradas[-1][1]), 1)
    for p, c in paradas[1:-1]:
        e = el.new(p)
        e.color = (*srgb(c), 1)
    nt.links.new(ramp.outputs['Color'], nt.nodes['Background'].inputs['Color'])
    nt.nodes['Background'].inputs['Strength'].default_value = forca


def camera(loc, alvo, lente=30, foco=None, f=2.0):
    cam = bpy.data.cameras.new('cam')
    cam.lens = lente
    co = bpy.data.objects.new('cam', cam)
    cena().collection.objects.link(co)
    cena().camera = co
    co.location = loc
    co.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    if foco is not None:
        cam.dof.use_dof = True
        cam.dof.aperture_fstop = f
        cam.dof.focus_distance = (Vector(foco) - Vector(loc)).length
    return co


def renderizar(saida, w, h, amostras, exposicao=0.4, transparente=False, look='AgX - Medium High Contrast'):
    c = cena()
    c.render.engine = 'CYCLES'
    c.cycles.device = 'CPU'
    c.cycles.samples = amostras
    c.cycles.use_denoising = True
    c.render.resolution_x, c.render.resolution_y = w, h
    c.render.film_transparent = transparente
    c.view_settings.view_transform = 'AgX'
    c.view_settings.look = look
    c.view_settings.exposure = exposicao
    c.render.image_settings.file_format = 'PNG'
    c.render.image_settings.color_mode = 'RGBA' if transparente else 'RGB'
    c.render.filepath = saida
    bpy.ops.render.render(write_still=True)
    print('OK', saida)


# ------------------------------------------------------------------ rua (avenida reta ao longo de Y)
DIM = {
    'building-a.glb': (0.88, 0.94), 'building-b.glb': (0.97, 0.94), 'building-c.glb': (0.88, 1.09),
    'building-g.glb': (0.97, 0.92), 'building-h.glb': (0.88, 1.01), 'building-i.glb': (1.24, 1.30),
    'building-j.glb': (2.08, 1.34), 'building-k.glb': (2.08, 0.94), 'building-n.glb': (2.32, 1.82),
    'building-skyscraper-a.glb': (1.36, 1.36), 'building-skyscraper-b.glb': (1.36, 1.36),
    'building-skyscraper-c.glb': (1.28, 1.39), 'building-skyscraper-d.glb': (1.28, 1.39),
    'building-skyscraper-e.glb': (1.29, 1.24),
    'building-type-a.glb': (1.30, 1.03), 'building-type-c.glb': (1.29, 1.03), 'building-type-d.glb': (1.76, 1.03),
    'building-type-e.glb': (1.30, 1.03), 'building-type-f.glb': (1.43, 1.41), 'building-type-k.glb': (0.92, 1.02),
    'building-type-n.glb': (1.78, 1.38), 'building-type-s.glb': (1.41, 1.09), 'building-type-u.glb': (1.43, 1.09),
}
FRENTE = ['building-a.glb', 'building-b.glb', 'building-g.glb', 'building-h.glb', 'building-k.glb',
          'building-c.glb', 'building-j.glb', 'building-i.glb']


def avenida(molhada=False, postes=True, y0=-2, y1=22, lista=FRENTE, desloc=0):
    asf = mat('asfalto_m' if molhada else 'asfalto', '#2b2c30', 0.12 if molhada else 0.8)
    calc = mat('calcada', '#9a968e', 0.9)
    mf = mat('meiofio', '#c9c5bc', 0.8)
    fb = mat('faixa_b', '#e9e6dc', 0.6)
    fa = mat('faixa_a', '#e8b020', 0.6)
    bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 20, -0.002))
    bpy.context.active_object.data.materials.append(asf)
    for s in (-1, 1):
        caixa('calcada', (0.32, 80, 0.02), (s * 0.66, 20, 0.01), calc, bevel=0)
        caixa('meiofio', (0.03, 80, 0.024), (s * 0.515, 20, 0.012), mf, bevel=0.004)
        caixa('faixa_amarela', (0.008, 80, 0.002), (s * 0.012, 20, 0.001), fa, bevel=0)
        for i in range(-6, 70):
            caixa('faixa_branca', (0.007, 0.22, 0.002), (s * 0.255, i * 0.5, 0.001), fb, bevel=0)
    for lado in (-1, 1):
        y = y0 + (0.3 if lado > 0 else 0)
        k = desloc + (0 if lado < 0 else 3)
        while y < y1:
            arq = lista[k % len(lista)]
            k += 1
            larg, prof = DIM[arq]
            rot = math.radians(90) if lado < 0 else math.radians(-90)
            importar(arq, (lado * (0.82 + prof / 2), y + larg / 2, 0), rot_z=rot)
            y += larg + 0.03
    if postes:
        for i in range(y0 + 2, int(y1), 3):
            for lado in (-1, 1):
                importar('light-square.glb', (lado * 0.56, i + 0.4, 0.02), rot_z=math.radians(90 if lado < 0 else -90))
                luz('POINT', (lado * 0.48, i + 0.4, 0.58), 1.2, '#ffc98a', tam=0.05, nome='poste')


# ------------------------------------------------------------------ boneco estilo Roblox (R15 em blocos)
PELE = {'amarela': '#f5cd30', 'clara': '#eab892', 'media': '#cc8e69', 'escura': '#6b4128'}


def ouro():
    return mat('ouro', '#f2b632', 0.22, 1.0)


def preto():
    return mat('preto', '#16171a', 0.5)


def face_mat(arq):
    nome = 'face_' + arq
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(os.path.join(AQUI, arq))
    nt.links.new(tex.outputs['Color'], b.inputs['Base Color'])
    nt.links.new(tex.outputs['Alpha'], b.inputs['Alpha'])
    b.inputs['Roughness'].default_value = 0.6
    return m


def coroa(pai, z=5.42, raio=0.62, inclina=(-6, 8)):
    O = ouro()
    anel = cilindro('coroa', raio, 0.3, (0, 0, z), O, rot=(math.radians(inclina[0]), math.radians(inclina[1]), 0), pai=pai,
                    vert=24)
    for i in range(6):
        a = i / 6 * math.tau + 0.26
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=raio * 0.32, depth=0.42,
                                        location=(math.cos(a) * raio * 0.89, math.sin(a) * raio * 0.89, z + 0.32))
        c = bpy.context.active_object
        c.data.materials.append(O)
        c.parent = pai
        esfera('bolinha', 0.07, (math.cos(a) * raio * 0.89, math.sin(a) * raio * 0.89, z + 0.55), O, pai)
    joia = mat('rubi', '#c0102a', 0.1, 0.0, emis='#ff2040', emis_forca=0.6)
    esfera('joia', 0.1, (0, -raio - 0.02, z), joia, pai)
    return anel


def corrente(pai, z_ombro=3.98, frente=-0.53):
    O = ouro()
    n = 22
    for i in range(n + 1):
        t = math.pi * i / n
        esfera('elo', 0.085, (-0.62 * math.cos(t), frente, z_ombro - 0.78 * math.sin(t)), O, pai)
    caixa('pingente', (0.32, 0.1, 0.36), (0, frente - 0.03, z_ombro - 0.9), O, 0.06, pai)


def boneco(nome, loc, rot_z, pele='clara', camisa='#121316', calca='#1b1b1d', tenis='#f5f5f5',
           face='face_sorriso.png', passo=0.0, pose='andar', com_coroa=False, bone=None, oculos=False,
           com_corrente=False, cabelo=None, capuz=False, mascara=None, terno=False, gravata='#d4a017', escala=1.0,
           braco_e=None, braco_d=None):
    """pose: 'andar' (passo = graus), 'parado', 'cruzado' (braços cruzados), 'acenar' (braço direito para cima).
    braco_e / braco_d = (rx, ry, rz) em graus para mandar no ângulo do ombro. Devolve dict com raiz e mãos."""
    raiz = vazio(nome)
    mp = mat('pele_' + pele, PELE[pele], 0.5)
    mc = mat('camisa_' + camisa, camisa, 0.6)
    ml = mat('calca_' + calca, calca, 0.7)
    mt = mat('tenis_' + tenis, tenis, 0.5)
    for s, ang in ((-1, passo), (1, -passo)):
        piv = vazio(nome + '_quadril', (s * 0.5, 0, 2.0), raiz, rot=(math.radians(ang if pose == 'andar' else 0), 0, 0))
        caixa('perna', (0.98, 0.98, 1.7), (0, 0, -0.85), ml, 0.08, piv)
        caixa('tenis', (1.02, 1.15, 0.34), (0, -0.06, -1.83), mt, 0.1, piv)
    caixa('tronco', (2.0, 1.0, 2.0), (0, 0, 3.0), mc, 0.1, raiz)
    if terno:
        branco = mat('camisa_social', '#f1f1f1', 0.6)
        caixa('gola', (0.62, 0.08, 1.0), (0, -0.5, 3.5), branco, 0.02, raiz)
        caixa('gravata', (0.2, 0.06, 0.95), (0, -0.54, 3.45), mat('gravata_' + gravata, gravata, 0.4), 0.02, raiz)
    if capuz:
        caixa('capuz', (1.5, 0.5, 0.45), (0, 0.42, 4.05), mc, 0.15, raiz)
    maos = {}
    for s in (-1, 1):
        if s == -1 and braco_e is not None:
            r = braco_e
        elif s == 1 and braco_d is not None:
            r = braco_d
        elif pose == 'andar':
            r = (-passo * 0.9 * s, s * 4, 0)
        elif pose == 'cruzado':
            r = (-75, 0, -s * 38)
        elif pose == 'acenar' and s == 1:
            r = (0, -150, 0)
        else:
            r = (0, s * 5, 0)
        piv = vazio(nome + '_ombro', (s * 1.5, 0, 3.9), raiz, rot=tuple(math.radians(v) for v in r))
        caixa('manga', (0.98, 0.98, 1.45), (0, 0, -0.68), mc, 0.08, piv)
        caixa('mao', (0.96, 0.96, 0.5), (0, 0, -1.63), mp, 0.12, piv)
        maos['e' if s < 0 else 'd'] = vazio('mao_' + ('e' if s < 0 else 'd'), (0, 0, -1.9), piv)
    caixa('cabeca', (1.25, 1.2, 1.2), (0, 0, 4.68), mp, 0.32, raiz)
    if mascara:
        mm = mat('mascara_' + mascara, mascara, 0.85)
        caixa('mascara', (1.32, 1.27, 1.28), (0, 0, 4.72), mm, 0.33, raiz)
        caixa('dobra', (1.36, 1.31, 0.3), (0, 0, 5.15), mm, 0.1, raiz)
        olhos = mat('olhos_mascara', '#e8d5c0', 0.6)
        caixa('fenda', (0.95, 0.05, 0.26), (0, -0.64, 4.78), olhos, 0.06, raiz)
        caixa('olho_e', (0.14, 0.05, 0.14), (-0.22, -0.67, 4.78), preto(), 0.03, raiz)
        caixa('olho_d', (0.14, 0.05, 0.14), (0.22, -0.67, 4.78), preto(), 0.03, raiz)
    else:
        bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0, -0.605, 4.68), rotation=(math.radians(90), 0, 0))
        f = bpy.context.active_object
        f.data.materials.append(face_mat(face))
        f.parent = raiz
    if oculos:
        caixa('oculos', (1.1, 0.12, 0.26), (0, -0.66, 4.78), preto(), 0.03, raiz)
    if cabelo and not mascara:
        mh = mat('cabelo_' + cabelo, cabelo, 0.8)
        caixa('cabelo', (1.35, 1.3, 0.42), (0, 0.04, 5.27), mh, 0.15, raiz)
        caixa('cabelo_tras', (1.35, 0.35, 0.8), (0, 0.5, 4.95), mh, 0.12, raiz)
    if bone:
        mb = mat('bone_' + bone, bone, 0.6)
        caixa('bone', (1.36, 1.3, 0.5), (0, 0.02, 5.3), mb, 0.18, raiz)
        caixa('aba', (1.0, 0.75, 0.08), (0, 0.85, 5.12), mb, 0.03, raiz)
    if com_coroa:
        coroa(raiz, z=5.42 if not cabelo else 5.55)
    if com_corrente:
        corrente(raiz)
    raiz.scale = (STUD * escala,) * 3
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    return {'raiz': raiz, 'mao_e': maos['e'], 'mao_d': maos['d']}


def prender(obj, pai):
    """liga um objeto (em coordenadas locais de studs) a uma mão do boneco"""
    obj.parent = pai


# ------------------------------------------------------------------ carros (em studs)
def carro(loc, rot_z, cor, neon=None, estilo='sedan', metal=0.6, escala=1.0):
    raiz = vazio('carro')
    mc = mat('carro_%s_%s' % (cor, metal), cor, 0.22, metal)
    vid = mat('vidro', '#0d1017', 0.05)
    farol = mat('farol', (1, 1, 1), 0.2, emis=(1, 0.95, 0.85), emis_forca=25)
    lant = mat('lanterna', '#b00000', 0.3, emis=(1, 0.05, 0.05), emis_forca=8)
    roda = mat('pneu', '#141414', 0.7)
    aro = mat('aro', '#c9c9c9', 0.2, 1.0) if estilo != 'esporte' else ouro()
    if estilo == 'esporte':
        caixa('base', (7.4, 16.0, 1.3), (0, 0, 1.45), mc, 0.5, raiz)
        for sx in (-1, 1):
            for yy in (-4.8, 4.8):
                caixa('paralama', (1.9, 4.4, 1.2), (sx * 2.85, yy, 2.2), mc, 0.55, raiz)
        caixa('capo', (5.6, 5.2, 0.7), (0, -5.0, 2.15), mc, 0.35, raiz, rot=(math.radians(-5), 0, 0))
        caixa('traseira', (6.0, 4.2, 0.9), (0, 5.3, 2.3), mc, 0.4, raiz)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1, location=(0, 0.6, 2.35))
        dome = bpy.context.active_object
        dome.scale = (2.7, 4.2, 1.45)
        dome.data.materials.append(vid)
        bpy.ops.object.shade_smooth()
        dome.parent = raiz
        caixa('aerofolio', (7.0, 1.3, 0.22), (0, 7.3, 3.5), mc, 0.08, raiz)
        for sx in (-1, 1):
            caixa('suporte', (0.3, 0.7, 0.9), (sx * 2.4, 7.2, 3.0), mc, 0.05, raiz)
        rr, zr = 1.25, 1.25
    elif estilo == 'classico':
        caixa('lataria', (7.6, 16.0, 2.3), (0, 0, 2.0), mc, 0.35, raiz)
        caixa('cabine', (6.4, 6.4, 1.9), (0, 1.5, 4.0), vid, 0.35, raiz)
        caixa('teto', (6.4, 5.6, 0.22), (0, 1.6, 5.0), mc, 0.1, raiz)
        listra = mat('listra', '#f3f3f3', 0.3)
        for s in (-0.6, 0.6):
            caixa('listra', (0.5, 16.05, 2.32), (s, 0, 2.01), listra, 0.3, raiz)
        caixa('entrada_ar', (2.2, 2.5, 0.5), (0, -4.0, 3.3), mc, 0.2, raiz)
        rr, zr = 1.4, 1.4
    else:
        caixa('lataria', (7.2, 15.0, 2.2), (0, 0, 2.0), mc, 0.45, raiz)
        caixa('cabine', (6.2, 7.0, 1.9), (0, 0.8, 3.95), vid, 0.5, raiz)
        caixa('teto', (6.0, 5.6, 0.25), (0, 0.9, 4.95), mc, 0.12, raiz)
        rr, zr = 1.3, 1.3
    for s in (-1, 1):
        yf = {'classico': -8.0, 'esporte': -8.0}.get(estilo, -7.5)
        caixa('farol', (1.6, 0.25, 0.35), (s * 2.5, yf, 1.85 if estilo == 'esporte' else 2.3), farol, 0.05, raiz)
        caixa('lanterna', (1.6, 0.25, 0.35), (s * 2.5, -yf, 1.85 if estilo == 'esporte' else 2.3), lant, 0.05, raiz)
        for yy in (-4.8, 4.8):
            cilindro('pneu', rr, 1.0, (s * 3.45, yy, zr), roda, rot=(0, math.radians(90), 0), pai=raiz)
            cilindro('aro', rr * 0.6, 1.04, (s * 3.45, yy, zr), aro, rot=(0, math.radians(90), 0), pai=raiz, vert=10)
    if neon:
        mn = mat('neon_' + neon, (0, 0, 0), 0.5, emis=neon, emis_forca=40)
        caixa('neon', (6.6, 14.0, 0.12), (0, 0, 0.8), mn, 0, raiz)
        d = bpy.data.lights.new('neon_luz', 'AREA')
        d.energy = 6
        d.color = srgb(neon)
        d.shape = 'RECTANGLE'
        d.size, d.size_y = 7, 14
        lo = bpy.data.objects.new('neon_luz', d)
        cena().collection.objects.link(lo)
        lo.parent = raiz
        lo.location = (0, 0, 0.6)
        lo.rotation_euler = (math.radians(180), 0, 0)
    raiz.scale = (STUD * escala,) * 3
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    return raiz


# ------------------------------------------------------------------ objetos (em studs)
def maco(pai, loc, rot=(0, 0, 0)):
    nota = mat('nota', '#3f9a4a', 0.7)
    cinta = mat('cinta', '#e9e2c8', 0.6)
    g = vazio('maco', loc, pai, rot)
    caixa('notas', (1.4, 0.7, 0.35), (0, 0, 0), nota, 0.05, g)
    caixa('cinta', (0.3, 0.72, 0.37), (0, 0, 0), cinta, 0.02, g)
    return g


def barra_ouro(pai, loc, rot=(0, 0, 0)):
    g = vazio('barra', loc, pai, rot)
    caixa('barra', (1.3, 0.6, 0.38), (0, 0, 0), ouro(), 0.1, g)
    return g


def sacola(pai, loc, cor='#3a3f2a', rot=(0, 0, 0), escala=1.0, com_cifrao=True):
    g = vazio('sacola', loc, pai, rot)
    m = mat('sacola_' + cor, cor, 0.85)
    caixa('corpo', (2.6, 1.6, 1.6), (0, 0, 0), m, 0.55, g)
    alca = mat('alca', '#1d1d1d', 0.7)
    caixa('alca', (0.2, 0.25, 1.0), (-0.5, 0, 1.0), alca, 0.05, g)
    caixa('alca2', (0.2, 0.25, 1.0), (0.5, 0, 1.0), alca, 0.05, g)
    caixa('alca_top', (1.2, 0.25, 0.2), (0, 0, 1.45), alca, 0.05, g)
    if com_cifrao:
        texto('$', (0, -0.82, 0.05), 1.0, mat('cifrao', '#e8e0c0', 0.5), extr=0.05, pai=g, bevel=0.01)
    g.scale = (escala,) * 3
    return g
