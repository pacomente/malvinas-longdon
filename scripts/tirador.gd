class_name Tirador
extends Recluta
## El jugador armado: apunta, dispara, recarga y cambia de arma. Cómo se mueve está en Recluta.
## Se lo puede ver en primera persona o de afuera; en los dos casos dispara hacia donde mira.

signal impacto(contra: Node3D)
signal sin_cartuchos
signal recarga

enum Vista { PROPIA, ATRAS, COSTADO, FRENTE }

## Metros por segundo a los que cada animación pisa sin patinar.
const TINTES := {"L1A1_SLR_Furniture": Color(0.13, 0.13, 0.14)}
## Guantes de lana tejida (herramientas/tejer_guantes.py) para el material de los brazos.
const BRAZOS := "material"
const LANA: Texture2D = preload("res://assets/texturas/guante_lana_color.jpg")
const LANA_NORMAL: Texture2D = preload("res://assets/texturas/guante_lana_normal.jpg")
const PASO := {"Caminar": 1.1, "CaminarAtras": 1.1, "Trotar": 2.9, "Esprintar": 4.6, "Lateral": 0.7, "LateralDerecha": 0.7, "AgachadoCaminar": 0.93, "AgachadoAtras": 0.93, "Arrastrarse": 0.5, "ArrastrarseAtras": 0.5}
const CAMPO := 62.0
## Corriendo se abre el campo de visión y la cabeza se mueve con cada zancada: grados, metros y radianes.
const ABRE_CORRIENDO := 7.0
## Cuánto se cruza el fusil sobre el pecho al correr, en radianes.
const CRUZADO := 0.6
const ZANCADA := Vector2(0.032, 0.05)
const LADEO := 0.014
## Las manos están pegadas a la cámara: con la misma luz que el campo quedarían en negro.
const LUZ_MANOS := 1.8
const ALCANCE := 400.0
## Kilos por metro por segundo que un tiro le deja a lo que golpea.
const EMPUJE := 2.2
## Capa de dibujo de los brazos: los alumbra una copia del sol sin sombras, porque la sombra del propio cuerpo los llenaría de puntos.
const CAPA_MANOS := 1 << 11

@export var sonidos: Dictionary[String, AudioStream] = {}
@export var efectos: EfectosTiro
@export var sol: DirectionalLight3D

var armas: Array[Arma] = [Arma.fal(), Arma.pistola(), Arma.l1a1()]
var arma: Arma = armas[0]
## Capas a las que les puede pegar un tiro.
var alcanza := 1
var vista := Vista.PROPIA
## 0 desde la cadera, 1 con el ojo en la mira.
var punteria := 0.0

var _espera := 0.0
var _recargando := 0.0
var _cambiando := 0.0
var _golpeando := 0.0
var _recarga := "Recargar"
var _proxima: Arma
var _solto := true
var _bajada := 0.0
## Lo que el retroceso levantó la vista y todavía no volvió a bajar.
var _levantado := 0.0
var _patada := 0.0
var _demora := Vector2.ZERO
## De 0 a 1: cuánto se nota que corre con todo.
var _carrera := 0.0
var _brazos := {}
var _mirando := {}
var _sol_manos: DirectionalLight3D

@onready var _soldado: Soldado = $Soldado
@onready var _manos: Node3D = $Ojos/Camara/Manos
@onready var _afuera: Camera3D = $Afuera
@onready var _tiro: AudioStreamPlayer = $Tiro
@onready var _ruido: AudioStreamPlayer = $Ruido


func _ready() -> void:
	super()
	_camara.fov = CAMPO
	_camara.far = 500.0
	for a in armas:
		_preparar_brazos(a)
	_preparar_sol()
	_mostrar_arma()
	ver(Vista.PROPIA)


## Mide, con el arma quieta, cómo hay que correr los brazos para que la mira quede justo delante del ojo.
func _preparar_brazos(a: Arma) -> void:
	var modelo: Node3D = _manos.get_node(a.id)
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	var reproductor: AnimationPlayer = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.layers = CAPA_MANOS
		_teñir(malla)
	reproductor.playback_default_blend_time = 0.12
	reproductor.get_animation("Quieto").loop_mode = Animation.LOOP_LINEAR
	reproductor.play("Apuntar" if reproductor.has_animation("Apuntar") else "Quieto")
	reproductor.seek(0.0, true)
	esqueleto.force_update_all_bone_transforms()
	var en_mano := _manos.global_transform.affine_inverse() * esqueleto.global_transform * Punteria.donde(esqueleto, a.huesos)
	var linea := (a.punto_mira - a.alza).normalized()
	var base := Basis(Vector3.LEFT, linea.cross(Vector3.LEFT).normalized() * -1.0, linea)
	base = Basis(Vector3.UP.cross(linea).normalized(), linea.cross(Vector3.UP.cross(linea)).normalized(), linea)
	var apuntada := Basis(Vector3.UP, PI) * base.inverse()
	var meta := Transform3D(apuntada, Vector3(0, 0, -a.distancia_ojo) - apuntada * a.alza)
	_brazos[a.id] = {"modelo": modelo, "esqueleto": esqueleto, "reproductor": reproductor}
	_mirando[a.id] = meta * en_mano.affine_inverse()


## El FAL argentino tenía los plásticos negros, no de madera; y las manos llevan guantes de lana.
func _teñir(malla: MeshInstance3D) -> void:
	for i in malla.mesh.get_surface_count():
		var de := malla.mesh.surface_get_material(i) as BaseMaterial3D
		if de == null or (de.resource_name != BRAZOS and de.resource_name not in TINTES):
			continue
		var teñido := de.duplicate() as BaseMaterial3D
		if de.resource_name == BRAZOS:
			teñido.albedo_texture = LANA
			teñido.normal_texture = LANA_NORMAL
			teñido.roughness_texture = null
			teñido.roughness = 0.95
			teñido.metallic_specular = 0.2
		else:
			teñido.albedo_color = TINTES[de.resource_name]
		malla.set_surface_override_material(i, teñido)


func _preparar_sol() -> void:
	_sol_manos = DirectionalLight3D.new()
	_sol_manos.light_color = sol.light_color
	_sol_manos.light_cull_mask = CAPA_MANOS
	_sol_manos.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sol.light_cull_mask &= ~CAPA_MANOS
	add_child(_sol_manos)
	_sol_manos.top_level = true
	_sol_manos.global_basis = sol.global_basis


## Bajo techo, los brazos quedan a la sombra.
func _alumbrar_manos(delta: float) -> void:
	var ojos := _ojos.global_position
	var techo := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos, ojos + sol.global_basis.z * 40.0, 1, [get_rid()]))
	_sol_manos.light_energy = move_toward(_sol_manos.light_energy, 0.0 if techo else sol.light_energy * LUZ_MANOS, delta * 8.0)


# --- Lo que pide el jugador

func _unhandled_input(evento: InputEvent) -> void:
	super(evento)
	if not ocupado and libre:
		_atender(evento)


## Las teclas del arma.
func _atender(evento: InputEvent) -> void:
	if evento.is_action_pressed("recargar"):
		recargar()
	elif evento.is_action_pressed("arma_1"):
		cambiar_a(armas[0])
	elif evento.is_action_pressed("arma_2"):
		cambiar_a(armas[1])
	elif evento.is_action_pressed("arma_3"):
		cambiar_a(armas[2])
	elif evento.is_action_pressed("golpear"):
		golpear()
	elif evento.is_action_pressed("arma_otra"):
		cambiar_a(armas[(armas.find(arma) + 1) % armas.size()])
	elif evento.is_action_pressed("vista"):
		ver((vista + 1) % Vista.size() as Vista)
	elif evento.is_action_pressed("mochila"):
		_soldado.poner_mochila(not _soldado.con_mochila())
	elif evento.is_action_pressed("selector") and arma.modos.size() > 1:
		arma.cambiar_modo()
		_sonar("selector", -4.0)
		cambio.emit()


func mirar(giro: Vector2) -> void:
	super(giro * lerpf(1.0, 0.45, punteria))
	_demora = (_demora + giro * 0.6).limit_length(0.06)


func ver(nueva: Vista) -> void:
	vista = nueva
	(_camara if vista == Vista.PROPIA else _afuera).current = true
	_soldado.solo_sombra(vista == Vista.PROPIA)
	_manos.visible = vista == Vista.PROPIA
	# De frente el sol queda a su espalda: una luz suave deja verle la cara
	($Afuera/Relleno as OmniLight3D).visible = vista == Vista.FRENTE
	_seguir_de_afuera(1.0)
	cambio.emit()


func recargar() -> void:
	if _recargando > 0.0 or cambiando() or _golpeando > 0.0 or arma.cartuchos == arma.capacidad:
		return
	var vacia := arma.cartuchos == 0 and arma.segundos_recarga_vacia > 0.0
	_recargando = arma.segundos_recarga_vacia if vacia else arma.segundos_recarga
	_recarga = "RecargarVacio" if vacia else "Recargar"
	_reproducir(_recarga)
	_sonar("recarga_" + arma.id + ("_vacia" if vacia else ""), 0.0)
	cambio.emit()
	recarga.emit()


## Golpe con el fusil. Solo lo tienen las armas que traen esa animación.
func golpear() -> void:
	if arma.segundos_golpe == 0.0 or _golpeando > 0.0 or recargando() or cambiando() or _corriendo:
		return
	_golpeando = arma.segundos_golpe
	_reproducir("Golpe")
	_sonar("cambio", -6.0)


func golpeando() -> bool:
	return _golpeando > 0.0


func cambiar_a(otra: Arma) -> void:
	if otra == arma or _proxima:
		return
	_recargando = 0.0
	_ruido.stop()
	_proxima = otra
	_golpeando = 0.0
	_cambiando = arma.segundos_guardar
	if arma.anima_cambio:
		_reproducir("Guardar")
	_sonar("cambio", -4.0)


func recargando() -> bool:
	return _recargando > 0.0


func cambiando() -> bool:
	return _proxima != null or _cambiando > 0.0


# --- Cada cuadro

func _process(delta: float) -> void:
	super(delta)
	var quiere := Input.is_action_pressed("apuntar") and _puede_apuntar() and not recargando() and not golpeando() and _proxima == null and not (cambiando() and arma.anima_cambio)
	punteria = move_toward(punteria, 1.0 if quiere else 0.0, delta / 0.22)
	var suave := smoothstep(0.0, 1.0, punteria)
	_carrera = move_toward(_carrera, clampf((Vector2(velocity.x, velocity.z).length() - 2.0) / 1.8, 0.0, 1.0) if _corriendo else 0.0, delta * 4.5)
	_camara.fov = lerpf(CAMPO, arma.campo_apuntando, suave) + ABRE_CORRIENDO * smoothstep(0.0, 1.0, _carrera)
	# El retroceso baja solo, y el brazo sigue a la vista con un poco de demora
	var vuelve := _levantado * (1.0 - exp(-6.0 * delta))
	_levantado -= vuelve
	_ojos.rotation.x -= vuelve * 0.65
	_patada = lerpf(_patada, 0.0, 1.0 - exp(-14.0 * delta))
	_demora = _demora.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	_acomodar_manos(suave)
	_mover_soldado()
	_seguir_de_afuera(delta)


func _puede_apuntar() -> bool:
	return libre and not ocupado and not _corriendo


## Cuánto más se abren los tiros.
func _abre_de_mas() -> float:
	return 1.0


## Dónde están los brazos cuando no apunta.
func _desde_la_cadera() -> Transform3D:
	return Transform3D.IDENTITY


func _acomodar_manos(suave: float) -> void:
	var libre_de_mira := 1.0 - suave * 0.88
	var pose := _desde_la_cadera().interpolate_with(_mirando[arma.id], suave)
	var paso := _ritmo * libre_de_mira * (1.6 if _corriendo else 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var va := Vector3(sin(_marcha * PI) * 0.007, -absf(cos(_marcha * PI)) * 0.009, 0) * paso
	va += Vector3(sin(t * 0.9) * 0.0009, sin(t * 1.7) * 0.0014, 0) * (1.0 - suave * 0.75)
	va += Vector3(0, -0.34 * _bajada, 0.05 * _bajada)
	# Corriendo, el fusil va cruzado y se hamaca de un hombro al otro, un vaivén cada dos pasos
	var vaiven := sin(_marcha * PI) * _carrera
	var golpe := absf(cos(_marcha * PI)) * _carrera
	va += Vector3(vaiven * 0.055 - 0.02 * _carrera, -golpe * 0.045 - 0.075 * _carrera, absf(vaiven) * 0.03)
	va.z += _patada * lerpf(0.045, 0.022, suave)
	va.y += _patada * lerpf(0.006, 0.0, suave)
	var gira := Basis.from_euler(Vector3(_demora.y * 0.7 * libre_de_mira + _patada * lerpf(0.05, 0.006, suave) - _bajada * 0.5, _demora.x * 0.7 * libre_de_mira, -_demora.x * 0.4 * libre_de_mira))
	gira = gira * Basis.from_euler(Vector3(-golpe * 0.10, vaiven * 0.13, -vaiven * 0.11 + CRUZADO * smoothstep(0.0, 1.0, _carrera)))
	_manos.transform = Transform3D(gira, va) * pose


## La cabeza cae con cada pie y se ladea: la corrida pesa.
func _zancada() -> Vector3:
	var lado := sin(_marcha * PI)
	return Vector3(lado * ZANCADA.x, -absf(cos(_marcha * PI)) * ZANCADA.y, -lado * LADEO) * _carrera


func _physics_process(delta: float) -> void:
	super(delta)
	_avanzar_acciones(delta)
	_gatillo(delta)
	_alumbrar_manos(delta)


func _puede_correr() -> bool:
	return super() and not recargando() and not golpeando()


func _freno() -> float:
	return lerpf(1.0, 0.6, punteria)


func _avanzar_acciones(delta: float) -> void:
	if _recargando > 0.0:
		_recargando -= delta
		if _recargando <= 0.0:
			_cargar()
			cambio.emit()
	if _proxima:
		_cambiando -= delta
		_bajada = 0.0 if arma.anima_cambio else clampf(1.0 - _cambiando / arma.segundos_guardar, 0.0, 1.0)
		if _cambiando <= 0.0:
			arma = _proxima
			_proxima = null
			_cambiando = arma.segundos_sacar
			_mostrar_arma()
			if arma.anima_cambio:
				_reproducir("Sacar")
				_sonar("sacar_" + arma.id, 0.0)
			cambio.emit()
	elif _cambiando > 0.0:
		_cambiando = maxf(0.0, _cambiando - delta)
		_bajada = 0.0 if arma.anima_cambio else _cambiando / arma.segundos_sacar
	_golpeando = maxf(0.0, _golpeando - delta)
	if not recargando() and not golpeando() and not (cambiando() and arma.anima_cambio):
		var reproductor: AnimationPlayer = _brazos[arma.id].reproductor
		if not (reproductor.is_playing() and reproductor.current_animation == "Disparar") or _corriendo:
			_reproducir("Correr" if _corriendo else "Apuntar" if punteria > 0.0 and reproductor.has_animation("Apuntar") else "Quieto")


## Lo que queda en el cargador al terminar de recargar.
func _cargar() -> void:
	arma.cartuchos = arma.capacidad


func _mostrar_arma() -> void:
	for a in armas:
		(_brazos[a.id].modelo as Node3D).visible = a == arma
	_soldado.poner_arma(arma.huesos)


func _reproducir(nombre: String) -> void:
	var reproductor: AnimationPlayer = _brazos[arma.id].reproductor
	var de_golpe := nombre in ["Disparar", "Sacar"]
	if de_golpe:
		reproductor.stop()
	if reproductor.current_animation != nombre:
		reproductor.play(nombre, 0.0 if de_golpe else 0.15)


# --- Disparo

func puede_disparar() -> bool:
	return libre and not ocupado and not recargando() and not cambiando() and not golpeando() and not _corriendo


func _gatillo(delta: float) -> void:
	_espera -= delta
	if not Input.is_action_pressed("disparar"):
		_solto = true
		return
	if not puede_disparar() or _espera > 0.0 or (not _solto and arma.modo == Arma.Modo.TIRO_A_TIRO):
		return
	if arma.cartuchos == 0:
		if _solto:
			_sonar("seco", -2.0)
			sin_cartuchos.emit()
		_solto = false
		return
	_solto = false
	# El resto de la espera se arrastra: la cadencia no depende de los cuadros
	_espera = maxf(_espera, -delta) + arma.cadencia
	_disparar()


func _disparar() -> void:
	arma.cartuchos -= 1
	var abre := arma.abertura * lerpf(1.0, 0.03, punteria) * (1.0 + _ritmo) * (0.6 if postura != Postura.PARADO else 1.0) * _abre_de_mas()
	var azar := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * abre
	var mira := _ojos.global_basis
	var hacia := (-mira.z + mira.x * azar.x + mira.y * azar.y).normalized()
	var desde := _ojos.global_position
	var rayo := PhysicsRayQueryParameters3D.create(desde, desde + hacia * ALCANCE, alcanza, [get_rid()])
	var toque := get_world_3d().direct_space_state.intersect_ray(rayo)
	if toque:
		_dar_en(toque.collider, toque.position, toque.normal, hacia)
	_paso_el_tiro(desde, toque.position if toque else desde + hacia * ALCANCE)
	var afirmado := lerpf(1.0, 0.7, punteria) * {Postura.PARADO: 1.0, Postura.AGACHADO: 0.8, Postura.TIERRA: 0.55}[postura] as float
	var sube := randf_range(0.8, 1.2) * arma.retroceso.y * afirmado
	_ojos.rotation.x = minf(_ojos.rotation.x + sube, 1.35)
	_levantado += sube
	rotate_y(randf_range(-1.0, 1.0) * arma.retroceso.x * afirmado)
	_patada = 1.0
	_soldado.sacudir()
	_reproducir("Disparar")
	_estampido()
	var boca := punto_del_arma(arma.boca)
	efectos.fogonazo(boca, hacia, arma.fogonazo * (0.55 if vista == Vista.PROPIA and punteria > 0.5 else 1.0))
	efectos.vaina(punto_del_arma(arma.expulsion), velocity + mira.x * randf_range(1.8, 2.8) + mira.y * randf_range(1.0, 1.8) - mira.z * randf_range(-0.5, 0.3), arma.largo_vaina)
	cambio.emit()


## Lo que pasa donde pegó.
func _dar_en(contra: Node3D, punto: Vector3, normal: Vector3, hacia: Vector3) -> void:
	var blanco := contra as Blanco
	efectos.impacto(punto, normal, contra, "chapa" if blanco and blanco.de_chapa else "madera" if blanco else EfectosTiro.material_de(contra))
	if blanco:
		blanco.recibir(punto)
	_empujar(contra, punto, hacia)
	impacto.emit(contra)


## Para quien quiera saber por dónde pasó la bala.
func _paso_el_tiro(_desde: Vector3, _hasta: Vector3) -> void:
	pass


func _estampido() -> void:
	_tiro.stream = sonidos["tiro_" + arma.id]
	_tiro.pitch_scale = randf_range(0.97, 1.03)
	_tiro.play()


## Un tiro voltea lo que está suelto.
func _empujar(contra: Node3D, punto: Vector3, hacia: Vector3) -> void:
	if contra is RigidBody3D:
		var suelto := contra as RigidBody3D
		suelto.freeze = false
		suelto.apply_impulse(hacia * EMPUJE, punto - suelto.global_position)


## Un punto del arma en el mundo: de los brazos en primera persona, o del soldado visto de afuera.
func punto_del_arma(punto: Vector3) -> Vector3:
	if vista != Vista.PROPIA:
		return _soldado.punto_del_arma(arma.huesos, punto)
	var esqueleto: Skeleton3D = _brazos[arma.id].esqueleto
	return esqueleto.global_transform * Punteria.donde(esqueleto, arma.huesos) * punto


func _sonar(nombre: String, volumen: float) -> void:
	_ruido.stream = sonidos[nombre]
	_ruido.volume_db = volumen
	_ruido.play()


# --- El soldado visto de afuera

func _mover_soldado() -> void:
	var v := global_basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	var rapidez := v.length()
	var anda := rapidez > 0.12
	var de_costado := absf(v.x) > absf(v.z) * 1.2
	var piernas := "Quieto"
	match postura:
		Postura.PARADO:
			if anda:
				piernas = ("LateralDerecha" if v.x > 0 else "Lateral") if de_costado else "CaminarAtras" if v.z > 0 else "Esprintar" if _corriendo and rapidez > 3.4 else "Trotar" if rapidez > 2.3 else "Caminar"
		Postura.AGACHADO: piernas = "Agachado" if not anda else "AgachadoAtras" if v.z > 0.1 else "AgachadoCaminar"
		Postura.TIERRA: piernas = "Tierra" if not anda else "ArrastrarseAtras" if v.z > 0.1 else "Arrastrarse"
	_soldado.mover(piernas, clampf(rapidez / PASO[piernas], 0.4, 2.2) if piernas in PASO else 1.0)
	var brazos := "Bajo"
	if recargando():
		brazos = "TierraRecargar" if postura == Postura.TIERRA else "Recargar"
	elif golpeando() and postura != Postura.TIERRA:
		brazos = "Golpe"
	elif postura == Postura.TIERRA:
		brazos = "Arrastrar" if anda else "Tierra"
	elif _corriendo:
		brazos = "Correr"
	elif not cambiando() and (Input.is_action_pressed("apuntar") or Input.is_action_pressed("disparar") or _patada > 0.02) and libre and not ocupado:
		brazos = "Apuntar"
	_soldado.posar(arma.huesos + "_" + brazos)
	var sigue := 1.0 if brazos in ["Apuntar", "Tierra"] else 0.35
	_soldado.apuntar_a(lerpf(_soldado_altura, _ojos.rotation.x * sigue, 0.25))
	_soldado_altura = lerpf(_soldado_altura, _ojos.rotation.x * sigue, 0.25)


var _soldado_altura := 0.0


func _seguir_de_afuera(delta: float) -> void:
	if vista == Vista.PROPIA:
		return
	var cerca := smoothstep(0.0, 1.0, punteria)
	var centro := _ojos.global_position
	var giro := Basis(Vector3.UP, rotation.y)
	var meta: Transform3D
	match vista:
		Vista.ATRAS:
			var base := _ojos.global_basis
			meta = Transform3D(base, centro + base * Vector3(lerpf(0.55, 0.42, cerca), lerpf(0.16, 0.12, cerca), lerpf(2.1, 1.1, cerca)))
		Vista.COSTADO:
			var foco := centro + giro * Vector3(0, -0.3, -0.35)
			meta = Transform3D(Basis.IDENTITY, centro + giro * Vector3(2.9, 0.05, -0.55)).looking_at(foco)
		_:
			var foco := centro + giro * Vector3(0, -0.32, 0)
			meta = Transform3D(Basis.IDENTITY, centro + giro * Vector3(-0.85, 0.05, -2.7)).looking_at(foco)
	meta.origin.y = maxf(meta.origin.y, global_position.y + 0.25)
	_afuera.global_transform = _afuera.global_transform.interpolate_with(meta, 1.0 if delta >= 1.0 else 1.0 - exp(-16.0 * delta))


## Dónde va a pegar el tiro, en la pantalla. Desde atrás no es el centro: la cámara está corrida del ojo.
func donde_pega_en_pantalla() -> Vector2:
	var desde := _ojos.global_position
	var hasta := desde - _ojos.global_basis.z * ALCANCE
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, 1, [get_rid()]))
	return _afuera.unproject_position(toque.position if toque else hasta)
