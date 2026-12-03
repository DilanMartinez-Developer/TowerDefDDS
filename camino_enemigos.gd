extends Path3D

@export var escena_enemigo: PackedScene = preload("res://enemigo.tscn")

func _ready() -> void:
	GameManager.oleadas_simultaneas_cambiadas.emit(
		GameManager.oleadas_activas,
		GameManager.max_oleadas_simultaneas,
		GameManager.ultima_oleada_lanzada
	)

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.esta_game_over or GameManager.esta_pausado:
		return
	if event.is_action_pressed("lanzar_oleada"):
		intentar_lanzar_oleada()

func intentar_lanzar_oleada() -> void:
	if GameManager.oleadas_activas >= GameManager.max_oleadas_simultaneas:
		var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Máximo de oleadas simultáneas (" + str(GameManager.max_oleadas_simultaneas) + ") alcanzado", Color(1.0, 0.55, 0.3))
		return
		
	GameManager.ultima_oleada_lanzada += 1
	GameManager.oleadas_activas += 1
	var num_oleada: int = GameManager.ultima_oleada_lanzada
	GameManager.oleada_actual = num_oleada
	GameManager.registrar_oleada_alcanzada(num_oleada)
	
	emitir_estado_oleadas()
	iniciar_spawner_de_oleada(num_oleada)

func emitir_estado_oleadas() -> void:
	var estado: String = "En combate (" + str(GameManager.oleadas_activas) + "/" + str(GameManager.max_oleadas_simultaneas) + ")" if GameManager.oleadas_activas > 0 else "En espera [G]"
	GameManager.oleada_cambiada.emit(GameManager.ultima_oleada_lanzada, estado)
	GameManager.oleadas_simultaneas_cambiadas.emit(
		GameManager.oleadas_activas,
		GameManager.max_oleadas_simultaneas,
		GameManager.ultima_oleada_lanzada
	)

func conectar_tracking_enemigo(enemigo_nodo: Node, estado: Dictionary, timer_oleada: Timer) -> void:
	if enemigo_nodo.has_signal("enemigo_dividido"):
		enemigo_nodo.enemigo_dividido.connect(func(hijos: Array[Node]):
			for hijo: Node in hijos:
				if is_instance_valid(hijo):
					estado["vivos"] = int(estado["vivos"]) + 1
					conectar_tracking_enemigo(hijo, estado, timer_oleada)
		)
	enemigo_nodo.tree_exited.connect(func():
		estado["vivos"] = int(estado["vivos"]) - 1
		if int(estado["restantes"]) <= 0 and int(estado["vivos"]) <= 0:
			if is_instance_valid(timer_oleada):
				timer_oleada.queue_free()
			finalizar_una_oleada(int(estado["num_oleada"]))
	)

func iniciar_spawner_de_oleada(num_oleada: int) -> void:
	var es_oleada_boss: bool = (num_oleada % 5 == 0)
	var estado: Dictionary = {
		"num_oleada": num_oleada,
		"restantes": 6 + (num_oleada * 3) + GameManager.enemigos_extra_por_oleada,
		"vivos": 0,
		"adelantados": 0,
		"dorados": 0,
		"boss_pendiente": es_oleada_boss
	}
	
	var timer_oleada := Timer.new()
	timer_oleada.wait_time = max(0.7, 2.0 - (num_oleada * 0.15))
	add_child(timer_oleada)
	
	timer_oleada.timeout.connect(func():
		if GameManager.esta_game_over:
			timer_oleada.stop()
			return
		if GameManager.esta_pausado:
			return
			
		if int(estado["restantes"]) > 0:
			estado["restantes"] = int(estado["restantes"]) - 1
			estado["vivos"] = int(estado["vivos"]) + 1
			
			var nuevo_enemigo := escena_enemigo.instantiate()
			add_child(nuevo_enemigo)
			
			if int(estado["restantes"]) == 0 and bool(estado["boss_pendiente"]):
				estado["boss_pendiente"] = false
				nuevo_enemigo.configurar_tipo("dorado", num_oleada, true)
			else:
				var tipo_elegido: String = elegir_tipo_enemigo(num_oleada, estado)
				nuevo_enemigo.configurar_tipo(tipo_elegido, num_oleada, false)
			
			conectar_tracking_enemigo(nuevo_enemigo, estado, timer_oleada)
		else:
			timer_oleada.stop()
	)
	
	timer_oleada.start()
	timer_oleada.timeout.emit()

func finalizar_una_oleada(num_oleada_completada: int) -> void:
	GameManager.oleadas_activas = max(0, GameManager.oleadas_activas - 1)
	emitir_estado_oleadas()
	
	if not GameManager.esta_game_over:
		GameManager.otorgar_puntos_ola_por_oleada(num_oleada_completada)
	
	if GameManager.modo_sin_descanso and not GameManager.esta_game_over:
		intentar_lanzar_oleada()

func elegir_tipo_enemigo(num_oleada: int, estado: Dictionary) -> String:
	var suerte: float = randf()
	
	if suerte < 0.05 and int(estado["dorados"]) < 1:
		estado["dorados"] = int(estado["dorados"]) + 1
		return "dorado"
		
	if num_oleada == 1:
		if suerte < 0.17 and int(estado["adelantados"]) < 2:
			estado["adelantados"] = int(estado["adelantados"]) + 1
			return "corredor"
		return "basico"
		
	elif num_oleada == 2:
		if suerte < 0.17 and int(estado["adelantados"]) < 1:
			estado["adelantados"] = int(estado["adelantados"]) + 1
			return "tanque"
		elif suerte < 0.45:
			return "corredor"
		return "basico"
		
	elif num_oleada < 8:
		if suerte < 0.25:
			return "tanque"
		elif suerte < 0.60:
			return "corredor"
		return "basico"
		
	else:
		if suerte < 0.14:
			return "medico"
		elif suerte < 0.30:
			return "blindado"
		elif suerte < 0.44:
			return "divisor"
		elif suerte < 0.62:
			return "tanque"
		elif suerte < 0.84:
			return "corredor"
		return "basico"
