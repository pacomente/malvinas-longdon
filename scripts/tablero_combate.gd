class_name TableroCombate
extends Tablero
## El tablero de la misión: además del cargador, lo que queda de reserva y las granadas.


func _ready() -> void:
	super()
	var martin := tirador as Combatiente
	tirador.sin_cartuchos.disconnect(avisar)
	tirador.sin_cartuchos.connect(func() -> void: avisar("Cargador vacío: apretá R" if martin.reserva > 0 else "No te quedan cargadores: buscá una caja"))
	martin.avisar.connect(avisar)


func actualizar() -> void:
	super()
	var martin := tirador as Combatiente
	if martin.trabado:
		_cartuchos.text = "Destrabando…" if martin.recargando() else "Trabado"
		_cartuchos.modulate = Color(1.0, 0.55, 0.4)
	elif not martin.recargando():
		_cartuchos.text = "%d | %d" % [martin.arma.cartuchos, martin.reserva]
	_modo.text = "%s   ·   Granadas: %d" % [martin.arma.nombre_del_modo(), martin.granadas]
	_vista.text = ""
