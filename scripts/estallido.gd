class_name Estallido
extends Node3D
## Una explosión grande, por partes: destello, bola de fuego, humo que hierve, pedazos que salen con su estela, chispas y el anillo en el agua.
## Queda quieta en un lugar del mundo que corre (ver Vuelo). Si arde, después sigue la columna de humo negro con fuego abajo.

var vuelo: Vuelo
var donde := Vector3.ZERO
## 1: una bomba en un buque.
var tamano := 1.0
var arde := false
var en_agua := true
## De noche las estelas de los pedazos no brillan.
var tono := Color(0.20, 0.19, 0.18, 0.85)

var _tiempo := 0.0
var _fuerza := 0.0
var _luz := OmniLight3D.new()
var _destello := MeshInstance3D.new()
var _anillo := MeshInstance3D.new()
var _pedazos: Array[Dictionary] = []
var _rastro: Rastros
var _repite: Array[Vector2] = []


func _init(de: Vuelo, p: Vector3, mide := 1.0, sigue_ardiendo := false) -> void:
	vuelo = de
	donde = p
	tamano = mide
	arde = sigue_ardiendo


func _ready() -> void:
	position = donde - vuelo.lugar()
	_luz.light_color = Color(1.0, 0.62, 0.30)
	_luz.omni_range = 620.0 * sqrt(tamano)
	# Lo que revienta al lado del avión alumbra, pero no tapa la pantalla
	_fuerza = 260.0 * clampf(tamano, 0.22, 1.0)
	_luz.light_energy = _fuerza
	vuelo.brillar(donde, 2.6 * sqrt(tamano), 0.9 if tamano > 0.5 else 0.45)
	add_child(_luz)
	_luz.position.y = 8.0 * tamano
	var brillo := QuadMesh.new()
	brillo.size = Vector2.ONE * 150.0 * tamano
	brillo.material = _suma(Mancha.resplandor(), Color(5.0, 4.0, 3.0), true)
	_destello.mesh = brillo
	_destello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_destello)
	if en_agua:
		var o := QuadMesh.new()
		o.size = Vector2.ONE * 2.0
		o.orientation = PlaneMesh.FACE_Y
		o.material = _suma(Mancha.redonda([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(0.9, 0.95, 1, 0.55), Color(1, 1, 1, 0)] as Array[Color], [0.0, 0.72, 0.90, 1.0] as Array[float]), Color(0.75, 0.80, 0.84), false)
		_anillo.mesh = o
		_anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_anillo)
		_anillo.position.y = -donde.y + 1.6
	_soltar_todo(Vector3.ZERO, 1.0)
	_rastro = Rastros.new(vuelo)
	_rastro.dura = 3.6
	_rastro.ancho = Vector2(0.35, 3.4) * tamano
	_rastro.color = tono
	get_parent().add_child.call_deferred(_rastro)
	var malla := BoxMesh.new()
	malla.size = Vector3(1.6, 0.35, 0.9)
	malla.material = Cabina._mate(Color(0.10, 0.10, 0.10), 0.8)
	for i in 15:
		var a := randf() * TAU
		var v := Vector3(cos(a), randf_range(0.7, 2.2), sin(a)).normalized() * randf_range(26.0, 62.0) * sqrt(tamano)
		var m := MeshInstance3D.new()
		m.mesh = malla
		m.scale = Vector3.ONE * randf_range(0.5, 1.7) * tamano
		add_child(m)
		_pedazos.append({"p": donde + v * 0.05, "v": v, "m": m, "g": Vector3(randfn(0, 6), randfn(0, 6), randfn(0, 6)), "i": i, "agua": false})
	if arde:
		_repite = [Vector2(1.15, 0.62), Vector2(1.9, 0.45), Vector2(3.4, 0.55)] as Array[Vector2]
		_columna()


static func _suma(hoja: Texture2D, color: Color, mira_a_camara: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if mira_a_camara else BaseMaterial3D.BLEND_MODE_MIX
	if mira_a_camara:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	m.albedo_color = color
	m.albedo_texture = hoja
	m.render_priority = 3
	return m


func _soltar_todo(aca: Vector3, k: float) -> void:
	var t := tamano * k
	for d: Dictionary in [
			{"hoja": Mancha.FUEGO, "sombra": false, "n": 13, "dura": 1.5, "mide": 24.0, "abre": 75.0, "v": Vector2(5, 24), "g": Vector3(0, 7, 0), "c": Color(2.4, 1.9, 1.5, 1.0), "radio": 5.0, "crece": 1.5},
			{"hoja": Mancha.FUEGO, "sombra": false, "n": 7, "dura": 2.3, "mide": 17.0, "abre": 20.0, "v": Vector2(14, 34), "g": Vector3(0, 3, 0), "c": Color(1.7, 1.25, 0.95, 1.0), "radio": 3.0, "crece": 1.6},
			{"hoja": Mancha.BOCANADAS, "sombra": true, "n": 34, "dura": 8.5, "mide": 25.0, "abre": 55.0, "v": Vector2(5, 30), "g": Vector3(1.2, 2.2, 0.4), "c": Color(0.105, 0.098, 0.092, 0.95), "radio": 7.0, "crece": 1.9},
			{"hoja": Mancha.BOCANADAS, "sombra": true, "n": 18, "dura": 6.5, "mide": 17.0, "abre": 88.0, "v": Vector2(16, 42), "g": Vector3(1.0, 0.8, 0.3), "c": Color(0.21, 0.20, 0.19, 0.85), "radio": 6.0, "crece": 1.8}]:
		var p := _particulas(d, t)
		add_child(p)
		p.position = aca
		p.emitting = true
	var chispas := GPUParticles3D.new()
	chispas.one_shot = true
	chispas.local_coords = true
	chispas.explosiveness = 0.96
	chispas.amount = 110
	chispas.lifetime = 1.9
	var m := ParticleProcessMaterial.new()
	m.particle_flag_align_y = true
	m.direction = Vector3.UP
	m.spread = 85.0
	m.initial_velocity_min = 20.0 * sqrt(t)
	m.initial_velocity_max = 95.0 * sqrt(t)
	m.damping_min = 12.0
	m.damping_max = 30.0
	m.gravity = Vector3(0, -16, 0)
	m.scale_min = 0.4
	m.scale_max = 1.3
	m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.5, 0.9), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(6.0, 2.8, 0.9, 1.0)
	chispas.process_material = m
	var raya := BoxMesh.new()
	raya.size = Vector3(0.13, 2.4, 0.13) * maxf(t, 0.5)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.vertex_color_use_as_albedo = true
	luz.render_priority = 3
	raya.material = luz
	chispas.draw_pass_1 = raya
	chispas.visibility_aabb = AABB(Vector3.ONE * -160.0, Vector3.ONE * 320.0)
	add_child(chispas)
	chispas.position = aca
	chispas.emitting = true


func _particulas(d: Dictionary, t: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	# El mundo corre: lo que sale se queda con el lugar de la explosión
	p.local_coords = true
	p.one_shot = true
	p.explosiveness = 0.90
	p.amount = d.n
	p.lifetime = d.dura
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = d.radio * t
	m.direction = Vector3.UP
	m.spread = d.abre
	m.initial_velocity_min = d.v.x * sqrt(t)
	m.initial_velocity_max = d.v.y * sqrt(t)
	m.damping_min = 6.0
	m.damping_max = 11.0
	m.gravity = d.g
	m.angle_max = 360.0
	m.angular_velocity_min = -14.0
	m.angular_velocity_max = 14.0
	m.scale_min = 0.65
	m.scale_max = 1.2
	m.scale_curve = Humareda._curva([Vector2(0, 0.22), Vector2(0.12, 0.75), Vector2(1, d.crece)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.45, 0.85), Vector2(1, 0.0)] as Array[Vector2])
	m.color = d.c
	var quieta: bool = d.hoja == Mancha.BOCANADAS
	m.anim_speed_min = 0.0 if quieta else 1.0
	m.anim_speed_max = m.anim_speed_min
	m.anim_offset_max = 1.0 if quieta else 0.0
	p.process_material = m
	var mat := Mancha.animado(d.hoja, d.sombra, 2 if quieta else Mancha.HOJA)
	mat.render_priority = 2 if d.sombra else 3
	mat.proximity_fade_enabled = false
	mat.disable_receive_shadows = true
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * d.mide * t
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3.ONE * -160.0, Vector3.ONE * 320.0)
	return p


## Lo que queda ardiendo.
func _columna() -> void:
	for d: Array in [[Vector3(-6, 2, 0), 190.0, 15.0, Color(0.045, 0.042, 0.040, 0.62)], [Vector3(7, 3, 0), 150.0, 11.0, Color(0.10, 0.096, 0.09, 0.50)]]:
		var h := Humareda.new()
		h.alto = d[1]
		h.ancho = d[2]
		h.color = d[3]
		h.viento = Vector3(16.0, 0, 5.0)
		add_child(h)
		h.position = d[0]
		h.preprocess = 0.0
		h.local_coords = true
		h.lifetime = 11.0
		h.amount = 150
		h.restart()
		((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
	var f := _particulas({"hoja": Mancha.FUEGO, "sombra": false, "n": 26, "dura": 1.3, "mide": 11.0, "abre": 16.0, "v": Vector2(4, 11), "g": Vector3(3, 3, 1), "c": Color(2.0, 1.4, 1.0, 0.95), "radio": 9.0, "crece": 1.0}, 1.0)
	f.one_shot = false
	f.explosiveness = 0.0
	var m := f.process_material as ParticleProcessMaterial
	m.damping_min = 0.0
	m.damping_max = 0.0
	m.anim_speed_min = 0.5
	m.anim_speed_max = 0.8
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.15, 1.0), Vector2(0.6, 0.8), Vector2(1, 0.0)] as Array[Vector2])
	add_child(f)
	f.emitting = true


func _process(delta: float) -> void:
	_tiempo += delta
	position = donde - vuelo.lugar()
	_luz.light_energy = maxf(0.0, _fuerza * exp(-_tiempo * 3.2)) + (26.0 + 9.0 * sin(_tiempo * 23.0) if arde else 0.0)
	_destello.visible = _tiempo < 0.5
	_destello.scale = Vector3.ONE * maxf(0.001, exp(-_tiempo * 9.0))
	if en_agua:
		_anillo.visible = _tiempo < 1.6
		_anillo.scale = Vector3.ONE * (6.0 + 150.0 * (1.0 - exp(-_tiempo * 2.2))) * tamano
		_anillo.transparency = clampf(_tiempo / 1.6, 0.0, 1.0)
	for d in _pedazos:
		if d.agua:
			continue
		d.v += (Vector3.DOWN * 9.8 - d.v * 0.10) * delta
		d.p += d.v * delta
		(d.m as Node3D).position = d.p - donde
		(d.m as Node3D).rotation += d.g * delta
		if _tiempo < 4.0:
			_rastro.anotar(d.i, d.p)
		if d.p.y < 0.0:
			d.agua = true
			(d.m as Node3D).hide()
	while not _repite.is_empty() and _tiempo > _repite[0].x:
		var r: Vector2 = _repite.pop_front()
		_soltar_todo(Vector3(randf_range(-22, 22), randf_range(0, 5), 0).rotated(Vector3.UP, randf() * TAU), r.y)
		_luz.light_energy = 160.0
		vuelo.brillar(donde, 1.6 * r.y, 0.5)
		_tiempo += 0.0001
		Sonidos.tocar_en(&"explosion_media", position)
	if not arde and _tiempo > 9.0:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_rastro):
		_rastro.queue_free()
