"""Cambia a una persona de La Plata o del cuartel por una de la biblioteca Rocketbox de Microsoft (MIT), con su ropa, sobre el mismo esqueleto: las posturas de cada escena y lo que tiene en las manos siguen sirviendo.
Antes hay que correr movimientos_reales.py con la lista "civil", que deja movimientos_civil.npz en la carpeta de texturas.
Uso: python3 civil_real.py <carpeta Assets de Rocketbox> <carpeta de texturas> <modelo.glb> <salida.glb> <quién>"""
import math, os
import numpy as np
import bpy, bmesh
from PIL import Image, ImageFilter
from mathutils import Vector, Matrix
from gente_comun import *
from gente_comun import ROCKET, TEX, ENTRA, SALE, QUIEN

P, A, SOLDADO = 'Professions/', 'Adults/', 'Professions/Military_Male_05'
# De quién es la ropa, de quién la cara, y cómo se retoca cada tela: (dónde, giro de color, saturación, luz)
GENTE = {
    'padre': (A + 'Male_Adult_13', None, (0, .75, .95)), 'madre': (A + 'Female_Adult_09', None, (0, 1, 1)), 'elvira': (P + 'Business_Female_02', None, (0, .85, .95)), 'laura': ('Children/Female_Child_01', None, (0, .8, .95)),
    'hombre': (A + 'Male_Adult_07', P + 'Police_Male_07', (0, .6, .7)), 'beto': (A + 'Male_Adult_06', P + 'Sports_Male_04', (0, .75, .8)), 'ramon': (A + 'Male_Adult_02', P + 'Business_Male_05', (0, 1, .9)), 'martin': (A + 'Male_Adult_08', P + 'Medical_Male_02', (0, .8, .9)),
    'fila_1': (A + 'Male_Adult_14', P + 'Business_Male_03', (0, 1, .9)), 'fila_2': (P + 'Business_Male_06', None, (0, 1, .9)), 'peluquero': (P + 'Medical_Male_01', A + 'Male_Adult_11', (0, 1, .85)),
    'martin_chico': ('Children/Male_Child_01', None, (0, .6, .8)), 'vecino_1': ('Children/Male_Child_01', None, (.45, .6, .7)), 'vecino_2': (A + 'Male_Adult_02', None, (0, 1, .85)), 'vecino_3': (A + 'Male_Adult_06', None, (0, .8, .8)), 'vecino_4': (A + 'Male_Adult_11', None, (0, 1, 1)), 'vecino_5': (A + 'Female_Adult_05', None, (0, .7, .9)), 'vecino_6': (P + 'Wood_Male_01', None, (0, .9, .85)),
    'vecino_7': (A + 'Female_Adult_11', None, (0, 1, 1)), 'vecino_8': (A + 'Female_Adult_14', None, (0, 1, .95)), 'vecino_9': (A + 'Male_Adult_05', None, (0, .8, .85)), 'vecino_10': (A + 'Male_Adult_10', None, (0, .85, .9)), 'vecino_11': (A + 'Female_Adult_01', A + 'Female_Adult_02', (.09, .55, .95)), 'vecino_12': (A + 'Female_Adult_07', None, (0, 1, 1)),
    'beto_soldado': (SOLDADO, P + 'Sports_Male_04', 'claro'), 'ramon_soldado': (SOLDADO, P + 'Business_Male_05', 'trigo'), 'sosa': (SOLDADO, A + 'Male_Adult_20', 'claro'), 'recluta_1': (SOLDADO, P + 'Business_Male_06', 'trigo'), 'recluta_2': (SOLDADO, P + 'Business_Male_03', 'claro'), 'recluta_3': (SOLDADO, A + 'Male_Adult_02', 'claro')}
# Lo que no es cuerpo ni ropa y se queda como estaba
QUEDAN = ('Foto', 'Almohada', 'Frazada', 'Sabana', 'Mantita', 'Camara', 'Maquina', 'Capa', 'Carta', 'Panuelo', 'Gorra')
GESTOS |= {'Sonrisa': {'AU_12_LipCornerPuller': 1., 'AU_06_CheekRaiser': .6}}
cuerpo_de, cara_de, tela = GENTE[QUIEN]; cara_de = cara_de or cuerpo_de; MUJER = 'Female' in cara_de


def textura(quien, parte, lado, tono=None):
    """Pasa una hoja de Rocketbox a jpg o png, más chica y con el color retocado. Devuelve el nombre."""
    carpeta = f'{ROCKET}/Avatars/{quien}/Textures'; archivo = next((f for f in sorted(os.listdir(carpeta)) if f.split('_', 1)[1] == f'{parte}.tga'), None)
    if not archivo: return None
    n = f'{quien.split("/")[1].lower()}_{parte}' + ('' if not tono or tono == (0, 1, 1) else '_' + ''.join(str(int(x * 100)) for x in tono)); sale_ = f'{TEX}/{n}.' + ('png' if 'opacity' in parte else 'jpg')
    if os.path.exists(sale_): return n
    im = Image.open(f'{carpeta}/{archivo}'); im = im.convert('RGBA' if 'opacity' in parte else 'RGB').resize((lado, lado), Image.LANCZOS)
    if n.startswith('male_child_01_body_color'):      # sin el dibujo del pecho, que es de otra época: se tapa con la tela de al lado
        x0, y0, x1, y1 = (int(k * lado) for k in (.43, .53, .57, .70)); t = im.crop((x0, y0 + int(.175 * lado), x1, y0 + int(.265 * lado))).resize((x1 - x0, y1 - y0), Image.BICUBIC); borde = Image.new('L', t.size, 0); borde.paste(255, (14, 14, t.size[0] - 14, t.size[1] - 14)); im.paste(t, (x0, y0), borde.filter(ImageFilter.GaussianBlur(7)))
    if tono and tono != (0, 1, 1):
        a = np.asarray(im, np.float32) / 255; h = np.asarray(im.convert('HSV'), np.float32) / 255
        # La piel de las manos y del cuello no se toca
        piel = (h[..., 0] > .01) & (h[..., 0] < .085) & (h[..., 1] > .22) & (h[..., 1] < .62) & (h[..., 2] > .45); piel = np.asarray(Image.fromarray((piel * 255).astype(np.uint8)).resize((lado // 8, lado // 8), Image.BOX).resize((lado, lado), Image.BILINEAR), np.float32)[..., None] / 255; piel = np.clip(piel * 1.6 - .4, 0, 1)
        magenta = (h[..., 0] > .74) & (h[..., 0] < .97) & (h[..., 1] > .2)      # los rosas chillones pasan a ladrillo
        h[..., 0][magenta] = .035; h[..., 1][magenta] *= .72; h[..., 2][magenta] *= .62
        g = np.dstack([(h[..., 0] + tono[0]) % 1, h[..., 1] * tono[1], h[..., 2] * tono[2]]); b = np.asarray(Image.fromarray((g * 255).astype(np.uint8), 'HSV').convert('RGB'), np.float32) / 255; im = Image.fromarray(((b * (1 - piel) + a * piel) * 255).astype(np.uint8))
    im.save(sale_, quality=90); return n


def rapar(nombre, sale_):
    """La misma cara con la máquina pasada: donde había rulos queda el cuero cabelludo con el pelo al ras."""
    im = Image.open(f'{TEX}/{nombre}.jpg'); a = np.asarray(im, np.float32) / 255; h = np.asarray(im.convert('HSV'), np.float32) / 255; n = a.shape[0]; y, x = np.mgrid[:n, :n] / n
    es = (h[..., 2] < .52) & (y < .56); es &= ~((x > .34) & (x < .66) & (y > .16) & (y < .5)); lugar = ((np.abs(x - .5) > .15) | (y < .14)) & (y < .60)
    m = Image.fromarray((es * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(9)); m = np.clip(np.asarray(m, np.float32) / 255 * 1.7 - .25, 0, 1) * lugar; m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), np.float32)[..., None] / 255
    piel = np.median(a[int(.14 * n):int(.2 * n), int(.42 * n):int(.58 * n)].reshape(-1, 3), 0); r = np.random.default_rng(4); fino = np.asarray(Image.fromarray((r.random((n, n)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)), np.float32) / 255 - .5; ancho = np.asarray(Image.fromarray((r.random((n // 32, n // 32)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), np.float32) / 255 - .5
    ras = (piel * np.array([.50, .47, .46]))[None, None] * (1 + fino * 1.1 + ancho * .10)[..., None]; Image.fromarray((np.clip(a * (1 - m) + ras * m, 0, 1) * 255).astype(np.uint8)).save(sale_, quality=92)


def franjas(o):
    """Segunda hoja de coordenadas para el corte: a lo ancho de la cabeza, y de la nuca (1) a la frente (0)."""
    c = ojos + Vector((0, .085, .02)); u = o.data.uv_layers.new(name='Franjas')
    for l in o.data.loops: v = o.data.vertices[l.vertex_index].co - c; g = math.atan2(v.z, v.y); g = g if g > -1.6 else g + 2 * math.pi; u.data[l.index].uv = (max(0, min(1, (v.x + .09) / .18)), 1 - max(0, min(1, (g + .6) / 3.3)))


def pelo(nombre, hoja):
    """Mechones y pestañas: recortados por la transparencia de su hoja."""
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = .6
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{hoja}.png', check_existing=True); nt.links.new(t.outputs[0], b.inputs['Base Color']); k = nt.nodes.new('ShaderNodeMath'); k.operation = 'GREATER_THAN'; k.inputs[1].default_value = .38
    nt.links.new(t.outputs[1], k.inputs[0]); nt.links.new(k.outputs[0], b.inputs['Alpha']); return m


bpy.context.scene.frame_set(0); viejos_ojos = [o.matrix_world @ v.co for o in viejas if o.name.startswith('Ojos') for v in o.data.vertices]; viejos_ojos = sum(viejos_ojos, Vector()) / max(1, len(viejos_ojos))
for o in viejas:
    if not o.name.startswith(QUEDAN): bpy.data.objects.remove(o)

# El cuerpo, con su ropa
a, m, juntas, ojos_, nuevos = traer(cuerpo_de); sale, deltas, pesos, matriz = calzar(m, juntas, True); matriz_cuerpo = matriz; que = lambda c: m.data.materials[m.data.polygons[c].material_index].name
todas = range(len(m.data.polygons)); solo_ropa = [c for c in todas if 'body' in que(c)] or [c for c in todas if 'head' not in que(c) and 'opacity' not in que(c)]
if cuerpo_de == SOLDADO: ropa = material('tela_uniforme', f'uniforme_{tela}', 'uniforme_normal', .92, 1.3)
else: ropa = material('ropa', textura(cuerpo_de, 'body_color', 1024, tela), textura(cuerpo_de, 'body_normal', 1024), .88, 1.1)
if QUIEN == 'martin': solo_ropa = [c for c in solo_ropa if not any(sum(x for h, x in pesos[i].items() if h.startswith(('hand', 'lowerarm', 'thumb', 'index', 'middle', 'ring', 'pinky'))) > .3 for i in m.data.polygons[c].vertices)]      # los brazos van tapados por la capa
malla('Cuerpo', m, sale, None, pesos, solo_ropa, [ropa], lambda c: 0)
if cara_de != cuerpo_de: [bpy.data.objects.remove(o) for o in nuevos]; a, m, juntas, ojos_, nuevos = traer(cara_de); sale, deltas, pesos, matriz = calzar(m, juntas, True)
# La cara y el pelo
ojo_de = {g.index for g in m.vertex_groups if g.name in ('Bip01 REye', 'Bip01 LEye')}; es_ojo = {v.index for v in m.data.vertices if sum(g.weight for g in v.groups if g.group in ojo_de) > .5}; caras = [c for c in todas if c < len(m.data.polygons) and 'head' in que(c)] if cara_de == cuerpo_de else [p.index for p in m.data.polygons if 'head' in que(p.index)]
cc, cn = textura(cara_de, 'head_color', 1024), textura(cara_de, 'head_normal', 1024)
cara = malla('Cara', m, sale, deltas, pesos, caras, [material('piel', cc, cn, .62), material('ojos', cc, None, .12)], lambda c: 1 if all(i in es_ojo for i in m.data.polygons[c].vertices) else 0)
mechones = [p.index for p in m.data.polygons if 'opacity' in que(p.index) and 'glasses' not in que(p.index)]; hoja = textura(cara_de, 'opacity_color', 1024)
mechas = None
if mechones and hoja: mechas = malla('Pelo', m, sale, deltas, pesos, mechones, [pelo('pelo', hoja)], lambda c: 0)
lentes, hoja = [p.index for p in m.data.polygons if 'glasses' in que(p.index)], textura(cara_de, 'glasses_opacity_color', 512)
if lentes and hoja: malla('Anteojos', m, sale, None, pesos, lentes, [pelo('anteojos', hoja)], lambda c: 0)
ojos = sum((matriz('head') @ o for o in ojos_), Vector()) / 2; print('ojos', [round(x, 3) for x in ojos], 'antes', [round(x, 3) for x in viejos_ojos], 'materiales', [x.name for x in m.data.materials])
if QUIEN == 'martin': franjas(cara); franjas(mechas); rapar(cc, f'{TEX}/martin_rapado.jpg')
for o in nuevos: bpy.data.objects.remove(o)
# El pañuelo y la gorra siguen a la cabeza nueva
for o in bpy.data.objects:
    if o.type == 'MESH' and o.name.startswith(('Panuelo', 'Gorra')):
        W = o.matrix_world; Wi = W.inverted()
        for v in o.data.vertices: p = W @ v.co - viejos_ojos; v.co = Wi @ (ojos + (Vector((p.x * 1.05, p.y * 1.06 + .004, p.z * 1.03 + .006)) if o.name.startswith('Panuelo') else Vector((p.x * 1.13, (p.y - .1) * 1.17 + .1, p.z * 1.03 - .020))))
# La capa del peluquero, más suelta: abajo ahora hay ropa de verdad
for o in bpy.data.objects:
    if o.type == 'MESH' and o.name.startswith('Capa'):
        n = [v.normal.copy() for v in o.data.vertices]; alto_ = max(v.co.z for v in o.data.vertices)
        for v, d in zip(o.data.vertices, n): v.co += d * .035 * suave((alto_ - v.co.z) / .15)
arm.data.pose_position = 'POSE'

preparar_movimientos('movimientos_civil.npz', matriz_cuerpo); G, CUAL = 'f_' if MUJER else 'm_', sum(map(ord, QUIEN)) % 3; hay = lambda n: n in bpy.data.actions
for b in arm.pose.bones: b.rotation_mode = 'QUATERNION'
CON_FOTO = any(o.name.startswith('Foto') for o in bpy.data.objects)      # Elvira sostiene el retrato contra el pecho: conserva sus posturas
def cambiar(viejo, clip, **k):
    if hay(viejo) and not CON_FOTO: actuar(viejo, clip, **k)
if not hay('Acostado') and not hay('Bandera'):
    cambiar('Quieto', G + ('idle_neutral_01', 'idle_breathe_01', 'idle_neutral_03')[CUAL])
cambiar('Hablar', G + ('gestic_talk_neutral_01', 'gestic_talk_neutral_02', 'gestic_talk_nervous_01')[CUAL]) if hay('Caminar') or hay('Mirar') else None
cambiar('Caminar', G + ('walk_neutral_01', 'walk_neutral_02', 'walk_neutral_01')[CUAL], paso=1.15)
if hay('Cantar'): cambiar('Cantar', G + ('cheer_01', 'cheer_02', 'cheer_03')[CUAL]); cambiar('Palmas', G + ('claphands_01', 'claphands_02')[CUAL % 2])
bpy.ops.export_scene.gltf(filepath=SALE, export_format='GLB', export_animation_mode='ACTIONS', export_yup=True, export_morph=True, export_morph_normal=False, export_image_format='AUTO', export_force_sampling=True)
print('hecho', QUIEN)
