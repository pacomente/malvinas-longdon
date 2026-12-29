class_name Tablero
extends CanvasLayer
## Arma, cartuchos, retícula y ayuda del campo de tiro.

const NOMBRES_VISTA: Array[String] = ["Primera persona", "Desde atrás", "De costado", "De frente"]

@export var tirador: Tirador

## La cruz de la mira cuando un tiro llega.
const ACERTO := Color(1.0, 0.82, 0.5)
const LO_BAJO := Color(1.0, 0.25, 0.14)

var _marca := 0.0
var _color_marca := ACERTO

@onready var _arma: Label = $Arma
@onready var _cartuchos: Label = $Cartuchos
@onready var _modo: Label = $Modo
@onready var _aviso: Label = $Aviso
@onready var _golpe: Label = $Golpe
@onready var _vista: Label = $Vista
@onready var _reticula: Control = $Reticula


func _ready() -> void:
	tirador.cambio.connect(actualizar)
	tirador.sin_cartuchos.connect(avisar.bind("Sin cartuchos: recargá con R"))
	_reticula.draw.connect(_dibujar_reticula)
	_aviso.modulate.a = 0.0
	_golpe.modulate.a = 0.0
	actualizar()


func _process(delta: float) -> void:
	_marca = maxf(0.0, _marca - delta * 4.0)
	_reticula.queue_redraw()


func actualizar() -> void:
	_arma.text = tirador.arma.nombre
	_cartuchos.text = "Recargando…" if tirador.recargando() else "%d / %d" % [tirador.arma.cartuchos, tirador.arma.capacidad]
	_cartuchos.modulate = Color(1.0, 0.55, 0.4) if tirador.arma.cartuchos <= 3 and not tirador.recargando() else Color.WHITE
	_modo.text = tirador.arma.nombre_del_modo()
	_vista.text = NOMBRES_VISTA[tirador.vista]


func avisar(texto: String) -> void:
	_mostrar(_aviso, texto, 1.6)


func acertar(texto: String, color := ACERTO) -> void:
	_marca = 1.0
	_color_marca = color
	_mostrar(_golpe, texto, 1.4)


func _mostrar(cartel: Label, texto: String, segundos: float) -> void:
	cartel.text = texto
	cartel.modulate.a = 1.0
	var viejo: Tween = cartel.get_meta("tween") if cartel.has_meta("tween") else null
	if viejo:
		viejo.kill()
	var t := cartel.create_tween()
	t.tween_interval(segundos)
	t.tween_property(cartel, "modulate:a", 0.0, 0.5)
	cartel.set_meta("tween", t)


## Cuatro rayitas que se abren al moverse. Apuntando en primera persona se usa la mira del arma.
func _dibujar_reticula() -> void:
	var propia := tirador.vista == Tirador.Vista.PROPIA
	if tirador.vista in [Tirador.Vista.COSTADO, Tirador.Vista.FRENTE]:
		return
	var alfa := 1.0 - tirador.punteria if propia else 1.0
	if tirador.corriendo() or tirador.recargando():
		alfa *= 0.25
	var centro := _reticula.size / 2.0
	if not propia:
		centro = tirador.donde_pega_en_pantalla()
	var abre := lerpf(16.0, 5.0, tirador.punteria) + Vector2(tirador.velocity.x, tirador.velocity.z).length() * 5.0
	for hacia: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_reticula.draw_line(centro + hacia * (abre - 1.0), centro + hacia * (abre + 13.0), Color(0, 0, 0, 0.5 * alfa), 5.0, true)
		_reticula.draw_line(centro + hacia * abre, centro + hacia * (abre + 12.0), Color(0.96, 0.94, 0.89, 0.9 * alfa), 2.5, true)
	if _marca > 0.0:
		for hacia: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_reticula.draw_line(centro + hacia * 8.0, centro + hacia * 18.0, Color(_color_marca, _marca), 3.0, true)
