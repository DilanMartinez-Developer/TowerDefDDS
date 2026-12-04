class_name TiendaUI
extends Control

var contenedor_cartas: HBoxContainer
var contenedor_deck: HBoxContainer
var label_titulo_deck: Label
var contenedor_herreria: VBoxContainer
var contenedor_cuartel: VBoxContainer
var label_estado_tienda: Label
var boton_reroll: Button
var tabs: TabContainer

var contenedor_presets: HBoxContainer
var boton_reroll_parcial: Button

var cartas_actuales: Array[Dictionary] = []
var coste_reroll_actual: int = 5
var jugador_en_zona_fisica: bool = false

const POOL_CARTAS: Array[Dictionary] = [
	# --- 1. ATAQUE / TORRETAS ---
	{"id": "atk_basica", "cat": "ataque", "torreta": "basica", "titulo": "Munición Pesada (Básica)", "formato_desc": "+%d%% Daño a Torreta Básica", "valor_base": 25.0, "es_porcentaje": true, "coste": 14},
	{"id": "cad_basica", "cat": "ataque", "torreta": "basica", "titulo": "Cerrojo Rápido (Básica)", "formato_desc": "+%d%% Cadencia a Torreta Básica", "valor_base": 20.0, "es_porcentaje": true, "coste": 14},
	{"id": "atk_rapida", "cat": "ataque", "torreta": "rapida", "titulo": "Balas Perforantes (Ametralladora)", "formato_desc": "+%d%% Daño a Ametralladora", "valor_base": 25.0, "es_porcentaje": true, "coste": 22},
	{"id": "cad_rapida", "cat": "ataque", "torreta": "rapida", "titulo": "Refrigeración Líquida (Ametralladora)", "formato_desc": "+%d%% Cadencia a Ametralladora", "valor_base": 25.0, "es_porcentaje": true, "coste": 22},
	{"id": "atk_pesada", "cat": "ataque", "torreta": "pesada", "titulo": "Obús Explosivo (Cañón)", "formato_desc": "+%d%% Daño a Cañón Pesado", "valor_base": 30.0, "es_porcentaje": true, "coste": 32},
	{"id": "alc_pesada", "cat": "ataque", "torreta": "pesada", "titulo": "Mira Telescópica (Cañón)", "formato_desc": "+%d%% Alcance a Cañón Pesado", "valor_base": 25.0, "es_porcentaje": true, "coste": 26},
	{"id": "atk_global", "cat": "ataque", "torreta": "todas", "titulo": "Calibre Reforzado", "formato_desc": "+%d%% Daño a TODAS las torretas", "valor_base": 14.0, "es_porcentaje": true, "coste": 28},
	{"id": "eff_critico", "cat": "ataque", "torreta": "todas", "titulo": "Mira Crítica", "formato_desc": "+%d%% Prob. Crítico (x2.2 Daño)", "valor_base": 15.0, "valor_extra": 2.2, "es_porcentaje": true, "coste": 26},
	{"id": "eff_veneno", "cat": "ataque", "torreta": "todas", "titulo": "Toxina Corrosiva", "formato_desc": "Aplica Veneno (%d daño/s por 3s)", "valor_base": 12.0, "es_porcentaje": false, "coste": 25},
	{"id": "eff_piercing", "cat": "ataque", "torreta": "todas", "titulo": "Punta de Tungsteno", "formato_desc": "Las balas atraviesan +%d enemigo(s)", "valor_base": 1.0, "es_porcentaje": false, "coste": 27},
	{"id": "eff_cadena", "cat": "ataque", "torreta": "todas", "titulo": "Bobina de Arco", "formato_desc": "Rayo eléctrico salta a %d enemigo(s)", "valor_base": 1.0, "es_porcentaje": false, "coste": 29},
	{"id": "atk_franco", "cat": "ataque", "torreta": "francotirador", "titulo": "Munición Antimaterial (Franco)", "formato_desc": "+%d%% Daño a Francotirador", "valor_base": 30.0, "es_porcentaje": true, "coste": 26},
	{"id": "atk_plasma", "cat": "ataque", "torreta": "plasma", "titulo": "Sobrecarga Iónica (Plasma)", "formato_desc": "+%d%% Daño a Torreta Plasma", "valor_base": 25.0, "es_porcentaje": true, "coste": 28},
	{"id": "atk_mortero", "cat": "ataque", "torreta": "mortero", "titulo": "Carga Termobárica (Mortero)", "formato_desc": "+%d%% Daño a Mortero Explosivo", "valor_base": 28.0, "es_porcentaje": true, "coste": 28},
	{"id": "atk_escopeta", "cat": "ataque", "torreta": "escopeta_torreta", "titulo": "Postas de Tungsteno (Metralla)", "formato_desc": "+%d%% Daño a Cañón Metralla", "valor_base": 25.0, "es_porcentaje": true, "coste": 20},

	# --- 2. GENERALES ---
	{"id": "gen_oro", "cat": "general", "titulo": "Inversión Mercantil", "formato_desc": "+%d%% Oro ganado por bajas", "valor_base": 15.0, "es_porcentaje": true, "coste": 20},
	{"id": "gen_vel", "cat": "general", "titulo": "Botas Tácticas", "formato_desc": "+%d%% Velocidad de movimiento", "valor_base": 15.0, "es_porcentaje": true, "coste": 15},
	{"id": "gen_desc", "cat": "general", "titulo": "Ingeniería Eficiente", "formato_desc": "-%d%% Coste de construcción", "valor_base": 10.0, "es_porcentaje": true, "coste": 24},
	{"id": "gen_base", "cat": "general", "titulo": "Reparación de Muros", "formato_desc": "+%d HP Máx. y cura 40 HP a la Base", "valor_base": 25.0, "valor_extra": 40.0, "es_porcentaje": false, "coste": 18},
	{"id": "gen_oleadas", "cat": "general", "titulo": "Radar de Guerra", "formato_desc": "+%d Oleada simultánea máxima", "valor_base": 1.0, "es_porcentaje": false, "coste": 25},
	{"id": "gen_slots_deck", "cat": "general", "titulo": "Expansión de Grimorio", "formato_desc": "+%d Espacios en tu Deck de cartas", "valor_base": 2.0, "es_porcentaje": false, "coste": 30},
	{"id": "gen_remota", "cat": "general", "titulo": "Radio Portátil", "formato_desc": "Abre la Tienda desde cualquier lugar [F]", "valor_base": 1.0, "es_porcentaje": false, "coste": 40, "solo_comun": true},

	# --- 3. DIFICULTAD CON RECOMPENSA (PACTOS DE RIESGO) ---
	{"id": "dif_blindaje", "cat": "dificultad", "titulo": "PACTO: Horda Blindada", "formato_desc": "Enemigos +25% Vida | +35% Oro ganado", "valor_base": 0.25, "valor_extra": 0.35, "coste": 5, "es_pacto": true},
	{"id": "dif_prisa", "cat": "dificultad", "titulo": "PACTO: Marcha Forzada", "formato_desc": "Enemigos +20% Velocidad | +30% Oro ganado", "valor_base": 0.20, "valor_extra": 0.30, "coste": 5, "es_pacto": true},
	{"id": "dif_enjambre", "cat": "dificultad", "titulo": "PACTO: Enjambre", "formato_desc": "+3 Enemigos/oleada | +25% Oro ganado", "valor_base": 3.0, "valor_extra": 0.25, "coste": 5, "es_pacto": true},
	{"id": "dif_sindescanso", "cat": "dificultad", "titulo": "PACTO: Sin Descanso", "formato_desc": "Oleadas se encadenan solas | +50% Oro", "valor_base": 1.0, "valor_extra": 0.50, "coste": 0, "es_pacto": true}
]

func _ready() -> void:
	visible = false
	construir_interfaz()
	generar_cartas_tienda()
	
	GameManager.oro_cambiado.connect(func(_o: int): actualizar_vista())
	GameManager.oleadas_simultaneas_cambiadas.connect(func(_a: int, _m: int, _u: int): actualizar_vista())
	GameManager.deck_actualizado.connect(func(): actualizar_vista())
	GameManager.armas_cambiadas.connect(func(): actualizar_vista())
	GameManager.arma_equipada_cambiada.connect(func(_t: String): actualizar_vista())
	GameManager.pausa_cambiada.connect(_on_pausa_cambiada)

func _on_pausa_cambiada(pausado: bool) -> void:
	if pausado and visible:
		cerrar_tienda()

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.esta_game_over or GameManager.esta_pausado:
		return
		
	if visible and event.is_action_pressed("ui_cancel"):
		cerrar_tienda()
		get_viewport().set_input_as_handled()
		return
		
	if event.is_action_pressed("interactuar"):
		if visible:
			cerrar_tienda()
			get_viewport().set_input_as_handled()
		elif jugador_en_zona_fisica or GameManager.tienda_remota_desbloqueada:
			abrir_tienda()
			get_viewport().set_input_as_handled()

func abrir_tienda() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	actualizar_vista()

func cerrar_tienda() -> void:
	visible = false
	if not GameManager.esta_pausado and not GameManager.esta_game_over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func construir_interfaz() -> void:
	var fondo := Panel.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.self_modulate = Color(0.05, 0.06, 0.08, 0.94)
	add_child(fondo)
	
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 50)
	margen.add_theme_constant_override("margin_right", 50)
	margen.add_theme_constant_override("margin_top", 30)
	margen.add_theme_constant_override("margin_bottom", 30)
	fondo.add_child(margen)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)
	
	var header := HBoxContainer.new()
	vbox.add_child(header)
	
	label_estado_tienda = Label.new()
	label_estado_tienda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_estado_tienda.add_theme_font_size_override("font_size", 22)
	header.add_child(label_estado_tienda)
	
	var btn_cerrar := Button.new()
	btn_cerrar.text = "Cerrar [F]"
	btn_cerrar.pressed.connect(cerrar_tienda)
	header.add_child(btn_cerrar)
	
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(tabs)
	
	var tab_cartas := VBoxContainer.new()
	tab_cartas.name = "1. Mejoras (Cartas)"
	tab_cartas.add_theme_constant_override("separation", 12)
	tabs.add_child(tab_cartas)
	
	contenedor_cartas = HBoxContainer.new()
	contenedor_cartas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenedor_cartas.add_theme_constant_override("separation", 10)
	tab_cartas.add_child(contenedor_cartas)
	
	var fila_reroll := HBoxContainer.new()
	tab_cartas.add_child(fila_reroll)
	
	boton_reroll_parcial = Button.new()
	boton_reroll_parcial.custom_minimum_size = Vector2(280, 40)
	boton_reroll_parcial.pressed.connect(_on_reroll_parcial_pressed)
	fila_reroll.add_child(boton_reroll_parcial)

	boton_reroll = Button.new()
	boton_reroll.custom_minimum_size = Vector2(260, 40)
	boton_reroll.pressed.connect(_on_reroll_pressed)
	fila_reroll.add_child(boton_reroll)
	
	var sep := HSeparator.new()
	tab_cartas.add_child(sep)
	
	contenedor_presets = HBoxContainer.new()
	contenedor_presets.add_theme_constant_override("separation", 8)
	tab_cartas.add_child(contenedor_presets)

	label_titulo_deck = Label.new()
	label_titulo_deck.add_theme_font_size_override("font_size", 17)
	label_titulo_deck.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	tab_cartas.add_child(label_titulo_deck)
	
	var scroll_deck := ScrollContainer.new()
	scroll_deck.custom_minimum_size = Vector2(0, 115)
	scroll_deck.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_cartas.add_child(scroll_deck)
	
	contenedor_deck = HBoxContainer.new()
	contenedor_deck.add_theme_constant_override("separation", 8)
	scroll_deck.add_child(contenedor_deck)
	
	contenedor_herreria = VBoxContainer.new()
	contenedor_herreria.name = "2. Herrería (Armas)"
	contenedor_herreria.add_theme_constant_override("separation", 14)
	tabs.add_child(contenedor_herreria)
	
	contenedor_cuartel = VBoxContainer.new()
	contenedor_cuartel.name = "3. Barraca / Cuartel"
	contenedor_cuartel.add_theme_constant_override("separation", 12)
	tabs.add_child(contenedor_cuartel)

func sortear_rareza(plantilla: Dictionary) -> String:
	if bool(plantilla.get("es_pacto", false)):
		return "pacto"
	if bool(plantilla.get("solo_comun", false)):
		return "comun"
		
	var oleada: int = GameManager.ultima_oleada_lanzada
	var prob_epica: float = clamp(0.04 + float(oleada) * 0.015, 0.04, 0.25)
	var prob_rara: float = clamp(0.22 + float(oleada) * 0.025, 0.22, 0.45)
	
	var tirada: float = randf()
	if tirada < prob_epica:
		return "epica"
	elif tirada < (prob_epica + prob_rara):
		return "rara"
	return "comun"

func instanciar_carta_con_rareza(plantilla: Dictionary, rareza: String) -> Dictionary:
	var carta: Dictionary = plantilla.duplicate(true)
	carta["rareza"] = rareza
	
	var info_r: Dictionary = GameManager.RAREZAS_INFO[rareza]
	var mult_val: float = float(info_r["mult_valor"])
	var mult_coste: float = float(info_r["mult_coste"])
	
	var base: float = float(plantilla.get("valor_base", 0.0))
	var es_pacto: bool = bool(plantilla.get("es_pacto", false))
	
	if es_pacto:
		carta["valor_final"] = base
		carta["desc"] = String(plantilla["formato_desc"])
	elif bool(plantilla.get("es_porcentaje", false)):
		var pct_mostrado: int = roundi(base * mult_val)
		carta["valor_final"] = float(pct_mostrado) / 100.0
		carta["desc"] = String(plantilla["formato_desc"]) % pct_mostrado
	else:
		var entero_mostrado: int = max(1, roundi(base * mult_val))
		carta["valor_final"] = float(entero_mostrado)
		if String(plantilla["formato_desc"]).contains("%d"):
			carta["desc"] = String(plantilla["formato_desc"]) % entero_mostrado
		else:
			carta["desc"] = String(plantilla["formato_desc"])
			
	carta["coste_base_rareza"] = roundi(float(plantilla.get("coste", 10)) * mult_coste)
	return carta

func generar_cartas_tienda() -> void:
	cartas_actuales.clear()
	
	var torretas_validas: Array[String] = ["basica", "todas"]
	for t: String in GameManager.torretas_construidas:
		if int(GameManager.torretas_construidas[t]) > 0 and not (t in torretas_validas):
			torretas_validas.append(t)
	for t: String in GameManager.arsenal_equipado:
		if t != "" and not (t in torretas_validas):
			torretas_validas.append(t)
			
	var pool_ataque: Array[Dictionary] = []
	var pool_general: Array[Dictionary] = []
	var pool_dificultad: Array[Dictionary] = []
	
	for plantilla: Dictionary in POOL_CARTAS:
		var id: String = String(plantilla["id"])
		if id == "gen_slots_deck" and GameManager.max_slots_deck >= 16:
			continue
		if id == "gen_oleadas" and GameManager.max_oleadas_simultaneas >= 10:
			continue
			
		var rareza: String = sortear_rareza(plantilla)
		var candidato: Dictionary = instanciar_carta_con_rareza(plantilla, rareza)
		
		if id != "gen_slots_deck":
			var idx_en_deck: int = GameManager.obtener_indice_carta_en_deck(id)
			if idx_en_deck >= 0:
				var rareza_equipada: String = String(GameManager.deck_cartas[idx_en_deck].get("rareza", "comun"))
				if GameManager.obtener_orden_rareza(rareza) <= GameManager.obtener_orden_rareza(rareza_equipada):
					continue
					
		var cat: String = String(plantilla["cat"])
		if cat == "ataque":
			if String(plantilla["torreta"]) in torretas_validas:
				pool_ataque.append(candidato)
		elif cat == "general":
			pool_general.append(candidato)
		elif cat == "dificultad":
			pool_dificultad.append(candidato)
			
	pool_ataque.shuffle()
	pool_general.shuffle()
	pool_dificultad.shuffle()
	
	var cant_ataque: int = min(2, pool_ataque.size())
	for i in range(cant_ataque):
		cartas_actuales.append(pool_ataque[i])
		
	var cant_general: int = min(2, pool_general.size())
	for i in range(cant_general):
		cartas_actuales.append(pool_general[i])
		
	if pool_dificultad.size() > 0:
		cartas_actuales.append(pool_dificultad[0])

func calcular_precio_carta(carta: Dictionary) -> int:
	var coste_base: float = float(carta.get("coste_base_rareza", 10))
	if coste_base <= 0.0:
		return 0
		
	var escalado_exponencial: float = pow(1.26, GameManager.cartas_compradas_totales)
	var oleada_ref: int = max(0, GameManager.ultima_oleada_lanzada - 1)
	var escalado_oleada: float = 1.0 + (float(oleada_ref) * 0.04)
	var recargo_combate: float = GameManager.obtener_multiplicador_tienda()
	
	return max(1, roundi(coste_base * escalado_exponencial * escalado_oleada * recargo_combate))

func actualizar_vista() -> void:
	if not visible:
		return
		
	var aviso_peligro: String = "  |  ⚠️ EN COMBATE (+15%)" if GameManager.esta_en_combate() else "  |  ✅ Zona Segura"
	var texto_deck: String = "  |  Deck: " + str(GameManager.deck_cartas.size()) + "/" + str(GameManager.max_slots_deck)
	label_estado_tienda.text = "Oro: " + str(GameManager.oro) + texto_deck + aviso_peligro
	
	for hijo in contenedor_cartas.get_children():
		hijo.queue_free()
		
	for i in range(cartas_actuales.size()):
		var carta: Dictionary = cartas_actuales[i]
		var rareza: String = String(carta.get("rareza", "comun"))
		var info_r: Dictionary = GameManager.RAREZAS_INFO[rareza]
		var color_r: Color = info_r["color"]
		
		var panel_carta := PanelContainer.new()
		panel_carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor_cartas.add_child(panel_carta)
		
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		panel_carta.add_child(vb)
		
		var lbl_cat := Label.new()
		lbl_cat.text = "[" + String(info_r["nombre"]).to_upper() + " - " + String(carta["cat"]).to_upper() + "]"
		lbl_cat.add_theme_color_override("font_color", color_r)
		vb.add_child(lbl_cat)
		
		var lbl_tit := Label.new()
		lbl_tit.text = String(carta["titulo"])
		lbl_tit.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl_tit.add_theme_font_size_override("font_size", 17)
		lbl_tit.add_theme_color_override("font_color", color_r)
		vb.add_child(lbl_tit)
		
		var lbl_desc := Label.new()
		lbl_desc.text = String(carta["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(lbl_desc)
		
		var btn_comprar := Button.new()
		var id_carta: String = String(carta["id"])
		var es_mejora: bool = GameManager.obtener_indice_carta_en_deck(id_carta) >= 0
		
		if bool(carta.get("comprada", false)):
			btn_comprar.text = "EQUIPADA"
			btn_comprar.disabled = true
		elif not GameManager.puede_equipar_o_mejorar_carta(carta):
			btn_comprar.text = "DECK LLENO (" + str(GameManager.deck_cartas.size()) + "/" + str(GameManager.max_slots_deck) + ")"
			btn_comprar.disabled = true
		else:
			var precio: int = calcular_precio_carta(carta)
			var prefijo: String = "Mejorar" if es_mejora else "Comprar"
			btn_comprar.text = (prefijo + " (" + str(precio) + " Oro)") if precio > 0 else "Aceptar Pacto (Gratis)"
			btn_comprar.disabled = GameManager.oro < precio
			btn_comprar.pressed.connect(func(): comprar_carta(i))
		vb.add_child(btn_comprar)
		
	var precio_reroll: int = roundi(float(coste_reroll_actual) * GameManager.obtener_multiplicador_tienda())
	boton_reroll.text = "Refrescar Cartas (" + str(precio_reroll) + " Oro)"
	boton_reroll.disabled = GameManager.oro < precio_reroll
	
	var precio_parcial: int = obtener_coste_reroll_parcial()
	boton_reroll_parcial.text = "Renovar No Compradas (" + str(precio_parcial) + " Oro)"
	boton_reroll_parcial.disabled = GameManager.oro < precio_parcial
	
	actualizar_vista_deck()
	actualizar_vista_herreria()
	actualizar_vista_cuartel()

func actualizar_vista_herreria() -> void:
	for hijo in contenedor_herreria.get_children():
		hijo.queue_free()
		
	var lbl_intro := Label.new()
	lbl_intro.text = "Mejora tus armas obtenidas (Teclas [1]-[4] en combate | Las armas de fuego se obtienen de Jefes en rondas 10, 20, 30...):"
	lbl_intro.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	contenedor_herreria.add_child(lbl_intro)
	
	var fila_armas := HBoxContainer.new()
	fila_armas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila_armas.add_theme_constant_override("separation", 12)
	contenedor_herreria.add_child(fila_armas)
	
	for idx in range(GameManager.ORDEN_ARMAS.size()):
		var tipo: String = GameManager.ORDEN_ARMAS[idx]
		var info: Dictionary = GameManager.ARMAS[tipo]
		var desbloqueada: bool = tipo in GameManager.armas_desbloqueadas
		var equipada: bool = (GameManager.arma_equipada == tipo)
		
		var tarjeta := PanelContainer.new()
		tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila_armas.add_child(tarjeta)
		
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		tarjeta.add_child(vb)
		
		var lbl_tit := Label.new()
		lbl_tit.text = "[" + str(idx + 1) + "] " + String(info["nombre"])
		lbl_tit.add_theme_font_size_override("font_size", 18)
		lbl_tit.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0) if equipada else (Color.WHITE if desbloqueada else Color(0.55, 0.55, 0.6)))
		vb.add_child(lbl_tit)
		
		var stats: Dictionary = GameManager.obtener_estadisticas_arma(tipo)
		var niv_d: int = int(GameManager.niveles_arma_danio.get(tipo, 0))
		var niv_c: int = int(GameManager.niveles_arma_cadencia.get(tipo, 0))
		var perdigones: int = int(stats["perdigones"])
		
		var texto_danio: String = ""
		if int(stats["danio_min"]) != int(stats["danio_max"]):
			texto_danio = str(stats["danio_min"]) + " - " + str(stats["danio_max"])
		else:
			texto_danio = str(stats["danio_proyectil"]) + (" x" + str(perdigones) if perdigones > 1 else "")
			
		var tipo_alcance: String = "Cuerpo a cuerpo" if bool(info.get("es_melee", false)) else "Distancia"
		var hitos_act: int = int(stats.get("hitos", 0))
		var prox_hito: int = (hitos_act + 1) * 5
		var perf_arma: int = int(stats.get("bonus_perforacion", 0))
		var cad_arma: int = int(stats.get("bonus_cadena", 0))
		
		var txt_hitos: String = "Hitos Nv.5: " + str(hitos_act) + " (Próx. Nv." + str(prox_hito) + ")"
		var extras_hito: Array[String] = []
		if hitos_act > 0:
			extras_hito.append("x%.2f Daño" % pow(1.85, float(hitos_act)))
		if perf_arma > 0:
			extras_hito.append("+" + str(perf_arma) + " Perf.")
		if cad_arma > 0:
			extras_hito.append("+" + str(cad_arma) + " Cadena")
		if not extras_hito.is_empty():
			txt_hitos += "\n[" + ", ".join(extras_hito) + "]"
		
		var lbl_stats := Label.new()
		lbl_stats.text = (
			"Tipo: " + tipo_alcance + "\n" +
			"Daño: " + texto_danio + "\n" +
			"Cadencia: " + ("%.2f" % float(stats["disparos_seg"])) + " atq/s\n" +
			"DPS Est.: " + ("%.1f" % float(stats["dps_estimado"])) + "\n" +
			txt_hitos
		)
		lbl_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(lbl_stats)
		
		if not desbloqueada:
			var pct_boss: int = roundi(float(info["prob_boss"]) * 100.0)
			var btn_bloqueada := Button.new()
			btn_bloqueada.custom_minimum_size = Vector2(0, 52)
			btn_bloqueada.text = "BLOQUEADA\n(Drop Jefe R.10+: " + str(pct_boss) + "%)"
			btn_bloqueada.disabled = true
			vb.add_child(btn_bloqueada)
		else:
			var coste_d: int = GameManager.obtener_coste_mejora_arma(tipo, "danio")
			var btn_d := Button.new()
			btn_d.text = "Daño Nv." + str(niv_d) + " -> " + str(niv_d + 1) + " (" + str(coste_d) + " Oro)"
			btn_d.disabled = GameManager.oro < coste_d
			btn_d.pressed.connect(func(): GameManager.mejorar_arma(tipo, "danio"))
			vb.add_child(btn_d)
			
			var coste_c: int = GameManager.obtener_coste_mejora_arma(tipo, "cadencia")
			var btn_c := Button.new()
			btn_c.text = "Vel. Atq Nv." + str(niv_c) + " -> " + str(niv_c + 1) + " (" + str(coste_c) + " Oro)"
			btn_c.disabled = GameManager.oro < coste_c
			btn_c.pressed.connect(func(): GameManager.mejorar_arma(tipo, "cadencia"))
			vb.add_child(btn_c)
			
			var btn_eq := Button.new()
			btn_eq.text = "EQUIPADA EN MANO" if equipada else "Equipar [" + str(idx + 1) + "]"
			btn_eq.disabled = equipada
			btn_eq.pressed.connect(func(): GameManager.equipar_arma(tipo))
			vb.add_child(btn_eq)

func actualizar_vista_presets() -> void:
	for hijo in contenedor_presets.get_children():
		hijo.queue_free()
		
	var lbl_p := Label.new()
	lbl_p.text = "Presets de Mazo:"
	lbl_p.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	contenedor_presets.add_child(lbl_p)
	
	for p_idx in range(GameManager.MAX_PRESETS_DECK):
		var preset_actual: Array = GameManager.presets_deck[p_idx] if p_idx < GameManager.presets_deck.size() else []
		var tiene_datos: bool = not preset_actual.is_empty()
		
		var btn_cargar := Button.new()
		btn_cargar.text = "Cargar Mazo " + str(p_idx + 1) + (" (" + str(preset_actual.size()) + ")" if tiene_datos else " [Vacío]")
		btn_cargar.disabled = not tiene_datos
		btn_cargar.pressed.connect(func():
			GameManager.cargar_preset_deck(p_idx)
		)
		contenedor_presets.add_child(btn_cargar)
		
		var btn_guardar := Button.new()
		btn_guardar.text = "Guardar #" + str(p_idx + 1)
		btn_guardar.disabled = GameManager.deck_cartas.is_empty()
		btn_guardar.pressed.connect(func():
			GameManager.guardar_preset_deck(p_idx)
		)
		contenedor_presets.add_child(btn_guardar)

func actualizar_vista_deck() -> void:
	actualizar_vista_presets()
	label_titulo_deck.text = "TU DECK EQUIPADO (" + str(GameManager.deck_cartas.size()) + " / " + str(GameManager.max_slots_deck) + " ranuras):"
	
	for hijo in contenedor_deck.get_children():
		hijo.queue_free()
		
	if GameManager.deck_cartas.is_empty():
		var lbl_vacio := Label.new()
		lbl_vacio.text = "No tienes cartas equipadas todavía. Compra mejoras arriba para llenar tu Deck."
		lbl_vacio.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
		contenedor_deck.add_child(lbl_vacio)
		return
		
	var total_cartas: int = GameManager.deck_cartas.size()
	for idx in range(total_cartas):
		var carta: Dictionary = GameManager.deck_cartas[idx]
		var rareza: String = String(carta.get("rareza", "comun"))
		var info_r: Dictionary = GameManager.RAREZAS_INFO[rareza]
		var color_r: Color = info_r["color"]
		
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(220, 102)
		contenedor_deck.add_child(slot_panel)
		
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		slot_panel.add_child(vb)
		
		var lbl_nom := Label.new()
		lbl_nom.text = str(idx + 1) + ". " + String(carta["titulo"]) + " [" + String(info_r["nombre"]) + "]"
		lbl_nom.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl_nom.add_theme_font_size_override("font_size", 13)
		lbl_nom.add_theme_color_override("font_color", color_r)
		vb.add_child(lbl_nom)
		
		var lbl_ef := Label.new()
		lbl_ef.text = String(carta["desc"])
		lbl_ef.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl_ef.add_theme_font_size_override("font_size", 12)
		lbl_ef.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(lbl_ef)
		
		var fila_acciones := HBoxContainer.new()
		fila_acciones.add_theme_constant_override("separation", 4)
		vb.add_child(fila_acciones)
		
		var btn_izq := Button.new()
		btn_izq.text = "◀"
		btn_izq.add_theme_font_size_override("font_size", 11)
		btn_izq.disabled = idx <= 0
		btn_izq.pressed.connect(func():
			GameManager.mover_carta_en_deck(idx, idx - 1)
		)
		fila_acciones.add_child(btn_izq)
		
		var btn_der := Button.new()
		btn_der.text = "▶"
		btn_der.add_theme_font_size_override("font_size", 11)
		btn_der.disabled = idx >= total_cartas - 1
		btn_der.pressed.connect(func():
			GameManager.mover_carta_en_deck(idx, idx + 1)
		)
		fila_acciones.add_child(btn_der)
		
		var recupero_oro: int = GameManager.obtener_oro_reciclaje_carta(carta)
		var btn_descartar := Button.new()
		btn_descartar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_descartar.text = ("Reciclar (+" + str(recupero_oro) + "g)") if recupero_oro > 0 else "Descartar"
		btn_descartar.add_theme_font_size_override("font_size", 11)
		btn_descartar.pressed.connect(func():
			GameManager.descartar_carta_del_deck(idx)
		)
		fila_acciones.add_child(btn_descartar)

func obtener_coste_reroll_parcial() -> int:
	var base_parcial: float = max(2.0, float(coste_reroll_actual) * 0.6)
	return max(2, roundi(base_parcial * GameManager.obtener_multiplicador_tienda()))

func comprar_carta(indice: int) -> void:
	var carta: Dictionary = cartas_actuales[indice]
	if not GameManager.puede_equipar_o_mejorar_carta(carta):
		return
	var precio: int = calcular_precio_carta(carta)
	if not GameManager.gastar_oro(precio):
		return
		
	if GameManager.equipar_carta_en_deck(carta):
		carta["comprada"] = true
		actualizar_vista()

func _on_reroll_pressed() -> void:
	var precio: int = roundi(float(coste_reroll_actual) * GameManager.obtener_multiplicador_tienda())
	if GameManager.gastar_oro(precio):
		coste_reroll_actual += 4
		generar_cartas_tienda()
		actualizar_vista()

func _on_reroll_parcial_pressed() -> void:
	var precio: int = obtener_coste_reroll_parcial()
	if not GameManager.gastar_oro(precio):
		return
	var oferta_fresca: Array[Dictionary] = []
	var respaldo: Array[Dictionary] = cartas_actuales.duplicate(true)
	generar_cartas_tienda()
	oferta_fresca = cartas_actuales.duplicate(true)
	cartas_actuales.clear()
	
	var idx_fresco: int = 0
	for i in range(respaldo.size()):
		if bool(respaldo[i].get("comprada", false)):
			cartas_actuales.append(respaldo[i])
		elif idx_fresco < oferta_fresca.size():
			cartas_actuales.append(oferta_fresca[idx_fresco])
			idx_fresco += 1
		else:
			cartas_actuales.append(respaldo[i])
			
	coste_reroll_actual += 2
	actualizar_vista()

func res_respaldo_size(arr: Array[Dictionary]) -> int:
	return arr.size()

func actualizar_vista_cuartel() -> void:
	for hijo in contenedor_cuartel.get_children():
		hijo.queue_free()
		
	var aviso := Label.new()
	if GameManager.esta_en_combate():
		aviso.text = "⚠️ BLOQUEADO EN COMBATE: No puedes reorganizar tu arsenal mientras hay oleadas activas."
		contenedor_cuartel.add_child(aviso)
		return
		
	aviso.text = "Ranuras de Arsenal de Torretas (Haz clic en una ranura para rotar entre tus torretas desbloqueadas):"
	contenedor_cuartel.add_child(aviso)
	
	for slot in range(4):
		var fila := HBoxContainer.new()
		contenedor_cuartel.add_child(fila)
		
		var tipo_actual: String = GameManager.arsenal_equipado[slot]
		var nombre_actual: String = String(GameManager.TORRETAS[tipo_actual]["nombre"]) if tipo_actual != "" else "[Ranura Vacía]"
		
		var btn_slot := Button.new()
		btn_slot.custom_minimum_size = Vector2(380, 42)
		btn_slot.text = "Ranura " + str(slot + 1) + ": " + nombre_actual + "  (Clic para cambiar)"
		btn_slot.pressed.connect(func():
			rotar_torreta_en_slot(slot)
			actualizar_vista_cuartel()
		)
		fila.add_child(btn_slot)

func rotar_torreta_en_slot(slot: int) -> void:
	var opciones: Array[String] = [""]
	opciones.append_array(GameManager.torretas_desbloqueadas)
	var actual: String = GameManager.arsenal_equipado[slot]
	var idx: int = opciones.find(actual)
	var siguiente: String = opciones[(idx + 1) % opciones.size()]
	GameManager.arsenal_equipado[slot] = siguiente
	if GameManager.torreta_seleccionada == actual:
		GameManager.seleccionar_torreta("")
