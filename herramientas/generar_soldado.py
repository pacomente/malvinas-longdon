"""El soldado argentino armado, con el uniforme y el equipo de uniforme_soldado.py: entero para verlo de afuera, y solo los brazos para la primera persona.
Uso: python generar_soldado.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [soldado|brazos_fal|brazos_pistola]
fal.glb y pistola.glb (generar_armas.py) y l1a1.glb (preparar_l1a1.py) tienen que estar en la carpeta de salida. Las armas van en huesos propios (fal, pistola y sus piezas), así los movimientos las llevan."""
import math
from types import SimpleNamespace
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
import personajes
from personajes import BASE, SALIDA, QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, apuntar, brazo, pierna, act, largo
from generar_vecinos import tenir, sin_acciones, achicar
from generar_conscriptos import centro_ojos
from uniforme_soldado import vestir_soldado, malla, anillo, radio, suave

CUADROS = 30
MOVILES = {'fal': ('Cargador', 'Cerrojo', 'Palanca', 'Gatillo'), 'pistola': ('Cargador', 'Corredera', 'Martillo', 'Gatillo'), 'l1a1': ('Cargador', 'Cerrojo', 'Manija', 'Traba', 'Gatillo')}
LARGAS = ('fal', 'l1a1')


# --- Armas

def armar(arm, cuales):
    """Un hueso por arma, colgado del pecho, y uno por pieza que se mueve."""
    bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for w in cuales:
        for n, p in [(w, 'spine_03')] + [(f'{w}_{m.lower()}', w) for m in MOVILES[w]]:
            b = arm.data.edit_bones.new(n); b.head = (0, 0, 0); b.tail = (0, .1, 0); b.roll = 0; b.parent = arm.data.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    for w in cuales:
        antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SALIDA}/{w}.glb'); act()
        for o in [o for o in bpy.data.objects if o not in antes]:
            if o.type != 'MESH': bpy.data.objects.remove(o); continue
            g = next((m for m in MOVILES[w] if DE_LA_PIEZA(o, m)), None); o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = arm
            o.vertex_groups.new(name=f'{w}_{g.lower()}' if g else w).add(range(len(o.data.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm; o.name = f'Arma_{w}_{g or "Fija"}'


DE_LA_PIEZA = lambda o, m: o.name.split('.')[0] == 'Malla' + m


def llevar(w, M, **piezas):
    """Pone el arma w en M y sus piezas, cada una con su corrimiento respecto del arma."""
    B = personajes.B; B[w].matrix = M; act()
    for m in MOVILES[w]: B[f'{w}_{m.lower()}'].matrix = M @ piezas.get(m.lower(), Matrix())
    act()


# Dónde va cada mano, en el sistema del arma: muñeca, dedos, palma y curva de los dedos
DERECHA = {'fal': (Vector((-.031, .068, .002)), Vector((.16, -.93, -.30)), Vector((1, .20, .02)), (52, 74, 48)), 'pistola': (Vector((-.028, .066, .012)), Vector((.15, -.95, -.22)), Vector((1, .18, .02)), (52, 78, 50))}
IZQUIERDA = {'fal': (Vector((.050, -.262, .030)), Vector((-.40, -.88, .16)), Vector((-.42, .10, 1)), (34, 58, 40)), 'pistola': (Vector((.052, .040, -.030)), Vector((-.52, -.82, .05)), Vector((-1, .45, .10)), (44, 62, 40))}

DERECHA['l1a1'], IZQUIERDA['l1a1'] = DERECHA['fal'], IZQUIERDA['fal']


def mano(s, M, donde, polo):
    p, d, q, c = donde; R = M.to_3x3(); brazo(s, M @ p, polo, R @ d, R @ q, c, 2)


def dedo_gatillo(aprieta=0.):
    """El índice sale del puño y se apoya en el gatillo."""
    B = personajes.B
    for k, g in ((1, -34 + 4 * aprieta), (2, -34 + 12 * aprieta), (3, -22 + 6 * aprieta)):
        n = f'index_0{k}_r'; eje = (B['index_01_r'].matrix.to_3x3() @ Vector((1, 0, 0))).normalized(); m = B['pinky_01_r'].matrix.translation - B['index_01_r'].matrix.translation; girar(n, m.normalized(), g)


def mezclar(a, b, t):
    return tuple(x.lerp(y, t) if isinstance(x, Vector) else tuple(i + (j - i) * t for i, j in zip(x, y)) for x, y in zip(a, b))


def camino(claves, t):
    """Valor suavizado entre claves (segundo, valor)."""
    for (t0, a), (t1, b) in zip(claves, claves[1:]):
        if t <= t1:
            k = suave((t - t0) / (t1 - t0)); return mezclar(a, b, k) if isinstance(a, tuple) else a.lerp(b, k) if isinstance(a, Vector) else a + (b - a) * k
    return claves[-1][1]


RECARGA = {'fal': 3.0, 'pistola': 2.2, 'l1a1': 2.7}


def recargar(w, M, t, polo_l, bolsillo, vuelco=16, sube=0.):
    """Suelta el cargador, busca otro en el cinturón, lo pone y carga. bolsillo: dónde está el cargador nuevo, en el sistema del arma."""
    apoyo = IZQUIERDA[w]; t *= {'l1a1': 3.0 / 2.7}.get(w, 1)      # el L1A1 hace lo mismo que el FAL, al ritmo de su animación en primera persona
    if w in LARGAS:
        toma = (Vector((.040, -.110, -.075)), Vector((-.45, -.55, .35)), Vector((-1, .1, .1)), (48, 60, 40)); carga = (Vector((.075, -.165, .085)), Vector((-.55, -.75, .05)), Vector((-.2, .75, -.5)), (55, 60, 30)); sale = Matrix.Rotation(math.radians(-22), 4, 'X')
        abajo = Vector((0, -.030, -.075)); atras = Vector((0, .085, 0)); T = (.0, .30, .42, .62, 1.00, 1.18, 1.62, 1.84, 2.0, 2.26, 2.40, 2.52, 3.0)
    else:
        toma = (Vector((.030, .060, -.105)), Vector((-.35, -.35, .80)), Vector((-1, .1, .1)), (44, 60, 40)); carga = (Vector((.040, .110, .072)), Vector((-.45, -.85, .1)), Vector((-.35, .05, -1)), (40, 40, 20)); sale = Matrix()
        abajo = Vector((0, .030, -.100)); atras = Vector((0, .030, 0)); T = (.0, .10, .20, .30, .62, .78, 1.10, 1.30, 1.44, 1.66, 1.74, 1.84, 2.2)
    mover = lambda h, v: (h[0] + v,) + h[1:]; lejos = bolsillo - toma[0]
    izq = camino([(T[0], apoyo), (T[1], toma), (T[2], toma), (T[3], mover(toma, abajo)), (T[4], mover(toma, lejos)), (T[5], mover(toma, lejos)), (T[6], mover(toma, abajo)), (T[7], toma), (T[8], carga), (T[9] - .12, carga), (T[9], mover(carga, atras)), (T[10], mover(carga, atras * .9)), (T[11], mover(carga, atras * .5 + Vector((.03, 0, 0)))), (T[12], apoyo)], t)
    c = camino([(0, Vector()), (T[2], Vector()), (T[3], abajo), (T[4], lejos), (T[5], lejos), (T[6], abajo), (T[7], Vector()), (T[12], Vector())], t); g = camino([(0, 0.), (T[2], 0.), (T[3], 1.), (T[6], 1.), (T[7], 0.), (T[12], 0.)], t)
    pivote = Vector((0, -.170, .015)); G = Matrix.Translation(pivote) @ Matrix.Rotation(math.radians(-24 * g if w in LARGAS else 0), 4, 'X') @ Matrix.Translation(-pivote)
    p = camino([(0, 0.), (T[8] + .10, 0.), (T[9], 1.), (T[10], 1.), (T[10] + .06, 0.), (T[12], 0.)], t) if w in LARGAS else 1. if t < T[10] else max(0., 1 - (t - T[10]) / .05)
    inclina = camino([(0, 0.), (T[2], 1.), (T[7], 1.), (T[8], .5), (T[10], .5), (T[12], 0.)], t)
    M = Matrix.Translation((0, 0, sube * inclina)) @ M @ Matrix.Rotation(math.radians(-vuelco * inclina), 4, 'Y') @ Matrix.Rotation(math.radians(-9 * inclina), 4, 'X')
    corre = Matrix.Translation(Vector((0, (.078 if w in LARGAS else .032) * p, 0))); llevar(w, M, cargador=Matrix.Translation(c) @ G, palanca=corre, cerrojo=corre, corredera=corre, martillo=Matrix())
    mano('r', M, DERECHA[w], POLO_R); dedo_gatillo(); mano('l', M, izq, polo_l)


POLO_R, POLO_L = Vector((-.75, .25, -1)), Vector((.45, .1, -1))
girado = lambda x=0., y=0., z=0.: (Matrix.Rotation(math.radians(z), 4, 'Z') @ Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(y), 4, 'Y'))


def empunar(w, M, polo_r=POLO_R, polo_l=POLO_L, aprieta=0., atras=0.):
    corre = Matrix.Translation(Vector((0, (.078 if w in LARGAS else .032) * atras, 0))); llevar(w, M, cerrojo=corre, corredera=corre); mano('r', M, DERECHA[w], polo_r); dedo_gatillo(aprieta); mano('l', M, IZQUIERDA[w], polo_l)


# --- Grabar

def grabar(nombre, segundos, posar, cada=2):
    """Clave de todos los huesos cada tantos cuadros, para que las piezas del arma no se atrasen."""
    arm, B = personajes.arm, personajes.B; cuadros = round(segundos * CUADROS); arm.animation_data.action = None
    if nombre in bpy.data.actions: bpy.data.actions.remove(bpy.data.actions[nombre])      # la que traía el modelo base
    a = bpy.data.actions.new(nombre); claves = []; previo = {}
    for k in sorted({*range(0, cuadros + 1, cada), cuadros}): posar(k / CUADROS); claves.append((k, {b.name: (b.matrix_basis.to_quaternion(), b.matrix_basis.to_translation()) for b in B}))
    arm.animation_data.action = a
    for k, pose in claves:
        for n, (q, l) in pose.items():
            if n in previo and previo[n].dot(q) < 0: q.negate()
            previo[n] = q; B[n].rotation_quaternion = q; B[n].location = l; B[n].keyframe_insert('rotation_quaternion', frame=k); B[n].keyframe_insert('location', frame=k)
    ACCIONES.append(nombre)


ACCIONES = []


def limpiar():
    for b in personajes.B: b.matrix_basis = Matrix()
    act()


def exportar(arm):
    for a in list(bpy.data.actions):
        if a.name not in ACCIONES: bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')


def brazos(w):
    """Solo los brazos y el arma. El origen queda en los ojos, así la cámara va en cero."""
    arm, P, camisa = vestir_soldado(); ojos = centro_ojos(P) + Vector((0, -.012, 0)); g = {o: {x.index: x.name for x in o.vertex_groups} for o in (camisa, P['Cuerpo'])}
    def recortar(o, sirve):
        malos = [v.index for v in o.data.vertices if sum(x.weight for x in v.groups if sirve(g[o][x.group])) < .5]; bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in malos], context='VERTS'); bm.to_mesh(o.data); bm.free()
    recortar(camisa, lambda n: n.startswith(('upperarm', 'lowerarm', 'hand'))); recortar(P['Cuerpo'], lambda n: n.startswith(('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb')))
    # La manga tan cerca del ojo taparía la mira: se afina hacia el puño y deja ver la muñeca
    for v in camisa.data.vertices:
        l = 'l' if v.co.x > 0 else 'r'; c, m = arm.data.bones[f'lowerarm_{l}'].head_local, arm.data.bones[f'hand_{l}'].head_local; e = (m - c).normalized(); t = (v.co - c).dot(e) / (m - c).length; q = c + e * min(t, .90 if t > .90 else t) * (m - c).length; r = v.co - c - e * (v.co - c).dot(e); v.co = q + r * (1 - .38 * suave(t / .8))
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in (camisa, P['Cuerpo']): bpy.data.objects.remove(o)
    armar(arm, [w]); esqueleto(arm); sin_acciones(arm); achicar(1024)
    O = Vector((-.115, -.30, ojos.z - .225)) if w in LARGAS else Vector((-.075, -.43, ojos.z - .165)); quieta = Matrix.Translation(O) @ girado(z=1.5 if w in LARGAS else 1); bolsillo = Vector((.10, .20, -.34)) if w in LARGAS else Vector((.12, .28, -.32))
    polo_r, polo_l = (Vector((-.9, .3, -.9)), Vector((.7, .1, -1))) if w in LARGAS else (Vector((-.35, 0, -1)), Vector((.45, 0, -1)))
    def cuerpo_listo():
        limpiar(); girar('spine_03', (0, 0, 1), -34 if w in LARGAS else 0); girar('clavicle_l', (0, 0, 1), -14); act()
    def quieto(t): cuerpo_listo(); empunar(w, quieta, polo_r, polo_l)
    dura = .30 if w in LARGAS else .22
    def tiro(t): cuerpo_listo(); empunar(w, quieta, polo_r, polo_l, 1 - suave(t / dura), max(0, 1 - abs(t - .05) / .05) if t < .1 else 0)
    def recarga(t): cuerpo_listo(); recargar(w, quieta, t, polo_l, bolsillo, 34, .10 if w in LARGAS else .07)
    def corre(t): cuerpo_listo(); empunar(w, Matrix.Translation(O + Vector((.035, .06, -.02))) @ girado(-28 if w in LARGAS else 18, 12 if w in LARGAS else 0, 34 if w in LARGAS else 8), polo_r, polo_l)
    grabar('Quieto', .2, quieto); grabar('Disparar', dura, tiro, 1); grabar('Recargar', RECARGA[w], recarga); grabar('Correr', .2, corre)
    arm.location = -ojos; exportar(arm)


def movimientos(arm):
    """Posturas y pasos del cuerpo entero, sin las manos. Los usan el soldado y los conscriptos de la pista."""
    B = personajes.B; alto_pie = arm.data.bones['foot_l'].head_local.z; H = largo('thigh_l', 'calf_l') + largo('calf_l', 'foot_l') + alto_pie
    def caminata(nombre):
        a = bpy.data.actions[nombre]; arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]; r = []
        for k in range(int(a.frame_range[0]), int(a.frame_range[1]) + 1): bpy.context.scene.frame_set(k); act(); r.append({b.name: b.matrix_basis.copy() for b in B})
        arm.animation_data.action = None; return r
    pasos = {n: caminata(n) for n in ('Caminar', 'Trotar')}

    def cadera(z, y=0., x=0., inclina=0.):
        m = B['pelvis'].matrix.copy(); caida = m.translation.z - (B['thigh_l'].matrix.translation.z + B['thigh_r'].matrix.translation.z) / 2; m.translation = Vector((x, y, z + caida)); B['pelvis'].matrix = m; act()
        if inclina: girar('pelvis', (1, 0, 0), inclina)
    def pies(l, r):
        for s, (p, g) in (('l', l), ('r', r)): pierna(s, p + Vector((0, 0, alto_pie))); girar(f'foot_{s}', (1, 0, 0), g)
    # Posturas del cuerpo, de la cintura para abajo
    def firme(t):
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); cadera(H - .045 + .002 * r, .02); pies((Vector((.125, -.13, 0)), 0), (Vector((-.135, .15, 0)), 0)); girar('spine_01', (1, 0, 0), 3); girar('spine_02', (1, 0, 0), 3 + .4 * r)
    def andar(nombre):
        P_ = pasos[nombre]; n = len(P_) - 1
        def f(t):
            limpiar()
            for b, m in P_[round(t * CUADROS) % n].items():
                if b in B: B[b].matrix_basis = m
            act()
        return f, n / CUADROS
    def marcha(z, medio, sube, ciclo, inclina, eje):
        """Paso hecho a mano: el pie apoyado va parejo para atrás y el otro vuelve por el aire."""
        def f(t):
            limpiar(); u = t / ciclo; cadera(z + .012 * math.cos(4 * math.pi * u), .03, .018 * math.sin(2 * math.pi * u), inclina); X = []
            for s, fase in ((1, 0.), (-1, .5)):
                k = (u + fase) % 1
                if k < .6: a, h, g = -1 + 2 * k / .6, 0, 12 * suave((k - .42) / .18)
                else: q = (k - .6) / .4; a, h, g = 1 - 2 * suave(q), sube * math.sin(math.pi * q), 14 * (1 - q)
                X.append((Vector((s * .125, .01, h)) + eje * medio * a, g))
            pies(*X)
            for h, k in (('spine_01', .25), ('spine_02', .25)): girar(h, (1, 0, 0), -inclina * k)
        return f
    def rodilla(t):
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); cadera(.475 + .002 * r, .05, 0, 6); pies((Vector((.13, -.27, 0)), 0), (Vector((-.13, .345, .075)), 62)); girar('spine_01', (1, 0, 0), 4 + .4 * r)
    def tierra(t, u=None):
        """Panza al suelo, con el pecho levantado sobre los codos. u: por dónde va el arrastre."""
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); s_ = math.sin(2 * math.pi * u) if u is not None else 0.
        m = Matrix.Translation((.0, .62, .135)) @ Matrix.Rotation(math.radians(6 * s_), 4, 'Z') @ Matrix.Rotation(math.radians(86), 4, 'X') @ Matrix.Rotation(math.radians(5 * s_), 4, 'Z'); b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = m @ q; act()
        for h, g in (('spine_01', -11), ('spine_02', -13), ('spine_03', -13 - .5 * r), ('neck_01', -14), ('head', -24)): girar(h, (1, 0, 0), g)
        for l, s in (('l', 1), ('r', -1)):
            k = max(0, s * s_); th = B[f'thigh_{l}'].matrix.translation; meta = Vector((s * (.24 + .13 * k), 1.36 - .30 * k, .085)); v = meta - th; l1, l2 = largo(f'thigh_{l}', f'calf_{l}'), largo(f'calf_{l}', f'foot_{l}'); D_ = min(v.length, l1 + l2 - .002); n = v.normalized(); a = (l1 ** 2 - l2 ** 2 + D_ ** 2) / (2 * D_); p = Vector((s, 0, -.12)); p = (p - n * p.dot(n)).normalized()
            apuntar(f'thigh_{l}', f'calf_{l}', th + n * a + p * math.sqrt(max(0, l1 ** 2 - a * a))); apuntar(f'calf_{l}', f'foot_{l}', th + n * D_); girar(f'foot_{l}', (1, 0, 0), 0)
    def arrastre(t): tierra(0, t / 1.4)
    return SimpleNamespace(H=H, alto_pie=alto_pie, cadera=cadera, pies=pies, firme=firme, andar=andar, marcha=marcha, rodilla=rodilla, tierra=tierra, arrastre=arrastre)


def animar(arm, armas):
    """Todos los movimientos del soldado, con esas armas. Devuelve los de cuerpo entero."""
    B = personajes.B; hombros = arm.data.bones['upperarm_r'].head_local
    m = movimientos(arm); H, firme, andar, marcha, rodilla, tierra, arrastre = m.H, m.firme, m.andar, m.marcha, m.rodilla, m.tierra, m.arrastre
    grabar('Quieto', 3.2, firme, 6)
    for n in ('Caminar', 'Trotar'): f, d = andar(n); grabar(n, d, f)
    grabar('Lateral', .62, marcha(H - .05, .13, .05, .62, 3, Vector((-1, 0, 0)))); grabar('Agachado', 3.2, rodilla, 6); grabar('AgachadoCaminar', 1.0, marcha(.60, .28, .09, 1.0, 30, Vector((0, 1, 0)))); grabar('Tierra', 3.2, tierra, 6); grabar('Arrastrarse', 1.4, arrastre)

    # Del pecho para arriba, para cada arma. Con el FAL el pecho gira y el hombro izquierdo va adelante; la cabeza lo compensa y se acuesta sobre la culata
    pecho = lambda: B['spine_03'].matrix.translation.copy(); GIRO = {'fal': 40, 'pistola': 6, 'l1a1': 40}; Z = (0, 0, 1)
    def torcer(w, k=1., apunta=True):
        g = GIRO[w] * k; girar('spine_03', Z, -g); girar('clavicle_l', Z, -14 * k if w in LARGAS else -8 * k); girar('clavicle_r', Z, 0 if w in LARGAS else 8 * k); girar('neck_01', Z, g * .5); girar('head', Z, g * .5)
        if apunta: girar('neck_01', (1, 0, 0), 14 if w in LARGAS else 3)
        if apunta and w in LARGAS: girar('neck_01', (0, 1, 0), -8); girar('head', (0, 1, 0), -9); girar('head', (1, 0, 0), 2)
    for w in armas:
        c = 'fal' if w in LARGAS else w; ESP = {'fal': Vector((-.095, -.335, hombros.z + .035)), 'pistola': Vector((-.030, -.44, hombros.z + .085))}[c]; bolsa = {'fal': Vector((.13, .22, -.36)), 'pistola': Vector((.12, .34, -.36))}[c]
        def lugar(): p = pecho(); return Vector((ESP.x + p.x, ESP.y + p.y, ESP.z + p.z - arm.data.bones['spine_03'].head_local.z))
        def apunta(t): firme(0); torcer(w); empunar(w, Matrix.Translation(lugar()))
        def baja(t): firme(t); torcer(w, .8, False); empunar(w, Matrix.Translation(lugar() + (Vector((.03, .04, -.17)) if w in LARGAS else Vector((.0, .10, -.24)))) @ girado(24 if w in LARGAS else 38, 0, 14 if w in LARGAS else 0))
        def corre(t): firme(0); torcer(w, .4, False); empunar(w, Matrix.Translation(pecho() + (Vector((-.10, -.235, .02)) if w in LARGAS else Vector((-.07, -.30, .06)))) @ (girado(-38, 0, 52) if w in LARGAS else girado(-35, 0, 10)))
        def recarga(t): firme(0); torcer(w, .8, False); recargar(w, Matrix.Translation(lugar() + Vector((.0, .03, -.09))), t, POLO_L, bolsa)
        suelo = {'fal': Vector((-.085, -.12, .245)), 'pistola': Vector((-.02, -.235, .245))}[c]; ancho = Vector((-1, -.15, -.75)), Vector((1, -.15, -.75))
        def echado(t): tierra(0); torcer(w, .6, False); empunar(w, Matrix.Translation(suelo), *ancho)
        def echado_recarga(t): tierra(0); torcer(w, .6, False); recargar(w, Matrix.Translation(suelo + Vector((0, 0, .03))), t, ancho[1], Vector((.20, .10, -.12)))
        def repta(t): tierra(0); torcer(w, .6, False); u = math.sin(2 * math.pi * t / 1.4); empunar(w, Matrix.Translation(suelo + Vector((.02, -.05 * u, .015 + .015 * abs(u)))) @ girado(0, 14 * u, 10 * u), *ancho)
        def golpea(t):
            k = camino([(0, 0.), (.18, 1.), (.38, 1.), (.68, 0.)], t); firme(0); torcer(w, 1 - .5 * k, False); empunar(w, Matrix.Translation(lugar() + Vector((.09, -.13, -.05)) * k) @ girado(-20 * k, 0, 62 * k))
        if w == 'l1a1': grabar('l1a1_Golpe', .7, golpea)
        for n, d, f in (('Apuntar', .2, apunta), ('Bajo', 3.2, baja), ('Correr', .2, corre), ('Recargar', RECARGA[w], recarga), ('Tierra', .2, echado), ('TierraRecargar', RECARGA[w], echado_recarga), ('Arrastrar', 1.4, repta)): grabar(f'{w}_{n}', d, f, 6 if d == 3.2 else 2)
    return m


def juntar_equipo():
    """Una sola pieza: menos para dibujar."""
    equipo = [o for o in bpy.data.objects if o.name.startswith(('Cordon', 'Cartuchera', 'Bolsillo', 'Tirante', 'Barbijo', 'Hebilla', 'Cinturon', 'Pistolera', 'Pasador', 'Granada', 'Charretera', 'Rollo', 'Suela', 'Cana', 'Bombacha'))]; bpy.ops.object.select_all(action='DESELECT')
    for o in equipo: o.select_set(True)
    bpy.context.view_layer.objects.active = equipo[0]; bpy.ops.object.join(); equipo[0].name = 'Equipo'
    return equipo[0]


def aligerar(arm, cuerpo, cuanto):
    """Para los que van de a muchos: saca la piel que tapa la ropa y junta caras. cuanto: nombre con que empieza la pieza y proporción que queda."""
    D = arm.data.bones; grupos = {g.index: g.name for g in cuerpo.vertex_groups}; cuello = D['neck_01'].head_local.z - .07; bm = bmesh.new(); bm.from_mesh(cuerpo.data); bm.verts.ensure_lookup_table(); fuera = []
    for v in cuerpo.data.vertices:
        mano = D['hand_l' if v.co.x > 0 else 'hand_r'].head_local; h = grupos[max(v.groups, key=lambda g: g.weight).group] if v.groups else ''
        if v.co.z < cuello and (v.co - mano).length > .075 and not h.startswith(('hand', 'thumb', 'index', 'middle', 'ring', 'pinky')) or abs(v.co.x) > .16 and v.co.z > cuello and h.startswith(('upperarm', 'clavicle')): fuera.append(bm.verts[v.index])
    bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(cuerpo.data); bm.free()
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        k = next((k for n, k in cuanto.items() if o.name.startswith(n)), None)
        if k: bpy.context.view_layer.objects.active = o; d = o.modifiers.new('Menos', 'DECIMATE'); d.ratio = k; bpy.ops.object.modifier_move_to_index(modifier='Menos', index=0); bpy.ops.object.modifier_apply(modifier='Menos')


def soldado():
    arm, P, camisa = vestir_soldado(); armar(arm, ['fal', 'pistola', 'l1a1']); esqueleto(arm); sin_acciones(arm); achicar(1024); B = personajes.B; act()
    # Copias que se ven cuando el arma no está en la mano: el FAL en la espalda y la pistola en su funda
    hombros = arm.data.bones['upperarm_r'].head_local
    ESPALDA = Matrix.Translation((-.045, .200, 1.06)) @ Matrix.Rotation(math.radians(30), 4, 'Y') @ girado(-86, 0, 0) @ girado(0, 90, 0)
    bm = bmesh.new(); bm.from_mesh(camisa.data); bmesh.ops.triangulate(bm, faces=bm.faces); arbol = BVHTree.FromBMesh(bm); bm.free(); a, b = ESPALDA @ Vector((0, -.560, .054)), ESPALDA @ Vector((0, .262, -.030)); pts = [a]
    for i in range(17):
        t = i / 16; h = arbol.ray_cast(Vector((.115 - .27 * t, -.6, hombros.z + .055 - .34 * t)), Vector((0, 1, 0)), .65)[0]
        if h and h.y < .03: pts.append(h + Vector((0, -.012, 0)))
    cima = arbol.ray_cast(Vector((.118, .02, 2)), Vector((0, 0, -1)), 2)[0]; pts.insert(1, cima + Vector((0, .02, .010))); pts += [Vector((-radio([v.co for v in camisa.data.vertices if v.co.x > -.20], pts[-1].z, Vector((-1, 0, 0))) - .012, .03, pts[-1].z - .02)), b]; filas = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); l = t.cross(arbol.find_nearest(p)[1]).normalized() * .015; filas.append([p - l, p + l])
    bm = anillo(filas, False); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); o = malla('FalEspalda_Correa', bm, tela('correa', None, 'lona_normal', .9, (.045, .042, .022)), arm, de=[camisa])
    for v in o.data.vertices:
        if arbol.find_nearest(v.co)[3] > .045:
            for g in o.vertex_groups: g.remove([v.index])
            (o.vertex_groups.get('spine_03') or o.vertex_groups.new(name='spine_03')).add([v.index], 1., 'REPLACE')
    for n, w, hueso, M in (('FalEspalda', 'fal', 'spine_03', ESPALDA),):
        for o in [o for o in bpy.data.objects if o.name.startswith(f'Arma_{w}')]:
            c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name = f'{n}_{o.name.split("_")[-1]}'; c.data.transform(M); c.vertex_groups.clear(); c.vertex_groups.new(name=hueso).add(range(len(c.data.vertices)), 1., 'REPLACE')
    animar(arm, ('fal', 'pistola', 'l1a1')); juntar_equipo()
    exportar(arm)


if __name__ == '__main__': soldado() if QUIEN == 'soldado' else brazos(QUIEN[7:])
