"""Les devuelve la transparencia a las hojas y ramas escaneadas de Poly Haven, que vienen sobre negro: si no, cada hoja se ve con un cuadrado negro alrededor.
El color de las hojas se estira hacia afuera, para que de lejos no se oscurezcan con el fondo.
Uso: python3 recortar_matas.py <assets/escaneados>"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import distance_transform_edt

for nombre in ('matas_wild_rooibos_bush_diff_1k.png', 'matas_grass_medium_02_diff_1k.png'):
    r = Path(sys.argv[-1]) / nombre; c = np.asarray(Image.open(r).convert('RGB')); luz = c.max(2)
    hoja = luz > 14; firme = luz > 34; i = distance_transform_edt(~firme, return_distances=False, return_indices=True)
    color = np.where(firme[..., None], c, c[i[0], i[1]]); alfa = np.asarray(Image.fromarray((hoja * 255).astype('u1')).filter(ImageFilter.GaussianBlur(.7)))
    Image.fromarray(np.dstack([color, alfa])).save(r); print(nombre, 'tapado', round(float(hoja.mean()), 3))
