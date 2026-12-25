class_name CampoDeTiro
extends Capitulo
## Escena de prueba, fuera de la historia: el soldado armado, con blancos a varias distancias.

@export var suelo: Material

var aciertos := 0

@onready var _tirador: Tirador = $Jugador
@onready var _tablero: Tablero = $Tablero


func _ready() -> void:
	preparar([
		[Vector3(-11.6, 1.5, -45.0), Vector3(0.6, 3.0, 130.0)], [Vector3(11.6, 1.5, -45.0), Vector3(0.6, 3.0, 130.0)],
		[Vector3(0, 1.5, 12.0), Vector3(24.0, 3.0, 0.6)], [Vector3(0, 1.5, -104.5), Vector3(24.0, 3.0, 0.6)],
	] as Array[Array])
	# Los límites frenan al jugador pero no a las balas
	($Choques as StaticBody3D).collision_layer = 8
	_tirador.collision_mask |= 8
	_marcar_superficies()
	for blanco: Blanco in $Blancos.get_children():
		blanco.acertado.connect(_al_acertar)
	($Pantalla/Punto as Control).modulate.a = 0.0
	_pantalla.sin_telon()


## Cada parte del campo suena y salpica distinto.
func _marcar_superficies() -> void:
	($Campo.find_children("Suelo*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = suelo
	for cuerpo: StaticBody3D in $Campo.find_children("*", "StaticBody3D", true, false):
		var nombre := cuerpo.get_parent().name.to_lower()
		for grupo: String in ["madera", "techo", "cemento"]:
			if nombre.contains(grupo):
				cuerpo.add_to_group("chapa" if grupo == "techo" else grupo)


func _al_acertar(blanco: Blanco) -> void:
	aciertos += 1
	_tablero.acertar("%s a %d m · %d aciertos" % ["Chapa" if blanco.de_chapa else "Papel", blanco.metros, aciertos] if aciertos > 1 else "%s a %d m" % ["Chapa" if blanco.de_chapa else "Papel", blanco.metros])
