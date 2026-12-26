extends Node
## Paseo por la plaza en una de sus versiones, para el video.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_plaza.tscn -- <0 marcha | 1 festejo>

## Por dónde va la cámara y a dónde mira.
const CAMINO: Array[Vector3] = [Vector3(0, 1.7, -1), Vector3(-1.5, 1.9, -20), Vector3(-9, 2.4, -36), Vector3(-9.5, 2.6, -56), Vector3(-1, 2.2, -74), Vector3(1, 2.0, -88)]
const MIRA: Array[Vector3] = [Vector3(0, 7, -60), Vector3(0, 7.5, -50), Vector3(0, 7.5, -46), Vector3(6, 7, -100), Vector3(0, 9, -114), Vector3(0, 10, -114)]
const SEGUNDOS := 13.0


func _ready() -> void:
	var plaza: Plaza = (load("res://escenas/plaza.tscn") as PackedScene).instantiate()
	add_child(plaza)
	plaza.poner_version(int(OS.get_cmdline_user_args()[0]) as Plaza.Version)
	get_viewport().scaling_3d_scale = 0.75
	var ida := _curva(CAMINO)
	var vista := _curva(MIRA)
	var camara := Camera3D.new()
	camara.fov = 64.0
	camara.far = 400.0
	add_child(camara)
	for i in int(SEGUNDOS * 24.0):
		var t := smoothstep(0.0, 1.0, i / (SEGUNDOS * 24.0)) * (CAMINO.size() - 1)
		camara.look_at_from_position(ida.samplef(t), vista.samplef(t))
		await get_tree().process_frame
	get_tree().quit()


func _curva(puntos: Array[Vector3]) -> Curve3D:
	var c := Curve3D.new()
	for i in puntos.size():
		var tira := (puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]) / 6.0
		c.add_point(puntos[i], -tira, tira)
	return c
