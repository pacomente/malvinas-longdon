"""Lo que hay alrededor de la formación en la primera parte: carpas de lona, tambores, bidones, cajones y una estufa, y las lomas del horizonte.
Los objetos chicos son escaneos de Poly Haven (CC0). Las carpas y las lomas están hechas acá.
Uso: python3 generar_campamento.py <carpeta con los .gltf de Poly Haven> <lona.jpg> <salida.glb> <lomas.glb>"""
import sys, math
from pathlib import Path
import numpy as np
import bpy
from PIL import Image
from mathutils import Matrix, Vector

DE, LONA, SALE, LOMAS = sys.argv[-4:]


def vaciar(): bpy.ops.wm.read_factory_settings(use_empty=True)


def traer(nombre, final, caras, largo=None):
    """Un escaneo como una sola malla, en metros y apoyado en el suelo."""
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(Path(DE) / nombre / f'{nombre}.gltf')); L = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH']
    for o in L: o.data = o.data.copy(); o.data.transform(o.matrix_world); o.parent = None; o.matrix_world = Matrix()
    for o in bpy.data.objects: o.select_set(o in L)
    bpy.context.view_layer.objects.active = L[0]
    if len(L) > 1: bpy.ops.object.join()
    o = L[0]; o.name = final
    if len(o.data.polygons) > caras: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = caras / len(o.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
    P = np.array([v.co for v in o.data.vertices]); a, b = P.min(0), P.max(0); o.data.transform(Matrix.Translation((-(a[0] + b[0]) / 2, -(a[1] + b[1]) / 2, -a[2]))); print(final, len(o.data.polygons), (b - a).round(2)); return o


def repintar():
    """El tambor viene rojo y con un cartel de explosivos, y el cajón muy naranja: los dos pasan a verde militar gastado, sin carteles."""
    r = f'{DE}/Barrel_01/textures/Barrel_01_explosive_diff_1k.jpg'; c = np.asarray(Image.open(r).convert('RGB')).astype(np.float32) / 255; n = len(c)
    for v0, v1 in ((.05, .22), (.51, .68)): a, b, w = int(v0 * n), int(v1 * n), int(.15 * n); c[a:b, int(.18 * n):int(.18 * n) + w] = c[int(.27 * n):int(.27 * n) + b - a, int(.18 * n):int(.18 * n) + w]
    pintado = np.clip((c.max(2) - c.min(2) - .22) / .2, 0, 1)[..., None]; k = (c.max(2) / .72)[..., None]; c = c * (1 - pintado) + np.array((.235, .245, .160)) * k * pintado; Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1')).save(r, quality=92)
    r = f'{DE}/wooden_military_crate/textures/wooden_military_crate_diff_1k.jpg'; c = np.asarray(Image.open(r).convert('RGB')).astype(np.float32) / 255; k = (c @ np.array((.4, .5, .1)))[..., None]; Image.fromarray((np.clip(c * .22 + k * np.array((1.22, 1.20, .78)) * .95, 0, 1) * 255).astype('u1')).save(r, quality=92)


def material(nombre, imagen=None, color=(1, 1, 1), rug=.95):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = rug; b.inputs['Base Color'].default_value = (*color, 1)
    if imagen: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(imagen); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    m.use_backface_culling = False; return m


def rejilla(nombre, P, uv, mat):
    n, k = P.shape[:2]; f = [(i * k + j, (i + 1) * k + j, (i + 1) * k + j + 1, i * k + j + 1) for i in range(n - 1) for j in range(k - 1)]; me = bpy.data.meshes.new(nombre); me.from_pydata(P.reshape(-1, 3).tolist(), [], f); c = me.uv_layers.new(name='UVMap'); U = uv.reshape(-1, 2)
    for l in me.loops: c.data[l.index].uv = U[l.vertex_index]
    me.polygons.foreach_set('use_smooth', [True] * len(f)); me.materials.append(mat); o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o


def ruido(x, y, semilla, escalas):
    r = np.random.default_rng(semilla); z = 0
    for largo, alto in escalas:
        for _ in range(7): g = r.uniform(0, 2 * np.pi); z = z + alto / 7 ** .5 * np.sin((x * np.cos(g) + y * np.sin(g)) * 2 * np.pi / (largo * r.uniform(.7, 1.4)) + r.uniform(0, 7))
    return z


def carpa(nombre, largo, ancho, alto, semilla, tela, palo):
    """A dos aguas: la tela cuelga entre los palos, tiene pliegues desde los vientos y el borde en el suelo."""
    u, v = np.meshgrid(np.linspace(0, 1, 61), np.linspace(-1, 1, 49), indexing='ij'); s = np.abs(v); y = (u - .5) * largo; x = v * ancho / 2 * (1 + .10 * s ** 3)
    comba = .07 * np.sin(np.pi * u) * alto * (1 - s * .4) + .055 * np.sin(np.pi * s) * (.6 + .4 * np.sin(np.pi * u)); z = alto * (1 - s) - comba + .10 * alto * np.exp(-((s - 1) / .08) ** 2) * 0
    pliegues = ruido(y * 1.0, x * .25, semilla, [(.55, .012), (.25, .006)]) + .018 * np.sin(y * 2 * np.pi / .8 + 3 * s) * s ** 2; z = np.maximum(z + pliegues * np.minimum(1, (1 - s) * 6 + .3), .01); x = x + pliegues * .6 * np.sign(v)
    P = np.dstack([x, y, z]); o = [rejilla(nombre, P, np.dstack([y / 2.2, v * ancho / 2.2]), tela)]
    for lado in (-1, 1):      # los frentes: dos paños que se cruzan, uno medio abierto
        a, b = np.meshgrid(np.linspace(0, 1, 15), np.linspace(-1, 1, 31), indexing='ij'); yy = lado * largo / 2 * .985; fz = (1 - np.abs(b)) * (alto - .02) * a; abre = np.where((b > 0) & (b < .55) & (lado > 0), .22 * np.sin(np.clip(b / .55, 0, 1) * np.pi) * (1 - a), 0)
        o.append(rejilla('Frente', np.dstack([b * ancho / 2 + abre, np.full_like(a, yy) + lado * (.03 * np.sin(b * 14 + semilla) * (1 - a * .6) - abre * .8), np.maximum(fz, .005)]), np.dstack([b * ancho / 2.2, fz / 2.2]), tela))
    def vara(p, q, r, mat):
        p, q = Vector(p), Vector(q); bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=r, depth=(q - p).length, location=(p + q) / 2, rotation=(q - p).to_track_quat('Z', 'Y').to_euler()); c = bpy.context.object; c.data.materials.append(mat); o.append(c)
    for lado in (-1, 1): vara((0, lado * largo / 2, 0), (0, lado * largo / 2, alto + .12), .022, palo); vara((0, lado * largo / 2, alto + .02), (0, lado * (largo / 2 + 1.3), 0), .004, palo)
    for k in range(4):
        for lado in (-1, 1): yk = (k / 3 - .5) * largo * .94; vara((lado * ancho / 2 * .72, yk, alto * .27), (lado * (ancho / 2 + .62), yk, 0), .004, palo); vara((lado * (ancho / 2 + .60), yk, 0), (lado * (ancho / 2 + .66), yk, .14), .012, palo)
    for x in bpy.data.objects: x.select_set(x in o)
    bpy.context.view_layer.objects.active = o[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join(); return o[0]


if not (Path(DE) / 'repintado').exists(): repintar(); (Path(DE) / 'repintado').touch()
vaciar(); traer('Barrel_01', 'Tambor', 3000); traer('metal_jerrycan_green', 'Bidon', 2500); traer('wooden_military_crate', 'CajonMilitar', 4000); traer('barrel_stove', 'Estufa', 4000)
tela, palo = material('lona_carpa', LONA), material('palo', None, (.16, .12, .08)); carpa('CarpaGrande', 5.2, 3.6, 2.15, 1, tela, palo); carpa('CarpaChica', 2.3, 1.9, 1.15, 5, tela, palo)
bpy.ops.export_scene.gltf(filepath=SALE, export_format='GLB', export_yup=True, export_image_format='JPEG', export_jpeg_quality=88, export_animations=False)

# Las lomas: dos anillos de cerros bajos, largos y pelados, con piedra arriba. Para el lado de la bahía (-Z del juego) quedan lejos y bajitas.
vaciar(); mats = [material('lomas', None, (.30, .28, .20))]
for k, (r0, r1, alto) in enumerate(((330., 700., 46.), (800., 1500., 105.))):
    a, t = np.meshgrid(np.linspace(0, 2 * np.pi, 361), np.linspace(0, 1, 25), indexing='ij'); r = r0 + (r1 - r0) * t; x, y = r * np.cos(a), r * np.sin(a); bahia = np.exp(-((np.angle(np.exp(1j * (a - np.pi / 2)))) / .75) ** 2)      # +Y de Blender es -Z del juego
    forma = np.sin(np.pi * np.clip(t * 1.1, 0, 1)) ** 1.3; h = .45 + ruido(x, y, 11 + k, [(900, .26), (380, .14)]); z = -36 + alto * forma * np.clip(h, .05, 1.3) * (1 - bahia * (.97 if k == 0 else .55)) + forma * (1 - bahia * .9) * ruido(x, y, 31 + k, [(90, 4.), (35, 1.8), (14, .8)]) - 6 * (t < .02)
    P = np.dstack([x, y, z]); P[-1] = P[0]; rejilla(f'Lomas{k}', P[:, ::-1], np.dstack([x, y]) / 40, mats[0])
bpy.ops.export_scene.gltf(filepath=LOMAS, export_format='GLB', export_yup=True, export_animations=False)
