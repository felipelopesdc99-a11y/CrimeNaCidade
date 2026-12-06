"""Cena 'gangue na avenida' com os modelos do KitCidade (Kenney, CC0) + bonecos estilo Roblox feitos aqui.
Uso: python cena.py <saida.png> <largura> <altura> <amostras>"""
import bpy, sys, os, math, random
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
KIT = os.environ.get('KIT_CIDADE', os.path.join(AQUI, '..', 'kit', 'KitCidade'))
SAIDA, W, H, AMOSTRAS = sys.argv[-4], int(sys.argv[-3]), int(sys.argv[-2]), int(sys.argv[-1])
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
STUD = 0.05  # 20 studs por bloco, como no jogo


# ------------------------------------------------------------------ utilidades
def mat(nome, cor, rough=0.45, metal=0.0, emis=None, emis_forca=0.0):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if emis:
        b.inputs['Emission Color'].default_value = (*emis, 1)
        b.inputs['Emission Strength'].default_value = emis_forca
    return m


def srgb(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def caixa(nome, tam, loc, material, bevel=0.08, pai=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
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
    if pai:
        o.parent = pai
        o.matrix_parent_inverse = pai.matrix_world.inverted()
    return o


def vazio(nome, loc, pai=None):
    e = bpy.data.objects.new(nome, None)
    cena.collection.objects.link(e)
    e.location = loc
    if pai:
        e.parent = pai
    return e


def importar(arquivo, loc, rot_z=0.0, escala=1.0):
    antes = set(cena.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(KIT, arquivo))
    novos = [o for o in cena.objects if o not in antes]
    raiz = vazio('kit_' + arquivo, (0, 0, 0))
    for o in novos:
        if o.parent is None:
            o.parent = raiz
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    raiz.scale = (escala,) * 3
    return raiz


DIM = {  # x (largura), y (profundidade) dos prédios (medidos)
    'building-a.glb': (0.88, 0.94), 'building-b.glb': (0.97, 0.94), 'building-c.glb': (0.88, 1.09),
    'building-g.glb': (0.97, 0.92), 'building-h.glb': (0.88, 1.01), 'building-i.glb': (1.24, 1.30),
    'building-j.glb': (2.08, 1.34), 'building-k.glb': (2.08, 0.94), 'building-n.glb': (2.32, 1.82),
    'building-skyscraper-a.glb': (1.36, 1.36), 'building-skyscraper-b.glb': (1.36, 1.36),
    'building-skyscraper-c.glb': (1.28, 1.39), 'building-skyscraper-d.glb': (1.28, 1.39),
    'building-skyscraper-e.glb': (1.29, 1.24),
}

# ------------------------------------------------------------------ rua
asfalto = mat('asfalto', srgb('#2b2c30'), 0.8)
calcada = mat('calcada', srgb('#9a968e'), 0.9)
meiofio = mat('meiofio', srgb('#c9c5bc'), 0.8)
faixa_b = mat('faixa_b', srgb('#e9e6dc'), 0.6)
faixa_a = mat('faixa_a', srgb('#e8b020'), 0.6)
for s_ in (-1, 1):
    caixa('faixa_amarela', (0.008, 60, 0.002), (s_ * 0.012, 20, 0.001), faixa_a, bevel=0)
    for i in range(-4, 60):
        caixa('faixa_branca', (0.007, 0.22, 0.002), (s_ * 0.255, i * 0.5, 0.001), faixa_b, bevel=0)
# chão largo por baixo (para não ter buraco no horizonte)
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 20, -0.002))
bpy.context.active_object.data.materials.append(asfalto)
for lado in (-1, 1):
    caixa('calcada', (0.32, 60, 0.02), (lado * 0.66, 20, 0.01), calcada, bevel=0)
    caixa('meiofio', (0.03, 60, 0.024), (lado * 0.515, 20, 0.012), meiofio, bevel=0.004)

# ------------------------------------------------------------------ prédios dos dois lados
FRENTE = ['building-a.glb', 'building-b.glb', 'building-g.glb', 'building-h.glb', 'building-k.glb',
          'building-c.glb', 'building-j.glb', 'building-i.glb']
for lado in (-1, 1):
    y = -1.5 if lado < 0 else -1.2
    k = 0 if lado < 0 else 3
    while y < 22:
        arq = FRENTE[k % len(FRENTE)]
        k += 1
        larg, prof = DIM[arq]
        rot = math.radians(90) if lado < 0 else math.radians(-90)
        x = lado * (0.82 + prof / 2)
        importar(arq, (x, y + larg / 2, 0), rot_z=rot)
        y += larg + 0.03
# arranha-céus no fundo
for i, arq in enumerate(['building-skyscraper-b.glb', 'building-skyscraper-d.glb', 'building-skyscraper-c.glb',
                         'building-skyscraper-e.glb', 'building-skyscraper-a.glb']):
    importar(arq, (-3 + i * 1.6 + random.uniform(-0.3, 0.3), 27 + random.uniform(0, 3), 0), rot_z=math.radians(180))

# postes e semáforo
for i in range(0, 22, 3):
    for lado in (-1, 1):
        importar('light-square.glb', (lado * 0.56, i + 0.4, 0.02), rot_z=math.radians(90 if lado < 0 else -90))
        lz = bpy.data.lights.new('poste', 'POINT')
        lz.energy = 1.2
        lz.color = srgb('#ffc98a')
        lz.shadow_soft_size = 0.05
        lo = bpy.data.objects.new('poste_luz', lz)
        cena.collection.objects.link(lo)
        lo.location = (lado * 0.48, i + 0.4, 0.58)
importar('traffic-light.glb', (0.56, 5.2, 0.02), rot_z=math.radians(-90))
importar('dumpster.glb', (-0.70, 2.3, 0.02), rot_z=math.radians(90))
importar('construction-cone.glb', (0.40, 1.6, 0.0))
importar('construction-cone.glb', (0.45, 1.75, 0.0))


# ------------------------------------------------------------------ boneco estilo Roblox (R15 em blocos)
PELE = {'amarela': srgb('#f5cd30'), 'clara': srgb('#eab892'), 'media': srgb('#cc8e69'), 'escura': srgb('#6b4128')}
OURO = mat('ouro', srgb('#f2b632'), 0.22, 1.0)
PRETO = mat('preto', srgb('#16171a'), 0.5)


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


def boneco(nome, loc, rot_z, pele, camisa, calca, tenis, face='face_sorriso.png', passo=0.0,
           coroa=False, bone=None, oculos=False, corrente=False, cabelo=None, capuz=False, braco_cruzado=False):
    raiz = vazio(nome, (0, 0, 0))
    mp = mat('pele_' + pele, PELE[pele], 0.5)
    mc = mat('camisa_' + camisa, srgb(camisa), 0.6)
    ml = mat('calca_' + calca, srgb(calca), 0.7)
    mt = mat('tenis_' + tenis, srgb(tenis), 0.5)
    # pernas (pivô no quadril)
    for s, ang in ((-1, passo), (1, -passo)):
        piv = vazio(nome + '_quadril', (s * 0.5, 0, 2.0), raiz)
        piv.rotation_euler = (math.radians(ang), 0, 0)
        caixa('perna', (0.98, 0.98, 1.7), (s * 0.5, 0, 1.15), ml, 0.08, piv)
        caixa('tenis', (1.02, 1.15, 0.34), (s * 0.5, -0.06, 0.17), mt, 0.1, piv)
    # tronco
    tronco = caixa('tronco', (2.0, 1.0, 2.0), (0, 0, 3.0), mc, 0.1, raiz)
    if capuz:
        caixa('capuz', (1.5, 0.5, 0.45), (0, 0.42, 4.05), mc, 0.15, raiz)
    # braços (pivô no ombro)
    for s, ang in ((-1, -passo * 0.9), (1, passo * 0.9)):
        piv = vazio(nome + '_ombro', (s * 1.5, 0, 3.9), raiz)
        if braco_cruzado:
            piv.rotation_euler = (math.radians(-70), 0, math.radians(-s * 35))
        else:
            piv.rotation_euler = (math.radians(ang), math.radians(s * 4), 0)
        caixa('manga', (0.98, 0.98, 1.45), (s * 1.5, 0, 3.22), mc, 0.08, piv)
        caixa('mao', (0.96, 0.96, 0.5), (s * 1.5, 0, 2.27), mp, 0.12, piv)
    # cabeça
    cab = caixa('cabeca', (1.25, 1.2, 1.2), (0, 0, 4.68), mp, 0.32, raiz)
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0, -0.605, 4.68), rotation=(math.radians(90), 0, 0))
    f = bpy.context.active_object
    f.data.materials.append(face_mat(face))
    f.parent = raiz
    if oculos:
        caixa('oculos', (1.1, 0.12, 0.26), (0, -0.66, 4.78), PRETO, 0.03, raiz)
    if cabelo:
        mh = mat('cabelo_' + cabelo, srgb(cabelo), 0.8)
        caixa('cabelo', (1.35, 1.3, 0.42), (0, 0.04, 5.27), mh, 0.15, raiz)
        caixa('cabelo_tras', (1.35, 0.35, 0.8), (0, 0.5, 4.95), mh, 0.12, raiz)
    if bone:
        mb = mat('bone_' + bone, srgb(bone), 0.6)
        caixa('bone', (1.36, 1.3, 0.5), (0, 0.02, 5.3), mb, 0.18, raiz)
        caixa('aba', (1.0, 0.75, 0.08), (0, 0.85, 5.12), mb, 0.03, raiz)  # aba para trás
    if coroa:
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.62, depth=0.3, location=(0, 0, 5.42))
        anel = bpy.context.active_object
        anel.data.materials.append(OURO)
        anel.parent = raiz
        anel.rotation_euler = (math.radians(-6), math.radians(8), 0)
        for i in range(6):
            a = i / 6 * math.tau + 0.26
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.2, depth=0.42,
                                            location=(math.cos(a) * 0.55, math.sin(a) * 0.55, 5.74))
            c = bpy.context.active_object
            c.data.materials.append(OURO)
            c.parent = raiz
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(math.cos(a) * 0.55, math.sin(a) * 0.55, 5.97))
            bb = bpy.context.active_object
            bb.data.materials.append(OURO)
            bb.parent = raiz
    if corrente:
        n = 22
        for i in range(n + 1):
            t = math.pi * i / n
            x = -0.62 * math.cos(t)
            z = 3.98 - 0.78 * math.sin(t)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.085, location=(x, -0.53, z))
            e = bpy.context.active_object
            e.data.materials.append(OURO)
            e.parent = raiz
            bpy.ops.object.shade_smooth()
        caixa('pingente', (0.32, 0.1, 0.36), (0, -0.56, 3.08), OURO, 0.06, raiz)
    raiz.scale = (STUD,) * 3
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    return raiz


# gangue andando na direção da câmera (câmera em -Y)
boneco('b1', (-0.235, 0.62, 0), math.radians(8), 'escura', '#1d1f24', '#2d3a55', '#f2f2f2', 'face_confiante.png',
       passo=16, oculos=True, cabelo='#111111')
boneco('b2', (-0.08, 0.50, 0), math.radians(3), 'amarela', '#e8e8e8', '#3a4f7a', '#222222', 'face_sorriso.png',
       passo=-20, bone='#c0262d', corrente=True)
boneco('b3', (0.075, 0.42, 0), math.radians(-2), 'clara', '#121316', '#1b1b1d', '#f5f5f5', 'face_confiante.png',
       passo=18, coroa=True, corrente=True, cabelo='#3b2414')
boneco('b4', (0.235, 0.56, 0), math.radians(-10), 'media', '#5b2a86', '#2b2b2e', '#111111', 'face_serio.png',
       passo=-14, capuz=True, oculos=True, cabelo='#1a1a1a')


# ------------------------------------------------------------------ carro com neon (atrás da gangue)
def carro(loc, rot_z, cor, neon):
    raiz = vazio('carro', (0, 0, 0))
    mc = mat('carro_' + cor, srgb(cor), 0.28, 0.6)
    vid = mat('vidro', srgb('#0d1017'), 0.08)
    caixa('lataria', (7.2, 15.0, 2.2), (0, 0, 2.0), mc, 0.45, raiz)
    caixa('cabine', (6.2, 7.0, 1.9), (0, 0.8, 3.95), vid, 0.5, raiz)
    caixa('teto', (6.0, 5.6, 0.25), (0, 0.9, 4.95), mc, 0.12, raiz)
    farol = mat('farol', (1, 1, 1), 0.2, emis=(1, 0.95, 0.85), emis_forca=25)
    lanterna = mat('lanterna', srgb('#b00000'), 0.3, emis=(1, 0.05, 0.05), emis_forca=8)
    for s in (-1, 1):
        caixa('farol', (1.6, 0.2, 0.45), (s * 2.6, -7.5, 2.35), farol, 0.05, raiz)
        caixa('lanterna', (1.6, 0.2, 0.45), (s * 2.6, 7.5, 2.35), lanterna, 0.05, raiz)
        for yy in (-4.6, 4.6):
            bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1.3, depth=1.0, location=(s * 3.4, yy, 1.3),
                                                rotation=(0, math.radians(90), 0))
            r = bpy.context.active_object
            r.data.materials.append(PRETO)
            r.parent = raiz
            bpy.ops.object.shade_smooth()
    mn = mat('neon', (0, 0, 0), 0.5, emis=srgb(neon), emis_forca=40)
    caixa('neon', (6.6, 14.0, 0.12), (0, 0, 0.85), mn, 0, raiz)
    luz = bpy.data.lights.new('neon_luz', 'AREA')
    luz.energy = 6
    luz.color = srgb(neon)
    luz.shape = 'RECTANGLE'
    luz.size, luz.size_y = 7, 14
    lo = bpy.data.objects.new('neon_luz', luz)
    cena.collection.objects.link(lo)
    lo.parent = raiz
    lo.location = (0, 0, 0.7)
    lo.rotation_euler = (math.radians(180), 0, 0)
    raiz.scale = (STUD,) * 3
    raiz.location = loc
    raiz.rotation_euler = (0, 0, rot_z)
    return raiz


carro((0.42, 0.98, 0), math.radians(-55), '#101114', '#9b30ff')

# ------------------------------------------------------------------ luz e céu (fim de tarde)
mundo = bpy.data.worlds.new('ceu')
cena.world = mundo
mundo.use_nodes = True
nt = mundo.node_tree
coord = nt.nodes.new('ShaderNodeTexCoord')
sep = nt.nodes.new('ShaderNodeSeparateXYZ')
ramp = nt.nodes.new('ShaderNodeValToRGB')
nt.links.new(coord.outputs['Generated'], sep.inputs[0])
nt.links.new(sep.outputs['Z'], ramp.inputs['Fac'])
el = ramp.color_ramp.elements
el[0].position, el[0].color = 0.0, (*srgb('#ffb15c'), 1)
el[1].position, el[1].color = 0.22, (*srgb('#5a3a8a'), 1)
e2 = el.new(0.07)
e2.color = (*srgb('#f0628a'), 1)
e3 = el.new(0.5)
e3.color = (*srgb('#232455'), 1)
nt.links.new(ramp.outputs['Color'], nt.nodes['Background'].inputs['Color'])
nt.nodes['Background'].inputs['Strength'].default_value = 0.9


sol = bpy.data.lights.new('sol', 'SUN')
sol.energy = 5.0
sol.color = srgb('#ffb066')
sol.angle = math.radians(1.5)
so = bpy.data.objects.new('sol', sol)
cena.collection.objects.link(so)
so.rotation_euler = (math.radians(80), 0, math.radians(205))  # vem do fundo, um pouco à esquerda: luz de contorno

preench = bpy.data.lights.new('preenchimento', 'AREA')
preench.energy = 7
preench.size = 1.2
preench.color = srgb('#b9c8ff')
po = bpy.data.objects.new('preench', preench)
cena.collection.objects.link(po)
po.location = (0.6, -0.9, 0.5)
po.rotation_euler = (math.radians(70), 0, math.radians(35))

chave = bpy.data.lights.new('chave', 'AREA')
chave.energy = 22
chave.size = 0.8
chave.color = srgb('#ffd6a8')
ko = bpy.data.objects.new('chave', chave)
cena.collection.objects.link(ko)
ko.location = (-0.55, -0.35, 0.55)
ko.rotation_euler = (Vector((0, 0.5, 0.15)) - ko.location).to_track_quat('-Z', 'Y').to_euler()
contra = bpy.data.lights.new('contra', 'AREA')
contra.energy = 14
contra.size = 0.6
contra.color = srgb('#ff9a5a')
ro = bpy.data.objects.new('contra', contra)
cena.collection.objects.link(ro)
ro.location = (0.1, 1.3, 0.35)
ro.rotation_euler = (Vector((0, 0.5, 0.15)) - ro.location).to_track_quat('-Z', 'Y').to_euler()

# ------------------------------------------------------------------ câmera
cam = bpy.data.cameras.new('cam')
cam.lens = 30
cam.dof.use_dof = True
cam.dof.aperture_fstop = 2.0
co = bpy.data.objects.new('cam', cam)
cena.collection.objects.link(co)
cena.camera = co
co.location = (0.02, -0.50, 0.045)
alvo = Vector((0.0, 1.2, 0.26))
co.rotation_euler = (alvo - co.location).to_track_quat('-Z', 'Y').to_euler()
cam.dof.focus_distance = (Vector((0, 0.5, 0.13)) - co.location).length

# ------------------------------------------------------------------ render
cena.render.engine = 'CYCLES'
cena.cycles.device = 'CPU'
cena.cycles.samples = AMOSTRAS
cena.cycles.use_denoising = True
cena.render.resolution_x, cena.render.resolution_y = W, H
cena.render.film_transparent = False
try:
    cena.view_settings.view_transform = 'AgX'
    cena.view_settings.look = 'AgX - Medium High Contrast'
except TypeError:
    pass
cena.view_settings.exposure = 0.4
cena.render.image_settings.file_format = 'PNG'
cena.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print('OK', SAIDA)
