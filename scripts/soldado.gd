class_name Soldado
extends Node3D
## El soldado visto de afuera. Las piernas y el torso se animan por separado, así puede caminar y recargar a la vez.

const PIERNAS: Array[String] = ["Quieto", "Caminar", "CaminarAtras", "Trotar", "Esprintar", "Lateral", "LateralDerecha", "Agachado", "AgachadoCaminar", "AgachadoAtras", "Tierra", "Arrastrarse", "ArrastrarseAtras"]
const AL_REVES := {"CaminarAtras": "Caminar", "LateralDerecha": "Lateral", "AgachadoAtras": "AgachadoCaminar", "ArrastrarseAtras": "Arrastrarse"}
const TORSOS: Array[String] = ["Apuntar", "Bajo", "Correr", "Recargar", "Tierra", "TierraRecargar", "Arrastrar", "Golpe", "DelHombro"]
const DE_UNA_VEZ: Array[String] = ["Recargar", "TierraRecargar", "Golpe", "CaerAtras", "CaerAdelante"]
## De cuerpo entero. No los tienen todos los modelos.
const CAIDAS: Array[String] = ["CaerAtras", "CaerAdelante", "Herido"]

## Movimientos que no vienen en todos los modelos. El esqueleto es el mismo, así que se los prestan.
const PRESTADAS := {"Esprintar": ["res://assets/modelos/carrera.glb", "Correr"], "CaerAtras": ["res://assets/modelos/britanico.glb", "CaerAtras"], "CaerAdelante": ["res://assets/modelos/britanico.glb", "CaerAdelante"]}

## La que lleva en las manos al empezar.
@export var arma_inicial := "fal"

static var _prestamos := {}

var _arbol := AnimationTree.new()
var _punteria := Punteria.new()
var _piernas := ""
var _faltan: Array[String] = []
var _torso := ""
var _arma := "fal"
var _con_mochila := false
var _esqueleto: Skeleton3D
var _reproductor: AnimationPlayer


func _ready() -> void:
	var esqueletos := find_children("*", "Skeleton3D", true, false)
	var reproductores := find_children("*", "AnimationPlayer", true, false)
	if esqueletos.is_empty():
		push_error("Soldado: falta un nodo Skeleton3D en el modelo.")
		return
	if reproductores.is_empty():
		push_error("Soldado: falta un nodo AnimationPlayer en el modelo.")
		return
	_esqueleto = esqueletos[0] as Skeleton3D
	_reproductor = reproductores[0] as AnimationPlayer
	if _esqueleto == null or _reproductor == null:
		push_error("Soldado: los nodos de esqueleto o animación no tienen el tipo esperado.")
		return
	if _reproductor.get_node_or_null(_reproductor.root_node) == null:
		push_error("Soldado: el root_node del AnimationPlayer no existe.")
		return
	for falta: String in PRESTADAS:
		if not _reproductor.has_animation(falta):
			_reproductor.get_animation_library("").add_animation(falta, _prestada(PRESTADAS[falta][0], PRESTADAS[falta][1]))
	for nombre in _reproductor.get_animation_list():
		if DE_UNA_VEZ.all(func(corte: String) -> bool: return not nombre.ends_with(corte)):
			_reproductor.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	_armar_arbol()
	_esqueleto.add_child(_punteria)
	poner_arma(arma_inicial)
	mover("Quieto", 1.0)
	posar(arma_inicial + "_Bajo")


static func _prestada(de: String, cual: String) -> Animation:
	var clave := de + cual
	if clave not in _prestamos:
		var modelo := (load(de) as PackedScene).instantiate()
		_prestamos[clave] = (modelo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation(cual)
		modelo.free()
	return _prestamos[clave]


func _armar_arbol() -> void:
	var raiz := AnimationNodeBlendTree.new()
	var piernas := AnimationNodeTransition.new()
	piernas.xfade_time = 0.3
	raiz.add_node("piernas", piernas)
	for i in PIERNAS.size():
		var nombre := PIERNAS[i]
		piernas.add_input(nombre)
		piernas.set_input_reset(i, false)
		var animacion := AnimationNodeAnimation.new()
		animacion.animation = AL_REVES.get(nombre, nombre)
		if nombre in AL_REVES:
			animacion.play_mode = AnimationNodeAnimation.PLAY_MODE_BACKWARD
		raiz.add_node("p_" + nombre, animacion)
		raiz.connect_node("piernas", i, "p_" + nombre)
	raiz.add_node("ritmo", AnimationNodeTimeScale.new())
	raiz.connect_node("ritmo", 0, "piernas")
	var torso := AnimationNodeTransition.new()
	torso.xfade_time = 0.2
	raiz.add_node("torso", torso)
	var i := 0
	for arma: String in ["fal", "pistola", "l1a1"]:
		for pose in TORSOS:
			var nombre := arma + "_" + pose
			if not _reproductor.has_animation(nombre):
				continue
			torso.add_input(nombre)
			var animacion := AnimationNodeAnimation.new()
			animacion.animation = nombre
			raiz.add_node("t_" + nombre, animacion)
			raiz.connect_node("torso", i, "t_" + nombre)
			i += 1
	# Del pecho para arriba manda el torso; de la cintura para abajo, las piernas
	var mezcla := AnimationNodeBlend2.new()
	mezcla.filter_enabled = true
	var pecho := _esqueleto.find_bone("spine_03")
	var camino := str(_reproductor.get_node(_reproductor.root_node).get_path_to(_esqueleto))
	for hueso in _esqueleto.get_bone_count():
		var h := hueso
		while h != -1 and h != pecho:
			h = _esqueleto.get_bone_parent(h)
		if h == pecho:
			mezcla.set_filter_path(NodePath(camino + ":" + _esqueleto.get_bone_name(hueso)), true)
	raiz.add_node("mezcla", mezcla)
	raiz.connect_node("mezcla", 0, "ritmo")
	raiz.connect_node("mezcla", 1, "torso")
	var cuerpo := AnimationNodeTransition.new()
	cuerpo.xfade_time = 0.1
	raiz.add_node("cuerpo", cuerpo)
	cuerpo.add_input("Vivo")
	raiz.connect_node("cuerpo", 0, "mezcla")
	for nombre in CAIDAS:
		if _reproductor.has_animation(nombre):
			cuerpo.add_input(nombre)
			var animacion := AnimationNodeAnimation.new()
			animacion.animation = nombre
			raiz.add_node("c_" + nombre, animacion)
			raiz.connect_node("cuerpo", cuerpo.input_count - 1, "c_" + nombre)
	raiz.connect_node("output", 0, "cuerpo")
	_arbol.tree_root = raiz
	_reproductor.get_parent().add_child(_arbol)
	_arbol.anim_player = _arbol.get_path_to(_reproductor)
	_arbol.set("parameters/mezcla/blend_amount", 1.0)
	_arbol.set("parameters/cuerpo/transition_request", "Vivo")
	_arbol.active = true


## Qué hacen las piernas y a qué ritmo.
func mover(nombre: String, ritmo: float) -> void:
	if _arbol == null or not (nombre in PIERNAS and _tiene(AL_REVES.get(nombre, nombre))):
		return
	_arbol.set("parameters/ritmo/scale", maxf(ritmo, 0.0))
	_punteria.carrera = 1.0 if nombre == "Esprintar" else 0.0
	if nombre != _piernas:
		_piernas = nombre
		_arbol.set("parameters/piernas/transition_request", nombre)


## Qué hacen los brazos: arma y pose, por ejemplo "fal_Apuntar".
func posar(nombre: String) -> void:
	if _arbol == null or not _tiene(nombre):
		return
	if nombre != _torso:
		_torso = nombre
		_arbol.set("parameters/torso/transition_request", nombre)


## Avisa una sola vez por animación: esto se pregunta en cada cuadro.
func _tiene(animacion: String) -> bool:
	if _reproductor.has_animation(animacion):
		return true
	if not animacion in _faltan:
		_faltan.append(animacion)
		push_warning("Soldado: falta la animación '%s'." % animacion)
	return false


## Se desploma y queda tirado, hasta levantarse().
func caer(nombre: String) -> void:
	_punteria.altura = 0.0
	_arbol.set("parameters/cuerpo/transition_request", nombre)


func levantarse() -> void:
	_arbol.set("parameters/cuerpo/transition_request", "Vivo")


func piernas() -> String:
	return _piernas


func torso() -> String:
	return _torso


## Inclina el torso hacia donde mira. En radianes, para arriba es positivo.
func apuntar_a(altura: float) -> void:
	_punteria.altura = altura


func sacudir() -> void:
	_punteria.sacudon = 1.0
	_punteria.golpear(Vector3(randf_range(-2.0, -1.1), randf_range(-0.9, 0.3), randf_range(-0.4, 0.4)))


## Un empujón a la espalda: adelante, giro y costado. Solo lo sienten los que tienen soltura.
func golpear(empuje: Vector3) -> void:
	_punteria.golpear(empuje)


func punteria() -> Punteria:
	return _punteria


func esqueleto() -> Skeleton3D:
	return _esqueleto


## Deja de animarlo y lo deja en la postura que tiene puesta.
func congelar(huesos: Array[Transform3D]) -> void:
	_arbol.active = false
	for m in _esqueleto.get_children():
		if m is SkeletonModifier3D:
			(m as SkeletonModifier3D).active = false
	for i in _esqueleto.get_bone_count():
		var padre := _esqueleto.get_bone_parent(i)
		_esqueleto.set_bone_pose(i, huesos[padre].affine_inverse() * huesos[i] if padre >= 0 else huesos[i])


## Muestra el arma que lleva en las manos. El FAL, si no lo usa, va cruzado en la espalda.
func poner_arma(id: String) -> void:
	_arma = id
	for malla: MeshInstance3D in _esqueleto.find_children("*", "MeshInstance3D", false, false):
		if malla.name.begins_with("Arma_"):
			malla.visible = malla.name.begins_with("Arma_" + id)
		elif malla.name.begins_with("FalEspalda"):
			malla.visible = id != "fal" and not _con_mochila
		elif malla.name.begins_with("Mochila"):
			malla.visible = _con_mochila


## Con la mochila puesta no entra el FAL en la espalda.
func poner_mochila(si: bool) -> void:
	_con_mochila = si
	poner_arma(_arma)


func con_mochila() -> bool:
	return _con_mochila


## En primera persona queda solo su sombra.
func solo_sombra(si: bool) -> void:
	for malla: MeshInstance3D in _esqueleto.find_children("*", "MeshInstance3D", false, false):
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if si else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Un punto del arma que lleva, en el mundo.
func punto_del_arma(id: String, punto: Vector3) -> Vector3:
	return _esqueleto.global_transform * Punteria.donde(_esqueleto, id) * punto
