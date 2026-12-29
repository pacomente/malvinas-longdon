class_name Voceria
extends Node
## Los gritos del combate, de los dos lados: los que se llaman, los que suben gritando, los heridos y los que caen.
## Son grabaciones reales. Las líneas que se entienden las dice el diálogo; esto es lo que hay alrededor.
## No es un coro parejo: hay silencios, y cuando la historia habla los que están cerca se callan.

## Segundos entre un grito y otro, según cuántos británicos hay subiendo.
const POCOS := Vector2(2.6, 5.0)
const MUCHOS := Vector2(0.6, 1.7)
const SON_MUCHOS := 12.0
const NUESTROS := Vector2(4.5, 9.0)
const A_LA_VEZ := 5
const GRITA_AL_CAER := 0.7
const SE_QUEJA := 0.3
const CORO_CADA := 13.0

var ataque: Ataque
## Si lo hay, mientras alguien habla los argentinos no gritan encima.
var dialogo: Dialogo

var _falta := 2.0
var _nuestro := 5.0
var _coro := 0.0
var _suenan := 0


func _process(delta: float) -> void:
	_coro = maxf(0.0, _coro - delta)
	# Mientras suben en silencio, o cuando la pelea se detiene, no grita nadie
	if not ataque.is_physics_processing() or ataque.vivos.is_empty():
		return
	_falta -= delta
	if _falta <= 0.0:
		var k := clampf(ataque.vivos.size() / SON_MUCHOS, 0.0, 1.0)
		_falta = randf_range(lerpf(POCOS.x, MUCHOS.x, k), lerpf(POCOS.y, MUCHOS.y, k))
		var quien: Britanico = ataque.vivos.pick_random()
		gritar(quien, &"grito_asalto" if quien.corriendo() and randf() < 0.6 else &"grito_orden")
	_nuestro -= delta
	if _nuestro <= 0.0:
		_nuestro = randf_range(NUESTROS.x, NUESTROS.y)
		var hay := ataque.companeros.filter(func(c: Companero) -> bool: return c.visible and not c.herido())
		if hay and not (dialogo and dialogo.activo()):
			gritar(hay.pick_random(), &"grito_nuestro")


## Cada uno con su voz: siempre el mismo tono.
func gritar(quien: Infante, que: StringName) -> void:
	if _suenan >= A_LA_VEZ:
		return
	_suenan += 1
	var p := Sonidos.tocar_en(que, quien.boca())
	p.pitch_scale *= quien.tono
	p.tree_exited.connect(func() -> void: _suenan -= 1)


## Una oleada entera que se larga ladera arriba.
func se_largan(desde: Vector3) -> void:
	if _coro > 0.0 or not ataque.is_physics_processing():
		return
	_coro = CORO_CADA
	Sonidos.tocar_en(&"grito_asalto_coro", desde + Vector3.UP * 1.5)


func le_dieron(quien: Infante) -> void:
	gritar(quien, &"grito_dolor")


func cayo(quien: Infante) -> void:
	if randf() < GRITA_AL_CAER:
		gritar(quien, &"grito_caida")
	if randf() < SE_QUEJA:
		get_tree().create_timer(randf_range(2.5, 7.0), false).timeout.connect(func() -> void:
			if is_instance_valid(quien) and ataque.is_physics_processing():
				gritar(quien, &"grito_quejido"))
