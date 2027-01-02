class_name InterpreteDePie
extends Interprete
## Uno de los cuatro, parado o caminando con el fusil colgado de la correa. La cara es la misma que cuando está sentado; el cuerpo lo mueven las grabaciones de actores.

signal llego

## Metros por segundo a los que la marcha pisa sin patinar.
const PASO := 1.1
const GIRA := 4.0
const BUFANDA := Vector3(0, -0.05, -0.012)

## Devuelve la altura del suelo en ese lugar (x, z). La pone la escena.
var suelo: Callable

var _animador: AnimationPlayer
var _cabeza: LookAtModifier3D
var _camino: Array[Vector2] = []
var _rapidez := PASO
var _frente: Variant = null


func _ready() -> void:
	super()
	cuerpo.active = false
	_animador = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	for a: String in ["MarchaCorrea", "ParadoCorrea"]:
		_animador.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_animador.play("ParadoCorrea")
	_cabeza = Cuello.en(_esqueleto)
	_cabeza.influence = 0.0
	_colgar_el_fusil()
	_bajar_la_bufanda()


## Con el cuello derecho, la bufanda le taparía la boca.
func _bajar_la_bufanda() -> void:
	var equipo := _modelo.find_child("Equipo", true, false) as MeshInstance3D
	var de := equipo.mesh as ArrayMesh
	var malla := ArrayMesh.new()
	for s in de.get_surface_count():
		var a := de.surface_get_arrays(s)
		if de.surface_get_material(s).resource_name == "bufanda":
			a[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, BUFANDA) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lejanas(de, s), _formato(a))
		malla.surface_set_material(s, de.surface_get_material(s))
	equipo.mesh = malla


func _colgar_el_fusil() -> void:
	var hueso := _esqueleto.find_bone("fal")
	var a := BoneAttachment3D.new()
	a.bone_name = "fal"
	_esqueleto.add_child(a)
	var fusil := Caminante.FUSIL.instantiate() as Node3D
	fusil.transform = _esqueleto.get_bone_global_rest(hueso).affine_inverse()
	a.add_child(fusil)


## Camina por esos puntos (x, z). Avisa con llego.
func ir_por(camino: Array[Vector2], rapidez := PASO) -> void:
	_camino = camino.duplicate()
	_rapidez = rapidez
	_frente = null
	_animador.play("MarchaCorrea", 0.45, rapidez / PASO)


## Llega de una vez, sin caminar: para cuando se adelanta la escena.
func poner_en(donde: Vector2, mira: Vector3) -> void:
	_camino.clear()
	global_position = Vector3(donde.x, suelo.call(donde.x, donde.y), donde.y)
	rotation.y = atan2(mira.x - donde.x, mira.z - donde.y)
	_frente = null
	_animador.play("ParadoCorrea", 0.0)


func caminando() -> bool:
	return not _camino.is_empty()


## Gira el cuerpo hacia ese punto, parado.
func dar_frente(punto: Vector3) -> void:
	_frente = punto


## La cabeza sigue a ese nodo; con null vuelve a lo que haga el cuerpo. cuanto va de 0 a 1.
func mirar(a_quien: Node3D, cuanto := 0.75) -> void:
	if a_quien:
		_cabeza.target_node = _cabeza.get_path_to(a_quien)
	create_tween().tween_property(_cabeza, "influence", cuanto if a_quien else 0.0, 0.7).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	super(delta)
	if _camino.is_empty():
		if _frente != null:
			_girar(_frente - global_position, delta)
		return
	var va := _camino[0] - Vector2(global_position.x, global_position.z)
	if va.length() < 0.12:
		_camino.pop_front()
		if _camino.is_empty():
			_animador.play("ParadoCorrea", 0.5)
			llego.emit()
		return
	var paso := va.normalized() * minf(_rapidez * delta, va.length())
	var en := Vector2(global_position.x, global_position.z) + paso
	global_position = Vector3(en.x, lerpf(global_position.y, suelo.call(en.x, en.y), 1.0 - exp(-12.0 * delta)), en.y)
	_girar(Vector3(va.x, 0, va.y), delta)


func _girar(hacia: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(hacia.x, hacia.z), 1.0 - exp(-GIRA * delta))
