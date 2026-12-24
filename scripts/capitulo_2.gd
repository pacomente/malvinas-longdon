class_name Capitulo2
extends Capitulo
## Capítulo dos: 1977. Etapa uno, la tarde: Martín charla con Laura en la vereda y les sacan una foto.

enum Paso { AVISO, SALIR, CHARLA, FOTO, DESPEDIDA, VOLVER, FIN }

const AVISO := "Este capítulo trata sobre la violencia del terrorismo de Estado en la Argentina de 1977. " \
		+ "No la muestra en pantalla, pero puede resultar angustiante.\n\nLos personajes son ficticios."
const TITULO := "La Plata, 1977"
const OBJETIVO_LAURA := "Hablá con Laura"
const OBJETIVO_CASA := "Volvé a casa"
const MENSAJE_FOTO := "Guardaste la foto.   F   Mirarla cuando quieras"
const FIN_DE_ETAPA := "Fin de la primera parte"
const FOTO: Cosa = preload("res://datos/foto_laura.tres")

## Con qué cuerpo camina: todo lo que está más allá del cordón queda del otro lado de una pared invisible.
const CHOQUES: Array[Array] = [
	[Vector3(4.3, -0.3, -3.2), Vector3(18, 0.2, 4)],      # vereda
	[Vector3(4.3, 1.3, -1.95), Vector3(18, 3.2, 0.3)],    # fachadas
	[Vector3(4.3, 1.3, -4.6), Vector3(18, 3.2, 0.2)],     # cordón
	[Vector3(-3.1, 1.3, -3.2), Vector3(0.2, 3.2, 3)],
	[Vector3(12.3, 1.3, -3.2), Vector3(0.2, 3.2, 3)],
	[Vector3(0.95, 1.3, -3.82), Vector3(0.36, 3.2, 0.36)],  # árboles
	[Vector3(10.6, 1.3, -3.82), Vector3(0.36, 3.2, 0.36)],
	[Vector3(7.12, 0.1, -2.4), Vector3(0.36, 0.6, 0.36)],   # maceta
	[Vector3(9.05, 1.0, -2.2), Vector3(1.5, 1.8, 0.3)],     # reja
]

var paso := Paso.AVISO

@onready var _laura: Personaje = $Laura
@onready var _papa: Personaje = $Papa
@onready var _puerta: Puerta = $PuertaCasa
@onready var _posando: Marker3D = $Marcas/Posando


func _ready() -> void:
	preparar(CHOQUES)
	Inventario.vaciar()
	for copas: MeshInstance3D in $Cuadra.find_children("Copas*", "MeshInstance3D"):
		copas.material_override = preload("res://assets/texturas/hojas.tres")
	_laura.hablado.connect(_al_hablar_con_laura)
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.terminado.connect(_al_terminar_charla)
	_puerta.usada.connect(_al_entrar)
	_laura.seguir_con_la_mirada(_jugador.camara())
	_empezar()


func _empezar() -> void:
	_jugador.libre = false
	await _pantalla.mostrar_aviso(AVISO)
	paso = Paso.SALIR
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.2)
	await _pantalla.abrir_telon(2.5)
	_jugador.libre = true
	_laura.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_LAURA)


func _al_hablar_con_laura(personaje: Personaje) -> void:
	paso = Paso.CHARLA
	personaje.habilitado = false
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_dialogo.empezar(personaje.charla)


## Laura mueve las manos mientras habla.
func _al_cambiar_linea(quien: String, _texto: String) -> void:
	_laura.animar("Hablar" if quien == _laura.nombre else "Quieto")


func _al_terminar_charla() -> void:
	if paso == Paso.CHARLA:
		_sacar_la_foto()
	elif paso == Paso.DESPEDIDA:
		_guardar_la_foto()


## Martín se para al lado de Laura, los dos miran a la cámara y sale la foto.
func _sacar_la_foto() -> void:
	paso = Paso.FOTO
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.make_current()
	_laura.seguir_con_la_mirada(null)
	_laura.create_tween().tween_property(_laura, "rotation:y", -PI, 1.4).set_trans(Tween.TRANS_SINE)
	await _mover_camara(_posando.global_transform, 2.0)
	_laura.animar("Foto")
	_papa.animar("Foto", false)
	await _esperar(1.5)
	($Papa/Camara as AudioStreamPlayer3D).play()
	await _esperar(0.05)
	_pantalla.destellar()
	await _esperar(2.4)
	_papa.animar("Esperar")

	# Vuelve a los ojos de Martín, mirando a Laura, que se la alcanza
	_jugador.global_position = _posando.global_position * Vector3(1, 0, 1) + Vector3(0, -0.2, 0)
	_jugador.rotation.y = _posando.global_rotation.y
	_jugador.reset_physics_interpolation()
	await get_tree().process_frame
	_jugador.camara().make_current()
	_laura.create_tween().tween_property(_laura, "rotation:y", -PI / 2.0, 0.9).set_trans(Tween.TRANS_SINE)
	_laura.seguir_con_la_mirada(_jugador.camara())
	paso = Paso.DESPEDIDA
	_dialogo.empezar("laura_3")


## Queda libre para mirar la foto y volver a su casa.
func _guardar_la_foto() -> void:
	paso = Paso.VOLVER
	Inventario.agregar(FOTO)
	_pantalla.visor.permitido = true
	_pantalla.visor.abrir()
	await _pantalla.visor.abierto
	_pantalla.mostrar_mensaje(MENSAJE_FOTO)
	_jugador.libre = true
	_puerta.habilitada = true
	_pantalla.mostrar_objetivo(OBJETIVO_CASA)


func _al_entrar() -> void:
	paso = Paso.FIN
	_jugador.libre = false
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(2.0)
	create_tween().tween_property($Tarde, "volume_db", -60.0, 1.5)
	_pantalla.mostrar_titulo(FIN_DE_ETAPA)
	await _esperar(2.5)
	_pantalla.mostrar_final("Capítulo 3", "res://escenas/capitulo_3.tscn")
