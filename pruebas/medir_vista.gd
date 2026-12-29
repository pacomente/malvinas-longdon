extends "res://pruebas/video_longdon.gd"
## Cuenta cuántos británicos se ven desde los ojos de Martín durante un ataque.  godot --headless --path . --fixed-fps 60 res://pruebas/medir_vista.tscn -- <oleada> <segundos>


func _ready() -> void:
	_medir()
	super()


func _medir() -> void:
	await get_tree().create_timer(1.5).timeout
	if _m._espera:
		_m._espera.cortar()
	var suma := 0.0
	var veces := 0
	while true:
		await get_tree().create_timer(1.0).timeout
		if not _t.libre or _m._ataque.vivos.is_empty():
			continue
		var filas: PackedStringArray = []
		var se_ven := 0
		for b in _m._ataque.vivos:
			var ojos := _t._ojos.global_position
			var visto := [0.5, 1.0, 1.5].filter(func(y: float) -> bool: return _m._ataque.se_ve(ojos, b.global_position + Vector3.UP * y)).size()
			if visto >= 2:
				se_ven += 1
			filas.append("%s%d%s" % ["CcAx"[b.estado] if b.estado < 4 else "?", ojos.distance_to(b.global_position), "*".repeat(visto)])
		suma += se_ven
		veces += 1
		print("%3d s  se ven %d de %d  vida %d | %s" % [veces, se_ven, _m._ataque.vivos.size(), _t.vida, " ".join(filas)])
		if veces % 10 == 0:
			print("promedio %.1f" % (suma / veces))
