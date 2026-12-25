"""Los soldados que cruzan el pueblo, capítulo siete: con la mochila muy cargada y el FAL de la manija. Ramón, Beto y cuatro más.
Uso: python generar_marcha.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [ramon_pozo|beto_pozo|ramon_marcha|beto_marcha|marcha_1|marcha_2|marcha_3|marcha_4]
fal.glb (generar_armas.py) tiene que estar en la carpeta de salida."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix
import personajes
from personajes import QUIEN, esqueleto, girar, brazo, pata, act, tela, importar
from generar_vecinos import achicar, sin_acciones
from generar_soldado import armar, llevar, movimientos, grabar, exportar, girado, limpiar
from uniforme_soldado import vestir_soldado, malla, anillo, arruga, bulto, redondeada, unir, MOCHILA, TELA

# Modelo de base, qué lleva en la cabeza, tono de piel, color del rollo, cuánto pesa en la espalda (grados) y triángulos que se guardan
CLARO, TRIGO = (.92, .94, .96), (.66, .60, .56)
GENTE = {'ramon_pozo': ('pibe', 'casco', TRIGO, (.085, .080, .062), 7, 1.), 'beto_pozo': ('lucho', 'casco', CLARO, (.050, .056, .036), 6, 1.),      # los mismos, después de semanas en el monte
         'ramon_marcha': ('pibe', 'gorro', TRIGO, (.085, .080, .062), 7, 1.), 'beto_marcha': ('lucho', 'casco', CLARO, (.050, .056, .036), 6, 1.),
         'marcha_1': ('ema', 'boina', CLARO, (.075, .066, .044), 6, .4), 'marcha_2': ('cocinero', 'boina', (.80, .80, .80), (.042, .050, .040), 7, .4),
         'marcha_3': ('pibe', 'gorro', CLARO, (.090, .084, .070), 5, .4), 'marcha_4': ('oficinista', 'boina', (.85, .85, .85), (.055, .058, .034), 6, .4)}
base, cabeza, piel, color, carga, detalle = GENTE[QUIEN]


def rollo(nombre, centro, largo, radio, mat, semilla):
    """Frazada o bolsa de dormir enrollada, a lo ancho, apretada por dos correas."""
    filas = []
    for i in range(25):
        x = -largo / 2 + largo * i / 24; borde = min(1, (1 - abs(2 * x / largo)) * 7 + .30) ** .5; f = []
        for j in range(28):
            g = 2 * math.pi * j / 28; r = radio * borde * (1 - .13 * math.exp(-((abs(x) - largo * .27) / .016) ** 2)) + .012 * arruga(Vector((x, g, semilla)), g, x, semilla, .6); f.append(centro + Vector((x, math.cos(g) * r, math.sin(g) * r * .90 - .035 * (2 * x / largo) ** 2)))
        filas.append(f)
    bm = anillo(filas); bm.verts.ensure_lookup_table(); [bm.faces.new(bm.verts[k:k + 28]) for k in (0, 24 * 28)]; malla(nombre, bm, mat, arm, hueso='spine_03', uv=TELA)
    for x in (-largo * .27, largo * .27):
        bm = anillo([[centro + Vector((x + s * .012, math.cos(g) * radio * .90, math.sin(g) * radio * .81 - .010)) for g in (2 * math.pi * k / 28 for k in range(28))] for s in (-1, 1)]); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004); malla(nombre, bm, bpy.data.materials['lona_equipo'], arm, hueso='spine_03')


arm, P, camisa = vestir_soldado(base, cabeza, piel, abrigado=QUIEN.endswith('_pozo')); armar(arm, ['fal'])
# Lo que tapa la manga se saca: al doblar el codo asomaba a través de la tela
cuerpo = P['Cuerpo']; grupos = {g.index: g.name for g in cuerpo.vertex_groups}; bm = bmesh.new(); bm.from_mesh(cuerpo.data); bm.verts.ensure_lookup_table(); fuera = []
for v in cuerpo.data.vertices:
    h = grupos[max(v.groups, key=lambda g: g.weight).group] if v.groups else ''; mano = arm.data.bones['hand_l' if v.co.x > 0 else 'hand_r'].head_local
    if h.startswith(('upperarm', 'lowerarm')) and (v.co - mano).length > .075: fuera.append(bm.verts[v.index])
bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(cuerpo.data); bm.free()
# La carga: un rollo grande arriba, otro abajo, la marmita y, en algunos, un bolso
# La mochila va más baja que la de fábrica, para que por atrás asome la cabeza
V = bpy.data.objects['Mochila'].data.vertices; abajo = min(v.co.z for v in V); atras = min(v.co.y for v in V) + .5 * (max(v.co.y for v in V) - min(v.co.y for v in V))
for v in V: t = min(1, max(0, (v.co.y - atras + .06) / .10)); v.co.z -= .26 * (v.co.z - abajo) * t * t * (3 - 2 * t)
M = [v.co for v in V if v.co.y > atras]; techo, piso, fondo = max(v.z for v in M), min(v.z for v in M), max(v.y for v in M); medio = sum(v.y for v in M) / len(M); frazada = tela('frazada_rollo', None, 'pliegues_normal', .98, color)
rollo('Carga', Vector((0, medio + .060, techo - .045)), .54, .084, frazada, 3 + len(QUIEN)); rollo('Carga', Vector((0, medio + .03, piso - .045)), .46, .072, tela('poncho', None, 'pliegues_normal', .85, MOCHILA), 8)
bm = redondeada((.115, .075, .140), 5., 7, .001); bmesh.ops.transform(bm, matrix=Matrix.Translation((-.205, fondo - .045, piso + .055)) @ Matrix.Rotation(.18, 4, 'Y'), verts=bm.verts); malla('Carga', bm, tela('marmita', None, 'camisa_normal', .45, (.060, .064, .050)), arm, hueso='spine_03')

if 'Trotar' not in bpy.data.actions:      # solo algunos modelos de base lo traen; los huesos son los mismos
    otro, Q = importar('ema'); sin_acciones(otro)
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
esqueleto(arm); sin_acciones(arm); achicar(1024); B = personajes.B; act(); m = movimientos(arm); hombro = lambda s: B[f'upperarm_{s}'].matrix.translation.copy()


def cargado(u):
    """Doblado hacia adelante por el peso, con la cabeza levantada para ver el camino."""
    for h, g in (('spine_01', carga * .5), ('spine_02', carga * .5), ('neck_01', -carga * .45), ('head', -carga * .30)): girar(h, (1, 0, 0), g)
    girar('spine_02', (0, 1, 0), 1.6 * math.sin(2 * math.pi * u)); girar('head', (0, 1, 0), -1.2 * math.sin(2 * math.pi * u))


def fusil(vaiven):
    """El FAL colgado de la mano derecha por la manija, con el caño hacia adelante y un poco abajo."""
    h = hombro('r'); p = h + Vector((-.085, -.030 + .055 * vaiven, -.520)); llevar('fal', Matrix.Translation(p + Vector((-.012, .120, -.150))) @ girado(8 + 3 * vaiven, 0, 4)); brazo('r', p, (-.5, 1, 0), (-.04, -.10, -1), (1, 0, .05), (64, 78, 50), 14)


def suelta(vaiven): h = hombro('l'); brazo('l', h + Vector((.095, -.035 + .13 * vaiven, -.480 + .03 * abs(vaiven))), (.4, 1, 0), (0, -.22 - .15 * vaiven, -1), (-1, .15, 0), (28, 36, 24), -5)


def en_la_correa(vaiven): h = hombro('l'); brazo('l', h + Vector((.015, -.215, -.175 + .006 * vaiven)), (1, .15, -.8), (-.45, -.10, .90), (-.35, 1, .1), (56, 70, 40), 8)


andar, ciclo = m.andar('Caminar')
def marcha(izquierda):
    def f(t): andar(t); u = t / ciclo; cargado(u); v = math.sin(2 * math.pi * (u + FASE)); fusil(-v); izquierda(v)
    return f


def parado(izquierda):
    def f(t):
        m.firme(t); cargado(0); girar('spine_01', (1, 0, 0), .5 * math.sin(2 * math.pi * t / 3.2)); fusil(0); izquierda(0)
    return f


def descansa(t):
    """Sentado en el suelo contra la mochila, con los brazos sobre las rodillas y la cabeza baja."""
    u = math.sin(2 * math.pi * t / 3.2); limpiar(); b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = Matrix.Translation((0, .10, .14)) @ girado(-14, 0, 0) @ q; act()
    pata('l', Vector((.15, -.44, .09)), (.12, 0, 1)); pata('r', Vector((-.19, -.40, .09)), (-.18, 0, 1)); girar('spine_02', (1, 0, 0), 16 + 1.2 * u); girar('spine_03', (1, 0, 0), 12); girar('neck_01', (1, 0, 0), 16 - u); girar('head', (1, 0, 0), 12); act()
    llevar('fal', Matrix.Translation((-.52, -.10, .04)) @ girado(4, 88, 8))
    for s, l in (('l', 1), ('r', -1)): brazo(s, B[f'calf_{s}'].matrix.translation + Vector((-.05 * l, -.10, .055)), (l, .3, -.3), (-.35 * l, -.6, -.75), (0, .5, -1), curva=(20, 28, 18))


SIN_FUSIL = Matrix.Translation((0, 0, -4))
def sin_fusil(que):
    """Los mismos movimientos después de entregar el arma: el FAL queda enterrado, donde no se ve."""
    def f(t):
        que(t); llevar('fal', SIN_FUSIL); h = hombro('r'); v = B['hand_l'].matrix.translation.y - hombro('l').y; brazo('r', h + Vector((-.095, -.07 - v, -.480)), (-.4, 1, 0), (0, -.22, -1), (1, .15, 0), (28, 36, 24), 5)
    return f


# El brazo izquierdo va adelante cuando la pierna derecha va adelante
andar(0); act(); pasos = []
for k in range(24): andar(ciclo * k / 24); act(); pasos.append(B['foot_r'].matrix.translation.y)
FASE = .25 - min(range(24), key=lambda k: pasos[k]) / 24
grabar('Marcha', ciclo, marcha(suelta)); grabar('MarchaCorrea', ciclo, marcha(en_la_correa)); grabar('Parado', 3.2, parado(suelta), 6); grabar('ParadoCorrea', 3.2, parado(en_la_correa), 6)
grabar('Sentado', 3.2, descansa, 6); grabar('ParadoSin', 3.2, sin_fusil(parado(suelta)), 6); grabar('MarchaSin', ciclo, sin_fusil(marcha(suelta)))

for o in list(bpy.data.objects):      # poco peso para dibujar: van de a muchos
    if o.type == 'MESH' and detalle < 1 and len(o.data.polygons) > 600 and not o.name.startswith(('Cuerpo', 'Ojos')):
        d = o.modifiers.new('menos', 'DECIMATE'); d.ratio = detalle * (.75 if o.name.startswith(('Mochila', 'Camisa', 'Pantalon')) else 1); bpy.context.view_layer.objects.active = o
        while o.modifiers[0] != d: bpy.ops.object.modifier_move_up(modifier='menos')
        bpy.ops.object.modifier_apply(modifier='menos')
lejos = [o for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith(('Cuerpo', 'Ojos', 'Pelo', 'Cejas', 'Pestan', 'Arma'))]; bpy.ops.object.select_all(action='DESELECT')
for o in lejos: o.select_set(True)
bpy.context.view_layer.objects.active = lejos[0]; bpy.ops.object.join(); lejos[0].name = 'Equipo'
armas = [o for o in bpy.data.objects if o.name.startswith('Arma')]; bpy.ops.object.select_all(action='DESELECT')
for o in armas: o.select_set(True)
bpy.context.view_layer.objects.active = armas[0]; bpy.ops.object.join(); armas[0].name = 'Fal'
print('triángulos', {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'}, 'materiales', [len(o.data.materials) for o in bpy.data.objects if o.type == 'MESH'])
exportar(arm)
