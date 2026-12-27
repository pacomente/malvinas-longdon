"""Apoya la cinta del casco sobre la cara en los modelos de soldados.

La cinta venía hecha para la cara vieja y se metía en la mejilla. Mueve solo los
vértices que quedaron adentro o al ras; el archivo no cambia de tamaño.

    python3 herramientas/ajustar_barbijo.py [--mirar] assets/modelos/beto_pozo.glb ...
"""
import json
import struct
import sys

import numpy as np

TIPOS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
ANCHOS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ver(j, datos, cual):
    """El acceso como matriz, compartiendo memoria con el archivo."""
    a = j["accessors"][cual]
    v = j["bufferViews"][a["bufferView"]]
    tipo = np.dtype(TIPOS[a["componentType"]])
    n = ANCHOS[a["type"]]
    return np.ndarray((a["count"], n), tipo, datos, v.get("byteOffset", 0) + a.get("byteOffset", 0),
                      (v.get("byteStride", tipo.itemsize * n), tipo.itemsize))


def salida(centro, d, tri):
    """Hasta dónde llega la piel desde el centro en cada dirección (0 si no la toca)."""
    a, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    lejos = np.zeros(len(d))
    for i, dd in enumerate(d):
        p = np.cross(dd, e2)
        det = (e1 * p).sum(1)
        det = np.where(abs(det) < 1e-12, 1e-12, det)
        t = centro - a
        u = (t * p).sum(1) / det
        q = np.cross(t, e1)
        w = (q @ dd) / det
        r = (e2 * q).sum(1) / det
        toca = (u >= 0) & (w >= 0) & (u + w <= 1) & (r > 0)
        if toca.any():
            lejos[i] = r[toca].max()
    return lejos


def ajustar(ruta, mirar):
    crudo = bytearray(open(ruta, "rb").read())
    largo = struct.unpack_from("<I", crudo, 12)[0]
    j = json.loads(crudo[20:20 + largo])
    datos = memoryview(crudo)[28 + largo:]
    nodos = {n.get("name"): n for n in j["nodes"] if "mesh" in n and "skin" in n}
    if "Cara" not in nodos or "Equipo" not in nodos:
        return print(ruta, "sin cara o sin equipo")

    def cabeza(nodo):
        s = j["skins"][nodo["skin"]]
        k = [j["nodes"][h].get("name") for h in s["joints"]].index("head")
        return k, ver(j, datos, s["inverseBindMatrices"])[k].reshape(4, 4).T

    piel = j["meshes"][nodos["Cara"]["mesh"]]["primitives"][0]
    _, atada_cara = cabeza(nodos["Cara"])
    hueso, atada = cabeza(nodos["Equipo"])
    pasa = np.linalg.inv(atada) @ atada_cara
    v = ver(j, datos, piel["attributes"]["POSITION"]) @ pasa[:3, :3].T + pasa[:3, 3]
    tri = v[ver(j, datos, piel["indices"]).reshape(-1, 3)]
    centro = np.linalg.inv(atada)[:3, 3] + [0, 0.053, 0.008]
    hechos = set()
    for pr in j["meshes"][nodos["Equipo"]["mesh"]]["primitives"]:
        if "lona" not in j["materials"][pr["material"]]["name"] or pr["attributes"]["POSITION"] in hechos:
            continue
        hechos.add(pr["attributes"]["POSITION"])
        at = pr["attributes"]
        pos = ver(j, datos, at["POSITION"])
        suyos = np.where(((ver(j, datos, at["JOINTS_0"]) == hueso) * ver(j, datos, at["WEIGHTS_0"])).sum(1) > 0.9)[0]
        if not len(suyos):
            continue
        d = pos[suyos] - centro
        r = np.linalg.norm(d, axis=1)
        d /= r[:, None]
        lejos = salida(centro, d, tri)
        afuera = (ver(j, datos, at["NORMAL"])[suyos] * d).sum(1) > 0
        menton = np.clip((-d[:, 1] - 0.45) / 0.40, 0, 1)
        pide = np.where(lejos > 0, lejos + np.where(afuera, 0.0045, 0.0025) + 0.005 * menton * menton * (3 - 2 * menton), 0)
        print(ruta, len(suyos), "vértices de cinta;", int((r < lejos).sum()), "metidos, hasta",
              round(float((lejos - r).max()) * 1000, 1), "mm")
        if not mirar:
            pos[suyos] = centro + d * np.maximum(r, pide)[:, None]
            a = j["accessors"][at["POSITION"]]
            a["min"], a["max"] = [[round(float(x), 6) for x in f(0)] for f in (pos.min, pos.max)]
    if mirar:
        return
    texto = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    cuerpo = bytes(crudo[20 + largo:])
    with open(ruta, "wb") as f:
        f.write(struct.pack("<4sIIII", b"glTF", 2, 20 + len(texto) + len(cuerpo), len(texto), 0x4E4F534A) + texto + cuerpo)


if __name__ == "__main__":
    for r in [x for x in sys.argv[1:] if x != "--mirar"]:
        ajustar(r, "--mirar" in sys.argv)
