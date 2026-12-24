class_name Personaje
extends Interactuable
## Alguien con quien se habla apretando E. Mientras no está habilitado, no aparece el cartel.

signal hablado(personaje: Personaje)

@export var nombre := ""
## Primera línea de su charla en la tabla de diálogos.
@export var charla := ""
@export var habilitado := false


func texto() -> String:
	return "Hablar con %s" % nombre.to_lower() if habilitado else ""


func usar() -> void:
	if habilitado:
		hablado.emit(self)
