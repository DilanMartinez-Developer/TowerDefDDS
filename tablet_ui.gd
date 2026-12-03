class_name TabletUI
extends PanelContainer

var tabla_torretas: GridContainer
var grid_efectos: GridContainer
var grid_globales: GridContainer
var label_modo: Label

func _init() -> void:
	custom_minimum_size = Vector2(1280, 800)
	size = Vector2(1280, 800)
	
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.04, 0.07, 0.11, 1.0)
	estilo.border_color = Color(0.25, 0.75, 1.0, 1.0)
	estilo.set_border_width_all(8)
	estilo.set_content_margin_all(26)
	add_theme_stylebox_override("panel", estilo)
	
	construir_contenido()

func _ready() -> void:
	GameManager.torretas_cambiadas.connect(actualizar_datos)
	GameManager.armas_cambiadas.connect(actualizar_datos)
	GameManager.arma_equipada_cambiada.connect(func(_t: String): actualizar_datos())
	GameManager.estadisticas_actualizadas.connect(actualizar_datos)
	GameManager.deck_actualizado.connect(actualizar_datos)
	GameManager.oro_cambiado.connect(func(_o: int): actualizar_datos())
	actualizar_datos()

func construir_contenido() -> void:
	var pantalla := VBoxContainer.new()
	pantalla.add_theme_constant_override("separation", 16)
	add_child(pantalla)
	
	var barra_sup := HBoxContainer.new()
	pantalla.add_child(barra_sup)
	
	var lbl_header := Label.new()
	lbl_header.text = "◈ TERMINAL TÁCTICA v2.7"
	lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_header.add_theme_font_size_override("font_size", 28)
	lbl_header.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
	barra_sup.add_child(lbl_header)
	
	label_modo = Label.new()
	label_modo.text = "[Clic Izq.] Zoom Pantalla  |  [TAB] Guardar"
	label_modo.add_theme_font_size_override("font_size", 21)
	label_modo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	barra_sup.add_child(label_modo)
	
	pantalla.add_child(HSeparator.new())
	
	var lbl_sec1 := Label.new()
	lbl_sec1.text = "ARMAMENTO Y TORRETAS (VALORES EN VIVO)"
	lbl_sec1.add_theme_font_size_override("font_size", 22)
	lbl_sec1.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	pantalla.add_child(lbl_sec1)
	
	tabla_torretas = GridContainer.new()
	tabla_torretas.columns = 7
	tabla_torretas.add_theme_constant_override("h_separation", 20)
	tabla_torretas.add_theme_constant_override("v_separation", 10)
	pantalla.add_child(tabla_torretas)
	
	pantalla.add_child(HSeparator.new())
	
	var columnas_inf := HBoxContainer.new()
	columnas_inf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columnas_inf.add_theme_constant_override("separation", 28)
	pantalla.add_child(columnas_inf)
	
	var panel_izq := PanelContainer.new()
	panel_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columnas_inf.add_child(panel_izq)
	
	var vb_izq := VBoxContainer.new()
	vb_izq.add_theme_constant_override("separation", 12)
	panel_izq.add_child(vb_izq)
	
	var tit_izq := Label.new()
	tit_izq.text = "EFECTOS DE IMPACTO"
	tit_izq.add_theme_font_size_override("font_size", 22)
	tit_izq.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35))
	vb_izq.add_child(tit_izq)
	
	grid_efectos = GridContainer.new()
	grid_efectos.columns = 2
	grid_efectos.add_theme_constant_override("h_separation", 18)
	grid_efectos.add_theme_constant_override("v_separation", 10)
	vb_izq.add_child(grid_efectos)
	
	var panel_der := PanelContainer.new()
	panel_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columnas_inf.add_child(panel_der)
	
	var vb_der := VBoxContainer.new()
	vb_der.add_theme_constant_override("separation", 12)
	panel_der.add_child(vb_der)
	
	var tit_der := Label.new()
	tit_der.text = "ECONOMÍA, JUGADOR Y PACTOS"
	tit_der.add_theme_font_size_override("font_size", 22)
	tit_der.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	vb_der.add_child(tit_der)
	
	grid_globales = GridContainer.new()
	grid_globales.columns = 2
	grid_globales.add_theme_constant_override("h_separation", 18)
	grid_globales.add_theme_constant_override("v_separation", 10)
	vb_der.add_child(grid_globales)

func establecer_texto_ayuda(en_zoom: bool) -> void:
	if label_modo:
		label_modo.text = "[Clic Izq.] Bajar a la mano  |  [TAB] Guardar" if en_zoom else "[Clic Izq.] Zoom Pantalla  |  [TAB] Guardar"

func actualizar_datos() -> void:
	if not tabla_torretas:
		return
		
	for hijo in tabla_torretas.get_children():
		hijo.queue_free()
		
	var cabeceras: Array[String] = ["Unidad / Arma", "Cant.", "Daño/Golpe", "Atq/s", "Alcance", "Daño Total", "DPS Est."]
	for col: String in cabeceras:
		var lbl := Label.new()
		lbl.text = col
		lbl.add_theme_font_size_override("font_size", 21)
		lbl.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if col != "Unidad / Arma":
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tabla_torretas.add_child(lbl)
		
	var total_cant: int = 0
	var total_danio: int = 0
	var total_dps: float = 0.0
	
	for tipo: String in GameManager.TORRETAS.keys():
		var stats: Dictionary = GameManager.obtener_estadisticas_torreta(tipo)
		var cant: int = int(stats["cantidad"])
		var danio_bala: int = int(stats["danio_bala"])
		var disp_seg: float = float(stats["disparos_seg"])
		var alcance: float = float(stats["alcance"])
		var danio_tot: int = int(stats["danio_total"])
		var dps: float = float(stats["dps_estimado"])
		
		if not (tipo in GameManager.torretas_desbloqueadas) and cant == 0 and danio_tot == 0:
			continue
			
		total_cant += cant
		total_danio += danio_tot
		total_dps += dps
		
		var limite: int = GameManager.obtener_limite_torreta(tipo)
		var nombre: String = String(GameManager.TORRETAS[tipo]["nombre"])
		var celdas: Array[String] = [
			nombre,
			str(cant) + "/" + str(limite),
			str(danio_bala),
			"%.2f/s" % disp_seg,
			"%.1fm" % alcance,
			str(danio_tot),
			"%.1f" % dps
		]
		agregar_fila(tabla_torretas, celdas, Color.WHITE)
		
	for id_arma: String in GameManager.armas_desbloqueadas:
		var info_a: Dictionary = GameManager.ARMAS[id_arma]
		var stats_a: Dictionary = GameManager.obtener_estadisticas_arma(id_arma)
		var danio_p: int = int(stats_a["danio_proyectil"])
		var perd: int = int(stats_a["perdigones"])
		var disp_a: float = float(stats_a["disparos_seg"])
		var danio_tot_a: int = int(stats_a["danio_total"])
		var dps_a: float = float(stats_a["dps_estimado"])
		var es_eq: bool = (GameManager.arma_equipada == id_arma)
		
		total_danio += danio_tot_a
		if es_eq:
			total_dps += dps_a
			
		var nombre_a: String = String(info_a["nombre"])
		var txt_danio_a: String = ""
		if int(stats_a["danio_min"]) != int(stats_a["danio_max"]):
			txt_danio_a = str(stats_a["danio_min"]) + "-" + str(stats_a["danio_max"])
		else:
			txt_danio_a = str(danio_p) + ("x" + str(perd) if perd > 1 else "")
		var txt_alc: String = "Melee" if bool(info_a.get("es_melee", false)) else "Manual"
		
		agregar_fila(
			tabla_torretas,
			[nombre_a, "EQUIP" if es_eq else "-", txt_danio_a, "%.2f/s" % disp_a, txt_alc, str(danio_tot_a), "%.1f" % dps_a],
			Color(0.55, 0.88, 1.0)
		)
		
	agregar_fila(
		tabla_torretas,
		["TOTAL ACTIVO", str(total_cant), "-", "-", "-", str(total_danio), "%.1f" % total_dps],
		Color(0.4, 1.0, 0.5)
	)
	
	for hijo in grid_efectos.get_children():
		hijo.queue_free()
		
	var pct_crit: int = roundi(clamp(GameManager.prob_critico_global, 0.0, 1.0) * 100.0)
	agregar_par(grid_efectos, "Prob. Crítico:", str(pct_crit) + "%", Color(1.0, 0.85, 0.25))
	agregar_par(grid_efectos, "Mult. Crítico:", "x%.1f" % GameManager.mult_danio_critico, Color(1.0, 0.85, 0.25))
	agregar_par(grid_efectos, "Veneno (3s):", str(GameManager.danio_veneno_por_segundo) + " /s", Color(0.45, 1.0, 0.45))
	agregar_par(grid_efectos, "Perforación:", str(GameManager.perforacion_balas) + " enem.", Color(0.45, 0.85, 1.0))
	agregar_par(grid_efectos, "Rebote Cadena:", str(GameManager.rebotes_cadena) + " saltos", Color(0.8, 0.5, 1.0))
	
	for hijo in grid_globales.get_children():
		hijo.queue_free()
		
	var pct_oro: int = roundi((GameManager.mult_oro_ganado - 1.0) * 100.0)
	var pct_vel: int = roundi((GameManager.mult_velocidad_jugador - 1.0) * 100.0)
	var pct_desc: int = roundi((1.0 - GameManager.mult_coste_torretas) * 100.0)
	var pct_vida_ene: int = roundi((GameManager.mult_vida_enemigos - 1.0) * 100.0)
	var pct_vel_ene: int = roundi((GameManager.mult_velocidad_enemigos - 1.0) * 100.0)
	
	agregar_par(grid_globales, "Bonus de Oro:", ("+" if pct_oro >= 0 else "") + str(pct_oro) + "%", Color(1.0, 0.9, 0.3))
	agregar_par(grid_globales, "Vel. Jugador:", ("+" if pct_vel >= 0 else "") + str(pct_vel) + "%", Color.WHITE)
	agregar_par(grid_globales, "Desc. Torretas:", str(pct_desc) + "%", Color.WHITE)
	agregar_par(grid_globales, "Deck Cartas:", str(GameManager.deck_cartas.size()) + " / " + str(GameManager.max_slots_deck), Color(0.65, 0.85, 1.0))
	agregar_par(grid_globales, "Pactos (HP/Vel):", "+" + str(pct_vida_ene) + "% / +" + str(pct_vel_ene) + "%", Color(1.0, 0.45, 0.45))
	agregar_par(grid_globales, "Reliquias Jefe:", str(GameManager.reliquias_run.size()) + " activas", Color(1.0, 0.85, 0.25))
	agregar_par(grid_globales, "Récord (Ol. / Jefes):", "#" + str(GameManager.record_oleada_maxima) + " / " + str(GameManager.record_jefes_run), Color(0.45, 1.0, 0.65))

func agregar_fila(grid: GridContainer, celdas: Array[String], color: Color) -> void:
	for i in range(celdas.size()):
		var lbl := Label.new()
		lbl.text = celdas[i]
		lbl.add_theme_font_size_override("font_size", 21)
		lbl.add_theme_color_override("font_color", color)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i > 0:
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(lbl)

func agregar_par(grid: GridContainer, clave: String, valor: String, color_valor: Color) -> void:
	var lbl_k := Label.new()
	lbl_k.text = clave
	lbl_k.add_theme_font_size_override("font_size", 21)
	lbl_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_k.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
	grid.add_child(lbl_k)
	
	var lbl_v := Label.new()
	lbl_v.text = valor
	lbl_v.add_theme_font_size_override("font_size", 21)
	lbl_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_v.add_theme_color_override("font_color", color_valor)
	grid.add_child(lbl_v)
