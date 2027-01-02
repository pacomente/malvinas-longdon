class_name Capitulo2Manana
extends Capitulo
## Capítulo dos, etapa cuatro: la mañana. Vereda vacía, un zapato, Elvira en la puerta y la foto en la pieza.

enum Paso { VEREDA, PUERTA, DESPUES, PIEZA, FIN }

const TITULO_FINAL := "1978"
const OBJETIVO_FOTO := "Mirá la foto"
const AYUDA_FOTO := "F   Mirar la foto"
const FOTO: Cosa = preload("res://datos/foto_laura.tres")
## En el orden de las respuestas de la tabla.
const RESPUESTAS: Array[String] = ["Conto", "Nego", "Callo"]
const JUNTO_AL_ZAPATO := Vector3(5.55, -0.2, -3.35)

const PISO_PIEZA: Array[Array] = [[Vector3(0, -0.1, 6.0), Vector3(5, 0.2, 4)]]

var paso := Paso.VEREDA

@onready var _elvira: Personaje = $Elvira
@onready var _mama: Personaje = $Mama
@onready var _pajaros: AudioStreamPlayer = $Manana


func _ready() -> void:
	preparar(Capitulo2.CHOQUES + PISO_PIEZA)
	Inventario.agregar(FOTO)
	for copas: MeshInstance3D in $Cuadra.find_children("Copas*", "MeshInstance3D"):
		copas.material_override = preload("res://assets/texturas/hojas.tres")
	$Casa.hide()
	_elvira.hide()
	_mama.hide()
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.elegida.connect(_al_contestar)
	_dialogo.terminado.connect(_al_terminar_charla)
	_pantalla.visor.abierto.connect(_al_mirar_la_foto)
	_empezar()


## 1. Nadie en la vereda. Un zapato. Llaman a la puerta.
func _empezar() -> void:
	_jugador.libre = false
	_punto_visible(false)
	_camara_guion.global_transform = ($Marcas/Zapato as Marker3D).global_transform
	_camara_guion.make_current()
	await _esperar(1.0)
	await _pantalla.abrir_telon(3.0)
	await _mover_camara(($Marcas/ZapatoCerca as Marker3D).global_transform, 5.0)
	($Llaman as AudioStreamPlayer3D).play()
	await _esperar(1.6)
	await _pantalla.cerrar_telon(0.5)
	_abrir_la_puerta()


## 2. Mamá atiende; Martín está al lado.
func _abrir_la_puerta() -> void:
	paso = Paso.PUERTA
	_elvira.show()
	_mama.show()
	_elvira.seguir_con_la_mirada(_mama_cara())
	_mama.seguir_con_la_mirada(null)
	_jugador.camara().make_current()
	_jugador.girar_hacia(_elvira.global_position + Vector3(0, _elvira.altura_cara, 0))
	await _esperar(0.9)
	_punto_visible(true)
	await _pantalla.abrir_telon(1.0)
	await _esperar(1.0)
	_dialogo.empezar(_elvira.charla)


func _al_cambiar_linea(quien: String, texto: String) -> void:
	_elvira.animar("Hablar" if quien == _elvira.nombre else "Quieto")
	if quien == _elvira.nombre and texto.contains("Martín"):
		_elvira.seguir_con_la_mirada(_jugador.camara())
		_mama.seguir_con_la_mirada(_jugador.camara())


## La respuesta se guarda y vuelve en los capítulos que siguen.
func _al_contestar(cual: int) -> void:
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, RESPUESTAS[cual])
	if RESPUESTAS[cual] == "Callo":
		_jugador.girar_hacia(_jugador.global_position - _jugador.global_basis.z * 0.9)


## 3. Elvira se va. En la vereda encuentra el zapato.
func _al_terminar_charla() -> void:
	paso = Paso.DESPUES
	await _esperar(1.8)
	_elvira.seguir_con_la_mirada(null)
	_mama.seguir_con_la_mirada(null)
	_jugador.girar_hacia(JUNTO_AL_ZAPATO + Vector3(0, 0.9, 0))
	await _elvira.caminar_hasta(JUNTO_AL_ZAPATO, 0.95)
	_elvira.girar_hacia(($Zapato as Node3D).global_position)
	_elvira.seguir_con_la_mirada($Zapato)
	await _esperar(3.0)
	await _pantalla.cerrar_telon(2.5)
	_ir_a_la_pieza()


## 4. En su pieza, con la foto.
func _ir_a_la_pieza() -> void:
	paso = Paso.PIEZA
	$Cuadra.hide()
	_elvira.hide()
	_mama.hide()
	$Zapato.hide()
	($Sol as Light3D).hide()
	$Casa.show()
	create_tween().tween_property(_pajaros, "volume_db", _pajaros.volume_db - 12.0, 1.0)
	_jugador.global_position = ($Marcas/Pieza as Marker3D).global_position * Vector3(1, 0, 1)
	_jugador.altura_ojos = ($Marcas/Pieza as Marker3D).global_position.y
	_jugador.orientar(($Marcas/Pieza as Marker3D).global_basis)
	_jugador.reset_physics_interpolation()
	await _esperar(1.0)
	await _pantalla.abrir_telon(2.0)
	_pantalla.visor.permitido = true
	_pantalla.mostrar_objetivo(OBJETIVO_FOTO)
	_pantalla.mostrar_mensaje(AYUDA_FOTO, 30.0)


## Cuando guarda la foto, termina el capítulo.
func _al_mirar_la_foto(si: bool) -> void:
	if si or paso != Paso.PIEZA:
		return
	paso = Paso.FIN
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	_pantalla.mostrar_mensaje("", 0.1)
	await _esperar(1.0)
	await _pantalla.cerrar_telon(3.0)
	create_tween().tween_property(_pajaros, "volume_db", -60.0, 1.5)
	await _esperar(1.0)
	_pantalla.mostrar_titulo(TITULO_FINAL)
	await _esperar(5.0)
	_pantalla.mostrar_final("Seguir: 1978", "res://escenas/capitulo_3.tscn")


func _mama_cara() -> Node3D:
	return $Mama/Cara


func _punto_visible(si: bool) -> void:
	($Pantalla/Punto as Control).visible = si
