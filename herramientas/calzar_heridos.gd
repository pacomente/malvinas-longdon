extends SceneTree
## Pasa las escenas de heridos, armadas con capturas de personas reales (herramientas/heridos/escenas.py), al esqueleto de los soldados del juego. Las guarda en assets/animaciones/heridos.res.
## godot --headless --path . -s res://herramientas/calzar_heridos.gd -- /ruta/escenas.json

const DESTINO := "res://assets/animaciones/heridos.res"
const MODELO := "res://assets/modelos/britanico.glb"
const CAMINO := "Esqueleto_001/Skeleton3D"
const CUADROS := 30.0
## Qué hueso de la captura mueve a cada uno de los nuestros.
const DE := {"pelvis": "root", "spine_01": "lowerback", "spine_02": "upperback", "spine_03": "thorax", "neck_01": "lowerneck", "head": "head",
	"clavicle_l": "lclavicle", "upperarm_l": "lhumerus", "lowerarm_l": "lradius", "hand_l": "lhand", "thigh_l": "lfemur", "calf_l": "ltibia", "foot_l": "lfoot", "ball_l": "ltoes",
	"clavicle_r": "rclavicle", "upperarm_r": "rhumerus", "lowerarm_r": "rradius", "hand_r": "rhand", "thigh_r": "rfemur", "calf_r": "rtibia", "foot_r": "rfoot", "ball_r": "rtoes"}
## Hacia dónde apunta cada uno: la captura descansa con los brazos en cruz y las piernas abiertas.
const HACIA := {"upperarm": ["lowerarm", "humerus", "radius"], "lowerarm": ["hand", "radius", "wrist"], "hand": ["middle_01", "hand", "fingers"], "thigh": ["calf", "femur", "tibia"], "calf": ["foot", "tibia", "foot"]}
## A qué altura del suelo se apoya cada articulación.
const APOYO := {"pelvis": 0.12, "spine_03": 0.12, "head": 0.09, "upperarm_l": 0.08, "upperarm_r": 0.08, "lowerarm_l": 0.045, "lowerarm_r": 0.045, "hand_l": 0.03, "hand_r": 0.03, "middle_01_l": 0.015, "middle_01_r": 0.015, "calf_l": 0.06, "calf_r": 0.06, "foot_l": 0.06, "foot_r": 0.06, "ball_l": 0.007, "ball_r": 0.007}

var _a: Skeleton3D
var _datos: Dictionary
var _acomoda := {}
var _dedos := {}


func _init() -> void:
	_datos = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var cuerpo := (load(MODELO) as PackedScene).instantiate()
	root.add_child(cuerpo)
	await process_frame
	_a = cuerpo.find_children("*", "Skeleton3D", true, false)[0]
	_acomodar()
	_leer_dedos(cuerpo.find_children("*", "AnimationPlayer", true, false)[0])
	var biblioteca := AnimationLibrary.new()
	for nombre: String in _datos.escenas:
		biblioteca.add_animation(nombre, _pasar(nombre, _datos.escenas[nombre]))
	print(biblioteca.get_animation_list(), " ", error_string(ResourceSaver.save(biblioteca, DESTINO, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _pasar(nombre: String, d: Dictionary) -> Animation:
	var n := (d.q as Array).size()
	var huesos: Array = _datos.huesos
	var escala: float = _largo("thigh_l", "calf_l", "foot_l") / _suyo("lfemur", "ltibia", "lfoot")
	# La postura entera de cada cuadro, y cuánto hay que levantarla para que nada atraviese el suelo ni quede flotando
	var cuadros: Array = []
	var bajo := PackedFloat32Array()
	for c in n:
		var giros: Array[Quaternion] = []
		var lugares: Array[Vector3] = []
		for h in _a.get_bone_count():
			var hueso := _a.get_bone_name(h)
			var padre := _a.get_bone_parent(h)
			var arriba := giros[padre] if padre >= 0 else Quaternion.IDENTITY
			var giro := arriba * (_dedos.get(h, _a.get_bone_rest(h).basis.get_rotation_quaternion()) as Quaternion)
			if DE.has(hueso):
				var q: Array = d.q[c][huesos.find(DE[hueso])]
				giro = Quaternion(q[0], q[1], q[2], q[3]).normalized() * (_acomoda[h] as Quaternion)
			giros.append(giro.normalized())
			lugares.append(lugares[padre] + arriba * _a.get_bone_rest(h).origin if padre >= 0 else _a.get_bone_rest(h).origin)
		var p: Array = d.p[c]
		var cadera := Vector3(p[0], p[1], p[2]) * escala
		var corre := cadera - lugares[_a.find_bone("pelvis")]
		var mas_bajo := INF
		for hueso: String in APOYO:
			mas_bajo = minf(mas_bajo, lugares[_a.find_bone(hueso)].y + corre.y - APOYO[hueso])
		cuadros.append([giros, cadera])
		bajo.append(mas_bajo)
	bajo = _alisar(bajo, 4, d.bucle)
	var anda := PackedVector2Array()
	if d.anda:
		var x := PackedFloat32Array()
		var z := PackedFloat32Array()
		for c: Array in cuadros:
			x.append(c[1].x)
			z.append(c[1].z)
		x = _alisar(x, 9, false)
		z = _alisar(z, 9, false)
		for c in n:
			anda.append(Vector2(x[c] - x[0], z[c] - z[0]))
	var nueva := Animation.new()
	nueva.length = (n - 1) / CUADROS
	nueva.loop_mode = Animation.LOOP_LINEAR if d.bucle else Animation.LOOP_NONE
	var pistas := {}
	for h in _a.get_bone_count():
		if not _a.get_bone_name(h).begins_with("l1a1"):
			pistas[h] = nueva.add_track(Animation.TYPE_ROTATION_3D)
			nueva.track_set_path(pistas[h], NodePath("%s:%s" % [CAMINO, _a.get_bone_name(h)]))
	var lugar := nueva.add_track(Animation.TYPE_POSITION_3D)
	nueva.track_set_path(lugar, NodePath("%s:pelvis" % CAMINO))
	var raiz := _a.get_bone_global_rest(_a.get_bone_parent(_a.find_bone("pelvis"))).affine_inverse()
	var antes := {}
	for c in n:
		var giros: Array[Quaternion] = cuadros[c][0]
		for h: int in pistas:
			var padre := _a.get_bone_parent(h)
			var q := ((giros[padre].inverse() if padre >= 0 else Quaternion.IDENTITY) * giros[h]).normalized()
			if antes.has(h) and (antes[h] as Quaternion).dot(q) < 0.0:
				q = -q
			antes[h] = q
			nueva.rotation_track_insert_key(pistas[h], c / CUADROS, q)
		var donde: Vector3 = cuadros[c][1]
		donde.y -= bajo[c]
		if d.anda:
			donde -= Vector3(anda[c].x, 0, anda[c].y)
		nueva.position_track_insert_key(lugar, c / CUADROS, raiz * donde)
	nueva.compress()
	if d.anda:
		# Lo que se desplaza va aparte: lo camina el soldado, pisando el suelo que haya
		nueva.set_meta("anda", anda)
	print(nombre, "  ", snappedf(nueva.length, 0.1), " s  corrige de ", snappedf(Array(bajo).min(), 0.01), " a ", snappedf(Array(bajo).max(), 0.01), "  anda ", anda[-1] if anda else Vector2.ZERO)
	return nueva


func _alisar(v: PackedFloat32Array, cuanto: int, da_la_vuelta: bool) -> PackedFloat32Array:
	for pasada in 2:
		var r := PackedFloat32Array()
		for i in v.size():
			var s := 0.0
			for k in range(-cuanto, cuanto + 1):
				s += v[posmod(i + k, v.size())] if da_la_vuelta else v[clampi(i + k, 0, v.size() - 1)]
			r.append(s / (cuanto * 2 + 1))
		v = r
	return v


## Lo que hay que girar cada hueso nuestro para que quede como el de la captura en cruz.
func _acomodar() -> void:
	for h in _a.get_bone_count():
		var hueso := _a.get_bone_name(h)
		if not DE.has(hueso):
			continue
		var alinea := Quaternion.IDENTITY
		var base := hueso.trim_suffix("_l").trim_suffix("_r")
		if HACIA.has(base):
			var lado := hueso.right(1)
			var va := (_a.get_bone_global_rest(_a.find_bone(HACIA[base][0] + "_" + lado)).origin - _a.get_bone_global_rest(h).origin).normalized()
			alinea = Quaternion(va, (_reposo(lado + HACIA[base][2]) - _reposo(lado + HACIA[base][1])).normalized())
		_acomoda[h] = alinea * _a.get_bone_global_rest(h).basis.get_rotation_quaternion()


## Las capturas no traen dedos: van flojos, a medio cerrar, como en una pose que ya tenemos.
func _leer_dedos(toca: AnimationPlayer) -> void:
	var quieto := toca.get_animation("Caminar")
	for t in quieto.get_track_count():
		var hueso := quieto.track_get_path(t).get_concatenated_subnames()
		if quieto.track_get_type(t) == Animation.TYPE_ROTATION_3D and hueso.get_slice("_", 0) in ["index", "middle", "ring", "pinky", "thumb"]:
			_dedos[_a.find_bone(hueso)] = quieto.rotation_track_interpolate(t, 0.0)
	print("dedos ", _dedos.size())


func _reposo(hueso: String) -> Vector3:
	var p: Array = _datos.reposo[(_datos.huesos as Array).find(hueso)]
	return Vector3(p[0], p[1], p[2])


func _suyo(a: String, b: String, c: String) -> float:
	return _reposo(a).distance_to(_reposo(b)) + _reposo(b).distance_to(_reposo(c))


func _largo(a: String, b: String, c: String) -> float:
	var p := [a, b, c].map(func(x: String) -> Vector3: return _a.get_bone_global_rest(_a.find_bone(x)).origin)
	return p[0].distance_to(p[1]) + p[1].distance_to(p[2])
