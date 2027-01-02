"""Achica las texturas de un buque del autor (vienen de 8192 x 2048) para que el juego entre en el instalador.
Uso: python -I preparar_buque.py <Buque_Animado.glb> <salida.glb>"""
import io, json, struct, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None

LADO = {'Casco_BaseColor': 4096, 'Casco_Normal_GL': 2048, 'Casco_ORM': 2048, 'Gris_BaseColor': 1024, 'Cubierta_BaseColor': 1024}

with open(sys.argv[1], 'rb') as f:
    f.read(12)
    n, _ = struct.unpack('<II', f.read(8)); j = json.loads(f.read(n))
    n, _ = struct.unpack('<II', f.read(8)); datos = f.read(n)
trozos = []
for v in j['bufferViews']:
    a = v.get('byteOffset', 0); trozos.append(datos[a:a + v['byteLength']])
for i in j['images']:
    foto = Image.open(io.BytesIO(trozos[i['bufferView']])).convert('RGB')
    lado = next((v for k, v in LADO.items() if i['name'].endswith(k)), 512)
    if foto.width > lado: foto = foto.resize((lado, max(1, foto.height * lado // foto.width)), Image.LANCZOS)
    s = io.BytesIO(); foto.save(s, 'JPEG', quality=93, subsampling=0)
    trozos[i['bufferView']] = s.getvalue(); i['mimeType'] = 'image/jpeg'
junto = bytearray()
for v, t in zip(j['bufferViews'], trozos):
    junto += b'\0' * (-len(junto) % 4); v['byteOffset'] = len(junto); v['byteLength'] = len(t); junto += t
junto += b'\0' * (-len(junto) % 4); j['buffers'] = [{'byteLength': len(junto)}]
texto = json.dumps(j, separators=(',', ':')).encode(); texto += b' ' * (-len(texto) % 4)
with open(sys.argv[2], 'wb') as f:
    f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(texto) + len(junto)) + struct.pack('<II', len(texto), 0x4E4F534A) + texto + struct.pack('<II', len(junto), 0x004E4942) + junto)
