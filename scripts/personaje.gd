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
var _movimiento: Tween
var _giro_movimiento: Tween


func _ready() -> void:
	if modelo == null:
		return
	var animadores := modelo.find_children("*", "AnimationPlayer")
	if animadores.is_empty():
		push_warning("Personaje '%s': el modelo no contiene un AnimationPlayer." % nombre)
		return
	_animador = animadores[0] as AnimationPlayer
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
	if escala <= 0.0:
		push_warning("Personaje '%s': la velocidad de animación debe ser mayor que cero." % nombre)
		return
	if _animador:
		_animador.speed_scale = escala
	if not _animador or cual == "" or _animador.current_animation == cual:
		return
	if not _animador.has_animation(cual):
		push_warning("Personaje '%s': no existe la animación '%s'." % [nombre, cual])
		return
	_animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
	_animador.play(cual, MEZCLA)


func animando(cual: String) -> bool:
	return _animador != null and _animador.current_animation == cual


## Camina en línea recta hasta ese punto, a paso normal, y se queda quieto. Se puede esperar con await.
func caminar_hasta(punto: Vector3, rapidez := PASO, al_llegar := "Quieto") -> void:
	var d := (punto - global_position) * Vector3(1, 0, 1)
	if rapidez <= 0.0:
		push_warning("Personaje '%s': caminar_hasta necesita una rapidez mayor que cero." % nombre)
		return
	if d.length_squared() <= 0.0001:
		animar(al_llegar)
		return
	if _movimiento and _movimiento.is_valid():
		_movimiento.kill()
	if _giro_movimiento and _giro_movimiento.is_valid():
		_giro_movimiento.kill()
	animar("Caminar", true, rapidez / PASO)
	_giro_movimiento = create_tween()
	_giro_movimiento.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(d.x, d.z)), 0.45).set_trans(Tween.TRANS_SINE)
	var movimiento := create_tween()
	_movimiento = movimiento
	movimiento.tween_property(self, "global_position", punto, d.length() / rapidez)
	while is_instance_valid(self) and movimiento.is_valid() and movimiento.is_running():
		await get_tree().process_frame
	if is_instance_valid(self) and _movimiento == movimiento:
		_movimiento = null
		animar(al_llegar)


## Gira el cuerpo hacia ese punto.
func girar_hacia(punto: Vector3, segundos := 0.8) -> void:
	var d := punto - global_position
	if d.length_squared() <= 0.0001:
		return
	if _giro_movimiento and _giro_movimiento.is_valid():
		_giro_movimiento.kill()
	_giro_movimiento = create_tween()
	_giro_movimiento.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(d.x, d.z)), segundos).set_trans(Tween.TRANS_SINE)


## Sube o baja la sonrisa, si el modelo tiene esa forma en la cara.
func sonreir(cuanto: float, segundos: float) -> void:
	if modelo == null:
		return
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D"):
		if malla.find_blend_shape_by_name("Sonrisa") >= 0:
			create_tween().tween_property(malla, "blend_shapes/Sonrisa", cuanto, segundos)


## La cabeza acompaña a ese punto, sin girar más de lo que puede un cuello. Con null vuelve a su lugar.
func seguir_con_la_mirada(a_quien: Node3D) -> void:
	if modelo == null:
		return
	if _cabeza == null:
		var esqueletos := modelo.find_children("*", "Skeleton3D")
		if esqueletos.is_empty():
			push_warning("Personaje '%s': el modelo no contiene un Skeleton3D para seguir la mirada." % nombre)
			return
		_cabeza = Cuello.en(esqueletos[0] as Skeleton3D)
	if _cabeza:
		_cabeza.target_node = _cabeza.get_path_to(a_quien) if a_quien else NodePath()

