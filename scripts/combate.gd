class_name Combate
extends Capitulo
## Lo que comparten las misiones de combate: los compañeros que gritan y avisan, las granadas, los morteros y lo que pasa cuando le pegan a alguien.

## Hasta dónde lastima una granada.
const ALCANCE_GRANADA := 7.0
## Los compañeros avisan si uno se les va por el costado: a qué distancia y cuántos radianes afuera de donde mira Martín.
const AVISAN_A := 27.0
const AFUERA_DE_LA_VISTA := 0.45
const GRANADA_CERCA := 14.0
const MORTERO_ATURDE := 11.0

var _gritos := Gritos.new()
var _companeros: Array[Companero] = []

@onready var _martin: Combatiente = $Jugador
@onready var _tablero: TableroCombate = $Tablero
@onready var _ataque: Ataque = $Ataque
@onready var _efectos: EfectosTiro = $Efectos


## Si ahora mismo los están atacando.
func peleando() -> bool:
	return false


func _al_caer_martin() -> void:
	pass


## Hay que llamarla en _ready, cuando los compañeros ya están en la escena.
func preparar_combate() -> void:
	_martin.impacto.connect(_al_pegar)
	_martin.lanzo.connect(func(g: Granada) -> void: g.exploto.connect(_al_explotar))
	_martin.paso_un_tiro.connect(_ataque.paso_un_tiro)
	_martin.cayo.connect(_al_caer_martin)
	_gritos.dialogo = _dialogo
	_ataque.voces.dialogo = _dialogo
	_gritos.puede_hablar = _puede_hablar
	add_child(_gritos)
	for c: Companero in $Companeros.get_children():
		c.ataque = _ataque
		c.grita.connect(_al_gritar)
		c.grita.connect(func(quien: Companero, que: String) -> void:
			if que == "herido":
				_ataque.voces.le_dieron(quien))
		_companeros.append(c)
		if c.nombre != "":
			_dialogo.lugares[c.nombre] = c
	_ataque.companeros = _companeros
	_respirar()
	_martin.herido.connect(func(_desde: Vector3) -> void:
		if _martin.vida < 50.0:
			_gritos.gritar("golpeado", "", true))
	_martin.recarga.connect(func() -> void:
		if peleando():
			_gritos.gritar("recargo", "Martín"))
	_martin.lanzo.connect(func(_g: Granada) -> void:
		_gritos.gritar("granada", "", true)
		for c in _companeros:
			if c.global_position.distance_to(_martin.global_position) < GRANADA_CERCA:
				c.agacharse(1.8))
	_martin.avisar.connect(func(_texto: String) -> void:
		if _martin.reserva == 0 and _martin.arma.cartuchos == 0:
			_gritos.gritar("sin_balas"))
	_vigilar()


func _al_gritar(quien: Companero, que: String) -> void:
	# Al herido no lo tapa nadie: su grito es lo que avisa que dejó de tirar
	_gritos.puede_hablar = func(_q: String) -> bool: return true
	_gritos.gritar(que, quien.nombre, que == "herido")
	_gritos.puede_hablar = _puede_hablar


## Una vez por segundo se fijan si alguno rodea por donde Martín no está mirando.
func _vigilar() -> void:
	while is_inside_tree():
		await _esperar(1.0)
		if not peleando() or not _martin.libre:
			continue
		for b in _ataque.vivos:
			if b.has_meta("avisado") or b.global_position.distance_to(_martin.global_position) > AVISAN_A:
				continue
			var hacia := _martin.to_local(b.global_position)
			var costado := atan2(hacia.x, -hacia.z)
			if absf(costado) > AFUERA_DE_LA_VISTA and absf(costado) < 2.4 and _gritos.gritar("derecha" if costado > 0 else "izquierda"):
				b.set_meta("avisado", true)
				break


## El vapor de Martín sale por debajo de la vista. Apuntando no, para que no tape la mira.
func _respirar() -> void:
	while true:
		await get_tree().create_timer(randf_range(4.0, 6.0), false).timeout
		if not is_inside_tree():
			return
		if _martin.libre and _martin.en_pie() and _martin.punteria < 0.1:
			var camara := _martin.camara()
			Aliento.soplar(self, camara.global_position + camara.global_basis * Vector3(0, -0.13, -0.16), -camara.global_basis.z, 0.045)


func _en_el_suelo(punto: Vector3) -> Vector3:
	return Vector3(punto.x, _ataque.suelo_en(punto), punto.z)


func _al_pegar(contra: Node3D) -> void:
	if contra is Britanico:
		_tablero.acertar("", Tablero.ACERTO if (contra as Britanico).vivo() else Tablero.LO_BAJO)
	elif contra is RigidBody3D:
		_tablero.acertar("")


func _al_explotar(donde: Vector3) -> void:
	_ataque.explotar(donde, ALCANCE_GRANADA)
	var lejos := _martin.pecho().distance_to(donde)
	if lejos < ALCANCE_GRANADA * 0.7 and _ataque.se_ve(donde + Vector3.UP * 0.3, _martin.pecho()):
		_martin.herir(lerpf(110.0, 15.0, lejos / (ALCANCE_GRANADA * 0.7)), donde)


func _mortero(lejos: float) -> void:
	var hacia := _ataque.frente.rotated(Vector3.UP, randf_range(-1.5, 1.5)) * lejos
	Explosion.en(self, _en_el_suelo(_martin.global_position + hacia), false, MORTERO_ATURDE)


func _puede_hablar(quien: String) -> bool:
	return _companeros.all(func(c: Companero) -> bool: return c.nombre != quien or not c.herido())
