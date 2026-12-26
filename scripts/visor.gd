class_name Visor
extends Control
## Muestra de cerca lo que hay en el inventario. Se abre y se cierra con F; con A y D se pasa de una cosa a otra.

signal abierto(si: bool)

## En falso no se puede abrir: durante escenas y charlas.
var permitido := false
var _cual := 0

@onready var _imagen: TextureRect = $Imagen
@onready var _nombre: Label = $Nombre
@onready var _ayuda: Label = $Ayuda


func _ready() -> void:
	hide()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_echo() or get_tree().paused:
		return
	if visible:
		if evento.is_action_pressed("inventario") or evento.is_action_pressed("pausa") or evento.is_action_pressed("interactuar"):
			cerrar()
		elif evento.is_action_pressed("derecha"):
			_mostrar(_cual + 1)
		elif evento.is_action_pressed("izquierda"):
			_mostrar(_cual - 1)
		else:
			return
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("inventario") and permitido and not Inventario.cosas.is_empty():
		abrir()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_mostrar(Inventario.cosas.size() - 1)
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	abierto.emit(true)


func cerrar() -> void:
	hide()
	abierto.emit(false)


func _mostrar(cual: int) -> void:
	_cual = posmod(cual, Inventario.cosas.size())
	var cosa := Inventario.cosas[_cual]
	_imagen.texture = cosa.imagen
	_nombre.text = cosa.nombre
	_ayuda.text = "F   Guardar" + ("        A / D   Ver otra cosa" if Inventario.cosas.size() > 1 else "")
