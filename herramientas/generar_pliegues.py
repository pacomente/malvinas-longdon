"""Normal de tela con pliegues, que se repite sin que se note el borde: arrugas grandes con la trama de la lona encima. La usan los uniformes y la mochila.
Uso: python generar_pliegues.py <carpeta de texturas>. Necesita lona_normal.jpg (generar_texturas.py)."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

T, S = sys.argv[-1], 1024; rng = np.random.default_rng(4)


def ruido(f):
    """Manchas de unas f vueltas por lado, que siguen del otro lado del borde."""
    F = np.fft.fftfreq(S) * S; X, Y = np.meshgrid(F, F); r = np.hypot(X, Y); n = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((S, S))) * np.exp(-((r - f) / (f * .45)) ** 2)))
    return n / n.std()


h = np.zeros((S, S))
for f, peso in ((5, 1.), (9, .55), (16, .22)): h += peso / f * 5 * np.clip(1 - np.abs(ruido(f)) * 1.3, 0, 1) ** 1.5 * np.clip(ruido(3) * .5 + .45, 0, 1)
h = gaussian_filter(h, 2.2, mode='wrap') * 9; gy, gx = [(np.roll(h, -1, e) - np.roll(h, 1, e)) / 2 for e in (0, 1)]
trama = np.tile(np.asarray(Image.open(f'{T}/lona_normal.jpg').convert('RGB').resize((S // 4, S // 4), Image.LANCZOS)).astype(float) / 127.5 - 1, (4, 4, 1))
n = np.dstack([-gx + trama[..., 0] * .6, gy + trama[..., 1] * .6, np.ones((S, S))]); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save(f'{T}/pliegues_normal.jpg', quality=94)
