extends CanvasLayer

@onready var texto_oro: Label = $TextoOro
@onready var texto_vida: Label = $TextoVida
@onready var texto_oleada: Label = $TextoOleada
@onready var panel_game_over: Panel = $PanelGameOver
@onready var boton_reiniciar: Button = $PanelGameOver/BotonReiniciar
@onready var panel_pausa: Panel = $PanelPausa
@onready var boton_reanudar: Button = $PanelPausa/BotonReanudar
@onready var boton_salir: Button = $PanelPausa/BotonSalir

var panel_boss: PanelContainer
var label_nombre_boss: Label
var barra_boss: ProgressBar
var label_vida_boss: Label
var panel_recompensa_boss: Panel
var panel_mejora_torreta: PanelContainer
var torreta_inspeccionada: Node3D = null
var label_prompt_torreta: Label
var label_interaccion_activa: Label

var flash_danio_base: ColorRect
var vida_anterior: int = 100

var tabla_estadisticas_pausa: GridContainer
var boton_tablet_hud: Button
var label_aviso_rapido: Label
var tween_aviso: Tween
var label_perf_monitor: Label

func _ready() -> void:
	panel_game_over.visible = false
	panel_pausa.visible = false
	
	construir_ui_boss()
	construir_tabla_pausa()
	construir_boton_tablet_hud()
	construir_ui_mejora_torreta()
	construir_ui_interaccion_activa()
	
	construir_aviso_rapido()
	construir_monitor_rendimiento()
	
	GameManager.oleadas_simultaneas_cambiadas.connect(func(_a: int, _m: int, _u: int):
		_actualizar_oleada(GameManager.ultima_oleada_lanzada, "")
	)

	vida_anterior = GameManager.vida_base
	flash_danio_base = ColorRect.new()
	flash_danio_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_danio_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_danio_base.color = Color(0.95, 0.1, 0.1, 0.0)
	add_child(flash_danio_base)

	GameManager.torreta_inspeccion_solicitada.connect(_on_torreta_inspeccion_solicitada)
	GameManager.oro_cambiado.connect(_actualizar_oro)
	GameManager.torretas_cambiadas.connect(func(): _actualizar_oro(GameManager.oro))
	GameManager.seleccion_torreta_cambiada.connect(func(_t: String): _actualizar_oro(GameManager.oro))
	GameManager.arma_equipada_cambiada.connect(func(_t: String): _actualizar_oro(GameManager.oro))
	GameManager.armas_cambiadas.connect(func(): _actualizar_oro(GameManager.oro))
	GameManager.vida_base_cambiada.connect(_actualizar_vida)
	GameManager.oleada_cambiada.connect(_actualizar_oleada)
	GameManager.puntos_ola_cambiados.connect(func(total_olas: float, ganadas: float):
		mostrar_aviso_rapido("+%.2f Olas ganadas (Total: %.2f Olas)" % [ganadas, total_olas], Color(0.35, 0.92, 1.0))
	)
	GameManager.juego_terminado.connect(_mostrar_game_over)
	GameManager.pausa_cambiada.connect(_on_pausa_cambiada)
	
	GameManager.boss_aparecido.connect(_on_boss_aparecido)
	GameManager.boss_vida_cambiada.connect(_on_boss_vida_cambiada)
	GameManager.boss_finalizado.connect(_on_boss_finalizado)
	GameManager.recompensa_boss_solicitada.connect(_on_recompensa_boss_solicitada)

	boton_reiniciar.pressed.connect(_on_reiniciar_pressed)
	boton_reanudar.pressed.connect(GameManager.reanudar_juego)
	boton_salir.pressed.connect(GameManager.salir_del_juego)

	_actualizar_oro(GameManager.oro)
	_actualizar_vida(GameManager.vida_base)
	_actualizar_oleada(GameManager.oleada_actual, "En espera [G]")

func construir_boton_tablet_hud() -> void:
	boton_tablet_hud = Button.new()
	boton_tablet_hud.text = "📱 Tablet [TAB]"
	boton_tablet_hud.focus_mode = Control.FOCUS_NONE
	boton_tablet_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	boton_tablet_hud.offset_left = -175
	boton_tablet_hud.offset_right = -18
	boton_tablet_hud.offset_top = 18
	boton_tablet_hud.offset_bottom = 52
	boton_tablet_hud.pressed.connect(func():
		var jugador: Node = get_tree().current_scene.find_child("Jugador", true, false)
		if jugador and jugador.has_method("alternar_tablet_mano"):
			jugador.alternar_tablet_mano()
	)
	add_child(boton_tablet_hud)

func construir_tabla_pausa() -> void:
	var contenedor_pausa := PanelContainer.new()
	contenedor_pausa.set_anchors_preset(Control.PRESET_CENTER)
	contenedor_pausa.offset_left = -460
	contenedor_pausa.offset_right = 460
	contenedor_pausa.offset_top = -180
	contenedor_pausa.offset_bottom = 175
	panel_pausa.add_child(contenedor_pausa)
	
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 18)
	margen.add_theme_constant_override("margin_right", 18)
	margen.add_theme_constant_override("margin_top", 14)
	margen.add_theme_constant_override("margin_bottom", 14)
	contenedor_pausa.add_child(margen)
	
	var hbox_principal := HBoxContainer.new()
	hbox_principal.add_theme_constant_override("separation", 24)
	margen.add_child(hbox_principal)
	
	# --- COLUMNA IZQUIERDA: ESTADÍSTICAS ---
	var vbox_stats := VBoxContainer.new()
	vbox_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_stats.add_theme_constant_override("separation", 10)
	hbox_principal.add_child(vbox_stats)
	
	var titulo_stats := Label.new()
	titulo_stats.text = "ESTADÍSTICAS DE DEFENSA Y ARMAS"
	titulo_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_stats.add_theme_font_size_override("font_size", 17)
	titulo_stats.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox_stats.add_child(titulo_stats)
	
	var scroll_stats := ScrollContainer.new()
	scroll_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox_stats.add_child(scroll_stats)
	
	tabla_estadisticas_pausa = GridContainer.new()
	tabla_estadisticas_pausa.columns = 4
	tabla_estadisticas_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabla_estadisticas_pausa.add_theme_constant_override("h_separation", 18)
	tabla_estadisticas_pausa.add_theme_constant_override("v_separation", 6)
	scroll_stats.add_child(tabla_estadisticas_pausa)
	
	hbox_principal.add_child(VSeparator.new())
	
	# --- COLUMNA DERECHA: AJUSTES DE PARTIDA ---
	var vbox_ajustes := VBoxContainer.new()
	vbox_ajustes.custom_minimum_size = Vector2(310, 0)
	vbox_ajustes.add_theme_constant_override("separation", 12)
	hbox_principal.add_child(vbox_ajustes)
	
	var titulo_aj := Label.new()
	titulo_aj.text = "AJUSTES DE PARTIDA"
	titulo_aj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_aj.add_theme_font_size_override("font_size", 17)
	titulo_aj.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vbox_ajustes.add_child(titulo_aj)
	
	# Slider Sensibilidad
	var lbl_sens := Label.new()
	lbl_sens.text = "Sensibilidad Ratón: " + ("%.4f" % GameManager.sensibilidad_raton)
	vbox_ajustes.add_child(lbl_sens)
	
	var slider_sens := HSlider.new()
	slider_sens.min_value = 0.0005
	slider_sens.max_value = 0.0060
	slider_sens.step = 0.0001
	slider_sens.value = GameManager.sensibilidad_raton
	slider_sens.value_changed.connect(func(val: float):
		GameManager.establecer_sensibilidad_raton(val)
		lbl_sens.text = "Sensibilidad Ratón: " + ("%.4f" % val)
	)
	vbox_ajustes.add_child(slider_sens)
	
	# Slider FOV
	var lbl_fov := Label.new()
	lbl_fov.text = "Campo de Visión (FOV): " + str(roundi(GameManager.fov_camara)) + "°"
	vbox_ajustes.add_child(lbl_fov)
	
	var slider_fov := HSlider.new()
	slider_fov.min_value = 65.0
	slider_fov.max_value = 105.0
	slider_fov.step = 1.0
	slider_fov.value = GameManager.fov_camara
	slider_fov.value_changed.connect(func(val: float):
		GameManager.establecer_fov_camara(val)
		lbl_fov.text = "Campo de Visión (FOV): " + str(roundi(val)) + "°"
	)
	vbox_ajustes.add_child(slider_fov)
	
	# Velocidad de Simulación (1x / 2x)
	var hbox_vel := HBoxContainer.new()
	hbox_vel.add_theme_constant_override("separation", 8)
	vbox_ajustes.add_child(hbox_vel)
	
	var lbl_vel := Label.new()
	lbl_vel.text = "Velocidad:"
	lbl_vel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_vel.add_child(lbl_vel)
	
	var btn_1x := Button.new()
	btn_1x.text = "1x Normal"
	var btn_2x := Button.new()
	btn_2x.text = "2x Rápido"
	
	var actualizar_btns_vel := func():
		btn_1x.disabled = is_equal_approx(GameManager.velocidad_simulacion, 1.0)
		btn_2x.disabled = is_equal_approx(GameManager.velocidad_simulacion, 2.0)
	actualizar_btns_vel.call()
	
	btn_1x.pressed.connect(func():
		GameManager.establecer_velocidad_simulacion(1.0)
		actualizar_btns_vel.call()
	)
	btn_2x.pressed.connect(func():
		GameManager.establecer_velocidad_simulacion(2.0)
		actualizar_btns_vel.call()
	)
	hbox_vel.add_child(btn_1x)
	hbox_vel.add_child(btn_2x)
	
	vbox_ajustes.add_child(HSeparator.new())
	
	# Toggles de números flotantes
	var chk_danio := CheckBox.new()
	chk_danio.text = "Mostrar números de daño"
	chk_danio.button_pressed = GameManager.mostrar_numeros_danio
	chk_danio.toggled.connect(func(activo: bool):
		GameManager.mostrar_numeros_danio = activo
	)
	vbox_ajustes.add_child(chk_danio)
	
	var chk_veneno := CheckBox.new()
	chk_veneno.text = "Mostrar ticks de veneno"
	chk_veneno.button_pressed = GameManager.mostrar_numeros_veneno
	chk_veneno.toggled.connect(func(activo: bool):
		GameManager.mostrar_numeros_veneno = activo
	)
	vbox_ajustes.add_child(chk_veneno)

	var btn_stress := Button.new()
	btn_stress.text = "⚡ Stress Test: Oleada 25 (+4500 Oro)"
	btn_stress.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	btn_stress.pressed.connect(func():
		GameManager.ultima_oleada_lanzada = max(24, GameManager.ultima_oleada_lanzada)
		GameManager.oleada_actual = GameManager.ultima_oleada_lanzada
		GameManager.ganar_oro(4500)
		for t_id: String in GameManager.TORRETAS.keys():
			GameManager.desbloquear_torreta(t_id)
		if label_perf_monitor:
			label_perf_monitor.visible = true
		GameManager.reanudar_juego()
		var camino: Node = get_tree().current_scene.find_child("CaminoEnemigos", true, false)
		if camino and camino.has_method("intentar_lanzar_oleada"):
			camino.intentar_lanzar_oleada()
	)
	vbox_ajustes.add_child(btn_stress)
	var btn_menu_pausa := Button.new()
	btn_menu_pausa.text = "← Volver al Menú Principal"
	btn_menu_pausa.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	btn_menu_pausa.pressed.connect(func():
		GameManager.esta_pausado = false
		Engine.time_scale = 1.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://menu_principal.tscn")
	)
	vbox_ajustes.add_child(btn_menu_pausa)





func construir_monitor_rendimiento() -> void:
	label_perf_monitor = Label.new()
	label_perf_monitor.visible = false
	label_perf_monitor.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label_perf_monitor.offset_left = 18
	label_perf_monitor.offset_top = 115
	label_perf_monitor.add_theme_font_size_override("font_size", 14)
	label_perf_monitor.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55))
	add_child(label_perf_monitor)

func actualizar_tabla_pausa() -> void:
	if not tabla_estadisticas_pausa:
		return
		
	for hijo in tabla_estadisticas_pausa.get_children():
		hijo.queue_free()
		
	var cabeceras: Array[String] = ["Unidad / Arma", "Cant.", "Daño Total", "DPS Est."]
	for col: String in cabeceras:
		var lbl := Label.new()
		lbl.text = col
		lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if col != "Unidad / Arma":
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tabla_estadisticas_pausa.add_child(lbl)
		
	var total_torretas: int = 0
	var total_danio: int = 0
	var total_dps: float = 0.0
	
	for tipo: String in GameManager.TORRETAS.keys():
		var stats: Dictionary = GameManager.obtener_estadisticas_torreta(tipo)
		var cant: int = int(stats["cantidad"])
		var danio: int = int(stats["danio_total"])
		var dps: float = float(stats["dps_estimado"])
		
		if not (tipo in GameManager.torretas_desbloqueadas) and cant == 0 and danio == 0:
			continue
			
		total_torretas += cant
		total_danio += danio
		total_dps += dps
		
		var nombre: String = String(GameManager.TORRETAS[tipo]["nombre"])
		agregar_fila_tabla(nombre, str(cant), str(danio), "%.1f" % dps, Color.WHITE)
		
	for id_arma: String in GameManager.armas_desbloqueadas:
		var stats_a: Dictionary = GameManager.obtener_estadisticas_arma(id_arma)
		var danio_a: int = int(stats_a["danio_total"])
		var dps_a: float = float(stats_a["dps_estimado"])
		var es_eq: bool = (GameManager.arma_equipada == id_arma)
		
		total_danio += danio_a
		if es_eq:
			total_dps += dps_a
			
		var nombre_a: String = String(GameManager.ARMAS[id_arma]["nombre"])
		agregar_fila_tabla(nombre_a, "1" if es_eq else "-", str(danio_a), "%.1f" % dps_a, Color(0.55, 0.88, 1.0))
		
	agregar_fila_tabla("TOTAL", str(total_torretas), str(total_danio), "%.1f" % total_dps, Color(0.4, 1.0, 0.5))
	agregar_fila_tabla(
		"RÉCORD RUN: Ol." + str(GameManager.record_oleada_maxima),
		"Bajas:" + str(GameManager.record_enemigos_run),
		"Daño:" + str(GameManager.record_danio_run),
		"Jefes:" + str(GameManager.record_jefes_run),
		Color(1.0, 0.85, 0.25)
	)

func agregar_fila_tabla(col1: String, col2: String, col3: String, col4: String, color: Color) -> void:
	var valores: Array[String] = [col1, col2, col3, col4]
	for i in range(4):
		var lbl := Label.new()
		lbl.text = valores[i]
		lbl.add_theme_color_override("font_color", color)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i > 0:
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tabla_estadisticas_pausa.add_child(lbl)

func construir_ui_boss() -> void:
	panel_boss = PanelContainer.new()
	panel_boss.visible = false
	panel_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel_boss.offset_left = -260
	panel_boss.offset_right = 260
	panel_boss.offset_top = 18
	panel_boss.offset_bottom = 85
	add_child(panel_boss)
	
	var vb_boss := VBoxContainer.new()
	panel_boss.add_child(vb_boss)
	
	label_nombre_boss = Label.new()
	label_nombre_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_nombre_boss.add_theme_font_size_override("font_size", 18)
	label_nombre_boss.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	vb_boss.add_child(label_nombre_boss)
	
	barra_boss = ProgressBar.new()
	barra_boss.custom_minimum_size = Vector2(500, 26)
	barra_boss.show_percentage = false
	vb_boss.add_child(barra_boss)
	
	label_vida_boss = Label.new()
	label_vida_boss.set_anchors_preset(Control.PRESET_FULL_RECT)
	label_vida_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_vida_boss.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barra_boss.add_child(label_vida_boss)
	
	panel_recompensa_boss = Panel.new()
	panel_recompensa_boss.visible = false
	panel_recompensa_boss.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_recompensa_boss.self_modulate = Color(0.05, 0.05, 0.08, 0.88)
	add_child(panel_recompensa_boss)
	
	move_child(panel_recompensa_boss, panel_pausa.get_index())

func _on_boss_aparecido(nombre: String, vida_act: int, vida_max: int) -> void:
	panel_boss.visible = true
	label_nombre_boss.text = nombre
	_on_boss_vida_cambiada(vida_act, vida_max)

func _on_boss_vida_cambiada(vida_act: int, vida_max: int) -> void:
	if barra_boss and label_vida_boss:
		barra_boss.max_value = vida_max
		barra_boss.value = vida_act
		label_vida_boss.text = str(vida_act) + " / " + str(vida_max)

func _on_boss_finalizado() -> void:
	if panel_boss:
		panel_boss.visible = false

func _on_recompensa_boss_solicitada(opciones: Array[Dictionary]) -> void:
	for hijo in panel_recompensa_boss.get_children():
		hijo.queue_free()
		
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_recompensa_boss.add_child(centro)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	centro.add_child(vbox)
	
	var titulo := Label.new()
	titulo.text = "¡JEFE DERROTADO! Elige 1 recompensa para desbloquear:"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	vbox.add_child(titulo)
	
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 25)
	vbox.add_child(hbox)
	
	for item: Dictionary in opciones:
		var categoria: String = String(item.get("categoria", "torreta"))
		var id_item: String = String(item.get("id", ""))
		
		if categoria == "arma" and GameManager.ARMAS.has(id_item):
			var info_a: Dictionary = GameManager.ARMAS[id_item]
			var stats_a: Dictionary = GameManager.obtener_estadisticas_arma(id_item)
			var perd: int = int(stats_a["perdigones"])
			var txt_danio: String = str(stats_a["danio_proyectil"]) + (" x" + str(perd) if perd > 1 else "")
			var tecla_num: int = GameManager.ORDEN_ARMAS.find(id_item) + 1
			
			var btn_a := Button.new()
			btn_a.custom_minimum_size = Vector2(280, 145)
			btn_a.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
			btn_a.text = (
				"[ARMA PERSONAL - Tecla " + str(tecla_num) + "]\n" +
				String(info_a["nombre"]) + "\n\n" +
				"Daño: " + txt_danio + "  |  Cadencia: " + ("%.2f/s" % float(stats_a["disparos_seg"]))
			)
			btn_a.pressed.connect(func():
				GameManager.desbloquear_arma(id_item)
				cerrar_panel_recompensa_boss()
			)
			hbox.add_child(btn_a)
		
		elif categoria == "reliquia" and GameManager.RELIQUIAS_BOSS.has(id_item):
			var info_rel: Dictionary = GameManager.RELIQUIAS_BOSS[id_item]
			var btn_rel := Button.new()
			btn_rel.custom_minimum_size = Vector2(280, 155)
			btn_rel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
			btn_rel.text = (
				"[RELIQUIA PERMANENTE]\n" +
				String(info_rel["nombre"]) + "\n\n" +
				String(info_rel["desc"])
			)
			btn_rel.pressed.connect(func():
				GameManager.aplicar_reliquia_boss(id_item)
				cerrar_panel_recompensa_boss()
			)
			hbox.add_child(btn_rel)

		elif GameManager.TORRETAS.has(id_item):
			var info_t: Dictionary = GameManager.TORRETAS[id_item]
			var btn_t := Button.new()
			btn_t.custom_minimum_size = Vector2(260, 145)
			btn_t.text = (
				"[TORRETA]\n" +
				String(info_t["nombre"]) + "\n\n" +
				"Coste Base: " + str(info_t["coste_base"]) + " Oro"
			)
			btn_t.pressed.connect(func():
				GameManager.desbloquear_torreta(id_item)
				cerrar_panel_recompensa_boss()
			)
			hbox.add_child(btn_t)

		
		
	panel_recompensa_boss.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func cerrar_panel_recompensa_boss() -> void:
	panel_recompensa_boss.visible = false
	if not GameManager.esta_pausado and not GameManager.esta_game_over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_pausa_cambiada(pausado: bool) -> void:
	panel_pausa.visible = pausado
	if pausado:
		actualizar_tabla_pausa()

func _actualizar_oro(nuevo_oro: int) -> void:
	var tipo: String = GameManager.torreta_seleccionada
	if tipo != "" and GameManager.TORRETAS.has(tipo):
		var nombre: String = String(GameManager.TORRETAS[tipo]["nombre"])
		var coste: int = GameManager.obtener_coste_torreta(tipo)
		var actuales: int = GameManager.obtener_cantidad_construida(tipo)
		var limite: int = GameManager.obtener_limite_torreta(tipo)
		var estado_cupo: String = str(actuales) + "/" + str(limite)
		var texto_coste: String = (str(coste) + " Oro") if actuales < limite else "MÁX"
		texto_oro.text = "Oro: " + str(nuevo_oro) + " | Construir: " + nombre + " [" + estado_cupo + "] (" + texto_coste + ") [Clic Der / Q] Cancelar"
	else:
		var id_arma: String = GameManager.arma_equipada
		var nombre_arma: String = String(GameManager.ARMAS[id_arma]["nombre"]) if GameManager.ARMAS.has(id_arma) else "Arma"
		texto_oro.text = "Oro: " + str(nuevo_oro) + " | Arma: " + nombre_arma + " [1-4] | Torretas [Mantén E]"

func _actualizar_vida(nueva_vida: int) -> void:
	texto_vida.text = "Base: " + str(nueva_vida) + " HP"
	if nueva_vida < vida_anterior and flash_danio_base:
		flash_danio_base.color.a = 0.32
		var tw: Tween = flash_danio_base.create_tween()
		tw.tween_property(flash_danio_base, "color:a", 0.0, 0.35)
	vida_anterior = nueva_vida

func _actualizar_oleada(numero: int, _estado: String) -> void:
	var activas: int = GameManager.oleadas_activas
	var max_sim: int = GameManager.max_oleadas_simultaneas
	var num_mostrado: int = max(1, numero)
	var estado_g: String = "[G] Listo para lanzar" if activas < max_sim else "Límite simultáneo"
	texto_oleada.text = "Oleada #" + str(num_mostrado) + " | Activas: " + str(activas) + "/" + str(max_sim) + " | " + estado_g

func _mostrar_game_over() -> void:
	panel_game_over.visible = true
	if panel_recompensa_boss:
		panel_recompensa_boss.visible = false
		
	var lbl_resumen_go: Label = panel_game_over.get_node_or_null("ResumenRun") as Label
	if not lbl_resumen_go:
		lbl_resumen_go = Label.new()
		lbl_resumen_go.name = "ResumenRun"
		lbl_resumen_go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_resumen_go.set_anchors_preset(Control.PRESET_CENTER)
		lbl_resumen_go.offset_left = -280
		lbl_resumen_go.offset_right = 280
		lbl_resumen_go.offset_top = -120
		lbl_resumen_go.offset_bottom = -30
		lbl_resumen_go.add_theme_font_size_override("font_size", 18)
		lbl_resumen_go.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
		panel_game_over.add_child(lbl_resumen_go)
		
	lbl_resumen_go.text = (
		"Oleada: #" + str(GameManager.ultima_oleada_lanzada) +
		" (Récord: #" + str(GameManager.record_oleada_maxima) + ")" +
		"  |  Jefes: " + str(GameManager.jefes_derrotados_run) + "\n" +
		"Olas Ganadas en Run: +%.2f Olas  (Banco Total: %.2f Olas)" % [GameManager.puntos_ola_ganados_run, GameManager.puntos_ola]
	)
	
	if not panel_game_over.get_node_or_null("BotonMenuPrincipalGO"):
		var btn_menu_go := Button.new()
		btn_menu_go.name = "BotonMenuPrincipalGO"
		btn_menu_go.text = "Ir al Árbol de Mejoras (Menú Principal)"
		btn_menu_go.set_anchors_preset(Control.PRESET_CENTER)
		btn_menu_go.offset_left = -180
		btn_menu_go.offset_right = 180
		btn_menu_go.offset_top = 85
		btn_menu_go.offset_bottom = 130
		btn_menu_go.pressed.connect(func():
			get_tree().paused = false
			GameManager.esta_game_over = false
			GameManager.esta_pausado = false
			Engine.time_scale = 1.0
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://menu_principal.tscn")
		)
		panel_game_over.add_child(btn_menu_go)
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _on_reiniciar_pressed() -> void:
	get_tree().paused = false
	GameManager.reiniciar_partida()
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if panel_mejora_torreta and panel_mejora_torreta.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
			if label_perf_monitor:
				label_perf_monitor.visible = not label_perf_monitor.visible
			get_viewport().set_input_as_handled()
			return

func _process(_delta: float) -> void:
	if label_perf_monitor and label_perf_monitor.visible:
		var fps: int = roundi(Engine.get_frames_per_second())
		var cant_enemigos: int = get_tree().get_nodes_in_group("enemigos").size()
		var cant_torretas: int = get_tree().get_nodes_in_group("torretas_construidas").size()
		label_perf_monitor.text = (
			"FPS: " + str(fps) +
			" | Enemigos: " + str(cant_enemigos) +
			" | Torretas: " + str(cant_torretas) +
			" | Pool Balas: " + str(GameManager.pool_balas.size()) +
			" | VFX: " + str(GameManager.vfx_activos) + "/" + str(GameManager.MAX_VFX_ACTIVOS)
		)
	if not label_prompt_torreta:
		return
	if GameManager.esta_pausado or GameManager.esta_game_over or (panel_mejora_torreta and panel_mejora_torreta.visible):
		label_prompt_torreta.visible = false
		return
	var jugador: Node = get_tree().current_scene.find_child("Jugador", true, false)
	if jugador and jugador.has_method("obtener_torreta_mirada"):
		var t: Node3D = jugador.obtener_torreta_mirada()
		label_prompt_torreta.visible = is_instance_valid(t)
	else:
		label_prompt_torreta.visible = false

	actualizar_ui_interaccion_activa()

func construir_ui_mejora_torreta() -> void:
	label_prompt_torreta = Label.new()
	label_prompt_torreta.text = "[F] Mejorar / Evolucionar Torreta"
	label_prompt_torreta.visible = false
	label_prompt_torreta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_prompt_torreta.set_anchors_preset(Control.PRESET_CENTER)
	label_prompt_torreta.offset_left = -180
	label_prompt_torreta.offset_right = 180
	label_prompt_torreta.offset_top = 38
	label_prompt_torreta.offset_bottom = 68
	label_prompt_torreta.add_theme_font_size_override("font_size", 17)
	label_prompt_torreta.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	add_child(label_prompt_torreta)

	panel_mejora_torreta = PanelContainer.new()
	panel_mejora_torreta.visible = false
	panel_mejora_torreta.set_anchors_preset(Control.PRESET_CENTER)
	panel_mejora_torreta.offset_left = -360
	panel_mejora_torreta.offset_right = 360
	panel_mejora_torreta.offset_top = -275
	panel_mejora_torreta.offset_bottom = 275
	add_child(panel_mejora_torreta)
	move_child(panel_mejora_torreta, panel_pausa.get_index())

func _on_torreta_inspeccion_solicitada(torreta: Node3D) -> void:
	if not is_instance_valid(torreta):
		return
	torreta_inspeccionada = torreta
	actualizar_ui_mejora_torreta()
	panel_mejora_torreta.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func cerrar_panel_mejora_torreta() -> void:
	panel_mejora_torreta.visible = false
	torreta_inspeccionada = null
	if not GameManager.esta_pausado and not GameManager.esta_game_over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func actualizar_ui_mejora_torreta() -> void:
	if not is_instance_valid(torreta_inspeccionada):
		cerrar_panel_mejora_torreta()
		return
		
	for hijo in panel_mejora_torreta.get_children():
		hijo.queue_free()
		
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 20)
	margen.add_theme_constant_override("margin_right", 20)
	margen.add_theme_constant_override("margin_top", 16)
	margen.add_theme_constant_override("margin_bottom", 16)
	panel_mejora_torreta.add_child(margen)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)
	
	var header := HBoxContainer.new()
	vbox.add_child(header)
	
	var tipo: String = String(torreta_inspeccionada.tipo_torreta)
	var nombre_t: String = torreta_inspeccionada.nombre_personalizado if torreta_inspeccionada.nombre_personalizado != "" else String(GameManager.TORRETAS[tipo]["nombre"])
	var esp_badge: String = ""
	match torreta_inspeccionada.especializacion:
		"piercing": esp_badge = " [PERFORANTE]"
		"veneno": esp_badge = " [VENENO]"
		"cadena": esp_badge = " [CADENA]"
		
	var lbl_tit := Label.new()
	lbl_tit.text = nombre_t + esp_badge + "  (Oro: " + str(GameManager.oro) + ")"
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.add_theme_font_size_override("font_size", 21)
	lbl_tit.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	header.add_child(lbl_tit)
	
	var btn_cerrar := Button.new()
	btn_cerrar.text = "Cerrar [F]"
	btn_cerrar.pressed.connect(cerrar_panel_mejora_torreta)
	header.add_child(btn_cerrar)
	
	# --- ESTADÍSTICAS ACTUALES + RENDIMIENTO INDIVIDUAL ---
	var disp_s: float = 1.0 / torreta_inspeccionada.obtener_intervalo_actual()
	var lbl_stats := Label.new()
	lbl_stats.text = (
		"Daño/Bala: " + str(torreta_inspeccionada.obtener_danio_actual()) +
		(" (x" + str(torreta_inspeccionada.cantidad_canones) + ")" if torreta_inspeccionada.cantidad_canones > 1 else "") +
		"  |  Cadencia: " + ("%.2f/s" % disp_s) +
		"  |  Alcance: " + ("%.1fm" % torreta_inspeccionada.obtener_alcance_actual())
	)
	lbl_stats.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	vbox.add_child(lbl_stats)
	
	var lbl_historial := Label.new()
	lbl_historial.text = (
		"Daño infligido por esta torreta: " + str(torreta_inspeccionada.danio_infligido_individual) +
		"   |   Oleadas activa: " + str(torreta_inspeccionada.obtener_oleadas_colocada()) +
		"   |   Evos: " + str(GameManager.contar_torretas_evolucionadas_totales()) + "/" + str(GameManager.obtener_max_evoluciones_permitidas())
	)
	lbl_historial.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	vbox.add_child(lbl_historial)
	
	vbox.add_child(HSeparator.new())
	
	# --- 3 RAMAS ESTILO BTD6 (1 HASTA T4+T5, LAS OTRAS 2 MÁXIMO T3) ---
	for r_id: String in ["rama_1", "rama_2", "rama_3"]:
		var niv: int = torreta_inspeccionada.obtener_nivel_rama(r_id)
		var max_niv: int = torreta_inspeccionada.obtener_max_nivel_permitido_rama(r_id)
		var info_sig: Dictionary = GameManager.obtener_info_nivel_rama(tipo, r_id, min(niv + 1, 5))
		
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		vbox.add_child(fila)
		
		var vb_info := VBoxContainer.new()
		vb_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(vb_info)
		
		var etiqueta_niv: String = "T" + str(niv) + " / T" + str(max_niv)
		if torreta_inspeccionada.evolucion_id != "" and niv >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
			var evo_activa: Dictionary = GameManager.obtener_evolucion_de_rama(tipo, r_id)
			if String(evo_activa.get("id", "")) == torreta_inspeccionada.evolucion_id:
				etiqueta_niv = "T5 (EVOLUCIONADA)"
				
		var titulo_rama_txt: String = r_id.capitalize().replace("_", " ") + " — " + String(info_sig.get("nombre", "")) + " [" + etiqueta_niv + "]"
		var lbl_r := Label.new()
		lbl_r.text = titulo_rama_txt
		lbl_r.add_theme_font_size_override("font_size", 16)
		vb_info.add_child(lbl_r)
		
		var lbl_d := Label.new()
		lbl_d.text = String(info_sig.get("desc", ""))
		lbl_d.add_theme_font_size_override("font_size", 13)
		lbl_d.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
		vb_info.add_child(lbl_d)
		
		var btn_r := Button.new()
		btn_r.custom_minimum_size = Vector2(285, 50)
		
		if niv >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
			var evo: Dictionary = GameManager.obtener_evolucion_de_rama(tipo, r_id)
			if evo.is_empty():
				btn_r.text = "T4 MÁXIMO"
				btn_r.disabled = true
			elif torreta_inspeccionada.evolucion_id == String(evo["id"]):
				btn_r.text = "★ " + String(evo["nombre"])
				btn_r.disabled = true
			elif torreta_inspeccionada.evolucion_id != "":
				btn_r.text = "YA EVOLUCIONADA"
				btn_r.disabled = true
			else:
				var torreta_req: String = String(evo.get("torreta_req", ""))
				var cumple_condicion_oculta: bool = (torreta_req == "" or torreta_req in GameManager.torretas_desbloqueadas)
				var cupo_evo_ok: bool = GameManager.puede_evolucionar_torreta()
				if not cumple_condicion_oculta:
					btn_r.text = "T5: ???\n(Condición oculta no cumplida)"
					btn_r.disabled = true
				elif not cupo_evo_ok:
					btn_r.text = "CUPO EVO LLENO (" + str(GameManager.contar_torretas_evolucionadas_totales()) + "/" + str(GameManager.obtener_max_evoluciones_permitidas()) + ")\n(Sube más torretas a T4)"
					btn_r.disabled = true
				else:
					var coste_evo: int = max(1, roundi(float(evo["coste"]) * GameManager.obtener_multiplicador_tienda()))
					btn_r.text = String(evo["nombre"]) + " (" + str(coste_evo) + " Oro)\n" + String(evo["desc"])
					btn_r.disabled = GameManager.oro < coste_evo
					btn_r.pressed.connect(func():
						if torreta_inspeccionada.evolucionar(evo):
							actualizar_ui_mejora_torreta()
					)
		elif niv >= max_niv:
			btn_r.text = "BLOQUEADA EN T" + str(max_niv) + "\n(Ya tienes otra rama en T4)"
			btn_r.disabled = true
		elif (niv + 1) >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL and not GameManager.puede_subir_rama_a_t4(tipo, r_id):
			btn_r.text = "T4 LIMITADO POR TIPO\n(Máx " + str(GameManager.obtener_max_misma_rama_t4(tipo)) + " de este tipo en esta rama)"
			btn_r.disabled = true
		else:
			var coste: int = torreta_inspeccionada.obtener_coste_mejora_rama(r_id)
			btn_r.text = "Subir a T" + str(niv + 1) + " (" + str(coste) + " Oro)"
			btn_r.disabled = GameManager.oro < coste
			btn_r.pressed.connect(func():
				if torreta_inspeccionada.mejorar_rama(r_id):
					actualizar_ui_mejora_torreta()
			)
		fila.add_child(btn_r)
		
	# --- ESPECIALIZACIÓN ÚNICA: Oculta hasta >= 3 mejoras Y 1 rama en T4; desaparece al elegirse ---
	if torreta_inspeccionada.puede_ver_especializacion_unica():
		vbox.add_child(HSeparator.new())
		
		var lbl_esp := Label.new()
		lbl_esp.text = "ESPECIALIZACIÓN ÚNICA DESBLOQUEADA (Elige 1 — Desaparecerá al aplicarse):"
		lbl_esp.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
		vbox.add_child(lbl_esp)
		
		var hbox_esp := HBoxContainer.new()
		hbox_esp.add_theme_constant_override("separation", 10)
		vbox.add_child(hbox_esp)
		
		var opciones_esp := [
			{"id": "piercing", "nombre": "Perforante (+2)"},
			{"id": "veneno", "nombre": "Veneno (+15/s)"},
			{"id": "cadena", "nombre": "Cadena (+2 saltos)"}
		]
		var coste_esp: int = torreta_inspeccionada.obtener_coste_especializacion()
		for esp: Dictionary in opciones_esp:
			var e_id: String = String(esp["id"])
			var btn_e := Button.new()
			btn_e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_e.custom_minimum_size = Vector2(0, 44)
			btn_e.text = String(esp["nombre"]) + "\n(" + str(coste_esp) + " Oro)"
			btn_e.disabled = GameManager.oro < coste_esp
			btn_e.pressed.connect(func():
				if torreta_inspeccionada.elegir_especializacion(e_id):
					actualizar_ui_mejora_torreta()
			)
			hbox_esp.add_child(btn_e)

	vbox.add_child(HSeparator.new())
	
	# --- BARRA DE PRIORIDAD DE OBJETIVO Y VENTA DE TORRETA ---
	var hbox_tactica := HBoxContainer.new()
	hbox_tactica.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox_tactica)
	
	var btn_prioridad := Button.new()
	btn_prioridad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_prioridad.custom_minimum_size = Vector2(0, 42)
	btn_prioridad.text = "Objetivo: " + torreta_inspeccionada.obtener_nombre_prioridad()
	btn_prioridad.pressed.connect(func():
		torreta_inspeccionada.rotar_prioridad_objetivo()
		actualizar_ui_mejora_torreta()
	)
	hbox_tactica.add_child(btn_prioridad)
	
	var valor_venta: int = torreta_inspeccionada.obtener_valor_venta()
	var btn_vender := Button.new()
	btn_vender.custom_minimum_size = Vector2(210, 42)
	btn_vender.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	btn_vender.text = "Desmantelar (+" + str(valor_venta) + " Oro)"
	btn_vender.pressed.connect(func():
		var t_a_vender: Node3D = torreta_inspeccionada
		cerrar_panel_mejora_torreta()
		if is_instance_valid(t_a_vender):
			t_a_vender.vender()
	)
	hbox_tactica.add_child(btn_vender)

func construir_aviso_rapido() -> void:
	label_aviso_rapido = Label.new()
	label_aviso_rapido.visible = false
	label_aviso_rapido.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_aviso_rapido.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	label_aviso_rapido.offset_left = -260
	label_aviso_rapido.offset_right = 260
	label_aviso_rapido.offset_top = -95
	label_aviso_rapido.offset_bottom = -65
	label_aviso_rapido.add_theme_font_size_override("font_size", 17)
	add_child(label_aviso_rapido)

func mostrar_aviso_rapido(mensaje: String, color: Color = Color(1.0, 0.85, 0.3)) -> void:
	if not label_aviso_rapido:
		return
	if tween_aviso and tween_aviso.is_valid():
		tween_aviso.kill()
	label_aviso_rapido.text = mensaje
	label_aviso_rapido.add_theme_color_override("font_color", color)
	label_aviso_rapido.modulate.a = 1.0
	label_aviso_rapido.visible = true
	tween_aviso = label_aviso_rapido.create_tween()
	tween_aviso.tween_interval(1.2)
	tween_aviso.tween_property(label_aviso_rapido, "modulate:a", 0.0, 0.35)
	tween_aviso.tween_callback(func(): label_aviso_rapido.visible = false)

func construir_ui_interaccion_activa() -> void:
	label_interaccion_activa = Label.new()
	label_interaccion_activa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_interaccion_activa.set_anchors_preset(Control.PRESET_CENTER)
	label_interaccion_activa.offset_left = -260
	label_interaccion_activa.offset_right = 260
	label_interaccion_activa.offset_top = 72
	label_interaccion_activa.offset_bottom = 115
	label_interaccion_activa.add_theme_font_size_override("font_size", 14)
	label_interaccion_activa.add_theme_constant_override("outline_size", 4)
	label_interaccion_activa.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	add_child(label_interaccion_activa)

func actualizar_ui_interaccion_activa() -> void:
	if not label_interaccion_activa:
		return
	if GameManager.esta_pausado or GameManager.esta_game_over:
		label_interaccion_activa.visible = false
		return
		
	label_interaccion_activa.visible = true
	var cd_sc: float = GameManager.cooldown_sobrecarga_jugador
	var txt_sc: String = "[R] Sobrecarga: LISTA" if cd_sc <= 0.0 else ("[R] Sobrecarga CD: %.1fs" % cd_sc)
	var color_sc: Color = Color(1.0, 0.72, 0.2) if cd_sc <= 0.0 else Color(0.75, 0.75, 0.8)
	
	var txt_marcado: String = "Clic Der: Marcar"
	if GameManager.tiempo_objetivo_marcado > 0.0 and is_instance_valid(GameManager.objetivo_marcado_cuerpo):
		txt_marcado = "Objetivo Marcado (%.1fs)" % GameManager.tiempo_objetivo_marcado
		
	var txt_melee: String = "Cuchillo (<=35% HP): Remate +Oro/-CD" if GameManager.arma_equipada == "cuchillo" else ""
	
	label_interaccion_activa.text = txt_sc + "  |  " + txt_marcado + ("\n" + txt_melee if txt_melee != "" else "")
	label_interaccion_activa.add_theme_color_override("font_color", color_sc)
