class_name Capitulo3Calle
extends Capitulo
## Capítulo tres, etapas dos y tres: la calle de fiesta y Elvira, quieta entre la gente.

enum Paso { SALIR, FESTEJO, ELVIRA, IRSE, FIN }

const OBJETIVO_FESTEJO := "Festejá con el barrio"
const OBJETIVO_ELVIRA := "Acercate a Elvira"
const SIGUIENTE := "res://escenas/capitulo_3_vuelta.tscn"
const FOTO: Cosa = preload("res://datos/foto_laura.tres")
const PRIMERA_LINEA: Dictionary[String, String] = {"Conto": "elvira_conto", "Nego": "elvira_nego", "Callo": "elvira_callo"}
## Desde qué distancia empieza a apagarse la fiesta, y a cuál ya no se oye nada.
const EMPIEZA_A_APAGARSE := 6.5
const YA_NO_SE_OYE := 1.75
const GESTOS := 3
const ENTRE_CANTICOS := 9.0

const CHOQUES: Array[Array] = [
	[Vector3(4.3, -0.3, -3.1), Vector3(18, 0.2, 3)],       # vereda
	[Vector3(4.3, -0.42, -7.4), Vector3(18, 0.2, 5.6)],    # calle
	[Vector3(4.3, 1.3, -1.95), Vector3(18, 3.2, 0.3)],     # fachadas
	[Vector3(4.3, 1.3, -9.9), Vector3(18, 3.2, 0.2)],      # cordón de enfrente
	[Vector3(-3.4, 1.3, -6), Vector3(0.2, 3.2, 9)],        # la gente del fondo
	[Vector3(13.6, 1.3, -6), Vector3(0.2, 3.2, 9)],
	[Vector3(0.95, 1.3, -3.82), Vector3(0.36, 3.2, 0.36)],  # árboles
	[Vector3(10.6, 1.3, -3.82), Vector3(0.36, 3.2, 0.36)],
	[Vector3(7.12, 0.1, -2.4), Vector3(0.36, 0.6, 0.36)],   # maceta
	[Vector3(9.05, 1.0, -2.2), Vector3(1.5, 1.8, 0.3)],     # reja
]

var paso := Paso.SALIR
var hechos: Dictionary[String, bool] = {}

@onready var _festejo: Festejo = $Festejo
@onready var _elvira: Personaje = $Elvira
@onready var _papa: Personaje = $Papa
@onready var _canticos: Dialogo = $Canticos
@onready var _respiracion: AudioStreamPlayer = $Respiracion
@onready var _bandera: Node3D = $Bandera
@onready var _abrazo: Gesto = $Abrazo
@onready var _ambiente: Environment = ($Ambiente as WorldEnvironment).environment


func _ready() -> void:
	preparar(CHOQUES + _choques_de_los_vecinos())
	Inventario.agregar(FOTO)
	for copas: MeshInstance3D in $Cuadra.find_children("Copas*", "MeshInstance3D"):
		copas.material_override = preload("res://assets/texturas/hojas.tres")
	_retratar()
	_papa.hide()
	_apagar_choque(_papa, true)
	_canticos.linea.connect(func(quien: String, texto: String) -> void: _pantalla.mostrar_subtitulo(texto, quien))
	_canticos.terminado.connect(_al_terminar_cantico)
	_dialogo.linea.connect(_al_cambiar_linea)
	_dialogo.elegida.connect(_al_contestar)
	_dialogo.terminado.connect(_al_terminar_charla)
	($Bandera as Gesto).hecho.connect(_agitar_la_bandera)
	($Papelitos as Gesto).hecho.connect(_tirar_papelitos)
	_abrazo.hecho.connect(_abrazar)
	_empezar()


func _exit_tree() -> void:
	_festejo.intensidad = 1.0


## A los vecinos se los rodea: cada uno ocupa su lugar.
func _choques_de_los_vecinos() -> Array[Array]:
	var cajas: Array[Array] = []
	for vecino: Node3D in $Festejo/Vecinos.get_children():
		cajas.append([vecino.position + Vector3(0, 0.9, 0), Vector3(0.42, 1.8, 0.42)])
	return cajas


## La foto que Elvira lleva contra el pecho.
func _retratar() -> void:
	var papel := StandardMaterial3D.new()
	papel.albedo_texture = preload("res://assets/texturas/retrato_laura.jpg")
	papel.roughness = 0.4
	papel.cull_mode = BaseMaterial3D.CULL_DISABLED
	(_elvira.modelo.find_children("Foto*", "MeshInstance3D")[0] as MeshInstance3D).material_override = papel


## 1. Sale de casa y la cuadra está de fiesta.
func _empezar() -> void:
	_jugador.libre = false
	_festejo.intensidad = 0.25
	create_tween().tween_property(_festejo, "intensidad", 1.0, 2.5)
	await _pantalla.abrir_telon(2.0)
	paso = Paso.FESTEJO
	_jugador.libre = true
	_pantalla.visor.permitido = true
	_pantalla.mostrar_objetivo(OBJETIVO_FESTEJO)
	for gesto: Gesto in [$Bandera, $Papelitos, _abrazo]:
		gesto.habilitado = true
	await _esperar(2.0)
	_al_terminar_cantico()


## Las canciones siguen solas mientras dura la fiesta.
func _al_terminar_cantico() -> void:
	await _esperar(ENTRE_CANTICOS)
	if paso == Paso.FESTEJO and _festejo.intensidad > 0.9:
		_canticos.empezar(["cantico_a1", "cantico_b1"].pick_random())
	elif paso == Paso.FESTEJO:
		_al_terminar_cantico()


## 2. Los tres gestos se pueden repetir. Con los tres hechos, el objetivo lleva a Elvira.
func _anotar(cual: String) -> void:
	hechos[cual] = true
	if hechos.size() == GESTOS and paso == Paso.FESTEJO:
		_pantalla.mostrar_objetivo(OBJETIVO_ELVIRA)


func _agitar_la_bandera() -> void:
	var gesto := _bandera as Gesto
	gesto.habilitado = false
	var lugar := _bandera.transform
	_apagar_choque(_bandera, true)
	_bandera.reparent(_jugador.camara())
	($Marcas/BanderaSonido as AudioStreamPlayer3D).play()
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_bandera, "transform", _bandera_en_mano(0.0), 0.6)
	for i in 4:
		t.tween_property(_bandera, "transform", _bandera_en_mano(1.0 if i % 2 == 0 else -1.0), 0.75)
	t.tween_property(_bandera, "transform", _bandera_en_mano(0.0), 0.5)
	await t.finished
	_anotar("bandera")
	await _esperar(1.5)
	_bandera.reparent(self)
	var vuelta := create_tween().set_trans(Tween.TRANS_SINE)
	vuelta.tween_property(_bandera, "transform", lugar, 0.8)
	await vuelta.finished
	_apagar_choque(_bandera, false)
	gesto.habilitado = paso == Paso.FESTEJO


## El palo sale de abajo a la derecha de la vista y se inclina para cada lado.
func _bandera_en_mano(lado: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.45, 0.25, -0.1 + 0.42 * lado)), Vector3(0.26, -1.0, -0.85))


func _tirar_papelitos() -> void:
	var punado: GPUParticles3D = $Punado
	punado.global_transform = _jugador.camara().global_transform.translated_local(Vector3(0.12, -0.18, -0.55))
	punado.restart()
	($Marcas/PapelitosSonido as AudioStreamPlayer).play()
	_anotar("papelitos")


func _abrazar() -> void:
	_abrazo.habilitado = false
	_jugador.libre = false
	_jugador.ocupado = true
	var de_donde := _jugador.camara().global_transform
	_camara_guion.global_transform = de_donde
	_camara_guion.make_current()
	await _mover_camara(($Marcas/Abrazado as Marker3D).global_transform, 0.9)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	for i in 3:
		t.tween_property(_camara_guion, "position:y", _camara_guion.position.y - 0.035, 0.22)
		t.tween_property(_camara_guion, "position:y", _camara_guion.position.y, 0.26)
	await t.finished
	await _mover_camara(de_donde, 0.8)
	_jugador.camara().make_current()
	_jugador.ocupado = false
	_jugador.libre = true
	_anotar("abrazo")
	await _esperar(4.0)
	_abrazo.habilitado = paso == Paso.FESTEJO


## 3. Cuanto más cerca de Elvira, menos fiesta. Al final solo queda la respiración.
func _process(_delta: float) -> void:
	if paso != Paso.FESTEJO:
		return
	var lejos := (_elvira.global_position - _jugador.global_position).length()
	_apagar_la_fiesta(1.0 - smoothstep(YA_NO_SE_OYE, EMPIEZA_A_APAGARSE, lejos))
	if lejos < YA_NO_SE_OYE + 0.1 and _jugador.libre and not _jugador.ocupado:
		_encontrar_a_elvira()


func _apagar_la_fiesta(cuanto: float) -> void:
	if is_equal_approx(_festejo.intensidad, 1.0 - cuanto):
		return
	_festejo.intensidad = 1.0 - cuanto
	_respiracion.volume_db = linear_to_db(maxf(cuanto, 0.0001)) - 6.0
	_ambiente.adjustment_saturation = lerpf(1.0, 0.45, cuanto)
	_ambiente.adjustment_brightness = lerpf(1.0, 0.8, cuanto)


func _encontrar_a_elvira() -> void:
	paso = Paso.ELVIRA
	_jugador.libre = false
	_pantalla.visor.permitido = false
	_pantalla.mostrar_objetivo("")
	_canticos.cortar()
	create_tween().tween_method(_apagar_la_fiesta, 1.0 - _festejo.intensidad, 1.0, 0.6)
	_elvira.seguir_con_la_mirada(_jugador.camara())
	_jugador.girar_hacia(_elvira.global_position + Vector3(0, _elvira.altura_cara, 0))
	await _esperar(2.2)
	var dijo := Decisiones.leer(Decisiones.VIO_LA_VERDAD)
	_dialogo.empezar(PRIMERA_LINEA.get(dijo, PRIMERA_LINEA["Callo"]))


func _al_cambiar_linea(quien: String, _texto: String) -> void:
	if paso == Paso.ELVIRA:
		_elvira.animar("Hablar" if quien == _elvira.nombre and not $FotoDeMartin.visible else "Mirar" if $FotoDeMartin.visible else "Quieto")


## La primera respuesta es mostrarle la foto que guarda desde la tarde de 1977.
func _al_contestar(cual: int) -> void:
	Decisiones.guardar(Decisiones.MOSTRO_LA_FOTO, "Si" if cual == 0 else "No")
	if cual == 0:
		_mostrar_la_foto()


func _mostrar_la_foto() -> void:
	var foto: Node3D = $FotoDeMartin
	foto.global_transform = _jugador.camara().global_transform.translated_local(Vector3(0.12, -0.42, -0.35))
	foto.show()
	_elvira.seguir_con_la_mirada(null)
	_elvira.animar("Mirar")
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(foto, "global_transform", ($Elvira/EnSusManos as Marker3D).global_transform, 1.4)


func _al_terminar_charla() -> void:
	if paso == Paso.ELVIRA:
		_llega_papa()
	elif paso == Paso.IRSE:
		_vuelve_la_fiesta()


## 4. Papá lo agarra desde atrás. Y la fiesta vuelve de golpe.
func _llega_papa() -> void:
	paso = Paso.IRSE
	var foto: Node3D = $FotoDeMartin
	if foto.visible:
		var t := create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(foto, "global_transform", _jugador.camara().global_transform.translated_local(Vector3(0.12, -0.55, -0.3)), 1.1)
		t.tween_callback(foto.hide)
		_elvira.animar("Quieto")
		_elvira.seguir_con_la_mirada(_jugador.camara())
	await _esperar(1.8)
	var atras := _jugador.global_basis * Vector3(-0.75, 0.0, 0.85)
	_papa.global_position = Vector3(_jugador.global_position.x + atras.x, Festejo.ALTO_CALLE, _jugador.global_position.z + atras.z)
	_papa.girar_hacia(_jugador.global_position, 0.05)
	_papa.show()
	_papa.seguir_con_la_mirada(_jugador.camara())
	_papa.animar("Hablar")
	_dialogo.empezar("papa_3")


func _vuelve_la_fiesta() -> void:
	paso = Paso.FIN
	_papa.animar("Quieto")
	_apagar_la_fiesta(0.0)
	_festejo.lluvia()
	($Grito as AudioStreamPlayer).play()
	_jugador.girar_hacia(_jugador.global_position + Vector3(-4.0, 1.2, 1.5))
	await _esperar(5.0)
	await _pantalla.cerrar_telon(2.0)
	create_tween().tween_property(_festejo, "intensidad", 0.05, 1.5)
	await _esperar(1.6)
	_seguir_en(SIGUIENTE)


func _apagar_choque(cuerpo: Node, si: bool) -> void:
	for forma: CollisionShape3D in cuerpo.find_children("*", "CollisionShape3D"):
		forma.set_deferred("disabled", si)
