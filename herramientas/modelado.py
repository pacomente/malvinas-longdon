"""Piezas para modelar con código: materiales, cajas, tornos, caños y telas. Las usan generar_cocina.py y generar_vereda.py.
El penúltimo argumento del programa es la carpeta de texturas."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise

TEX = sys.argv[-2]
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}


def material(nombre, color=None, rug=.5, metal=0., tex=None, normal=None, trug=None, tinte=None, emision=None, alfa=1., fuerza=1., brilla=False):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = rug; b.inputs['Metallic'].default_value = metal
    if color: b.inputs['Base Color'].default_value = (*color, 1)

    def imagen(archivo, dato):
        i = bpy.data.images.load(f'{TEX}/{archivo}.jpg', check_existing=True)
        if dato: i.colorspace_settings.name = 'Non-Color'
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = i
        return t
    if tex and tinte:
        x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
        nt.links.new(imagen(tex, False).outputs[0], x.inputs[6]); x.inputs[7].default_value = (*tinte, 1); nt.links.new(x.outputs[2], b.inputs['Base Color'])
    elif tex: nt.links.new(imagen(tex, False).outputs[0], b.inputs['Base Color'])
    if brilla: nt.links.new(b.inputs['Base Color'].links[0].from_socket, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1
    if trug:
        s = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(imagen(trug, True).outputs[0], s.inputs[0])
        nt.links.new(s.outputs[1], b.inputs['Roughness'])
    if normal:
        n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs['Strength'].default_value = fuerza
        nt.links.new(imagen(normal, True).outputs[0], n.inputs['Color']); nt.links.new(n.outputs[0], b.inputs['Normal'])
    if emision:
        b.inputs['Emission Color'].default_value = (*emision, 1); b.inputs['Emission Strength'].default_value = 1
    if alfa < 1: b.inputs['Alpha'].default_value = alfa
    MATS[nombre] = m


def objeto(nombre, bm, mat, suave=False, uv=None, padre=None, angulo=35):
    """uv: metros que ocupa la textura (proyección de caja). None = no tocar las UV."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if uv:
        capa = bm.loops.layers.uv.verify()
        for f in bm.faces:
            n = f.normal; e = max(range(3), key=lambda k: abs(n[k]))
            for l in f.loops:
                c = l.vert.co
                l[capa].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][0] / uv, ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][1] / uv
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    for m in (mat if isinstance(mat, (list, tuple)) else [mat]): me.materials.append(MATS[m])
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o)
    if suave:
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(angulo))
    if padre: o.parent = padre
    return o


def caja(nombre, centro, medida, mat, bisel=.004, uv=.6, rot=None, padre=None, seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=medida, verts=bm.verts)
    if bisel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bisel, min(medida) * .45), segments=seg, affect='EDGES', profile=.5)
    if rot: bmesh.ops.rotate(bm, matrix=rot, verts=bm.verts)
    o = objeto(nombre, bm, mat, True, uv, padre); o.location = centro
    return o


def torno(nombre, perfil, centro, mat, lados=48, uv=None, padre=None, angulo=40):
    """Gira un perfil (radio, altura) alrededor de Z."""
    bm = bmesh.new(); filas = []
    for r, z in perfil:
        filas.append([bm.verts.new((max(r, 1e-5) * math.cos(a), max(r, 1e-5) * math.sin(a), z)) for a in (2 * math.pi * k / lados for k in range(lados))])
    capa = bm.loops.layers.uv.verify()
    for i in range(len(filas) - 1):
        for k in range(lados):
            j = (k + 1) % lados
            f = bm.faces.new((filas[i][k], filas[i][j], filas[i + 1][j], filas[i + 1][k]))
            for l, (u, v) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[capa].uv = u / lados, v / len(filas)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    o = objeto(nombre, bm, mat, True, uv, padre, angulo); o.location = centro
    return o


def tubo(nombre, puntos, radio, mat, lados=12, padre=None, suavizar=6):
    """Caño que pasa por los puntos. radio puede ser una lista."""
    P = [Vector(p) for p in puntos]; R = radio if isinstance(radio, (list, tuple)) else [radio] * len(P)
    if suavizar and len(P) > 2:
        Q, S = [], []
        for i in range(len(P) - 1):
            a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
            for k in range(suavizar):
                t = k / suavizar
                Q.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)); S.append(R[i] * (1 - t) + R[i + 1] * t)
        P, R = Q + [P[-1]], S + [R[-1]]
    bm = bmesh.new(); filas = []; ref = None
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        ref = (ref or t.orthogonal()); ref = (ref - t * ref.dot(t)).normalized(); bi = t.cross(ref)
        filas.append([bm.verts.new(p + (ref * math.cos(a) + bi * math.sin(a)) * R[i]) for a in (2 * math.pi * k / lados for k in range(lados))])
    for i in range(len(filas) - 1):
        for k in range(lados): bm.faces.new((filas[i][k], filas[i][(k + 1) % lados], filas[i + 1][(k + 1) % lados], filas[i + 1][k]))
    bm.faces.new(filas[0]); bm.faces.new(filas[-1])
    return objeto(nombre, bm, mat, True, .3, padre)


def tela(nombre, nu, nv, funcion, mat, uv, grosor=.002, padre=None):
    """funcion(u, v) con u y v de 0 a 1 -> (posición, uv en metros)."""
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); V = []; U = []
    for i in range(nu + 1):
        V.append([]); U.append([])
        for j in range(nv + 1):
            p, t = funcion(i / nu, j / nv); V[-1].append(bm.verts.new(p)); U[-1].append(t)
    for i in range(nu):
        for j in range(nv):
            f = bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            for l, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))): l[capa].uv = U[a][b][0] / uv, U[a][b][1] / uv
    o = objeto(nombre, bm, mat, True, None, padre, 180)
    s = o.modifiers.new('grosor', 'SOLIDIFY'); s.thickness = grosor; s.offset = 0
    return o


def vacio(nombre, pos, giro=0.):
    o = bpy.data.objects.new(nombre, None); bpy.context.scene.collection.objects.link(o)
    o.location = pos; o.rotation_euler.z = giro
    return o


def juntar(aparte=(), zona_de=None):
    """Une las piezas de cada zona en una sola malla, salvo las que se mueven o brillan."""
    grupos = {}; bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o.type != 'MESH' or o.name.startswith(tuple(aparte)): continue
        grupos.setdefault(zona_de(o), []).append(o)
    for zona, lista in grupos.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in lista: o.select_set(True)
        bpy.context.view_layer.objects.active = lista[0]
        bpy.ops.object.convert(target='MESH')
        if len(lista) > 1: bpy.ops.object.join()
        bpy.context.view_layer.objects.active.name = 'Malla' + zona


def exportar(salida):
    print('triángulos', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons), 'objetos', len(bpy.data.objects))
    bpy.ops.export_scene.gltf(filepath=salida, export_format='GLB', export_yup=True, export_apply=True, export_tangents=True, export_image_format='JPEG', export_jpeg_quality=90, export_animations=False)
