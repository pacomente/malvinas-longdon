# Diseño

> **Falta el diseño completo.** Hasta ahora llegaron solo la idea general, dos descripciones de imagen, un boceto y dos imágenes de referencia. Acá está eso, sin agregados.

## Idea general
Juego narrativo en primera persona, sobre un conscripto ficticio de La Plata: prólogo 1976-1982 y batalla de Monte Longdon.

El juego se hace en Godot 4.8 (antes iba a ser en Unreal).

## Referencias visuales

### Trinchera en Monte Longdon
Captura de videojuego en primera persona, estilo Unreal Engine 5 realista, formato 16:9. Noche del 11 de junio de 1982, Monte Longdon, Islas Malvinas. Manos con guantes de lana gastados sostienen un fusil FAL desde una trinchera embarrada. Monte rocoso, turba y pasto mojado, niebla y llovizna. Una bengala blanca ilumina el cielo, trazadoras a lo lejos. Al lado, un conscripto argentino ficticio de 19 años, con casco y campera verde oliva, mira hacia la oscuridad. Sobrio, tenso, cinematográfico. Sin sangre, texto ni interfaz.

Objetivo visual (imagen de referencia, no es una captura del juego):

![Objetivo visual de la trinchera](referencias/objetivo_visual_monte_longdon.png)

Boceto:

![Boceto de la trinchera](referencias/boceto_monte_longdon.png)

### Capítulo uno: cocina en La Plata
Captura de videojuego narrativo en primera persona, estilo Unreal Engine 5 realista, formato 16:9. Madrugada del 24 de marzo de 1976, cocina de una casa trabajadora en La Plata, Argentina, vista desde la puerta a la altura de un chico de 13 años. Radio antigua encendida sobre un mantel de hule, mate y pava. Padre y madre ficticios, con ropa de los 70, escuchan en silencio, preocupados. Luz azul por la persiana entreabierta, lámpara cálida, azulejos viejos. Íntimo, tenso, cinematográfico. Sin texto ni interfaz.

Objetivo visual (imagen de referencia, no es una captura del juego):

![Objetivo visual de la cocina](referencias/objetivo_visual_cocina.png)

#### Secuencia
1. Martín, de 13 años, se despierta en su pieza. Se escucha la radio de fondo.
2. Objetivo: "Andá a la cocina".
3. Se acerca a la radio y escucha el comunicado.
4. Se habilita la charla con mamá y papá.
5. Objetivo: "Mirá por la ventana".
6. Pasa un camión militar, fundido a negro y texto "1977".

#### Diálogo
- **Mamá:** Volvé a la cama, Martín. Hoy no hay escuela.
- **Martín (elige):** "¿Qué pasó?" / "¿Quién habla en la radio?" / (quedarse callado)
- **Papá:** Los militares. Tomaron el gobierno.
- **Mamá:** Bajá la voz, que se escucha todo.
- **Papá:** Escuchame bien: de lo que se habla en esta casa, afuera ni una palabra.

Agregado al programarlo, no estaba en el diseño: entre los pasos 3 y 5 aparece el objetivo "Hablá con mamá o papá".

## Mejoras del capítulo uno
Pedidas el 24 de diciembre de 2026. Van en cinco etapas, una por vez; cada una se prueba antes de seguir. El capítulo dos no empieza hasta terminar estas. Objetivo general: 60 FPS.

1. **Movimiento:** caminar con aceleración suave, balanceo leve de cámara (se puede desactivar), pasos según el piso, altura de un chico de 13 años.
2. **Voces:** cada línea de la tabla tiene audio y subtítulo sincronizados. Si falta el audio, el subtítulo dura según el largo del texto. La radio suena desde su lugar, con filtro de parlante viejo y estática. Lista de líneas a grabar, con nombre de archivo y emoción.
3. **Animaciones:** mamá parada y papá sentado, con respiración, gestos al hablar y mirada que sigue a Martín. Estados: quieto, hablando, escuchando. Explicar cómo importar y adaptar animaciones de Mixamo.
4. **Camión:** Unimog 416 verde oliva con caja de lona, sin inventar insignias. Pasa despacio de noche siguiendo una curva, con ruedas que giran, faros que entran por la persiana, motor que se acerca y se aleja y un leve temblor de vidrios. Modelo provisorio fácil de reemplazar.
5. **Ambiente:** madrugada, luz cálida en la cocina y azul afuera, polvo en el aire, reloj, perro lejano. Menú de pausa, volumen y tamaño de subtítulos.

**Radio:** a las 3:21 suena una marcha militar y la interrumpe un locutor. Texto propio, inspirado en los hechos:

> Se comunica a la población que, desde esta madrugada, el país se encuentra bajo el control de las Fuerzas Armadas. Se recomienda permanecer en los hogares y acatar las disposiciones de la autoridad militar.

Reemplaza al Comunicado N.º 1 en la etapa 2.

**Reglas:** no usar voces clonadas de personas reales. Anotar cada recurso externo y su licencia en [CREDITOS.md](CREDITOS.md).
