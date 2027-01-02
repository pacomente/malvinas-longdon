class_name Surcos
extends Node3D
## Lo que le hacen al mar los aviones y el misil cuando pasan a ras: la cortina de agua que levantan atrás y el camino blanco que queda.
## El camino lo pinta shaders/oceano.gdshader. Al avión que maneja el jugador, la cortina se la pone Pilotaje.

var mar: MarDeGuerra

var _aguas: Array[GPUParticles3D] = []


func _init(de: MarDeGuerra) -> void:
	mar = de


func _ready() -> void:
	# Después de que los aviones se acomodan
	process_priority = 10
	for cuantas: int in [170, 170, 110]:
		var p := Pilotaje.agua_que_levanta(cuantas, 1.4, 5.5, 0.55)
		add_child(p)
		_aguas.append(p)


func _process(_delta: float) -> void:
	var caminos := PackedVector4Array()
	var rumbo := mar.rumbo
	for i in 3:
		var quien: Node3D = mar.misil if i == 2 else mar.avion(i)
		var p := quien.global_position
		var alto := mar.altura + quien.position.y
		var cuanto := 1.0 - smoothstep(9.0, 27.0, alto)
		# El misil es chico y el que se aleja no lleva el rumbo del jugador
		if i == 2:
			cuanto *= 0.55
			rumbo = quien.rotation.y
		if not quien.is_visible_in_tree() or cuanto <= 0.02:
			cuanto = 0.0
		caminos.append(Vector4(p.x, p.z, rumbo, cuanto))
		var a := _aguas[i]
		a.emitting = cuanto > 0.05 and i != mar.mio and mar.rapidez > 100.0
		if a.emitting:
			a.amount_ratio = maxf(cuanto, 0.1)
			a.global_transform = Transform3D(Basis(Vector3.UP, rumbo), Vector3(p.x, p.y - alto + 0.6, p.z) + Basis(Vector3.UP, rumbo) * Vector3(0, 0, 8.0 if i < 2 else 4.0))
			a.scale = Vector3.ONE * (1.0 if i < 2 else 0.5)
			var m := a.process_material as ParticleProcessMaterial
			m.initial_velocity_min = mar.rapidez * 0.90
			m.initial_velocity_max = mar.rapidez
	mar._mar.set_shader_parameter("surcos", caminos)
