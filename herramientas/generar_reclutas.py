"""Los conscriptos en la pista de entrenamiento, capítulo cuatro: de uniforme y rapados.
Uso: python generar_reclutas.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [beto_recluta|ramon_recluta|recluta_1|recluta_2]"""
import math
import bpy, bmesh
from mathutils import Vector, Matrix
import personajes
from personajes import QUIEN, importar, esqueleto, girar, brazo, act, sonreir
from generar_vecinos import tenir, achicar, sin_acciones
from generar_conscriptos import uniforme, rapar
from generar_soldado import movimientos, grabar, exportar, limpiar, suave

# Modelo de base, tono de piel y sonrisa: los mismos de la llegada
GENTE = {'beto_recluta': ('lucho', (.88, .91, .94), .35), 'ramon_recluta': ('pibe', (.66, .60, .56), 0), 'recluta_1': ('ema', (.88, .91, .94), 0), 'recluta_2': ('cocinero', (.80, .80, .80), 0)}

base, piel, sonrisa = GENTE[QUIEN]
arm, P, camisa, pantalon, negro = uniforme(base); rapar(P); bpy.data.objects.remove(P.pop('Pelo')); tenir(P['Cuerpo'], piel)
# Lo que tapa la manga se saca: al doblar el codo asomaba a través de la tela
cuerpo = P['Cuerpo']; grupos = {g.index: g.name for g in cuerpo.vertex_groups}; bm = bmesh.new(); bm.from_mesh(cuerpo.data); bm.verts.ensure_lookup_table(); fuera = []
for v in cuerpo.data.vertices:
    h = grupos[max(v.groups, key=lambda g: g.weight).group] if v.groups else ''; mano = arm.data.bones['hand_l' if v.co.x > 0 else 'hand_r'].head_local
    if h.startswith(('upperarm', 'lowerarm')) and (v.co - mano).length > .075: fuera.append(bm.verts[v.index])
bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(cuerpo.data); bm.free()
if sonrisa: sonreir(P, sonrisa)
if 'Trotar' not in bpy.data.actions:      # solo algunos modelos de base lo traen; los huesos son los mismos
    otro, Q = importar('ema'); sin_acciones(otro)
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
esqueleto(arm); sin_acciones(arm); achicar(1024); B = personajes.B; act()
m = movimientos(arm); hombro = lambda s: B[f'upperarm_{s}'].matrix.translation.copy(); LADOS = (('l', 1), ('r', -1))


def colgar(adelante=0.):
    """Los brazos a los costados, con las manos flojas."""
    for s, k in LADOS: h = hombro(s); brazo(s, h + Vector((k * .06, -.03 - adelante, -.475)), (k * .35, 1, 0), (0, -.14, -1), (-k, .15, 0), (24, 30, 20), -5)


def quieto(t): m.firme(t); colgar()


def cansado(t):
    """Doblado, con las manos en las rodillas, recuperando el aire."""
    limpiar(); r = .5 - .5 * math.cos(2 * math.pi * t / 1.6); m.cadera(m.H - .10, .10, 0, 26); m.pies((Vector((.15, -.03, 0)), 0), (Vector((-.15, .03, 0)), 0))
    for h, g in (('spine_01', 12), ('spine_02', 12 - 2 * r), ('spine_03', 10 - 4 * r), ('neck_01', -6), ('head', -10 - 4 * r)): girar(h, (1, 0, 0), g)
    for s, k in LADOS: c = B[f'calf_{s}'].matrix.translation; brazo(s, c + Vector((k * .02, -.035, .135)), (k, .4, .1), (0, -.35, -1), (0, 1, -.3), (16, 26, 18), 6)


def agachado(t):
    m.marcha(.62, .28, .09, 1.0, 34, Vector((0, 1, 0)))(t); u = math.sin(2 * math.pi * t)
    for s, k in LADOS: h = hombro(s); brazo(s, h + Vector((k * .05, -.20 + .10 * k * u, -.36)), (k, .5, -.2), (0, -.8, -.6), (-k, 0, -.3), (30, 40, 25))


def arrastrado(t, u=None):
    """Avanza un codo por vez."""
    m.tierra(0, u) if u is not None else m.tierra(t); w = math.sin(2 * math.pi * u) if u is not None else 0.
    for s, k in LADOS: h = hombro(s); brazo(s, Vector((k * .16, h.y - .30 - .18 * k * w, .045 + .05 * max(0, k * math.cos(2 * math.pi * (u or .25))))), (k, .25, -.6), (-k * .35, -1, 0), (0, 0, -1), (14, 22, 14))


def arrastrarse(t): arrastrado(0, t / 1.4)


def volando(t):
    """Arriba del tronco: una pierna adelante y la otra recogida."""
    limpiar(); m.cadera(m.H - .02, 0, 0, 12); m.pies((Vector((.10, -.42, .34)), -12), (Vector((-.11, .34, .30)), 40)); girar('spine_02', (1, 0, 0), 6); girar('head', (1, 0, 0), -10)
    for s, k in LADOS: h = hombro(s); brazo(s, h + Vector((k * .26, -.12 + .22 * k, -.20)), (k * .5, .8, -.6), (k * .3, -.8, .3), (0, 0, -1), (30, 40, 25))


def tropezando(t):
    """El pie queda atrás y se va para adelante con las manos."""
    limpiar(); m.cadera(.62, -.05, 0, 48); m.pies((Vector((.11, -.30, 0)), 0), (Vector((-.12, .62, .12)), 60)); girar('spine_02', (1, 0, 0), 10); girar('neck_01', (1, 0, 0), -18); girar('head', (1, 0, 0), -22)
    for s, k in LADOS: h = hombro(s); brazo(s, h + Vector((k * .10, -.36, -.30)), (k, .3, -.1), (0, -.7, .7), (0, -.5, -1), (8, 10, 8), 6)


def caido(t):
    """En el suelo, apoyado en los codos, sin aire."""
    r = .5 - .5 * math.cos(2 * math.pi * t / 1.4); m.tierra(0); girar('spine_02', (1, 0, 0), 5 - 3 * r); girar('spine_01', (0, 1, 0), 9); girar('head', (0, 0, 1), 10); girar('head', (1, 0, 0), 26 - 5 * r)
    for s, k in LADOS: h = hombro(s); brazo(s, Vector((h.x + k * .10, h.y - .20 - .08 * k, .05)), (k, .5, .1), (-k * .5, -1, 0), (0, 0, -1), (20, 30, 20))


def dando_la_mano(t):
    """Una rodilla en tierra y la mano derecha para arriba, hacia quien lo ayuda."""
    m.rodilla(0); girar('head', (1, 0, 0), -22); h = hombro('r'); brazo('r', h + Vector((.06, -.44, .16)), (-.5, .2, -1), (.1, -.9, .45), (.9, 0, -.2), (18, 26, 18), 3)
    h = hombro('l'); c = B['calf_l'].matrix.translation; brazo('l', c + Vector((.02, -.02, .15)), (1, .3, 0), (-.1, -.7, -.6), (0, .3, -1), (20, 28, 20))


def guardar(posar, t=0.):
    posar(t); return {b.name: b.matrix_basis.decompose() for b in B}


def entre(*claves):
    """Movimiento que pasa por esas posturas. claves: (segundo, postura guardada)."""
    def f(t):
        for (t0, a), (t1, b) in zip(claves, claves[1:]):
            if t <= t1 or b is claves[-1][1]:
                k = suave((t - t0) / (t1 - t0))
                for n, (la, qa, _) in a.items():
                    lb, qb, _ = b[n]; B[n].matrix_basis = Matrix.LocRotScale(la.lerp(lb, k), qa.slerp(qb if qa.dot(qb) >= 0 else -qb, k), None)
                act(); return
    return f


trote, dura = m.andar('Trotar'); paso, dura_paso = m.andar('Caminar'); aire = guardar(volando); suelo = guardar(caido)
grabar('Quieto', 3.2, quieto, 6); grabar('Cansado', 1.6, cansado, 4); grabar('Caminar', dura_paso, paso); grabar('Trotar', dura, trote); grabar('AgachadoCaminar', 1.0, agachado); grabar('Arrastrarse', 1.4, arrastrarse)
grabar('Saltar', .5, entre((0, guardar(trote)), (.16, aire), (.34, aire), (.5, guardar(trote, dura / 2))))
grabar('Caer', .9, entre((0, guardar(trote)), (.30, guardar(tropezando)), (.62, suelo), (.9, suelo))); grabar('Caido', 1.4, caido, 6)
grabar('Levantarse', 2.6, entre((0, suelo), (.9, guardar(dando_la_mano)), (1.5, guardar(dando_la_mano)), (2.6, guardar(quieto))))
exportar(arm)
