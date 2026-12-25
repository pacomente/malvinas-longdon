extends Node
## Capturas de la pista de entrenamiento.  godot --path . res://pruebas/fotos_4_pista.tscn -- <carpeta> [nombres...]

## Nombre: metro de la pista, postura, metros de Ramón, resistencia.
const VISTAS := {
	"largada": [-1.3, Recluta.Postura.PARADO, 0.0, 1.0], "corriendo": [9.0, Recluta.Postura.PARADO, 13.0, 0.8],
	"barras": [20.8, Recluta.Postura.PARADO, 24.2, 0.6], "agachado": [23.2, Recluta.Postura.AGACHADO, 25.6, 0.55],
	"alambre": [30.8, Recluta.Postura.PARADO, 34.5, 0.5], "arrastrandose": [34.6, Recluta.Postura.TIERRA, 37.6, 0.42],
	"tronco": [43.0, Recluta.Postura.PARADO, 46.0, 0.25], "caida": [45.6, Recluta.Postura.PARADO, 46.6, 0.12],
	"llegada": [60.0, Recluta.Postura.PARADO, 61.0, 0.3], "costado": [36.0, Recluta.Postura.TIERRA, 40.0, 0.5], "general": [-1.3, Recluta.Postura.PARADO, 0.0, 1.0],
	"saltan": [45.0, Recluta.Postura.PARADO, 50.9, 0.3], "ayuda": [48.2, Recluta.Postura.PARADO, 46.6, 0.3],
}

var _pista: Capitulo4Pista
var _r: Recluta


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	seed(3)
	_pista = (load("res://escenas/capitulo_4_pista.tscn") as PackedScene).instantiate()
	add_child(_pista)
	_r = _pista.get_node("Jugador")
	var datos: Array = VISTAS[nombre]
	_pista._pantalla.sin_telon()
	_pista._pantalla.mostrar_titulo("")
	await _pasar(0.3)
	var metro: float = datos[0]
	if nombre not in ["largada", "general"]:
		_pista.paso = Capitulo4Pista.Paso.CORRER
		_r.libre = true
		_pista._sosa.global_position.z = -metro - 5.0
		for corredor in _pista._grupo:
			corredor.largar()
			corredor.recorrido = datos[2] + corredor.ventaja - 3.5
			corredor.ventaja -= 3.5 - (datos[2] - metro)
	_r.global_position = Vector3(0, 0.05, -metro)
	_r.ponerse(datos[1])
	_r.resistencia = datos[3]
	await _pasar(0.55)
	if nombre in ["caida", "ayuda"]:
		await _pasar(1.4)
		_r.mirar(Vector2(-0.35, 0.35))
		if nombre == "ayuda":
			_r.rotation.y = -1.9
			_pista._ramon.levantarse()
			await _pasar(1.2)
		await _pasar(0.1)
	elif nombre in ["costado", "general"]:
		var c: Camera3D = _pista.get_node("CamaraGuion")
		c.look_at_from_position(Vector3(-5.5, 1.5, -metro - 2.0) if nombre == "costado" else Vector3(-9, 7, 6), Vector3(0, 0.3, -metro - 3.0) if nombre == "costado" else Vector3(0.5, 0, -22))
		c.make_current()
	await _pasar(0.1)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	_pista.free()


func _pasar(segundos: float) -> void:
	for i in maxi(1, int(segundos * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame
