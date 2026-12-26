class_name Combatiente
extends Tirador
## Martín en combate. Suma a Tirador las municiones contadas, las trabas del fusil, las granadas y asomarse de una cobertura.

signal avisar(texto: String)
signal lanzo(granada: Granada)
signal se_asomo
## Le dieron. desde: de dónde vino el tiro.
signal herido(desde: Vector3)
signal cayo
## Por dónde pasó un tiro suyo.
signal paso_un_tiro(desde: Vector3, hasta: Vector3)

const CARGADORES := 5
const GRANADAS := 4
## Cada cuántos tiros puede trabarse, como mínimo, y con qué probabilidad después.
const TIROS_SIN_TRABA := 18
const TRABA := 0.025
const SEGUNDOS_LANZAR := 0.9
const SUELTA := 0.42
const FUERZA := 17.0
## Hasta dónde giran la MAG y la vista, en radianes. Y cada cuántos tiros sale uno trazador.
const GIRA_MAG := 0.95
const BAJA_MAG := -0.38
const SUBE_MAG := 0.22
const TRAZADOR_MAG := 3
## Cuánto saca la cabeza al costado, en metros y radianes.
const ASOMA := 0.48
const INCLINA := 0.2
## Metros que le quedan libres a la cámara antes de tocar una pared.
const HOLGURA := 0.16

const VIDA := 100.0
## Segundos sin que le peguen hasta que empieza a reponerse, y cuánto repone por segundo.
const RESPIRO := 4.0
const REPONE := 22.0
## Cuánto lo sacude un tiro, en radianes.
const SACUDON := 0.05

var vida := VIDA
var reserva := 0
var granadas := GRANADAS
## Al cerrar una escena ya no lo pueden tocar.
var invulnerable := false
var trabado := false
## A quién lleva del hombro. Mientras tanto va despacio y tira con una sola mano, sin apuntar ni recargar.
var lleva: Companero
## La ametralladora en la que está, o null. Mientras tanto no camina: solo gira y tira.
var montada: Ametralladora

var _limpios := 0
var _destrabando := false
var _lanzando := 0.0
var _tiro_la_granada := true
var _lado := 0.0
var _temblor := Temblor.new()
var _sin_golpes := 0.0
var _una_mano: UnaMano
var _fusil: Arma
var _tiros_mag := 0


func _init() -> void:
	armas = [Arma.fal_de_combate()]
	arma = armas[0]
	reserva = arma.capacidad * CARGADORES
	alcanza = 1 | Britanico.CAPA
	rapidez_corriendo = 5.0


func _ready() -> void:
	super()
	collision_mask |= Britanico.CAPA
	add_child(_temblor)


func _atender(evento: InputEvent) -> void:
	if montada:
		# La misma tecla con la que la agarró no la suelta
		if evento.is_action_pressed("interactuar") and not get_viewport().is_input_handled():
			montada.bajarse()
		return
	if evento.is_action_pressed("recargar"):
		recargar()
	elif evento.is_action_pressed("culatazo"):
		golpear()
	elif evento.is_action_pressed("granada"):
		lanzar()
	elif evento.is_action_pressed("selector") and not lleva:
		arma.cambiar_modo()
		_sonar("selector", -4.0)
		cambio.emit()


# --- La salud

func en_pie() -> bool:
	return vida > 0.0


## A dónde le apuntan.
func pecho() -> Vector3:
	return global_position + Vector3.UP * (altura_ojos - (0.18 if postura != Postura.TIERRA else 0.08))


func herir(cuanto: float, desde: Vector3) -> void:
	if not en_pie() or invulnerable:
		return
	vida = maxf(0.0, vida - cuanto)
	_sin_golpes = 0.0
	# Un impacto fuerte se siente en cámara además de reflejarse en la interfaz.
	# La intensidad depende del daño y se amortigua mediante Temblor.
	Sonidos.temblo.emit(clampf(cuanto / 75.0, 0.22, 0.72))
	_ojos.rotation.x += randf_range(-0.3, 1.0) * SACUDON
	rotate_y(randf_range(-1.0, 1.0) * SACUDON)
	herido.emit(desde)
	if not en_pie():
		libre = false
		cayo.emit()


## Vuelve a empezar desde el último respiro.
func reponer() -> void:
	vida = VIDA
	trabado = false
	_destrabando = false
	arma.cartuchos = arma.capacidad
	reabastecer()


func _reponerse(delta: float) -> void:
	_sin_golpes += delta
	if en_pie() and _sin_golpes > RESPIRO:
		vida = minf(VIDA, vida + REPONE * delta)


# --- Munición y trabas

func reabastecer() -> void:
	reserva = arma.capacidad * CARGADORES
	granadas = GRANADAS
	_sonar("cambio", 0.0)
	cambio.emit()


func recargar() -> void:
	if montada:
		return
	if _lanzando > 0.0 or _con_las_manos_ocupadas("recargar"):
		return
	if trabado and not recargando() and not golpeando():
		_destrabando = true
		_recargando = arma.segundos_sacar
		_recarga = "Sacar"
		_reproducir(_recarga)
		_sonar("sacar_" + arma.id, 2.0)
		cambio.emit()
	elif not trabado and reserva > 0:
		super()
	elif reserva == 0 and arma.cartuchos < arma.capacidad:
		avisar.emit("No te quedan cargadores: buscá una caja")


func _cargar() -> void:
	if _destrabando:
		# Al tirar del cerrojo salta el cartucho que quedó mal
		_destrabando = false
		trabado = false
		_limpios = 0
		arma.cartuchos = maxi(0, arma.cartuchos - 1)
		return
	var pasan := mini(arma.capacidad - arma.cartuchos, reserva)
	arma.cartuchos += pasan
	reserva -= pasan


func puede_disparar() -> bool:
	return super() and _lanzando <= 0.0 and not (montada and montada.cargando())


func _puede_correr() -> bool:
	return super() and _lanzando <= 0.0 and not lleva and not montada


func _gatillo(delta: float) -> void:
	if not trabado:
		super(delta)
		return
	_espera -= delta
	var aprieta := Input.is_action_pressed("disparar")
	if aprieta and _solto and puede_disparar():
		_sonar("seco", -2.0)
		avisar.emit("El fusil se trabó: apretá R")
	_solto = not aprieta


func _disparar() -> void:
	super()
	_limpios += 1
	if not lleva and not montada and _limpios > TIROS_SIN_TRABA and arma.cartuchos > 0 and randf() < TRABA:
		trabar()


func trabar() -> void:
	trabado = true
	_solto = false
	_sonar("seco", 0.0)
	avisar.emit("El fusil se trabó: apretá R")
	cambio.emit()


func _dar_en(contra: Node3D, punto: Vector3, normal: Vector3, hacia: Vector3) -> void:
	if contra is Britanico:
		(contra as Britanico).recibir(punto)
		efectos.polvo(punto, normal)
		impacto.emit(contra)
	else:
		super(contra, punto, normal, hacia)


func _paso_el_tiro(desde: Vector3, hasta: Vector3) -> void:
	if montada:
		_tiros_mag += 1
		if _tiros_mag % TRAZADOR_MAG == 0:
			efectos.trazadora(punto_del_arma(arma.boca), hasta, Companero.COLOR_TRAZADORA)
	paso_un_tiro.emit(desde, hasta)


func _estampido() -> void:
	if montada:
		Sonidos.tiro_mag(punto_del_arma(arma.boca), -_ojos.global_basis.z, _tiros_mag % 4 == 0)
		return
	Sonidos.disparo_propio(punto_del_arma(arma.boca), -_ojos.global_basis.z)


## El culatazo empuja lo que tenga adelante.
func golpear() -> void:
	if golpeando() or lleva or montada:
		return
	super()
	if golpeando():
		await get_tree().create_timer(arma.segundos_golpe * 0.4, false).timeout
		var desde := _ojos.global_position
		var hacia := -_ojos.global_basis.z
		var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia * 1.9, alcanza, [get_rid()]))
		if toque and toque.collider is Britanico:
			(toque.collider as Britanico).lastimar(Britanico.CULATAZO, global_position)
			impacto.emit(toque.collider)
		elif toque:
			_empujar(toque.collider, toque.position, hacia * 6.0)


# --- Granadas

func lanzar() -> void:
	if _lanzando > 0.0 or recargando() or golpeando() or _con_las_manos_ocupadas("tirar granadas"):
		return
	if granadas == 0:
		avisar.emit("No te quedan granadas: buscá una caja")
		return
	_lanzando = SEGUNDOS_LANZAR
	_tiro_la_granada = false
	_sonar("espoleta", 2.0)


func _physics_process(delta: float) -> void:
	super(delta)
	_reponerse(delta)
	if _lanzando > 0.0:
		_lanzando = maxf(0.0, _lanzando - delta)
		_bajada = sin(PI * _lanzando / SEGUNDOS_LANZAR)
		if not _tiro_la_granada and _lanzando <= SEGUNDOS_LANZAR - SUELTA:
			_soltar_granada()


func _soltar_granada() -> void:
	_tiro_la_granada = true
	granadas -= 1
	var mira := _ojos.global_basis
	var desde := _ojos.global_position + mira.x * 0.2 - mira.z * 0.3
	# Con la cabeza contra una piedra la suelta ahí mismo, no del otro lado
	var tope := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_ojos.global_position, desde, 1, [get_rid()]))
	if tope:
		desde = _ojos.global_position
	lanzo.emit(Granada.lanzar(get_parent(), desde, -mira.z * FUERZA + Vector3.UP * 4.6 + velocity * 0.6))
	cambio.emit()


# --- Llevar a un herido

func llevar(quien: Companero) -> void:
	ponerse(Postura.PARADO)
	_recargando = 0.0
	trabado = false
	arma.modo = Arma.Modo.TIRO_A_TIRO
	# Lo que quede de este cargador es lo que tiene para volver
	arma.cartuchos = arma.capacidad
	lleva = quien
	puede_saltar = false
	_una_mano = UnaMano.new()
	(_brazos[arma.id].esqueleto as Skeleton3D).add_child(_una_mano)
	quien.apoyarse_en(self)
	cambio.emit()


func soltar() -> void:
	if not lleva:
		return
	lleva = null
	puede_saltar = true
	_una_mano.queue_free()


func _con_las_manos_ocupadas(para: String) -> bool:
	if montada:
		return true
	if lleva:
		avisar.emit("Con %s del hombro no podés %s" % [lleva.nombre, para])
	return lleva != null


func ponerse(nueva: Postura) -> void:
	if not lleva and not montada:
		super(nueva)


func _freno() -> float:
	return 0.0 if montada else super() * (0.6 if lleva else 1.0)


func _puede_apuntar() -> bool:
	return super() and not lleva


func _abre_de_mas() -> float:
	return 1.7 if lleva else 1.0


# --- La ametralladora

## Deja el fusil y agarra la MAG. donde: el lugar del cuerpo; ojos: a qué altura queda la vista.
func montar(cual: Ametralladora, donde: Vector3, ojos: float) -> void:
	_recargando = 0.0
	_destrabando = false
	ponerse(Postura.AGACHADO)
	montada = cual
	puede_saltar = false
	_fusil = arma
	if not cual.arma.id in _brazos:
		_vestir_mag(cual)
	arma = cual.arma
	_mostrar_arma()
	velocity = Vector3.ZERO
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "global_position:x", donde.x, 0.35)
	t.tween_property(self, "global_position:z", donde.z, 0.35)
	# Queda mirando para donde apunta la ametralladora, aunque la haya agarrado de costado
	var frente := cual.global_rotation.y
	t.tween_property(self, "rotation:y", rotation.y + clampf(angle_difference(rotation.y, frente), -PI, PI), 0.35)
	t.tween_property(_ojos, "rotation:x", 0.0, 0.35)
	if _tween_ojos:
		_tween_ojos.kill()
	_tween_ojos = create_tween()
	_tween_ojos.tween_property(self, "altura_ojos", ojos, 0.35)
	cambio.emit()


func desmontar() -> void:
	if not montada:
		return
	montada = null
	puede_saltar = true
	arma = _fusil
	_mostrar_arma()
	if en_pie():
		ponerse(Postura.PARADO)
	altura_ojos = OJOS[postura] if not _tween_ojos or not _tween_ojos.is_running() else altura_ojos
	cambio.emit()


## Los mismos brazos del fusil, con la MAG en las manos.
func _vestir_mag(cual: Ametralladora) -> void:
	var brazos := (_brazos[_fusil.id].modelo as Node3D).duplicate() as Node3D
	brazos.name = cual.arma.id
	_manos.add_child(brazos)
	var esqueleto: Skeleton3D = brazos.find_children("*", "Skeleton3D", true, false)[0]
	for malla: MeshInstance3D in esqueleto.find_children("Arma_*", "MeshInstance3D", true, false):
		malla.queue_free()
	var agarre := BoneAttachment3D.new()
	esqueleto.add_child(agarre)
	agarre.bone_name = _fusil.huesos
	var pieza := cual.pieza()
	pieza.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone(_fusil.huesos)).affine_inverse()
	agarre.add_child(pieza)
	armas.append(cual.arma)
	_preparar_brazos(cual.arma)


func mirar(giro: Vector2) -> void:
	super(giro)
	if montada:
		var frente := montada.global_rotation.y
		rotation.y = frente + clampf(angle_difference(frente, rotation.y), -GIRA_MAG, GIRA_MAG)
		_ojos.rotation.x = clampf(_ojos.rotation.x, BAJA_MAG, SUBE_MAG)


## La MAG no se levanta: apoyada en las piedras, apenas baja cuando no pega el ojo a la mira.
func _desde_la_cadera() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.03, -0.075, -0.06)) * (_mirando[arma.id] as Transform3D) if montada else super()


# --- Asomarse y lo que siente la cámara

func _process(delta: float) -> void:
	var meta := 0.0
	if libre and not ocupado and not _corriendo and not montada and enfocado() == null:
		meta = Input.get_axis("asomar_izquierda", "asomar_derecha")
	if meta != 0.0 and absf(_lado) < 0.05:
		se_asomo.emit()
	_lado = lerpf(_lado, meta * _lugar_al_costado(meta), 1.0 - exp(-11.0 * delta))
	super(delta)


func asomado() -> float:
	return _lado


## De 0 a 1: cuánto puede sacar la cabeza hacia ese lado sin meterla en una piedra.
func _lugar_al_costado(lado: float) -> float:
	if lado == 0.0:
		return 0.0
	var medio := get_global_transform_interpolated().origin + Vector3(0, altura_ojos, 0)
	var hacia := global_basis.x * signf(lado)
	var tope := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(medio, medio + hacia * (ASOMA + HOLGURA), 1, [get_rid()]))
	return clampf((medio.distance_to(tope.position) - HOLGURA) / ASOMA, 0.0, 1.0) if tope else 1.0


func _seguir_cuerpo() -> void:
	super()
	var alcance := 0.5 if postura == Postura.TIERRA else 1.0
	_ojos.global_position += global_basis.x * _lado * ASOMA * alcance + Vector3.DOWN * absf(_lado) * 0.06
	_ojos.rotation.z = -_lado * INCLINA * alcance


func _balancear(delta: float) -> void:
	super(delta)
	_camara.rotation.x = _temblor.rotation.x
	_camara.rotation.y = _temblor.rotation.y
	_camara.rotation.z += _temblor.rotation.z
	_camara.position += _temblor.position
