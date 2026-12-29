extends Node
## Lo que el jugador fue eligiendo y pesa más adelante. Se guarda en su computadora, para poder entrar a un capítulo desde el inicio.

const ARCHIVO := "user://decisiones.cfg"
const SECCION := "decisiones"

## Conto, Nego o Callo: qué contestó Martín cuando Elvira le preguntó por la noche en que se llevaron a Laura.
const VIO_LA_VERDAD := "VioLaVerdad"
## Si o No: si Martín le mostró a Elvira la foto de Laura, la noche de la final.
const MOSTRO_LA_FOTO := "MostroLaFoto"
## Si o No: si Martín ayudó a Ramón cuando se cayó en la pista de entrenamiento.
const AYUDO_A_RAMON := "AyudoARamon"
## Vecina, Llevaron o Callo: qué contestó Martín en la cuadra cuando Beto vio la foto de Laura.
const HABLO_DE_LAURA := "HabloDeLaura"
## Fusil, Mochila o Nada: qué soltó Martín para poder llevar a Ramón en el repliegue.
const QUE_DEJO := "QueDejo"
## Iguales, Ramon o Manana: qué propuso Martín hacer con la única lata que había en el pozo.
const LA_LATA := "LaLata"
## Quedarse, Rastra o Carta: cómo acompañó Martín a Ramón cuando no quiso bajar de la loma.
const COMO_LO_ACOMPANO := "ComoLoAcompano"
## Beto, Ramon o Nadie: a quién cubrió cuando cayó la primera.
const A_QUIEN_CUBRIO := "AQuienCubrio"

## La escena 7 ya mostró a Martín despertándose: el repliegue, si viene de ahí, no lo repite. No se guarda.
var viene_del_amanecer := false

var _datos := ConfigFile.new()


func _ready() -> void:
	_datos.load(ARCHIVO)


func guardar(cual: String, valor: String) -> void:
	_datos.set_value(SECCION, cual, valor)
	_datos.save(ARCHIVO)


## Vacío si todavía no se decidió.
func leer(cual: String) -> String:
	return _datos.get_value(SECCION, cual, "")
