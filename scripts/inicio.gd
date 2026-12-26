extends Control
## Pantalla de inicio: elegir el capítulo.

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	($Historia as Button).pressed.connect(_abrir.bind("res://escenas/primera_parte.tscn"))
	($Botones/Longdon as Button).pressed.connect(_abrir.bind("res://escenas/longdon.tscn"))
	($Botones/Capitulo1 as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_1.tscn"))
	($Botones/Capitulo2 as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_2.tscn"))
	($Botones/Capitulo3 as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_3.tscn"))
	($Botones/Capitulo4 as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_4.tscn"))
	($Botones/Noche as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_4_noche.tscn"))
	($Botones/Pueblo as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_7_pueblo.tscn"))
	($Botones/Pozo as Button).pressed.connect(_abrir.bind("res://escenas/pozo.tscn"))
	($Botones/Contraataque as Button).pressed.connect(_abrir.bind("res://escenas/contraataque.tscn"))
	($Botones/Repliegue as Button).pressed.connect(_abrir.bind("res://escenas/repliegue.tscn"))
	($Botones/Final as Button).pressed.connect(_abrir.bind("res://escenas/final_pueblo.tscn"))
	($Botones/Entrenamiento as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_4_pista.tscn"))
	($Botones/CampoDeTiro as Button).pressed.connect(_abrir.bind("res://escenas/campo_de_tiro.tscn"))
	($Botones/Salir as Button).pressed.connect(get_tree().quit)
	($Historia as Button).grab_focus()


func _abrir(escena: String) -> void:
	for boton: Button in $Botones.get_children() + [$Historia]:
		boton.disabled = true
	($Cargando as Label).show()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(escena)
