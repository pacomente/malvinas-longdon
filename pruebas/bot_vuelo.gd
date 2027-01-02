class_name BotVuelo
extends Node
## Maneja el avión en las pruebas y en las películas, con el mismo mando que usa el jugador: una altura y un rumbo a los que llegar.

var piloto: Pilotaje
var altura := 18.0
var rumbo := 0.0
## Si se la dan, juega sola el vuelo de esa escena.
var escena: ElAtlanticoSur
var c: ElCieloEnGuerra
var san_carlos: SanCarlos

var _va := 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(piloto) or not piloto.activo:
		return
	var v := piloto.vuelo
	_va += delta
	if c:
		_cielo()
	if escena:
		_atlantico()
	if san_carlos:
		_bahia()
	var falta := angle_difference(v.rumbo, rumbo)
	var quiere := clampf((altura - v.altura) * 0.016, -0.24, 0.30)
	piloto.mando_fijo = Vector2(clampf(-falta * 3.2, -1.0, 1.0), clampf(quiere / Pilotaje.TREPA + (quiere - v.giro.x) * 1.2, -1.0, 1.0))


func _atlantico() -> void:
	var t := piloto.tablero
	rumbo = piloto.vuelo.rumbo - escena._hacia_el_buque()
	var sube: bool = "Subí" in (escena.get_node("Pantalla/Objetivo") as Label).text
	altura = 92.0 if sube and (escena._paso == 1 or escena._a_cuanto_esta() < ElAtlanticoSur.LEJOS[2]) else 15.0
	piloto.set_meta("tira", t.trabado and escena._a_cuanto_esta() < 7600.0)
	if escena._mar.misil.visible and "vuelta" in (escena.get_node("Pantalla/Objetivo") as Label).text:
		rumbo = -2.6
		altura = 14.0


func _cielo() -> void:
	var v := piloto.vuelo
	if c.trecho == ElCieloEnGuerra.Trecho.VUELTA:
		altura = 1900.0 + 40.0 * sin(_va * 0.3)
		rumbo = 0.25 * sin(_va * 0.2)
		return
	var va := c._en_la_ruta()
	var adelanta := 900.0
	var x := ElCieloEnGuerra._ruta(va.y - adelanta) - ElCieloEnGuerra._ruta(va.y) - va.x
	altura = maxf(v.tierra(v.lugar()), maxf(v.tierra(v.lugar() + v.adelante() * 350.0), maxf(v.tierra(v.lugar() + v.adelante() * 700.0), v.tierra(v.lugar() + v.adelante() * 1000.0)))) + 24.0
	if c._paso >= 2:
		x += 230.0 * sin(_va * 1.1)
	rumbo = -atan2(x, adelanta)
	if piloto.tablero.misil < 900.0:
		x += 700.0 * signf(sin(_va * 0.9))
	if c._paso == 3 and not v._buques.is_empty():
		var b: Vector3 = v._buques[0].get_meta("donde") - v.lugar()
		var lejos := Vector2(b.x, b.z).length()
		rumbo = -atan2(b.x, -b.z) + (0.16 * sin(_va * 1.3) if lejos > 1500.0 else 0.0) + (0.55 * signf(sin(_va * 0.9)) if piloto.tablero.misil < 900.0 and lejos > 1200.0 else 0.0)
		altura = 26.0
		piloto.set_meta("tira", lejos < 390.0)


func _bahia() -> void:
	var v := piloto.vuelo
	var p := v.lugar()
	var va := san_carlos._meta() - p
	var x := va.x
	var z := va.z
	altura = maxf(v.tierra(p), maxf(v.tierra(p + v.adelante() * 350.0), v.tierra(p + v.adelante() * 800.0))) + 30.0
	var lejos := Vector2(x, z).length()
	rumbo = -atan2(x, -z)
	if san_carlos._paso == 1:
		rumbo += 0.16 * sin(_va * 1.3) if lejos > 1300.0 else 0.0
		piloto.set_meta("tira", lejos < 400.0)
	elif san_carlos._paso >= 2:
		piloto.set_meta("tira", false)
		rumbo += 0.28 * sin(_va * 1.0)
		# Entre los buques, sin llevárselos por delante
		for i in san_carlos._bahia.naves.size():
			var q: Vector3 = (san_carlos._bahia.naves[i].get_meta("donde") as Vector3) - p
			var cerca := q.length()
			var de_lado := q.dot(v.adelante().cross(Vector3.UP))
			if cerca < 950.0 and q.dot(v.adelante()) > 0.0 and absf(de_lado) < 170.0:
				rumbo += 0.5 * signf(de_lado if absf(de_lado) > 5.0 else 1.0)
				altura = 44.0
	if piloto.tablero.misil < 900.0 and not (san_carlos._paso == 1 and lejos < 1200.0):
		rumbo += 0.6 * signf(sin(_va * 0.9))
