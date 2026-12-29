class_name ElAmanecer
extends LaDecision
## "Los que quedan", escena 7: "Los que quedan". Paró el fuego y sale el sol. Martín mira lo que quedó, se sienta con los otros donde empezó la noche y encuentra una foto de su familia en el bolsillo.
## El final es del autor: la cámara se acerca, la voz de la madre, el fundido y el nombre del capítulo que sigue. Los demás diálogos los escribió Claude.

enum Rato { DESPIERTA, LO_QUE_QUEDO, LOS_CUATRO, LA_FOTO, FIN }

const AMANECE := "12 de junio de 1982, al amanecer"
const LO_QUE_VIENE := "Capítulo IV\nLA DISTANCIA DE CASA"
const FRENTE: Texture2D = preload("res://assets/texturas/foto_familia.jpg")
const DORSO: Texture2D = preload("res://assets/texturas/foto_familia_dorso.jpg")
## De qué tamaño es la copia en papel, en metros.
const FOTO := Vector2(0.105, 0.0762)
## La que les sacaron juntos en 1977. La lleva siempre encima desde entonces.
const LAURA: Texture2D = preload("res://assets/texturas/foto_laura.jpg")
const FOTO_DE_LAURA := Vector2(0.092, 0.1086)
const MUSICA_DE_CASA: AudioStream = preload("res://assets/sonidos/musica_recuerdo.ogg")
## Por dónde sale el sol: enfrente, del otro lado del valle y recién asomado.
const SOL := Vector3(0.20, 0.25, -1.0)
const TIRADO := Vector2(-0.70, 7.70)
const LA_CRUZ := Vector2(-2.50, 4.25)
const SOSA_EN_LA_CRUZ := Vector2(-2.33, 4.80)
const AL_POZO := Vector2(0.10, 2.05)

var rato := Rato.DESPIERTA

var _ver_lata := Gesto.new()
var _ver_pozo := Gesto.new()
var _ver_cruz := Gesto.new()
var _con_ellos := Gesto.new()
var _vistas := 0
## Para las fotos: cuántas dar por vistas.
var _vistas_ya := 0
## Espera la E sin apuntarle a nada: sentado, buscando en su propio bolsillo.
var _pide_e := false
var _foto := MeshInstance3D.new()
var _papel := AudioStreamPlayer.new()
var _musica_de_casa := AudioStreamPlayer.new()

## Se cuelga de la cámara al empezar: puesta en la escena, que hereda de otras, el juego exportado la perdía.
var _en_la_mano: EnLaMano


func _contar() -> void:
	_preparar_lugar()
	await _despierta()
	await _lo_que_quedo()
	await _donde_empezo()
	await _la_foto()
	await _la_voz()


# --- El lugar

## El primer sol, bajo y tibio, después de la única noche del capítulo. No llueve y la bruma se levanta.
func _anochecer() -> void:
	var clima := $Clima as Clima
	clima.iluminar(Color(0.95, 0.72, 0.52), 0.0)
	clima._garua.hide()
	for piedra: ShaderMaterial in ($Pedregal as Pedregal)._vestidas.values():
		piedra.set_shader_parameter("tinte", Vector3(0.80, 0.78, 0.76))
		piedra.set_shader_parameter("mojada", 0.55)
	var turba := suelo as ShaderMaterial
	turba.set_shader_parameter("tinte", Vector3(0.74, 0.70, 0.58))
	turba.set_shader_parameter("mojado", 0.55)
	for c in CAEN:
		_hoyos.append(Vector3(c.x, c.z, 1.7))
	_hacer_hoyo(Vector3(LA_QUE_PEGA.x, LA_QUE_PEGA.y, 1.5))
	(paredes as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.80, 0.74, 0.64))
	((_aire.sky.sky_material) as PanoramaSkyMaterial).panorama = preload("res://assets/texturas/cielo_amanecer.jpg")
	_aire.sky_rotation = Vector3(0, 0.88, 0)
	_aire.background_energy_multiplier = 1.0
	_aire.ambient_light_color = Color(0.62, 0.66, 0.78)
	_aire.ambient_light_energy = 0.85
	_aire.tonemap_exposure = 1.75
	_aire.adjustment_saturation = 0.95
	_aire.fog_mode = Environment.FOG_MODE_DEPTH
	_aire.fog_depth_begin = 8.0
	_aire.fog_depth_end = 190.0
	_aire.fog_depth_curve = 0.8
	_aire.fog_density = 0.62
	_aire.fog_light_color = Color(0.40, 0.31, 0.30)
	_aire.fog_sky_affect = 0.12
	_aire.volumetric_fog_density = 0.003
	_luna.light_color = Color(1.0, 0.70, 0.42)
	_luna.light_energy = 3.2
	_luna.light_cull_mask = 0xFFFFFFFF
	_luna.global_basis = Basis.looking_at(-SOL.normalized())


## El sol les da de frente. De atrás queda el azul de la sombra, que recorta los cascos.
func _poner_luces_de_cara() -> void:
	for datos: Array in [[Vector3(-0.9, 1.9, 3.9), Color(1.0, 0.76, 0.54), 0.40, 4.5], [Vector3(-0.6, 2.3, 8.6), Color(0.56, 0.66, 0.90), 0.45, 5.0]]:
		var l := OmniLight3D.new()
		l.light_color = datos[1]
		l.light_energy = datos[2]
		l.omni_range = datos[3]
		l.light_size = 0.8
		l.light_specular = 0.05
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = ~2
		add_child(l)
		l.position = datos[0]


## Cada uno en el lugar donde estaba al empezar la noche.
func _ocupar_lugares() -> void:
	_volcar_radio()
	for i in 3:
		_fusiles[i].hide()
	for quien: String in _gente:
		var i := _gente[quien]
		_mudar(i, MIRANDO[quien][0], MIRANDO[quien][1])
		i.poner_red()
		i.vapor = 0.0025
		_apagar_ojos(i)
		i.cuerpo.tirita = 0.25
		i.cuerpo.respira = 13.0
		i.cuerpo.manias = false
		i.cuerpo.manos("rodillas", 0.0)
		i.cuerpo.torso = Vector3(0.12, 0, 0)
		i.cuerpo.mirar(_al_sol(quien))
		i.cara.gesto = "Triste"
		i.cara.gesto_al_hablar = ""
		i.cara.fuerza = 0.25
	_gente["Beto"].cuerpo.manos("abrazo", 0.0)
	# La pierna de Ramón, estirada
	var ramon := _gente["Ramón"]
	ramon.cuerpo.pie_l = Vector3(0.16, 0.085, 0.64)
	ramon.cuerpo.manos("juntas", 0.0)
	_asentar_a_todos()


## Con el sol tan bajo, el blanco de los ojos encandila.
func _apagar_ojos(i: Interprete) -> void:
	for m: MeshInstance3D in i.find_children("Cara", "MeshInstance3D", true, false):
		for cual in m.mesh.get_surface_count():
			var de := m.get_active_material(cual)
			if de is BaseMaterial3D and "ojos" in (de.resource_name + m.mesh.surface_get_material(cual).resource_name):
				var mio := de.duplicate() as BaseMaterial3D
				mio.albedo_color = Color(0.46, 0.44, 0.42)
				# El sol da de frente: con el brillo de siempre, el reflejo tapa el iris
				mio.roughness = 0.55
				mio.metallic_specular = 0.12
				m.set_surface_override_material(cual, mio)


func _al_sol(quien: String) -> Vector3:
	var de: Vector2 = MIRANDO[quien][0]
	return Vector3(de.x, 1.0, de.y) + SOL * 30.0 - Vector3.UP * 6.9


func _preparar_lugar() -> void:
	super()
	_brasas.vivas = 0.0
	_poner_gesto(_ver_lata, "Mirar la lata", _brasas.position + Vector3.UP * 0.15, Vector3(0.7, 0.6, 0.7))
	_poner_gesto(_ver_pozo, "Mirar el pozo", _piso(AL_POZO.x, AL_POZO.y, 0.7), Vector3(1.5, 1.3, 0.5))
	_poner_gesto(_ver_cruz, "Mirar la cruz", _piso(LA_CRUZ.x, LA_CRUZ.y, 0.55), Vector3(1.0, 1.3, 0.8))
	_poner_gesto(_con_ellos, "Sentarte con ellos", _piso(MIRANDO["Martín"][0].x, MIRANDO["Martín"][0].y, 0.4), Vector3(0.7, 1.0, 0.8))
	_poner_cruz()
	_en_la_mano = preload("res://escenas/foto_en_la_mano.tscn").instantiate()
	_jugador.camara().add_child(_en_la_mano)
	_vestir_las_manos()
	_papel.stream = preload("res://assets/sonidos/papel_carta.wav")
	_papel.volume_db = -8.0
	add_child(_papel)
	_musica_de_casa.stream = MUSICA_DE_CASA
	_musica_de_casa.bus = &"Musica"
	add_child(_musica_de_casa)
	# Todavía humean los pozos de la madrugada
	for h: Vector3 in [Vector3(LA_QUE_PEGA.x + 0.4, LA_QUE_PEGA.y + 0.2, 0.7), Vector3(3.6, 22.5, 1.6), Vector3(-10.5, -13.0, 1.3), Vector3(9.0, -21.0, 1.5)]:
		var humo := Humareda.new()
		humo.alto = 7.0 * h.z
		humo.ancho = 0.9 * h.z
		humo.color = Color(0.30, 0.25, 0.22, 0.20)
		add_child(humo)
		humo.position = _piso(h.x, h.y)


## Las manos son las de la cuadra, en 1981: acá van con la campera verde y con mugre de dos meses.
func _vestir_las_manos() -> void:
	for m: MeshInstance3D in _en_la_mano.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Hoja":
			continue
		for i in m.mesh.get_surface_count():
			var de := m.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			if de.albedo_texture:
				de.albedo_color = Color(0.84, 0.78, 0.72)
			else:
				de.albedo_color = Color(0.62, 0.60, 0.52)
				de.albedo_texture = load("res://assets/modelos/comunes/uniforme_claro_51b5b718.jpg")
				de.uv1_triplanar = true
				de.uv1_scale = Vector3.ONE * 2.6
			de.roughness = 0.9
			m.set_surface_override_material(i, de)


## Dos tablas de un cajón de munición atadas con cordel, y piedras alrededor.
func _poner_cruz() -> void:
	var madera := StandardMaterial3D.new()
	madera.albedo_texture = load("res://assets/modelos/comunes/madera_silla_color_15e2835e.jpg")
	madera.albedo_color = Color(0.62, 0.54, 0.42)
	madera.roughness = 0.95
	madera.uv1_triplanar = true
	madera.uv1_scale = Vector3.ONE * 2.2
	var cordel := StandardMaterial3D.new()
	cordel.albedo_color = Color(0.36, 0.30, 0.20)
	cordel.roughness = 1.0
	var cruz := Node3D.new()
	add_child(cruz)
	cruz.position = _piso(LA_CRUZ.x, LA_CRUZ.y)
	cruz.rotation = Vector3(-0.05, 0.72, 0.045)
	for t: Array in [[Vector3(0.085, 1.10, 0.020), Vector3(0, 0.45, 0), 0.0], [Vector3(0.52, 0.075, 0.018), Vector3(0.01, 0.74, 0.019), 0.05]]:
		var caja := BoxMesh.new()
		caja.size = t[0]
		caja.material = madera
		var tabla := MeshInstance3D.new()
		tabla.mesh = caja
		tabla.position = t[1]
		tabla.rotation.z = t[2]
		cruz.add_child(tabla)
	for giro: float in [0.80, -0.72]:
		for vuelta in 3:
			var aro := TorusMesh.new()
			aro.inner_radius = 0.054
			aro.outer_radius = 0.060
			aro.material = cordel
			var a := MeshInstance3D.new()
			a.mesh = aro
			a.position = Vector3(0, 0.74 + (vuelta - 1) * 0.008, 0.010)
			a.rotation.z = giro
			a.scale = Vector3(1.0, 1.0, 0.42)
			cruz.add_child(a)
	var rocas := (load("res://assets/escaneados/rocas.glb") as PackedScene).instantiate()
	for i in 9:
		var malla := (rocas.find_child(["Roca07", "Roca08", "Roca06"][i % 3]) as MeshInstance3D).mesh
		var piedra := MeshInstance3D.new()
		var grande := 0.095 + 0.035 * sin(i * 2.3)
		piedra.mesh = malla
		piedra.material_override = ($Pedregal as Pedregal)._mojar(malla.surface_get_material(0))
		(piedra.material_override as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.80, 0.78, 0.76))
		add_child(piedra)
		var en := LA_CRUZ + Vector2.from_angle(i * TAU / 9.0) * Vector2(0.20, 0.17)
		piedra.scale = Vector3.ONE * grande
		piedra.rotation = Vector3(i * 1.7, i * 2.9, i * 0.8)
		piedra.position = _piso(en.x, en.y, 0.03)
	rocas.free()


# --- 1. Despierta

func _despierta() -> void:
	rato = Rato.DESPIERTA
	var sosa := _gente["Sosa"]
	_mudar(sosa, TIRADO + Vector2(0.62, -0.42), TIRADO)
	sosa.cuerpo.torso = Vector3(0.42, 0, 0)
	sosa.cuerpo.mirar(_jugador.camara())
	sosa.cara.gesto = "Triste"
	sosa.cara.fuerza = 0.45
	_ser_martin(TIRADO, _piso(TIRADO.x, TIRADO.y) + Vector3(0.45, 1.2, -1.0))
	_jugador.altura_ojos = 0.30
	_asentar_a_todos()
	($Pantalla/Punto as Control).hide()
	Sonidos.tocar(&"zumbido_oido")
	await _pausa(2.2)
	await _decir("am_despierta_1")
	await _pausa(1.2)
	Sonidos.bucle(&"viento_suave", 6.0)
	await _decir("am_despierta_2")
	await _pantalla.abrir_telon(3.4 if not _apurado else 0.1)
	_jugador.girar_hacia(sosa.ojos())
	await _pausa(1.4)
	await _decir("am_despierta_3")
	sosa.cara.fuerza = 0.15
	sosa.cuerpo.torso = Vector3(0.20, 0, 0)
	await _pausa(0.9)
	await _decir("am_despierta_4")
	# Sosa mira para el otro lado, y Martín también
	sosa.cuerpo.mirar(_al_sol("Sosa"), 1.8)
	await _pausa(1.0)
	_jugador.girar_hacia(_jugador.global_position + SOL * 20.0 + Vector3.DOWN * 3.4)
	create_tween().tween_property(_jugador, "altura_ojos", 0.95, 2.6).set_trans(Tween.TRANS_SINE)
	await _pausa(2.0)
	_subtitular(AMANECE)
	await _pausa(5.0)
	_subtitular("")
	await _pausa(0.8)


# --- 2. Lo que quedó

func _lo_que_quedo() -> void:
	rato = Rato.LO_QUE_QUEDO
	await _pantalla.cerrar_telon(0.7)
	_apurado = false
	_sosa_con_la_cruz()
	_ser_martin(TIRADO + Vector2(0, 0.3), _brasas.position + Vector3.UP * 0.8)
	_jugador.altura_ojos = 1.0
	await _pantalla.abrir_telon(0.9)
	create_tween().tween_property(_jugador, "altura_ojos", 1.55, 1.8).set_trans(Tween.TRANS_SINE)
	await _esperar(1.4)
	_vistas = _vistas_ya
	_jugador.libre = true
	_contar_vistas()
	_ver(_ver_lata, "am_lata_1", _brasas.position)
	_ver(_ver_pozo, "am_pozo_1", _piso(0.0, 0.6, -0.2))
	_ver(_ver_cruz, "am_cruz_1", _piso(LA_CRUZ.x, LA_CRUZ.y, 0.72))
	while _vistas < 3:
		await get_tree().process_frame
	_pantalla.mostrar_objetivo("Sentate con ellos")
	await _hacer(_con_ellos)
	await _pasar_a_la_escena()


## Sentado al lado, terminando de atar las dos tablas.
func _sosa_con_la_cruz() -> void:
	var sosa := _gente["Sosa"]
	_mudar(sosa, SOSA_EN_LA_CRUZ, LA_CRUZ)
	sosa.cuerpo.torso = Vector3(0.30, 0, 0)
	sosa.cuerpo.mirar(_piso(LA_CRUZ.x, LA_CRUZ.y, 0.70))
	sosa.cara.fuerza = 0.25
	sosa.cuerpo.asentar()
	var b := sosa.global_basis
	var nudo := _piso(LA_CRUZ.x, LA_CRUZ.y, 0.70)
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		sosa.cuerpo.tocar(lado, nudo + b * Vector3(s * 0.085, -0.07 if lado == "l" else 0.0, -0.13), b * Vector3(-s * 0.35, 0.35, 1.0), b * Vector3(-s, 0.0, 0.1), 0.0, 0.55)


func _contar_vistas() -> void:
	_pantalla.mostrar_objetivo("Mirá lo que quedó (%d de 3)" % _vistas)


## Se acerca, lo mira de verdad, y alguien dice algo.
func _ver(g: Gesto, charla: String, que: Vector3) -> void:
	await _hacer(g)
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_jugador.girar_hacia(que)
	var ojos := _jugador.camara()
	if g == _ver_cruz:
		create_tween().tween_property(_jugador, "altura_ojos", 0.98, 1.6).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(ojos, "fov", _campo * 0.72, 1.6).set_trans(Tween.TRANS_SINE)
	await _esperar(1.3)
	_dialogo.empezar(charla)
	if g == _ver_cruz:
		await _esperar(1.8)
		_gente["Sosa"].cuerpo.manos("rodillas", 1.4)
		_gente["Sosa"].cuerpo.mirar(ojos, 1.8)
		_jugador.girar_hacia(_gente["Sosa"].ojos() + Vector3.DOWN * 0.05)
	await _callarse(1.4)
	if g == _ver_cruz:
		_gente["Sosa"].cuerpo.mirar(que, 1.4)
		_jugador.girar_hacia(que)
		await _esperar(1.6)
		create_tween().tween_property(_jugador, "altura_ojos", 1.55, 1.2).set_trans(Tween.TRANS_SINE)
	await create_tween().tween_property(ojos, "fov", _campo, 0.7).set_trans(Tween.TRANS_SINE).finished
	_vistas += 1
	_jugador.libre = true
	if _vistas < 3:
		_contar_vistas()


# --- 3. Los cuatro, donde empezó la noche

func _donde_empezo() -> void:
	rato = Rato.LOS_CUATRO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	martin.show()
	_mudar(sosa, MIRANDO["Sosa"][0], MIRANDO["Sosa"][1])
	sosa.cuerpo.torso = Vector3(0.12, 0, 0)
	sosa.cuerpo.manos("rodillas", 0.0)
	sosa.cuerpo.mirar(_al_sol("Sosa"))
	sosa.cara.gesto = "Triste"
	_asentar_a_todos()
	# El mismo encuadre con que empezó el capítulo
	_plano_del_valle()
	await _pantalla.abrir_telon(1.6)
	await _pausa(6.5)
	_de_cara("Beto", -0.45, 0.80)
	await _pausa(1.6)
	beto.cuerpo.ladeo = 0.16
	await _decir("am_oye_1")
	beto.cuerpo.mano("l", "oreja", 1.1)
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.30
	await _pausa(1.0)
	await _decir("am_oye_2")
	martin.cuerpo.mirar(beto, 2.6)
	beto.cuerpo.ladeo = 0.0
	await _pausa(0.5)
	_de_cara("Martín", -0.20, 0.80)
	martin.cara.gesto = "Sonrisa"
	martin.cara.gesto_al_hablar = "Sonrisa"
	martin.cara.fuerza = 0.30
	await _pausa(0.6)
	await _decir("am_oye_3")
	_de_cara("Beto", 0.60, 0.76)
	beto.cuerpo.mirar(martin, 2.6)
	await _pausa(0.5)
	await _decir("am_oye_4")
	beto.cara.fuerza = 0.55
	await _pausa(1.4)
	beto.cuerpo.mano("l", "abrazo", 1.4)
	beto.cuerpo.mirar(_al_sol("Beto"), 1.6)
	# Ramón también escucha: no llama nadie
	_de_cara("Ramón", 0.55, 0.80, 14.0)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = ""
	martin.cara.fuerza = 0.25
	await _pausa(2.4)
	await _decir("am_calla_1")
	await _pausa(2.4)
	await _se_acuerdan()
	await _cuantos_son()


## La cara de uno con el sol de frente, vista desde el lado del valle.
func _de_cara(quien: String, lado: float, lejos: float, segundos := 11.0) -> void:
	_primer_plano(quien, _al_sol(quien) + Vector3.UP * 2.0, lejos, lado, 0.0, 30.0, segundos)


## Lo que Martín eligió en la escena 6 no se lo olvida ninguno.
func _se_acuerdan() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	var como := Decisiones.leer(Decisiones.COMO_LO_ACOMPANO).to_lower()
	if como != "":
		ramon.cuerpo.mirar(martin, 1.8)
		ramon.cara.fuerza = 0.15
		await _pausa(1.2)
		await _decir("am_%s_1" % como)
		_de_cara("Martín", -0.20, 0.80)
		martin.cuerpo.mirar(ramon, 2.2)
		await _pausa(1.2)
		await _decir("am_%s_2" % como)
		ramon.cuerpo.mirar(_al_sol("Ramón"), 1.6)
		await _pausa(1.4)
	match Decisiones.leer(Decisiones.A_QUIEN_CUBRIO):
		"Beto":
			_de_cara("Beto", 0.60, 0.78)
			beto.cuerpo.mirar(martin, 2.0)
			await _pausa(1.0)
			await _decir("am_por_beto_1")
			_de_cara("Martín", -0.20, 0.78)
			martin.cuerpo.mirar(beto, 2.4)
			await _pausa(1.0)
			await _decir("am_por_beto_2")
		"Ramon":
			_de_cara("Beto", 0.60, 0.78)
			beto.cuerpo.mirar(sosa, 2.0)
			await _pausa(1.0)
			await _decir("am_por_ramon_1")
			_de_cara("Sosa", 0.45, 0.80)
			await _pausa(0.9)
			await _decir("am_por_ramon_2")
		"Nadie":
			_de_cara("Martín", 0.40, 0.78)
			martin.cuerpo.mirar(martin.global_transform * Vector3(0, 0.45, 0.8), 1.6)
			await _pausa(1.6)
			await _decir("am_por_nadie_1")
			_de_cara("Sosa", -0.60, 0.80)
			sosa.cuerpo.mirar(martin, 2.0)
			await _pausa(1.0)
			await _decir("am_por_nadie_2")
	await _pausa(1.4)
	for quien: String in ["Martín", "Beto", "Sosa"]:
		_gente[quien].cuerpo.mirar(_al_sol(quien), 1.6)


func _cuantos_son() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var sosa := _gente["Sosa"]
	_la_fila()
	await _pausa(2.4)
	await _decir("am_somos_1")
	beto.cuerpo.mirar(sosa, 2.2)
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = ""
	beto.cara.fuerza = 0.25
	await _pausa(1.2)
	await _decir("am_somos_2")
	await _pausa(0.9)
	_de_cara("Sosa", 0.40, 0.78, 14.0)
	sosa.cara.fuerza = 0.5
	await _pausa(1.8)
	await _decir("am_somos_3")
	martin.cuerpo.mirar(_piso(LA_CRUZ.x, LA_CRUZ.y, 0.6), 1.4)
	await _pausa(2.0)
	_la_cruz_sola()
	await _pausa(4.0)


## Los cuatro de frente, con el sol en la cara.
func _la_fila() -> void:
	var medio := Vector3.ZERO
	for i: Interprete in _gente.values():
		medio += i.ojos() * 0.25
	_cine.plano(medio + Vector3(0.55, 0.12, -3.05), medio + Vector3.DOWN * 0.24, 38.0, medio, 16.0, medio + Vector3(0.35, 0.08, -2.75))


func _la_cruz_sola() -> void:
	var c := _piso(LA_CRUZ.x, LA_CRUZ.y, 0.62)
	_cine.plano(c + Vector3(0.75, 0.05, 2.10), c + Vector3(0.18, 0.06, 0), 32.0, c, 9.0, c + Vector3(0.70, 0.02, 1.85))


# --- 4. La foto

func _la_foto() -> void:
	rato = Rato.LA_FOTO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var sosa := _gente["Sosa"]
	_de_cara("Sosa", -0.60, 0.80)
	sosa.cuerpo.mirar(martin, 2.2)
	await _pausa(0.8)
	await _decir("am_nombre_1")
	_de_cara("Beto", 0.60, 0.80)
	beto.cuerpo.mirar(sosa, 2.4)
	await _pausa(0.5)
	await _decir("am_nombre_2")
	_de_cara("Sosa", 0.45, 0.76)
	sosa.cuerpo.mirar(_piso(LA_CRUZ.x, LA_CRUZ.y, 0.6), 1.8)
	await _pausa(1.8)
	await _decir("am_nombre_3")
	await _pausa(1.4)
	await _pasar_a_la_escena()
	martin.hide()
	var lugar: Vector2 = MIRANDO["Martín"][0]
	_ser_martin(lugar + Vector2(0, -0.12), _al_sol("Martín") + Vector3.DOWN * 3.0)
	_jugador.altura_ojos = 0.90
	sosa.cuerpo.mirar(_al_sol("Sosa"))
	beto.cuerpo.mirar(_al_sol("Beto"))
	await _pantalla.abrir_telon(0.8)
	await _esperar(0.8)
	_pantalla.mostrar_objetivo("Fijate qué tenés encima")
	await _apretar_e("Buscar en el bolsillo de la campera")
	_pantalla.mostrar_objetivo("")
	($Pantalla/Punto as Control).hide()
	Sonidos.parar(&"viento_suave", 6.0)
	_papel.play()
	await _esperar(1.0)
	_jugador.girar_hacia(_delante())
	await _la_de_laura()
	_en_la_mano.cerca = _con_la_vista_en(Vector3(0, -0.012, 0), 0.215)
	await _en_la_mano.levantar(FRENTE, FOTO, 1.8)
	await _esperar(2.6)
	await _decir("am_foto_1")
	await _esperar(1.0)
	# Beto se asoma
	beto.cuerpo.torso = Vector3(0.16, 0.10, 0.22)
	beto.cuerpo.mirar(_en_la_mano, 2.2)
	_en_la_mano.mover_a(_con_la_vista_en(Vector3(0.05, 0.035, 0), 0.25))
	_jugador.girar_hacia(beto.ojos().lerp(_jugador.camara().global_position + Vector3(0, -0.1, -0.7), 0.35))
	await _esperar(0.9)
	await _decir("am_foto_2")
	_jugador.girar_hacia(_delante())
	_en_la_mano.mover_a(_en_la_mano.cerca)
	await _esperar(0.8)
	await _decir("am_foto_5")
	beto.cuerpo.torso = Vector3(0.12, 0, 0)
	beto.cuerpo.mirar(_al_sol("Beto"), 1.4)
	_en_la_mano.mover_a(_con_la_vista_en(Vector3(0, -0.004, 0), 0.150), 1.6)
	_pantalla.mostrar_objetivo("Mirala bien")
	await _apretar_e("Dar vuelta la foto")
	_pantalla.mostrar_objetivo("")
	await _dar_vuelta(DORSO)
	await _esperar(5.0)


## La primera que sale es la de siempre. Beto ya la vio en la cuadra, y se acuerda de lo que Martín le contestó.
func _la_de_laura() -> void:
	var beto := _gente["Beto"]
	_en_la_mano.cerca = _con_la_vista_en(Vector3(0, 0.004, 0), 0.195, FOTO_DE_LAURA)
	await _en_la_mano.levantar(LAURA, FOTO_DE_LAURA, 1.8)
	await _esperar(2.8)
	beto.cuerpo.torso = Vector3(0.14, 0.06, 0.12)
	beto.cuerpo.mirar(_en_la_mano, 2.0)
	var contesto := Decisiones.leer(Decisiones.HABLO_DE_LAURA)
	var como: String = {"Vecina": "vecina", "Llevaron": "llevaron"}.get(contesto, "callo")
	await _decir("am_laura_%s_1" % como)
	await _esperar(1.2)
	await _decir("am_laura_%s_2" % como)
	beto.cuerpo.torso = Vector3(0.12, 0, 0)
	beto.cuerpo.mirar(_al_sol("Beto"), 1.4)
	await _esperar(0.8)
	await _apretar_e("Guardar la foto de Laura")
	_papel.play()
	await _en_la_mano.guardar(1.1)
	await _esperar(0.8)
	_pantalla.mostrar_objetivo("Hay algo más en el bolsillo")
	await _apretar_e("Sacarlo")
	_pantalla.mostrar_objetivo("")
	_papel.play()
	await _esperar(0.5)


## Una sola cosa para hacer, sin tener que apuntarle.
func _apretar_e(cartel: String) -> void:
	_pide_e = true
	while _pide_e:
		_pantalla.mostrar_cartel(cartel)
		await get_tree().process_frame
	_pantalla.mostrar_cartel("")


func _unhandled_input(evento: InputEvent) -> void:
	if _pide_e:
		if evento.is_action_pressed("interactuar"):
			_pide_e = false
		return
	super(evento)


func _dar_vuelta(cual: Texture2D) -> void:
	_papel.play()
	var hoja := _en_la_mano._hoja
	await create_tween().tween_property(hoja, "rotation:y", PI / 2.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).finished
	(hoja.get_active_material(0) as BaseMaterial3D).albedo_texture = cual
	hoja.rotation.y = -PI / 2.0
	await create_tween().tween_property(hoja, "rotation:y", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).finished


# --- 5. El final del autor

## Martín mira la foto, la cámara se acerca despacio y se oye a la madre. Negro, y el nombre del capítulo que sigue.
## Está aparte para poder llevarlo al final de otra escena si el capítulo sigue creciendo.
func _la_voz() -> void:
	var martin := _gente["Martín"]
	await _pasar_a_la_escena()
	_en_la_mano.hide()
	martin.show()
	martin.cara.gesto = "Triste"
	martin.cara.fuerza = 0.30
	martin.cuerpo.torso = Vector3(0.16, 0, 0)
	_poner_foto()
	martin.cuerpo.mirar(_foto.global_position)
	_asentar_a_todos()
	_musica_de_casa.volume_db = -36.0
	_musica_de_casa.play()
	create_tween().tween_property(_musica_de_casa, "volume_db", -9.0, 5.0)
	var ojos := martin.ojos()
	_cine.plano(ojos + Vector3(0.62, 0.02, -1.55), ojos + Vector3(0, -0.20, 0), 34.0, martin, 13.0, ojos + Vector3(0.34, -0.02, -0.82), ojos + Vector3(0, -0.09, 0))
	await _pantalla.abrir_telon(1.6)
	await _pausa(6.0)
	martin.cara.gesto = "Sonrisa"
	martin.cara.fuerza = 0.22
	await _pausa(4.0)
	# Lo que ve él: la foto llena el cuadro y, dentro de la foto, ella
	await _pantalla.cerrar_telon(0.5)
	_foto.hide()
	_ser_martin(MIRANDO["Martín"][0] + Vector2(0, -0.12), _delante())
	_jugador.altura_ojos = 0.90
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	await _en_la_mano.levantar(FRENTE, FOTO, 0.01)
	_acercarse_a_ella()
	await _pantalla.abrir_telon(0.9)
	await _pausa(5.0)
	await _decir("am_mama_1")
	await _pausa(3.4)
	rato = Rato.FIN
	tramo = Tramo.FIN
	parte = Parte.FIN
	await _pantalla.cerrar_telon(3.2 if not _apurado else 0.2)
	terminado = true
	_jugador.camara().fov = _campo
	await _esperar(1.6)
	_pantalla.mostrar_titulo(LO_QUE_VIENE)
	create_tween().tween_property(_musica_de_casa, "volume_db", -46.0, 6.0).set_ease(Tween.EASE_IN)
	await _esperar(5.5)
	Decisiones.viene_del_amanecer = true
	_pantalla.mostrar_final("Seguir: el repliegue", REPLIEGUE)


## Despacio, sin cortar, hasta que en el cuadro quedan ella y él.
func _acercarse_a_ella() -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_jugador.camara(), "fov", 9.5, 17.0).from(32.0)
	t.tween_property(_en_la_mano, "position", _con_la_vista_en(Vector3(-0.012, 0.011, 0)), 17.0).from(_con_la_vista_en(Vector3(0, -0.004, 0)))


## El suelo que tiene adelante, cuando baja la vista a lo que tiene en la mano.
func _delante() -> Vector3:
	return _piso(MIRANDO["Martín"][0].x + 0.05, MIRANDO["Martín"][0].y - 1.7, 0.15)


## Dónde poner la foto para que ese lugar de la foto quede en el centro de la vista.
func _con_la_vista_en(lugar: Vector3, lejos := 0.31, medida := FOTO) -> Vector3:
	var agarrada := Vector3((medida.x - EnLaMano.HOJA.x) / 2.0, (medida.y - EnLaMano.HOJA.y) / 2.0, EnLaMano.DELANTE)
	return Vector3(0, 0, -lejos) - _en_la_mano.basis * (agarrada + lugar)


## La copia, entre las dos manos de Martín, de cara a él.
func _poner_foto() -> void:
	var martin := _gente["Martín"]
	var hoja := QuadMesh.new()
	hoja.size = FOTO
	var papel := StandardMaterial3D.new()
	papel.albedo_texture = FRENTE
	papel.roughness = 0.7
	papel.metallic_specular = 0.25
	papel.albedo_color = Color(0.80, 0.80, 0.80)
	hoja.material = papel
	_foto.mesh = hoja
	add_child(_foto)
	var atras := MeshInstance3D.new()
	atras.mesh = hoja.duplicate()
	var dorso := papel.duplicate() as StandardMaterial3D
	dorso.albedo_texture = DORSO
	(atras.mesh as QuadMesh).material = dorso
	atras.rotation.y = PI
	atras.position.z = -0.0006
	_foto.add_child(atras)
	var en := martin.global_transform * Vector3(0.0, 0.56, 0.36)
	_foto.global_transform = Transform3D(Basis.looking_at(en - martin.ojos()), en)
	var b := _foto.global_basis
	for lado: String in ["l", "r"]:
		# La izquierda de Martín cae a la derecha del que mira la foto
		var s := -1.0 if lado == "l" else 1.0
		martin.cuerpo.tocar(lado, en + b * Vector3(s * 0.115, -0.060, -0.030), b * Vector3(-s * 0.55, 0.65, -0.30), b * Vector3(-s * 0.55, 0.0, 0.85), 0.0, 0.42)
