# Malvinas

Juego narrativo en primera persona sobre un conscripto ficticio de La Plata: prólogo 1976-1982 y batalla de Monte Longdon.
Hecho en **Godot 4.8** (GDScript, Forward+), para Windows de 64 bits.

## Qué hay
**Capítulo uno, completo.** La Plata, madrugada del 24 de marzo de 1976. Martín, de 13 años, se despierta con la radio de fondo, va a la cocina, escucha el Comunicado N.º 1, habla con sus padres y mira por la ventana. Pasa un camión militar y todo termina en negro: 1977.

**Capítulo dos, "1977", completo.** Una tarde, Martín charla con Laura en la vereda y les sacan una foto. Esa noche se corta la luz y él mira por la persiana. A la mañana, la mamá de Laura pregunta si escucharon algo, y lo que Martín contesta queda guardado para más adelante.

**Capítulo tres, "1978", completo.** 25 de junio de 1978, la final del Mundial. Martín, de 15 años, sostiene la antena de la tele para que su papá vea el partido. Después sale a festejar a la calle con todo el barrio. Entre la gente está Elvira, quieta, con la foto de Laura.

**Capítulo cuatro, "1981", etapas 1, 2 y 4.** Martín, de 18 años, hace la fila en el patio del cuartel con Beto y Ramón, llega Sosa y le toca el corte de pelo. En el espejo de la peluquería se le ve la cara por primera vez. De noche, en la cuadra, le lee una carta a Ramón y Beto ve la foto de Laura: lo que Martín contesta queda guardado. Aparte de la historia, desde el inicio, está la pista de entrenamiento: correr, agacharse, arrastrarse bajo el alambre y saltar. Ramón se cae, y ayudarlo o seguir queda guardado.

**La guerra, 1982.** El juego empieza acá: la arenga de noche, el sargento, y el camino al frente cargando un cajón. Después, Longdon: el frío en el pozo, el ataque británico con Beto, Ramón y Sosa al lado, la ametralladora MAG, la corrida a buscar munición y el rescate de Ramón. Tras los capítulos de 1976 a 1981, la historia vuelve a las islas: el pueblo, el pozo, el repliegue y el 14 de junio.

**Prueba: el soldado y sus armas.** Un campo de tiro aparte de la historia, para ver al soldado, con y sin mochila, con el FAL, la pistola y el L1A1 británico: moverse, apuntar, disparar, recargar y cambiar de arma. Las teclas están escritas en pantalla.

| Tecla | Acción |
|---|---|
| W A S D o flechas | Caminar |
| Mayúsculas | Correr, cuando la historia lo permite |
| Mouse | Mirar |
| E | Usar lo que tenés enfrente, hablar, adelantar una línea |
| 1, 2, 3 (o W y S, y después E) | Elegir una respuesta |
| F | Mirar lo que llevás en el inventario |
| Escape | Pausa |

En la pausa se puede apagar el balanceo de cámara. La elección queda guardada.

Los gráficos se cambian con **Ajustes** en el inicio, o con **Gráficos** en la pausa.

También anda con joystick: palancas, **A** para usar, **Y** para el inventario y **Start** para la pausa.

En la pista de entrenamiento y en el campo de tiro:

| Tecla | Acción |
|---|---|
| Ctrl o C | Agacharse |
| Z | Cuerpo a tierra |
| Espacio | Saltar |

En el campo de tiro:

| Tecla | Acción |
|---|---|
| Clic izquierdo / derecho | Disparar / apuntar |
| R | Recargar |
| 1, 2, 3 o la rueda | FAL, pistola, L1A1 |
| G | Golpe con el L1A1 |
| B | Tiro a tiro o ráfaga (FAL) |
| V | Cambiar de cámara |
| M | Ponerse o sacarse la mochila |

## Falta
- Todas las voces: la lista para grabar está en [docs/VOCES.md](docs/VOCES.md).
- La voz del locutor: por ahora la radio hace solo estática y el texto va en subtítulos.
- El diseño completo de la historia. Lo que hay está en [docs/DISENO.md](docs/DISENO.md).

## Para trabajar en el proyecto
- `escenas/inicio.tscn`: elegir capítulo. `escenas/capitulo_1.tscn` y `capitulo_2.tscn`: las escenas, con sus luces. `scripts/capitulo.gd`: lo que comparten. `scripts/interactuable.gd`: la base de todo lo que se usa con E (radio, ventana, personajes). `scripts/capitulo_1.gd`: el orden de la historia.
- `scripts/jugador.gd`: velocidad, aceleración, altura y balanceo, todo en constantes al principio. Para un piso con otro sonido, agregá un nodo `Piso` con su forma y su `pasos`.
- Campo de tiro: `scripts/tirador.gd` (movimiento, puntería y disparo), `arma.gd` (datos de cada arma), `soldado.gd` (el cuerpo visto de afuera), `efectos_tiro.gd` y `blanco.gd`.
- Los diálogos están en `datos/dialogos.csv` y `datos/dialogos_2.csv`. Cómo editarlos: [datos/LEEME.md](datos/LEEME.md).
- Los textos de la radio y su duración están en `datos/radio_comunicado_1.json`.
- Pruebas: `godot --headless --fixed-fps 60 --path . res://pruebas/probar.tscn` (y `probar_2`, `probar_2_noche`, `probar_2_manana`, `probar_3`, `probar_3_calle` `probar_4` y `probar_4_pista` para los otros capítulos, y `probar_tiro` para el campo de tiro)
- Capturas: `godot --path . res://pruebas/fotos.tscn -- <carpeta>`
- Video de una caminata: `godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video.tscn`
- Los modelos, texturas y sonidos se generan con los scripts de `herramientas/`. Si cambia la casa, hay que volver a correr `herramientas/hornear_luz.tscn`.
- Windows: `herramientas/exportar.sh` deja la carpeta y el zip en `exportado/`.

`unreal/` guarda la primera versión, en C++ para Unreal Engine 5.9. Nunca se compiló y ya no se usa.
Los créditos y licencias están en [docs/CREDITOS.md](docs/CREDITOS.md).
