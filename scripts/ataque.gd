class_name Ataque
extends Node3D
## Dirige a los británicos: los hace aparecer abajo, les elige las rocas y reparte los turnos, para que avancen de a dos y no tiren todos juntos.

signal oleada_vencida
signal bajas(quedan: int)

## Metros entre un punto y otro al buscar rocas donde esconderse.
const GRILLA := 1.3
## Con Ramón del hombro no se puede cubrir: los demás los tapan a tiros y les cuesta más.
const LLEVANDO := 1.5
const AVANZA := Vector2(7, 15)
const MUNDO := 1
const SUELO := 4
const SUSTO := 1.3
## Con qué probabilidad se agacha el que siente pasar un tiro: de Martín o de un compañero.
const SE_AGACHA := 0.55
const SE_AGACHA_CON_OTROS := 0.2
## Cuántas veces le tiran a Martín, si lo ven, en lugar de a un compañero.
const A_MARTIN := 0.62
## Con Ramón del hombro, los otros tiran para que les apunten a ellos.
const A_MARTIN_LLEVANDO := 0.3
## Los caídos que se ven son a lo sumo los últimos tantos: así no pesan.
const CAIDOS_A_LA_VISTA := 26
const COLOR_TRAZADORA := Color(4.2, 1.9, 0.6, 0.9)

@export var martin: Combatiente
@export var efectos: EfectosTiro
@export var caminos: NavigationMesh
## Dónde se pelea (x, z), y para qué lado están los británicos.
@export var terreno := Rect2(-30, -66, 60, 58)
@export var frente := Vector3(0, 0, -1)
## Cuánto más le erran a Martín. En el pozo es 1; corriendo por el campo hace falta más.
@export var erran := 1.0
## Cuántos pueden tirar a la vez. El resto espera agachado o corre.
@export var tiran_a_la_vez := 5
## Desde qué distancia salen, y cada cuántos segundos avanza cada uno.
## Lo más cerca que llegan de Martín.
@export var cerca := 10.0
@export var salen := Vector2(32, 37)
## Los que ya llegaron cerca cambian de piedra hacia los costados en lugar de quedarse.
@export var rodean := false
@export var cada_avance := Vector2(2.0, 4.5)

var vivos: Array[Britanico] = []
var todos: Array[Britanico] = []
## Los que pelean al lado de Martín.
var companeros: Array[Companero] = []
var voces := Voceria.new()

var _region := NavigationRegion3D.new()
## Lugares con una roca al lado.
var _rocas := PackedVector3Array()
var _ocupadas := {}
var _tirando: Array[Britanico] = []
var _avance := {}


func _ready() -> void:
	_region.navigation_mesh = caminos
	add_child(_region)
	voces.ataque = self
	add_child(voces)


## Busca dónde se pueden esconder. Hay que llamarla cuando el monte ya tiene sus choques.
func reconocer() -> void:
	# El mapa tarda unos pasos en estar listo; hasta entonces contesta cero
	while NavigationServer3D.map_get_iteration_id(_mapa()) == 0 or NavigationServer3D.map_get_closest_point(_mapa(), Vector3(0, 0, -30)) == Vector3.ZERO:
		await get_tree().physics_frame
	_rocas = buscar_rocas(terreno, -frente)


## Los lugares de esa zona con una roca que tapa de ese lado.
func buscar_rocas(zona: Rect2, de_donde: Vector3) -> PackedVector3Array:
	var hay := PackedVector3Array()
	var x := zona.position.x
	while x < zona.end.x:
		var z := zona.position.y
		while z < zona.end.y:
			var punto := NavigationServer3D.map_get_closest_point(_mapa(), Vector3(x, suelo_en(Vector3(x, 0, z)), z))
			if Vector2(punto.x - x, punto.z - z).length() < 0.6 and _tiene_roca(punto, de_donde):
				hay.append(punto)
			z += GRILLA
		x += GRILLA
	return hay


func _mapa() -> RID:
	return get_world_3d().navigation_map


func _tiene_roca(punto: Vector3, de_donde: Vector3) -> bool:
	for i in 8:
		var hacia := Vector3.BACK.rotated(Vector3.UP, i * TAU / 8.0)
		if hacia.dot(de_donde) > -0.1 and not se_ve(punto + Vector3.UP * 0.55, punto + Vector3.UP * 0.55 + hacia * 1.6):
			return true
	return false


func camino(desde: Vector3, hasta: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_mapa(), desde, hasta, true)


# --- Oleadas

## Una oleada de parejas. flancos: por qué lado va cada una (-1 izquierda, 0 de frente, 1 derecha).
func mandar(flancos: Array[int]) -> void:
	for i in flancos.size():
		var medio := Vector3(flancos[i] * 13.0 + randf_range(-4, 4), 0, -randf_range(salen.x, salen.y) - i * 1.2)
		_pareja(medio, flancos[i])
	if flancos.size() >= 3:
		voces.se_largan(Vector3(0, suelo_en(Vector3(0, 0, -salen.x)), -salen.x))
	bajas.emit(vivos.size())


## Los que ya están adentro, esperando: cada uno atrás de una roca de esa zona, separados, y no avanzan.
func guarnecer(zona: Rect2, cuantos: int, mira_a: Vector3) -> Array[Britanico]:
	var puestos := Array(buscar_rocas(zona, (mira_a - Vector3(zona.get_center().x, mira_a.y, zona.get_center().y)).normalized()))
	puestos.shuffle()
	var sirve := func(p: Vector3) -> bool: return se_ve(p + Vector3.UP * Britanico.OJOS_PARADO, mira_a + Vector3.UP * 1.4)
	puestos.sort_custom(func(a: Vector3, b: Vector3) -> bool: return sirve.call(a) and not sirve.call(b))
	var nuevos: Array[Britanico] = []
	for separados: float in [6.0, 3.5, 1.8]:
		for p: Vector3 in puestos:
			if nuevos.size() < cuantos and nuevos.all(func(b: Britanico) -> bool: return b.global_position.distance_to(p) > separados):
				var b := _aparecer(p, 0)
				b.companero = b
				_ocupadas[b] = b.global_position
				nuevos.append(b)
	bajas.emit(vivos.size())
	return nuevos


## Varios que salen de ese lugar y avanzan de a dos.
func mandar_desde(lugar: Vector3, parejas: int, ancho := 10.0) -> void:
	for i in parejas:
		var medio := lugar + frente.cross(Vector3.UP) * randf_range(-ancho, ancho) + frente * i * 1.5
		_pareja(medio, 0)
	bajas.emit(vivos.size())


## Los que estaban quietos atrás de su piedra también empiezan a avanzar, de a uno.
func que_salgan() -> void:
	for b in vivos:
		if not b.fijo and not _avance.has(b):
			_avance[b] = randf_range(0.5, 6.0)


func _pareja(medio: Vector3, flanco: int) -> void:
	var primero := _aparecer(medio + Vector3(-1.6, 0, 0), flanco)
	var segundo := _aparecer(medio + Vector3(1.6, 0, -1.5), flanco)
	primero.companero = segundo
	segundo.companero = primero
	_avance[primero] = randf_range(0.2, 1.2)
	_avance[segundo] = randf_range(2.5, 4.5)


func _aparecer(donde: Vector3, flanco: int) -> Britanico:
	var nuevo := Britanico.new()
	nuevo.ataque = self
	nuevo.flanco = flanco
	var punto := NavigationServer3D.map_get_closest_point(_mapa(), Vector3(donde.x, suelo_en(donde), donde.z))
	add_child(nuevo)
	nuevo.global_position = Vector3(punto.x, suelo_en(punto), punto.z)
	nuevo.rotation.y = atan2(frente.x, frente.z)
	nuevo.reset_physics_interpolation()
	nuevo.cayo.connect(_al_caer)
	nuevo.cayo.connect(voces.cayo)
	nuevo.herido.connect(voces.le_dieron)
	vivos.append(nuevo)
	todos.append(nuevo)
	return nuevo


## Saca a todos, para volver a empezar.
func limpiar() -> void:
	for c in companeros:
		c.olvidar()
	for b in todos:
		b.queue_free()
	todos.clear()
	vivos.clear()
	_tirando.clear()
	_ocupadas.clear()
	_avance.clear()


func _al_caer(quien: Britanico) -> void:
	vivos.erase(quien)
	var caidos := todos.filter(func(b: Britanico) -> bool: return not b.vivo() and b.visible)
	if caidos.size() > CAIDOS_A_LA_VISTA:
		(caidos[0] as Britanico).hide()
	_ocupadas.erase(quien)
	_avance.erase(quien)
	bajas.emit(vivos.size())
	if vivos.is_empty():
		oleada_vencida.emit()


# --- Avanzar de roca en roca

func _physics_process(delta: float) -> void:
	for b: Britanico in _avance.keys():
		_avance[b] -= delta
		if _avance[b] > 0.0:
			continue
		# Mientras uno corre, el compañero se queda tirando
		if b.estado != Britanico.Estado.CUBIERTO or (b.companero.vivo() and b.companero.corriendo()):
			_avance[b] = 0.4
			continue
		_avance[b] = randf_range(cada_avance.x, cada_avance.y)
		var meta := _elegir_roca(b)
		if meta != Vector3.INF:
			_ocupadas[b] = meta
			b.correr_por(camino(b.global_position, meta))


## La mejor roca entre las que lo acercan: que lo tape agachado, que parado le deje tirar y que quede de su lado.
func _elegir_roca(b: Britanico) -> Vector3:
	var pozo := martin.global_position
	var ahora := _plano(b.global_position).distance_to(_plano(pozo))
	var llego := ahora < cerca + 6.0
	if ahora < cerca + 2.0 and not rodean:
		return Vector3.INF
	var mejor := Vector3.INF
	var puntaje := -INF
	for roca in _rocas:
		var falta := _plano(roca).distance_to(_plano(pozo))
		var viaje := _plano(roca).distance_to(_plano(b.global_position))
		if falta < cerca or falta > (ahora + 4.0 if rodean and llego else ahora - 2.0) or viaje < 3.0 or viaje > AVANZA.y + 4.0 or _ocupada(roca, b):
			continue
		var costado := clampf(falta * 0.5, 0.0, 15.0) * b.flanco
		var al_lado := (roca - pozo).dot(frente.cross(Vector3.UP))
		var puntos := -absf(viaje - AVANZA.y * 0.7) * 0.5 - absf(al_lado - costado) * (0.35 if b.flanco else 0.12) + randf() * 3.0
		if puntos <= puntaje:
			continue
		if se_ve(roca + Vector3.UP * 0.75, blanco()):
			puntos -= 7.0
		if not se_ve(roca + Vector3.UP * Britanico.OJOS_PARADO, blanco()):
			puntos -= 9.0
		if puntos > puntaje:
			puntaje = puntos
			mejor = roca
	return mejor


func _ocupada(roca: Vector3, de: Britanico) -> bool:
	for otro: Britanico in _ocupadas:
		if otro != de and (_ocupadas[otro] as Vector3).distance_to(roca) < 1.8:
			return true
	return false


func _plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


# --- Turnos para tirar

## Si le toca, además le dice a quién tirarle.
func pedir_turno(b: Britanico) -> bool:
	if _tirando.size() >= tiran_a_la_vez or not martin.en_pie():
		return false
	var a_la_vista: Array[CharacterBody3D] = []
	a_la_vista.assign(companeros.filter(func(c: Companero) -> bool: return not c.herido() and _lo_ve(b, c.pecho())))
	var ve_a_martin := _lo_ve(b, blanco())
	if ve_a_martin and (a_la_vista.is_empty() or randf() < (A_MARTIN if not martin.lleva else A_MARTIN_LLEVANDO)):
		b.objetivo = martin
	elif not a_la_vista.is_empty():
		b.objetivo = a_la_vista.pick_random()
	else:
		return false
	_tirando.append(b)
	return true


func _lo_ve(b: Britanico, punto: Vector3) -> bool:
	return se_ve(b.global_position + Vector3.UP * Britanico.OJOS_PARADO, punto) or se_ve(b.global_position + Vector3.UP * Britanico.OJOS_AGACHADO, punto)


func soltar_turno(b: Britanico) -> void:
	_tirando.erase(b)


# --- Tiros de ida y de vuelta

## Un tiro británico: silba, pega en la roca o lastima a Martín o a un compañero.
func tiro_de(quien: Britanico, desde: Vector3, hacia: Vector3, trazador: bool, suena := true) -> void:
	var rumbo := (hacia - desde).normalized()
	var hasta := desde + rumbo * Tirador.ALCANCE
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, MUNDO | Companero.CAPA))
	if toque:
		hasta = toque.position
	efectos.fogonazo_ajeno(desde, rumbo)
	if suena:
		Sonidos.disparo_fal(desde)
	if trazador:
		efectos.trazadora(desde, hasta, COLOR_TRAZADORA)
	if toque and toque.collider == martin:
		martin.herir(randf_range(Britanico.DANO.x, Britanico.DANO.y), quien.global_position)
		return
	# Si un disparo pasa muy cerca, la cámara transmite la presión sin mostrar avisos arcade.
	if Sonidos.pasa_bala(desde, hasta):
		Sonidos.temblo.emit(0.16)
	if toque and toque.collider is Companero:
		(toque.collider as Companero).herir(randf_range(Britanico.DANO.x, Britanico.DANO.y) * Companero.AGUANTE)
		efectos.polvo(toque.position, toque.normal)
	elif toque:
		efectos.impacto(toque.position, toque.normal, toque.collider, EfectosTiro.material_de(toque.collider))


## Un tiro de un compañero de Martín.
func tiro_nuestro(quien: Companero, desde: Vector3, hacia: Vector3, trazador: bool) -> void:
	var rumbo := (hacia - desde).normalized()
	var hasta := desde + rumbo * Tirador.ALCANCE
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, MUNDO | Britanico.CAPA, [martin.get_rid()]))
	if toque:
		hasta = toque.position
	efectos.fogonazo_ajeno(desde, rumbo)
	Sonidos.disparo_fal(desde)
	if trazador:
		efectos.trazadora(desde, hasta, Companero.COLOR_TRAZADORA)
	if toque and toque.collider is Britanico:
		var b := toque.collider as Britanico
		b.recibir(toque.position, quien.global_position)
		efectos.polvo(toque.position, toque.normal)
		if not b.vivo():
			quien.bajas += 1
	elif toque:
		efectos.impacto(toque.position, toque.normal, toque.collider, EfectosTiro.material_de(toque.collider))
	paso_un_tiro(desde, hasta, SE_AGACHA_CON_OTROS)


## Por dónde pasó un tiro de Martín o de los suyos: los que lo sienten cerca se agachan.
func paso_un_tiro(desde: Vector3, hasta: Vector3, probabilidad := SE_AGACHA) -> void:
	for b in vivos:
		var pecho := b.global_position + Vector3.UP * 1.2
		if Geometry3D.get_closest_point_to_segment(pecho, desde, hasta).distance_to(pecho) < SUSTO and randf() < probabilidad:
			b.asustar()


## Una granada: tira a los que alcanza y no tienen una roca en el medio.
func explotar(donde: Vector3, alcance: float) -> void:
	for b: Britanico in vivos.duplicate():
		var pecho := b.global_position + Vector3.UP * 0.6
		var lejos := pecho.distance_to(donde)
		if lejos < alcance and (lejos < 2.5 or se_ve(donde + Vector3.UP * 0.4, pecho)):
			b.lastimar(lerpf(260.0, 40.0, lejos / alcance), donde)


# --- El terreno

func blanco() -> Vector3:
	return martin.pecho()


## Cuanto más agachado o más rápido, más cuesta pegarle.
func dificultad_de(quien: CharacterBody3D) -> float:
	if quien is Companero:
		return 1.0 if (quien as Companero).estado != Infante.Estado.CUBIERTO else 1.3
	var v := Vector2(martin.velocity.x, martin.velocity.z).length()
	return erran * {Recluta.Postura.PARADO: 1.0, Recluta.Postura.AGACHADO: 1.7, Recluta.Postura.TIERRA: 2.0}[martin.postura] + v * 0.18 + (LLEVANDO if martin.lleva else 0.0)


func se_ve(desde: Vector3, hasta: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, MUNDO, [martin.get_rid()])).is_empty()


func _tocar_suelo(punto: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(punto.x, 40, punto.z), Vector3(punto.x, -60, punto.z), SUELO))


func suelo_en(punto: Vector3) -> float:
	var toque := _tocar_suelo(punto)
	return toque.position.y if toque else punto.y


func pendiente_en(punto: Vector3) -> Vector3:
	var toque := _tocar_suelo(punto)
	return toque.normal if toque else Vector3.UP
