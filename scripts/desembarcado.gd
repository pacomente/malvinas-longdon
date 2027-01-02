class_name Desembarcado
extends Caminante
## Uno de los que bajan de las lanchas en San Carlos. Pisa la tierra de Vuelo, que no tiene choque; adentro de la lancha, el piso de la bodega.

var vuelo: Vuelo
## Hasta dónde llega la lancha, en el eje Z de la escena, y a qué altura está su piso.
var borda := -INF
var piso := 0.3

var _estaba := Vector3.INF


func _init() -> void:
	modelo = Flota.BRITANICO


func suelo_en(punto: Vector3) -> float:
	var t := vuelo.tierra(punto + vuelo.lugar() - vuelo.global_position) - vuelo.altura
	return maxf(t, piso - vuelo.altura) if punto.z < borda else maxf(t, -vuelo.altura - 0.25)


## Si la cámara se muda a otra parte de la bahía, el mundo se corre y él con el mundo.
func _physics_process(delta: float) -> void:
	var o := vuelo.lugar() * Vector3(1, 0, 1)
	if _estaba != Vector3.INF and not o.is_equal_approx(_estaba):
		var corre := _estaba - o
		global_position += corre
		borda += corre.z
		for i in _camino.size():
			_camino[i] += corre
		reset_physics_interpolation()
	_estaba = o
	super(delta)
