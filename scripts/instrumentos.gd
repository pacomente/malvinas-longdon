class_name Instrumentos
extends SubViewport
## El tablero de la cabina: relojes de aguja de los años sesenta, dibujados con lo que de verdad está haciendo el avión.
## Las caras se dibujan una vez; las agujas, en cada cuadro.

## Centímetros del tablero, y cuántos puntos lleva cada uno.
const MIDE := Vector2(70, 42)
const PUNTOS := 18.0
const LETRA: Font = preload("res://assets/fuentes/barlow_500.woff2")
const PINTURA := Color(0.90, 0.89, 0.80)
const CHAPA := Color(0.105, 0.115, 0.108)
const ROJO := Color(0.86, 0.13, 0.07)

## Nudos, pies y grados, como en el avión. Los pone Cabina.
var velocidad := 0.0
var altura := 0.0
var sobre_el_piso := 0.0
var rumbo := 0.0
var cabeceo := 0.0
var rolido := 0.0
var trepa := 0.0
var carga := 1.0
var motor := 0.9
var dano := 0.0
var visto := 0.0
var misil := false
var matricula := "C-251"
var tiempo := 0.0

var _caras := Control.new()
var _agujas := Control.new()


func _init() -> void:
	size = Vector2i(MIDE * PUNTOS)
	disable_3d = true
	msaa_2d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _ready() -> void:
	# Lo fijo son más de mil trazos: se pintan una sola vez en una lámina aparte, y cada cuadro solo apoya la lámina y dibuja las agujas
	var lamina := SubViewport.new()
	lamina.size = size
	lamina.disable_3d = true
	lamina.msaa_2d = msaa_2d
	lamina.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(lamina)
	lamina.add_child(_caras)
	var fondo := TextureRect.new()
	fondo.texture = lamina.get_texture()
	fondo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(fondo)
	add_child(_agujas)
	for c: Control in [_caras, _agujas]:
		c.scale = Vector2.ONE * PUNTOS
	_caras.draw.connect(_dibujar_caras)
	_agujas.draw.connect(_dibujar_agujas)


func _process(delta: float) -> void:
	tiempo += delta
	_agujas.queue_redraw()


# --- Lo fijo

func _texto(en: Control, que: String, p: Vector2, alto: float, color := PINTURA) -> void:
	# La letra se pide grande y se achica: si no, a esta escala sale en bloques
	var k := 0.05
	var w := LETRA.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	en.draw_set_transform(p, 0.0, Vector2.ONE * alto * k)
	en.draw_string(LETRA, Vector2(-w * 0.5, 8.0), que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, color)
	en.draw_set_transform(Vector2.ZERO)


func _esfera(p: Vector2, r: float, nombre: String) -> void:
	_caras.draw_circle(p + Vector2(0.10, 0.16), r + 0.55, Color(0, 0, 0, 0.45), true, -1, true)
	_caras.draw_circle(p, r + 0.42, Color(0.045, 0.047, 0.046), true, -1, true)
	_caras.draw_arc(p, r + 0.36, PI * 1.05, PI * 1.85, 40, Color(0.30, 0.31, 0.30), 0.10, true)
	_caras.draw_circle(p, r, Color(0.012, 0.012, 0.013), true, -1, true)
	for i in 4:
		var t := p + Vector2.from_angle(PI * 0.25 + i * PI * 0.5) * (r + 1.05)
		_caras.draw_circle(t, 0.30, Color(0.19, 0.195, 0.185), true, -1, true)
		_caras.draw_line(t + Vector2(-0.18, 0.1 * (i - 1.5)), t + Vector2(0.18, -0.1 * (i - 1.5)), Color(0.03, 0.03, 0.03), 0.07, true)
	if nombre != "":
		_texto(_caras, nombre, p + Vector2(0, r * 0.27), 0.62, Color(PINTURA, 0.6))


func _rayas(p: Vector2, r: float, desde: float, hasta: float, cuantas: int, cada: int, numeros: Array) -> void:
	for i in cuantas + 1:
		var a := lerpf(desde, hasta, i / float(cuantas)) - PI * 0.5
		var d := Vector2.from_angle(a)
		var larga := i % cada == 0
		_caras.draw_line(p + d * r * 0.95, p + d * r * (0.78 if larga else 0.87), PINTURA, 0.11 if larga else 0.06, true)
		if larga and int(i / float(cada)) < numeros.size():
			_texto(_caras, str(numeros[int(i / float(cada))]), p + d * r * 0.64, 1.0 if r > 3.5 else 0.8)


func _dibujar_caras() -> void:
	_caras.draw_rect(Rect2(Vector2.ZERO, MIDE), CHAPA)
	# Desgaste: manchas y raspones que dejan ver la chapa
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for i in 340:
		var p := Vector2(azar.randf() * MIDE.x, azar.randf() * MIDE.y)
		_caras.draw_circle(p, azar.randf_range(0.2, 2.2), Color(0.16, 0.17, 0.155, 0.05) if i % 2 else Color(0.03, 0.03, 0.03, 0.06), true, -1, true)
	for i in 70:
		var p := Vector2(azar.randf() * MIDE.x, azar.randf() * MIDE.y)
		_caras.draw_line(p, p + Vector2(azar.randfn(0, 0.8), azar.randfn(0, 0.5)), Color(0.42, 0.42, 0.39, azar.randf_range(0.15, 0.5)), 0.06, true)
	# Las chapas atornilladas
	for r: Rect2 in [Rect2(1, 7, 12.6, 20), Rect2(1, 28.5, 12.6, 12.5), Rect2(55.8, 5, 13.2, 27), Rect2(15, 33.8, 40, 7.4)]:
		_caras.draw_rect(r, Color(0.075, 0.083, 0.078))
		_caras.draw_rect(r, Color(0.02, 0.02, 0.02), false, 0.09)
		_caras.draw_line(r.position, r.position + Vector2(r.size.x, 0), Color(0.24, 0.25, 0.24, 0.6), 0.07)
		for e: Vector2 in [Vector2(0.6, 0.6), Vector2(r.size.x - 0.6, 0.6), r.size - Vector2(0.6, 0.6), Vector2(0.6, r.size.y - 0.6)]:
			_caras.draw_circle(r.position + e, 0.22, Color(0.27, 0.27, 0.26), true, -1, true)
	_esfera(Vector2(20, 14), 4.4, "NUDOS")
	_rayas(Vector2(20, 14), 4.4, 0.25, TAU - 0.35, 42, 6, ["0", "100", "200", "300", "400", "500", "600", "700"])
	_esfera(Vector2(50.5, 14), 4.4, "PIES")
	_rayas(Vector2(50.5, 14), 4.4, 0.0, TAU, 50, 5, ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"])
	_esfera(Vector2(20, 26.5), 3.9, "RADIO ALT")
	_rayas(Vector2(20, 26.5), 3.9, 0.2, TAU - 1.0, 30, 5, ["0", "50", "100", "200", "300", "400", "500"])
	_esfera(Vector2(50.5, 26.5), 3.9, "TREPADA")
	_rayas(Vector2(50.5, 26.5), 3.9, -PI, PI, 24, 4, ["", "4", "2", "0", "2", "4", ""])
	_esfera(Vector2(35, 13.4), 6.3, "")
	_esfera(Vector2(35, 27.6), 5.3, "")
	_esfera(Vector2(7.4, 12.6), 3.0, "")
	_rayas(Vector2(7.4, 12.6), 3.0, 0.0, TAU, 60, 5, ["12", "", "", "3", "", "", "6", "", "", "9", "", ""])
	_esfera(Vector2(7.4, 21.6), 3.0, "G")
	_rayas(Vector2(7.4, 21.6), 3.0, -2.4, 2.4, 24, 4, ["-2", "0", "2", "4", "6", "8", "10"])
	_esfera(Vector2(62.4, 10.2), 3.5, "RPM %")
	_rayas(Vector2(62.4, 10.2), 3.5, 0.0, 4.7, 50, 10, ["0", "20", "40", "60", "80", "100"])
	_esfera(Vector2(62.4, 19.2), 3.0, "TEMP °C")
	_rayas(Vector2(62.4, 19.2), 3.0, -2.3, 2.3, 20, 5, ["2", "4", "6", "8", "10"])
	_esfera(Vector2(62.4, 27.4), 3.0, "COMB LB")
	_rayas(Vector2(62.4, 27.4), 3.0, -2.3, 2.3, 16, 4, ["0", "2", "4", "6", "8"])
	# Zona roja de vueltas y de temperatura
	_caras.draw_arc(Vector2(62.4, 10.2), 3.32, 4.5 - PI * 0.5, 4.95 - PI * 0.5, 12, ROJO, 0.26, true)
	_caras.draw_arc(Vector2(62.4, 19.2), 2.85, 1.5 - PI * 0.5, 2.3 - PI * 0.5, 16, ROJO, 0.24, true)
	# Armamento y llaves
	_texto(_caras, "ARMAMENTO", Vector2(7.3, 30.0), 0.95)
	_texto(_caras, "IZQ     CENTRO     DER", Vector2(7.3, 34.4), 0.75)
	_texto(_caras, "SEGURO         ARMADO", Vector2(7.3, 39.6), 0.7)
	for i in 3:
		_llave(Vector2(3.8 + i * 3.5, 36.6), i != 0)
	for i in 9:
		_llave(Vector2(18.2 + i * 4.2, 37.4), i % 3 != 1)
		_texto(_caras, ["BAT", "GEN", "RADIO", "IFF", "TACAN", "LUCES", "HIELO", "BOMBA", "TREN"][i], Vector2(18.2 + i * 4.2, 40.2), 0.78, Color(PINTURA, 0.8))
	_texto(_caras, matricula, Vector2(35, 35.0), 0.95, Color(PINTURA, 0.7))


func _llave(p: Vector2, arriba: bool) -> void:
	_caras.draw_circle(p, 0.62, Color(0.20, 0.205, 0.2), true, -1, true)
	_caras.draw_circle(p, 0.40, Color(0.03, 0.03, 0.03), true, -1, true)
	var q := p + Vector2(0.05, -1.25 if arriba else 1.25)
	_caras.draw_line(p + Vector2(0.18, 0.2), q + Vector2(0.18, 0.2), Color(0, 0, 0, 0.5), 0.5, true)
	_caras.draw_line(p, q, Color(0.56, 0.56, 0.53), 0.36, true)
	_caras.draw_circle(q, 0.33, Color(0.76, 0.75, 0.70), true, -1, true)


# --- Lo que se mueve

func _aguja(p: Vector2, r: float, a: float, ancho := 0.30, color := PINTURA) -> void:
	var d := Vector2.from_angle(a - PI * 0.5)
	var l := Vector2(-d.y, d.x) * ancho * 0.5
	var s := Vector2(0.10, 0.17)
	_agujas.draw_colored_polygon(PackedVector2Array([p - d * r * 0.2 + l + s, p + d * r + s, p - d * r * 0.2 - l + s]), Color(0, 0, 0, 0.55))
	_agujas.draw_colored_polygon(PackedVector2Array([p - d * r * 0.2 + l, p + d * r * 0.72 + l * 0.9, p + d * r, p + d * r * 0.72 - l * 0.9, p - d * r * 0.2 - l]), color)
	_agujas.draw_circle(p, ancho * 1.3, Color(0.10, 0.10, 0.10), true, -1, true)


func _dibujar_agujas() -> void:
	var tiembla := sin(tiempo * 41.0) * 0.006 + sin(tiempo * 67.0) * 0.004
	_aguja(Vector2(20, 14), 3.6, 0.25 + clampf(velocidad / 700.0, 0.0, 1.0) * (TAU - 0.60) + tiembla)
	# Altímetro: la larga da una vuelta cada mil pies
	_aguja(Vector2(50.5, 14), 2.4, altura / 10000.0 * TAU, 0.45)
	_aguja(Vector2(50.5, 14), 3.8, altura / 1000.0 * TAU + tiembla, 0.28)
	var pies := sobre_el_piso
	var va := pies / 50.0 if pies < 100.0 else 2.0 + (pies - 100.0) / 100.0
	_aguja(Vector2(20, 26.5), 3.2, 0.2 + clampf(va / 6.0, 0.0, 1.0) * (TAU - 1.2) + tiembla, 0.28, PINTURA if pies > 80.0 else Color(1.0, 0.72, 0.25))
	_aguja(Vector2(50.5, 26.5), 3.1, -PI * 0.5 + clampf(trepa / 6000.0, -1.0, 1.0) * PI + tiembla * 2.0)
	_aguja(Vector2(7.4, 12.6), 1.7, (15.0 + 12.0 / 60.0 + tiempo / 3600.0) / 12.0 * TAU, 0.28)
	_aguja(Vector2(7.4, 12.6), 2.4, (12.0 + tiempo / 60.0) / 60.0 * TAU, 0.2)
	_aguja(Vector2(7.4, 12.6), 2.6, floorf(tiempo) / 60.0 * TAU, 0.10, Color(0.95, 0.5, 0.2))
	_aguja(Vector2(7.4, 21.6), 2.4, -2.4 + clampf((carga + 2.0) / 12.0, 0.0, 1.0) * 4.8 + tiembla * 2.0)
	_aguja(Vector2(62.4, 10.2), 2.8, clampf(motor, 0.0, 1.06) * 4.7 + tiembla)
	_aguja(Vector2(62.4, 19.2), 2.4, lerpf(-0.6, 1.0, motor) + dano * 1.1 + tiembla)
	_aguja(Vector2(62.4, 27.4), 2.4, 0.9 - tiempo * 0.0022 - dano * 0.9)
	_horizonte(Vector2(35, 13.4), 6.3)
	_brujula(Vector2(35, 27.6), 5.3)
	# Avisos
	var late := fmod(tiempo, 0.5) < 0.3
	_aviso(Vector2(27.4, 3.4), "RADAR", Color(1.0, 0.62, 0.12), visto > 0.05 and late)
	_aviso(Vector2(35, 3.4), "MISIL", ROJO, misil and late)
	_aviso(Vector2(42.6, 3.4), "FUEGO", ROJO, dano > 0.55 and late)
	_aviso(Vector2(50.2, 3.4), "HIDR", Color(1.0, 0.62, 0.12), dano > 0.2)
	_aviso(Vector2(19.8, 3.4), "BAJO", Color(1.0, 0.62, 0.12), sobre_el_piso < 60.0 and late)


func _aviso(p: Vector2, que: String, color: Color, si: bool) -> void:
	var r := Rect2(p - Vector2(3.1, 1.25), Vector2(6.2, 2.5))
	_agujas.draw_rect(r.grow(0.25), Color(0.02, 0.02, 0.02))
	_agujas.draw_rect(r, color if si else Color(color.r * 0.10, color.g * 0.10, color.b * 0.10))
	_texto(_agujas, que, p, 1.35, Color(0.02, 0.01, 0.0) if si else Color(color, 0.30))


## La bola: cielo arriba, tierra abajo.
func _horizonte(p: Vector2, r: float) -> void:
	var baja := clampf(cabeceo, -1.2, 1.2) * r * 1.5
	# x a la derecha, y hacia el cielo, girado con el avión
	var x := Vector2(cos(rolido), sin(rolido))
	var y := Vector2(x.y, -x.x)
	var R := r * 0.86
	var medio := clampf(-baja, -R * 0.98, R * 0.98)
	_agujas.draw_circle(p, R, Color(0.50, 0.60, 0.66), true, -1, true)
	var a := asin(medio / R)
	var arco := PackedVector2Array()
	for i in 33:
		var t := lerpf(a, -PI - a, i / 32.0)
		arco.append(p + (x * cos(t) + y * sin(t)) * R)
	_agujas.draw_colored_polygon(arco, Color(0.13, 0.095, 0.065))
	var largo := sqrt(maxf(R * R - medio * medio, 0.0))
	_agujas.draw_line(p + y * medio - x * largo, p + y * medio + x * largo, PINTURA, 0.16, true)
	for g in range(-60, 61, 10):
		var h := deg_to_rad(g) * r * 1.5 - baja
		if g == 0 or absf(h) > R * 0.72:
			continue
		var m := 1.5 if g % 30 == 0 else 0.8
		_agujas.draw_line(p + y * h - x * m, p + y * h + x * m, Color(0.95, 0.95, 0.9) if g < 0 else Color(0.05, 0.06, 0.07), 0.1, true)
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12.0)
		_agujas.draw_line(p + d * R, p + d * (R + 0.6), PINTURA, 0.12, true)
	var q := p + y * (R + 0.1)
	_agujas.draw_colored_polygon(PackedVector2Array([q, q - y * 0.9 + x * 0.45, q - y * 0.9 - x * 0.45]), PINTURA)
	# El avioncito fijo
	var amarillo := Color(1.0, 0.68, 0.10)
	for s: float in [-1.0, 1.0]:
		_agujas.draw_polyline(PackedVector2Array([p + Vector2(3.4 * s, 0), p + Vector2(1.3 * s, 0), p + Vector2(0.7 * s, 0.7)]), amarillo, 0.30, true)
	_agujas.draw_circle(p, 0.24, amarillo, true, -1, true)


func _brujula(p: Vector2, r: float) -> void:
	for i in 72:
		var a := deg_to_rad(i * 5.0) - rumbo - PI * 0.5
		var d := Vector2.from_angle(a)
		_agujas.draw_line(p + d * r * 0.95, p + d * r * (0.82 if i % 2 == 0 else 0.88), PINTURA, 0.09, true)
		if i % 6 == 0:
			var que: String = ["N", "3", "6", "E", "12", "15", "S", "21", "24", "O", "30", "33"][i / 6]
			_agujas.draw_set_transform(p + d * r * 0.66, a + PI * 0.5, Vector2.ONE * 0.06)
			var w := LETRA.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_agujas.draw_string(LETRA, Vector2(-w * 0.5, 8), que, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PINTURA if i % 18 else Color(1.0, 0.68, 0.10))
	_agujas.draw_set_transform(Vector2.ZERO)
	_agujas.draw_line(p + Vector2(0, -r * 0.42), p + Vector2(0, r * 0.38), Color(1.0, 0.68, 0.10), 0.22, true)
	_agujas.draw_line(p + Vector2(-1.4, -0.3), p + Vector2(1.4, -0.3), Color(1.0, 0.68, 0.10), 0.22, true)
	_agujas.draw_line(p + Vector2(-0.7, 1.5), p + Vector2(0.7, 1.5), Color(1.0, 0.68, 0.10), 0.18, true)
	_agujas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.8), p + Vector2(-0.4, -r), p + Vector2(0.4, -r)]), ROJO)
