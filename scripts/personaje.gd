class_name Personaje
extends Interactuable
## Alguien con quien se habla apretando E. Mientras no está habilitado, no aparece el cartel.
## Si tiene modelo, también se mueve: animaciones por nombre y la cabeza que sigue a alguien.

signal hablado(personaje: Personaje)

const MEZCLA := 0.45
## Metros por segundo de la animación Caminar.
const PASO := 1.15

@export var nombre := ""
## Primera línea de su charla en la tabla de diálogos.
@export var charla := ""
@export var habilitado := false
@export var modelo: Node3D
## A qué altura tiene la cara, medida desde este nodo.
@export var altura_cara := 0.45
## Animación con la que arranca.
@export var animacion := ""

## La cara, para que mueva la boca al hablar y parpadee.
var cara: Cara

var _animador: AnimationPlayer
var _cabeza: LookAtModifier3D


func _ready() -> void:
	if modelo == null:
		return
	_animador = modelo.find_children("*", "AnimationPlayer")[0]
	for a in _animador.get_animation_list():
		_animador.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	animar(animacion)
	cara = Cara.en(modelo)


func texto() -> String:
	return "Hablar con %s" % (nombre.to_lower() if nombre in ["Mamá", "Papá"] else nombre) if habilitado else ""


func usar() -> void:
	if habilitado:
		hablado.emit(self)


func animar(cual: String, repetir := true, escala := 1.0) -> void:
	if _animador:
		_animador.speed_scale = escala
	if _animador and cual != "" and _animador.current_animation != cual:
		_animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
		_animador.play(cual, MEZCLA)


func animando(cual: String) -> bool:
	return _animador != null and _animador.current_animation == cual


## Camina en línea recta hasta ese punto, a paso normal, y se queda quieto. Se puede esperar con await.
func caminar_hasta(punto: Vector3, rapidez := PASO, al_llegar := "Quieto") -> void:
	var d := (punto - global_position) * Vector3(1, 0, 1)
	animar("Caminar", true, rapidez / PASO)
	var giro := create_tween()
	giro.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(d.x, d.z)), 0.45).set_trans(Tween.TRANS_SINE)
	var t := create_tween()
	t.tween_property(self, "global_position", punto, d.length() / rapidez)
	await t.finished
	animar(al_llegar)


## Gira el cuerpo hacia ese punto.
func girar_hacia(punto: Vector3, segundos := 0.8) -> void:
	var d := punto - global_position
	create_tween().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(d.x, d.z)), segundos).set_trans(Tween.TRANS_SINE)


## Sube o baja la sonrisa, si el modelo tiene esa forma en la cara.
func sonreir(cuanto: float, segundos: float) -> void:
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D"):
		if malla.find_blend_shape_by_name("Sonrisa") >= 0:
			create_tween().tween_property(malla, "blend_shapes/Sonrisa", cuanto, segundos)


## La cabeza acompaña a ese punto, sin girar más de lo que puede un cuello. Con null vuelve a su lugar.
func seguir_con_la_mirada(a_quien: Node3D) -> void:
	if _cabeza == null:
		_cabeza = Cuello.en(modelo.find_children("*", "Skeleton3D")[0])
	_cabeza.target_node = _cabeza.get_path_to(a_quien) if a_quien else NodePath()

