class_name Capitulo4
extends Capitulo
## Capítulo cuatro: 1981. Etapa uno, la llegada: la fila, Beto, Ramón y Sosa, y el corte de pelo frente al espejo.

enum Paso { ENTRAR, FILA, SILENCIO, TURNO, SILLON, CORTE, FIN }

const TITULO := "El cuartel, 1981"
const OBJETIVO_FILA := "Hablá con Beto"
const OBJETIVO_TURNO := "Es tu turno: entrá a la peluquería"
const LA_NOCHE := "res://escenas/capitulo_4_noche.tscn"

## Pasadas de la máquina, y segundos de cada una.
const PASADAS := 6
const SEGUNDOS_PASADA := 2.0
## Hacia dónde corre la máquina en cada pasada, en metros desde el medio de la cabeza. En el orden de pelo_corte.gdshader.
const FRANJAS: Array[float] = [-0.016, 0.016, -0.047, 0.047, -0.078, 0.078]
## La animación Cortar pasa la máquina a esta distancia del medio.
const LADO_DE_LA_MANO := -0.035
const PELO := "Pelo"
const GIRO_EN_EL_SILLON := 0.5
## Sentado, la vista se cierra sobre la cara del espejo.
const CAMPO_EN_EL_ESPEJO := 28.0
const PIEL_EN_EL_ESPEJO := 1.35

const CHOQUES: Array[Array] = [
	[Vector3(0, -0.1, -2), Vector3(30, 0.2, 22)],
	[Vector3(-3.5, 1.5, -8.1), Vector3(13.6, 3.2, 0.2)],     # pared de la galería, con el hueco de la puerta
	[Vector3(7.6, 1.5, -8.1), Vector3(6.4, 3.2, 0.2)],
	[Vector3(3.9, 1.5, -8.3), Vector3(1.4, 3.2, 0.2)],       # se entra con la E
	[Vector3(-9.5, 1.5, -2), Vector3(0.2, 3.2, 14)],         # hasta donde se puede ir
	[Vector3(10.5, 1.5, -2), Vector3(0.2, 3.2, 14)],
	[Vector3(0, 1.5, 3.2), Vector3(30, 3.2, 0.2)],
	[Vector3(-4, 0.4, 3.4), Vector3(3.0, 0.8, 3.0)],
	[Vector3(0.6, 1.3, -6.45), Vector3(0.28, 2.6, 0.28)],    # columnas
	[Vector3(4.6, 1.3, -6.45), Vector3(0.28, 2.6, 0.28)],
	[Vector3(8.6, 1.3, -6.45), Vector3(0.28, 2.6, 0.28)],
	[Vector3(-3.4, 1.3, -6.45), Vector3(0.28, 2.6, 0.28)],
	[Vector3(-7.4, 1.3, -6.45), Vector3(0.28, 2.6, 0.28)],
]

var paso := Paso.ENTRAR
var _pelo: ShaderMaterial
var _cabeza: ShaderMaterial

@onready var _beto: Personaje = $Beto
@onready var _ramon: Personaje = $Ramon
@onready var _sosa: Personaje = $Sosa
@onready var _peluquero: Personaje = $Peluquero
@onready var _martin: Personaje = $Martin
@onready var _espejo: Espejo = $Espejo
@onready var _entrada: Gesto = $Entrada
@onready var _maquina: AudioStreamPlayer3D = $Peluquero/Maquina


func _ready() -> void:
	preparar(CHOQUES)
	Inventario.agregar(preload("res://datos/foto_laura.tres"))
	_preparar_a_martin()
	_beto.hablado.connect(_al_hablar_con_beto)
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.terminado.connect(_al_callar_la_fila)
	_entrada.hecho.connect(_entrar)
	_empezar()


## Martín solo existe en el espejo: la cámara del jugador no lo ve.
func _preparar_a_martin() -> void:
	for camara: Camera3D in [_jugador.camara(), _camara_guion]:
		camara.set_cull_mask_value(Espejo.SOLO_ESPEJO, false)
	for malla: MeshInstance3D in _martin.modelo.find_children("*", "MeshInstance3D"):
		malla.layers = 1 << (Espejo.SOLO_ESPEJO - 1)
		if malla.name == PELO:
			var original := malla.get_active_material(0) as BaseMaterial3D
			_pelo = ShaderMaterial.new()
			_pelo.shader = preload("res://shaders/pelo_corte.gdshader")
			_pelo.set_shader_parameter("pelo", original.albedo_texture)
			_pelo.set_shader_parameter("tinte", original.albedo_color)
			malla.material_override = _pelo
		elif malla.name == "Cara":
			# La cabeza cambia por franjas junto con los mechones. Adentro, de frente a la ventana, la piel recibe la luz que rebota en la capa blanca
			var piel := malla.get_active_material(0) as BaseMaterial3D
			_cabeza = ShaderMaterial.new()
			_cabeza.shader = preload("res://shaders/cara_corte.gdshader")
			_cabeza.set_shader_parameter("con_pelo", piel.albedo_texture)
			_cabeza.set_shader_parameter("rapada", preload("res://assets/texturas/martin_rapado.jpg"))
			_cabeza.set_shader_parameter("relieve", piel.normal_texture)
			_cabeza.set_shader_parameter("tinte", Color.WHITE * PIEL_EN_EL_ESPEJO)
			malla.set_surface_override_material(0, _cabeza)
	_martin.hide()


## 1. En la fila, entre Beto y Ramón.
func _empezar() -> void:
	_jugador.libre = false
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.2)
	await _pantalla.abrir_telon(2.5)
	paso = Paso.FILA
	_jugador.libre = true
	_pantalla.visor.permitido = true
	_beto.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_FILA)


func _al_hablar_con_beto(_quien: Personaje) -> void:
	_beto.habilitado = false
	_jugador.libre = false
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	_beto.girar_hacia(_jugador.global_position)
	_beto.seguir_con_la_mirada(_jugador.camara())
	_ramon.seguir_con_la_mirada(_jugador.camara())
	_dialogo.empezar(_beto.charla)


func _al_cambiar_linea(quien: String, _texto: String) -> void:
	for personaje: Personaje in [_beto, _ramon, _sosa]:
		if personaje.visible:
			personaje.animar("Hablar" if personaje.nombre == quien else "Quieto")
	if quien == _ramon.nombre:
		# Sosa ya viene cruzando el patio; nadie lo vio
		_sosa.show()
	elif quien == _sosa.nombre:
		paso = Paso.SILENCIO
		_formarse()


## 2. Todos miran al frente.
func _formarse() -> void:
	for personaje: Personaje in [_beto, _ramon]:
		personaje.seguir_con_la_mirada(null)
		personaje.girar_hacia(personaje.global_position + Vector3.RIGHT, 0.35)
	_sosa.seguir_con_la_mirada(_jugador.camara())


## 3. La fila avanza hasta que le toca a Martín.
func _al_callar_la_fila() -> void:
	_sosa.seguir_con_la_mirada(null)
	_sosa.caminar_hasta(($Marcas/Ronda as Marker3D).global_position)
	await _esperar(3.0)
	await _pantalla.cerrar_telon(1.2)
	for personaje: Personaje in [$Fila1, $Fila2, _beto]:
		_sacar(personaje)
	_ramon.global_position = ($Marcas/DetrasDeMartin as Marker3D).global_position
	var primero: Marker3D = $Marcas/Primero
	_jugador.global_position = primero.global_position
	_jugador.orientar(primero.global_basis)
	_jugador.reset_physics_interpolation()
	await _esperar(1.0)
	await _pantalla.abrir_telon(1.2)
	paso = Paso.TURNO
	_jugador.libre = true
	_entrada.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_TURNO)


func _sacar(personaje: Personaje) -> void:
	personaje.hide()
	for forma: CollisionShape3D in personaje.find_children("*", "CollisionShape3D"):
		forma.set_deferred("disabled", true)


## 4. Entra, se sienta y recién ahí levanta la vista.
func _entrar() -> void:
	paso = Paso.SILLON
	_entrada.habilitado = false
	_jugador.libre = false
	_jugador.ocupado = true
	_pantalla.mostrar_objetivo("")
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.make_current()
	await _mover_camara(($Marcas/Umbral as Marker3D).global_transform, 1.6)
	await _mover_camara(($Marcas/JuntoAlSillon as Marker3D).global_transform, 2.0)
	await _mover_camara(($Marcas/Sentandose as Marker3D).global_transform, 1.6)
	# Mientras mira el asiento, el peluquero se acomoda atrás
	_peluquero.global_transform = ($Marcas/DetrasDelSillon as Marker3D).global_transform
	_martin.show()
	_espejo.encendido = true
	create_tween().tween_property(_camara_guion, "fov", CAMPO_EN_EL_ESPEJO, 3.4).set_trans(Tween.TRANS_SINE)
	var sillon: Marker3D = $Marcas/Sentado
	await _mover_camara(sillon.global_transform, 3.4)
	_jugador.camara().fov = CAMPO_EN_EL_ESPEJO
	_jugador.altura_ojos = sillon.global_position.y
	_jugador.global_position = sillon.global_position * Vector3(1, 0, 1)
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(sillon.global_basis)
	_jugador.reset_physics_interpolation()
	await get_tree().process_frame
	_jugador.camara().make_current()
	_jugador.ocupado = false
	_martin.seguir_con_la_mirada($Jugador/Ojos/Camara/Mira)
	await _esperar(2.5)
	_cortar()


## Sentado puede mirar un poco alrededor, y la cara del espejo lo acompaña.
func _physics_process(_delta: float) -> void:
	if paso == Paso.CORTE or (paso == Paso.SILLON and not _jugador.ocupado):
		var frente := ($Marcas/Sentado as Marker3D).global_rotation.y
		_jugador.rotation.y = frente + clampf(angle_difference(frente, _jugador.rotation.y), -GIRO_EN_EL_SILLON, GIRO_EN_EL_SILLON)
		var ojos: Node3D = _jugador.get_node("Ojos")
		ojos.rotation.x = clampf(ojos.rotation.x, -0.35, 0.25)


## 5. Seis pasadas, de la nuca a la frente.
func _cortar() -> void:
	paso = Paso.CORTE
	var pelitos: GPUParticles3D = $Pelitos
	var lugar := _peluquero.position.x
	_peluquero.animar("Cortar")
	_maquina.play()
	await _esperar(0.4)
	for i in PASADAS:
		# El peluquero mira para el otro lado: su izquierda es la derecha del mundo
		var corre := create_tween().set_trans(Tween.TRANS_SINE)
		corre.tween_property(_peluquero, "position:x", lugar - (FRANJAS[i] - LADO_DE_LA_MANO), 0.35)
		pelitos.position.x = lugar - FRANJAS[i]
		pelitos.emitting = true
		var pasada := create_tween()
		pasada.tween_method(_pasar_la_maquina, float(i), i + 1.0, SEGUNDOS_PASADA * 0.72)
		await _esperar(SEGUNDOS_PASADA * 0.72)
		pelitos.emitting = false
		await _esperar(SEGUNDOS_PASADA * 0.28)
	_maquina.stop()
	_peluquero.animar("Quieto")
	await _esperar(5.0)
	_terminar()


func _pasar_la_maquina(cuanto: float) -> void:
	_pelo.set_shader_parameter("corte", cuanto)
	_cabeza.set_shader_parameter("corte", cuanto)


func _terminar() -> void:
	paso = Paso.FIN
	await _pantalla.cerrar_telon(3.0)
	_espejo.encendido = false
	create_tween().tween_property($Patio, "volume_db", -60.0, 1.5)
	await _esperar(1.5)
	_seguir_en(LA_NOCHE)
