extends Area3D

@onready var tienda_ui: TiendaUI = get_tree().current_scene.find_child("TiendaUI", true, false) as TiendaUI

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.name == "Jugador" and tienda_ui:
		tienda_ui.jugador_en_zona_fisica = true

func _on_body_exited(body: Node3D) -> void:
	if body.name == "Jugador" and tienda_ui:
		tienda_ui.jugador_en_zona_fisica = false
		if not GameManager.tienda_remota_desbloqueada and tienda_ui.visible:
			tienda_ui.cerrar_tienda()