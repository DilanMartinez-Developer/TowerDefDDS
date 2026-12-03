class_name RuedaTorretas
extends Control

const RADIO_EXTERIOR: float = 210.0
const RADIO_INTERIOR: float = 65.0

var activa: bool = false
var sector_resaltado: int = -1 # -1 = centro (ninguna), 0..3 = las 4 ranuras

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if GameManager.esta_game_over:
		if activa:
			cerrar_rueda(false)
		return
		
	if Input.is_action_just_pressed("rueda_torretas"):
		abrir_rueda()
	elif Input.is_action_just_released("rueda_torretas") and activa:
		cerrar_rueda(true)
		
	if activa:
		actualizar_sector_mouse()
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not activa:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			sector_resaltado = (sector_resaltado + 1) % 4
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			sector_resaltado = (sector_resaltado + 3) % 4
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cerrar_rueda(false)
			GameManager.seleccionar_torreta("")
			get_viewport().set_input_as_handled()

func abrir_rueda() -> void:
	activa = true
	visible = true
	sector_resaltado = -1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().warp_mouse(size / 2.0)

func cerrar_rueda(aplicar_seleccion: bool) -> void:
	activa = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if aplicar_seleccion:
		if sector_resaltado >= 0 and sector_resaltado < 4:
			var tipo_en_ranura: String = GameManager.arsenal_equipado[sector_resaltado]
			if tipo_en_ranura != "":
				GameManager.seleccionar_torreta(tipo_en_ranura)
		else:
			GameManager.seleccionar_torreta("")

func actualizar_sector_mouse() -> void:
	var centro: Vector2 = size / 2.0
	var pos_mouse: Vector2 = get_local_mouse_position()
	var vector: Vector2 = pos_mouse - centro
	var distancia: float = vector.length()
	
	if distancia < RADIO_INTERIOR:
		sector_resaltado = -1
		return
		
	var angulo: float = rad_to_deg(atan2(vector.y, vector.x)) + 90.0
	if angulo < 0.0:
		angulo += 360.0
		
	if angulo >= 315.0 or angulo < 45.0:
		sector_resaltado = 0
	elif angulo >= 45.0 and angulo < 135.0:
		sector_resaltado = 1
	elif angulo >= 135.0 and angulo < 225.0:
		sector_resaltado = 2
	else:
		sector_resaltado = 3

func _draw() -> void:
	if not activa:
		return
		
	var centro: Vector2 = size / 2.0
	var fuente: Font = ThemeDB.fallback_font
	
	for i in range(4):
		var angulo_central: float = deg_to_rad(-90.0 + (i * 90.0))
		var angulo_inicio: float = angulo_central - deg_to_rad(43.0)
		var angulo_fin: float = angulo_central + deg_to_rad(43.0)
		
		var es_resaltado: bool = (sector_resaltado == i)
		var color_sector: Color = Color(0.15, 0.18, 0.22, 0.85)
		if es_resaltado:
			color_sector = Color(0.25, 0.45, 0.65, 0.95)
			
		dibujar_sector_anillo(centro, RADIO_INTERIOR, RADIO_EXTERIOR, angulo_inicio, angulo_fin, color_sector)
		
		var pos_texto: Vector2 = centro + Vector2(cos(angulo_central), sin(angulo_central)) * ((RADIO_INTERIOR + RADIO_EXTERIOR) * 0.5)
		var tipo: String = GameManager.arsenal_equipado[i]
		
		if tipo != "" and GameManager.TORRETAS.has(tipo):
			var info: Dictionary = GameManager.TORRETAS[tipo]
			var coste: int = GameManager.obtener_coste_torreta(tipo)
			var actuales: int = GameManager.obtener_cantidad_construida(tipo)
			var limite: int = GameManager.obtener_limite_torreta(tipo)
			var hay_cupo: bool = actuales < limite
			var puede_pagar: bool = GameManager.oro >= coste and hay_cupo
			
			var nombre: String = String(info["nombre"])
			var texto_cupo: String = str(actuales) + "/" + str(limite)
			var texto_precio: String = (str(coste) + " Oro") if hay_cupo else "LÍMITE MÁX"
			var color_precio: Color = Color(0.3, 1.0, 0.4) if puede_pagar else Color(1.0, 0.35, 0.35)
			
			draw_string(fuente, pos_texto + Vector2(-55, -14), nombre, HORIZONTAL_ALIGNMENT_CENTER, 110, 14, Color.WHITE)
			draw_string(fuente, pos_texto + Vector2(-55, 4), texto_cupo, HORIZONTAL_ALIGNMENT_CENTER, 110, 13, Color(0.8, 0.9, 1.0))
			draw_string(fuente, pos_texto + Vector2(-55, 22), texto_precio, HORIZONTAL_ALIGNMENT_CENTER, 110, 15, color_precio)
		else:
			draw_string(fuente, pos_texto + Vector2(-45, 5), "[Vacío]", HORIZONTAL_ALIGNMENT_CENTER, 90, 14, Color(0.6, 0.6, 0.6))

	var color_centro: Color = Color(0.35, 0.15, 0.15, 0.9) if sector_resaltado == -1 else Color(0.1, 0.1, 0.1, 0.85)
	draw_circle(centro, RADIO_INTERIOR - 4.0, color_centro)
	draw_string(fuente, centro + Vector2(-45, 5), "Ninguna", HORIZONTAL_ALIGNMENT_CENTER, 90, 15, Color.WHITE)

func dibujar_sector_anillo(centro: Vector2, r_in: float, r_out: float, a_start: float, a_end: float, color: Color) -> void:
	var puntos: PackedVector2Array = PackedVector2Array()
	var pasos: int = 24
	
	for i in range(pasos + 1):
		var a: float = lerp(a_start, a_end, float(i) / pasos)
		puntos.append(centro + Vector2(cos(a), sin(a)) * r_out)
		
	for i in range(pasos, -1, -1):
		var a: float = lerp(a_start, a_end, float(i) / pasos)
		puntos.append(centro + Vector2(cos(a), sin(a)) * r_in)
		
	draw_colored_polygon(puntos, color)






