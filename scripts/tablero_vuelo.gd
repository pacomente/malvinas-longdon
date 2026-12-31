class_name TableroVuelo
extends Control
## Lo poco que se dibuja encima cuando el jugador vuela: la altura, cuánto lo ve el radar y, si el avión lo tiene, la pantalla del radar propio.

const CLARO := Color(1.0, 0.98, 0.90, 1.0)
const APAGADO := Color(0.90, 0.88, 0.80, 0.30)
const AVISO := Color(1.0, 0.60, 0.25, 1.0)
const VERDE := Color(0.42, 0.95, 0.55)
const LETRA: Font = preload("res://assets/fuentes/barlow_500.woff2")

var altura := 0.0
var rumbo := 0.0
## La altura desde la que lo ven. 0: no se marca.
var limite := 0.0
## De 0 a 1. Llena, lo descubrieron.
var visto := 0.0
## De 0 a 1: cuánto le pegaron.
var dano := 0.0
var con_radar := false
## Encendido solo cuando está alto; barre y, si hay algo, lo marca.
var barre := false
## Hacia dónde está lo que encontró, en radianes respecto de la trompa (positivo a la derecha). Nulo: nada.
var eco: Variant = null
var lejos := 1.0
## Desde adentro la altura se lee en los relojes: queda solo el número.
var en_cabina := false
var trabado := false
## Si no es nulo, una flecha hacia donde hay que doblar.
var volver: Variant = null
## A cuántos metros viene el misil que lo sigue. Infinito: ninguno.
var misil := INF

var _va := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_va += delta


func _draw() -> void:
	if size.y < 1.0:
		return
	var u := size.y / 720.0
	_altimetro(u)
	if visto > 0.02:
		_los_ven(u)
	if dano > 0.0:
		_decir("Avión dañado: %d %%" % roundi(dano * 100.0), Vector2(58.0 * u, size.y - 26.0 * u), 19.0 * u, AVISO)
	if con_radar:
		_radar(Vector2(size.x - 120.0 * u, size.y - 118.0 * u), 78.0 * u, u)
	if misil < 6000.0:
		var late := 0.6 + 0.4 * sin(_va * lerpf(26.0, 9.0, clampf(misil / 2500.0, 0.0, 1.0)))
		_decir("MISIL  %d m" % (roundi(misil / 10.0) * 10), Vector2(size.x * 0.5, size.y * 0.27), 26.0 * u, Color(1.0, 0.28, 0.16, late), true)
	if volver != null:
		_flecha(float(volver), u)


func _decir(texto: String, donde: Vector2, alto: float, color: Color, centro := false) -> void:
	var ancho := LETRA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(alto)).x
	var p := donde - Vector2(ancho * 0.5 if centro else 0.0, 0)
	draw_string(LETRA, p + Vector2(1, 1) * alto * 0.06, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(alto), Color(0, 0, 0, 0.55 * color.a))
	draw_string(LETRA, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(alto), color)


func _altimetro(u: float) -> void:
	var x := 62.0 * u
	var abajo := size.y - 96.0 * u
	var alto := 190.0 * u
	# De 0 a 120 metros, que es donde importa; más arriba queda lleno
	var cuanto := clampf(sqrt(maxf(altura, 0.0) / 120.0), 0.0, 1.0)
	var pasado := limite > 0.0 and altura > limite
	if en_cabina:
		_decir("%d m" % roundi(maxf(altura, 0.0)), Vector2(x - 4.0 * u, abajo + 34.0 * u), 32.0 * u, AVISO if pasado or altura < 7.0 else CLARO)
		return
	# Un fondo que se deshace hacia la derecha: contra el sol también se lee
	var fondo := Color(0, 0, 0, 0.50)
	var nada := Color(0, 0, 0, 0.0)
	var a := abajo - alto - 18.0 * u
	var b := abajo + 78.0 * u
	var m := 60.0 * u
	draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(170.0 * u, a), Vector2(170.0 * u, b), Vector2(0, b)]), PackedColorArray([fondo, nada, nada, fondo]))
	draw_polygon(PackedVector2Array([Vector2(0, a - m), Vector2(170.0 * u, a), Vector2(0, a)]), PackedColorArray([nada, nada, fondo]))
	draw_rect(Rect2(x, abajo - alto, 5.0 * u, alto), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(x, abajo - alto * cuanto, 5.0 * u, alto * cuanto), AVISO if pasado or altura < 7.0 else CLARO)
	if limite > 0.0:
		var y := abajo - alto * sqrt(limite / 120.0)
		draw_line(Vector2(x - 8.0 * u, y), Vector2(x + 22.0 * u, y), AVISO, 1.6 * u, true)
		_decir("radar", Vector2(x + 27.0 * u, y + 5.0 * u), 16.0 * u, AVISO)
	_decir("%d m" % roundi(maxf(altura, 0.0)), Vector2(x - 4.0 * u, abajo + 34.0 * u), 32.0 * u, AVISO if pasado or altura < 7.0 else CLARO)


func _los_ven(u: float) -> void:
	var ancho := 240.0 * u
	var a := Vector2(size.x * 0.5 - ancho * 0.5, 62.0 * u)
	var late := 0.75 + 0.25 * sin(_va * lerpf(6.0, 20.0, visto))
	var c := Color(AVISO, clampf(visto * 6.0, 0.0, 1.0) * late)
	draw_rect(Rect2(a, Vector2(ancho, 5.0 * u)), Color(0, 0, 0, 0.4 * c.a))
	draw_rect(Rect2(a, Vector2(ancho * visto, 5.0 * u)), c)
	_decir("Los está viendo el radar", Vector2(size.x * 0.5, a.y - 9.0 * u), 20.0 * u, c, true)


func _radar(c: Vector2, r: float, u: float) -> void:
	draw_circle(c, r + 5.0 * u, Color(0.05, 0.055, 0.05, 0.92))
	draw_circle(c, r, Color(0.012, 0.06, 0.03, 0.95))
	var fuerza := 1.0 if barre or eco != null else 0.35
	# Abanico: la trompa arriba
	var pie := c + Vector2(0, r * 0.78)
	var largo := r * 1.5
	for k: float in [0.33, 0.66, 1.0]:
		draw_arc(pie, largo * k, -PI * 0.5 - 0.72 * k ** 0.2, -PI * 0.5 + 0.72 * k ** 0.2, 24, Color(VERDE, 0.24 * fuerza), 1.0 * u, true)
	draw_line(pie, pie + Vector2(0, -largo), Color(VERDE, 0.20 * fuerza), 1.0 * u, true)
	if barre:
		var a := sin(_va * 3.4) * 0.66
		for i in 10:
			var b := a - signf(cos(_va * 3.4)) * i * 0.03
			draw_line(pie, pie + Vector2(sin(b), -cos(b)) * largo, Color(VERDE, 0.5 * (1.0 - i / 10.0)), 1.6 * u, true)
	if eco != null and absf(float(eco)) < 0.7:
		var p := pie + Vector2(sin(float(eco)), -cos(float(eco))) * largo * clampf(lejos, 0.12, 0.96)
		draw_circle(p, 7.0 * u, Color(VERDE, 0.25))
		draw_circle(p, 3.2 * u, Color(0.8, 1.0, 0.85))
		if trabado:
			var q := 11.0 * u
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				draw_line(p + s * q, p + Vector2(s.x * 0.4, s.y) * q, Color(0.8, 1.0, 0.85), 1.6 * u, true)
				draw_line(p + s * q, p + Vector2(s.x, s.y * 0.4) * q, Color(0.8, 1.0, 0.85), 1.6 * u, true)
	draw_arc(c, r + 3.0 * u, 0, TAU, 48, Color(0.20, 0.21, 0.19), 5.0 * u, true)


func _flecha(para: float, u: float) -> void:
	if absf(para) < 0.06:
		return
	var s := signf(para)
	var p := Vector2(size.x * (0.5 + 0.36 * s), size.y * 0.46)
	var c := Color(CLARO, 0.55 + 0.35 * sin(_va * 5.0))
	for k in 2:
		var q := p + Vector2(s * k * 13.0 * u, 0)
		draw_polyline(PackedVector2Array([q + Vector2(-s * 11.0, -17.0) * u, q, q + Vector2(-s * 11.0, 17.0) * u]), c, 3.0 * u, true)
