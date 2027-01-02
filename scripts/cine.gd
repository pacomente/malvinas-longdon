class_name Cine
extends Camera3D
## La cámara de las escenas: planos con foco, que respiran como si alguien la llevara en la mano, y las franjas negras de cine.

const FRANJA := 0.105

## Cuánto se mueve en la mano.
var pulso := 1.0

var _de := Transform3D.IDENTITY
var _a := Transform3D.IDENTITY
var _campo := Vector2(40, 40)
var _foco: Variant = null
var _dura := 1.0
var _va := 0.0
var _enfoca := 2.0
## La cámara acompaña a esa cara si se mueve.
var _sigue: Interprete
var _estaba := Vector3.ZERO
## Lo que no se pierde de vista aunque la cámara lo pase de largo.
var _mira: Node3D
var _va_con: Node3D
var _corre := Vector3.ZERO
var _ruido := FastNoiseLite.new()
var _tiempo := 0.0
## Lo que sacude una explosión, de 0 a 1.
var _sacude := 0.0
var _franjas := CanvasLayer.new()
var _abiertas := 0.0
var _quiere := 0.0


func _ready() -> void:
	near = 0.03
	far = 900.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ruido.frequency = 0.5
	Sonidos.temblo.connect(func(fuerza: float) -> void: _sacude = maxf(_sacude, fuerza * (1.0 if Opciones.balanceo else 0.2)))
	var lente := CameraAttributesPractical.new()
	lente.dof_blur_far_enabled = true
	lente.dof_blur_near_enabled = true
	lente.dof_blur_amount = 0.075
	attributes = lente
	_franjas.layer = 0
	add_child(_franjas)
	for arriba: bool in [true, false]:
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.name = "Arriba" if arriba else "Abajo"
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_franjas.add_child(f)


## Un plano: desde dónde, hacia dónde y con cuánto campo, y adónde llega si se mueve. foco: un nodo o un punto.
func plano(desde: Vector3, hacia: Vector3, campo: float, foco: Variant, segundos := 8.0, hasta: Variant = null, hacia_fin: Variant = null, campo_fin := 0.0) -> void:
	_de = Transform3D(Basis.looking_at(hacia - desde), desde)
	var llega: Vector3 = hasta if hasta != null else desde
	_a = Transform3D(Basis.looking_at((hacia_fin if hacia_fin != null else hacia) - llega), llega)
	_campo = Vector2(campo, campo_fin if campo_fin > 0.0 else campo)
	_foco = foco
	_dura = segundos
	_va = 0.0
	_sigue = null
	_mira = null
	_va_con = null
	_corre = Vector3.ZERO
	_quiere = 1.0
	_enfoca = _a_cuanto()
	make_current()
	_acomodar(0.0)


## Después de pedir el plano: la cámara queda quieta en el lugar y gira para no perder lo que pasa.
func pasar_de_largo() -> void:
	_mira = _foco as Node3D


## Después de pedir el plano: la cámara va pegada a eso, como si volara al lado.
func ir_con(que: Node3D, estaba: Vector3) -> void:
	_va_con = que
	_estaba = estaba


## Después de pedir el plano: que no se le escape esa cara.
func seguir(a_quien: Interprete) -> void:
	_sigue = a_quien
	_estaba = a_quien.ojos()


## Cambia el foco sin cortar: de uno a otro.
func enfocar(a_quien: Variant) -> void:
	_foco = a_quien


func cerrar_franjas(si: bool, ya := false) -> void:
	_quiere = 1.0 if si else 0.0
	if ya:
		_abiertas = _quiere


func _a_cuanto() -> float:
	if _foco == null:
		return 6.0
	var punto: Vector3 = (_foco as Interprete).ojos() if _foco is Interprete else (_foco as Node3D).global_position if _foco is Node3D else _foco
	return maxf(0.2, -(global_transform.affine_inverse() * punto).z) if _va > 0.0 else _de.origin.distance_to(punto)


func _process(delta: float) -> void:
	_abiertas = move_toward(_abiertas, _quiere, delta * 1.4)
	var pantalla := get_viewport().get_visible_rect().size
	var alto := pantalla.y * FRANJA * smoothstep(0.0, 1.0, _abiertas)
	(_franjas.get_child(0) as ColorRect).size = Vector2(pantalla.x, alto)
	(_franjas.get_child(1) as ColorRect).position = Vector2(0, pantalla.y - alto)
	(_franjas.get_child(1) as ColorRect).size = Vector2(pantalla.x, alto + 1.0)
	if current:
		_acomodar(delta)


func _acomodar(delta: float) -> void:
	_va += delta
	_tiempo += delta
	var t := smoothstep(0.0, 1.0, clampf(_va / _dura, 0.0, 1.0)) * 0.6 + clampf(_va / _dura, 0.0, 1.0) * 0.4
	var lugar := _de.interpolate_with(_a, t)
	if _sigue:
		_corre = _corre.lerp((_sigue.ojos() - _estaba) * 0.85, 1.0 - exp(-2.6 * delta))
		lugar.origin += _corre
	if _va_con:
		lugar.origin += (_va_con.global_position - _estaba) * 0.93
	if _mira:
		lugar.origin = _de.origin.lerp(_a.origin, clampf(_va / _dura, 0.0, 1.0))
		lugar.basis = Basis.looking_at(_mira.global_position + Vector3(9, 0, 14) - lugar.origin)
	fov = lerpf(_campo.x, _campo.y, t)
	# Con poco campo el mismo temblor se nota más
	var mano := pulso * (0.35 if not Opciones.balanceo else 1.0) * fov / 40.0
	lugar.basis = lugar.basis * Basis.from_euler(Vector3(_ruido.get_noise_2d(_tiempo, 0.0), _ruido.get_noise_2d(_tiempo, 50.0), _ruido.get_noise_2d(_tiempo * 0.7, 90.0) * 0.6) * 0.017 * mano)
	lugar.origin += lugar.basis * Vector3(_ruido.get_noise_2d(_tiempo * 0.7, 130.0), _ruido.get_noise_2d(_tiempo * 0.8, 170.0), 0.0) * 0.010 * mano
	_sacude = maxf(0.0, _sacude - delta / Temblor.SEGUNDOS)
	if _sacude > 0.0:
		lugar.basis = lugar.basis * Basis.from_euler(Vector3(sin(_tiempo * 71.0), sin(_tiempo * 53.0 + 1.0), sin(_tiempo * 61.0 + 2.0)) * 0.022 * _sacude * _sacude)
	global_transform = lugar
	_enfoca = lerpf(_enfoca, _a_cuanto(), 1.0 - exp(-3.2 * delta))
	var lente := attributes as CameraAttributesPractical
	var campo := tan(deg_to_rad(fov) * 0.5)
	# Cuanto más cerca y más cerrado, menos profundidad de foco
	var hondo := clampf(_enfoca * _enfoca * 0.20 * campo / 0.2, 0.10, 40.0)
	lente.dof_blur_far_distance = _enfoca + hondo
	lente.dof_blur_far_transition = maxf(0.4, _enfoca * 2.2)
	lente.dof_blur_near_enabled = _enfoca - hondo > 0.08
	lente.dof_blur_near_distance = maxf(0.05, _enfoca - hondo * 0.9)
	lente.dof_blur_near_transition = maxf(0.05, (_enfoca - hondo) * 0.7)
