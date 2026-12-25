class_name Capitulo7Pueblo
extends Capitulo
## Capítulo siete, parte 1: la columna cruza el pueblo al amanecer, con la bahía al costado. Martín va en la fila.

const TITULO := "Puerto Argentino, abril de 1982"
const OBJETIVO := "Seguí a la fila"
const FIN_DE_PARTE := "Fin de la parte uno"
## Donde se abre la vista a la bahía, en metros recorridos.
const BAHIA := 112.0
const MIRAN_LA_BAHIA := 7.0
const VOLUMEN := 4.0
## La grabación dura un minuto y el cruce casi tres: se empalma consigo misma, fundiendo estos segundos.
const EMPALME := 4.0
## Hasta dónde ve: los cerros del otro lado de la bahía están a más de un kilómetro.
const VISTA := 2500.0

@export var calle: Material
@export var pasto: Material
@export var mata: Material
@export var pisadas: AudioStream

var terminado := false

var _miraron := false

@onready var _columna: Columna = $Columna
## La grabación de la columna, y la vuelta siguiente mientras se funden.
@onready var _audio: AudioStreamPlayer = $Audio


func _ready() -> void:
	preparar([[Vector3(-5.5, 6, -80), Vector3(0.2, 30, 330)], [Vector3(5.5, 6, -80), Vector3(0.2, 30, 330)], [Vector3(0, 6, 40), Vector3(12, 30, 0.2)], [Vector3(0, 6, -232), Vector3(12, 30, 0.2)]] as Array[Array])
	_preparar_calle()
	_estacionar($Pueblo/Maquina, Vector3(-7.4, 0, -152), 160.0)
	_estacionar($Pueblo/Camioneta, Vector3(-2.55, 0, -178), 180.0)
	_columna.llego.connect(_terminar)
	_empezar()


## Se camina sobre la misma malla que se ve.
func _preparar_calle() -> void:
	for malla: MeshInstance3D in $Pueblo.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			match malla.mesh.surface_get_material(i).resource_name:
				"calle": malla.set_surface_override_material(i, calle)
				"pasto": malla.set_surface_override_material(i, pasto)
				"mata": malla.set_surface_override_material(i, mata)
				"revoque_blanco":
					# La textura del revoque es gris: pintado de blanco
					var pintado: BaseMaterial3D = malla.mesh.surface_get_material(i).duplicate()
					pintado.albedo_color = Color(1.5, 1.5, 1.54)
					malla.set_surface_override_material(i, pintado)
		if malla.name == "Calle":
			var piso := Piso.new()
			piso.pasos = pisadas
			piso.collision_layer = 1 | 4
			var forma := CollisionShape3D.new()
			forma.shape = malla.mesh.create_trimesh_shape()
			piso.add_child(forma)
			malla.add_child(piso)


## Los vehículos vienen modelados en el origen.
func _estacionar(cual: MeshInstance3D, donde: Vector3, grados: float) -> void:
	cual.position = donde + Vector3(0, Columna.alto(-donde.z), 0)
	cual.rotation_degrees.y = grados
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var medida := cual.mesh.get_aabb()
	caja.size = medida.size
	forma.shape = caja
	forma.position = medida.get_center()
	cuerpo.add_child(forma)
	cual.add_child(cuerpo)


func _empezar() -> void:
	_jugador.libre = false
	_jugador.camara().near = 0.05
	_jugador.camara().far = VISTA
	_jugador.global_position = Columna.en_la_calle(_columna.arranque, 2.6) + Vector3(0, 0.05, 0)
	_jugador.reset_physics_interpolation()
	_pantalla.mostrar_titulo(TITULO)
	Sonidos.bucle(&"viento_suave", 4.0)
	_entrar(_audio)
	await _esperar(3.2)
	_columna.marchando = true
	await _pantalla.abrir_telon(3.0)
	_jugador.libre = true
	_pantalla.visor.permitido = true
	_pantalla.mostrar_objetivo(OBJETIVO)
	await _esperar(9.0)
	_pantalla.mostrar_objetivo("")


func _entrar(a: AudioStreamPlayer) -> void:
	a.volume_linear = 0.0
	a.play()
	create_tween().tween_property(a, "volume_linear", db_to_linear(VOLUMEN), EMPALME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _empalmar() -> void:
	var anterior := _audio
	_audio = anterior.duplicate()
	add_child(_audio)
	_entrar(_audio)
	var t := create_tween()
	t.tween_property(anterior, "volume_linear", 0.0, EMPALME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(anterior.queue_free)


func _process(_delta: float) -> void:
	if not terminado and _audio.playing and _audio.get_playback_position() > _audio.stream.get_length() - EMPALME - 0.2:
		_empalmar()
	if not _miraron and _columna.recorrido_de_martin() > BAHIA:
		_miraron = true
		_mirar_la_bahia()


## Se abre la vista al agua, y Ramón y Beto la miran sin dejar de caminar.
func _mirar_la_bahia() -> void:
	for i in 2:
		_columna.mirar(i, $Bahia/Mirada)
		await _esperar(0.7)
	await _esperar(MIRAN_LA_BAHIA)
	for i in 2:
		_columna.mirar(i, null)
		await _esperar(0.5)


func _terminar() -> void:
	terminado = true
	_pantalla.visor.permitido = false
	create_tween().tween_property(_audio, "volume_linear", 0.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	Sonidos.parar(&"viento_suave", 5.0)
	await _pantalla.cerrar_telon(4.0)
	_jugador.libre = false
	_columna.marchando = false
	_pantalla.mostrar_titulo(FIN_DE_PARTE)
	await _esperar(2.5)
	_pantalla.mostrar_final()


func _exit_tree() -> void:
	Sonidos.callar()

