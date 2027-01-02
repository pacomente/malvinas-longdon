extends Control
## Pantalla de inicio: elegir el capítulo.

const ENTRA_EN := "res://escenas/%s.tscn"
const COLOR_PARTE := Color(1.0, 0.82, 0.5)

## Las columnas del menú, en el orden en que se juega la historia: cada parte, con sus escenas y el nombre de cada una.
## Es el mismo orden en que una escena pasa a la otra; probar_inicio lo comprueba. Las que no están en esta versión del juego no aparecen.
const COLUMNAS: Array[Array] = [
	[
		["La guerra, 1982", [["primera_parte", "Rumbo al frente"], ["longdon", "Longdon"]]],
		["La Plata, seis años antes", [["capitulo_1", "1976: la madrugada"], ["capitulo_2", "1977: la tarde"], ["capitulo_2_noche", "1977: la noche"], ["capitulo_2_manana", "1977: la mañana"],
			["capitulo_3", "1978: el partido"], ["capitulo_3_calle", "1978: el festejo"], ["capitulo_3_vuelta", "1978: la vuelta"]]],
	],
	[
		["El cuartel, 1981", [["capitulo_4", "La llegada"], ["capitulo_4_noche", "La noche"]]],
		["Malvinas, abril de 1982", [["capitulo_7_pueblo", "El pueblo"], ["pozo", "El pozo"]]],
	],
	[
		["Los que quedan", [["los_que_quedan", "Los cuatro"], ["la_noche_cambia", "La noche cambia"], ["el_ataque", "El ataque"], ["la_defensa", "La defensa"],
			["los_companeros", "Los compañeros"], ["la_decision", "La decisión"], ["el_amanecer", "El amanecer"]]],
	],
	[
		["La distancia de casa", [["despues_de_la_batalla", "Después de la batalla"], ["el_cielo_en_guerra", "El cielo en guerra"], ["el_atlantico_sur", "El Atlántico Sur"], ["san_carlos", "San Carlos"], ["la_radio", "La radio"]]],
		["El final", [["repliegue", "El repliegue"], ["final_pueblo", "14 de junio"]]],
	],
]
## Fuera de la historia: van abajo de la segunda columna, sin número.
const PRACTICA: Array = ["Práctica, aparte de la historia", [["capitulo_4_pista", "El entrenamiento"], ["campo_de_tiro", "El soldado y sus armas"]]]
const COLUMNA_PRACTICA := 1

## Los botones de la historia, en orden, y los de práctica.
var historia: Array[Button] = []
var practica: Array[Button] = []
var _cargando := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in COLUMNAS.size():
		var columna := VBoxContainer.new()
		columna.size_flags_horizontal = SIZE_EXPAND_FILL
		columna.add_theme_constant_override("separation", 8)
		$Botones.add_child(columna)
		for parte: Array in COLUMNAS[i]:
			_poner_parte(columna, parte, historia, true)
		if i == COLUMNA_PRACTICA:
			_poner_parte(columna, PRACTICA, practica, false)
	($Historia as Button).pressed.connect(_abrir.bind(ENTRA_EN % COLUMNAS[0][0][1][0][0]))
	($Abajo/Ajustes as Button).pressed.connect(_abrir_ajustes)
	($Abajo/Salir as Button).pressed.connect(get_tree().quit)
	($Ajustes as Ajustes).cerrado.connect(_al_cerrar_ajustes)
	($Historia as Button).grab_focus()


func _poner_parte(columna: VBoxContainer, parte: Array, van: Array[Button], con_numero: bool) -> void:
	if columna.get_child_count() > 0:
		var aire := Control.new()
		aire.custom_minimum_size.y = 14.0
		columna.add_child(aire)
	var titulo := Label.new()
	titulo.text = parte[0]
	titulo.add_theme_color_override("font_color", COLOR_PARTE)
	columna.add_child(titulo)
	for escena: Array in parte[1]:
		var ruta: String = ENTRA_EN % escena[0]
		if not ResourceLoader.exists(ruta, "PackedScene"):
			continue
		var boton := Button.new()
		boton.name = escena[0]
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.text = "  %d.  %s" % [van.size() + 1, escena[1]] if con_numero else "  " + String(escena[1])
		boton.pressed.connect(_abrir.bind(ruta))
		columna.add_child(boton)
		van.append(boton)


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
	for boton: Button in historia + practica + $Abajo.get_children() + [$Historia]:
		boton.disabled = bloquear
