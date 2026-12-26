class_name Mancha
## Texturas chicas para humo, polvo y destellos, hechas por código.

static var _humo: ImageTexture
static var _resplandor: ImageTexture

## Hojas de 6 x 6 cuadros con una explosión simulada (herramientas/simular_explosion.py).
const FUEGO: Texture2D = preload("res://assets/texturas/explosion_fuego.png")
const HUMO: Texture2D = preload("res://assets/texturas/explosion_humo.png")
const HOJA := 6
## Cuatro bocanadas sueltas, de borde deshilachado (herramientas/generar_bocanadas.py).
const BOCANADAS: Texture2D = preload("res://assets/texturas/bocanadas.png")


## Humo o fuego simulado para partículas: el material sabe pasar los cuadros de la hoja.
static func animado(hoja: Texture2D, sombreado := true, cuadros := HOJA) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if sombreado else BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.particles_anim_h_frames = cuadros
	mat.particles_anim_v_frames = cuadros
	mat.albedo_texture = hoja
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 1.2
	return mat


static func redonda(colores: Array[Color], lugares: Array[float]) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(lugares)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## Una luz que se apaga hacia afuera sin que se note dónde termina.
static func resplandor() -> ImageTexture:
	if _resplandor:
		return _resplandor
	var imagen := Image.create(128, 128, false, Image.FORMAT_RGBAH)
	for x in 128:
		for y in 128:
			var r := Vector2(x - 63.5, y - 63.5).length() / 63.5
			var luz := (exp(-r * r * 60.0) + exp(-r * 6.0) * 0.35) * smoothstep(1.0, 0.6, r)
			imagen.set_pixel(x, y, Color(1.0, lerpf(0.55, 0.95, minf(luz, 1.0)), lerpf(0.24, 0.8, minf(luz, 1.0)), luz))
	_resplandor = ImageTexture.create_from_image(imagen)
	return _resplandor


## Una bocanada con bordes desparejos.
static func humo() -> ImageTexture:
	if _humo:
		return _humo
	var ruido := FastNoiseLite.new()
	ruido.seed = 3
	ruido.frequency = 0.035
	ruido.fractal_octaves = 4
	var imagen := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for x in 128:
		for y in 128:
			var r := Vector2(x - 63.5, y - 63.5).length() / 63.5
			var n := ruido.get_noise_2d(x, y)
			var claro := clampf(0.8 + n * 0.6 - y / 128.0 * 0.25, 0.0, 1.0)
			imagen.set_pixel(x, y, Color(claro, claro, claro, clampf((0.75 - r + n * 0.55) * 2.0, 0.0, 1.0) * clampf((1.0 - r) * 5.0, 0.0, 1.0)))
	imagen.generate_mipmaps()
	_humo = ImageTexture.create_from_image(imagen)
	return _humo
