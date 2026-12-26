"""Modela las armas del campo de tiro: un fusil FAL de culata fija y una pistola 9 mm tipo Browning. Sin marcas, escudos ni números.
Uso: python generar_armas.py [fal|pistola] <carpeta de texturas> <salida.glb>
El caño apunta a -Y y Z es arriba. El origen es el centro de la empuñadura. Las medidas son en metros: FAL 1,09 de largo; pistola 0,197.
Las piezas que se mueven quedan sueltas: Cargador, Cerrojo, Palanca y Gatillo en el FAL; Cargador, Corredera, Martillo y Gatillo en la pistola."""
import sys, math
import bpy, bmesh
from mathutils import Vector, Matrix
from modelado import MATS, material, objeto, caja, torno, tubo, vacio, juntar, exportar

CUAL, SALIDA = sys.argv[-3], sys.argv[-1]
for args in (dict(nombre='acero', color=(.038, .037, .036), rug=.42, metal=.85), dict(nombre='acero_gastado', color=(.17, .17, .175), rug=.33, metal=1.), dict(nombre='plastico', color=(.013, .013, .014), rug=.62),
             dict(nombre='madera', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad', tinte=(.62, .42, .30)), dict(nombre='hueco', color=(.004, .004, .004), rug=.9), dict(nombre='laton', color=(.60, .40, .14), rug=.28, metal=1.), dict(nombre='cobre', color=(.48, .20, .10), rug=.3, metal=1.),
             dict(nombre='blanco', color=(.55, .55, .50), rug=.6)):
    material(**args)


def perfil(nombre, puntos, ancho, mat, x=0., bisel=.003, seg=3, uv=.12):
    """Placa con ese contorno. puntos: (adelante, arriba)."""
    bm = bmesh.new(); V = [bm.verts.new((x - ancho / 2, -a, z)) for a, z in puntos]; f = bm.faces.new(V)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(ancho, 0, 0), verts=[v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bisel: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .35], offset=bisel, segments=seg, affect='EDGES', profile=.5, clamp_overlap=True)
    return objeto(nombre, bm, mat, True, uv, None, 40)


def cano(nombre, a0, z, radios, mat, x=0., lados=28):
    """Pieza torneada a lo largo del caño. radios: (cuánto adelante de a0, radio)."""
    o = torno(nombre, [(r, d) for d, r in radios], (x, -a0, z), mat, lados, .12); o.rotation_euler.x = math.pi / 2
    return o


def pasador(a, z, r, ancho, mat='acero_gastado', x=0.):
    o = torno('Pasador', [(0, -ancho / 2), (r * .8, -ancho / 2), (r, -ancho / 2 + .0006), (r, ancho / 2 - .0006), (r * .8, ancho / 2), (0, ancho / 2)], (x, -a, z), mat, 18); o.rotation_euler.y = math.pi / 2
    return o


def bala(a, z, x=0., k=1., mat='laton'):
    cano('Vaina', a, z, [(0, 0), (0, .0058 * k), (.040 * k, .0055 * k), (.044 * k, .0041 * k), (.050 * k, .0041 * k)], mat, x, 14); cano('Punta', a + .050 * k, z, [(0, .0039 * k), (.012 * k, .0036 * k), (.024 * k, .0013 * k), (.026 * k, 0)], 'cobre', x, 14)


def fal():
    B = .088      # altura del caño
    # Cajón de mecanismos
    perfil('Cajon', [(-.075, .058), (-.075, .094), (-.066, .112), (.235, .112), (.243, .104), (.243, .062), (.205, .050), (.0, .050), (-.03, .046)], .040, 'acero', bisel=.006, seg=4)
    for s in (-1, 1): perfil('Refuerzo', [(-.02, .060), (.200, .060), (.200, .072), (-.02, .072)], .0025, 'acero', s * .0205, .001)
    perfil('TapaCajon', [(-.068, .108), (-.060, .1165), (.110, .1165), (.118, .110)], .030, 'acero', bisel=.007, seg=4)
    perfil('Ventana', [(.118, .083), (.118, .104), (.196, .104), (.196, .083)], .003, 'hueco', -.0197, 0)
    perfil('Cerrojo', [(.119, .084), (.119, .103), (.190, .103), (.190, .084)], .004, 'acero_gastado', -.0194, .001)
    # Armazón del gatillo, abajo
    perfil('Armazon', [(-.070, .060), (-.068, .040), (-.040, .030), (.075, .030), (.082, .012), (.176, .012), (.190, .030), (.200, .056)], .034, 'acero', bisel=.004)
    perfil('Brocal', [(.084, .004), (.176, .000), (.178, .020), (.084, .020)], .037, 'acero', bisel=.003)
    tubo('Guardamonte', [(0, -.024, .030), (0, -.030, .008), (0, -.042, .000), (0, -.068, .000), (0, -.080, .010), (0, -.084, .030)], .0032, 'acero', 10)
    perfil('Gatillo', [(.036, .034), (.041, .022), (.050, .010), (.054, .011), (.048, .024), (.046, .034)], .007, 'acero_gastado', bisel=.0012)
    perfil('SeguroCargador', [(.066, .012), (.080, .012), (.080, -.012), (.074, -.014)], .014, 'acero', bisel=.002)
    # Empuñadura: el origen queda en el medio
    perfil('Empunadura', [(-.035, .038), (.018, .036), (.015, .014), (.002, -.026), (-.010, -.060), (-.050, -.052), (-.046, -.030), (-.032, .006), (-.044, .024)], .031, 'plastico', bisel=.009, seg=5)
    for i in range(6): perfil('Estria', [(-.040 + i * .0052, -.034 + i * .010), (-.012 + i * .0052, -.040 + i * .010), (-.012 + i * .0052, -.0385 + i * .010), (-.040 + i * .0052, -.0325 + i * .010)], .0325, 'plastico', bisel=.0005, seg=1)
    # Selector (izquierda), palanca de carga, retén y pasadores
    perfil('Selector', [(-.030, .044), (-.030, .050), (-.006, .052), (-.004, .042)], .004, 'acero_gastado', .0205, .0015); pasador(-.008, .047, .006, .043)
    for a, z in ((-.058, .052), (.030, .040), (.196, .052)): pasador(a, z, .0042, .0365 if z > .045 else .0355)
    perfil('GuiaPalanca', [(.105, .092), (.105, .098), (.236, .098), (.236, .092)], .003, 'hueco', .0196, 0)
    p = cano('Palanca', .212, .095, [(0, .0050), (.010, .0052), (.012, .0045)], 'acero_gastado', .026); torno('Palanca', [(0, 0), (.0068, 0), (.0078, .002), (.0078, .013), (.0066, .015), (0, .015)], (.026, -.218, .095), 'acero', 20).rotation_euler.y = math.pi / 2
    # Alza y manija de transporte rebatida a la derecha
    perfil('BaseAlza', [(-.062, .112), (-.056, .118), (-.018, .118), (-.012, .112)], .018, 'acero', bisel=.002)
    for s in (-1, 1): perfil('OrejaAlza', [(-.042, .116), (-.040, .134), (-.028, .134), (-.024, .116)], .003, 'acero', s * .0085, .001)
    o = torno('AnilloAlza', [(.0026, -.0010), (.0056, -.0010), (.0056, .0010), (.0026, .0010), (.0026, -.0010)], (0, .034, .1295), 'acero', 24); o.rotation_euler.x = math.pi / 2
    tubo('Manija', [(-.010, -.232, .112), (-.016, -.232, .118), (-.018, -.222, .121), (-.018, -.128, .121), (-.012, -.120, .117)], .0032, 'acero', 10); tubo('ManijaAgarre', [(-.018, -.212, .121), (-.018, -.146, .121)], .0068, 'plastico', 14, suavizar=0)
    # Guardamanos ranurado, con el tubo de gases arriba
    for s in (-1, 1): perfil('Guardamanos', [(.250, .060), (.250, .108), (.262, .114), (.480, .110), (.488, .102), (.488, .070), (.480, .062), (.262, .056)], .0205, 'plastico', s * .0118, .0075, 5)
    for i in range(9):
        for s in (-1, 1): perfil('Ranura', [(.285 + i * .021, .072), (.285 + i * .021, .100), (.293 + i * .021, .100), (.293 + i * .021, .072)], .0024, 'hueco', s * .0216, .0009, 2)
    cano('AnilloGuardamanos', .243, B - .002, [(0, 0), (0, .023), (.008, .023), (.009, 0)], 'acero')
    cano('Cano', .243, B, [(0, .012), (.25, .0098), (.30, .0088), (.45, .0085), (.455, .0085)], 'acero'); cano('TuboGases', .47, B + .021, [(0, .0062), (.075, .0062), (.077, .0074), (.092, .0074), (.094, .004), (.094, 0)], 'acero')
    perfil('BloqueGases', [(.525, .076), (.525, .118), (.533, .120), (.556, .120), (.562, .116), (.562, .076), (.555, .073), (.532, .073)], .021, 'acero', bisel=.004); cano('Regulador', .515, B + .021, [(0, .0095), (.008, .0098), (.010, .0085)], 'acero_gastado')
    # Punto de mira con sus orejas
    perfil('BaseMira', [(.533, .118), (.536, .127), (.552, .127), (.556, .118)], .012, 'acero', bisel=.0015); torno('PuntoMira', [(0, 0), (.0021, 0), (.0021, .0035), (.0009, .0065), (.0009, .0088), (0, .009)], (0, -.544, .1255), 'acero', 14)
    for s in (-1, 1): perfil('OrejaMira', [(.534, .120), (.538, .142), (.548, .144), (.555, .120)], .0025, 'acero', s * .0085, .0008)
    tubo('AnillaCorrea', [(-.006, -.560, .072), (-.009, -.560, .062), (0, -.560, .054), (.009, -.560, .062), (.006, -.560, .072)], .0018, 'acero', 8)
    # Apagallamas: tubo largo con ranuras y anillos
    cano('Apagallamas', .690, B, [(0, .0090), (0, .0112), (.020, .0112), (.021, .0098), (.026, .0098), (.027, .0112), (.055, .0112), (.056, .0100), (.064, .0112), (.066, .0112), (.066, .0070), (.020, .0066)], 'acero')
    for i in range(5):
        a = 2 * math.pi * i / 5 + .3; o = caja('RanuraBoca', (math.cos(a) * .0112, -.732, B + math.sin(a) * .0112), (.0014, .026, .0026), 'hueco', .0006); o.rotation_euler.y = -a
    # Culata fija de plástico, con cantonera de goma
    perfil('Culata', [(-.066, .096), (-.066, .050), (-.095, .038), (-.150, .026), (-.330, -.040), (-.335, .084), (-.130, .096)], .036, 'plastico', bisel=.012, seg=6); perfil('Cantonera', [(-.333, -.044), (-.350, -.046), (-.354, .020), (-.349, .086), (-.333, .087)], .037, 'hueco', bisel=.005, seg=4)
    tubo('AnillaCulata', [(-.006, .262, -.012), (-.009, .262, -.022), (0, .262, -.030), (.009, .262, -.022), (.006, .262, -.012)], .0018, 'acero', 8)
    # Cargador de 20, apenas curvo
    perfil('Cargador', [(.094, .024), (.096, -.030), (.104, -.090), (.174, -.101), (.171, -.040), (.169, .024)], .0245, 'acero', bisel=.003); perfil('CargadorBase', [(.101, -.088), (.102, -.095), (.178, -.107), (.177, -.100)], .0275, 'acero', bisel=.0015)
    for z in (0, 1): perfil('CargadorNervio', [(.106 + z * .038, .010), (.108 + z * .038, -.040), (.115 + z * .038, -.088), (.119 + z * .038, -.089), (.112 + z * .038, -.040), (.110 + z * .038, .010)], .0265, 'acero', bisel=.001, seg=1)
    bala(.098, .0285)
    vacio('Boca', (0, -.756, B)); vacio('Expulsion', (-.022, -.155, .094)); vacio('Mira', (0, .034, .1300)); vacio('ManoIzquierda', (0, -.375, .058))
    SUELTAS = {'Cargador': ('Cargador', 'CargadorBase', 'CargadorNervio', 'Vaina', 'Punta'), 'Cerrojo': ('Cerrojo',), 'Palanca': ('Palanca',), 'Gatillo': ('Gatillo',)}
    return SUELTAS


def pistola():
    B = .066
    perfil('Corredera', [(-.056, .052), (-.056, .076), (-.050, .0815), (.128, .0815), (.138, .078), (.141, .066), (.141, .056), (.090, .052)], .0245, 'acero', bisel=.0045, seg=4)
    for i in range(7): perfil('CorrederaEstria', [(-.050 + i * .0042, .055), (-.050 + i * .0042, .076), (-.0485 + i * .0042, .076), (-.0485 + i * .0042, .055)], .0249, 'hueco', bisel=0)
    perfil('CorrederaVentana', [(.022, .068), (.022, .0822), (.052, .0822), (.052, .068)], .016, 'acero_gastado', -.0052, .001)
    perfil('CorrederaAlza', [(-.050, .080), (-.048, .0885), (-.040, .0885), (-.036, .080)], .013, 'acero', bisel=.001); perfil('CorrederaMuesca', [(-.0503, .0845), (-.0483, .0888), (-.0397, .0888), (-.0377, .0845)], .0034, 'hueco', bisel=0); perfil('CorrederaPunto', [(.122, .080), (.125, .0878), (.131, .0878), (.134, .080)], .003, 'acero', bisel=.0006)
    cano('Cano', .10, B, [(0, .0068), (.044, .0068), (.0445, .0045), (.030, .0044)], 'acero_gastado'); cano('Guia', .10, B - .0155, [(0, .0038), (.036, .0038), (.036, 0)], 'acero')
    perfil('Cuerpo', [(-.066, .054), (-.052, .054), (.118, .054), (.120, .044), (.050, .040), (.030, .034), (.016, .030), (.010, .010), (-.004, -.046), (-.052, -.046), (-.036, .010), (-.034, .030), (-.050, .042), (-.068, .046)], .0225, 'acero', bisel=.004)
    for s in (-1, 1):
        perfil('Cacha', [(-.032, .026), (.006, .026), (.002, .004), (-.010, -.040), (-.047, -.040), (-.033, .006)], .0050, 'madera', s * .0132, .0022, 4, .08); pasador(-.018, -.010, .0032, .0325)
    tubo('Guardamonte', [(0, -.012, .036), (0, -.018, .018), (0, -.032, .008), (0, -.050, .010), (0, -.058, .024), (0, -.060, .042)], .0032, 'acero', 10)
    perfil('Gatillo', [(.026, .040), (.030, .028), (.037, .016), (.041, .017), (.037, .030), (.036, .040)], .006, 'acero_gastado', bisel=.0012)
    perfil('Martillo', [(-.050, .050), (-.054, .066), (-.066, .076), (-.071, .071), (-.062, .060), (-.060, .050)], .007, 'acero_gastado', bisel=.0016)
    perfil('Seguro', [(-.044, .042), (-.044, .049), (-.022, .049), (-.020, .044)], .003, 'acero_gastado', .0125, .001); perfil('Reten', [(.004, .046), (.004, .052), (.036, .052), (.038, .046)], .003, 'acero_gastado', .0125, .001); pasador(.034, .049, .003, .0265)
    perfil('Cargador', [(-.030, .030), (.004, .030), (-.0085, -.048), (-.048, -.048)], .017, 'acero_gastado', bisel=.002); perfil('CargadorBase', [(-.054, -.047), (-.003, -.047), (-.004, -.053), (-.055, -.053)], .0235, 'acero', bisel=.0016); bala(-.026, .034, k=.52)
    vacio('Boca', (0, -.146, B)); vacio('Expulsion', (-.013, -.036, .078)); vacio('Mira', (0, .046, .0884)); vacio('ManoIzquierda', (.012, .010, -.008))
    return {'Cargador': ('Cargador', 'CargadorBase', 'Vaina', 'Punta'), 'Corredera': ('Corredera', 'CorrederaEstria', 'CorrederaVentana', 'CorrederaAlza', 'CorrederaMuesca', 'CorrederaPunto'), 'Gatillo': ('Gatillo',), 'Martillo': ('Martillo',)}


SUELTAS = {'fal': fal, 'pistola': pistola}[CUAL]()
DE = {p: g for g, ps in SUELTAS.items() for p in ps}
juntar((), lambda o: DE.get(o.name.split('.')[0], 'Fija'))
if __name__ == '__main__': exportar(SALIDA)
