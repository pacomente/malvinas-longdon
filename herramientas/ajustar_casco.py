"""Acomoda el casco sobre la cabeza en los modelos de soldados. Va después de gente_real.py.

El casco venía hecho para la cara vieja: el pelo lo atravesaba y la cinta se metía
en la mejilla. Mete el pelo adentro, apoya la cinta sobre la piel y pega al casco
las tiras de arpillera que quedaron en el aire. Solo mueve vértices.

    python3 herramientas/ajustar_casco.py [--mirar] assets/modelos/beto_pozo.glb ...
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


def salida(centro, d, tri, cual=np.max):
    """A qué distancia del centro está la malla en cada dirección (0 si no la toca). Con np.min, la capa de adentro."""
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
            lejos[i] = cual(r[toca])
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
    cara = ver(j, datos, piel["attributes"]["POSITION"])
    centro = np.linalg.inv(atada)[:3, 3] + [0, 0.053, 0.008]

    def partes(material):
        """Cada malla de ese material: posiciones, triángulos y cómo llevarla a la medida del equipo."""
        for nombre in ("Casco", "Equipo"):
            for pr in j["meshes"][nodos[nombre]["mesh"]]["primitives"] if nombre in nodos else []:
                if j["materials"][pr["material"]]["name"].startswith(material):
                    yield ver(j, datos, pr["attributes"]["POSITION"]), ver(j, datos, pr["indices"]).reshape(-1, 3), pr, np.linalg.inv(atada) @ cabeza(nodos[nombre])[1]

    def cerrar(acceso, pos):
        a = j["accessors"][acceso]
        a["min"], a["max"] = [[round(float(x), 6) for x in f(0)] for f in (pos.min, pos.max)]

    # El pelo, adentro del casco
    casco = np.concatenate([(p @ t[:3, :3].T + t[:3, 3])[i] for p, i, _, t in partes("casco")])
    alto = centro + [0, 0.080, -0.045]
    d = cara @ pasa[:3, :3].T + pasa[:3, 3] - alto
    r = np.linalg.norm(d, axis=1)
    tope = salida(alto, d / r[:, None], casco, np.min)
    sale = (tope > 0) & (r > tope - 0.004)
    print(ruta, int(sale.sum()), "vértices de pelo afuera, hasta", round(float((r - tope)[sale].max(initial=0)) * 1000, 1), "mm")
    if not mirar:
        cara[sale] = (alto + d[sale] / r[sale, None] * (tope[sale, None] - 0.004) - pasa[:3, 3]) @ np.linalg.inv(pasa[:3, :3]).T
        cerrar(piel["attributes"]["POSITION"], cara)
    # Las tiras de arpillera, pegadas al casco: cada una se corre entera
    for pos, ind, pr, t in partes("arpillera"):
        q = pos @ t[:3, :3].T + t[:3, 3]
        # Los vértices repetidos en el mismo lugar son de la misma tira
        _, junto = np.unique(np.round(q, 5), axis=0, return_inverse=True)
        junto = junto.reshape(-1)
        while True:
            menor = np.full(len(q), len(q))
            np.minimum.at(menor, ind.reshape(-1), junto[ind].min(1).repeat(3))
            por = np.full(junto.max() + 1, len(q))
            np.minimum.at(por, junto, np.minimum(menor, junto))
            nuevo = por[junto]
            if (nuevo == junto).all():
                break
            junto = nuevo
        d = q - alto
        r = np.linalg.norm(d, axis=1)
        aire = r - salida(alto, d / r[:, None], casco)
        aire[aire > r - 0.001] = np.nan
        tiras = 0
        for k in np.unique(junto):
            suya = junto == k
            if np.isnan(aire[suya]).all():
                continue
            falta = np.nanmin(aire[suya]) - 0.0005
            if falta > 0.002:
                tiras += 1
                if not mirar:
                    m = d[suya].mean(0)
                    pos[suya] -= (m / np.linalg.norm(m) * falta) @ np.linalg.inv(t[:3, :3]).T
        print(ruta, tiras, "tiras de arpillera en el aire")
        cerrar(pr["attributes"]["POSITION"], pos)
    v = cara @ pasa[:3, :3].T + pasa[:3, 3]
    tri = v[ver(j, datos, piel["indices"]).reshape(-1, 3)]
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
            cerrar(at["POSITION"], pos)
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
