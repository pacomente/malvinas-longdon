extends SceneTree
## Pasa las animaciones de heridos que trajo el autor al esqueleto de los soldados del juego, y las guarda en assets/animaciones/heridos.res.
## godot --headless --path . -s res://herramientas/calzar_heridos.gd -- /ruta/Soldado_Animado.glb

const DESTINO := "res://assets/animaciones/heridos.res"
const MODELO := "res://assets/modelos/britanico.glb"
const CAMINO := "Esqueleto_001/Skeleton3D"
const CUADROS := 30.0
const NOMBRES := {"Hit_Fall": "HeridoCae", "Wounded_Side_Loop": "HeridoDeCostado", "Wounded_Back_Loop": "HeridoBocaArriba", "Wounded_Sit_Leg_Loop": "HeridoSentado", "Wounded_Crawl_Loop": "HeridoSeArrastra", "Wounded_Limp_Loop": "HeridoRenguea", "Call_Help": "HeridoPideAyuda", "Death": "HeridoSeQueda"}
## Hacia qué hueso apunta cada uno: los dos cuerpos descansan con los brazos en distinto ángulo.
const HACIA := {"upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf", "calf": "foot", "foot": "ball", "index_01": "index_02", "middle_01": "middle_02", "ring_01": "ring_02", "pinky_01": "pinky_02", "thumb_01": "thumb_02"}


func _init() -> void:
	var estado := GLTFState.new()
	var documento := GLTFDocument.new()
	documento.append_from_file(OS.get_cmdline_user_args()[0], estado)
	var actor := documento.generate_scene(estado, CUADROS)
	var cuerpo := (load(MODELO) as PackedScene).instantiate()
	root.add_child(actor)
	root.add_child(cuerpo)
	await process_frame
	var de := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var a := cuerpo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var toca := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var biblioteca := AnimationLibrary.new()
	for nombre: String in toca.get_animation_list():
		biblioteca.add_animation(_como_se_llama(nombre), _pasar(toca, nombre, de, a))
		if nombre.contains("Limp"):
			biblioteca.add_animation("HeridoDelHombro", _pasar(toca, nombre, de, a, 0.2))
	print(biblioteca.get_animation_list(), " ", error_string(ResourceSaver.save(biblioteca, DESTINO, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _como_se_llama(nombre: String) -> String:
	for n: String in NOMBRES:
		if nombre.trim_prefix("A_Soldado_") in [n, n.trim_suffix("_Loop")]:
			return NOMBRES[n]
	return nombre


## doblado: cuánto conserva de lo encorvado. Al que llevan del hombro le dobla la espalda la otra animación, la de los brazos.
func _pasar(toca: AnimationPlayer, nombre: String, de: Skeleton3D, a: Skeleton3D, doblado := 1.0) -> Animation:
	var suya := toca.get_animation(nombre)
	var nueva := Animation.new()
	nueva.length = suya.length
	var en_bucle := not (nombre.contains("Fall") or nombre.contains("Help") or nombre.contains("Death"))
	nueva.loop_mode = Animation.LOOP_LINEAR if en_bucle else Animation.LOOP_NONE
	var acomoda := _acomodar(de, a)
	var pistas := {}
	for h in a.get_bone_count():
		var hueso := a.get_bone_name(h)
		if hueso.begins_with("l1a1"):
			continue
		pistas[h] = nueva.add_track(Animation.TYPE_ROTATION_3D)
		nueva.track_set_path(pistas[h], NodePath("%s:%s" % [CAMINO, hueso]))
	var cadera := a.find_bone("pelvis")
	var lugar := nueva.add_track(Animation.TYPE_POSITION_3D)
	nueva.track_set_path(lugar, NodePath("%s:pelvis" % CAMINO))
	var escala := _pierna(a) / _pierna(de)
	toca.play(nombre)
	for c in int(round(suya.length * CUADROS)) + 1:
		var t := minf(c / CUADROS, suya.length)
		toca.seek(minf(t, suya.length - 0.0001), true)
		var giros: Array[Quaternion] = []
		for h in a.get_bone_count():
			var padre := a.get_bone_parent(h)
			var de_arriba := giros[padre] if padre >= 0 else Quaternion.IDENTITY
			var suyo := de.find_bone(a.get_bone_name(h))
			var giro := de_arriba * a.get_bone_rest(h).basis.get_rotation_quaternion()
			if suyo >= 0:
				giro = de.get_bone_global_pose(suyo).basis.get_rotation_quaternion() * (acomoda[h] as Quaternion)
			if doblado < 1.0 and a.get_bone_name(h) in ["pelvis", "spine_01", "spine_02"]:
				var derecho := de_arriba * a.get_bone_rest(h).basis.get_rotation_quaternion()
				giro = derecho.slerp(giro, 0.5 if a.get_bone_name(h) == "pelvis" else doblado)
			giros.append(giro.normalized())
			if pistas.has(h):
				nueva.rotation_track_insert_key(pistas[h], t, (de_arriba.inverse() * giro).normalized())
		var raiz := a.get_bone_parent(cadera)
		var donde := de.get_bone_global_pose(de.find_bone("pelvis")).origin * escala
		nueva.position_track_insert_key(lugar, t, a.get_bone_global_rest(raiz).affine_inverse() * donde)
	nueva.compress()
	return nueva


## Lo que hay que girar cada hueso de él para que quede como el nuestro, con los dos en descanso.
func _acomodar(de: Skeleton3D, a: Skeleton3D) -> Dictionary:
	var r := {}
	for h in a.get_bone_count():
		var hueso := a.get_bone_name(h)
		var suyo := de.find_bone(hueso)
		if suyo < 0:
			continue
		var alinea := Quaternion.IDENTITY
		var base := hueso.trim_suffix("_l").trim_suffix("_r")
		if HACIA.has(base):
			var otro: String = HACIA[base] + hueso.right(2)
			var va := (a.get_bone_global_rest(a.find_bone(otro)).origin - a.get_bone_global_rest(h).origin).normalized()
			var iba := (de.get_bone_global_rest(de.find_bone(otro)).origin - de.get_bone_global_rest(suyo).origin).normalized()
			alinea = Quaternion(va, iba)
		r[h] = de.get_bone_global_rest(suyo).basis.get_rotation_quaternion().inverse() * alinea * a.get_bone_global_rest(h).basis.get_rotation_quaternion()
	return r


func _pierna(e: Skeleton3D) -> float:
	return e.get_bone_global_rest(e.find_bone("pelvis")).origin.y
