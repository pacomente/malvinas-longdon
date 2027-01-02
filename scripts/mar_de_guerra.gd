class_name MarDeGuerra
extends Vuelo
## El mar de las escenas navales del capítulo IV: dos Super Étendard, el HMS Sheffield del autor y el misil.
## Igual que en Vuelo, lo que corre es el mundo. Acá "altura" es a cuánto está el origen sobre el agua.

const SUPER_ETENDARD: PackedScene = preload("res://assets/modelos/super_etendard.glb")
const SHEFFIELD: PackedScene = preload("res://assets/modelos/sheffield.glb")
const CHAPAS: Texture2D = preload("res://assets/texturas/super_etendard_chapas.png")
const DOS: Array[Vector3] = [Vector3(0, 0, 0), Vector3(27, 1.5, 21)]
const MATRICULAS: Array[String] = ["202", "203"]

const TONOS := {"Casco": Color(0.70, 0.79, 0.89), "Gris": Color(0.74, 0.82, 0.91), "Cubierta": Color(0.72, 0.80, 0.84)}

var barco := Node3D.new()
## El buque quieto en un lugar del mundo que corre, para cuando vuela el jugador. Infinito: lo ubica poner_barco.
var adonde := Vector3.INF
var misil := Node3D.new()

var _animador: AnimationPlayer
var _esqueleto: Skeleton3D
## Donde pega el misil.
var _golpe: Averia
var _fuego_misil := MeshInstance3D.new()
var _luz_misil := OmniLight3D.new()
var _lengua: Array[MeshInstance3D] = []
var _rastro := GPUParticles3D.new()
## Lo que se agrega al incendio cuando el buque ya arde entero, el humo de la chimenea y el agua que corta la proa.
var _incendio: Array[GPUParticles3D] = []
var _resplandor := OmniLight3D.new()
var _chimenea: Humareda
var _proa: Array[GPUParticles3D] = []
var _estallido: Estallido
var _helicoptero: Node3D
var _vuela_a := Vector3.ZERO
## La fragata que vino a ayudar.
var _arrow: Node3D
var ardor: float:
	get:
		return _golpe.arde
## Cuánta estela deja el buque: 1 a toda marcha, 0 parado.
var deja_estela := 0.0


func _init() -> void:
	lugares = DOS
	boca = Vector3(-0.133, 5.85, 0.34)
	punta = Vector3(4.75, -0.46, 3.4)
	ojos = Vector3(0, 0.51, -4.02)
	trae_marcos = false
	de_la_cabina = ["SE_Vidrio", "SE_Casco", "SE_Traje", "SE_Negro", "SE_Gris", "SE_Panza", "SE_Visera", "SE_Naranja", "SE_Rojo", "SE_Metal", "SE_Radomo"]


func _ready() -> void:
	super()
	_armar_barco()
	_armar_misil()
	add_child(Surcos.new(self))
	_mar.set_shader_parameter("agua", Color(0.022, 0.100, 0.158))
	_mar.set_shader_parameter("claro", Color(0.072, 0.315, 0.345))


# --- Los aviones

func _armar_pinturas() -> void:
	var ruido := _textura(0.014, 5, false)
	for datos: Array in [["SE_Gris", true, 0.75], ["SE_Panza", false, 0.6]]:
		var lisa := ShaderMaterial.new()
		lisa.shader = load("res://shaders/pintura_avion.gdshader")
		lisa.set_shader_parameter("ruido", ruido)
		lisa.set_shader_parameter("lisa", true)
		lisa.set_shader_parameter("dos_tonos", datos[1])
		lisa.set_shader_parameter("tono", Color(0.265, 0.315, 0.365) if datos[1] else Color(0.62, 0.66, 0.67))
		lisa.set_shader_parameter("tono_abajo", Color(0.62, 0.66, 0.67))
		lisa.set_shader_parameter("gastado", datos[2])
		lisa.set_shader_parameter("con_chapas", datos[1])
		lisa.set_shader_parameter("chapas", CHAPAS)
		lisa.set_shader_parameter("mojado", 0.8)
		_pinturas[datos[0]] = lisa
	var del_misil := (_pinturas["SE_Panza"] as ShaderMaterial).duplicate() as ShaderMaterial
	del_misil.set_shader_parameter("tono", Color(0.55, 0.55, 0.52))
	del_misil.set_shader_parameter("gastado", 0.8)
	_pinturas["SE_Misil"] = del_misil
	var vidrio := ShaderMaterial.new()
	vidrio.shader = load("res://shaders/vidrio_cabina.gdshader")
	vidrio.set_shader_parameter("turbio", 0.40)
	vidrio.set_shader_parameter("tinte", Color(0.30, 0.38, 0.42))
	vidrio.render_priority = 2
	_pinturas["SE_Vidrio"] = vidrio
	for datos: Array in [["SE_Luz_Roja", Color(1.0, 0.10, 0.06)], ["SE_Luz_Verde", Color(0.10, 1.0, 0.35)]]:
		var luz := StandardMaterial3D.new()
		luz.albedo_color = datos[1]
		luz.emission_enabled = true
		luz.emission = datos[1]
		luz.emission_energy_multiplier = 3.5
		_pinturas[datos[0]] = luz


func _poner_avion(cual: int) -> Node3D:
	var todo := Node3D.new()
	add_child(todo)
	var modelo := SUPER_ETENDARD.instantiate() as Node3D
	modelo.name = "Modelo"
	modelo.rotation.y = PI * 0.5
	todo.add_child(modelo)
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 4.0
		if m.name.begins_with("Num"):
			m.visible = m.name.contains(MATRICULAS[cual])
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i).resource_name
			if _pinturas.has(suyo):
				m.set_surface_override_material(i, _pinturas[suyo])
				m.set_instance_shader_parameter("cual", float(cual))
	return todo


## El misil que lleva colgado ese avión.
func colgado(cual: int) -> Node3D:
	return _aviones[cual].find_child("Exocet", true, false)


## Corre a toda la escuadrilla hacia un costado.
func desviar(cuanto: Vector3) -> void:
	var otros: Array[Vector3] = []
	for l in DOS:
		otros.append(l + cuanto)
	lugares = otros


func mostrar_aviones(si: bool) -> void:
	for a in _aviones:
		a.visible = si


# --- El buque

func _armar_barco() -> void:
	add_child(barco)
	var modelo := SHEFFIELD.instantiate() as Node3D
	modelo.rotation.y = PI * 0.5
	barco.add_child(modelo)
	_animador = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	_esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 30.0
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i) as StandardMaterial3D
			var clave := suyo.resource_name.trim_prefix("M_Sheffield_")
			if TONOS.has(clave):
				# El gris de la Marina Real tira a azul. Las chapas del autor quedan como están
				var otro := suyo.duplicate() as StandardMaterial3D
				otro.albedo_color = TONOS[clave]
				m.set_surface_override_material(i, otro)
	_golpe = Averia.en(_esqueleto, "Impacto_Estribor")
	_animador.play("A_Sheffield_Navegar")
	_armar_proa()
	var hueso := BoneAttachment3D.new()
	hueso.bone_name = "Humo_Chimenea"
	_esqueleto.add_child(hueso)
	_chimenea = Humareda.new()
	_chimenea.alto = 34.0
	_chimenea.ancho = 3.4
	_chimenea.color = Color(0.24, 0.24, 0.25, 0.20)
	_chimenea.viento = Vector3(-34, 0, 5)
	hueso.add_child(_chimenea)
	_chimenea.local_coords = true
	_chimenea.basis = _esqueleto.get_bone_global_rest(_esqueleto.find_bone("Humo_Chimenea")).basis.inverse()
	_chimenea.visibility_range_end = 2500.0
	((_chimenea.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
	_resplandor.light_color = Color(1.0, 0.45, 0.14)
	_resplandor.omni_range = 95.0
	_resplandor.light_energy = 0.0
	barco.add_child(_resplandor)
	_resplandor.position = Vector3(24, 13, -4)
	barco.hide()


## La proa que corta las olas: dos abanicos de agua que se abren y caen.
func _armar_proa() -> void:
	for lado: float in [-1.0, 1.0]:
		var p := GPUParticles3D.new()
		p.amount = 90
		p.lifetime = 2.2
		p.local_coords = true
		p.emitting = false
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.6, 0.3, 7.0)
		m.direction = Vector3(lado * 0.85, 0.80, 0.55)
		m.spread = 16.0
		m.initial_velocity_min = 2.0
		m.initial_velocity_max = 8.5
		m.gravity = Vector3(0, -6.5, 7.0)
		m.angle_max = 360.0
		m.anim_offset_max = 1.0
		m.scale_min = 0.5
		m.scale_max = 1.2
		m.scale_curve = Humareda._curva([Vector2(0, 0.25), Vector2(0.4, 0.9), Vector2(1, 1.4)] as Array[Vector2])
		m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.10, 1.0), Vector2(0.5, 0.6), Vector2(1, 0.0)] as Array[Vector2])
		m.color = Color(0.86, 0.90, 0.93, 0.42)
		p.process_material = m
		var papel := QuadMesh.new()
		papel.size = Vector2.ONE * 2.9
		papel.material = Mancha.animado(Mancha.BOCANADAS, true, 2)
		(papel.material as StandardMaterial3D).render_priority = 2
		p.draw_pass_1 = papel
		p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
		p.visibility_range_end = 2500.0
		barco.add_child(p)
		p.position = Vector3(lado * 1.6, 1.2, -56.0)
		_proa.append(p)


## Lo pone a la vista, con la proa hacia ese rumbo (0 = para donde corre el mundo), en ese lugar del agua.
func poner_barco(donde: Vector2, rumbo: float, estela: float) -> void:
	barco.show()
	barco.position = Vector3(donde.x, 0.0, donde.y)
	barco.rotation.y = rumbo
	deja_estela = estela


func quitar_barco() -> void:
	barco.hide()
	deja_estela = 0.0


## Un punto de la cubierta, que se hamaca con el buque. donde: X hacia la proa, Y para arriba y Z hacia estribor.
func en_cubierta(donde: Vector3) -> Node3D:
	var m := Marker3D.new()
	_golpe.add_child(m)
	m.position = donde - _esqueleto.get_bone_global_rest(_esqueleto.find_bone("Impacto_Estribor")).origin
	return m


## Dónde pega, en el mundo.
func punto_del_golpe() -> Vector3:
	return _golpe.global_position


## Cuánto arde, de 0 a 1.
func arder(cuanto: float) -> void:
	_golpe.arder(cuanto)


func pegar() -> void:
	_golpe.pegar()
	_estallido = Estallido.new(self, lugar() + _golpe.global_position - global_position + Vector3(2, 1, 0), 0.52)
	add_child(_estallido)


## El incendio ya tomó el medio del buque: más llamas en la cubierta y una columna grande y negra.
func incendiar() -> void:
	if not _incendio.is_empty():
		return
	for d: Array in [[Vector3(-1, 9.5, -4.5), Vector3(5.0, 0.6, 2.4), 9.5, 20], [Vector3(-13, 8.0, -5.0), Vector3(3.5, 0.4, 2.0), 6.5, 12], [Vector3(11, 11.0, -5.5), Vector3(2.5, 0.4, 2.0), 6.0, 10]]:
		_incendio.append(_golpe._fogata(d[0], d[1], d[2], d[3]))
	for d: Array in [[Vector3(-3, 10.0, -5.0), 330.0, 24.0, Color(0.040, 0.037, 0.035, 0.62)], [Vector3(8, 11.0, -5.0), 240.0, 16.0, Color(0.15, 0.143, 0.137, 0.40)]]:
		var h := Humareda.new()
		h.alto = d[1]
		h.ancho = d[2]
		h.color = d[3]
		h.viento = Vector3(26.0, 0, 9.0)
		_golpe.add_child(h)
		h.position = d[0]
		((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
		_incendio.append(h)


func apagar_incendio() -> void:
	for p in _incendio:
		p.queue_free()
	_incendio.clear()


# --- Los que fueron a ayudar

## Uno de los helicópteros que se llevaron a los heridos. Da vueltas alrededor del buque.
func poner_helicoptero(si: bool) -> void:
	if si and _helicoptero == null:
		_helicoptero = Node3D.new()
		var m := (load("res://assets/modelos/helicoptero.glb") as PackedScene).instantiate() as Node3D
		m.rotation.y = PI * 0.5
		_helicoptero.add_child(m)
		for d: Array in [["B_Azul", Color(0.085, 0.13, 0.20)], ["B_Gris", Color(0.46, 0.50, 0.52)]]:
			var pintura := ShaderMaterial.new()
			pintura.shader = load("res://shaders/pintura_buque.gdshader")
			pintura.set_shader_parameter("ruido", _textura(0.014, 5, false))
			pintura.set_shader_parameter("tono", d[1])
			pintura.set_shader_parameter("oxido", 0.0)
			pintura.set_shader_parameter("aspero", 0.45)
			pintura.set_shader_parameter("chapa", Vector2(1.9, 1.1))
			pintura.set_shader_parameter("mugre", 0.35)
			for parte: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				for i in parte.mesh.get_surface_count():
					if parte.mesh.surface_get_material(i).resource_name == d[0]:
						parte.set_surface_override_material(i, pintura)
		add_child(_helicoptero)
	if _helicoptero:
		_helicoptero.visible = si


## Dónde da la vuelta: lugar del centro (x, z), a qué altura y a cuánto.
func ronda_del_helicoptero(centro: Vector3, radio: float) -> void:
	_vuela_a = centro
	_helicoptero.set_meta("radio", radio)


## El HMS Arrow, al costado, tirando agua sobre el incendio. Es una Tipo 21, como la fragata del autor; va sin número.
func poner_arrow(si: bool) -> void:
	if si and _arrow == null:
		_arrow = Node3D.new()
		var m := (load("res://assets/modelos/antelope.glb") as PackedScene).instantiate() as Node3D
		m.rotation.y = PI * 0.5
		_arrow.add_child(m)
		(m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("A_Antelope_Navegar")
		var sin_numero := load("res://assets/texturas/casco_sin_numero.jpg") as Texture2D
		for parte: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			parte.extra_cull_margin = 30.0
			for i in parte.mesh.get_surface_count():
				var suyo := parte.mesh.surface_get_material(i) as BaseMaterial3D
				if suyo and suyo.resource_name.ends_with("_Casco"):
					var otro := suyo.duplicate() as BaseMaterial3D
					otro.albedo_texture = sin_numero
					parte.set_surface_override_material(i, otro)
		add_child(_arrow)
		_arrow.position = Vector3(-36, 0, 34)
		for z: float in [-26.0, -12.0]:
			_arrow.add_child(_manguera(Vector3(5.5, 11.0, z)))
	if _arrow:
		_arrow.visible = si


## Un chorro que sube, se abre y cae sobre la cubierta del otro.
func _manguera(desde: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 2.4
	p.preprocess = 2.4
	p.local_coords = true
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.80, 0.62, -0.22)
	m.spread = 2.2
	m.initial_velocity_min = 16.0
	m.initial_velocity_max = 17.5
	m.gravity = Vector3(0, -9.0, 0)
	m.angle_max = 360.0
	m.scale_curve = Humareda._curva([Vector2(0, 0.22), Vector2(0.5, 0.6), Vector2(1, 1.5)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 0.9), Vector2(0.6, 0.7), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(0.93, 0.95, 0.97, 0.55)
	p.process_material = m
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * 2.2
	var mat := Mancha.animado(Mancha.BOCANADAS, true, 2)
	mat.render_priority = 3
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	p.position = desde
	return p


## Ya venía quemándose de antes: el humo aparece hecho.
func humo_hecho() -> void:
	_golpe.humo_hecho()


## Escorado, como quedó los últimos días. Usa el principio de la animación del autor.
func escorar(segundo: float) -> void:
	_animador.play("A_Sheffield_Hundirse")
	_animador.seek(segundo, true)
	_animador.speed_scale = 0.0


# --- El misil

func _armar_misil() -> void:
	add_child(misil)
	var forma := colgado(0).duplicate() as Node3D
	forma.position = Vector3.ZERO
	forma.rotation.y = PI * 0.5
	misil.add_child(forma)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * 3.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	# Las nubes se dibujan sin mirar qué hay adelante: el humo y el fuego van después
	mat.render_priority = 2
	mat.albedo_texture = Mancha.redonda([Color(1, 1, 0.92, 1), Color(1, 0.74, 0.40, 0.42), Color(0.9, 0.42, 0.14, 0.07), Color(0.6, 0.2, 0.05, 0.0)] as Array[Color], [0.0, 0.16, 0.5, 1.0] as Array[float])
	cuadro.material = mat
	_fuego_misil.mesh = cuadro
	misil.add_child(_fuego_misil)
	_fuego_misil.position.z = 2.7
	_luz_misil.light_color = Color(1.0, 0.66, 0.34)
	_luz_misil.omni_range = 60.0
	_luz_misil.light_energy = 5.0
	misil.add_child(_luz_misil)
	_luz_misil.position.z = 4.0
	# La llama: dos hojas cruzadas, larga y afinada hacia atrás
	var hoja := QuadMesh.new()
	hoja.size = Vector2(0.62, 6.4)
	var arde := mat.duplicate() as StandardMaterial3D
	arde.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	arde.cull_mode = BaseMaterial3D.CULL_DISABLED
	arde.albedo_color = Color(3.2, 2.5, 1.9)
	arde.albedo_texture = _hoja_de_llama()
	hoja.material = arde
	for gira: float in [0.0, PI * 0.5]:
		var l := MeshInstance3D.new()
		l.mesh = hoja
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.basis = Basis(Vector3.BACK, gira) * Basis(Vector3.RIGHT, -PI * 0.5)
		l.position.z = 2.35 + 3.2
		misil.add_child(l)
		_lengua.append(l)
	_rastro.amount = 420
	_rastro.lifetime = 2.6
	_rastro.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.BACK
	m.spread = 1.6
	m.gravity = Vector3(0, 0.5, 0)
	m.angle_max = 360.0
	m.scale_curve = Humareda._curva([Vector2(0, 0.14), Vector2(0.2, 0.5), Vector2(1, 1.5)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.03, 0.9), Vector2(0.4, 0.4), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(0.80, 0.80, 0.79, 0.34)
	_rastro.process_material = m
	var nube := StandardMaterial3D.new()
	nube.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	nube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nube.vertex_color_use_as_albedo = true
	nube.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	nube.albedo_texture = Mancha.humo()
	nube.render_priority = 2
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * 3.0
	papel.material = nube
	_rastro.draw_pass_1 = papel
	_rastro.visibility_aabb = AABB(Vector3(-400, -40, -900), Vector3(800, 120, 1800))
	misil.add_child(_rastro)
	_rastro.position.z = 3.0
	soltar_humo(0.0)
	misil.hide()


static func _hoja_de_llama() -> ImageTexture:
	var foto := Image.create(32, 128, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 128:
			var v := y / 127.0
			var u := absf(x - 15.5) / 15.5
			var ancho := 0.22 + 0.55 * smoothstep(0.0, 0.16, v) * (1.0 - v)
			var a := clampf(1.0 - u / ancho, 0.0, 1.0) * (1.0 - v) * smoothstep(0.0, 0.02, v)
			foto.set_pixel(x, y, Color(1.0, lerpf(0.42, 1.0, a), lerpf(0.10, 0.85, a * a), a))
	return ImageTexture.create_from_image(foto)


## Prende el motor. De muy lejos se agranda el resplandor: si no, a la distancia no se ve.
func encender(si: bool, tamano := 1.0) -> void:
	_fuego_misil.visible = si
	for l in _lengua:
		l.visible = si
	_luz_misil.visible = si
	_rastro.emitting = si
	_fuego_misil.scale = Vector3.ONE * tamano


## A cuánto queda atrás el humo, en metros por segundo: lo que corre el misil respecto de la cámara.
func soltar_humo(rapido: float) -> void:
	var m := _rastro.process_material as ParticleProcessMaterial
	m.initial_velocity_min = rapido * 0.985
	m.initial_velocity_max = rapido * 1.015


func _process(delta: float) -> void:
	super(delta)
	if not barco.is_inside_tree():
		return
	if adonde.is_finite():
		barco.position = adonde - lugar()
	barco.position.y = -altura
	_mar.set_shader_parameter("buque", Vector2(barco.global_position.x, barco.global_position.z))
	var hacia := barco.global_basis * Vector3.FORWARD
	_mar.set_shader_parameter("proa", Vector2(hacia.x, hacia.z).normalized())
	_mar.set_shader_parameter("estela", deja_estela if barco.visible else 0.0)
	var titila := 0.72 + 0.28 * _ruido.get_noise_2d(_tiempo * 40.0, 7.0) + 0.3 * _ruido.get_noise_2d(_tiempo * 14.0, 90.0)
	_luz_misil.light_energy = 9.0 * titila
	for l in _lengua:
		l.scale = Vector3(1, 0.8 + 0.35 * titila, 1)
	# El buque se queda en el medio de la toma y el agua es la que corre: lo que explotó va con él
	if is_instance_valid(_estallido):
		_estallido.donde += adelante() * rapidez * delta
	_resplandor.light_energy = 16.0 * titila * smoothstep(0.35, 1.0, ardor)
	_resplandor.visible = ardor > 0.35
	for p in _proa:
		p.emitting = barco.visible and deja_estela > 0.5
	_chimenea.visible = deja_estela > 0.5
	if _helicoptero and _helicoptero.visible:
		_girar_helicoptero(delta)


func _girar_helicoptero(delta: float) -> void:
	var radio: float = _helicoptero.get_meta("radio", 120.0)
	var a := _tiempo * 15.0 / radio
	_helicoptero.position = Vector3(_vuela_a.x + cos(a) * radio, _vuela_a.y - altura + sin(_tiempo * 0.7) * 1.2, _vuela_a.z + sin(a) * radio)
	# Inclinado hacia adentro de la vuelta, con la trompa un poco caída
	_helicoptero.basis = Basis(Vector3.UP, PI - a) * Basis.from_euler(Vector3(-0.07, 0, -0.14))
	(_helicoptero.find_child("Rotor", true, false) as Node3D).rotate_object_local(Vector3.UP, 21.0 * delta)
	(_helicoptero.find_child("Cola", true, false) as Node3D).rotate_object_local(Vector3.BACK, 80.0 * delta)


## De día, el sol bajo de mayo adelante y a la izquierda, metido entre las nubes.
func atardecer(cuanto: float) -> void:
	super(cuanto)
	if cuanto > 0.0:
		return
	var hacia := Vector3(-0.42, 0.30, -0.86).normalized()
	_sol.look_at_from_position(hacia, Vector3.ZERO)
	_sol.light_color = Color(1.0, 0.86, 0.66)
	_nubes.set_shader_parameter("hacia_el_sol", hacia)
	_nubes.set_shader_parameter("luz", Color(1.0, 0.88, 0.70))
	_nubes.set_shader_parameter("sombra", Color(0.34, 0.42, 0.55))
	_mar.set_shader_parameter("sol", hacia)
	_mar.set_shader_parameter("sol_color", _sol.light_color)


## De día hay claros con cielo azul. Al atardecer queda una franja cálida sobre el horizonte.
func _iluminar(ojo: float) -> bool:
	if not super(ojo):
		return false
	if _atardece <= 0.0:
		_cielo.sky_top_color = Color(0.10, 0.31, 0.64)
		_cielo.sky_horizon_color = Color(0.64, 0.73, 0.79)
		_cielo.ground_horizon_color = _cielo.sky_horizon_color
		_sol.light_energy = 3.0
		aire.fog_light_color = Color(0.62, 0.68, 0.71)
		aire.fog_sun_scatter = 0.38
		aire.ambient_light_energy = 1.05
		aire.fog_density = 0.00008
		aire.adjustment_saturation = 1.24
		aire.adjustment_contrast = 1.10
		_nubes.set_shader_parameter("lejos", Color(0.70, 0.73, 0.74))
		_nubes.set_shader_parameter("cubre", 0.490)
		_nubes.set_shader_parameter("fuerza", 1.05)
	else:
		aire.fog_sun_scatter = 0.0
		aire.adjustment_saturation = 1.18
		aire.adjustment_contrast = 1.08
	var t := _atardece * (1.0 - smoothstep(BASE - 60.0, TECHO, ojo))
	if t <= 0.0:
		return true
	var calido := Color(0.80, 0.56, 0.44)
	_cielo.sky_horizon_color = _cielo.sky_horizon_color.lerp(calido, t)
	_cielo.sky_top_color = _cielo.sky_top_color.lerp(Color(0.20, 0.28, 0.42), t)
	_cielo.ground_horizon_color = _cielo.sky_horizon_color
	aire.fog_light_color = _cielo.sky_horizon_color.lerp(Color(0.40, 0.42, 0.52), 0.35 * t)
	_nubes.set_shader_parameter("lejos", _cielo.sky_horizon_color.lerp(Color(0.42, 0.45, 0.55), 0.35))
	_nubes.set_shader_parameter("luz", Color(0.95, 0.62, 0.44))
	_nubes.set_shader_parameter("sombra", Color(0.27, 0.32, 0.44))
	_sol.light_energy = lerpf(_sol.light_energy, 1.5, t)
	return true
