class_name Capitulo4Pista
extends Capitulo
## Capítulo cuatro, etapa dos: el entrenamiento. La pista enseña a correr, agacharse, ir cuerpo a tierra y saltar.
## Ramón se cae. Si Martín lo ayuda, todo el grupo repite la pista.

enum Paso { ENTRAR, CORRER, CAIDA, AYUDAR, REPETIR, FIN }

const TITULO := "El entrenamiento"
const TITULO_REPITEN := "Todo el grupo repite la pista"
const FIN_DE_ETAPA := "Fin de la segunda parte"
const OBJETIVO_CAIDA := "Ayudá a Ramón, o seguí hasta la llegada"
## Hasta qué metro de la pista vale cada objetivo.
const OBJETIVOS: Array[Array] = [
	[19.0, "Corré hasta las barras: W y Mayúsculas"],
	[26.6, "Agachate con Ctrl y pasá por abajo de las barras"],
	[30.0, "Corré hasta el alambre"],
	[39.2, "Cuerpo a tierra con Z: arrastrate por abajo del alambre"],
	[44.0, "Corré: con Mayúsculas te levantás"],
	[56.0, "Saltá los troncos y las bolsas con Espacio"],
	[INF, "Corré hasta la llegada"],
]
## Medidas de los obstáculos, en metros desde la largada. Son las de herramientas/generar_pista.py.
const BARRAS: Array[float] = [22.5, 24.0, 25.5]
const TRONCOS: Array[float] = [47.0, 51.0]
const BOLSAS := 55.0
const LLEGADA := 66.0
## Con cuánta resistencia vuelve a la línea para la segunda vuelta.
const RESISTENCIA_AL_REPETIR := 0.35
## Sosa va por el costado, a la par.
const RAPIDEZ_SOSA := 1.9

var paso := Paso.ENTRAR
var vuelta := 1

var _largada: Transform3D
var _objetivo := ""

@onready var _recluta: Recluta = $Jugador
@onready var _beto: Corredor = $Beto
@onready var _ramon: Corredor = $Ramon
@onready var _sosa: Personaje = $Sosa
@onready var _silbato: AudioStreamPlayer3D = $Sosa/Silbato
@onready var _grupo: Array[Corredor] = [_beto, _ramon, $Recluta1, $Recluta2]


func _ready() -> void:
	preparar(_choques())
	_largada = _jugador.global_transform
	_dialogo.linea.connect(_al_cambiar_linea)
	_ramon.tropezo.connect(_al_caer_ramon)
	_ramon.hablado.connect(_ayudar)
	for corredor in _grupo:
		corredor.saltos = TRONCOS + ([BOLSAS] as Array[float])
		# En la pista se cruzan sin trabarse
		_jugador.add_collision_exception_with(corredor)
	_formar()
	_ramon.tropieza_en = TRONCOS[0]
	_ramon.espera_desde = TRONCOS[0] - 3.0
	_empezar()


func _choques() -> Array[Array]:
	var todos: Array[Array] = [
		[Vector3(-3.6, 1.5, -32), Vector3(0.3, 3.0, 96)], [Vector3(3.6, 1.5, -32), Vector3(0.3, 3.0, 96)],
		[Vector3(0, 1.5, 4.5), Vector3(8, 3.0, 0.3)], [Vector3(0, 1.5, -(LLEGADA + 8.0)), Vector3(8, 3.0, 0.3)],
		[Vector3(0, 1.12, -35.5), Vector3(7, 1.0, 5.2)],  # alambre de púa
		[Vector3(0, 0.21, -BOLSAS), Vector3(7, 0.42, 0.32)],
	]
	for metro in BARRAS:
		todos.append([Vector3(0, 1.8, -metro + 0.1), Vector3(7, 1.0, 0.12)])
	for metro in TRONCOS:
		todos.append([Vector3(0, 0.19, -metro), Vector3(7, 0.38, 0.32)])
	return todos


## Metros que lleva Martín desde la largada.
func metros() -> float:
	return -_jugador.global_position.z


## 1. En la línea, con todos.
func _empezar() -> void:
	_jugador.libre = false
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(2.8)
	await _pantalla.abrir_telon(2.0)
	await _esperar(0.8)
	_largar()


func _formar() -> void:
	for corredor in _grupo:
		corredor.formar(0.0)
	_sosa.global_position = Vector3(_sosa.global_position.x, 0, -2.5)
	_mirar_la_pista()


func _largar() -> void:
	_silbato.play()
	await _esperar(0.35)
	paso = Paso.CORRER if vuelta == 1 else Paso.REPETIR
	_jugador.libre = true
	_pantalla.visor.permitido = false
	for corredor in _grupo:
		corredor.largar()


func _physics_process(delta: float) -> void:
	for corredor in _grupo:
		corredor.guiar(delta, metros())
	if paso in [Paso.CORRER, Paso.REPETIR]:
		_mostrar_objetivo(OBJETIVOS.filter(func(o: Array) -> bool: return metros() < o[0])[0][1])
		_acompanar(delta)
	if paso == Paso.REPETIR and metros() >= LLEGADA:
		_terminar_juntos()
	elif paso == Paso.CAIDA and metros() >= LLEGADA:
		_dejarlo()


func _mostrar_objetivo(texto: String) -> void:
	if texto != _objetivo:
		_objetivo = texto
		_pantalla.mostrar_objetivo(texto)


## Sosa camina rápido por el costado, un poco adelante de Martín, y se frena cuando le saca distancia.
func _acompanar(delta: float) -> void:
	var falta := minf(metros() + 6.0, TRONCOS[0] + 1.0) + _sosa.global_position.z
	if falta > (0.2 if _sosa.animando("Caminar") else 1.5):
		_sosa.animar("Caminar", true, RAPIDEZ_SOSA / Personaje.PASO)
		_sosa.rotation.y = lerp_angle(_sosa.rotation.y, PI, 6.0 * delta)
		_sosa.global_position.z -= RAPIDEZ_SOSA * delta
	elif _sosa.animando("Caminar"):
		_mirar_la_pista()


func _mirar_la_pista() -> void:
	_sosa.animar("Quieto")
	_sosa.girar_hacia(_sosa.global_position + Vector3(-1, 0, 0.35), 0.5)


## 2. Ramón se lleva puesto el primer tronco.
func _al_caer_ramon() -> void:
	paso = Paso.CAIDA
	($Ramon/Caida as AudioStreamPlayer3D).play()
	_mostrar_objetivo(OBJETIVO_CAIDA)
	_sosa.girar_hacia(_ramon.global_position, 0.5)
	await _esperar(0.9)
	_ramon.habilitado = true
	_jugador.remove_collision_exception_with(_ramon)
	_dialogo.empezar("sosa_2")


## Mientras corre nadie le mueve la vista: solo el subtítulo.
func _al_hablar(quien: String, texto: String) -> void:
	_pantalla.mostrar_subtitulo(texto, quien)


func _al_cambiar_linea(quien: String, _texto: String) -> void:
	_sosa.animar("Hablar" if quien == _sosa.nombre else "Quieto")


## 3a. Lo ayuda: Ramón se levanta y todos vuelven a empezar.
func _ayudar(_quien: Personaje) -> void:
	paso = Paso.AYUDAR
	Decisiones.guardar(Decisiones.AYUDO_A_RAMON, "Si")
	_mostrar_objetivo("")
	_jugador.libre = false
	_recluta.ponerse(Recluta.Postura.PARADO)
	_jugador.girar_hacia(_ramon.global_position + Vector3(0, 1.0, 0.3))
	await _ramon.levantarse()
	_jugador.girar_hacia(_ramon.global_position + Vector3(0, _ramon.altura_cara, 0))
	_ramon.girar_hacia(_jugador.global_position, 0.6)
	await _esperar(1.0)
	_silbato.play()
	await _esperar(1.2)
	_pantalla.mostrar_titulo(TITULO_REPITEN)
	await _pantalla.cerrar_telon(1.2)
	_repetir()


func _repetir() -> void:
	vuelta = 2
	_dialogo.cortar()
	_jugador.add_collision_exception_with(_ramon)
	_ramon.tropieza_en = INF
	_ramon.espera_desde = INF
	_ramon.ventaja = 1.5
	_formar()
	_jugador.velocity = Vector3.ZERO
	_jugador.global_position = _largada.origin
	_jugador.orientar(_largada.basis)
	_jugador.reset_physics_interpolation()
	await _esperar(1.8)
	_recluta.resistencia = RESISTENCIA_AL_REPETIR
	await _pantalla.abrir_telon(1.5)
	_largar()


func _terminar_juntos() -> void:
	paso = Paso.FIN
	_mostrar_objetivo("")
	while _ramon.estado != Corredor.Estado.LLEGO:
		await get_tree().physics_frame
	_jugador.libre = false
	_recluta.ponerse(Recluta.Postura.PARADO)
	_jugador.girar_hacia(_ramon.global_position + Vector3(0, 1.1, 0))
	_ramon.seguir_con_la_mirada(_jugador.camara())
	await _esperar(3.5)
	_terminar()


## 3b. Sigue de largo: desde la llegada ve a Ramón, que se levanta solo y termina.
func _dejarlo() -> void:
	paso = Paso.FIN
	Decisiones.guardar(Decisiones.AYUDO_A_RAMON, "No")
	_ramon.habilitado = false
	_mostrar_objetivo("")
	_jugador.libre = false
	_recluta.ponerse(Recluta.Postura.PARADO)
	_jugador.girar_hacia(_ramon.global_position + Vector3(0, 0.8, 0))
	await _ramon.levantarse()
	_ramon.tropieza_en = INF
	_ramon.espera_desde = INF
	_ramon.largar()
	await _esperar(5.0)
	_terminar()


func _terminar() -> void:
	await _pantalla.cerrar_telon(2.5)
	create_tween().tween_property($Campo, "volume_db", -60.0, 1.5)
	($Resistencia as CanvasLayer).hide()
	($Jadeo as AudioStreamPlayer).stop()
	_pantalla.mostrar_titulo(FIN_DE_ETAPA)
	await _esperar(2.5)
	_pantalla.mostrar_final()
