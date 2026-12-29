class_name JugarDefensa
extends JugarAtaque
## Juega "Defensa en la posición" con teclas simuladas: cubre a Sosa desde el pozo, va a su puesto mientras cava y vuelve al pozo para la última.
## Lo usan probar_defensa y video_defensa.

const AL_PUESTO_DE_SOSA: Array[Vector3] = [Vector3(-1.4, 0, 0.0), Vector3(-2.9, 0, -0.5), Vector3(-4.2, 0, -2.1), Vector3(-5.4, 0, -2.9)]
const AL_POZO: Array[Vector3] = [Vector3(-4.2, 0, -2.1), Vector3(-2.9, 0, -0.5), Vector3(-1.4, 0, 0.0), Vector3(-0.2, 0, 0.0)]


func empezar(cual: ElAtaque) -> void:
	m = cual
	t = m._martin
	anda = true
	while not t.libre:
		await get_tree().physics_frame
	_mirar(Vector3(-8, -1, -20))
	await _pelear(func() -> bool: return m.momento >= LaDefensa.Parte.TIERRA)
	await _ir(AL_PUESTO_DE_SOSA)
	await _pelear(func() -> bool: return m.momento >= LaDefensa.Parte.BETO)
	while not (m.momento >= LaDefensa.Parte.ULTIMA and t.libre):
		await _pasa(0.1)
	saca_del_cajon = false
	await _ir(AL_POZO)
	await _pelear(func() -> bool: return m.momento >= LaDefensa.Parte.FIN or m.paso != Longdon.Paso.OLEADA)
	anda = false


## Para cubrir a Sosa tira a los de su lado; si no hay, al más cercano.
func _objetivo() -> Britanico:
	if m.momento != LaDefensa.Parte.SOSA and m.momento != LaDefensa.Parte.TIERRA:
		return super()
	var mejor: Britanico = null
	for b in m._ataque.vivos:
		if b.global_position.x < LaDefensa.LADO_DE_SOSA and m._ataque.se_ve(t._ojos.global_position, b.global_position + Vector3.UP * 0.8) and (not mejor or b.global_position.distance_to(m._sosa.global_position) < mejor.global_position.distance_to(m._sosa.global_position)):
			mejor = b
	return mejor if mejor else super()
