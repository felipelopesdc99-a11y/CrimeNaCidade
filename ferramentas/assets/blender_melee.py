"""blender -b --python blender_melee.py -- <pasta_do_pack> <saida_dir>
Para cada pasta de arma: importa o .fbx, junta as malhas, monta um material com Base Color (+ Normal se for OpenGL),
reduz as imagens para no máximo 1024 px e exporta <Arma>.glb com as imagens embutidas.
"""
import bpy, os, sys, glob

args = sys.argv[sys.argv.index("--") + 1:]
pack, saida = args[0], args[1]
os.makedirs(saida, exist_ok=True)
MAX = 1024

def achar(pasta, sufixos):
    for f in sorted(glob.glob(os.path.join(pasta, "*.png"))):
        n = os.path.basename(f).lower()
        if any(n.endswith(s) for s in sufixos):
            return f
    return None

def carregar(caminho, cor=True):
    img = bpy.data.images.load(caminho)
    w, h = img.size
    if max(w, h) > MAX:
        k = MAX / max(w, h)
        img.scale(max(1, int(w * k)), max(1, int(h * k)))
    espaco = "sRGB" if cor else "Non-Color"
    # copia os pixels (já reduzidos) para uma imagem nova, grava num arquivo temporário e usa esse
    import numpy as np
    w2, h2 = img.size
    px = np.empty(w2 * h2 * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    novo = bpy.data.images.new(os.path.basename(caminho), w2, h2, alpha=True)
    novo.colorspace_settings.name = espaco
    novo.pixels.foreach_set(px)
    tmp = os.path.join(saida, "_tmp_" + os.path.basename(caminho))
    novo.filepath_raw = tmp
    novo.file_format = "PNG"
    novo.save()
    final = bpy.data.images.load(tmp)
    final.colorspace_settings.name = espaco
    final.pack()
    return final

for fbx in sorted(glob.glob(os.path.join(pack, "**", "*.fbx"), recursive=True)):
    pasta = os.path.dirname(fbx)
    nome = os.path.splitext(os.path.basename(fbx))[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    if not malhas:
        print("SEM MALHA", nome); continue
    bpy.ops.object.select_all(action="DESELECT")
    for o in malhas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    if len(malhas) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = nome

    base = achar(pasta, ["_base_color.png", "_basecolor.png", "_albedo.png", "_diffuse.png"])
    normal_gl = achar(pasta, ["_normal.png", "_normal_opengl.png"])
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if base:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = carregar(base, True)
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if normal_gl:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = carregar(normal_gl, False)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.6
    obj.data.materials.clear()
    obj.data.materials.append(mat)

    bpy.ops.export_scene.gltf(filepath=os.path.join(saida, nome + ".glb"), export_format="GLB",
                              use_selection=False, export_apply=True, export_image_format="AUTO")
    d = obj.dimensions
    print("EXPORTADO", nome, "| cor:", os.path.basename(base) if base else None,
          "| normal:", os.path.basename(normal_gl) if normal_gl else None,
          "| dim:", tuple(round(x, 3) for x in d), "| tris:", sum(len(p.vertices) - 2 for p in obj.data.polygons))
