
import bpy, os

OUTPUT_DIR = r"C:\Users\windows 10\Videos\Bola_De_Ouro"
TEX_SIZE = 2048
OBJ_NAME = "Sphere"
MAT_NAME = "ouro"

obj = bpy.data.objects[OBJ_NAME]
mat = bpy.data.materials[MAT_NAME]
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.context.scene.render.engine = 'CYCLES'
bpy.context.scene.cycles.samples = 32

def make_img(name, data=True):
    n = f"Bake_{name}"
    if n in bpy.data.images: bpy.data.images.remove(bpy.data.images[n])
    img = bpy.data.images.new(n, width=TEX_SIZE, height=TEX_SIZE)
    img.colorspace_settings.name = 'Non-Color' if data else 'sRGB'
    return img

def set_target(mat, img):
    nodes = mat.node_tree.nodes
    old = nodes.get("__BT__")
    if old: nodes.remove(old)
    tn = nodes.new('ShaderNodeTexImage')
    tn.name = "__BT__"
    tn.image = img
    for n in nodes: n.select = False
    tn.select = True
    nodes.active = tn

def clean(mat):
    nodes = mat.node_tree.nodes
    old = nodes.get("__BT__")
    if old: nodes.remove(old)

def save_img(img, filename):
    img.filepath_raw = os.path.join(OUTPUT_DIR, filename)
    img.file_format = 'PNG'
    img.save()
    print(f"Salvo: {img.filepath_raw}")

# NORMAL
print("Bakendo Normal...")
img = make_img("Normal")
set_target(mat, img)
bpy.ops.object.bake(type='NORMAL')
save_img(img, "BoladeOuro_Normal.png")
clean(mat)

# AO (samples reduzidos)
print("Bakendo AO...")
bpy.context.scene.cycles.samples = 64
img = make_img("AO")
set_target(mat, img)
bpy.ops.object.bake(type='AO')
save_img(img, "BoladeOuro_AO.png")
clean(mat)

# Agora montar material com imagens bakeadas p/ GLTF
print("Montando material bakeado...")
mat2 = bpy.data.materials.new("ouro_baked")
mat2.use_nodes = True
nodes = mat2.node_tree.nodes
links = mat2.node_tree.links
nodes.clear()

pbsdf = nodes.new('ShaderNodeBsdfPrincipled')
pbsdf.location = (400, 0)
out = nodes.new('ShaderNodeOutputMaterial')
out.location = (700, 0)
links.new(pbsdf.outputs['BSDF'], out.inputs['Surface'])

def add_tex(name, filepath, data=True, loc=(0,0)):
    n = nodes.new('ShaderNodeTexImage')
    n.location = loc
    img = bpy.data.images.get(f"Bake_{name}")
    if img: n.image = img
    if data: n.image.colorspace_settings.name = 'Non-Color'
    return n

bc   = add_tex("BaseColor", "", data=False, loc=(-300, 300))
met  = add_tex("Metallic",  "", loc=(-300, 0))
rgh  = add_tex("Roughness", "", loc=(-300,-300))
nrm  = add_tex("Normal",    "", loc=(-600,-600))
nm   = nodes.new('ShaderNodeNormalMap')
nm.location = (-300, -600)

links.new(bc.outputs['Color'],  pbsdf.inputs['Base Color'])
links.new(met.outputs['Color'], pbsdf.inputs['Metallic'])
links.new(rgh.outputs['Color'], pbsdf.inputs['Roughness'])
links.new(nrm.outputs['Color'], nm.inputs['Color'])
links.new(nm.outputs['Normal'], pbsdf.inputs['Normal'])

# Substituir material no objeto
if obj.data.materials:
    obj.data.materials[0] = mat2
else:
    obj.data.materials.append(mat2)

# EXPORTAR GLTF
print("Exportando GLTF...")
gltf_path = os.path.join(OUTPUT_DIR, "BoladeOuro.gltf")
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=gltf_path,
    export_format='GLTF_SEPARATE',
    use_selection=True,
    export_image_format='PNG',
    export_materials='EXPORT',
    export_normals=True,
    export_tangents=True,
    export_texcoords=True,
    export_apply=True,
)
print(f"GLTF exportado: {gltf_path}")
print("=== CONCLUÍDO ===")
