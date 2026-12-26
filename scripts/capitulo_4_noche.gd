class_name Capitulo4Noche
extends Capitulo
## Capítulo cuatro, etapa cuatro: la noche. Ramón recibe una carta y le pide a Martín que se la lea; después, Beto ve la foto de Laura.

enum Paso { ENTRAR, BUSCAR_A_RAMON, CARTA, VOLVER, FOTO, ACOSTADO, FIN }

const TITULO := "La noche"
const OBJETIVO_RAMON := "Acercate a Ramón"
const OBJETIVO_CAMA := "Volvé a tu cucheta"
const FIN_DE_ETAPA := "Un año después"
## Lo que se guarda en HabloDeLaura, en el orden de las respuestas.
const RESPUESTAS: Array[String] = ["Vecina", "Llevaron", "Callo"]
## A esta distancia Ramón levanta la vista y ofrece la carta.
const CERCA_DE_RAMON := 2.6
const FOTO := Vector2(0.092, 0.1086)
## Dónde sostiene la foto mientras habla con Beto: a un costado, para que no la tapen las respuestas.
const FOTO_A_UN_COSTADO := Vector3(-0.135, -0.075, -0.33)
## Sentado no puede darse vuelta del todo.
const GIRO_SENTADO := 1.1

const CHOQUES: Array[Array] = [
	[Vector3(0, -0.1, -8), Vector3(8, 0.2, 17)],
	[Vector3(-2.55, 1.0, -8), Vector3(2.3, 2.0, 16)],     # las dos filas de cuchetas
	[Vector3(2.55, 1.0, -8), Vector3(2.3, 2.0, 16)],
	[Vector3(0, 1.5, 0.1), Vector3(8, 3.0, 0.3)],
	[Vector3(0, 1.5, -16.1), Vector3(8, 3.0, 0.3)],
]

var paso := Paso.ENTRAR
var _sentado: Marker3D

@onready var _ramon: Personaje = $Ramon
@onready var _beto: Personaje = $Beto
@onready var _agarrar: Gesto = $AgarrarLaCarta
@onready var _cama: Gesto = $CamaDeMartin
@onready var _en_la_mano: EnLaMano = $Jugador/Ojos/Camara/EnLaMano
@onready var _cara_de_beto: Marker3D = $Marcas/CaraDeBeto
@onready var _papel: AudioStreamPlayer = $Papel
@onready var _elastico: AudioStreamPlayer3D = $Elastico


func _ready() -> void:
	preparar(CHOQUES)
	Inventario.agregar(preload("res://datos/foto_laura.tres"))
	_rapar()
	_ver_en_ramon("CartaDoblada", false)
	_agarrar.hecho.connect(_leer_la_carta)
	_cama.hecho.connect(_mirar_la_foto)
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.elegida.connect(_al_elegir)
	_empezar()


## Beto está acostado: la cara no queda arriba del cuerpo, como en los demás.
func _al_cambiar_linea(quien: String, _texto: String) -> void:
	if quien == _beto.nombre:
		_jugador.girar_hacia(_cara_de_beto.global_position)
	if paso == Paso.FOTO and _beto.animando("Hablar") != (quien == _beto.nombre):
		_beto.animar("Hablar" if quien == _beto.nombre else "Asomado")


## Las cabezas al ras, y los ojos sin el reflejo de la linterna, que los hacía brillar.
func _rapar() -> void:
	var ras := ShaderMaterial.new()
	ras.shader = preload("res://shaders/rapado.gdshader")
	for malla: MeshInstance3D in find_children("Rapado", "MeshInstance3D", true, false):
		malla.material_override = ras
	for malla: MeshInstance3D in find_children("Ojos*", "MeshInstance3D", true, false):
		var ojo := malla.get_active_material(0).duplicate() as BaseMaterial3D
		ojo.roughness = 0.45
		ojo.metallic_specular = 0.25
		malla.material_override = ojo


func _ver_en_ramon(que: String, si: bool) -> void:
	(_ramon.modelo.find_children(que, "MeshInstance3D")[0] as Node3D).visible = si


## 1. De pie en el pasillo, con la luz apagada.
func _empezar() -> void:
	_jugador.libre = false
	_beto.sonreir(0.0, 0.01)
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.2)
	await _pantalla.abrir_telon(3.0)
	paso = Paso.BUSCAR_A_RAMON
	_jugador.libre = true
	_agarrar.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_RAMON)


func _physics_process(_delta: float) -> void:
	if paso == Paso.BUSCAR_A_RAMON and _ramon.animando("Espera") and _jugador.global_position.distance_to(_ramon.global_position) < CERCA_DE_RAMON:
		_ramon.seguir_con_la_mirada(_jugador.camara())
		_ramon.animar("Ofrece")
	if _sentado and not _camara_guion.current:
		var frente := _sentado.global_rotation.y
		_jugador.rotation.y = frente + clampf(angle_difference(frente, _jugador.rotation.y), -GIRO_SENTADO, GIRO_SENTADO)


## Va con la cámara hasta sentarse o acostarse en esa marca. Después puede mirar alrededor.
func _sentarse_en(marcas: Array[Marker3D], segundos: Array[float]) -> void:
	_jugador.libre = false
	# Que se borre el cartel de lo que acaba de usar: sin física no se actualiza solo
	_jugador._enfocar()
	# Sentado queda adentro del choque de la cama: sin esto, lo empujaría al pasillo
	_jugador.set_physics_process(false)
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.fov = _jugador.camara().fov
	_camara_guion.make_current()
	for i in marcas.size():
		await _mover_camara(marcas[i].global_transform, segundos[i])
	_sentado = marcas[-1]
	_jugador.altura_ojos = _sentado.global_position.y
	_jugador.global_position = _sentado.global_position * Vector3(1, 0, 1)
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(_sentado.global_basis)
	_jugador.reset_physics_interpolation()
	await get_tree().process_frame
	_jugador.camara().make_current()


func _pararse_en(marca: Marker3D) -> void:
	_sentado = null
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.make_current()
	await _mover_camara(marca.global_transform, 1.8)
	_jugador.altura_ojos = marca.global_position.y
	_jugador.global_position = marca.global_position * Vector3(1, 0, 1)
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(marca.global_basis)
	_jugador.set_physics_process(true)
	_jugador.reset_physics_interpolation()
	await get_tree().process_frame
	_jugador.camara().make_current()


## 2. La carta se lee dos veces. La segunda, mirando a Ramón por encima de la hoja.
func _leer_la_carta() -> void:
	paso = Paso.CARTA
	_agarrar.habilitado = false
	_pantalla.mostrar_objetivo("")
	_elastico.global_position = ($Marcas/FrenteARamon as Marker3D).global_position * Vector3(1, 0.4, 1)
	await _sentarse_en([$Marcas/JuntoARamon, $Marcas/FrenteARamon], [1.3, 1.5])
	_elastico.play()
	await _esperar(0.6)
	_ver_en_ramon("Carta", false)
	_ramon.animar("Escucha")
	_papel.play()
	await _en_la_mano.levantar(preload("res://assets/texturas/carta_ramon.jpg"), EnLaMano.HOJA)
	await _esperar(1.0)
	await _decir("carta_1")
	await _esperar(1.4)
	_en_la_mano.mover_a(_en_la_mano.baja)
	await _esperar(0.8)
	await _decir("ramon_2")
	_ramon.seguir_con_la_mirada(null)
	await _esperar(1.2)
	await _decir("carta_4")
	await _esperar(2.6)
	_devolver_la_carta()


func _decir(id: String) -> void:
	_dialogo.empezar(id)
	await _dialogo.terminado


func _devolver_la_carta() -> void:
	_papel.play()
	_en_la_mano.guardar()
	_ramon.animar("Guarda")
	await _esperar(0.3)
	_ver_en_ramon("CartaDoblada", true)
	await _esperar(3.2)
	await _pararse_en($Marcas/DePie)
	paso = Paso.VOLVER
	_jugador.libre = true
	_cama.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_CAMA)


## 3. Sentado en su cama, saca la foto. Beto está despierto en la cucheta de al lado.
func _mirar_la_foto() -> void:
	paso = Paso.FOTO
	_cama.habilitado = false
	_pantalla.mostrar_objetivo("")
	_elastico.global_position = ($Marcas/EnSuCama as Marker3D).global_position * Vector3(1, 0.4, 1)
	await _sentarse_en([$Marcas/JuntoASuCama, $Marcas/EnSuCama], [1.3, 1.5])
	_elastico.play()
	await _esperar(1.0)
	_papel.play()
	await _en_la_mano.levantar(Inventario.cosas.filter(func(c: Cosa) -> bool: return c.id == "foto_laura")[0].imagen, FOTO)
	await _esperar(3.5)
	_elastico.global_position = _beto.global_position
	_elastico.play()
	_beto.animar("Asomarse", false)
	await _esperar(1.4)
	_beto.animar("Asomado")
	_beto.seguir_con_la_mirada(_en_la_mano)
	_beto.sonreir(1.0, 1.0)
	_jugador.girar_hacia(_cara_de_beto.global_position)
	_en_la_mano.mover_a(FOTO_A_UN_COSTADO)
	await _esperar(1.2)
	_beto.seguir_con_la_mirada(_jugador.camara())
	_dialogo.empezar("beto_2")
	await _dialogo.terminado
	_acostarse()


func _al_elegir(cual: int) -> void:
	Decisiones.guardar(Decisiones.HABLO_DE_LAURA, RESPUESTAS[cual])
	if RESPUESTAS[cual] == "Llevaron":
		# Beto entiende: se le va la sonrisa y vuelve a mirar la foto
		_beto.sonreir(0.0, 0.7)
		_beto.seguir_con_la_mirada(_en_la_mano)
	elif RESPUESTAS[cual] == "Callo":
		_beto.sonreir(0.3, 1.2)


## 4. Nadie dice nada más. Martín se acuesta y mira el elástico de la cama de arriba.
func _acostarse() -> void:
	paso = Paso.ACOSTADO
	var respuesta := Decisiones.leer(Decisiones.HABLO_DE_LAURA)
	await _esperar(3.2 if respuesta == "Llevaron" else 0.4 if respuesta == "Callo" else 1.6)
	_papel.play()
	await _en_la_mano.guardar()
	await _esperar(1.2)
	_beto.seguir_con_la_mirada(null)
	_beto.sonreir(0.0, 1.0)
	_beto.animar("Recostarse", false)
	_elastico.play()
	await _esperar(1.8)
	_beto.animar("Acostado")
	await _esperar(0.6)
	_elastico.global_position = ($Marcas/Acostado as Marker3D).global_position
	_elastico.play()
	await _sentarse_en([$Marcas/Acostado], [2.8])
	await _esperar(5.0)
	_terminar()


func _terminar() -> void:
	paso = Paso.FIN
	await _pantalla.cerrar_telon(3.5)
	for sonido: Node in $Noche.get_children():
		create_tween().tween_property(sonido, "volume_db", -60.0, 2.5)
	await _esperar(1.0)
	_pantalla.mostrar_titulo(FIN_DE_ETAPA)
	await _esperar(2.5)
	_pantalla.mostrar_final("Seguir: Malvinas, abril de 1982", "res://escenas/capitulo_7_pueblo.tscn")
