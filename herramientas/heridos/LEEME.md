# Heridos con movimientos reales

1. Las capturas van en una carpeta (`CAPTURAS`, por defecto `/tmp/moc`): `sk/` con los esqueletos de https://huggingface.co/datasets/codepawl/cmu-mocap-glb (`skeleton/`), y `dm/20.h5` más el paquete `dm_control` abierto en `dm/w/`.
2. `python3 -I reposo.py` lee cómo descansa el esqueleto de las capturas.
3. `python3 -I escenas.py [x]` encadena los pedazos y deja `escenas.json` (con `x`, además dibuja cada escena en `h/`).
4. `godot --headless --path . -s res://herramientas/calzar_heridos.gd -- /tmp/moc/escenas.json` las pasa a nuestros soldados.

`palitos.py captura.glb segundos salida.png` dibuja una captura para elegir pedazos.
