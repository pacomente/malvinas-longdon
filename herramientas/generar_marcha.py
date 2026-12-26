"""Los soldados que cruzan el pueblo, capítulo siete: con la mochila muy cargada y el FAL de la manija. Ramón, Beto y cuatro más.
Uso: python generar_marcha.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [ramon_pozo|beto_pozo|monte_1|monte_2|monte_3|monte_4|monte_5|teniente|sargento|ramon_marcha|beto_marcha|marcha_1|marcha_2|marcha_3|marcha_4]
fal.glb (generar_armas.py) tiene que estar en la carpeta de salida."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix
import personajes
from personajes import QUIEN, esqueleto, girar, brazo, pata, act, tela, importar
from generar_vecinos import achicar, sin_acciones
from generar_soldado import armar, llevar, movimientos, grabar, exportar, girado, limpiar, camino, mano as agarra, dedo_gatillo, DERECHA
from uniforme_soldado import vestir_soldado, malla, anillo, arruga, bulto, redondeada, unir, MOCHILA, TELA, bigote, forma_boca

# Modelo de base, qué lleva en la cabeza, tono de piel, color del rollo, cuánto pesa en la espalda (grados) y triángulos que se guardan
CLARO, TRIGO = (.92, .94, .96), (.66, .60, .56)
GENTE = {'ramon_pozo': ('pibe', 'casco', TRIGO, (.085, .080, .062), 7, 1.), 'beto_pozo': ('lucho', 'casco', CLARO, (.050, .056, .036), 6, 1.),      # los mismos, después de semanas en el monte
         # Los de la formación, abrigados y con la cara sucia, y los que mandan: gorra de visera, bigote y sin carga
         'monte_1': ('ema', 'casco', CLARO, (.075, .066, .044), 6, .4), 'monte_2': ('cocinero', 'casco_liso', (.80, .80, .80), (.042, .050, .040), 7, .4), 'monte_3': ('pibe', 'casco_liso', CLARO, (.090, .084, .070), 5, .4),
         'monte_4': ('oficinista', 'casco', (.85, .85, .85), (.055, .058, .034), 6, .4), 'monte_5': ('lucho', 'casco_liso', TRIGO, (.050, .056, .036), 6, .4),
         'teniente': ('cocinero', 'quepi', (.90, .86, .84), None, 0, .7), 'sargento': ('oficinista', 'quepi', (.74, .68, .64), None, 0, .7),
         'ramon_marcha': ('pibe', 'gorro', TRIGO, (.085, .080, .062), 7, 1.), 'beto_marcha': ('lucho', 'casco', CLARO, (.050, .056, .036), 6, 1.),
         'marcha_1': ('ema', 'boina', CLARO, (.075, .066, .044), 6, .4), 'marcha_2': ('cocinero', 'boina', (.80, .80, .80), (.042, .050, .040), 7, .4),
         'marcha_3': ('pibe', 'gorro', CLARO, (.090, .084, .070), 5, .4), 'marcha_4': ('oficinista', 'boina', (.85, .85, .85), (.055, .058, .034), 6, .4)}
base, cabeza, piel, color, carga, detalle = GENTE[QUIEN]
MONTE, MANDO = QUIEN.startswith('monte_'), QUIEN in ('teniente', 'sargento')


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


arm, P, camisa = vestir_soldado(base, cabeza, piel, pelo=(.10, .075, .06) if MANDO else (.30, .21, .16), abrigado=QUIEN.endswith('_pozo') or MONTE or MANDO); armar(arm, ['fal', 'pistola'] if MANDO else ['fal'])
# Lo que tapa la manga se saca: al doblar el codo asomaba a través de la tela
cuerpo = P['Cuerpo']; grupos = {g.index: g.name for g in cuerpo.vertex_groups}; bm = bmesh.new(); bm.from_mesh(cuerpo.data); bm.verts.ensure_lookup_table(); fuera = []
for v in cuerpo.data.vertices:
    h = grupos[max(v.groups, key=lambda g: g.weight).group] if v.groups else ''; mano = arm.data.bones['hand_l' if v.co.x > 0 else 'hand_r'].head_local
    if h.startswith(('upperarm', 'lowerarm')) and (v.co - mano).length > .075: fuera.append(bm.verts[v.index])
bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(cuerpo.data); bm.free()
if MANDO:
    bpy.data.objects.remove(bpy.data.objects['Mochila']); bigote(arm, P, (.030, .020, .014), .030 if QUIEN == 'teniente' else .026)
    for o in list(bpy.data.objects):
        if o.name.startswith('Arma_fal') or QUIEN == 'teniente' and o.name.startswith('Arma_') or o.name.startswith(('Granada', 'Pestanas')): bpy.data.objects.remove(o)
# La carga: un rollo grande arriba, otro abajo, la marmita y, en algunos, un bolso
if not MANDO:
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
    if MANDO: return
    """El FAL colgado de la mano derecha por la manija, con el caño hacia adelante y un poco abajo."""
    h = hombro('r'); p = h + Vector((-.085, -.030 + .055 * vaiven, -.520)); llevar('fal', Matrix.Translation(p + Vector((-.012, .120, -.150))) @ girado(8 + 3 * vaiven, 0, 4)); brazo('r', p, (-.5, 1, 0), (-.04, -.10, -1), (1, 0, .05), (64, 78, 50), 14)


def suelta(vaiven): h = hombro('l'); brazo('l', h + Vector((.095, -.035 + .13 * vaiven, -.480 + .03 * abs(vaiven))), (.4, 1, 0), (0, -.22 - .15 * vaiven, -1), (-1, .15, 0), (28, 36, 24), -5)


def en_la_correa(vaiven): h = hombro('l'); brazo('l', h + Vector((.015, -.215, -.175 + .006 * vaiven)), (1, .15, -.8), (-.45, -.10, .90), (-.35, 1, .1), (56, 70, 40), 8)


def al_hombro(vaiven=0.):
    """El FAL colgado del hombro derecho con el caño para arriba, y la mano agarrada de la correa."""
    h = hombro('r'); llevar('fal', Matrix.Translation(h + Vector((-.055, .150, -.215))) @ girado(-84, 0, 0) @ girado(0, 90, 0)); brazo('r', h + Vector((.005, -.185, -.150 + .004 * vaiven)), (-1, .15, -.8), (.35, -.10, .93), (.35, 1, .1), (62, 76, 46), 6)


def formado(t):
    """En la formación: derecho, tiritando, con el fusil al hombro."""
    u = math.sin(2 * math.pi * t / 3.2); f = math.sin(2 * math.pi * t / .2) * .22; m.firme(t); girar('spine_02', (1, 0, 0), 3 + .5 * u + f); girar('neck_01', (0, 0, 1), 2 * math.sin(2 * math.pi * t / 3.2 + 1)); al_hombro(u); suelta(-.15)


def viva(t):
    """El puño arriba y el grito."""
    k = camino([(0, 0.), (.28, 1.), (.75, .92), (1.30, 0.)], t); m.firme(t); girar('spine_03', (1, 0, 0), -5 * k); girar('head', (1, 0, 0), -9 * k); al_hombro(); h = hombro('l'); abajo = h + Vector((.095, -.055, -.480)); arriba = h + Vector((.06, -.10, .47))
    brazo('l', abajo.lerp(h + Vector((.22, -.34, .02)), min(1, 2 * k)).lerp(arriba, max(0, 2 * k - 1)), (1, .3, -.3), Vector((0, -.25, -1)).lerp(Vector((0, -.05, 1)), k), (-1, .15, 0), (28 + 58 * k, 36 + 58 * k, 24 + 46 * k), -5)


def cuerpo_a_tierra(t):
    """Boca abajo, con las manos sobre el casco."""
    m.tierra(t); girar('neck_01', (1, 0, 0), 22); girar('head', (1, 0, 0), 26); act(); llevar('fal', Matrix.Translation((-.46, -.20, .05)) @ girado(0, 88, 8)); c = B['head'].matrix.translation.copy()
    for s, l in (('l', 1), ('r', -1)): brazo(s, c + Vector((l * .115, .050, .100)), (l, -.2, -.35), (-l * .8, .35, .25), (0, .1, -1), curva=(24, 32, 22))


def en_cuatro_patas(t, u=None):
    """Rodillas y manos en el barro. u: por dónde va el gateo."""
    s_ = math.sin(2 * math.pi * u) if u is not None else 0.; r = math.sin(2 * math.pi * t / 3.2); limpiar(); b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = Matrix.Translation((.018 * s_, .24, .435 + .003 * r)) @ girado(74, 0, 2.5 * s_) @ q; act(); girar('spine_02', (1, 0, 0), -4 + r); girar('neck_01', (1, 0, 0), -12); girar('head', (1, 0, 0), -14); act()
    for s, l, fase in (('l', 1, 0.), ('r', -1, .5)):
        k = 0. if u is None else math.sin(2 * math.pi * (u + fase)); alto = 0. if u is None else max(0, math.cos(2 * math.pi * (u + fase))) * .06; cad = B[f'thigh_{s}'].matrix.translation; largo_ = personajes.largo(f'thigh_{s}', f'calf_{s}'); y = -.10 * k; rod = Vector((cad.x + l * .02, cad.y + y, cad.z - math.sqrt(max(.01, largo_ ** 2 - y * y)))); rod.z += alto * .5
        personajes.apuntar(f'thigh_{s}', f'calf_{s}', rod); personajes.apuntar(f'calf_{s}', f'foot_{s}', rod + Vector((l * .02, .40, .035 + alto * .4 - max(0, rod.z - .07) * .6))); girar(f'foot_{s}', (1, 0, 0), 58)
    act(); llevar('fal', Matrix.Translation(B['spine_03'].matrix.translation + Vector((-.02, .02, .22))) @ girado(0, 90, 24))
    for s, l, fase in (('l', 1, .5), ('r', -1, 0.)):
        k = 0. if u is None else math.sin(2 * math.pi * (u + fase)); alto = 0. if u is None else max(0, math.cos(2 * math.pi * (u + fase))) * .07; h = hombro(s); brazo(s, Vector((h.x + l * .035, h.y - .04 - .13 * k, .035 + alto)), (l * .5, 1, 0), (l * .15, -.95, -.30), (0, .3, -1), (6, 10, 8), 6)


def al_frente(t, k=0.):
    """El que manda, parado delante de todos, con los brazos atrás."""
    u = math.sin(2 * math.pi * t / 3.2); m.firme(t); girar('spine_02', (1, 0, 0), -3 + .5 * u); act()
    for s, l in (('l', 1), ('r', -1)): brazo(s, B['pelvis'].matrix.translation + Vector((l * .045, .185, .07 + .02 * l)), (l, .6, -.2), (-l * .8, .1, -.45), (0, -1, .1), (24, 30, 20), 0)


def arenga(t):
    """Habla para todos: inclina el cuerpo, señala, cierra el puño. Ocho segundos que se repiten."""
    P2 = 2 * math.pi / 8; m.firme(t); girar('spine_02', (0, 0, 1), 9 * math.sin(P2 * t)); girar('spine_02', (1, 0, 0), 4 + 4 * math.sin(P2 * t * 2 + 1)); girar('head', (0, 0, 1), 15 * math.sin(P2 * t + .7)); girar('head', (1, 0, 0), 4 * math.sin(P2 * t * 3)); act(); h = hombro('r'); g = hombro('l')
    def mano(s, base, claves): p, d, q, c = camino(claves, t); brazo(s, base + p, (1 if s == 'l' else -1, .5, -.8), d, q, c, 4)
    baja = lambda l: (Vector((l * .10, -.06, -.47)), Vector((0, -.25, -1)), Vector((-l, .15, 0)), (30, 38, 26)); puño = lambda l, a: (Vector((l * .05, -.34, -.16 + a)), Vector((-l * .15, -.55, .75)), Vector((-l, -.2, 0)), (74, 84, 60)); señala = lambda l: (Vector((l * .10, -.50, -.05)), Vector((l * .15, -1, .05)), Vector((-l * .2, 0, -1)), (52, 66, 44)); abierta = lambda l: (Vector((l * .22, -.34, -.20)), Vector((l * .45, -.85, .25)), Vector((-l * .3, .1, 1)), (12, 16, 10))
    mano('r', h, [(0, baja(-1)), (.6, puño(-1, 0)), (1.0, puño(-1, -.09)), (1.4, puño(-1, .02)), (1.8, puño(-1, -.09)), (2.6, abierta(-1)), (3.6, abierta(-1)), (4.4, señala(-1)), (5.2, señala(-1)), (5.6, puño(-1, .04)), (6.0, puño(-1, -.10)), (7.0, baja(-1)), (8, baja(-1))])
    mano('l', g, [(0, baja(1)), (2.2, baja(1)), (2.8, abierta(1)), (3.6, abierta(1)), (4.6, baja(1)), (8, baja(1))])


def grita(t):
    """Encima de la cara del otro: doblado hacia adelante, con el dedo que no para."""
    P2 = 2 * math.pi / 4; m.firme(t); girar('spine_01', (1, 0, 0), 9); girar('spine_02', (1, 0, 0), 9 + 3 * math.sin(P2 * t * 2)); girar('neck_01', (1, 0, 0), -7); girar('head', (1, 0, 0), 5 * math.sin(P2 * t * 3)); girar('head', (0, 0, 1), 6 * math.sin(P2 * t)); act(); h = hombro('r'); k = .5 + .5 * math.sin(P2 * t * 3)
    brazo('r', h + Vector((.02, -.38 - .07 * k, -.12 - .07 * (1 - k))), (-1, .4, -.8), (.10, -1, -.10), (.3, 0, -1), (54, 70, 46), 4); brazo('l', hombro('l') + Vector((.10, -.05, -.47)), (.6, 1, 0), (0, -.25, -1), (-1, .15, 0), (70, 80, 56), 0)
    girar('index_01_r', (0, 0, 1), 0)


def con_la_pistola(t):
    """De parado, le apunta al que está en el suelo."""
    u = math.sin(2 * math.pi * t / 3.2); m.firme(t); girar('spine_01', (1, 0, 0), 10); girar('spine_02', (1, 0, 0), 10 + u); girar('head', (1, 0, 0), 6); act(); h = hombro('r')
    M = Matrix.Translation(h + Vector((.05, -.47, -.17 + .004 * u))) @ girado(34, 0, 2); llevar('pistola', M); agarra('r', M, DERECHA['pistola'], Vector((-.75, .25, -1))); dedo_gatillo(); brazo('l', hombro('l') + Vector((.10, -.05, -.47)), (.6, 1, 0), (0, -.25, -1), (-1, .15, 0), (40, 50, 36), 0)


def saludo(t):
    k = camino([(0, 0.), (.45, 1.), (1.9, 1.), (2.5, 0.)], t); m.firme(t); c = B['head'].matrix.translation; h = hombro('r'); brazo('r', (h + Vector((-.10, -.06, -.47))).lerp(c + Vector((-.150, -.075, .070)), k), (-1, .1, -.5), Vector((0, -.25, -1)).lerp(Vector((.62, -.30, .62)), k), Vector((1, .15, 0)).lerp(Vector((.45, -.10, -.9)), k), (28 - 20 * k, 36 - 28 * k, 24 - 18 * k), 0); brazo('l', hombro('l') + Vector((.09, -.02, -.48)), (.4, 1, 0), (0, -.12, -1), (-1, .15, 0), (22, 30, 20), 0)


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
if MANDO:
    def camina(t): andar(t); v = math.sin(2 * math.pi * (t / ciclo + FASE)); suelta(v); h = hombro('r'); brazo('r', h + Vector((-.095, -.035 - .13 * v, -.480 + .03 * abs(v))), (-.4, 1, 0), (0, -.22 + .15 * v, -1), (1, .15, 0), (28, 36, 24), 5)
    for n in ('Marcha', 'MarchaCorrea', 'Parado', 'ParadoCorrea'): grabar(n, ciclo if 'Marcha' in n else 3.2, camina if 'Marcha' in n else al_frente, 2 if 'Marcha' in n else 6)
    grabar('Arenga', 8, arenga, 3); grabar('Grita', 4, grita, 3); grabar('Saludo', 2.5, saludo, 3)
    if QUIEN == 'sargento': grabar('Pistola', 3.2, con_la_pistola, 6)
if MONTE: grabar('Formado', 3.2, formado, 3); grabar('Viva', 1.3, viva, 3); grabar('CuerpoATierra', 3.2, cuerpo_a_tierra, 6)
if QUIEN.endswith('_pozo'): grabar('Formado', 3.2, formado, 3); grabar('Viva', 1.3, viva, 3); grabar('CuerpoATierra', 3.2, cuerpo_a_tierra, 6); grabar('CuatroPatas', 3.2, en_cuatro_patas, 6); grabar('Gatear', 1.3, lambda t: en_cuatro_patas(0, t / 1.3), 3)
grabar('Sentado', 3.2, descansa, 6); grabar('ParadoSin', 3.2, sin_fusil(parado(suelta)), 6); grabar('MarchaSin', ciclo, sin_fusil(marcha(suelta)))

for o in list(bpy.data.objects):      # poco peso para dibujar: van de a muchos
    if o.type == 'MESH' and detalle < 1 and len(o.data.polygons) > 600 and not o.name.startswith(('Cuerpo', 'Ojos') + (('Casco', 'Bigote') if MANDO else ())):
        d = o.modifiers.new('menos', 'DECIMATE'); d.ratio = detalle * (.75 if o.name.startswith(('Mochila', 'Camisa', 'Pantalon')) else 1); bpy.context.view_layer.objects.active = o
        while o.modifiers[0] != d: bpy.ops.object.modifier_move_up(modifier='menos')
        bpy.ops.object.modifier_apply(modifier='menos')
if MONTE or QUIEN.endswith('_pozo'):      # la mochila queda aparte, para poder sacársela
    carga_ = [o for o in bpy.data.objects if o.name.startswith(('Mochila', 'Carga'))]; bpy.ops.object.select_all(action='DESELECT')
    for o in carga_: o.select_set(True)
    bpy.context.view_layer.objects.active = carga_[0]; bpy.ops.object.join(); carga_[0].name = 'Mochila'
lejos = [o for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith(('Cuerpo', 'Ojos', 'Pelo', 'Cejas', 'Pestan', 'Arma', *(('Mochila',) if MONTE or QUIEN.endswith('_pozo') else ())))]; bpy.ops.object.select_all(action='DESELECT')
for o in lejos: o.select_set(True)
bpy.context.view_layer.objects.active = lejos[0]; bpy.ops.object.join(); lejos[0].name = 'Equipo'
armas = [o for o in bpy.data.objects if o.name.startswith('Arma')]
if armas:
    bpy.ops.object.select_all(action='DESELECT')
    for o in armas: o.select_set(True)
    bpy.context.view_layer.objects.active = armas[0]; bpy.ops.object.join(); armas[0].name = 'Pistola' if MANDO else 'Fal'
if MONTE or MANDO or QUIEN.endswith('_pozo'): forma_boca(P)
print('triángulos', {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'}, 'materiales', [len(o.data.materials) for o in bpy.data.objects if o.type == 'MESH'])
exportar(arm)
