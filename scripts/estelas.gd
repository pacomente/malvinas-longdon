class_name Estelas
extends MeshInstance3D
## Las cintas que dejan los aviones en el aire: el humo gris del motor, el vapor de las puntas de las alas cuando doblan
## y el humo negro del que está tocado. Se recuerdan los lugares del mundo que corre y se dibujan como cintas que miran a la cámara.

const PUNTOS := 34
const CADA := 0.045

var vuelo: Vuelo
## Cuánto humo tira el motor. El del Skyhawk se veía de lejos.
var humea := 1.0
## Cuánto daño tiene el avión del jugador, de 0 a 1.
var dano := 0.0
## El compañero al que le dieron, y cuánto. -1: ninguno.
var tocado := -1
var dano_tocado := 0.0

## Por avión, tres filas de puntos (tobera, ala izquierda, ala derecha). Cada punto: lugar y cuánto se ve (w).
var _filas: Array[PackedVector4Array] = []
var _dibujo := ImmediateMesh.new()
var _falta := 0.0
var _antes: Array[Basis] = []


func _init(de: Vuelo) -> void:
	vuelo = de


func _ready() -> void:
	mesh = _dibujo
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3000.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 2
	m.albedo_texture = _hebra()
	m.texture_repeat = true
	material_override = m


## Borde blando a lo ancho, y a lo largo desparejo.
static func _hebra() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.seed = 11
	ruido.frequency = 0.03
	ruido.fractal_octaves = 4
	var hoja := ruido.get_seamless_image(128, 64)
	var imagen := Image.create(128, 64, true, Image.FORMAT_RGBA8)
	for x in 128:
		for y in 64:
			var v := absf(y - 31.5) / 31.5
			var n := hoja.get_pixel(x, y).r
			imagen.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - v * v) * (0.35 + n * 1.1) - v * 0.25, 0.0, 1.0)))
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)


func limpiar() -> void:
	_filas.clear()


func _process(delta: float) -> void:
	var cuantos := vuelo._aviones.size()
	if _filas.size() != cuantos * 3:
		_filas.clear()
		_antes.clear()
		for i in cuantos * 3:
			_filas.append(PackedVector4Array())
		for a in vuelo._aviones:
			_antes.append(a.basis)
	_falta -= delta
	var toca := _falta <= 0.0
	if toca:
		_falta = CADA
	var yo := vuelo.lugar()
	_dibujo.clear_surfaces()
	var ojo := get_viewport().get_camera_3d()
	if ojo == null:
		return
	var mira := to_local(ojo.global_position)
	_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var algo := false
	for i in cuantos:
		var a := vuelo._aviones[i]
		if not a.visible:
			for k in 3:
				_filas[i * 3 + k].clear()
			continue
		var roto := dano if i == vuelo.mio else (dano_tocado if i == tocado else 0.0)
		var tira := smoothstep(0.35, 0.95, absf(a.basis.get_euler().z)) * 0.55
		if toca:
			for k in 3:
				var sale := a.transform * (Vector3(0, vuelo.boca.x, vuelo.boca.y + 0.3) if k == 0 else Vector3(vuelo.punta.x * (-1.0 if k == 1 else 1.0), vuelo.punta.y, vuelo.punta.z)) + yo
				var ve := (0.55 * humea + roto * 0.75) if k == 0 else tira
				var fila := _filas[i * 3 + k]
				fila.insert(0, Vector4(sale.x, sale.y, sale.z, ve))
				if fila.size() > PUNTOS:
					fila.resize(PUNTOS)
				_filas[i * 3 + k] = fila
		for k in 3:
			var ahora := a.transform * (Vector3(0, vuelo.boca.x, vuelo.boca.y + 0.3) if k == 0 else Vector3(vuelo.punta.x * (-1.0 if k == 1 else 1.0), vuelo.punta.y, vuelo.punta.z))
			algo = _cinta(_filas[i * 3 + k], ahora, yo, mira, k == 0, roto) or algo
	if not algo:
		for k in 3:
			_dibujo.surface_set_color(Color(0, 0, 0, 0))
			_dibujo.surface_add_vertex(Vector3.ZERO)
	_dibujo.surface_end()


func _cinta(fila: PackedVector4Array, ahora: Vector3, yo: Vector3, mira: Vector3, motor: bool, roto: float) -> bool:
	if fila.size() < 3:
		return false
	var color := Color(0.17, 0.16, 0.155).lerp(Color(0.03, 0.028, 0.026), roto) if motor else Color(0.93, 0.96, 1.0)
	var antes := ahora
	var lado_antes := Vector3.ZERO
	var ve_antes := fila[0].w
	var u_antes := 0.0
	for j in fila.size():
		var f := fila[j]
		var p := Vector3(f.x, f.y, f.z) - yo
		var va := p - antes
		if va.length() < 0.05:
			continue
		var u := float(j + 1) / PUNTOS
		var ancho := (0.42 + u * (2.0 + 3.0 * roto)) if motor else 0.05 + u * 0.22
		var lado := va.cross(mira - p).normalized() * ancho
		# Se deshace hacia el final
		var ve := f.w * (1.0 - u) * (1.0 if j > 0 else 0.6)
		if lado_antes == Vector3.ZERO:
			lado_antes = lado.normalized() * (0.34 if motor else 0.04)
		if ve > 0.004 or ve_antes > 0.004:
			for v: Array in [[antes - lado_antes, u_antes, 0.0, ve_antes], [antes + lado_antes, u_antes, 1.0, ve_antes], [p + lado, u, 1.0, ve], [antes - lado_antes, u_antes, 0.0, ve_antes], [p + lado, u, 1.0, ve], [p - lado, u, 0.0, ve]]:
				_dibujo.surface_set_color(Color(color.r, color.g, color.b, v[3]))
				_dibujo.surface_set_uv(Vector2(v[1] * 5.0, v[2]))
				_dibujo.surface_add_vertex(v[0])
		antes = p
		lado_antes = lado
		ve_antes = ve
		u_antes = u
	return true
