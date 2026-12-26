class_name Arma
extends RefCounted
## Datos de un arma y su cargador. Las posiciones son del modelo: el caño apunta a +Z y el origen es la empuñadura.

enum Modo { TIRO_A_TIRO, RAFAGA }

var id: String
var nombre: String
## De qué arma usa los huesos, los brazos y las posturas, si no tiene propios.
var huesos: String:
	get: return huesos if huesos else id
var capacidad: int
var cartuchos: int
## Segundos entre un disparo y el que sigue.
var cadencia: float
var modos: Array[Modo] = [Modo.TIRO_A_TIRO]
var modo := Modo.TIRO_A_TIRO
## Cuánto levanta la vista cada disparo y cuánto se va a los costados, en radianes.
var retroceso: Vector2
## Cuánto se abre el tiro desde la cadera, en radianes. Apuntando, casi nada.
var abertura: float
var segundos_recarga: float
## Con el cargador vacío también hay que tirar del cerrojo. Cero si la recarga es siempre la misma.
var segundos_recarga_vacia := 0.0
var segundos_guardar := 0.28
var segundos_sacar := 0.36
## El modelo trae sus animaciones Guardar, Sacar y Golpe. Si no, el arma solo baja y sube.
var anima_cambio := false
var segundos_golpe := 0.0
## Tamaño del fogonazo y largo de la vaina.
var fogonazo := 1.0
var largo_vaina := 0.05
var boca: Vector3
var expulsion: Vector3
var alza: Vector3
var punto_mira: Vector3
## Distancia del ojo al alza al apuntar, y campo de visión en ese momento.
var distancia_ojo: float
var campo_apuntando: float


static func fal() -> Arma:
	var a := Arma.new()
	a.id = "fal"
	a.nombre = "FAL"
	a.capacidad = 20
	a.cadencia = 60.0 / 650.0
	a.modos = [Modo.TIRO_A_TIRO, Modo.RAFAGA]
	a.retroceso = Vector2(0.0075, 0.024)
	a.abertura = 0.030
	a.segundos_recarga = 3.0
	a.boca = Vector3(0, 0.088, 0.756)
	a.expulsion = Vector3(-0.022, 0.094, 0.155)
	a.alza = Vector3(0, 0.1295, -0.034)
	a.punto_mira = Vector3(0, 0.1345, 0.544)
	a.distancia_ojo = 0.11
	a.campo_apuntando = 40.0
	a.cartuchos = a.capacidad
	return a


static func pistola() -> Arma:
	var a := Arma.new()
	a.id = "pistola"
	a.nombre = "Pistola 9 mm"
	a.capacidad = 13
	a.cadencia = 0.16
	a.retroceso = Vector2(0.006, 0.017)
	a.abertura = 0.024
	a.segundos_recarga = 2.2
	a.boca = Vector3(0, 0.066, 0.146)
	a.expulsion = Vector3(-0.013, 0.078, 0.036)
	a.fogonazo = 0.6
	a.largo_vaina = 0.019
	a.alza = Vector3(0, 0.0885, -0.046)
	a.punto_mira = Vector3(0, 0.0878, 0.128)
	a.distancia_ojo = 0.50
	a.campo_apuntando = 48.0
	a.cartuchos = a.capacidad
	return a


## El fusil británico, pariente del FAL: tira solo de a un tiro.
static func l1a1() -> Arma:
	var a := Arma.new()
	a.id = "l1a1"
	a.nombre = "L1A1"
	a.capacidad = 20
	a.cadencia = 0.13
	a.retroceso = Vector2(0.0075, 0.023)
	a.abertura = 0.030
	a.segundos_recarga = 2.05
	a.segundos_recarga_vacia = 2.68
	a.anima_cambio = true
	a.segundos_guardar = 0.37
	a.segundos_sacar = 1.2
	a.segundos_golpe = 0.68
	a.boca = Vector3(0, 0.0815, 0.817)
	a.expulsion = Vector3(-0.022, 0.094, 0.15)
	a.alza = Vector3(0, 0.1328, -0.0594)
	a.punto_mira = Vector3(0, 0.1328, 0.4882)
	a.distancia_ojo = 0.11
	a.campo_apuntando = 40.0
	a.cartuchos = a.capacidad
	return a


## El fusil de la misión: el modelo animado del L1A1, que por fuera es casi igual, con la ráfaga del FAL argentino.
static func fal_de_combate() -> Arma:
	var a := l1a1()
	a.nombre = "FAL"
	a.modos = [Modo.TIRO_A_TIRO, Modo.RAFAGA]
	a.cadencia = 60.0 / 650.0
	a.fogonazo = 1.5
	# Mira por encima del aro de atrás: si no, el aro tapa justo al que se apunta
	a.alza.y += 0.017
	a.punto_mira.y += 0.003
	a.distancia_ojo = 0.16
	a.campo_apuntando = 36.0
	return a


## La ametralladora de cinta, apoyada en su bípode. Los brazos son los del FAL; la cinta la pone un compañero.
static func mag() -> Arma:
	var a := Arma.new()
	a.id = "mag"
	a.huesos = "l1a1"
	a.nombre = "MAG"
	a.capacidad = 100
	a.cadencia = 0.085
	a.modos = [Modo.RAFAGA]
	a.modo = Modo.RAFAGA
	a.retroceso = Vector2(0.0028, 0.0042)
	a.abertura = 0.016
	a.fogonazo = 2.0
	a.boca = Vector3(0, 0.092, 0.908)
	a.expulsion = Vector3(-0.004, 0.036, 0.16)
	a.alza = Vector3(0, 0.176, -0.034)
	a.punto_mira = Vector3(0, 0.171, 0.793)
	a.distancia_ojo = 0.24
	a.campo_apuntando = 42.0
	a.cartuchos = a.capacidad
	return a


func cambiar_modo() -> void:
	modo = modos[(modos.find(modo) + 1) % modos.size()]


func nombre_del_modo() -> String:
	return "Ráfaga" if modo == Modo.RAFAGA else "Tiro a tiro"
