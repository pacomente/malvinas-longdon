"""El soldado británico de Longdon: campera camuflada, casco con tiras de arpillera y fusil L1A1. Sin insignias ni nombres.
Uso: python generar_britanico.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> britanico
l1a1.glb (preparar_l1a1.py) tiene que estar en la carpeta de salida. Usa el cuerpo, el equipo y los movimientos de generar_soldado.py, y agrega las dos caídas."""
import math, random
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix, noise
import personajes, uniforme_soldado
from personajes import esqueleto, girar, apuntar, brazo, act, largo
from generar_vecinos import sin_acciones, achicar
from uniforme_soldado import vestir_soldado, bulto, malla, marco, suave
from generar_soldado import armar, llevar, empunar, girado, grabar, limpiar, animar, juntar_equipo, exportar

LADO = 512


def camuflado():
    """Manchas de pincel en cuatro colores: arena, verde, marrón y negro. Dibujo propio, que se repite sin costura."""
    azar = np.random.default_rng(1982); f = np.fft.fftfreq(LADO) * LADO; fx, fy = np.meshgrid(f, f)
    def manchas(finas, estira):
        r = np.hypot(fx * estira, fy / estira); banda = np.exp(-((r - finas) / (finas * .45)) ** 2); n = np.fft.ifft2(np.fft.fft2(azar.normal(size=(LADO, LADO))) * banda).real; return n / n.std()
    c = np.empty((LADO, LADO, 3)); c[:] = (.40, .36, .24)
    for finas, estira, corte, color in ((5, 1.5, -.35, (.20, .25, .13)), (6, .7, .55, (.24, .16, .09)), (8, 1.6, 1.15, (.055, .055, .05))): c[manchas(finas, estira) > corte] = color
    c *= 1 + .05 * manchas(60, 1)[..., None]
    im = bpy.data.images.new('camuflado', LADO, LADO); im.pixels.foreach_set(np.dstack([np.clip(c, 0, 1), np.ones((LADO, LADO))]).astype(np.float32).ravel()); im.file_format = 'JPEG'; im.pack(); return im


def pintar(material, imagen):
    nt = bpy.data.materials[material].node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = imagen
    nt.links.new(t.outputs[0], next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'])


def enramar(arm):
    """Tiras de arpillera atadas a la red del casco: rompen la silueta redonda."""
    casco = next(o for o in bpy.data.objects if o.name.startswith('Casco')); azar = random.Random(7); bm = bmesh.new(); casco.data.update()
    afuera = [v for v in casco.data.vertices if v.normal.length > .5]; medio = sum((v.co for v in afuera), Vector()) / len(afuera)
    for v in azar.sample(afuera, 110):
        n = (v.co - medio).normalized()
        if v.normal.dot(n) < .4: continue
        cae = Vector((azar.uniform(-.5, .5), azar.uniform(-.5, .5), -1)); cae = (cae - n * cae.dot(n) * .8).normalized(); l = azar.uniform(.020, .045)
        tira = bulto(Vector(), (azar.uniform(.008, .016), .003, l), .001); bmesh.ops.transform(tira, matrix=marco(v.co + n * .005 + cae * l * .3, n, -cae), verts=tira.verts); uniforme_soldado.unir(bm, tira)
    malla('Barbijo', bm, personajes.tela('arpillera', None, 'lona_normal', 1., (.055, .052, .028)), arm, hueso='head')


def caidas(arm, m):
    """Dos formas de caer: de espaldas, y de rodillas y para adelante. Quedan tirados con el fusil al lado."""
    B = personajes.B; pecho = lambda: B['spine_03'].matrix.translation.copy()
    def acostar(y, z, x, vuelta=0.):
        b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = Matrix.Translation((0, y, z)) @ girado(x, 0, vuelta) @ q; act()
    def pata(l, tobillo, polo):
        th = B[f'thigh_{l}'].matrix.translation.copy(); v = tobillo - th; l1, l2 = largo(f'thigh_{l}', f'calf_{l}'), largo(f'calf_{l}', f'foot_{l}'); D = min(v.length, l1 + l2 - .002); n = v.normalized(); a = (l1 ** 2 - l2 ** 2 + D * D) / (2 * D); p = Vector(polo); p = (p - n * p.dot(n)).normalized()
        apuntar(f'thigh_{l}', f'calf_{l}', th + n * a + p * math.sqrt(max(0, l1 ** 2 - a * a))); apuntar(f'calf_{l}', f'foot_{l}', th + n * D)
    def apuntando():
        limpiar(); m.firme(0); girar('spine_03', (0, 0, 1), -40); girar('clavicle_l', (0, 0, 1), -14); girar('neck_01', (0, 0, 1), 20); girar('head', (0, 0, 1), 20)
        h = arm.data.bones['upperarm_r'].head_local; p = pecho(); empunar('l1a1', Matrix.Translation(Vector((-.095, -.335, h.z + .035)) + Vector((p.x, p.y, p.z - arm.data.bones['spine_03'].head_local.z))))
    def suelta(M, izq, der):
        """El fusil en M y las manos abiertas."""
        llevar('l1a1', M); brazo('l', *izq, curva=(24, 34, 22)); brazo('r', *der, curva=(24, 34, 22))
    def atras_1():
        limpiar(); m.cadera(m.H - .20, .16, 0, -16); m.pies((Vector((.13, -.16, .02)), 8), (Vector((-.14, .10, 0)), 0)); girar('spine_02', (1, 0, 0), -10); girar('head', (1, 0, 0), 16)
        p = pecho(); suelta(Matrix.Translation(p + Vector((-.16, -.34, .02))) @ girado(-34, 0, 20), (p + Vector((.42, -.28, .10)), (.4, .5, -1), (.4, -.6, .6), (-.5, -.6, 0)), (p + Vector((-.24, -.28, .00)), (-1, .4, -.6), (.1, -.9, .3), (1, .2, 0)))
    def atras_2():
        limpiar(); acostar(.52, .125, -88, 6); girar('spine_02', (1, 0, 0), 5); pata('l', Vector((.20, -.18, .075)), (.5, 0, 1)); pata('r', Vector((-.19, -.30, .075)), (-.7, 0, .5)); girar('head', (1, 0, 0), 10); girar('head', (0, 1, 0), 24)
        p = pecho(); suelta(Matrix.Translation((-.58, p.y - .30, .05)) @ girado(4, 88, 28), (Vector((.60, p.y - .10, .06)), (.2, 1, .1), (.9, -.4, 0), (0, 0, 1)), (Vector((-.50, p.y - .16, .07)), (-.3, 1, .1), (-.5, -.9, 0), (0, 0, 1)))
    def adelante_1():
        limpiar(); m.cadera(.47, .02, 0, 12); pata('l', Vector((.13, .40, .09)), (0, -1, -.3)); pata('r', Vector((-.14, .43, .09)), (0, -1, -.3)); girar('spine_02', (1, 0, 0), 14); girar('head', (1, 0, 0), 22)
        p = pecho(); suelta(Matrix.Translation(p + Vector((-.22, -.34, -.24))) @ girado(30, 20, 30), (p + Vector((.12, -.26, -.22)), (1, .1, -.5), (-.6, -.5, .2), (-.2, 1, 0)), (p + Vector((-.26, -.30, -.20)), (-1, .3, -.5), (.1, -.9, -.2), (1, .2, 0)))
    def adelante_2():
        limpiar(); acostar(-.02, .115, 88, -8); girar('spine_02', (1, 0, 0), -3); pata('l', Vector((.20, .80, .075)), (1, 0, -.1)); pata('r', Vector((-.10, .84, .075)), (-1, 0, -.1)); girar('head', (0, 1, 0), 50)
        p = pecho(); suelta(Matrix.Translation((-.46, p.y - .16, .05)) @ girado(0, 88, -12), (Vector((.42, p.y - .46, .05)), (1, .3, .1), (.1, -1, 0), (0, 0, -1)), (Vector((-.40, p.y - .10, .05)), (-1, .2, .1), (-.3, -1, 0), (0, 0, -1)))
    def guardar(posar): posar(); return {b.name: (b.matrix_basis.to_quaternion(), b.matrix_basis.to_translation()) for b in B}
    parado = guardar(apuntando)
    for nombre, medio, fin, corte, dura in (('CaerAtras', atras_1, atras_2, .30, .80), ('CaerAdelante', adelante_1, adelante_2, .42, .95)):
        claves = [(0., parado), (corte, guardar(medio)), (dura, guardar(fin))]
        def cae(t):
            t = min(t, dura); i = 0 if t < corte else 1; (t0, a), (t1, b) = claves[i], claves[i + 1]; k = (t - t0) / (t1 - t0); k = suave(k) if i == 0 else k * k      # el final cae cada vez más rápido
            if t == dura: k = 1.
            for h in B:
                q, l = a[h.name]; q2, l2 = b[h.name]; h.matrix_basis = Matrix.LocRotScale(l.lerp(l2, k), q.slerp(q2, k), None)
            act()
        grabar(nombre, 1.2, cae, 1)


uniforme_soldado.CAMPERA, uniforme_soldado.PANTALON, uniforme_soldado.LONA = (.07, .07, .04), (.05, .055, .035), (.050, .056, .030)
arm, P, camisa = vestir_soldado(piel=(.92, .92, .95), pelo=(.36, .28, .20)); im = camuflado(); pintar('Camisa', im); enramar(arm)
for o in list(bpy.data.objects):
    if o.name.startswith(('Mochila', 'Pistolera', 'Pestanas')): bpy.data.objects.remove(o)
armar(arm, ['l1a1']); esqueleto(arm); sin_acciones(arm); achicar(1024); act()
m = animar(arm, ('l1a1',)); caidas(arm, m); equipo = juntar_equipo()
# Van muchos a la vez: el equipo y la ropa con menos caras
for o, k in ((equipo, .35), (next(o for o in bpy.data.objects if o.name.startswith('Camisa')), .6)):
    bpy.context.view_layer.objects.active = o; d = o.modifiers.new('Menos', 'DECIMATE'); d.ratio = k; bpy.ops.object.modifier_move_to_index(modifier='Menos', index=0); bpy.ops.object.modifier_apply(modifier='Menos')
print('caras', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))
exportar(arm)
