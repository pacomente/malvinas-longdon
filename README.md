# Malvinas

Juego narrativo en primera persona sobre un conscripto ficticio de La Plata: prólogo 1976-1982 y batalla de Monte Longdon.
Hecho en **Godot 4.8** (GDScript, Forward+), para Windows de 64 bits.

## Qué hay
**Capítulo uno: la cocina.** Madrugada del 24 de marzo de 1976, vista por un chico de 13 años. Podés caminar, mirar y encender la radio, que muestra el Comunicado N.º 1 en subtítulos. El padre y la madre escuchan sentados a la mesa.

| Tecla | Acción |
|---|---|
| W A S D o flechas | Caminar |
| Mouse | Mirar |
| E | Usar lo que tenés enfrente |
| Escape | Pausa |

También anda con joystick: palancas, **A** para usar y **Start** para la pausa.

## Falta
- La voz del locutor: por ahora la radio hace solo estática y el texto va en subtítulos.
- El diseño completo de la historia. Lo que hay está en [docs/DISENO.md](docs/DISENO.md).

## Para trabajar en el proyecto
- `escenas/cocina.tscn`: la escena, con sus luces. `scripts/interactuable.gd`: la base de todo objeto que se usa con E.
- Los textos de la radio y su duración están en `datos/radio_comunicado_1.json`.
- Pruebas: `godot --headless --fixed-fps 60 --path . res://pruebas/probar.tscn`
- Capturas: `godot --path . res://pruebas/fotos.tscn -- <carpeta>`
- Los modelos, texturas y sonidos se generan con los scripts de `herramientas/`. Si cambia la cocina, hay que volver a correr `herramientas/hornear_luz.tscn`.
- Windows: `godot --headless --path . --export-release Windows exportado/Malvinas/Malvinas.exe`

`unreal/` guarda la primera versión, en C++ para Unreal Engine 5.9. Nunca se compiló y ya no se usa.
Los créditos y licencias están en [CREDITOS.txt](CREDITOS.txt).
