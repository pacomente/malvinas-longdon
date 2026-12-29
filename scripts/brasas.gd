class_name Brasas
extends Node3D
## La lata con carbones alrededor de la que se calientan. Es la única luz cálida del monte: alumbra las caras desde abajo.

const ANCHO := 0.105
const ALTO := 0.17

## Cuánto alumbran, de 0 a 1.
var vivas := 1.0
var energia := 1.8

var _luz := OmniLight3D.new()
var _brasa := ShaderMaterial.new()
var _tiempo := randf() * 10.0


func _ready() -> void:
	_poner_lata()
	_poner_carbones()
	_luz.light_color = Color(1.0, 0.46, 0.17)
	_luz.omni_range = 4.6
	_luz.omni_attenuation = 1.15
	_luz.light_size = 0.09
	_luz.light_specular = 0.07
	_luz.light_cull_mask = ~2
	_luz.shadow_enabled = true
	_luz.shadow_bias = 0.03
	_luz.shadow_blur = 1.6
	_luz.light_volumetric_fog_energy = 0.5
	_luz.position.y = ALTO + 0.09
	add_child(_luz)
	_soltar_chispas()


func _process(delta: float) -> void:
	_tiempo += delta
	var tiembla := 0.86 + 0.10 * sin(_tiempo * 7.3) * sin(_tiempo * 4.1) + 0.06 * sin(_tiempo * 17.0) + 0.08 * sin(_tiempo * 1.9)
	_luz.light_energy = energia * vivas * tiembla
	_luz.position.x = sin(_tiempo * 5.0) * 0.006
	_brasa.set_shader_parameter("vivas", vivas * (0.8 + 0.2 * tiembla))


## Una lata de aceite cortada, con agujeros para que entre el aire: por ahí también sale luz.
func _poner_lata() -> void:
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 48
	var pisos := 9
	for i in lados:
		for k in pisos:
			if k in [1, 2] and i % 8 in [3, 4] or k == 5 and i % 8 in [0, 7]:
				continue
			for v: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var g: float = TAU * (i + v[0]) / lados
				var y: float = ALTO * (k + v[1]) / pisos
				# Abollada, y con el borde cortado a mano
				var r := ANCHO * (1.0 + 0.025 * sin(g * 3.0 + y * 20.0) + 0.012 * sin(k * 2.1))
				if k + v[1] == pisos:
					y += 0.006 * sin(g * 11.0) * sin(g * 5.0)
				arma.set_uv(Vector2(g / TAU, y / ALTO))
				arma.add_vertex(Vector3(cos(g) * r, y, sin(g) * r))
	arma.generate_normals()
	arma.generate_tangents()
	var chapa := StandardMaterial3D.new()
	chapa.albedo_color = Color(0.17, 0.12, 0.085)
	chapa.albedo_texture = preload("res://assets/texturas/burned_ground_01_diff.jpg")
	chapa.uv1_scale = Vector3(2, 0.7, 1)
	chapa.metallic = 0.45
	chapa.roughness = 0.6
	chapa.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lata := MeshInstance3D.new()
	lata.mesh = arma.commit()
	lata.material_override = chapa
	# Si no, la sombra de la lata deja las caras a oscuras
	lata.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lata)


func _poner_carbones() -> void:
	var ruido := NoiseTexture2D.new()
	ruido.width = 256
	ruido.height = 256
	ruido.seamless = true
	var grano := FastNoiseLite.new()
	grano.frequency = 0.03
	ruido.noise = grano
	_brasa.shader = preload("res://shaders/brasa.gdshader")
	_brasa.set_shader_parameter("manchas", ruido)
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for i in 26:
		var c := MeshInstance3D.new()
		# La luz está casi encima de los carbones y los dejaría blancos: no los toca
		c.layers = 2
		var forma := SphereMesh.new()
		forma.radius = azar.randf_range(0.016, 0.030)
		forma.height = forma.radius * 1.6
		forma.radial_segments = 7
		forma.rings = 4
		c.mesh = forma
		c.material_override = _brasa
		var g := azar.randf() * TAU
		var r := sqrt(azar.randf()) * (ANCHO - 0.026)
		c.position = Vector3(cos(g) * r, ALTO * 0.66 + azar.randf() * 0.026 + (ANCHO - r) * 0.22, sin(g) * r)
		c.rotation = Vector3(azar.randf(), azar.randf(), azar.randf()) * TAU
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)


## Chispas sueltas que se lleva el viento.
func _soltar_chispas() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.06
	m.direction = Vector3(0.3, 1, 0.1)
	m.spread = 22.0
	m.initial_velocity_min = 0.25
	m.initial_velocity_max = 0.8
	m.gravity = Vector3(0.5, 0.25, 0.15)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.8
	m.turbulence_noise_scale = 4.0
	m.scale_min = 0.5
	m.alpha_curve = Aliento.curva([Vector2(0, 1), Vector2(0.6, 0.8), Vector2(1, 0)])
	var hoja := QuadMesh.new()
	hoja.size = Vector2.ONE * 0.0032
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Mancha.redonda([Color.WHITE, Color(1, 1, 1, 0)], [0.3, 1.0])
	mat.albedo_color = Color(4.0, 1.5, 0.4)
	hoja.material = mat
	var p := GPUParticles3D.new()
	p.amount = 9
	p.lifetime = 1.9
	p.process_material = m
	p.draw_pass_1 = hoja
	p.position.y = ALTO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
