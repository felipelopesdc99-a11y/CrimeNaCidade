"""Roda dentro do Blender: blender -b [arquivo.blend] --python blender_exportar.py -- <modo> <saida_dir> [entradas...]
modo fbx   : cada entrada é um .fbx; importa e exporta a cena inteira como <nome>.glb (mantém objetos separados, ex.: rodas)
modo blend : o .blend já está aberto; exporta cada objeto de malha como <objeto>.glb, com textura embutida
"""
import bpy, os, sys

args = sys.argv[sys.argv.index("--") + 1:]
modo, saida = args[0], args[1]
entradas = args[2:]
os.makedirs(saida, exist_ok=True)

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def exportar(caminho, selecionados=False):
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=selecionados,
                              export_apply=True, export_image_format="AUTO")

if modo == "fbx":
    for f in entradas:
        limpar()
        bpy.ops.import_scene.fbx(filepath=f)
        nome = os.path.splitext(os.path.basename(f))[0].replace(" ", "")
        objs = [o.name for o in bpy.context.scene.objects if o.type == "MESH"]
        exportar(os.path.join(saida, nome + ".glb"))
        print("EXPORTADO", nome, "objetos:", objs)
elif modo == "blend":
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        mats = [(s.material.name if s.material else None) for s in o.material_slots]
        imgs = []
        for s in o.material_slots:
            if s.material and s.material.use_nodes:
                imgs += [n.image.name for n in s.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
        nome = o.name.replace(" ", "_")
        exportar(os.path.join(saida, nome + ".glb"), selecionados=True)
        print("EXPORTADO", nome, "materiais:", mats, "imagens:", imgs, "dim:", tuple(round(x, 2) for x in o.dimensions))
