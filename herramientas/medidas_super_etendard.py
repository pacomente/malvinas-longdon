"""Las medidas del Super Étendard, para el modelo y para el dibujo de las chapas.
Tomadas del plano de tres vistas de Wikimedia Commons y de la foto del 3-A-204 de la Armada (ver docs/CREDITOS.md).
X = adelante, desde el medio del avión; Z = arriba; la panza está en -0,80. Largo 14,31 m; envergadura 9,60 m."""
ALA_Z = lambda y: -.22 - (y - .9) * .0615
# Al costado, borde de adelante, borde de atrás. El escalón del borde de ataque está a los 3,1 m
ALA = [(.55, 1.86, -2.05), (.945, 1.41, -2.30), (2.0, .20, -2.99), (3.07, -1.02, -3.69), (3.11, -.91, -3.71), (3.8, -1.69, -4.16), (4.45, -2.42, -4.59), (4.65, -2.68, -4.70), (4.74, -2.95, -4.72), (4.80, -3.40, -4.58)]
COLA_Z = .93
COLA = [(.03, -4.10, -5.93), (.72, -4.76, -6.42), (1.60, -5.88, -7.05), (1.72, -6.06, -7.13), (1.80, -6.35, -7.15), (1.83, -6.65, -7.02)]
# Alto, borde de adelante, borde de atrás
DERIVA = [(.38, -1.72, -5.72), (.60, -2.15, -5.85), (1.03, -3.00, -6.08), (1.50, -3.94, -6.31), (1.90, -4.74, -6.50), (2.30, -5.57, -6.70)]
PUNTA_DERIVA = [(2.30, -5.57, -6.70), (2.40, -5.80, -6.75), (2.47, -6.05, -6.79), (2.50, -6.35, -6.76)]
TIMON = .74


def borde(tabla, y, u):
    """El punto a esa altura o distancia del costado, con u = 0 adelante y 1 atrás."""
    y = min(max(y, tabla[0][0]), tabla[-1][0])
    for p, q in zip(tabla, tabla[1:]):
        if y <= q[0]:
            t = (y - p[0]) / (q[0] - p[0]); a, b = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t
            return a + (b - a) * u
