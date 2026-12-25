extends Node
## Recorre la sala de sonidos para filmarla.  godot --path . --write-movie x.avi --fixed-fps 30 res://pruebas/video_sonidos.tscn

const PASOS: Array[Array] = [
	["", 2.0], ["FAL a 5 m", 1.0], ["FAL a 5 m", 1.0], ["FAL a 5 m", 2.2], ["FAL a 100 m", 2.2], ["FAL a 200 m (lejos)", 3.5], ["MAG: ráfaga de 12", 3.5],
	["Explosión a 680 m (tarda 2 s)", 7.5], ["Tiro que pasa a 1 m", 1.2], ["Tiro que pasa a 1 m", 1.8], ["Batalla a lo lejos", 6.0], ["Explosión a 14 m", 8.0], ["Bengala (prende a los 2,2 s)", 10.0],
]


func _ready() -> void:
	var sala: SalaDeSonidos = (load("res://escenas/sala_de_sonidos.tscn") as PackedScene).instantiate()
	add_child(sala)
	var reloj := 0.0
	for paso in PASOS:
		for boton: Button in sala.find_children("*", "Button", true, false):
			if boton.text == paso[0]:
				boton.grab_focus()
				if boton.toggle_mode:
					boton.button_pressed = true
				else:
					boton.pressed.emit()
				print("%.2f %s" % [reloj, boton.text])
		reloj += paso[1]
		await get_tree().create_timer(paso[1]).timeout
	get_tree().quit()
