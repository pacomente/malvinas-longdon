"""Modela el avión que pasa en la arenga: un caza a reacción de ala en flecha, sin insignias ni números.
Uso: python generar_avion.py <carpeta de texturas> <avion.glb>
Y = hacia adelante; Z = arriba; el origen está en el medio del fuselaje."""
import sys, math
import bpy, bmesh
from mathutils import Vector
from modelado import material, objeto, juntar, exportar

for args in (dict(nombre='gris', color=(.13, .145, .15), rug=.55), dict(nombre='panza', color=(.42, .44, .44), rug=.6), dict(nombre='vidrio', color=(.02, .025, .03), rug=.08), dict(nombre='tobera', color=(.02, .018, .016), rug=.5, metal=.8), dict(nombre='brasa', color=(1, .45, .15), emision=(1, .35, .08))):
    material(**args)


def fuselaje():
    """Anillos a lo largo: y, medio ancho, medio alto, centro z."""
    anillos = [(7.1, .02, .02, .05), (6.6, .16, .16, .06), (5.6, .36, .38, .1), (4.4, .55, .62, .18), (3.0, .85, .78, .16), (1.6, 1.08, .82, .1), (-.6, 1.05, .82, .1), (-2.8, .85, .76, .16), (-4.8, .58, .6, .26), (-6.4, .36, .42, .36)]
    bm = bmesh.new(); n = 28; V = []
    for y, a, b, z in anillos:
        V.append([bm.verts.new((math.copysign(abs(math.cos(t)) ** .85, math.cos(t)) * a, y, z + math.copysign(abs(math.sin(t)) ** .85, math.sin(t)) * b)) for t in (2 * math.pi * k / n for k in range(n))])
    for f, g in zip(V, V[1:]):
        for k in range(n): bm.faces.new((f[k], f[(k + 1) % n], g[(k + 1) % n], g[k]))
    bm.faces.new(V[0]); bm.faces.new(V[-1])
    for f in bm.faces: f.material_index = 1 if f.calc_center_median().z < -.18 else 0
    objeto('Fuselaje', bm, ['gris', 'panza'], True)


def ala(nombre, raiz, punta, grueso, espejo=True):
    """raiz y punta: (x, y de adelante, y de atrás, z)."""
    for lado in ((1, -1) if espejo else (1,)):
        bm = bmesh.new(); R = []
        for (x, a, b, z), g in ((raiz, grueso), (punta, grueso * .35)):
            R.append([bm.verts.new((x * lado, y, z + s)) for y, s in ((a, 0), (a * .65 + b * .35, g), (b, 0), (a * .65 + b * .35, -g))])
        for k in range(4): bm.faces.new((R[0][k], R[0][(k + 1) % 4], R[1][(k + 1) % 4], R[1][k]))
        for r in R: bm.faces.new(r)
        objeto(nombre, bm, 'gris', True, angulo=50)


fuselaje()
ala('Ala', (.7, 1.6, -2.4, .62), (3.9, -1.5, -2.7, .12), .13)
ala('Cola', (.25, -4.9, -6.3, .42), (2.1, -6.1, -6.9, .12), .06)
# La deriva: un ala parada
bm = bmesh.new(); R = [[bm.verts.new((s, y, z)) for y, s in ((a, 0), (a * .65 + b * .35, g), (b, 0), (a * .65 + b * .35, -g))] for z, a, b, g in ((.6, -3.6, -6.2, .09), (2.5, -5.7, -6.9, .035))]
for k in range(4): bm.faces.new((R[0][k], R[0][(k + 1) % 4], R[1][(k + 1) % 4], R[1][k]))
for r in R: bm.faces.new(r)
objeto('Deriva', bm, 'gris', True, angulo=50)
# Tomas de aire, toberas, cabina, cañones y tanques
for lado in (1, -1):
    for y, z, mat, r, l in ((3.05, .18, 'tobera', .42, .1), (.2, -.32, 'tobera', .2, .7), (-1.9, -.3, 'tobera', .2, .7)):
        bm = bmesh.new(); bmesh.ops.create_cone(bm, segments=18, radius1=r, radius2=r * .9, depth=l, cap_ends=True); o = objeto('Boca', bm, mat, True); o.location = (lado * .92, y, z); o.rotation_euler.x = math.pi / 2
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=12, radius=1); o = objeto('Tanque', bm, 'gris', True); o.scale = (.22, 1.9, .22); o.location = (lado * 2.1, -.6, -.12)
    bm = bmesh.new(); bmesh.ops.create_cone(bm, segments=10, radius1=.09, radius2=.07, depth=3.4, cap_ends=True); o = objeto('Canon', bm, 'gris', True); o.location = (lado * .42, 1.0, -.78); o.rotation_euler.x = math.pi / 2
bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1); o = objeto('Cabina', bm, 'vidrio', True); o.scale = (.36, 1.15, .48); o.location = (0, 4.2, .72)
juntar((), lambda o: 'Avion')
exportar(sys.argv[-1])
