extends Control

enum Vista { PRINCIPAL, MEJORAS, AJUSTES }

var vista_actual: Vista = Vista.PRINCIPAL

var contenedor_principal: Control
var contenedor_mejoras: Control
var contenedor_ajustes: Control

var label_olas_menu: Label
var label_records_menu: Label
var label_olas_arbol: Label

# --- VARIABLES DEL ÁRBOL DE MEJORAS INTERACTIVO ---
var lienzo_arbol: Control
var nodo_seleccionado_id: String = "core_inicio"
var botones_nodos: Dictionary = {}

var pan_arbol: Vector2 = Vector2.ZERO
var zoom_arbol: float = 0.85
var arrastrando_arbol: bool = false
var ultimo_pos_raton: Vector2 = Vector2.ZERO

# Panel de detalle del nodo seleccionado
var lbl_detalle_rama: Label
var lbl_detalle_titulo: Label
var lbl_detalle_nivel: Label
var lbl_detalle_desc: Label
var lbl_detalle_req: Label
var btn_comprar_nodo: Button

func _ready() -> void:
	get_tree().paused = false
	GameManager.esta_pausado = false
	GameManager.esta_game_over = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	construir_fondo()
	construir_vista_principal()
	construir_vista_mejoras()
	construir_vista_ajustes()
	
	cambiar_vista(Vista.PRINCIPAL)

func construir_fondo() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.06, 0.09, 1.0)
	add_child(bg)

func cambiar_vista(nueva: Vista) -> void:
	vista_actual = nueva
	contenedor_principal.visible = (nueva == Vista.PRINCIPAL)
	contenedor_mejoras.visible = (nueva == Vista.MEJORAS)
	contenedor_ajustes.visible = (nueva == Vista.AJUSTES)
	
	actualizar_textos_globales()
	if nueva == Vista.MEJORAS:
		actualizar_estado_arbol()
		actualizar_panel_detalle()
		centrar_arbol.call_deferred()

func actualizar_textos_globales() -> void:
	var txt_olas: String = "Puntos de Ola disponibles: %.2f Olas" % GameManager.puntos_ola
	if label_olas_menu:
		label_olas_menu.text = txt_olas
	if label_olas_arbol:
		label_olas_arbol.text = txt_olas
	if label_records_menu:
		label_records_menu.text = (
			"Récord Oleada: #" + str(GameManager.record_oleada_maxima) +
			"   |   Jefes Récord: " + str(GameManager.record_jefes_run) +
			"   |   Partidas: " + str(GameManager.partidas_jugadas)
		)

# ==============================================================================
# 1. VISTA PRINCIPAL (JUGAR, MEJORAS, AJUSTES, SALIR)
# ==============================================================================
func construir_vista_principal() -> void:
	contenedor_principal = CenterContainer.new()
	contenedor_principal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(contenedor_principal)
	
	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(460, 0)
	vbox.add_theme_constant_override("separation", 18)
	contenedor_principal.add_child(vbox)
	
	var titulo := Label.new()
	titulo.text = "BASTIÓN DEFENDER 3D"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 42)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	vbox.add_child(titulo)
	
	var subtitulo := Label.new()
	subtitulo.text = "Tower Defense Roguelite en Primera Persona"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 16)
	subtitulo.add_theme_color_override("font_color", Color(0.65, 0.82, 0.95))
	vbox.add_child(subtitulo)
	
	vbox.add_child(HSeparator.new())
	
	label_olas_menu = Label.new()
	label_olas_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_olas_menu.add_theme_font_size_override("font_size", 20)
	label_olas_menu.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0))
	vbox.add_child(label_olas_menu)
	
	label_records_menu = Label.new()
	label_records_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_records_menu.add_theme_font_size_override("font_size", 14)
	label_records_menu.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	vbox.add_child(label_records_menu)
	
	vbox.add_child(HSeparator.new())
	
	var btn_jugar := crear_boton_menu("JUGAR", Color(0.35, 1.0, 0.5))
	btn_jugar.pressed.connect(_on_jugar_pressed)
	vbox.add_child(btn_jugar)
	
	var btn_mejoras := crear_boton_menu("MEJORAS (Árbol de Olas)", Color(0.35, 0.88, 1.0))
	btn_mejoras.pressed.connect(func(): cambiar_vista(Vista.MEJORAS))
	vbox.add_child(btn_mejoras)
	
	var btn_ajustes := crear_boton_menu("AJUSTES", Color.WHITE)
	btn_ajustes.pressed.connect(func(): cambiar_vista(Vista.AJUSTES))
	vbox.add_child(btn_ajustes)
	
	var btn_salir := crear_boton_menu("SALIR", Color(1.0, 0.45, 0.45))
	btn_salir.pressed.connect(GameManager.salir_del_juego)
	vbox.add_child(btn_salir)

func crear_boton_menu(texto: String, color_texto: Color) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(0, 54)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", color_texto)
	return btn

func _on_jugar_pressed() -> void:
	GameManager.reiniciar_partida()
	get_tree().change_scene_to_file("res://mundo.tscn")

# ==============================================================================
# 2. VISTA ÁRBOL DE MEJORAS (NAVEGABLE Y ESCALABLE)
# ==============================================================================
func construir_vista_mejoras() -> void:
	contenedor_mejoras = Control.new()
	contenedor_mejoras.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_mejoras.visible = false
	add_child(contenedor_mejoras)
	
	# Área de viewport del árbol (recorta el lienzo gigante)
	var viewport_arbol := Control.new()
	viewport_arbol.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_arbol.clip_contents = true
	viewport_arbol.gui_input.connect(_on_viewport_arbol_gui_input)
	contenedor_mejoras.add_child(viewport_arbol)
	
	# Lienzo gigante donde viven las conexiones y los botones de nodos
	lienzo_arbol = Control.new()
	lienzo_arbol.custom_minimum_size = Vector2(3600, 3600)
	lienzo_arbol.size = Vector2(3600, 3600)
	lienzo_arbol.mouse_filter = Control.MOUSE_FILTER_PASS
	lienzo_arbol.draw.connect(_dibujar_conexiones_arbol)
	viewport_arbol.add_child(lienzo_arbol)
	
	crear_botones_nodos_arbol()
	
	# Barra Superior
	var barra_sup := PanelContainer.new()
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_left = 18
	barra_sup.offset_right = -18
	barra_sup.offset_top = 14
	barra_sup.offset_bottom = 68
	contenedor_mejoras.add_child(barra_sup)
	
	var hb_sup := HBoxContainer.new()
	hb_sup.add_theme_constant_override("separation", 18)
	barra_sup.add_child(hb_sup)
	
	var btn_volver := Button.new()
	btn_volver.text = "← Volver al Menú"
	btn_volver.custom_minimum_size = Vector2(175, 0)
	btn_volver.pressed.connect(func(): cambiar_vista(Vista.PRINCIPAL))
	hb_sup.add_child(btn_volver)
	
	var lbl_titulo_arbol := Label.new()
	lbl_titulo_arbol.text = "ÁRBOL DE ASCENSIÓN  |  [Arrastrar] Mover  |  [Rueda] Zoom"
	lbl_titulo_arbol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_titulo_arbol.add_theme_font_size_override("font_size", 17)
	lbl_titulo_arbol.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	hb_sup.add_child(lbl_titulo_arbol)
	
	label_olas_arbol = Label.new()
	label_olas_arbol.add_theme_font_size_override("font_size", 19)
	label_olas_arbol.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0))
	hb_sup.add_child(label_olas_arbol)
	
	var btn_centrar := Button.new()
	btn_centrar.text = "Centrar"
	btn_centrar.custom_minimum_size = Vector2(105, 0)
	btn_centrar.pressed.connect(centrar_arbol)
	hb_sup.add_child(btn_centrar)
	
	# Panel Derecho de Detalle y Compra del Nodo Seleccionado
	var panel_detalle := PanelContainer.new()
	panel_detalle.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel_detalle.offset_left = -360
	panel_detalle.offset_right = -18
	panel_detalle.offset_top = -190
	panel_detalle.offset_bottom = 190
	contenedor_mejoras.add_child(panel_detalle)
	
	var margen_det := MarginContainer.new()
	margen_det.add_theme_constant_override("margin_left", 16)
	margen_det.add_theme_constant_override("margin_right", 16)
	margen_det.add_theme_constant_override("margin_top", 16)
	margen_det.add_theme_constant_override("margin_bottom", 16)
	panel_detalle.add_child(margen_det)
	
	var vb_det := VBoxContainer.new()
	vb_det.add_theme_constant_override("separation", 10)
	margen_det.add_child(vb_det)
	
	lbl_detalle_rama = Label.new()
	lbl_detalle_rama.add_theme_font_size_override("font_size", 13)
	vb_det.add_child(lbl_detalle_rama)
	
	lbl_detalle_titulo = Label.new()
	lbl_detalle_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_detalle_titulo.add_theme_font_size_override("font_size", 21)
	lbl_detalle_titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	vb_det.add_child(lbl_detalle_titulo)
	
	lbl_detalle_nivel = Label.new()
	lbl_detalle_nivel.add_theme_font_size_override("font_size", 16)
	lbl_detalle_nivel.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	vb_det.add_child(lbl_detalle_nivel)
	
	vb_det.add_child(HSeparator.new())
	
	lbl_detalle_desc = Label.new()
	lbl_detalle_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_detalle_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_detalle_desc.add_theme_font_size_override("font_size", 15)
	vb_det.add_child(lbl_detalle_desc)
	
	lbl_detalle_req = Label.new()
	lbl_detalle_req.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_detalle_req.add_theme_font_size_override("font_size", 13)
	lbl_detalle_req.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	vb_det.add_child(lbl_detalle_req)
	
	btn_comprar_nodo = Button.new()
	btn_comprar_nodo.custom_minimum_size = Vector2(0, 48)
	btn_comprar_nodo.add_theme_font_size_override("font_size", 16)
	btn_comprar_nodo.pressed.connect(_on_comprar_nodo_pressed)
	vb_det.add_child(btn_comprar_nodo)

func crear_botones_nodos_arbol() -> void:
	botones_nodos.clear()
	var centro_lienzo: Vector2 = lienzo_arbol.size * 0.5
	
	for id_nodo: String in GameManager.ARBOL_MEJORAS.keys():
		var cfg: Dictionary = GameManager.ARBOL_MEJORAS[id_nodo]
		var pos_rel: Vector2 = cfg.get("pos", Vector2.ZERO)
		
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(148, 66)
		btn.size = Vector2(148, 66)
		btn.position = centro_lienzo + pos_rel - (btn.size * 0.5)
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func():
			nodo_seleccionado_id = id_nodo
			actualizar_estado_arbol()
			actualizar_panel_detalle()
		)
		lienzo_arbol.add_child(btn)
		botones_nodos[id_nodo] = btn

func centrar_arbol() -> void:
	if not lienzo_arbol:
		return
	zoom_arbol = 0.85
	lienzo_arbol.scale = Vector2(zoom_arbol, zoom_arbol)
	var centro_pantalla: Vector2 = size * 0.5
	var centro_lienzo_escalado: Vector2 = (lienzo_arbol.size * 0.5) * zoom_arbol
	pan_arbol = centro_pantalla - centro_lienzo_escalado - Vector2(140.0, 0.0)
	lienzo_arbol.position = pan_arbol
	lienzo_arbol.queue_redraw()

func _on_viewport_arbol_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			arrastrando_arbol = mb.pressed
			ultimo_pos_raton = mb.position
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			aplicar_zoom_arbol(0.1, mb.position)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aplicar_zoom_arbol(-0.1, mb.position)
	elif event is InputEventMouseMotion and arrastrando_arbol:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var delta_mov: Vector2 = mm.position - ultimo_pos_raton
		ultimo_pos_raton = mm.position
		pan_arbol += delta_mov
		lienzo_arbol.position = pan_arbol

func aplicar_zoom_arbol(incremento: float, pivote_raton: Vector2) -> void:
	var zoom_anterior: float = zoom_arbol
	zoom_arbol = clamp(zoom_arbol + incremento, 0.45, 1.50)
	if is_equal_approx(zoom_anterior, zoom_arbol):
		return
	var factor: float = zoom_arbol / zoom_anterior
	pan_arbol = pivote_raton - (pivote_raton - pan_arbol) * factor
	lienzo_arbol.scale = Vector2(zoom_arbol, zoom_arbol)
	lienzo_arbol.position = pan_arbol

func _dibujar_conexiones_arbol() -> void:
	var centro_lienzo: Vector2 = lienzo_arbol.size * 0.5
	for id_nodo: String in GameManager.ARBOL_MEJORAS.keys():
		var cfg: Dictionary = GameManager.ARBOL_MEJORAS[id_nodo]
		var pos_h: Vector2 = centro_lienzo + (cfg.get("pos", Vector2.ZERO) as Vector2)
		var reqs: Array = cfg.get("req", [])
		var niv_hijo: int = GameManager.obtener_nivel_meta(id_nodo)
		
		for req_id_var in reqs:
			var req_id: String = String(req_id_var)
			if not GameManager.ARBOL_MEJORAS.has(req_id):
				continue
			var pos_p: Vector2 = centro_lienzo + (GameManager.ARBOL_MEJORAS[req_id].get("pos", Vector2.ZERO) as Vector2)
			var niv_padre: int = GameManager.obtener_nivel_meta(req_id)
			
			var color_linea: Color = Color(0.25, 0.28, 0.35, 0.75)
			var grosor: float = 3.0
			if niv_hijo > 0:
				color_linea = Color(1.0, 0.85, 0.25, 0.95)
				grosor = 4.5
			elif niv_padre > 0:
				color_linea = Color(0.35, 0.85, 1.0, 0.9)
				grosor = 3.5
				
			lienzo_arbol.draw_line(pos_p, pos_h, color_linea, grosor, true)

func actualizar_estado_arbol() -> void:
	if lienzo_arbol:
		lienzo_arbol.queue_redraw()
		
	for id_nodo: String in botones_nodos.keys():
		var btn: Button = botones_nodos[id_nodo] as Button
		var cfg: Dictionary = GameManager.ARBOL_MEJORAS[id_nodo]
		var niv: int = GameManager.obtener_nivel_meta(id_nodo)
		var max_niv: int = int(cfg.get("max_nivel", 1))
		var desbloqueable: bool = GameManager.puede_desbloquear_meta(id_nodo)
		
		var prefijo_sel: String = "▶ " if id_nodo == nodo_seleccionado_id else ""
		btn.text = prefijo_sel + String(cfg["nombre"]) + "\n[" + str(niv) + "/" + str(max_niv) + "]"
		
		if niv >= max_niv:
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
		elif niv > 0:
			btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
		elif desbloqueable:
			btn.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
		else:
			btn.add_theme_color_override("font_color", Color(0.5, 0.52, 0.58))

func actualizar_panel_detalle() -> void:
	if not GameManager.ARBOL_MEJORAS.has(nodo_seleccionado_id):
		return
	var cfg: Dictionary = GameManager.ARBOL_MEJORAS[nodo_seleccionado_id]
	var niv: int = GameManager.obtener_nivel_meta(nodo_seleccionado_id)
	var max_niv: int = int(cfg.get("max_nivel", 1))
	var rama: String = String(cfg.get("rama", "NÚCLEO"))
	
	lbl_detalle_rama.text = "RAMA: " + rama.to_upper()
	lbl_detalle_titulo.text = String(cfg["nombre"])
	lbl_detalle_nivel.text = "Nivel Actual: " + str(niv) + " / " + str(max_niv)
	lbl_detalle_desc.text = String(cfg["desc"])
	
	var reqs: Array = cfg.get("req", [])
	var faltantes: Array[String] = []
	for r_var in reqs:
		var r_id: String = String(r_var)
		if GameManager.obtener_nivel_meta(r_id) <= 0 and GameManager.ARBOL_MEJORAS.has(r_id):
			faltantes.append(String(GameManager.ARBOL_MEJORAS[r_id]["nombre"]))
			
	if faltantes.is_empty():
		lbl_detalle_req.text = ""
	else:
		lbl_detalle_req.text = "Requiere desbloquear: " + ", ".join(faltantes)
		
	if niv >= max_niv:
		btn_comprar_nodo.text = "NIVEL MÁXIMO ALCANZADO"
		btn_comprar_nodo.disabled = true
	elif not faltantes.is_empty():
		btn_comprar_nodo.text = "NODO BLOQUEADO"
		btn_comprar_nodo.disabled = true
	else:
		var coste: float = GameManager.obtener_coste_meta(nodo_seleccionado_id)
		btn_comprar_nodo.text = "Desbloquear / Mejorar (%.2f Olas)" % coste
		btn_comprar_nodo.disabled = GameManager.puntos_ola < coste

func _on_comprar_nodo_pressed() -> void:
	if GameManager.comprar_meta_mejora(nodo_seleccionado_id):
		actualizar_textos_globales()
		actualizar_estado_arbol()
		actualizar_panel_detalle()

# ==============================================================================
# 3. VISTA AJUSTES
# ==============================================================================
func construir_vista_ajustes() -> void:
	contenedor_ajustes = CenterContainer.new()
	contenedor_ajustes.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_ajustes.visible = false
	add_child(contenedor_ajustes)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	contenedor_ajustes.add_child(panel)
	
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 24)
	margen.add_theme_constant_override("margin_right", 24)
	margen.add_theme_constant_override("margin_top", 24)
	margen.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margen)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margen.add_child(vbox)
	
	var titulo := Label.new()
	titulo.text = "AJUSTES GENERALES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vbox.add_child(titulo)
	
	var lbl_sens := Label.new()
	lbl_sens.text = "Sensibilidad Ratón: " + ("%.4f" % GameManager.sensibilidad_raton)
	vbox.add_child(lbl_sens)
	
	var slider_sens := HSlider.new()
	slider_sens.min_value = 0.0005
	slider_sens.max_value = 0.0060
	slider_sens.step = 0.0001
	slider_sens.value = GameManager.sensibilidad_raton
	slider_sens.value_changed.connect(func(val: float):
		GameManager.establecer_sensibilidad_raton(val)
		lbl_sens.text = "Sensibilidad Ratón: " + ("%.4f" % val)
	)
	vbox.add_child(slider_sens)
	
	var lbl_fov := Label.new()
	lbl_fov.text = "Campo de Visión (FOV): " + str(roundi(GameManager.fov_camara)) + "°"
	vbox.add_child(lbl_fov)
	
	var slider_fov := HSlider.new()
	slider_fov.min_value = 65.0
	slider_fov.max_value = 105.0
	slider_fov.step = 1.0
	slider_fov.value = GameManager.fov_camara
	slider_fov.value_changed.connect(func(val: float):
		GameManager.establecer_fov_camara(val)
		lbl_fov.text = "Campo de Visión (FOV): " + str(roundi(val)) + "°"
	)
	vbox.add_child(slider_fov)
	
	var chk_danio := CheckBox.new()
	chk_danio.text = "Mostrar números de daño flotantes"
	chk_danio.button_pressed = GameManager.mostrar_numeros_danio
	chk_danio.toggled.connect(func(activo: bool):
		GameManager.mostrar_numeros_danio = activo
		GameManager.guardar_progreso()
	)
	vbox.add_child(chk_danio)
	
	var chk_veneno := CheckBox.new()
	chk_veneno.text = "Mostrar ticks de veneno"
	chk_veneno.button_pressed = GameManager.mostrar_numeros_veneno
	chk_veneno.toggled.connect(func(activo: bool):
		GameManager.mostrar_numeros_veneno = activo
		GameManager.guardar_progreso()
	)
	vbox.add_child(chk_veneno)
	
	vbox.add_child(HSeparator.new())
	
	var btn_volver := Button.new()
	btn_volver.text = "Guardar y Volver"
	btn_volver.custom_minimum_size = Vector2(0, 46)
	btn_volver.pressed.connect(func(): cambiar_vista(Vista.PRINCIPAL))
	vbox.add_child(btn_volver)