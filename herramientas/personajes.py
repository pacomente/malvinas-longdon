"""Funciones para vestir y posar personajes CC0 (MakeHuman). Las usan generar_padres.py y generar_vecinos.py.
Argumentos del programa: <carpeta de personajes> <carpeta de texturas> <carpeta de salida> <quién>"""
import sys, math
import bpy, bmesh
from mathutils import Vector, Matrix, noise

BASE, TEX, SALIDA, QUIEN = sys.argv[-4:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30


def importar(n):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{BASE}/{n}.glb')
    nuevos = [o for o in bpy.data.objects if o not in antes]
    for o in [o for o in nuevos if o.name.startswith('Icosphere')]: nuevos.remove(o); bpy.data.objects.remove(o)
    arm = next(o for o in nuevos if o.type == 'ARMATURE')
    return arm, {o.name.split('.')[0]: o for o in nuevos if o.type == 'MESH'}


def tela(nombre, archivo, normal, rug=.92, tinte=None):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = rug
    if archivo:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{archivo}.jpg', check_existing=True); nt.links.new(t.outputs[0], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = (*tinte, 1)
    if normal:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{normal}.jpg', check_existing=True); t.image.colorspace_settings.name = 'Non-Color'
        n = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], n.inputs['Color']); nt.links.new(n.outputs[0], b.inputs['Normal'])
    return m


def partes(o):
    """Separa en piezas sueltas, uniendo antes las costuras de UV solo para contar."""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    clave = {}; padre = list(range(len(bm.verts)))
    def raiz(i):
        while padre[i] != i: padre[i] = padre[padre[i]]; i = padre[i]
        return i
    for v in bm.verts:
        k = tuple(round(c, 5) for c in v.co)
        if k in clave: padre[raiz(v.index)] = raiz(clave[k])
        else: clave[k] = v.index
    for e in bm.edges: padre[raiz(e.verts[0].index)] = raiz(e.verts[1].index)
    r = {}
    for v in bm.verts: r.setdefault(raiz(v.index), []).append(v.index)
    bm.free()
    return sorted(r.values(), key=len, reverse=True)


def solo(o, indices, nombre):
    """Copia o dejando solo esos vértices."""
    c = o.copy(); c.data = o.data.copy(); c.name = nombre; bpy.context.scene.collection.objects.link(c)
    s = set(indices); bm = bmesh.new(); bm.from_mesh(c.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in s], context='VERTS'); bm.to_mesh(c.data); bm.free()
    return c


def tejer(o, mat, medida, engorde):
    """UV por proyección de cilindro según la pose de reposo, material nuevo y un poco de volumen."""
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.normal_update()
    capa = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal; e = max(range(3), key=lambda k: abs(n[k]))
        for l in f.loops:
            c = l.vert.co; l[capa].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][0] / medida, ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][1] / medida
    nuevos = [v.co + v.normal * (engorde + .0025 * noise.noise(v.co * 14)) for v in bm.verts]
    for v, p in zip(bm.verts, nuevos): v.co = p
    bm.to_mesh(o.data); bm.free(); o.data.materials.clear(); o.data.materials.append(mat); o.data.shade_smooth()
    if 'custom_normal' in o.data.attributes: o.data.attributes.remove(o.data.attributes['custom_normal'])


def esqueleto(a):
    """Elige el esqueleto sobre el que trabajan girar, apuntar y brazo."""
    global arm, B
    arm, B = a, a.pose.bones
    for b in B: b.rotation_mode = 'QUATERNION'


act = lambda: bpy.context.view_layer.update()
largo = lambda a, b: (arm.data.bones[a].head_local - arm.data.bones[b].head_local).length


def girar(h, eje, ang):
    b = B[h]; p = b.matrix.translation.copy()
    b.matrix = Matrix.Translation(p) @ Matrix.Rotation(math.radians(ang), 4, Vector(eje)) @ Matrix.Translation(-p) @ b.matrix; act()


def apuntar(h, hijo, meta):
    b = B[h]; p = b.matrix.translation.copy(); q = (B[hijo].matrix.translation - p).rotation_difference(meta - p)
    b.matrix = Matrix.Translation(p) @ q.to_matrix().to_4x4() @ Matrix.Translation(-p) @ b.matrix; act()


def pata(l, tobillo, polo):
    """Lleva el tobillo a su lugar, con la rodilla hacia polo."""
    th = B[f'thigh_{l}'].matrix.translation.copy(); v = tobillo - th; l1, l2 = largo(f'thigh_{l}', f'calf_{l}'), largo(f'calf_{l}', f'foot_{l}'); D = min(v.length, l1 + l2 - .002); n = v.normalized(); a = (l1 ** 2 - l2 ** 2 + D * D) / (2 * D); p = Vector(polo); p = (p - n * p.dot(n)).normalized()
    apuntar(f'thigh_{l}', f'calf_{l}', th + n * a + p * math.sqrt(max(0, l1 ** 2 - a * a))); apuntar(f'calf_{l}', f'foot_{l}', th + n * D)


def brazo(s, muneca, polo, dedos, palma, curva=(12, 18, 12), abre=0.):
    """Lleva la muñeca a su lugar, con el codo hacia polo, los dedos hacia dedos y la palma hacia palma."""
    ua, la, ha = f'upperarm_{s}', f'lowerarm_{s}', f'hand_{s}'; hom = B[ua].matrix.translation.copy(); l1, l2 = largo(ua, la), largo(la, ha)
    v = muneca - hom; D = min(max(v.length, .1), l1 + l2 - .004); u = v.normalized(); a = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    polo = Vector(polo); polo = (polo - u * polo.dot(u)).normalized(); codo = hom + u * a + polo * math.sqrt(max(l1 * l1 - a * a, 0))
    apuntar(ua, la, codo); apuntar(la, ha, hom + u * D)
    for f in ('index', 'middle', 'ring', 'pinky', 'thumb'):
        for k in (1, 2, 3): B[f'{f}_0{k}_{s}'].matrix_basis = Matrix()
    act()
    b = B[ha]; o = b.matrix.translation.copy(); X = (B[f'middle_01_{s}'].matrix.translation - o).normalized(); Y = (B[f'index_01_{s}'].matrix.translation - B[f'pinky_01_{s}'].matrix.translation)
    Y = (Y - X * Y.dot(X)).normalized(); Z = X.cross(Y) * (-1 if s == 'r' else 1)      # sale de la palma
    ahora = Matrix((X, X.cross(Z).normalized(), Z)).transposed()
    X2 = Vector(dedos).normalized(); Z2 = Vector(palma); Z2 = (Z2 - X2 * Z2.dot(X2)).normalized(); quiero = Matrix((X2, X2.cross(Z2).normalized(), Z2)).transposed()
    b.matrix = Matrix.Translation(o) @ (quiero @ ahora.transposed()).to_4x4() @ Matrix.Translation(-o) @ b.matrix; act()
    eje = X2.cross(Z2).normalized()
    for i, f in enumerate(('index', 'middle', 'ring', 'pinky')):
        if abre: girar(f'{f}_01_{s}', Z2, abre * (i - 1.5))
        for k in (1, 2, 3): girar(f'{f}_0{k}_{s}', eje, curva[k - 1] * (1 + .12 * i))
    if curva[0] > 50:      # puño: el pulgar cruza por delante de los dedos
        girar(f'thumb_01_{s}', X2, 55 * (1 if s == 'l' else -1)); girar(f'thumb_02_{s}', Z2, 40 * (1 if s == 'l' else -1)); girar(f'thumb_03_{s}', Z2, 30 * (1 if s == 'l' else -1))
    return codo


def pierna(s, tobillo):
    """Lleva el tobillo a su lugar con la rodilla hacia adelante, sin cambiar la inclinación del pie."""
    th, ca, fo = f'thigh_{s}', f'calf_{s}', f'foot_{s}'; pie = B[fo].matrix.to_3x3().normalized(); cad = B[th].matrix.translation.copy(); l1, l2 = largo(th, ca), largo(ca, fo)
    v = tobillo - cad; D = min(v.length, l1 + l2 - .0015); u = v.normalized(); a = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    polo = Vector((.12 if s == 'l' else -.12, -1, 0)); polo = (polo - u * polo.dot(u)).normalized()
    apuntar(th, ca, cad + u * a + polo * math.sqrt(max(l1 * l1 - a * a, 0))); apuntar(ca, fo, cad + u * D)
    m = pie.to_4x4(); m.translation = B[fo].matrix.translation; B[fo].matrix = m; act()


def pararse(ancho=.1, paso=.05, cadera=0.):
    """Piernas casi estiradas y pies cerca, en lugar de la postura de videojuego. paso: un pie más adelante; cadera: peso a un lado."""
    alto = arm.data.bones['foot_l'].head_local.z; H = largo('thigh_l', 'calf_l') + largo('calf_l', 'foot_l') + alto
    b = B['pelvis']; caida = b.matrix.translation.z - (B['thigh_l'].matrix.translation.z + B['thigh_r'].matrix.translation.z) / 2
    m = b.matrix.copy(); m.translation = Vector((cadera, 0, H - .014 + caida)); b.matrix = m; act()
    for s, k in (('l', 1), ('r', -1)): pierna(s, Vector((k * ancho, .01 - k * paso, alto)))


def sonreir(P, cuanto, puntos=None):
    """Sonrisa leve: sube las comisuras y apenas los cachetes. Se ubica a partir de los ojos.
    puntos: los vértices a mover, si no son los de la malla (por ejemplo, los de una forma)."""
    V = [v.co for v in P['Ojos'].data.vertices]; ojos = sum(V, Vector()) / len(V)
    for v in puntos or P['Cuerpo'].data.vertices:
        if v.co.y > ojos.y + .03: continue
        for lado in (-1, 1):
            for dx, dz, radio, mueve in ((.024, -.071, .011, (.0022, .0012, .0046)), (.036, -.045, .014, (.0010, -.0012, .0022))):
                d2 = (v.co.x - lado * dx) ** 2 + (v.co.z - ojos.z - dz) ** 2
                k = cuanto * math.exp(-d2 / (2 * radio ** 2)); v.co += Vector((lado * mueve[0], mueve[1], mueve[2])) * k


def grabar(nombre, cuadros, cada, posar):
    """Crea una acción nueva llamando a posar(cuadro) cada tantos cuadros."""
    a = bpy.data.actions.new(nombre); arm.animation_data.action = None; previo = {}; claves = []
    for k in range(0, cuadros + 1, cada):
        posar(k); claves.append((k, {b.name: (b.rotation_quaternion.copy(), b.location.copy()) for b in B}))
    arm.animation_data.action = a
    for k, pose in claves:
        for n, (q, l) in pose.items():
            if n in previo and previo[n].dot(q) < 0: q.negate()
            previo[n] = q; B[n].rotation_quaternion = q; B[n].location = l
            B[n].keyframe_insert('rotation_quaternion', frame=k); B[n].keyframe_insert('location', frame=k)
    return a
