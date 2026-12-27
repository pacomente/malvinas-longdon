class_name Caida
extends SkeletonModifier3D
## Un cuerpo que se desploma por su propio peso: cada articulación cae, tira de las otras y se apoya en el suelo o en las piedras que hay.
## Arranca en la postura y con la velocidad que traía, así ninguna caída es igual a otra. El fusil se le va de las manos.

const GRAVEDAD := 9.8
const CUERPO := 1 | 4
const VUELTAS := 7
## Cuánto conserva la velocidad en cada paso, en el aire y arrastrándose.
const AIRE := 0.992
const ROCE := 0.62
const SE_DUERME := 3.4
## Cuánto aguantan las piernas antes de aflojarse del todo.
const AFLOJA := 0.32
## Al caer se estira: a qué fracción de su largo quedan por lo menos las piernas y la espalda, y en cuánto tiempo.
const ESTIRA := Vector2(0.35, 1.3)
const ESTIRADO := {"foot_l": 0.86, "foot_r": 0.74, "upperarm_l": 0.93, "upperarm_r": 0.93}
## Con cuánta fuerza sigue de largo el pecho mientras no llega al suelo.
const VUELCA := 5.5
## Articulación, y a qué altura del suelo queda apoyada.
const PUNTOS := {"pelvis": 0.12, "spine_03": 0.13, "neck_01": 0.09, "head": 0.12, "upperarm_l": 0.09, "upperarm_r": 0.09, "lowerarm_l": 0.05, "lowerarm_r": 0.05, "hand_l": 0.04, "hand_r": 0.04,
	"thigh_l": 0.10, "thigh_r": 0.10, "calf_l": 0.07, "calf_r": 0.07, "foot_l": 0.06, "foot_r": 0.06, "ball_l": 0.03, "ball_r": 0.03}
## Los que están siempre a la misma distancia.
const PALOS := [["pelvis", "thigh_l"], ["pelvis", "thigh_r"], ["thigh_l", "thigh_r"], ["pelvis", "spine_03"], ["spine_03", "neck_01"], ["spine_03", "upperarm_l"], ["spine_03", "upperarm_r"], ["upperarm_l", "upperarm_r"], ["neck_01", "upperarm_l"], ["neck_01", "upperarm_r"], ["neck_01", "head"],
	["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["foot_l", "ball_l"], ["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["foot_r", "ball_r"], ["culata", "cano"]]
## Los que no se pueden acercar ni alejar más que esto, respecto de como estaban de pie: la espalda, el cuello, las rodillas, los codos y los tobillos.
const TOPES := [["thigh_l", "upperarm_l", 0.72, 1.12], ["thigh_r", "upperarm_r", 0.72, 1.12], ["thigh_l", "upperarm_r", 0.78, 1.1], ["thigh_r", "upperarm_l", 0.78, 1.1], ["pelvis", "neck_01", 0.86, 1.03], ["spine_03", "head", 0.88, 1.03], ["head", "upperarm_l", 0.72, 1.25], ["head", "upperarm_r", 0.72, 1.25],
	["thigh_l", "foot_l", 0.42, 1.0], ["thigh_r", "foot_r", 0.42, 1.0], ["upperarm_l", "hand_l", 0.55, 1.2], ["upperarm_r", "hand_r", 0.55, 1.2], ["calf_l", "ball_l", 0.9, 1.08], ["calf_r", "ball_r", 0.9, 1.08], ["calf_l", "calf_r", 0.55, 3.0], ["foot_l", "foot_r", 0.35, 4.0], ["hand_l", "pelvis", 0.6, 3.0], ["hand_r", "pelvis", 0.6, 3.0]]
## Qué hueso va de un punto a otro, y de quién depende.
const HUESOS := [["upperarm_l", "lowerarm_l", "spine_03"], ["lowerarm_l", "hand_l", "upperarm_l"], ["upperarm_r", "lowerarm_r", "spine_03"], ["lowerarm_r", "hand_r", "upperarm_r"], ["thigh_l", "calf_l", "pelvis"], ["calf_l", "foot_l", "thigh_l"], ["foot_l", "ball_l", "calf_l"], ["thigh_r", "calf_r", "pelvis"], ["calf_r", "foot_r", "thigh_r"], ["foot_r", "ball_r", "calf_r"], ["neck_01", "head", "spine_03"]]

signal quieto

## La postura en la que quedó, cuando ya no se mueve.
var postura: Array[Transform3D] = []

var arma := "l1a1"
var boca := Vector3.ZERO
var _puntos: Dictionary[String, Vector3] = {}
var _antes: Dictionary[String, Vector3] = {}
var _nacio: Dictionary[String, Vector3] = {}
var _palos: Array = []
var _topes: Array = []
## Los huesos como estaban al empezar, en el mundo.
var _huesos: Array[Transform3D] = []
var _reloj := 0.0
var _empuje := Vector3.ZERO
var _velocidad := Vector3.ZERO
var _listo := false
var _frente := Vector3.ZERO
var _vuelca := Vector3.ZERO


## velocidad: la que traía. empuje: hacia dónde y con cuánta fuerza lo tiró el golpe, en metros por segundo.
static func en(soldado: Soldado, velocidad: Vector3, empuje: Vector3, punta: Vector3) -> Caida:
	var c := Caida.new()
	c._velocidad = velocidad
	c._empuje = empuje
	c.boca = punta
	soldado.esqueleto().add_child(c)
	return c


func _physics_process(delta: float) -> void:
	if not _listo or _reloj > SE_DUERME:
		return
	_reloj += delta
	_caer(delta)


func _arrancar(esqueleto: Skeleton3D) -> void:
	_listo = true
	var mundo := esqueleto.global_transform
	for i in esqueleto.get_bone_count():
		_huesos.append(mundo * esqueleto.get_bone_global_pose(i))
	for nombre: String in PUNTOS:
		_puntos[nombre] = _huesos[esqueleto.find_bone(nombre)].origin
	var fusil := mundo * Punteria.donde(esqueleto, arma)
	_puntos["cano"] = fusil * boca
	_puntos["culata"] = fusil * (boca - Vector3(0, 0, 1.08))
	_nacio = _puntos.duplicate()
	_frente = mundo.basis.z.normalized()
	var de_pie := func(a: String, b: String) -> float:
		return esqueleto.get_bone_global_rest(esqueleto.find_bone(a)).origin.distance_to(esqueleto.get_bone_global_rest(esqueleto.find_bone(b)).origin)
	for p: Array in PALOS:
		_palos.append([p[0], p[1], (_puntos[p[0]] as Vector3).distance_to(_puntos[p[1]])])
	for t: Array in TOPES:
		var largo: float = de_pie.call(t[0], t[1])
		var estirado: float = ESTIRADO.get(t[1], t[2]) if t[0] in ["thigh_l", "thigh_r"] else t[2]
		_topes.append([t[0], t[1], largo * t[2], largo * t[3], largo * maxf(estirado, t[2])])
	_vuelca = (_velocidad * 0.5 + _empuje) * Vector3(1, 0, 1)
	if _vuelca.length() < 0.2:
		_vuelca = _frente
	_vuelca = _vuelca.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
	# El golpe entra por el pecho; las piernas casi no se enteran. Un poco de giro, para que no caiga derecho
	var gira := Vector3.UP * randf_range(-1.6, 1.6)
	var paso := 1.0 / Engine.physics_ticks_per_second
	for nombre: String in _puntos:
		var alto := clampf((_puntos[nombre].y - _puntos["foot_l"].y) / 1.3, 0.0, 1.0)
		var v := _velocidad + _empuje * alto * alto + gira.cross(_puntos[nombre] - _puntos["pelvis"])
		if nombre in ["cano", "culata"]:
			v += Vector3(randf_range(-0.7, 0.7), randf_range(0.2, 0.9), randf_range(-0.7, 0.7))
		_antes[nombre] = _puntos[nombre] - v * paso


func _caer(delta: float) -> void:
	var espacio := get_skeleton().get_world_3d().direct_space_state
	var aguanta := clampf(1.0 - _reloj / AFLOJA, 0.0, 1.0)
	for nombre: String in _puntos:
		var p := _puntos[nombre]
		var v := (p - _antes[nombre]) * AIRE
		_antes[nombre] = p
		# Primero aflojan las rodillas: el pecho y la cabeza bajan después
		var pesa := 1.0 - aguanta * (0.55 if nombre in ["pelvis", "spine_03", "neck_01", "head", "upperarm_l", "upperarm_r"] else 0.0)
		if nombre in ["spine_03", "neck_01", "head", "upperarm_l", "upperarm_r"] and _reloj < 1.5 and p.y - _puntos["pelvis"].y > 0.12:
			v += _vuelca * VUELCA * delta * delta
		_puntos[nombre] = p + v + Vector3.DOWN * GRAVEDAD * pesa * delta * delta
	var estira := smoothstep(ESTIRA.x, ESTIRA.y, _reloj)
	for vuelta in VUELTAS:
		for t: Array in _palos:
			_acomodar(t[0], t[1], t[2], t[2])
		for t: Array in _topes:
			_acomodar(t[0], t[1], lerpf(t[2], t[4], estira), t[3])
		_doblar("thigh_l", "calf_l", "foot_l", 1.0)
		_doblar("thigh_r", "calf_r", "foot_r", 1.0)
	for nombre: String in _puntos:
		var alto: float = PUNTOS.get(nombre, 0.03)
		var p := _puntos[nombre]
		var arriba := maxf(p.y, _antes[nombre].y) + 0.45
		var toque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, arriba, p.z), p + Vector3.DOWN * alto, CUERPO))
		if toque.is_empty():
			continue
		var falta: float = alto - (p - (toque.position as Vector3)).dot(toque.normal)
		if falta > 0.0:
			var sale := p + (toque.normal as Vector3) * minf(falta, 0.12)
			var corre := (sale - _antes[nombre]).slide(toque.normal) * ROCE
			_puntos[nombre] = sale
			_antes[nombre] = sale - corre


func _acomodar(a: String, b: String, menos: float, mas: float) -> void:
	var d := _puntos[b] - _puntos[a]
	var largo := d.length()
	if largo < 0.001 or (largo >= menos and largo <= mas):
		return
	var corre := d * (largo - clampf(largo, menos, mas)) / largo * 0.5
	_puntos[a] += corre
	_puntos[b] -= corre


## La rodilla no se dobla para el otro lado.
func _doblar(cadera: String, rodilla: String, pie: String, cuanto: float) -> void:
	var adelante := _base_de("pelvis", "thigh_r", "thigh_l", "spine_03").z
	var eje := (_puntos[pie] - _puntos[cadera]).normalized()
	var sale := (_puntos[rodilla] - _puntos[cadera]).slide(eje)
	var atras := sale.dot(adelante)
	if atras < 0.0:
		_puntos[rodilla] -= adelante * atras * 0.6 * cuanto
		_puntos[pie] += adelante * atras * 0.3 * cuanto


## Los ejes de la cadera o del pecho: de un costado al otro, y para arriba.
func _base_de(centro: String, derecha: String, izquierda: String, arriba: String, de := _puntos) -> Basis:
	var x := (de[izquierda] - de[derecha]).normalized()
	var y := (de[arriba] - de[centro]).slide(x).normalized()
	return Basis(x, y, x.cross(y))


func _process_modification_with_delta(_delta: float) -> void:
	var esqueleto := get_skeleton()
	if not _listo:
		_arrancar(esqueleto)
		return
	# Entre un paso y el siguiente, para que no salte
	var k := Engine.get_physics_interpolation_fraction() if _reloj < SE_DUERME else 1.0
	var ahora: Dictionary[String, Vector3] = {}
	for nombre: String in _puntos:
		ahora[nombre] = _antes[nombre].lerp(_puntos[nombre], k)
	var gira := {}
	gira["pelvis"] = _base_de("pelvis", "thigh_r", "thigh_l", "spine_03", ahora) * _base_de("pelvis", "thigh_r", "thigh_l", "spine_03", _nacio).inverse()
	gira["spine_03"] = _base_de("spine_03", "upperarm_r", "upperarm_l", "neck_01", ahora) * _base_de("spine_03", "upperarm_r", "upperarm_l", "neck_01", _nacio).inverse()
	for h: Array in HUESOS:
		var base: Basis = gira[h[2]]
		var iba := (base * (_nacio[h[1]] - _nacio[h[0]])).normalized()
		var va := (ahora[h[1]] - ahora[h[0]]).normalized()
		gira[h[0]] = Basis(Quaternion(iba, va)) * base if absf(iba.dot(va)) < 0.99999 else base
	var medio := Quaternion((gira["pelvis"] as Basis).orthonormalized())
	var pecho := Quaternion((gira["spine_03"] as Basis).orthonormalized())
	gira["spine_01"] = Basis(medio.slerp(pecho, 0.33))
	gira["spine_02"] = Basis(medio.slerp(pecho, 0.66))
	gira["head"] = gira["neck_01"]
	var fusil := (_nacio["cano"] - _nacio["culata"]).normalized()
	gira[arma] = Basis(Quaternion(fusil, (ahora["cano"] - ahora["culata"]).normalized()))
	var al_esqueleto := esqueleto.global_transform.affine_inverse()
	for i in esqueleto.get_bone_count():
		var nombre := esqueleto.get_bone_name(i)
		var padre := esqueleto.get_bone_parent(i)
		if gira.has(nombre):
			var donde: Vector3
			if nombre == arma:
				donde = ahora["culata"] + (gira[nombre] as Basis) * (_huesos[i].origin - _nacio["culata"])
			elif ahora.has(nombre):
				donde = ahora[nombre]
			else:
				donde = esqueleto.global_transform * esqueleto.get_bone_global_pose(padre) * (_huesos[padre].affine_inverse() * _huesos[i].origin)
			esqueleto.set_bone_global_pose(i, al_esqueleto * Transform3D((gira[nombre] as Basis) * _huesos[i].basis, donde))
		elif padre >= 0:
			# Lo demás (manos, dedos, clavículas, piezas del fusil) sigue pegado a su hueso
			esqueleto.set_bone_global_pose(i, esqueleto.get_bone_global_pose(padre) * (_huesos[padre].affine_inverse() * _huesos[i]))
	if _reloj > SE_DUERME and postura.is_empty():
		for i in esqueleto.get_bone_count():
			postura.append(esqueleto.get_bone_global_pose(i))
		quieto.emit.call_deferred()

