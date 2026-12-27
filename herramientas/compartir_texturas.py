"""Saca las texturas de adentro de los .glb y deja una sola copia de cada una en la carpeta comunes. Los personajes repiten las mismas telas, y así el juego pesa mucho menos.
Uso: python compartir_texturas.py <carpeta de modelos>. Correrlo después de generar un modelo y antes de importar. Los .glb que ya pasaron quedan igual."""
import glob, hashlib, json, os, re, struct, sys


def abrir(ruta):
    d = open(ruta, 'rb').read(); largo = struct.unpack('<I', d[12:16])[0]; return json.loads(d[20:20 + largo]), d[28 + largo:]


def guardar(ruta, j, datos):
    texto = json.dumps(j, separators=(',', ':')).encode(); texto += b' ' * (-len(texto) % 4); datos += b'\0' * (-len(datos) % 4)
    with open(ruta, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(texto) + len(datos)) + struct.pack('<I4s', len(texto), b'JSON') + texto + struct.pack('<I4s', len(datos), b'BIN\0') + datos)


def normales(j):
    return {j['textures'][m['normalTexture']['index']]['source'] for m in j.get('materials', []) if 'normalTexture' in m}


def compartir(ruta, comunes):
    """Devuelve los archivos que usa el modelo como mapa de normales."""
    j, datos = abrir(ruta); base = ruta[:-4]
    if not any('bufferView' in i for i in j.get('images', [])): return {os.path.basename(j['images'][k]['uri']) for k in normales(j)}
    fuera = set()
    for i in j['images']:
        if 'bufferView' not in i: continue
        k = i.pop('bufferView'); v = j['bufferViews'][k]; b = datos[v.get('byteOffset', 0):][:v['byteLength']]; fuera.add(k)
        ext = '.png' if i.pop('mimeType') == 'image/png' else '.jpg'; nombre = re.sub(r'\W+', '_', i.get('name', 'textura')); archivo = f'{nombre}_{hashlib.md5(b).hexdigest()[:8]}{ext}'
        ya = glob.glob(f'{comunes}/*_{hashlib.md5(b).hexdigest()[:8]}{ext}'); archivo = os.path.basename(ya[0]) if ya else archivo; i['uri'] = f'comunes/{archivo}'
        if not ya: open(f'{comunes}/{archivo}', 'wb').write(b)
        # Las copias que Godot había sacado de este modelo
        for vieja in (f'{base}_{i.get("name")}{ext}',):
            for f in (vieja, vieja + '.import'):
                if os.path.exists(f): os.remove(f)
    # El resto de los datos, sin los huecos de las imágenes
    nuevo = bytearray(); lugar = {}; vistas = []
    for k, v in enumerate(j['bufferViews']):
        if k in fuera: continue
        nuevo += b'\0' * (-len(nuevo) % 4); b = datos[v.get('byteOffset', 0):][:v['byteLength']]; lugar[k] = len(vistas); vistas.append({**v, 'byteOffset': len(nuevo)}); nuevo += b
    def mover(x):
        if isinstance(x, dict):
            if 'bufferView' in x: x['bufferView'] = lugar[x['bufferView']]
            for y in x.values(): mover(y)
        elif isinstance(x, list):
            for y in x: mover(y)
    j['bufferViews'] = []; mover(j); j['bufferViews'] = vistas; j['buffers'] = [{'byteLength': len(nuevo)}]; guardar(ruta, j, bytes(nuevo))
    return {os.path.basename(j['images'][k]['uri']) for k in normales(j)}


# También se le puede dar un solo modelo
uno = sys.argv[1].endswith('.glb'); carpeta = os.path.dirname(sys.argv[1]) if uno else sys.argv[1]; comunes = f'{carpeta}/comunes'; os.makedirs(comunes, exist_ok=True); N = set()
for ruta in ([sys.argv[1]] if uno else sorted(glob.glob(f'{carpeta}/*.glb'))): N |= compartir(ruta, comunes)
# Comprimidas para la placa de video, con mipmaps y las normales marcadas como tales
for f in glob.glob(f'{comunes}/*.jpg') + glob.glob(f'{comunes}/*.png'):
    if os.path.exists(f + '.import'): continue
    open(f + '.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://{os.path.relpath(f)}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/normal_map={int(os.path.basename(f) in N)}\nmipmaps/generate=true\nmipmaps/limit=-1\ndetect_3d/compress_to=0\n')
print(len(glob.glob(f'{comunes}/*.import')), 'texturas,', len(N), 'de normales')
