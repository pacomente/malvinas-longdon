extends Control
## Pantalla de inicio: elegir el capítulo.

var _cargando := false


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
	($Botones/Quedan as Button).pressed.connect(_abrir.bind("res://escenas/los_que_quedan.tscn"))
	($Botones/NocheCambia as Button).pressed.connect(_abrir.bind("res://escenas/la_noche_cambia.tscn"))
	($Botones/ElAtaque as Button).pressed.connect(_abrir.bind("res://escenas/el_ataque.tscn"))
	($Botones/LaDefensa as Button).pressed.connect(_abrir.bind("res://escenas/la_defensa.tscn"))
	($Botones/LaDecision as Button).pressed.connect(_abrir.bind("res://escenas/la_decision.tscn"))
	($Botones/ElAmanecer as Button).pressed.connect(_abrir.bind("res://escenas/el_amanecer.tscn"))
	($Botones/Distancia as Button).pressed.connect(_abrir.bind("res://escenas/despues_de_la_batalla.tscn"))
	($Botones/Cielo as Button).pressed.connect(_abrir.bind("res://escenas/el_cielo_en_guerra.tscn"))
	($Botones/Atlantico as Button).pressed.connect(_abrir.bind("res://escenas/el_atlantico_sur.tscn"))
	($Botones/SanCarlos as Button).pressed.connect(_abrir.bind("res://escenas/san_carlos.tscn"))
	($Botones/LosCompaneros as Button).pressed.connect(_abrir.bind("res://escenas/los_companeros.tscn"))
	($Botones/Repliegue as Button).pressed.connect(_abrir.bind("res://escenas/repliegue.tscn"))
	($Botones/Final as Button).pressed.connect(_abrir.bind("res://escenas/final_pueblo.tscn"))
	($Botones/Entrenamiento as Button).pressed.connect(_abrir.bind("res://escenas/capitulo_4_pista.tscn"))
	($Botones/CampoDeTiro as Button).pressed.connect(_abrir.bind("res://escenas/campo_de_tiro.tscn"))
	($Abajo/Ajustes as Button).pressed.connect(_abrir_ajustes)
	($Abajo/Salir as Button).pressed.connect(get_tree().quit)
	($Ajustes as Ajustes).cerrado.connect(_al_cerrar_ajustes)
	($Historia as Button).grab_focus()


func _abrir_ajustes() -> void:
	_ver_menu(false)
	($Ajustes as Ajustes).abrir()


func _al_cerrar_ajustes() -> void:
	_ver_menu(true)
	($Abajo/Ajustes as Button).grab_focus()


func _ver_menu(si: bool) -> void:
	for parte: Control in [$Titulo, $Historia, $Botones, $Abajo]:
		parte.visible = si


func _abrir(escena: String) -> void:
	if _cargando:
		return
	var estado := $Cargando as Label
	if not ResourceLoader.exists(escena, "PackedScene"):
		estado.text = "No se encontró la escena seleccionada."
		estado.show()
		push_error("Inicio: no existe la escena '%s'." % escena)
		return

	_cargando = true
	_bloquear_botones(true)
	estado.text = "Cargando..."
	estado.show()
	# Con uno solo la carga empieza antes de que "Cargando..." llegue a dibujarse
	await get_tree().process_frame
	await get_tree().process_frame
	var resultado := get_tree().change_scene_to_file(escena)
	if resultado != OK:
		_cargando = false
		_bloquear_botones(false)
		estado.text = "No se pudo abrir el capítulo. Elegí otra vez."
		push_error("Inicio: falló la carga de '%s' (código %d)." % [escena, resultado])


func _bloquear_botones(bloquear: bool) -> void:
	for boton: Button in $Botones.get_children() + $Abajo.get_children() + [$Historia]:
		boton.disabled = bloquear
