class_name Cara
extends Node
## La cara de un personaje: mueve los labios con lo que dice, parpadea y pone el gesto que se le pida.
## Los labios salen del texto (qué letra toca) y de la grabación (cuánto se abre y en qué momento). Los modelos viejos solo tienen "Boca".

const FORMAS: Array[String] = ["A", "E", "I", "O", "U", "M", "F", "S", "L"]
const GESTOS: Array[String] = ["Enojo", "Miedo", "Triste", "Frio", "Sonrisa"]
## Qué forma pone cada letra, y cuánto dura respecto de una vocal.
const LETRAS := {
	"a": ["A", 1.0], "á": ["A", 1.5], "e": ["E", 1.0], "é": ["E", 1.4], "i": ["I", 0.9], "í": ["I", 1.3], "y": ["I", 0.6], "o": ["O", 1.0], "ó": ["O", 1.4], "u": ["U", 0.9], "ú": ["U", 1.3],
	"m": ["M", 0.6], "p": ["M", 0.5], "b": ["M", 0.5], "v": ["F", 0.5], "f": ["F", 0.6], "s": ["S", 0.5], "c": ["S", 0.5], "z": ["S", 0.5], "x": ["S", 0.6], "j": ["E", 0.4], "g": ["E", 0.4], "q": ["U", 0.4],
	"l": ["L", 0.5], "n": ["L", 0.5], "ñ": ["L", 0.6], "t": ["L", 0.4], "d": ["L", 0.4], "r": ["L", 0.5], " ": ["", 0.25], ",": ["", 0.8], ".": ["", 1.0],
}
## Por debajo de esto la grabación está en silencio.
const SILENCIO := 0.07
const RAPIDEZ := 20.0

## Con frío tiemblan los labios.
var tirita := false
## Qué gesto tiene cuando no habla, y cuando habla.
var gesto := ""
var gesto_al_hablar := ""
## Cuánto se le nota el gesto, y si tiene los ojos cerrados.
var fuerza := 0.85
## Cuánto abre la boca al hablar: de noche y en voz baja, menos.
var abre := 1.0
## Formas que se suman siempre al gesto: por ejemplo, unas cejas menos duras.
var ademas: Dictionary[String, float] = {}
var cerrados := false

var _mallas: Array[MeshInstance3D] = []
var _hay := {}
var _valores := {}
var _letras: Array = []
var _largo := 0.0
var _hablado := PackedFloat32Array()
var _sonido: Array = []
var _desde := 0.0
var _segundo := -1.0
## Va por su cuenta, sin que nadie le marque el tiempo: hasta qué segundo.
var _solo := 0.0
## Los movimientos chicos: cejas que se levantan un momento y un gesto que sube y baja.
var _reloj := randf() * 100.0
var _cejas := 0.0
var _ruido := FastNoiseLite.new()
var _parpadea := randf_range(1.0, 4.0)


## La cara de ese modelo, o null si no la puede mover.
static func en(cuerpo: Node) -> Cara:
	var c := Cara.new()
	for m: MeshInstance3D in cuerpo.find_children("*", "MeshInstance3D", true, false):
		for f: String in FORMAS + GESTOS + ["Parpadeo", "Abierta", "Boca"]:
			if m.find_blend_shape_by_name(f) >= 0:
				c._hay[f] = true
				if m not in c._mallas:
					c._mallas.append(m)
	if c._mallas.is_empty():
		c.free()
		return null
	for m in c._mallas:
		for i in m.mesh.get_surface_count():
			var piel := m.mesh.surface_get_material(i) as StandardMaterial3D
			if piel and piel.resource_name == "piel":
				# La luz se mete un poco en la piel: sin esto parece plástico
				piel.subsurf_scatter_enabled = true
				piel.subsurf_scatter_skin_mode = true
				piel.subsurf_scatter_strength = 0.18
	c._ruido.seed = randi()
	c._ruido.frequency = 1.0
	cuerpo.add_child(c)
	return c


## Empieza a decir eso, entre esos dos segundos de la grabación. Sin grabación, sonido va vacío.
func decir(texto: String, sonido: Array, desde: float, hasta: float) -> void:
	_letras.clear()
	_solo = 0.0
	_largo = 0.0
	for l in texto.to_lower():
		if l in LETRAS:
			_largo += LETRAS[l][1]
			_letras.append([LETRAS[l][0], _largo])
	_sonido = sonido
	_desde = desde
	# Cuánto lleva hablado en cada cuadro: en los silencios no avanza
	_hablado.clear()
	var suma := 0.0
	for i in int((hasta - desde) * Pista.CUADROS_BOCA) + 1:
		suma += 1.0 if sonido.is_empty() else maxf(0.0, minf(_fuerza(desde + i / Pista.CUADROS_BOCA), 0.5) - SILENCIO)
		_hablado.append(suma)
	_segundo = desde


## Lo dice solo, gritando, en ese tiempo: para los que hablan a coro.
func gritar(texto: String, segundos: float) -> void:
	decir(texto, [], 0.0, segundos)
	_solo = segundos


## Por qué segundo de la grabación va.
func va_por(segundo: float) -> void:
	_segundo = segundo


func callar() -> void:
	_letras.clear()


## Un parpadeo ahora, por el susto.
func parpadear() -> void:
	_parpadea = 0.0


func hablando() -> bool:
	return not _letras.is_empty()


## Cuánto se escucha en ese segundo, de 0 a 1.
func _fuerza(segundo: float) -> float:
	var x := segundo * Pista.CUADROS_BOCA
	var i := int(x)
	if i < 0 or i + 1 >= _sonido.size():
		return 0.0
	return lerpf(_sonido[i], _sonido[i + 1], x - i)


## Qué letra toca ahora.
func _forma() -> String:
	var i := clampi(int((_segundo - _desde) * Pista.CUADROS_BOCA), 0, _hablado.size() - 1)
	var va := _hablado[i] / maxf(_hablado[-1], 0.001) * _largo
	for l: Array in _letras:
		if va <= l[1]:
			return l[0]
	return ""


func _process(delta: float) -> void:
	var quiere := {}
	_reloj += delta
	_cejas -= delta
	if _cejas < -3.0 and randf() < delta * 0.35:
		_cejas = 0.9
	if _solo > 0.0:
		_segundo += delta
		if _segundo > _solo:
			_solo = 0.0
			callar()
	var habla := hablando()
	if habla:
		var suena := _fuerza(_segundo) if not _sonido.is_empty() else 0.8 if _solo > 0.0 else 0.45
		if suena > SILENCIO:
			var forma := _forma()
			if forma != "":
				quiere[forma] = clampf(0.45 + suena * 0.7, 0.0, 1.0) * abre
			if forma in ["A", "E", "O"]:
				quiere["Abierta"] = clampf((suena - 0.2) * 1.1, 0.0, 0.8) * abre * abre
			quiere["Boca"] = suena
	var cual := gesto_al_hablar if habla and gesto_al_hablar != "" else gesto
	if cual != "":
		# El gesto no queda pegado: sube y baja, y al hablar marca lo que dice
		quiere[cual] = clampf(fuerza * (1.0 + _ruido.get_noise_1d(_reloj * 0.55) * 0.9) + (maxf(0.0, _ruido.get_noise_1d(_reloj * 2.4 + 300.0)) * 0.30 if habla else 0.0), 0.0, 1.0)
	if _cejas > 0.0 and not cerrados:
		quiere["Miedo"] = maxf(quiere.get("Miedo", 0.0), 0.28 * sin(PI * minf(_cejas / 0.9, 1.0)))
	if not habla:
		# Los labios se despegan al respirar
		quiere["Abierta"] = maxf(0.0, _ruido.get_noise_1d(_reloj * 0.8 + 600.0)) * 0.12
	for f in ademas:
		quiere[f] = quiere.get(f, 0.0) + ademas[f]
	if tirita and not habla:
		var ahora := Time.get_ticks_msec() / 1000.0
		quiere["Abierta"] += maxf(0.0, sin(ahora * 47.0)) * 0.10 * maxf(0.0, sin(ahora * 0.9 + _mallas[0].get_instance_id() % 7))
	_parpadea -= delta
	if _parpadea < 0.0:
		quiere["Parpadeo"] = 1.0
		if _parpadea < -0.13:
			_parpadea = randf_range(1.8, 5.5)
	if cerrados:
		quiere["Parpadeo"] = 1.0
	for f: String in _hay:
		var rapidez := 5.0 if f in GESTOS else 30.0 if f == "Parpadeo" else RAPIDEZ
		var v := lerpf(_valores.get(f, 0.0), quiere.get(f, 0.0), 1.0 - exp(-rapidez * delta))
		if absf(v - _valores.get(f, -1.0)) < 0.001:
			continue
		_valores[f] = v
		for m in _mallas:
			var i := m.find_blend_shape_by_name(f)
			if i >= 0:
				m.set_blend_shape_value(i, v)
