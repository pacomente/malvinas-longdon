# Malvinas

Juego narrativo en primera persona sobre un conscripto ficticio de La Plata: prólogo 1976-1982 y batalla de Monte Longdon.
Hecho en **Godot 4.8** (GDScript, Forward+), para Windows de 64 bits.

## Qué hay
**Capítulo uno, completo.** La Plata, madrugada del 24 de marzo de 1976. Martín, de 13 años, se despierta con la radio de fondo, va a la cocina, escucha el Comunicado N.º 1, habla con sus padres y mira por la ventana. Pasa un camión militar y todo termina en negro: 1977.

| Tecla | Acción |
|---|---|
| W A S D o flechas | Caminar |
| Mouse | Mirar |
| E | Usar lo que tenés enfrente, hablar, adelantar una línea |
| 1, 2, 3 (o W y S, y después E) | Elegir una respuesta |
| Escape | Pausa |

En la pausa se puede apagar el balanceo de cámara. La elección queda guardada.

También anda con joystick: palancas, **A** para usar y **Start** para la pausa.

## Falta
- La voz del locutor: por ahora la radio hace solo estática y el texto va en subtítulos.
- El camión definitivo: por ahora es un cubo con faros.
- El diseño completo de la historia. Lo que hay está en [docs/DISENO.md](docs/DISENO.md).

## Para trabajar en el proyecto
- `escenas/capitulo_1.tscn`: la escena, con sus luces. `scripts/interactuable.gd`: la base de todo lo que se usa con E (radio, ventana, personajes). `scripts/capitulo_1.gd`: el orden de la historia.
- `scripts/jugador.gd`: velocidad, aceleración, altura y balanceo, todo en constantes al principio. Para un piso con otro sonido, agregá un nodo `Piso` con su forma y su `pasos`.
- Los diálogos están en `datos/dialogos.csv`. Cómo editarlos: [datos/LEEME.md](datos/LEEME.md).
- Los textos de la radio y su duración están en `datos/radio_comunicado_1.json`.
- Pruebas: `godot --headless --fixed-fps 60 --path . res://pruebas/probar.tscn`
- Capturas: `godot --path . res://pruebas/fotos.tscn -- <carpeta>`
- Video de una caminata: `godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video.tscn`
- Los modelos, texturas y sonidos se generan con los scripts de `herramientas/`. Si cambia la casa, hay que volver a correr `herramientas/hornear_luz.tscn`.
- Windows: `herramientas/exportar.sh` deja la carpeta y el zip en `exportado/`.

`unreal/` guarda la primera versión, en C++ para Unreal Engine 5.9. Nunca se compiló y ya no se usa.
Los créditos y licencias están en [docs/CREDITOS.md](docs/CREDITOS.md).
