"""Modela las cosas del puesto de radio de "La radio" (escena 5 del capítulo IV): el receptor con su dial, la antena de tramos, el farol, el catre, la mesa, la pava, el jarro y una bolsa de arena.
Son modelos propios, sin marcas ni insignias. Los materiales van solo por nombre: las telas y maderas se las pone el juego, con las texturas que ya tiene.
Uso: python3 herramientas/generar_puesto.py . assets/modelos/puesto.glb"""
import math, random, sys
import bpy, bmesh
from mathutils import Matrix, Vector, noise
import modelado
from modelado import material, objeto, caja, torno, tubo, tela, pano

random.seed(1982)
for n, c, r, m in (('chapa_verde', (.085, .10, .055), .55, .3), ('negro', (.014, .014, .014), .55, 0), ('acero', (.30, .29, .27), .38, .9), ('marfil', (.62, .58, .44), .6, 0), ('dial', (.9, .8, .5), .35, 0), ('aguja', (.75, .10, .05), .4, 0),
                   ('vidrio', (.9, .9, .85), .05, 0), ('mecha', (1, .7, .35), .5, 0), ('rojo_gastado', (.34, .055, .035), .45, .4), ('tabla', (.3, .22, .14), .9, 0), ('lona', (.2, .2, .12), .95, 0), ('frazada', (.3, .28, .2), .95, 0), ('arpillera', (.35, .30, .2), .95, 0),
                   ('mapa', (.8, .78, .65), .8, 0), ('esmalte', (.72, .74, .72), .3, .1), ('tizne', (.03, .028, .026), .8, .2), ('soga', (.16, .14, .09), .9, 0)): material(n, c, r, m)


def unir(nombre, objetos, lugar=(0, 0, 0)):
    bpy.context.view_layer.update(); bpy.ops.object.select_all(action='DESELECT')
    for o in objetos:
        o.select_set(True); bpy.context.view_layer.objects.active = o
        for mo in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=mo.name)
    bpy.context.view_layer.objects.active = objetos[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = nombre; o.data.name = nombre; o.location = lugar; return o


def rueda(centro, r, h, mat, lados=40, estrias=0):
    """Perilla que mira a -Y."""
    o = torno('Perilla', [(0, 0), (r, 0), (r, h * .75), (r * .90, h), (0, h)], (0, 0, 0), mat, lados); o.rotation_euler.x = math.pi / 2; o.location = centro; L = [o]
    for k in range(estrias):
        a = 2 * math.pi * k / estrias; L.append(caja('Estria', (centro[0] + math.cos(a) * r, centro[1] - h * .40, centro[2] + math.sin(a) * r), (.0035, h * .72, .0035), mat, .001, rot=Matrix.Rotation(-a, 3, 'Y')))
    return L


# --- El receptor: 46 cm de ancho, apoyado en z = 0, con el frente a -Y. El dial es una ventana con la escala atrás y la aguja que corre
W, D, H = .46, .27, .30; F = -D / 2
P = [caja('Cuerpo', (0, 0, H / 2 + .015), (W, D, H), 'chapa_verde', .012, seg=3), caja('Frente', (0, F - .004, H / 2 + .015), (W - .03, .012, H - .03), 'chapa_verde', .004)]
P += [caja('Pata', (x, y, .008), (.05, .05, .016), 'negro', .004) for x in (-.18, .18) for y in (-.09, .09)]
for z in (.085, .245):      # las cantoneras de chapa del cajón
    for x in (-W / 2, W / 2): P.append(caja('Cantonera', (x, 0, z), (.006, D + .004, .020), 'acero', .002))
marco = lambda x, z, l, a, g=.010, m='negro': [caja('Marco', (x, F - .014, z + s * a / 2), (l + g * 2, .014, g), m, .003) for s in (-1, 1)] + [caja('Marco', (x + s * l / 2, F - .014, z), (g, .014, a), m, .003) for s in (-1, 1)]
P += marco(.055, .222, .270, .085) + [caja('Parlante', (-.155, F - .010, .222), (.100, .006, .096), 'negro', .004)] + [caja('Rejilla', (-.155, F - .016, .182 + .0115 * k), (.094, .006, .004), 'acero', .001) for k in range(8)]
for x, z, r, e in ((-.165, .100, .020, 14), (-.100, .100, .020, 14), (.175, .135, .013, 0), (.175, .085, .013, 0), (.175, .050, .013, 0)): P += rueda((x, F - .010, z), r, .022, 'negro', 28, e); P.append(caja('Marca', (x, F - .0335, z + r * .55), (.002, .002, r * .7), 'marfil', 0))
for x, z in ((-.165, .060), (-.100, .060)): P.append(caja('Cartelito', (x, F - .0105, z), (.046, .002, .012), 'marfil', .0005))
for x in (-.045, -.045): P.append(torno('Ficha', [(0, 0), (.011, 0), (.011, .016), (.006, .018), (.006, .004), (0, .004)], (x, F - .010, .060), 'acero', 20)); P[-1].rotation_euler.x = math.pi / 2
P += [caja('Tornillo', (sx * (W / 2 - .025), F - .011, .015 + H / 2 + sz * (H / 2 - .025)), (.009, .004, .009), 'acero', .003) for sx in (-1, 1) for sz in (-1, 1)]
P.append(tubo('Manija', [(-.09, 0, H + .012), (-.085, 0, H + .045), (0, 0, H + .052), (.085, 0, H + .045), (.09, 0, H + .012)], .008, 'negro', 10))
P.append(torno('Borne', [(0, 0), (.012, 0), (.012, .020), (.006, .024), (.006, .036), (0, .037)], (.18, .08, H + .014), 'acero', 16))
unir('Receptor', P)
unir('Dial', [pano('Dial', ((-.080, F - .0112, .1795), (.190, F - .0112, .1795), (.190, F - .0112, .2645), (-.080, F - .0112, .2645)), 'dial')])
unir('Aguja', [caja('Aguja', (0, 0, 0), (.0022, .002, .074), 'aguja', 0)], (.055, F - .014, .222))
unir('VidrioDial', [pano('Vidrio', ((-.080, F - .019, .1795), (.190, F - .019, .1795), (.190, F - .019, .2645), (-.080, F - .019, .2645)), 'vidrio')])
unir('Sintonia', rueda((0, 0, 0), .036, .030, 'negro', 48, 30) + rueda((.018, -.030, .010), .008, .020, 'acero', 16), (.060, F - .010, .100))

# --- La antena: cinco tramos que se enchufan, con la base y la punta en cruz. El origen es el pie
P = [torno('Pie', [(0, 0), (.11, 0), (.11, .012), (.045, .03), (.030, .12), (0, .12)], (0, 0, 0), 'chapa_verde', 24)]
for k in range(5): z = .05 + k * 1.10; r = .024 - .003 * k; P += [torno('Tramo', [(0, 0), (r, 0), (r, 1.10), (0, 1.10)], (0, 0, z), 'chapa_verde', 14), torno('Union', [(r, 0), (r + .006, .004), (r + .006, .07), (r, .075)], (0, 0, z + 1.05), 'acero', 14)]
P += [torno('Anillo', [(.02, 0), (.045, 0), (.045, .012), (.02, .012)], (0, 0, 3.32), 'acero', 18)]
for g in range(3): a = 2 * math.pi * g / 3; P.append(tubo('Brazo', [(0, 0, 5.5), (math.cos(a) * .30, math.sin(a) * .30, 5.42), (math.cos(a) * .72, math.sin(a) * .72, 5.18)], [.007, .006, .004], 'acero', 8))
P.append(tubo('Punta', [(0, 0, 5.5), (0, 0, 6.5)], [.006, .003], 'acero', 8, suavizar=0)); unir('Antena', P)

# --- El farol a querosén: 32 cm
P = [torno('Tanque', [(0, 0), (.072, 0), (.078, .008), (.078, .045), (.066, .060), (.030, .066), (.030, .078), (0, .078)], (0, 0, 0), 'rojo_gastado', 36), torno('Corona', [(.040, 0), (.046, .004), (.046, .014), (.036, .018)], (0, 0, .078), 'acero', 30),
     torno('Chimenea', [(.040, 0), (.052, .006), (.052, .020), (.034, .034), (.034, .060), (.048, .066), (.040, .080), (0, .086)], (0, 0, .214), 'rojo_gastado', 36)]
for s in (-1, 1): P.append(tubo('Costado', [(s * .070, 0, .03), (s * .098, 0, .07), (s * .098, 0, .20), (s * .060, 0, .262), (s * .036, 0, .262)], .0075, 'rojo_gastado', 10))
for z in (.125, .165): P.append(tubo('Guarda', [(math.cos(a) * .056, math.sin(a) * .056, z) for a in (2 * math.pi * k / 24 for k in range(25))], .0016, 'acero', 6, suavizar=0))
P.append(tubo('Manija', [(-.098, 0, .19), (-.088, 0, .30), (0, 0, .352), (.088, 0, .30), (.098, 0, .19)], .0025, 'acero', 6)); unir('Farol', P)
unir('FarolVidrio', [torno('Vidrio', [(.036, 0), (.050, .030), (.053, .055), (.046, .085), (.034, .122)], (0, 0, .094), 'vidrio', 36)])
unir('FarolLlama', [torno('Llama', [(0, 0), (.011, .006), (.013, .016), (.008, .034), (.002, .050), (0, .052)], (0, 0, .100), 'mecha', 16)])

# --- El catre de campaña: 1,90 por 0,70, con las patas en cruz, la lona vencida, la frazada tirada y una almohada hecha con la campera
def catre(nombre, semilla, frazada):
    P = [caja('Larguero', (x, 0, .42), (.040, 1.92, .035), 'tabla', .006) for x in (-.34, .34)]
    for y in (-.84, 0, .84):
        for s in (-1, 1): P.append(tubo('Pata', [(s * .33, y + s * .018, .41), (-s * .30, y + s * .018, 0)], .016, 'tabla', 8, suavizar=0))
        P.append(caja('Travesaño', (0, y, .415), (.66, .030, .022), 'tabla', .004)) if y else None
    hunde = lambda u, v: -.055 * math.sin(math.pi * u) ** .7 * (1 - .25 * math.cos(2 * math.pi * v)) + .006 * noise.noise(Vector((u * 5, v * 9, semilla)))
    P.append(tela('Lona', 18, 40, lambda u, v: (Vector(((u - .5) * .72, (v - .5) * 1.88, .445 + hunde(u, v))), (u * .72, v * 1.88)), 'lona', 1.0, .004))
    if frazada:
        def manta(u, v):
            x, y = (u - .44) * .98, -.86 + v * 1.28; cae = max(0, abs(x) - .36); z = .47 + hunde(min(max(x / .72 + .5, 0), 1), (y + .94) / 1.88) * .7 + .022 * noise.noise(Vector((x * 5, y * 4, semilla + 3))) + .03 * noise.noise(Vector((x * 2, y * 9, semilla))) * (v > .1) - cae * 1.5 + .05 * math.exp(-((v - 1) / .06) ** 2)
            return Vector((x * (1 if cae == 0 else 1) - math.copysign(cae * .75, x), y + .03 * math.sin(x * 9 + semilla), z)), (x, y)
        P.append(tela('Frazada', 34, 46, manta, 'frazada', .9, .012))
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=7, use_grid_fill=True)
    for v in bm.verts:
        p = v.co * 2; q = Vector((p.x * math.sqrt(1 - p.y ** 2 * .2 - p.z ** 2 * .2), p.y * math.sqrt(1 - p.x ** 2 * .2 - p.z ** 2 * .3), p.z * math.sqrt(max(0, 1 - p.x ** 2 * .4 - p.y ** 2 * .4)))); q = Vector((q.x * .25, q.y * .15, q.z * .07)); v.co = q + v.co.normalized() * .018 * noise.noise(q * 14 + Vector((semilla, 0, 0)))
    o = objeto('Almohada', bm, 'lona', True, .5, None, 80); o.location = (.02, .74, .475); o.rotation_euler.z = .12; P.append(o); return unir(nombre, P)


catre('Catre', 2.0, True); catre('CatreVacio', 7.0, False)

# --- La mesa de campaña: dos tablas sobre caballetes, y el mapa encima, apenas levantado en las puntas
P = [caja('Tabla', (0, y, .735), (1.30, .232, .026), 'tabla', .004, .7) for y in (-.24, 0, .24)]
for x in (-.50, .50):
    P.append(caja('Cabezal', (x, 0, .700), (.06, .70, .045), 'tabla', .004, .7))
    for s in (-1, 1):
        for t in (-1, 1): P.append(tubo('Pata', [(x + t * .01, s * .27, .70), (x + t * .15, s * .33, 0)], .019, 'tabla', 8, suavizar=0))
    P.append(caja('Liston', (x, 0, .30), (.03, .62, .04), 'tabla', .004, .7))
unir('Mesa', P)
punta = lambda u, v: .030 * max(0, abs(u - .5) * 2 - .72) ** 1.5 * 6 * max(0, abs(v - .5) * 2 - .6) + .002 * noise.noise(Vector((u * 4, v * 4, 1)))
bm_mapa = tela('Mapa', 30, 22, lambda u, v: (Vector(((u - .5) * .92, (v - .5) * .64, .752 + punta(u, v))), (u, v)), 'mapa', 1, .0008); unir('Mapa', [bm_mapa])

# --- La pava, el jarro, el plato y una lata abierta
P = [torno('Pava', [(0, 0), (.085, 0), (.098, .012), (.100, .060), (.082, .100), (.050, .118), (.046, .124), (.020, .132), (.008, .136), (.012, .148), (0, .152)], (0, 0, 0), 'tizne', 36), tubo('Pico', [(.088, 0, .040), (.125, 0, .070), (.140, 0, .108), (.158, 0, .118)], [.017, .012, .009, .008], 'tizne', 12), tubo('Asa', [(-.066, 0, .110), (-.060, 0, .175), (0, 0, .205), (.060, 0, .175), (.066, 0, .110)], .005, 'acero', 8)]; unir('Pava', P)
P = [torno('Jarro', [(0, .004), (.038, .004), (.038, 0), (.041, 0), (.041, .080), (.043, .083), (.039, .083), (.0385, .008), (0, .008)], (0, 0, 0), 'esmalte', 32), tubo('Asa', [(.040, 0, .068), (.066, 0, .066), (.068, 0, .030), (.040, 0, .018)], .0036, 'esmalte', 8), torno('Borde', [(.0385, 0), (.0435, .001), (.0435, .004), (.0385, .005)], (0, 0, .081), 'negro', 32)]; unir('Jarro', P)
unir('Plato', [torno('Plato', [(0, .003), (.070, .003), (.088, .026), (.098, .028), (.098, .031), (.086, .030), (.068, .007), (0, .007)], (0, 0, 0), 'acero', 36)])
unir('Lata', [torno('Lata', [(0, 0), (.037, 0), (.037, .100), (.035, .101), (.035, .012), (0, .012)], (0, 0, 0), 'acero', 28)])

# --- Una bolsa de arena, para apilar
bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
for v in bm.verts:
    p = v.co * 2; q = Vector((p.x * math.sqrt(max(0, 1 - p.y ** 2 * .14 - p.z ** 2 * .22)), p.y * math.sqrt(max(0, 1 - p.x ** 2 * .16 - p.z ** 2 * .30)), p.z * math.sqrt(max(0, 1 - p.x ** 2 * .34 - p.y ** 2 * .34)))); q = Vector((q.x * .25, q.y * .15, q.z * .095)); q += v.co.normalized() * .016 * noise.noise(q * 11); q.z -= .02 * (1 - (2 * abs(v.co.x)) ** 2); v.co = q
unir('Bolsa', [objeto('Bolsa', bm, 'arpillera', True, .45, None, 80)])
for o in bpy.data.objects: print(o.name, len(o.data.polygons) if o.type == 'MESH' else '')
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format='GLB', export_yup=True, export_animations=False)
