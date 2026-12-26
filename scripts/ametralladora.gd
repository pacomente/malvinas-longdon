class_name Ametralladora
extends Interactuable
## La MAG apoyada en las piedras. Con E, Martín la agarra: él tira y Beto, a su izquierda, le alimenta la cinta.
## Mira hacia -Z y su lugar es la empuñadura. La cinta sale de una lata y se mueve con cada tiro.

signal agarrada
signal soltada
## Se terminó la última cinta.
signal sin_cinta
signal cinta_nueva

const MODELO: PackedScene = preload("res://assets/modelos/mag.glb")
const SEGUNDOS_CINTA := 3.4
## Metros entre un cartucho y el que sigue, y cuántos se ven.
const ENTRE := 0.0145
const SE_VEN := 58
## Dónde queda el cuerpo de Martín y dónde la lata, respecto de la empuñadura.
const CUERPO := Vector3(0.0, 0.0, 0.42)
const LATA := Vector3(-0.40, 0.0, -0.10)
## El punto por donde entra la cinta, en el modelo de la MAG.
const ENTRADA := Vector3(0.076, 0.127, 0.150)
## La culata está abajo del ojo.
const OJO := 0.19

static var _aceros := {}

var arma := Arma.mag()
## Cuántas cintas quedan además de la puesta.
var cintas := 1
var martin: Combatiente
var ayudante: Companero

var _cargando := 0.0
var _apoyada: Node3D
var _lata: Node3D
var _cinta := MultiMeshInstance3D.new()
var _piso := 0.0


func _init() -> void:
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.5, 0.6, 1.5)
	forma.shape = caja
	forma.position = Vector3(0, 0.05, -0.2)
	add_child(forma)


## piso: a qué altura está el suelo del puesto.
func preparar(quien: Combatiente, con: Companero, piso: float) -> void:
	martin = quien
	ayudante = con
	_piso = piso
	_apoyada = pieza()
	_apoyada.rotation.y = PI
	add_child(_apoyada)
	var todo := MODELO.instantiate()
	_lata = Node3D.new()
	var malla := todo.find_child("MallaLata") as Node3D
	malla.get_parent().remove_child(malla)
	malla.owner = null
	_lata.add_child(malla)
	add_child(_lata)
	_lata.global_position = Vector3(global_position.x, piso, global_position.z) + global_basis * LATA
	_lata.rotation.y = 1.25
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (todo.find_child("MallaCartucho") as MeshInstance3D).mesh
	mm.instance_count = SE_VEN
	_cinta.multimesh = mm
	_cinta.top_level = true
	_cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cinta.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 120, 400))
	_cinta.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cinta)
	_cinta.global_transform = Transform3D.IDENTITY
	todo.free()


## Solo el arma, sin la lata ni el cartucho de muestra. El caño apunta a +Z, como los demás modelos.
static func pieza() -> Node3D:
	var nueva := MODELO.instantiate() as Node3D
	for sobra: String in ["MallaLata", "MallaCartucho"]:
		nueva.find_child(sobra).free()
	_vestir(nueva)
	return nueva


## El metal del modelo es un color liso: acá se cambia por acero usado.
static func _vestir(pieza_: Node3D) -> void:
	if _aceros.is_empty():
		var ruido := FastNoiseLite.new()
		ruido.frequency = 0.02
		ruido.fractal_octaves = 5
		var marcas := NoiseTexture2D.new()
		marcas.noise = ruido
		marcas.seamless = true
		marcas.generate_mipmaps = true
		# Pavonado, metal y cuánto está gastado
		for cual: Array in [["acero", Color(0.075, 0.078, 0.085), 0.55, 0.36, 0.8], ["acero_gastado", Color(0.10, 0.10, 0.10), 1.0, 0.34, 1.0], ["plastico", Color(0.016, 0.015, 0.014), 0.0, 0.55, 0.0]]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/acero_gastado.gdshader")
			m.set_shader_parameter("ruido", marcas)
			m.set_shader_parameter("pavonado", cual[1])
			m.set_shader_parameter("metal", cual[2])
			m.set_shader_parameter("lustre", cual[3])
			m.set_shader_parameter("gasto", cual[4])
			_aceros[cual[0]] = m
	for malla: MeshInstance3D in pieza_.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var de := malla.mesh.surface_get_material(i).resource_name
			if de in _aceros:
				malla.set_surface_override_material(i, _aceros[de])


func texto() -> String:
	if martin.lleva:
		return ""
	return "Darle la cinta a Beto y tirar" if martin.has_meta("cintas") else "Agarrar la ametralladora"


func usar() -> void:
	if martin.lleva or martin.montada:
		return
	if martin.has_meta("cintas"):
		cintas += int(martin.get_meta("cintas"))
		martin.remove_meta("cintas")
	collision_layer = 0
	_apoyada.hide()
	var cuerpo := global_position + global_basis * CUERPO
	martin.montar(self, cuerpo, global_position.y + OJO - martin.global_position.y)
	ayudante.alimentar(self)
	agarrada.emit()
	if arma.cartuchos == 0:
		_pedir_cinta()


func bajarse() -> void:
	if martin.montada != self:
		return
	martin.desmontar()
	collision_layer = 2
	_apoyada.show()
	ayudante.alimentar(null)
	soltada.emit()


func cargando() -> bool:
	return _cargando > 0.0


func vacia() -> bool:
	return arma.cartuchos == 0 and cintas == 0 and not cargando()


## Para volver a empezar una oleada.
func reponer(cuantas: int) -> void:
	bajarse()
	arma.cartuchos = arma.capacidad
	cintas = cuantas
	_cargando = 0.0


func _pedir_cinta() -> void:
	if cargando():
		return
	if cintas == 0:
		sin_cinta.emit()
		return
	cintas -= 1
	_cargando = SEGUNDOS_CINTA
	martin.cambio.emit()


func _physics_process(delta: float) -> void:
	if martin == null or martin.montada != self:
		return
	if cargando():
		_cargando -= delta
		if not cargando():
			arma.cartuchos = arma.capacidad
			Sonidos.tocar_en(&"mag_cerrojo", global_position)
			cinta_nueva.emit()
			martin.cambio.emit()
	elif arma.cartuchos == 0:
		_pedir_cinta()


func _process(_delta: float) -> void:
	if martin == null:
		return
	var entra := entrada()
	var sale := _lata.global_position + Vector3.UP * 0.16
	var quedan := arma.cartuchos if not cargando() else int(arma.capacidad * clampf(1.0 - _cargando / SEGUNDOS_CINTA * 1.6, 0.0, 1.0))
	# La cinta cuelga entre la lata y la mesa. Cada tiro la corre un lugar.
	var a := entra.origin
	var medio := (a + sale) * 0.5 + Vector3.DOWN * 0.05 + entra.basis.x * 0.07
	var largo := a.distance_to(medio) + medio.distance_to(sale)
	var mm := _cinta.multimesh
	for i in SE_VEN:
		var k := i * ENTRE / largo
		if i >= quedan or k > 1.0:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), a))
			continue
		var p := a.lerp(medio, k).lerp(medio.lerp(sale, k), k)
		var va := (medio.lerp(sale, k) - a.lerp(medio, k)).normalized()
		var adelante := entra.basis.z.slide(va).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(va, adelante.cross(va), adelante).orthonormalized(), p - adelante * 0.035))


## Por dónde entra la cinta, en el mundo: X hacia afuera y Z hacia la boca.
func entrada() -> Transform3D:
	if martin.montada == self:
		var a := martin.punto_del_arma(ENTRADA)
		var z := (martin.punto_del_arma(ENTRADA + Vector3.BACK) - a).normalized()
		var x := (martin.punto_del_arma(ENTRADA + Vector3.RIGHT) - a).normalized()
		return Transform3D(Basis(x, z.cross(x), z), a)
	return _apoyada.global_transform * Transform3D(Basis.IDENTITY, ENTRADA)


## Dónde pone las manos Beto: la derecha cerca de la mesa y la izquierda sobre la lata. Al cambiar la cinta, va y viene.
func manos_de_beto() -> Array[Vector3]:
	var entra := entrada()
	var sale := _lata.global_position + Vector3.UP * 0.21
	var cerca := entra.origin.lerp(sale, 0.38) + Vector3.DOWN * 0.03
	var tiembla := Vector3.UP * (0.008 if arma.cartuchos % 2 else 0.0)
	if cargando():
		var k := 1.0 - _cargando / SEGUNDOS_CINTA
		cerca = sale.lerp(entra.origin + entra.basis.x * 0.05 + Vector3.UP * 0.05, smoothstep(0.15, 0.6, k)) + Vector3.UP * sin(k * PI) * 0.06
	return [cerca + tiembla, sale]
