class_name Capitulo3
extends Capitulo
## Capítulo tres: 1978. Etapa uno, el living: Martín sostiene la antena, llega el gol y grita todo el barrio.

enum Paso { AVISO, ENTRAR, ANTENA, CHARLA, SUSPENSO, GOL, SALIR, FIN }

const AVISO := "Este capítulo trata sobre las desapariciones durante la última dictadura argentina, " \
		+ "mientras el país festejaba el Mundial. Puede resultar angustiante.\n\nLos personajes son ficticios."
const TITULO := "La Plata, 25 de junio de 1978"
const OBJETIVO_ANTENA := "Acomodá la antena"
const OBJETIVO_CALLE := "Salí a la calle"
const AYUDA_ANTENA := "Mové el mouse, o A y D, hasta que se vea bien. Después, no la muevas"
const SIGUIENTE := "res://escenas/capitulo_3_calle.tscn"
const FOTO: Cosa = preload("res://datos/foto_laura.tres")
const ALTURA_CARA_DE_PIE := 1.6

const CHOQUES: Array[Array] = [
	[Vector3(0, -0.1, 0.8), Vector3(5, 0.2, 6.6)],        # piso
	[Vector3(-2.3, 1.3, 0.8), Vector3(0.2, 2.8, 6.6)],    # paredes
	[Vector3(2.3, 1.3, 0), Vector3(0.2, 2.8, 4.8)],
	[Vector3(0, 1.3, -2.3), Vector3(4.8, 2.8, 0.2)],
	[Vector3(-2.12, 1.3, 2.36), Vector3(0.34, 2.8, 0.32)],
	[Vector3(0.55, 1.3, 2.36), Vector3(3.3, 2.8, 0.32)],
	[Vector3(-1.05, 1.3, 3.1), Vector3(0.1, 2.8, 1.6)],   # pasillo
	[Vector3(-2.0, 1.3, 3.1), Vector3(0.1, 2.8, 1.6)],
	[Vector3(-1.5, 1.3, 3.0), Vector3(1.1, 2.8, 0.1)],
	[Vector3(-0.15, 0.5, -1.24), Vector3(0.74, 1.1, 0.62)],  # tele
	[Vector3(-0.62, 0.45, 0.98), Vector3(1.46, 0.9, 0.9)],   # sillones
	[Vector3(0.82, 0.45, 0.8), Vector3(0.86, 0.9, 0.9)],
	[Vector3(-0.1, 0.25, 0.02), Vector3(0.96, 0.6, 0.5)],    # mesa ratona
	[Vector3(1.05, 0.5, 1.95), Vector3(1.56, 1.0, 0.5)],     # aparador
]

var paso := Paso.AVISO

@onready var _tele: Televisor = $Tele
@onready var _relato: Dialogo = $Relato
@onready var _papa: Personaje = $Papa
@onready var _mama: Personaje = $Mama
@onready var _puerta: Puerta = $PuertaCalle
@onready var _sosteniendo: Marker3D = $Marcas/Sosteniendo
@onready var _barrio: AudioStreamPlayer3D = $Barrio


func _ready() -> void:
	preparar(CHOQUES)
	Inventario.agregar(FOTO)
	_relato.lugares["Relator"] = _tele
	_relato.linea.connect(func(quien: String, texto: String) -> void: _pantalla.mostrar_subtitulo(texto, quien))
	_relato.terminado.connect(_al_terminar_relato)
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.terminado.connect(_al_terminar_charla)
	_tele.agarrada.connect(_al_agarrar_la_antena)
	_tele.sintonizada.connect(_al_sintonizar)
	_puerta.usada.connect(_al_salir)
	_empezar()


## 1. Martín llega al living: la tele hace lluvia y el relato se corta.
func _empezar() -> void:
	_jugador.libre = false
	await _pantalla.mostrar_aviso(AVISO)
	paso = Paso.ENTRAR
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.2)
	await _pantalla.abrir_telon(2.5)
	_jugador.libre = true
	_pantalla.visor.permitido = true
	_tele.habilitada = true
	_pantalla.mostrar_objetivo(OBJETIVO_ANTENA)
	_relato.empezar("cortado_1")


## 2. Se para detrás de la tele y gira la antena mirando a sus padres.
func _al_agarrar_la_antena() -> void:
	paso = Paso.ANTENA
	_jugador.libre = false
	_jugador.ocupado = true
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.make_current()
	await _mover_camara(_sosteniendo.global_transform, 1.3)
	_jugador.global_position = _sosteniendo.global_position * Vector3(1, 0, 1)
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(_sosteniendo.global_basis)
	_jugador.reset_physics_interpolation()
	await get_tree().process_frame
	_jugador.camara().make_current()
	_tele.acomodando = true
	_pantalla.mostrar_mensaje(AYUDA_ANTENA)


## 3. Aparece la imagen. Desde acá puede mirar alrededor, pero no soltarla.
func _al_sintonizar() -> void:
	paso = Paso.CHARLA
	_relato.cortar()
	_jugador.ocupado = false
	_tele.bajar(true)
	_papa.seguir_con_la_mirada(_jugador.camara())
	_dialogo.empezar(_papa.charla)


## Papá frena a Martín con la mano mientras habla.
func _al_cambiar_linea(quien: String, _texto: String) -> void:
	if paso == Paso.CHARLA:
		_papa.animar("Quieto" if quien == _papa.nombre else "Mirar")


func _al_terminar_charla() -> void:
	if paso == Paso.CHARLA:
		paso = Paso.SUSPENSO
		_papa.seguir_con_la_mirada(null)
		_tele.bajar(false)
		await _esperar(0.8)
		_relato.empezar("jugada_1")
	elif paso == Paso.GOL:
		paso = Paso.SALIR
		_jugador.libre = true
		_pantalla.visor.permitido = true
		_puerta.habilitada = true
		_pantalla.mostrar_objetivo(OBJETIVO_CALLE)


## 4. ¡Gol! Primero el estadio, enseguida papá y después el barrio entero.
func _al_terminar_relato() -> void:
	if paso != Paso.SUSPENSO:
		return
	paso = Paso.GOL
	_tele.gritar_gol()
	_relato.empezar("gol")
	_papa.animar("Gol", false)
	_mama.animar("Gol", false)
	_papa.sonreir(0.7, 0.5)
	_mama.sonreir(0.6, 0.8)
	_papa.cara.gritar("gol goool", 2.6)
	_mama.cara.gritar("gool", 1.6)
	_barrio.play()
	await _esperar(0.95)
	_papa.animar("Festejar")
	_mama.animar("Festejar")
	_papa.altura_cara = ALTURA_CARA_DE_PIE
	await _esperar(4.6)
	_papa.seguir_con_la_mirada(_jugador.camara())
	_dialogo.empezar("papa_2")


func _al_salir() -> void:
	paso = Paso.FIN
	_jugador.libre = false
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(2.0)
	_apagar_sonidos()
	await _esperar(1.6)
	_seguir_en(SIGUIENTE)


func _apagar_sonidos() -> void:
	_tele.callar()
	create_tween().tween_property(_barrio, "volume_db", -60.0, 1.5)
