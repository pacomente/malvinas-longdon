"""Modela la radio de campaña de "Los que quedan": la caja con sus perillas y la antena, y el tubo aparte, para que Sosa lo lleve a la oreja. Sin marcas.
Uso: python3 herramientas/generar_radio_campana.py assets/modelos/radio_campana.glb"""
import math, sys
import bpy, bmesh
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)


def material(nombre, color, metal, rugoso):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*color, 1); b.inputs['Metallic'].default_value = metal; b.inputs['Roughness'].default_value = rugoso; return m


VERDE = material('pintura_verde', (.060, .068, .036), .25, .58); NEGRO = material('goma_negra', (.012, .012, .012), 0, .62); GASTADO = material('acero', (.22, .21, .19), .9, .42); MARFIL = material('marcas', (.50, .47, .36), 0, .7)


def pieza(crear, lugar, giro=(0, 0, 0), mat=VERDE, bisel=0., partes=2):
    crear(); o = bpy.context.object if bpy.context.object in bpy.context.selected_objects else bpy.context.view_layer.objects.active
    o.location = lugar; o.rotation_euler = giro; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.data.materials.append(mat)
    if bisel:
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .6], offset=bisel, segments=partes, profile=.6, affect='EDGES'); bm.to_mesh(o.data); bm.free()
    for p in o.data.polygons: p.use_smooth = True
    return o


def caja(x, y, z):
    def f(): bpy.ops.mesh.primitive_cube_add(size=1); bpy.context.object.scale = (x, y, z)
    return f
def tubo(r, h, lados=24): return lambda: bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=lados)


def unir(nombre, piezas):
    bpy.ops.object.select_all(action='DESELECT')
    for o in piezas: o.select_set(True)
    bpy.context.view_layer.objects.active = piezas[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = nombre
    m = o.modifiers.new('Normales', 'WEIGHTED_NORMAL'); m.keep_sharp = True; return o


# --- La caja: apoyada en el suelo, con el tablero arriba (z) y mirando a -y
P = [pieza(caja(.27, .10, .24), (0, 0, .12), bisel=.008, partes=3), pieza(caja(.278, .108, .018), (0, 0, .158), bisel=.004), pieza(caja(.262, .092, .012), (0, 0, .246), mat=GASTADO, bisel=.003)]
for x in (-.115, .115): P.append(pieza(caja(.016, .014, .05), (x, -.057, .160), mat=GASTADO, bisel=.003))      # las trabas de la batería
for x in (-.105, .105): P.append(pieza(tubo(.007, .07, 10), (x, -.034, .262), (0, math.pi / 2, 0), GASTADO, .001))
for x, r, h in ((-.055, .022, .028), (.030, .022, .028), (.085, .013, .022), (-.103, .013, .020)):
    P.append(pieza(tubo(r, h, 14), (x, -.004, .252 + h / 2), mat=NEGRO, bisel=.003)); P.append(pieza(caja(.003, r * .8, .0015), (x, -.004 - r * .45, .2525 + h), mat=MARFIL))
P.append(pieza(caja(.052, .020, .004), (-.012, -.032, .2535), mat=MARFIL, bisel=.001)); P.append(pieza(caja(.056, .024, .003), (-.012, -.032, .2525), mat=NEGRO, bisel=.001))
P.append(pieza(tubo(.011, .024, 16), (.112, .022, .262), mat=GASTADO, bisel=.002))      # donde enchufa el tubo
P.append(pieza(tubo(.012, .05, 16), (-.112, .024, .272), mat=NEGRO, bisel=.003))
for i in range(6):      # la antena de cinta, en tramos cada vez más finos y apenas torcida
    P.append(pieza(tubo(.0042 - i * .0005, .175, 8), (-.112 + .0022 * i * i, .024, .375 + i * .172), (0, .024 * i, 0), GASTADO))
# La lona que la cubre por abajo, con sus correas
P.append(pieza(caja(.283, .112, .128), (0, 0, .066), mat=(LONA := material('lona', (.085, .085, .048), 0, .95)), bisel=.012, partes=3))
for x in (-.08, .08): P.append(pieza(caja(.024, .117, .150), (x, 0, .078), mat=LONA, bisel=.003))
unir('Caja', P)

# --- El tubo: el auricular en el origen, mirando a -y, y el micrófono 19 cm más abajo
T = [pieza(tubo(.027, .020, 24), (0, 0, 0), (math.pi / 2, 0, 0), NEGRO, .005, 3), pieza(tubo(.022, .012, 24), (0, -.014, 0), (math.pi / 2, 0, 0), NEGRO, .003), pieza(caja(.028, .020, .150), (0, .012, -.092), mat=NEGRO, bisel=.008, partes=3), pieza(tubo(.024, .024, 24), (0, -.006, -.182), (math.pi / 2 + .35, 0, 0), NEGRO, .005, 3), pieza(caja(.012, .010, .040), (0, .025, -.085), mat=GASTADO, bisel=.003), pieza(tubo(.007, .03, 10), (0, .008, -.215), mat=NEGRO, bisel=.002)]
unir('Tubo', T)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format='GLB', export_yup=True, export_apply=True)
