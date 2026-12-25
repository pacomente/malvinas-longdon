class_name Arma
extends RefCounted
## Datos de un arma y su cargador. Las posiciones son del modelo: el caño apunta a +Z y el origen es la empuñadura.

enum Modo { TIRO_A_TIRO, RAFAGA }

var id: String
var nombre: String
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
	a.alza = Vector3(0, 0.0885, -0.046)
	a.punto_mira = Vector3(0, 0.0878, 0.128)
	a.distancia_ojo = 0.50
	a.campo_apuntando = 48.0
	a.cartuchos = a.capacidad
	return a


func cambiar_modo() -> void:
	modo = modos[(modos.find(modo) + 1) % modos.size()]


func nombre_del_modo() -> String:
	return "Ráfaga" if modo == Modo.RAFAGA else "Tiro a tiro"
