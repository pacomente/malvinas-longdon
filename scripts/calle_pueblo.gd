class_name CallePueblo
extends Capitulo
## La calle de Puerto Argentino. La usan el capítulo siete, cuando llegan, y el final, cuando vuelven.

## Hasta dónde ve: los cerros del otro lado de la bahía están a más de un kilómetro.
const VISTA := 2500.0

@export var calle: Material
@export var pasto: Material
@export var mata: Material
@export var pisadas: AudioStream


func preparar_pueblo() -> void:
	preparar([[Vector3(-5.5, 6, -80), Vector3(0.2, 30, 330)], [Vector3(5.5, 6, -80), Vector3(0.2, 30, 330)], [Vector3(0, 6, 40), Vector3(12, 30, 0.2)], [Vector3(0, 6, -232), Vector3(12, 30, 0.2)]] as Array[Array])
	_preparar_calle()
	_estacionar($Pueblo/Maquina, Vector3(-7.4, 0, -152), 160.0)
	_estacionar($Pueblo/Camioneta, Vector3(-2.55, 0, -178), 180.0)


## Se camina sobre la misma malla que se ve.
func _preparar_calle() -> void:
	for malla: MeshInstance3D in $Pueblo.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			match malla.mesh.surface_get_material(i).resource_name:
				"calle": malla.set_surface_override_material(i, calle)
				"pasto": malla.set_surface_override_material(i, pasto)
				"mata": malla.set_surface_override_material(i, mata)
				"revoque_blanco":
					# La textura del revoque es gris: pintado de blanco
					var pintado: BaseMaterial3D = malla.mesh.surface_get_material(i).duplicate()
					pintado.albedo_color = Color(1.5, 1.5, 1.54)
					malla.set_surface_override_material(i, pintado)
		if malla.name == "Calle":
			var piso := Piso.new()
			piso.pasos = pisadas
			piso.collision_layer = 1 | 4
			var forma := CollisionShape3D.new()
			forma.shape = malla.mesh.create_trimesh_shape()
			piso.add_child(forma)
			malla.add_child(piso)


## Los vehículos vienen modelados en el origen.
func _estacionar(cual: MeshInstance3D, donde: Vector3, grados: float) -> void:
	cual.position = donde + Vector3(0, Columna.alto(-donde.z), 0)
	cual.rotation_degrees.y = grados
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var medida := cual.mesh.get_aabb()
	caja.size = medida.size
	forma.shape = caja
	forma.position = medida.get_center()
	cuerpo.add_child(forma)
	cual.add_child(cuerpo)
