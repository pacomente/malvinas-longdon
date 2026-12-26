class_name TableroCombate
extends Tablero
## El tablero de la misión: además del cargador, lo que queda de reserva y las granadas.

const SEGUNDOS_AVISO := 1.6
const RADIO_AVISO := 150.0
## La lista de teclas se va sola a estos segundos de poder moverse. Con H vuelve un rato.
const SEGUNDOS_AYUDA := 11.0

var _borde := TextureRect.new()
## Desde dónde le pegaron y cuánto falta para que se borre el aviso.
var _golpes: Array[Dictionary] = []
var _pulso := 0.0
var _ayuda := SEGUNDOS_AYUDA


func _ready() -> void:
	super()
	_preparar_borde()
	_reticula.draw.connect(_dibujar_golpes)
	var martin := tirador as Combatiente
	tirador.sin_cartuchos.disconnect(avisar)
	tirador.sin_cartuchos.connect(func() -> void: avisar("Cargador vacío: apretá R" if martin.reserva > 0 else "No te quedan cargadores: buscá una caja"))
	martin.avisar.connect(avisar)
	martin.herido.connect(func(desde: Vector3) -> void:
		_pulso = 1.0
		_golpes.append({"desde": desde, "queda": SEGUNDOS_AVISO}))


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.physical_keycode == KEY_H:
		_ayuda = SEGUNDOS_AYUDA


func _process(delta: float) -> void:
	super(delta)
	if tirador.libre:
		_ayuda = maxf(0.0, _ayuda - delta)
	($Ayuda as Label).modulate.a = minf(1.0, _ayuda)
	_pulso = maxf(0.0, _pulso - delta * 1.8)
	var martin := tirador as Combatiente
	_borde.modulate.a = clampf((1.0 - martin.vida / Combatiente.VIDA) * 0.95 + _pulso * 0.45, 0.0, 1.0)
	for g in _golpes:
		g.queda -= delta
	_golpes = _golpes.filter(func(g: Dictionary) -> bool: return g.queda > 0.0)


## Los bordes se oscurecen cuando está herido.
func _preparar_borde() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.1, 0, 0, 0), Color(0.16, 0.015, 0.01, 0.12), Color(0.13, 0.01, 0.01, 0.92)])
	g.offsets = PackedFloat32Array([0.35, 0.6, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 144
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.08, 0.5)
	_borde.texture = t
	_borde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_borde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_borde.modulate.a = 0.0
	add_child(_borde)
	move_child(_borde, 0)


## Un arco alrededor de la mira señala de dónde vino cada tiro.
func _dibujar_golpes() -> void:
	var ojo := tirador.camara().global_transform
	for g in _golpes:
		var va: Vector3 = ojo.basis.inverse() * ((g.desde as Vector3) - ojo.origin)
		var angulo := atan2(va.x, -va.z) - PI / 2.0
		_reticula.draw_arc(_reticula.size / 2.0, RADIO_AVISO, angulo - 0.28, angulo + 0.28, 20, Color(0.95, 0.3, 0.18, minf(1.0, g.queda)), 9.0, true)


func actualizar() -> void:
	super()
	var martin := tirador as Combatiente
	if martin.montada:
		_cartuchos.text = "Cinta nueva…" if martin.montada.cargando() else "%d | %d" % [martin.arma.cartuchos, martin.montada.cintas * martin.arma.capacidad]
		_modo.text = "Beto pone la cinta   ·   E: soltar"
		_vista.text = ""
		return
	if martin.trabado:
		_cartuchos.text = "Destrabando…" if martin.recargando() else "Trabado"
		_cartuchos.modulate = Color(1.0, 0.55, 0.4)
	elif not martin.recargando():
		_cartuchos.text = "%d | %d" % [martin.arma.cartuchos, martin.reserva]
	_modo.text = "%s   ·   Granadas: %d" % [martin.arma.nombre_del_modo(), martin.granadas]
	_vista.text = ""
