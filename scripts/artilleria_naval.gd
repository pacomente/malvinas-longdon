class_name ArtilleriaNaval
extends Node
## Lo que hace un buque cuando lo atacan: la torreta sigue al avión y tira, el lanzador suelta misiles y la chimenea humea.
## Usa los huesos del modelo del autor (Torreta, Canon, Boca_Canon, Lanzador, Humo_Chimenea).

var vuelo: Vuelo
var buque: Node3D
var cada := 1.9
## Cada cuántos segundos larga un misil. 0: ninguno.
var misiles := 0.0
var antiaerea: Antiaerea

var _huesos: Skeleton3D
var _torreta := 0.0
var _canon := 0.0
var _falta := 1.0
var _falta_misil := 0.8
var _fogon := MeshInstance3D.new()
var _luz := OmniLight3D.new()
var _humo: GPUParticles3D
var _boca := BoneAttachment3D.new()


func _init(de: Vuelo, cual: Node3D, fuego: Antiaerea) -> void:
	vuelo = de
	buque = cual
	antiaerea = fuego


func _ready() -> void:
	_huesos = buque.find_children("*", "Skeleton3D", true, false)[0]
	var animador: AnimationPlayer = buque.find_children("*", "AnimationPlayer", true, false)[0]
	# La animación de navegar mueve todos los huesos: a estos los mueve este guion
	var cual := animador.current_animation
	var propia := animador.get_animation(cual).duplicate() as Animation
	for i in propia.get_track_count():
		var de := propia.track_get_path(i).get_concatenated_subnames()
		if de == "Torreta" or de == "Canon":
			propia.track_set_enabled(i, false)
	var libro := AnimationLibrary.new()
	libro.add_animation("a", propia)
	animador.add_animation_library("propia", libro)
	animador.play("propia/a")
	_boca.bone_name = "Boca_Canon"
	_huesos.add_child(_boca)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 22.0
	q.material = Estallido._suma(Mancha.resplandor(), Color(5.0, 3.9, 2.6), true)
	_fogon.mesh = q
	_fogon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boca.add_child(_fogon)
	_luz.light_color = Color(1.0, 0.7, 0.4)
	_luz.omni_range = 60.0
	_boca.add_child(_luz)
	_humo = antiaerea._de_una(Mancha.HUMO, true, 12, 2.6, 9.0, Vector3.FORWARD, 14.0, Vector2(6, 30), Vector3(3, 1, 1), Color(0.55, 0.52, 0.47, 0.75))
	_humo.reparent(_boca, false)
	_humo.local_coords = true
	var chimenea := BoneAttachment3D.new()
	chimenea.bone_name = "Humo_Chimenea"
	_huesos.add_child(chimenea)
	var h := Humareda.new()
	h.alto = 60.0
	h.ancho = 5.0
	h.color = Color(0.16, 0.155, 0.15, 0.20)
	h.viento = Vector3(26, 0, 8)
	chimenea.add_child(h)
	h.local_coords = true
	# El hueso tiene Z para arriba
	h.basis = Basis(Vector3.RIGHT, PI * 0.5)
	((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2


func _process(delta: float) -> void:
	if not is_instance_valid(buque):
		queue_free()
		return
	_fogon.scale = (_fogon.scale * exp(-16.0 * delta)).max(Vector3.ONE * 0.001)
	_luz.light_energy = move_toward(_luz.light_energy, 0.0, 320.0 * delta)
	var h := _huesos.find_bone("Torreta")
	# El avión está siempre en el origen: hacia ahí, visto desde la torreta y en los ejes del modelo (X adelante, Z arriba)
	var quieta := _huesos.get_bone_parent(h)
	var base := _huesos.global_transform * _huesos.get_bone_global_pose(quieta) * _huesos.get_bone_rest(h)
	var va := base.affine_inverse() * vuelo.global_position
	var gira := atan2(va.y, va.x)
	# La superestructura no la deja tirar para atrás
	var puede := absf(gira) < 2.35
	_torreta = lerp_angle(_torreta, clampf(gira, -2.35, 2.35), 1.0 - exp(-2.2 * delta))
	_canon = lerpf(_canon, clampf(atan2(va.z, Vector2(va.x, va.y).length()), 0.0, 1.1), 1.0 - exp(-3.0 * delta))
	_huesos.set_bone_pose_rotation(h, (_huesos.get_bone_rest(h).basis * Basis(Vector3.BACK, _torreta)).get_rotation_quaternion())
	var c := _huesos.find_bone("Canon")
	_huesos.set_bone_pose_rotation(c, (_huesos.get_bone_rest(c).basis * Basis(Vector3.UP, -_canon)).get_rotation_quaternion())
	var lejos := va.length()
	if not antiaerea.tira or lejos > 4200.0:
		return
	_falta -= delta
	if _falta <= 0.0 and puede:
		_falta = cada * randf_range(0.8, 1.25)
		_fogon.scale = Vector3.ONE * clampf(lejos / 500.0, 1.0, 3.5)
		_luz.light_energy = 40.0
		_humo.restart()
		RuidosVuelo.de_lejos(&"canon_buque", buque.position, 1.8)
		antiaerea.pique_en_el_agua(buque.position + vuelo.lugar())
	if misiles > 0.0:
		_falta_misil -= delta
		if _falta_misil <= 0.0 and lejos > 900.0 and lejos < 3600.0:
			_falta_misil = misiles
			var l := _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("Lanzador")).origin
			antiaerea.lanzar_misil(l - vuelo.global_position + vuelo.lugar() + Vector3.UP * 2.0)
