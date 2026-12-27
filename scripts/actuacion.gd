class_name Actuacion
extends SkeletonModifier3D
## El cuerpo de alguien sentado que actúa: respira, tirita, mueve la cabeza, usa las manos y cambia de postura sin cortes.
## Trabaja encima del movimiento "Sentado": las manos y los pies van a un lugar y el brazo o la pierna los acompañan.
## Encima se le suman los movimientos chicos de un actor (los de estar parado y escuchar de la biblioteca Rocketbox), que son los que hacen que no parezca un muñeco.

## Cada postura de las manos: dónde va la muñeca, hacia dónde apuntan los dedos, hacia dónde mira la palma, hacia dónde va el codo y cuánto se cierra la mano (0 a 1).
## Son de la izquierda, en los ejes del modelo (x a su izquierda, y arriba, z adelante); la derecha es el espejo, salvo que tenga la suya.
const POSTURAS := {
	"brasas": [Vector3(0.085, 0.50, 0.40), Vector3(-0.10, 0.10, 1.0), Vector3(-0.10, -0.85, 0.50), Vector3(1.0, -0.7, -0.2), 0.12],
	"frotar": [Vector3(0.026, 0.50, 0.33), Vector3(-0.05, 0.45, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(1.0, -0.5, -0.1), 0.20],
	"soplar": [Vector3(0.050, 0.60, 0.215), Vector3(-0.42, 1.0, 0.05), Vector3(-0.65, 0.1, -0.75), Vector3(1.0, -0.8, 0.2), 0.42],
	"abrazo": [Vector3(-0.085, 0.425, 0.125), Vector3(-1.0, 0.15, -0.35), Vector3(-0.2, -0.1, -1.0), Vector3(0.8, -1.0, 0.25), 0.60],
	"rodillas": [Vector3(0.115, 0.455, 0.27), Vector3(-0.25, -0.85, 0.55), Vector3(-0.55, -0.35, -0.75), Vector3(1.0, -0.1, -0.2), 0.40],
	"juntas": [Vector3(0.040, 0.455, 0.30), Vector3(-0.55, -0.30, 0.75), Vector3(-0.65, -0.55, -0.35), Vector3(1.0, -0.4, -0.2), 0.55],
	"abierta": [Vector3(0.190, 0.475, 0.31), Vector3(0.20, 0.15, 1.0), Vector3(-0.45, 0.85, 0.10), Vector3(1.0, -0.9, -0.3), 0.28],
	"pecho": [Vector3(0.045, 0.470, 0.135), Vector3(-0.95, 0.30, 0.0), Vector3(0.05, 0.0, -1.0), Vector3(1.0, -0.7, 0.1), 0.30],
	"falda": [Vector3(0.060, 0.235, 0.115), Vector3(-0.80, -0.20, 0.55), Vector3(-0.2, -0.75, -0.55), Vector3(1.0, -0.2, -0.4), 0.45],
	"al_lado": [Vector3(0.330, 0.060, 0.02), Vector3(0.45, -0.20, 0.90), Vector3(-0.1, -1.0, 0.0), Vector3(0.6, 0.2, -1.0), 0.15],
}
## La muñeca se pide respecto de la cabeza, porque la cabeza se mueve: el tubo de la radio en la oreja.
const EN_LA_OREJA := [Vector3(0.135, -0.025, 0.105), Vector3(-0.15, 0.55, -0.85), Vector3(-1.0, -0.05, 0.10), Vector3(0.5, -1.0, 0.45), 0.72]
## Las manos sobre el casco, encogido: también va con la cabeza.
const EN_EL_CASCO := [Vector3(0.163, 0.085, 0.052), Vector3(-0.80, 0.54, -0.12), Vector3(-0.58, -0.80, -0.10), Vector3(0.7, -1.0, 0.75), 0.42]
const LADOS := {"l": 1.0, "r": -1.0}
const DEDOS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
## Cuánto dobla cada falange con la mano cerrada, en radianes.
const CIERRA := [1.05, 1.35, 0.95]
const COLUMNA: Array[String] = ["spine_01", "spine_02", "spine_03"]
const SUMADOS: Array[String] = ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r"]
const CUELLO_COSTADO := 1.15
## Más abajo de esto el casco le tapa la cara.
const CUELLO_ALTO := Vector2(-0.36, 0.62)

## Cuánto se tira para atrás la espalda, en radianes: 0 sentado, 0.9 recostado.
var recostado := 0.0
## Inclinación del torso: x adelante, y giro a su izquierda, z de costado. En radianes.
var torso := Vector3.ZERO
## Cuánto tirita (0 a 1), cuántas veces respira por minuto y cuánto se le nota.
var tirita := 0.5
var respira := 15.0
var hondo := 1.0
## Cuánto se le suma del movimiento del actor.
var vida := 1.0
## Cuánto acompaña con el cuerpo lo que dice. Lo mueve solo mientras habla la cara.
var enfasis := 1.0
## Dónde apoya cada pie, en los ejes del modelo. Se cambian de a poco.
var pie_l := Vector3(0.15, 0.09, 0.44)
var pie_r := Vector3(-0.19, 0.09, 0.40)
## Ladeo de la cabeza, en radianes.
var ladeo := 0.0
var cara: Cara
## De qué animador y de qué movimiento salen los gestos chicos.
var actor: AnimationPlayer
var movimiento := "ParadoSin_1"
## Se queda quieto en ese momento del reloj; para las pruebas.
var reloj := randf() * 40.0

## Avisa que el cuerpo ya quedó acomodado en este cuadro: es el momento de poner lo que lleva en la mano.
signal acomodado

var _e: Skeleton3D
var _h := {}
var _manos := {}
var _quedo := {}
var _costumbre := Vector3.ZERO
var _mira: Variant = null
var _vista := Vector2.ZERO
var _va := Vector2.ZERO
var _vista_v := Vector2.ZERO
var _apuro := 2.6
var _recostado := 0.0
var _torso := Vector3.ZERO
var _pies := [Vector3(0.15, 0.09, 0.44), Vector3(-0.19, 0.09, 0.40)]
var _ladeo := 0.0
var _hablando := 0.0
var _golpe := 0.0
var _ruido := FastNoiseLite.new()
var _pistas := {}
var _mirada_suelta := 0.0
var _desvio := Vector2.ZERO


## Una mano que va de una postura a otra: guarda la de antes, la de ahora y cuánto falta.
class Mano:
	var antes: Array = []
	var ahora: Array = []
	var paso := 1.0
	var tarda := 1.0
	## Lugar del mundo que tiene que tocar, en vez del de la postura.
	var lugar: Variant = null
	var en_la_cabeza := false
	var frota := false


func _ready() -> void:
	_e = get_skeleton()
	for i in _e.get_bone_count():
		_h[_e.get_bone_name(i)] = i
	_ruido.seed = randi()
	_ruido.frequency = 0.35
	for lado: String in LADOS:
		var m := Mano.new()
		m.ahora = _de_ese_lado(POSTURAS["rodillas"], lado)
		m.antes = m.ahora
		_manos[lado] = m


# --- Lo que se le pide

## Las dos manos a esa postura, en esos segundos.
func manos(cual: String, segundos := 1.1) -> void:
	for lado: String in LADOS:
		mano(lado, cual, segundos)


## Una mano a esa postura: "l" es la izquierda del personaje. "oreja" lleva el tubo de la radio y "casco" tapa la cabeza.
func mano(lado: String, cual: String, segundos := 1.1) -> void:
	_mandar(lado, _de_ese_lado(EN_LA_OREJA if cual == "oreja" else EN_EL_CASCO if cual == "casco" else POSTURAS[cual], lado), segundos)
	var m: Mano = _manos[lado]
	m.en_la_cabeza = cual in ["oreja", "casco"]
	m.frota = cual == "frotar"


## Una mano a ese lugar del mundo, con los dedos y la palma hacia esos lados (también del mundo).
func tocar(lado: String, donde: Vector3, dedos: Vector3, palma: Vector3, segundos := 1.2, cierra := 0.2) -> void:
	var al_modelo := _e.global_transform.affine_inverse()
	_mandar(lado, [al_modelo * donde, al_modelo.basis * dedos, al_modelo.basis * palma, Vector3(LADOS[lado], -0.6, -0.3), cierra], segundos)


func _mandar(lado: String, a: Array, segundos: float) -> void:
	var m: Mano = _manos[lado]
	m.antes = _mezcla(m)
	m.ahora = a
	m.paso = 0.0
	m.tarda = maxf(segundos, 0.01)
	m.en_la_cabeza = false
	m.frota = false


## La cabeza va hacia ese nodo o ese punto. Con null mira al frente. apuro: cuán rápido gira.
func mirar(a_quien: Variant, apuro := 2.6) -> void:
	_mira = a_quien
	_apuro = apuro


## Todo en su lugar ya, sin transición: al empezar un plano.
func asentar() -> void:
	for m: Mano in _manos.values():
		m.paso = 1.0
	_recostado = recostado
	_torso = torso
	_ladeo = ladeo
	_pies = [pie_l, pie_r]
	_apuntar(0.0)
	_vista = _va
	_vista_v = Vector2.ZERO


## Dónde quedó la muñeca de ese lado, en el mundo.
func muneca(lado: String) -> Transform3D:
	return hueso("hand_" + lado)


## Dónde quedó un hueso, en el mundo. El esqueleto vuelve solo a la pose de la animación, por eso se guarda.
func hueso(cual: String) -> Transform3D:
	return _e.global_transform * (_quedo.get(cual, _e.get_bone_global_pose(_h[cual])) as Transform3D)


# --- Cada cuadro

func _process_modification_with_delta(delta: float) -> void:
	reloj += delta
	var sigue := 1.0 - exp(-2.2 * delta)
	_recostado = lerpf(_recostado, recostado, sigue)
	_torso = _torso.lerp(torso, sigue)
	_ladeo = lerpf(_ladeo, ladeo, sigue)
	_pies[0] = (_pies[0] as Vector3).lerp(pie_l, sigue)
	_pies[1] = (_pies[1] as Vector3).lerp(pie_r, sigue)
	var habla := cara != null and cara.hablando()
	_hablando = move_toward(_hablando, 1.0 if habla else 0.0, delta * 2.5)
	# El énfasis sube y baja con lo que dice, no a un ritmo fijo
	_golpe = maxf(0.0, _ruido.get_noise_2d(reloj * 5.5, 90.0)) * 2.2 * _hablando * enfasis
	_cadera()
	_espalda()
	_pierna("l", _pies[0])
	_pierna("r", _pies[1])
	_cabeza(delta)
	for lado: String in LADOS:
		_brazo(lado, delta)
	for cual: String in ["head", "hand_l", "hand_r"]:
		_quedo[cual] = _e.get_bone_global_pose(_h[cual])
	acomodado.emit()


func _girar(hueso: String, giro: Basis) -> void:
	var p := _e.get_bone_global_pose(_h[hueso])
	_e.set_bone_global_pose(_h[hueso], Transform3D(giro * p.basis, p.origin))


func _cadera() -> void:
	var p := _e.get_bone_global_pose(_h["pelvis"])
	var peso := _ruido.get_noise_2d(reloj * 0.35, 10.0) * 0.012 * vida
	p.origin += Vector3(peso, 0, -0.02 * _recostado)
	_e.set_bone_global_pose(_h["pelvis"], Transform3D(Basis(Vector3.RIGHT, -_recostado * 0.62) * p.basis, p.origin))


func _espalda() -> void:
	var u := reloj * TAU * respira / 60.0
	# Entra más rápido de lo que sale
	var aire := sin(u + 0.45 * sin(u))
	var escalofrio := pow(maxf(0.0, sin(reloj * TAU / 5.3 + sin(reloj * 0.7) * 2.0)), 3.0)
	var tiembla := sin(reloj * TAU * 9.7) * tirita * (0.0018 + 0.0085 * escalofrio)
	var sumado := _actuado()
	for i in 3:
		var hueso := COLUMNA[i]
		var parte: float = [0.42, 0.33, 0.25][i]
		var lento := Vector3(_ruido.get_noise_2d(reloj * 0.6, 20.0 + i), _ruido.get_noise_2d(reloj * 0.5, 30.0 + i), _ruido.get_noise_2d(reloj * 0.45, 40.0 + i)) * 0.045 * vida
		var g := _torso * parte + lento + Vector3(_golpe * 0.030 * parte, 0, 0)
		g.x += -aire * 0.016 * hondo * (0.4 + 0.6 * i / 2.0) + tiembla
		g.x -= _recostado * 0.16 * parte
		_girar(hueso, Basis.from_euler(Vector3(g.x, g.y, g.z)))
		_sumar(hueso, sumado)
	for lado: String in LADOS:
		# Los hombros suben al tomar aire y quedan encogidos por el frío
		var sube: float = (0.020 * aire * hondo + 0.09 * tirita + 0.10 * escalofrio * tirita) * LADOS[lado]
		_girar("clavicle_" + lado, Basis(Vector3.BACK, sube + tiembla))
		_sumar("clavicle_" + lado, sumado)


## El movimiento del actor en este momento, como giro de cada hueso respecto de su primer cuadro.
func _actuado() -> Dictionary:
	var sale := {}
	if actor == null or vida <= 0.0 or not actor.has_animation(movimiento):
		return sale
	var a := actor.get_animation(movimiento)
	if not _pistas.has(movimiento):
		var pistas := {}
		for i in a.get_track_count():
			var hueso := String(a.track_get_path(i).get_concatenated_subnames())
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and hueso in SUMADOS:
				pistas[hueso] = i
		_pistas[movimiento] = pistas
	# Va y vuelve: así no salta al terminar
	var t := pingpong(reloj, a.length)
	for hueso: String in _pistas[movimiento]:
		var i: int = _pistas[movimiento][hueso]
		sale[hueso] = a.rotation_track_interpolate(i, 0.0).inverse() * a.rotation_track_interpolate(i, t)
	return sale


func _sumar(hueso: String, sumado: Dictionary) -> void:
	if sumado.has(hueso):
		_e.set_bone_pose_rotation(_h[hueso], _e.get_bone_pose_rotation(_h[hueso]) * Quaternion.IDENTITY.slerp(sumado[hueso], 0.55 * vida))


## Lleva un hueso de tres a un lugar: hombro, codo y muñeca, o cadera, rodilla y tobillo.
func _alcanzar(arriba: String, medio: String, punta: String, meta: Vector3, codo: Vector3) -> void:
	var a := _e.get_bone_global_pose(_h[arriba])
	var b := _e.get_bone_global_pose(_h[medio]).origin
	var c := _e.get_bone_global_pose(_h[punta]).origin
	var la := a.origin.distance_to(b)
	var lb := b.distance_to(c)
	var va := meta - a.origin
	var d := clampf(va.length(), absf(la - lb) + 0.01, (la + lb) * 0.997)
	var eje := va.normalized()
	var lejos := (la * la - lb * lb + d * d) / (2.0 * d)
	var alto := sqrt(maxf(la * la - lejos * lejos, 0.0))
	var para := (codo - eje * codo.dot(eje)).normalized()
	var nuevo := a.origin + eje * lejos + para * alto
	_girar(arriba, Basis(Quaternion((b - a.origin).normalized(), (nuevo - a.origin).normalized())))
	var m := _e.get_bone_global_pose(_h[medio])
	c = _e.get_bone_global_pose(_h[punta]).origin
	_girar(medio, Basis(Quaternion((c - m.origin).normalized(), (a.origin + eje * d - m.origin).normalized())))


func _pierna(lado: String, pie: Vector3) -> void:
	var antes := _e.get_bone_global_pose(_h["foot_" + lado]).basis
	# La rodilla no está clavada: se abre y se cierra apenas
	var abre := _ruido.get_noise_2d(reloj * 0.5, 60.0 + LADOS[lado]) * 0.05 * vida
	_alcanzar("thigh_" + lado, "calf_" + lado, "foot_" + lado, pie, Vector3(LADOS[lado] * (0.22 + abre), 1.0, 0.25))
	var p := _e.get_bone_global_pose(_h["foot_" + lado])
	# Con la pierna estirada apoya el talón
	var estira := smoothstep(0.48, 0.70, pie.z)
	_e.set_bone_global_pose(_h["foot_" + lado], Transform3D(Basis(Vector3.RIGHT, -0.75 * estira) * antes, p.origin))


## Hacia dónde tiene que mirar: costado y alto, en los ejes del modelo.
func _apuntar(delta: float) -> void:
	var cabeza := _e.get_bone_global_pose(_h["head"]).origin + Vector3(0, 0.115, 0.05)
	var hacia := Vector3(0, -0.12, 1)
	if _mira != null and (not _mira is Object or is_instance_valid(_mira)):
		var punto: Vector3 = (_mira as Node3D).global_position if _mira is Node3D else _mira
		if _mira is Interprete:
			punto = (_mira as Interprete).ojos()
		hacia = _e.global_transform.affine_inverse() * punto - cabeza
	# Nadie sostiene la mirada todo el tiempo: se le va a un costado y vuelve
	_mirada_suelta -= delta
	if _mirada_suelta < 0.0:
		_mirada_suelta = randf_range(1.4, 4.2)
		_desvio = Vector2(randf_range(-0.10, 0.10), randf_range(-0.09, 0.03)) * vida if randf() < 0.6 else Vector2.ZERO
	_va = Vector2(clampf(atan2(hacia.x, hacia.z), -CUELLO_COSTADO, CUELLO_COSTADO), clampf(atan2(hacia.y, Vector2(hacia.x, hacia.z).length()), CUELLO_ALTO.x, CUELLO_ALTO.y)) + _desvio


func _cabeza(delta: float) -> void:
	_apuntar(delta)
	# Un resorte: arranca suave, se pasa apenas y se acomoda
	_vista_v += ((_va - _vista) * _apuro * _apuro - _vista_v * 1.75 * _apuro) * minf(delta, 0.05)
	_vista += _vista_v * minf(delta, 0.05)
	var sumado := _actuado()
	var chico := Vector3.ZERO
	if sumado.has("head"):
		chico = (Quaternion.IDENTITY.slerp(sumado["head"], 0.5 * vida) as Quaternion).get_euler()
	# Del actor interesa el temblor, no para dónde miraba él: se le saca lo que dura
	_costumbre = _costumbre.lerp(chico, 1.0 - exp(-0.9 * delta))
	chico = (chico - _costumbre).limit_length(0.14)
	var asiente := _golpe * 0.085 + tirita * 0.004 * sin(reloj * TAU * 9.7)
	var niega := _ruido.get_noise_2d(reloj * 2.2, 70.0) * 0.10 * _hablando * enfasis
	var reposo := _e.get_bone_global_rest(_h["head"]).basis
	var meta := Basis(Vector3.UP, _vista.x + niega + chico.y) * Basis(Vector3.RIGHT, -_vista.y + asiente + chico.x) * Basis(Vector3.BACK, _ladeo + chico.z + _ruido.get_noise_2d(reloj * 0.8, 80.0) * 0.05 * vida) * reposo
	var c := _e.get_bone_global_pose(_h["head"])
	var falta := Quaternion((meta * c.basis.inverse()).orthonormalized())
	_girar("neck_01", Basis(Quaternion.IDENTITY.slerp(falta, 0.5)))
	c = _e.get_bone_global_pose(_h["head"])
	_e.set_bone_global_pose(_h["head"], Transform3D(meta, c.origin))


func _de_ese_lado(p: Array, lado: String) -> Array:
	var espejo := Vector3(LADOS[lado], 1, 1)
	return [p[0] * espejo, p[1] * espejo, p[2] * espejo, p[3] * espejo, p[4]]


func _mezcla(m: Mano) -> Array:
	var t := smoothstep(0.0, 1.0, m.paso)
	var sale := []
	for i in 5:
		sale.append(lerp(m.antes[i], m.ahora[i], t))
	# Entre dos posturas la mano hace un arco: no va en línea recta
	var arco: float = (m.antes[0] as Vector3).distance_to(m.ahora[0]) * 0.22 * sin(PI * t)
	sale[0] += Vector3(0, arco * 0.5, arco)
	return sale


func _brazo(lado: String, delta: float) -> void:
	var m: Mano = _manos[lado]
	m.paso = minf(m.paso + delta / m.tarda, 1.0)
	var p := _mezcla(m)
	var s: float = LADOS[lado]
	var meta: Vector3 = p[0]
	if m.en_la_cabeza:
		var cabeza := _e.get_bone_global_pose(_h["head"])
		var de_pie := cabeza.basis * _e.get_bone_global_rest(_h["head"]).basis.inverse()
		var t := smoothstep(0.0, 1.0, m.paso)
		meta = (p[0] as Vector3).lerp(cabeza.origin + de_pie * (m.ahora[0] as Vector3), t)
		for i in [1, 2]:
			p[i] = (p[i] as Vector3).lerp(de_pie * (m.ahora[i] as Vector3), t)
	else:
		# Las manos acompañan al torso cuando se inclina o respira
		var pecho := _e.get_bone_global_pose(_h["spine_03"])
		var quieto := Vector3(0, 0.334, -0.158)
		meta += (pecho.origin - quieto) * Vector3(1, 0.6, 0.7) * 0.8
	var temblor := Vector3(sin(reloj * TAU * 9.1 + s), sin(reloj * TAU * 8.3), 0) * 0.0016 * tirita
	meta += temblor + Vector3(_ruido.get_noise_2d(reloj * 0.8, 100.0 + s), _ruido.get_noise_2d(reloj * 0.7, 110.0 + s), _ruido.get_noise_2d(reloj * 0.6, 120.0 + s)) * 0.020 * vida
	if not m.en_la_cabeza and not m.frota:
		meta += Vector3(s * 0.010, 0.030, 0.022) * _golpe
		# Al hablar, cada mano va por su lado, sin compás
		var habla := _hablando * enfasis * (1.0 if p[4] < 0.4 else 0.35)
		var va := Vector3(_ruido.get_noise_2d(reloj * 2.6, 200.0 + s * 9.0), _ruido.get_noise_2d(reloj * 3.1, 220.0 + s * 9.0), _ruido.get_noise_2d(reloj * 2.3, 240.0 + s * 9.0)) * habla
		meta += va * Vector3(0.10, 0.12, 0.10)
		var gira := Basis.from_euler(Vector3(va.y * 1.1, va.x * 0.9, va.z * 1.2))
		p[1] = gira * (p[1] as Vector3)
		p[2] = gira * (p[2] as Vector3)
	if m.frota:
		meta.z += sin(reloj * TAU * 1.7) * 0.030 * s * smoothstep(0.3, 1.0, m.paso) * (0.55 + 0.45 * sin(reloj * 1.3))
	_alcanzar("upperarm_" + lado, "lowerarm_" + lado, "hand_" + lado, meta, p[3])
	_palma(lado, (p[1] as Vector3).normalized(), (p[2] as Vector3).normalized())
	_dedos(lado, p[4])


## Orienta la mano, y reparte parte del giro en el antebrazo para que la manga no se retuerza.
func _palma(lado: String, dedos: Vector3, palma: Vector3) -> void:
	var reposo := _e.get_bone_global_rest(_h["hand_" + lado])
	var f := (_e.get_bone_global_rest(_h["middle_01_" + lado]).origin - reposo.origin).normalized()
	var s := _e.get_bone_global_rest(_h["index_01_" + lado]).origin - _e.get_bone_global_rest(_h["pinky_01_" + lado]).origin
	var n: Vector3 = (f.cross(s) * LADOS[lado]).normalized()
	palma = (palma - dedos * palma.dot(dedos)).normalized()
	var giro := Basis(dedos, palma, dedos.cross(palma)) * Basis(f, n, f.cross(n)).inverse()
	var meta := giro * reposo.basis
	var mano_ := _e.get_bone_global_pose(_h["hand_" + lado])
	var antebrazo := _e.get_bone_global_pose(_h["lowerarm_" + lado])
	var eje := antebrazo.basis.y.normalized()
	var falta := Quaternion((meta * mano_.basis.inverse()).orthonormalized())
	var torcido := 2.0 * atan2(Vector3(falta.x, falta.y, falta.z).dot(eje), falta.w)
	_girar("lowerarm_" + lado, Basis(eje, wrapf(torcido, -PI, PI) * 0.5))
	mano_ = _e.get_bone_global_pose(_h["hand_" + lado])
	_e.set_bone_global_pose(_h["hand_" + lado], Transform3D(meta, mano_.origin))


func _dedos(lado: String, cierra: float) -> void:
	var mano_ := _e.get_bone_global_pose(_h["hand_" + lado])
	var de_reposo := mano_.basis * _e.get_bone_global_rest(_h["hand_" + lado]).basis.inverse()
	var i_ := _e.get_bone_global_rest(_h["index_01_" + lado]).origin
	var p_ := _e.get_bone_global_rest(_h["pinky_01_" + lado]).origin
	var eje: Vector3 = de_reposo * ((i_ - p_).normalized()) * LADOS[lado]
	for d in DEDOS.size():
		var dobla := cierra + _ruido.get_noise_2d(reloj * 0.9, 130.0 + d * 7.0 + LADOS[lado]) * 0.16 * vida
		if d == 0:
			dobla *= 0.45
		# En reposo el modelo tiene los dedos en abanico: se arriman al del medio
		var junta := Basis()
		if d > 0:
			junta = Basis(Quaternion.IDENTITY.slerp(Quaternion(_hacia_donde(DEDOS[d], lado), _hacia_donde("middle", lado)), 0.75))
		var suma := 0.0
		for k in 3:
			suma += CIERRA[k] * clampf(dobla, 0.0, 1.0)
			var nombre := "%s_0%d_%s" % [DEDOS[d], k + 1, lado]
			var hueso := _e.get_bone_global_pose(_h[nombre])
			_e.set_bone_global_pose(_h[nombre], Transform3D(Basis(eje.normalized(), suma) * de_reposo * junta * _e.get_bone_global_rest(_h[nombre]).basis, hueso.origin))


func _hacia_donde(dedo: String, lado: String) -> Vector3:
	return (_e.get_bone_global_rest(_h["%s_02_%s" % [dedo, lado]]).origin - _e.get_bone_global_rest(_h["%s_01_%s" % [dedo, lado]]).origin).normalized()
