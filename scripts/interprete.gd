class_name Interprete
extends Node3D
## Uno de los cuatro, sentado y actuando: el cuerpo de soldado, su cara, la actuación y el vapor de la boca.
## El nodo mira hacia +Z y su origen es el suelo donde está sentado.

const CUERPO: PackedScene = preload("res://assets/modelos/beto_pozo.glb")
const VAPOR_HASTA := 9.0

@export var nombre := ""
## De qué modelo salen las formas de la cara (con sonrisa), y de cuál la piel sucia de Malvinas.
@export var formas: PackedScene
@export var piel: PackedScene

var cara: Cara
var cuerpo := Actuacion.new()
## Con qué densidad se le ve el vapor. 0 no echa.
var vapor := 0.022

var _esqueleto: Skeleton3D
var _modelo: Node3D
var _sopla := randf_range(0.5, 2.5)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_modelo = CUERPO.instantiate()
	for parte: String in ["Fal", "Mochila"]:
		(_modelo.find_child(parte, true, false) as Node3D).hide()
	_poner_cara()
	add_child(_modelo)
	_esqueleto = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	var animador: AnimationPlayer = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	animador.get_animation("Sentado").loop_mode = Animation.LOOP_LINEAR
	animador.play("Sentado")
	cara = Cara.en(_modelo)
	cara.tirita = true
	cuerpo.actor = animador
	cuerpo.cara = cara
	_esqueleto.add_child(cuerpo)


## Cambia la cara del modelo por la suya. Las mallas de todos comparten los nombres de los huesos.
func _poner_cara() -> void:
	var nueva := formas.instantiate()
	var de := nueva.find_child("Cara", true, false) as MeshInstance3D
	var a := _modelo.find_child("Cara", true, false) as MeshInstance3D
	a.mesh = de.mesh.duplicate() as Mesh
	a.skin = de.skin
	var sucia := piel.instantiate()
	var con := sucia.find_child("Cara", true, false) as MeshInstance3D
	for i in mini(a.mesh.get_surface_count(), con.mesh.get_surface_count()):
		a.mesh.surface_set_material(i, con.mesh.surface_get_material(i))
	nueva.free()
	sucia.free()


func _process(delta: float) -> void:
	if vapor <= 0.0 or not is_visible_in_tree():
		return
	_sopla -= delta
	if _sopla > 0.0:
		return
	var habla := cara.hablando()
	_sopla = randf_range(0.7, 1.3) if habla else 60.0 / cuerpo.respira * randf_range(0.9, 1.1)
	var camara := get_viewport().get_camera_3d()
	if camara and camara.global_position.distance_to(boca().origin) < VAPOR_HASTA:
		Aliento.soplar(get_parent(), boca().origin, boca().basis.z.normalized(), vapor * (1.3 if habla else 1.0))


func boca() -> Transform3D:
	return _en_la_cabeza(Vector3(0, 0.05, 0.14))


## Entre los dos ojos: adonde lo miran y adonde enfoca la cámara.
func ojos() -> Vector3:
	return _en_la_cabeza(Vector3(0, 0.115, 0.11)).origin


## Un lugar de la cabeza, como si estuviera derecha.
func _en_la_cabeza(corrido: Vector3) -> Transform3D:
	var reposo := _esqueleto.get_bone_global_rest(_esqueleto.find_bone("head"))
	return cuerpo.hueso("head") * reposo.affine_inverse() * Transform3D(Basis.IDENTITY, reposo.origin + corrido)


func mostrar_parte(cual: String, si: bool) -> void:
	(_modelo.find_child(cual, true, false) as Node3D).visible = si
