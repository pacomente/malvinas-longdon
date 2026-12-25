class_name Longdon
extends Capitulo
## La misión que abre el juego: Martín solo en el pozo, de noche, con el fusil. Etapa 1, disparar; todavía sin enemigos.

enum Paso { DESPERTAR, LATAS, GRANADA, CUBRIRSE, MUNICION, LIBRE }

const TITULO := "Monte Longdon, junio de 1982"
const LATAS := 5
const CERCA_DEL_TAMBOR := 7.0
## Las bengalas salen cada tantos segundos.
const BENGALAS := Vector2(20, 30)
const ARTILLERIA := Vector2(11, 24)

@export var suelo: Material
@export var roca: Material
@export var pisadas: AudioStream

var paso := Paso.DESPERTAR
var latas := 0
## Lo que ya hizo para cubrirse.
var cubierto := {"agacharte": false, "tirarte al piso": false, "asomarte": false}

var _tambores: Array[RigidBody3D] = []
var _tocadas: Array[RigidBody3D] = []

@onready var _martin: Combatiente = $Jugador
@onready var _tablero: TableroCombate = $Tablero


func _ready() -> void:
	preparar([[Vector3(-36, 0, -30), Vector3(1, 60, 130)], [Vector3(36, 0, -30), Vector3(1, 60, 130)], [Vector3(0, 0, 13), Vector3(90, 60, 1)], [Vector3(0, 0, -72), Vector3(90, 60, 1)]] as Array[Array])
	# Los límites frenan a Martín pero no a las balas
	($Choques as StaticBody3D).collision_layer = 8
	_martin.collision_mask |= 8
	_preparar_monte()
	_humear()
	_martin.impacto.connect(_al_pegar)
	_martin.lanzo.connect(func(g: Granada) -> void: g.exploto.connect(_al_explotar))
	_martin.cambio.connect(_al_cambiar_postura)
	_martin.se_asomo.connect(_cubrirse.bind("asomarte"))
	($Pantalla/Punto as Control).modulate.a = 0.0
	if not has_meta("quieto"):
		_despertar()


# --- El monte

func _preparar_monte() -> void:
	for malla: MeshInstance3D in $Monte.find_children("*", "MeshInstance3D", true, false):
		var nombre := String(malla.name)
		if nombre.begins_with("Suelo"):
			malla.material_override = suelo
			_pisar_sobre(malla)
		elif nombre.contains("Rocas") or nombre.contains("Piedras"):
			malla.material_override = roca
		elif nombre.begins_with("Lata"):
			_soltar(malla, 0.12, "chapa").freeze = true
			_brillar(malla)
		elif nombre.begins_with("Tambor"):
			_tambores.append(_soltar(malla, 14.0, "chapa"))
		elif nombre == "CajonPozo":
			_municion(malla)
		elif nombre.begins_with("Cajon"):
			# Las que están al lado de las primeras son las que hay que ir a buscar
			if nombre == "Cajon":
				_municion(malla)
			else:
				_soltar(malla, 9.0, "madera")
	for cuerpo: StaticBody3D in $Monte.find_children("*", "StaticBody3D", true, false):
		var de := String(cuerpo.get_parent().name) + String(cuerpo.name)
		for grupo: String in ["roca", "madera"]:
			if de.to_lower().contains(grupo):
				cuerpo.add_to_group(grupo)


## Las latas brillan apenas, para encontrarlas desde el pozo aunque la luz les dé de atrás.
func _brillar(malla: MeshInstance3D) -> void:
	var hojalata: StandardMaterial3D = malla.mesh.surface_get_material(0).duplicate()
	hojalata.emission_enabled = true
	hojalata.emission = Color(0.62, 0.66, 0.7)
	hojalata.emission_energy_multiplier = 0.45
	malla.material_override = hojalata


func _pisar_sobre(malla: MeshInstance3D) -> void:
	var piso := Piso.new()
	piso.pasos = pisadas
	piso.collision_layer = 4
	piso.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_trimesh_shape()
	piso.add_child(forma)
	malla.add_child(piso)


## Saca la malla del modelo y la deja suelta, con su peso.
func _soltar(malla: MeshInstance3D, kilos: float, grupo: String) -> RigidBody3D:
	var cuerpo := RigidBody3D.new()
	cuerpo.name = malla.name + "Suelta"
	cuerpo.mass = kilos
	cuerpo.sleeping = true
	cuerpo.add_to_group(grupo)
	$Sueltos.add_child(cuerpo)
	cuerpo.global_transform = malla.global_transform
	cuerpo.add_child(_forma_de(malla))
	malla.reparent(cuerpo)
	cuerpo.reset_physics_interpolation()
	return cuerpo


func _forma_de(malla: MeshInstance3D) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_convex_shape()
	return forma


func _municion(malla: MeshInstance3D) -> void:
	var caja := CajaMunicion.new()
	caja.name = malla.name + "Municion"
	caja.martin = _martin
	caja.collision_layer = 1 | 2
	caja.add_to_group("madera")
	add_child(caja)
	caja.global_transform = malla.global_transform
	caja.add_child(_forma_de(malla))
	malla.reparent(caja)
	if malla.name == "Cajon":
		caja.usada.connect(_al_encontrar_municion)


# --- La misión

func _despertar() -> void:
	_martin.libre = false
	_tablero.hide()
	_pantalla.mostrar_titulo(TITULO)
	Sonidos.bucle(&"viento_fuerte", 3.0)
	Sonidos.antes_del_ataque()
	_martin.ponerse(Recluta.Postura.TIERRA)
	_martin._ojos.rotation.x = 0.35
	await _esperar(3.6)
	# Una explosión al borde del pozo lo despierta
	Explosion.en(self, _martin.global_position + Vector3(4.5, 1.6, -7.5))
	await _pantalla.abrir_telon(1.1)
	await _esperar(1.6)
	_martin.ponerse(Recluta.Postura.PARADO)
	create_tween().tween_property(_martin._ojos, "rotation:x", -0.12, 1.4).set_trans(Tween.TRANS_SINE)
	await _esperar(1.5)
	_martin.libre = true
	_tablero.show()
	_ir_a(Paso.LATAS)
	_bengalas()
	_artilleria()


func _ir_a(nuevo: Paso) -> void:
	paso = nuevo
	match paso:
		Paso.LATAS: _pantalla.mostrar_objetivo("Derribá las latas del alambre (0 de %d)" % LATAS)
		Paso.GRANADA: _pantalla.mostrar_objetivo("Volá los tambores con una granada (G)")
		Paso.CUBRIRSE: _decir_cubierto()
		Paso.MUNICION: _pantalla.mostrar_objetivo("Salí del pozo y llegá a las cajas de munición, abajo del alambre")
		Paso.LIBRE:
			_pantalla.mostrar_objetivo("")
			_pantalla.mostrar_mensaje("Los enemigos llegan en la próxima etapa. Seguí tirando todo lo que quieras.", 9.0)


func _al_pegar(contra: Node3D) -> void:
	if contra is RigidBody3D:
		_tablero.acertar("")
		_contar_lata(contra)


func _contar_lata(cual: RigidBody3D) -> void:
	if not cual.name.begins_with("Lata") or cual in _tocadas:
		return
	_tocadas.append(cual)
	latas += 1
	if paso != Paso.LATAS:
		return
	if latas >= LATAS:
		_ir_a(Paso.GRANADA)
	else:
		_pantalla.mostrar_objetivo("Derribá las latas del alambre (%d de %d)" % [latas, LATAS])


func _al_explotar(donde: Vector3) -> void:
	for cuerpo: RigidBody3D in $Sueltos.get_children():
		if cuerpo.global_position.distance_to(donde) < Granada.ALCANCE:
			_contar_lata(cuerpo)
	if paso == Paso.GRANADA and _tambores.any(func(t: RigidBody3D) -> bool: return t.global_position.distance_to(donde) < CERCA_DEL_TAMBOR):
		_ir_a(Paso.CUBRIRSE)


func _al_cambiar_postura() -> void:
	if _martin.postura == Recluta.Postura.AGACHADO:
		_cubrirse("agacharte")
	elif _martin.postura == Recluta.Postura.TIERRA:
		_cubrirse("tirarte al piso")


func _cubrirse(como: String) -> void:
	if paso != Paso.CUBRIRSE or cubierto[como]:
		return
	cubierto[como] = true
	if cubierto.values().all(func(si: bool) -> bool: return si):
		_ir_a(Paso.MUNICION)
	else:
		_decir_cubierto()


func _decir_cubierto() -> void:
	var teclas := {"agacharte": "agacharte (Ctrl)", "tirarte al piso": "tirarte al piso (Z)", "asomarte": "asomarte (Q y E)"}
	var falta: Array[String] = []
	for como: String in cubierto:
		if not cubierto[como]:
			falta.append(teclas[como])
	_pantalla.mostrar_objetivo("Cubrite. Te falta: " + ", ".join(falta))


func _al_encontrar_municion() -> void:
	if paso == Paso.MUNICION:
		_ir_a(Paso.LIBRE)


# --- La batalla alrededor

## Humo que cruza la ladera y se prende con las bengalas.
func _humear() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(34, 1.2, 34)
	m.direction = Vector3(1, 0.05, 0.2)
	m.spread = 12.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.ZERO
	m.angle_max = 360.0
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.color = Color(0.5, 0.55, 0.62, 0.13)
	var curva := Curve.new()
	for punto: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.75, 1), Vector2(1, 0)]:
		curva.add_point(punto)
	var alfa := CurveTexture.new()
	alfa.curve = curva
	m.alpha_curve = alfa
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Mancha.humo()
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 2.5
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 2.0
	mat.distance_fade_max_distance = 9.0
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(13, 8)
	cuadro.material = mat
	var humo := GPUParticles3D.new()
	humo.name = "Humo"
	humo.amount = 34
	humo.lifetime = 24.0
	humo.preprocess = 24.0
	humo.visibility_aabb = AABB(Vector3(-60, -15, -60), Vector3(120, 40, 120))
	humo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	humo.process_material = m
	humo.draw_pass_1 = cuadro
	humo.position = Vector3(0, -3.5, -40)
	add_child(humo)


func _bengalas() -> void:
	await _esperar(2.0)
	while is_inside_tree():
		Bengala.lanzar(self, Vector3(randf_range(-30, 30), -6.0, randf_range(-105, -70)))
		await _esperar(randf_range(BENGALAS.x, BENGALAS.y))


## Impactos sueltos, siempre lejos de donde puede estar Martín.
func _artilleria() -> void:
	while is_inside_tree():
		await _esperar(randf_range(ARTILLERIA.x, ARTILLERIA.y))
		var donde := Vector3([-1, 1].pick_random() * randf_range(50, 95), 0, randf_range(-120, -40))
		var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(donde + Vector3.UP * 60, donde + Vector3.DOWN * 60, 1))
		Explosion.en(self, toque.position if toque else donde + Vector3.DOWN * 6)


func _exit_tree() -> void:
	Sonidos.callar()
