extends PathFollow3D

signal enemigo_dividido(hijos: Array[Node])

@export var velocidad: float = 4.0
@export var vida_maxima: int = 100
@export var recompensa_oro: int = 1

@onready var cuerpo: CharacterBody3D = $Cuerpo
@onready var malla_visual: CSGCylinder3D = $Cuerpo/CSGCylinder3D
@onready var barra_progreso: ProgressBar = $Cuerpo/SubViewport/BarraVidaUI/ProgressBar
@onready var texto_vida: Label = $Cuerpo/SubViewport/BarraVidaUI/TextoVida

var tipo_enemigo: String = "basico"
var vida_actual: int
var es_boss: bool = false
var oleada_origen: int = 1
var color_base_material := Color(0.9, 0.15, 0.15)
var material_enemigo: StandardMaterial3D

var tiempo_hit_flash: float = 0.0
var es_enemigo_dorado: bool = false

# --- ARQUETIPOS ESPECIALES (RONDAS 8+) ---
var armadura_plana: int = 0
var es_medico: bool = false
var acumulador_pulso_medico: float = 0.0
const INTERVALO_PULSO_MEDICO: float = 3.5
const RADIO_PULSO_MEDICO: float = 4.8

var esta_marcado: bool = false
var marcador_3d: Label3D = null

# --- ESTADO DE VENENO (DoT) ---
var veneno_danio_tick: int = 0
var veneno_tiempo_restante: float = 0.0
var veneno_acumulador_tick: float = 0.0
var veneno_origen_torreta: String = ""
var veneno_torreta_emisora: Node3D = null

# --- ESTADO DE RALENTIZACIÓN (CRIO) ---
var ralentizacion_factor: float = 0.0
var ralentizacion_tiempo: float = 0.0

func _ready() -> void:
	vida_actual = vida_maxima
	actualizar_barra_vida()

func _exit_tree() -> void:
	establecer_marcado(false)

func configurar_tipo(tipo: String, numero_oleada: int = 1, como_boss: bool = false) -> void:
	tipo_enemigo = tipo
	oleada_origen = numero_oleada
	es_boss = como_boss
	es_enemigo_dorado = (tipo == "dorado")
	armadura_plana = 0
	es_medico = false
	material_enemigo = StandardMaterial3D.new()
	
	var vida_base: float = 100.0
	var oro_base: float = 1.0
	var escala_visual_extra := Vector3.ONE
	
	match tipo:
		"basico":
			velocidad = 4.0
			vida_base = 100.0
			oro_base = 1.0
			scale = Vector3.ONE
			color_base_material = Color(0.9, 0.15, 0.15)
		"corredor":
			velocidad = 6.8
			vida_base = 65.0
			oro_base = 2.0
			scale = Vector3(0.75, 0.75, 0.75)
			escala_visual_extra = Vector3(1.0, 1.2, 1.0)
			color_base_material = Color(1.0, 0.55, 0.0)
		"tanque":
			velocidad = 2.4
			vida_base = 320.0
			oro_base = 4.0
			scale = Vector3(1.4, 1.4, 1.4)
			escala_visual_extra = Vector3(1.05, 0.9, 1.05)
			color_base_material = Color(0.55, 0.1, 0.8)
		"dorado":
			velocidad = 5.5
			vida_base = 160.0
			oro_base = 10.0
			scale = Vector3(0.95, 0.95, 0.95)
			escala_visual_extra = Vector3(1.0, 1.15, 1.0)
			color_base_material = Color(1.0, 0.85, 0.1)
			material_enemigo.emission_enabled = true
			material_enemigo.emission = Color(0.8, 0.65, 0.0)
		"medico":
			velocidad = 3.7
			vida_base = 185.0
			oro_base = 5.0
			es_medico = true
			acumulador_pulso_medico = 1.5
			scale = Vector3(1.05, 1.05, 1.05)
			escala_visual_extra = Vector3(0.95, 1.25, 0.95)
			color_base_material = Color(0.15, 0.92, 0.65)
			material_enemigo.emission_enabled = true
			material_enemigo.emission = Color(0.08, 0.45, 0.32)
		"blindado":
			velocidad = 2.65
			vida_base = 260.0
			oro_base = 6.0
			armadura_plana = 10 + roundi(float(numero_oleada) * 1.5)
			scale = Vector3(1.28, 1.28, 1.28)
			escala_visual_extra = Vector3(1.15, 0.92, 1.15)
			color_base_material = Color(0.38, 0.44, 0.52)
			material_enemigo.metallic = 0.85
			material_enemigo.roughness = 0.25
		"divisor":
			velocidad = 3.5
			vida_base = 175.0
			oro_base = 4.0
			scale = Vector3(1.15, 1.15, 1.15)
			escala_visual_extra = Vector3(1.1, 1.05, 1.1)
			color_base_material = Color(0.92, 0.22, 0.72)
		"mini_divisor":
			velocidad = 7.4
			vida_base = 48.0
			oro_base = 1.0
			scale = Vector3(0.58, 0.58, 0.58)
			escala_visual_extra = Vector3(1.0, 1.15, 1.0)
			color_base_material = Color(1.0, 0.48, 0.85)
			
	material_enemigo.albedo_color = color_base_material
	
	var multiplicador_vida: float = GameManager.obtener_multiplicador_vida_oleada(numero_oleada)
	var multiplicador_oro: float = pow(1.10, numero_oleada - 1)
	
	velocidad *= GameManager.mult_velocidad_enemigos
	
	if es_boss:
		velocidad = 3.2 * GameManager.mult_velocidad_enemigos
		scale = Vector3(1.9, 1.9, 1.9)
		escala_visual_extra = Vector3(1.0, 1.1, 1.0)
		vida_maxima = roundi(vida_base * multiplicador_vida * GameManager.mult_vida_enemigos * 3.0)
		recompensa_oro = max(1, roundi(oro_base * multiplicador_oro * 1.5))
		GameManager.boss_aparecido.emit("JEFE DORADO (Oleada " + str(numero_oleada) + ")", vida_maxima, vida_maxima)
	else:
		vida_maxima = roundi(vida_base * multiplicador_vida * GameManager.mult_vida_enemigos)
		recompensa_oro = max(1, roundi(oro_base * multiplicador_oro))
	
	vida_actual = vida_maxima
	actualizar_barra_vida()
	
	if malla_visual:
		malla_visual.scale = escala_visual_extra
		malla_visual.material_override = material_enemigo

func actualizar_barra_vida() -> void:
	if barra_progreso:
		barra_progreso.max_value = vida_maxima
		barra_progreso.value = vida_actual
	if texto_vida:
		texto_vida.text = str(vida_actual) + " / " + str(vida_maxima)
	if es_boss:
		GameManager.boss_vida_cambiada.emit(vida_actual, vida_maxima)

func obtener_velocidad_efectiva() -> float:
	return velocidad * (1.0 - clamp(ralentizacion_factor, 0.0, 0.75))

func _process(delta: float) -> void:
	if GameManager.esta_pausado:
		return
		
	procesar_veneno(delta)
	
	if esta_marcado:
		var sigue_valido: bool = (
			is_inside_tree()
			and is_instance_valid(cuerpo)
			and cuerpo.is_inside_tree()
			and vida_actual > 0
			and GameManager.objetivo_marcado_cuerpo == cuerpo
		)
		if not sigue_valido:
			establecer_marcado(false)
		elif is_instance_valid(marcador_3d):
			marcador_3d.global_position = cuerpo.global_position + Vector3(0.0, 2.05 * scale.y, 0.0)

	if es_medico:
		acumulador_pulso_medico += delta
		if acumulador_pulso_medico >= INTERVALO_PULSO_MEDICO:
			acumulador_pulso_medico -= INTERVALO_PULSO_MEDICO
			emitir_pulso_curativo()
	
	if tiempo_hit_flash > 0.0:
		tiempo_hit_flash -= delta
		if tiempo_hit_flash <= 0.0 and material_enemigo:
			if es_enemigo_dorado:
				material_enemigo.emission_enabled = true
				material_enemigo.emission = Color(0.8, 0.65, 0.0)
			elif es_medico:
				material_enemigo.emission_enabled = true
				material_enemigo.emission = Color(0.08, 0.45, 0.32)
			else:
				material_enemigo.emission_enabled = false

	if ralentizacion_tiempo > 0.0:
		ralentizacion_tiempo -= delta
		if ralentizacion_tiempo <= 0.0:
			ralentizacion_factor = 0.0
			actualizar_tinte_estado()
			
	progress += obtener_velocidad_efectiva() * delta
	
	if progress_ratio >= 1.0:
		llegar_a_la_base()

func emitir_pulso_curativo() -> void:
	if not is_instance_valid(cuerpo):
		return
	var pos_origen: Vector3 = cuerpo.global_position
	crear_onda_curacion(pos_origen, RADIO_PULSO_MEDICO)
	
	for nodo: Node in get_tree().get_nodes_in_group("enemigos"):
		var cuerpo_aliado: Node3D = nodo as Node3D
		if not is_instance_valid(cuerpo_aliado):
			continue
		var ene_aliado: Node = cuerpo_aliado.get_parent()
		if not is_instance_valid(ene_aliado) or ene_aliado == self:
			continue
		if pos_origen.distance_to(cuerpo_aliado.global_position) <= RADIO_PULSO_MEDICO:
			if ene_aliado.has_method("recibir_curacion"):
				ene_aliado.recibir_curacion(0.15)

func recibir_curacion(porcentaje: float) -> void:
	if vida_actual <= 0 or vida_actual >= vida_maxima:
		return
	var cura: int = max(1, roundi(float(vida_maxima) * porcentaje))
	vida_actual = min(vida_maxima, vida_actual + cura)
	actualizar_barra_vida()

func crear_onda_curacion(centro: Vector3, radio: float) -> void:
	var escena: Node = get_tree().current_scene
	if not escena:
		return
	var onda := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 14
	esfera.rings = 6
	onda.mesh = esfera
	
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 1.0, 0.65, 0.35)
	onda.material_override = mat
	
	escena.add_child(onda)
	onda.global_position = centro + Vector3(0.0, 0.3, 0.0)
	onda.scale = Vector3.ONE * 0.25
	
	var tw: Tween = onda.create_tween()
	tw.set_parallel(true)
	tw.tween_property(onda, "scale", Vector3.ONE * radio, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.32)
	tw.chain().tween_callback(onda.queue_free)

func aplicar_veneno(danio_por_seg: int, duracion: float, tipo_torreta: String, emisora: Node3D = null) -> void:
	if danio_por_seg <= 0:
		return
	veneno_danio_tick = max(veneno_danio_tick, danio_por_seg)
	veneno_tiempo_restante = duracion
	if tipo_torreta != "":
		veneno_origen_torreta = tipo_torreta
	if is_instance_valid(emisora):
		veneno_torreta_emisora = emisora
	actualizar_tinte_estado()

func procesar_veneno(delta: float) -> void:
	if veneno_tiempo_restante <= 0.0:
		return
		
	veneno_tiempo_restante -= delta
	veneno_acumulador_tick += delta
	
	if veneno_acumulador_tick >= 1.0:
		veneno_acumulador_tick -= 1.0
		var danio_tick: int = veneno_danio_tick
		GameManager.registrar_danio_torreta(veneno_origen_torreta, danio_tick)
		if is_instance_valid(veneno_torreta_emisora) and veneno_torreta_emisora.has_method("registrar_danio_propio"):
			veneno_torreta_emisora.registrar_danio_propio(danio_tick)
		recibir_danio(danio_tick, "veneno")
		
	if veneno_tiempo_restante <= 0.0:
		veneno_danio_tick = 0
		veneno_acumulador_tick = 0.0
		veneno_torreta_emisora = null
		actualizar_tinte_estado()

func aplicar_ralentizacion(factor: float, duracion: float) -> void:
	if factor <= 0.0:
		return
	ralentizacion_factor = max(ralentizacion_factor, clamp(factor, 0.0, 0.75))
	ralentizacion_tiempo = max(ralentizacion_tiempo, duracion)
	actualizar_tinte_estado()

func actualizar_tinte_estado() -> void:
	if not material_enemigo:
		return
	var color_res: Color = color_base_material
	if veneno_tiempo_restante > 0.0:
		color_res = color_res.lerp(Color(0.2, 0.95, 0.3), 0.5)
	if ralentizacion_tiempo > 0.0:
		color_res = color_res.lerp(Color(0.25, 0.85, 1.0), 0.5)
	material_enemigo.albedo_color = color_res

func establecer_marcado(activo: bool) -> void:
	esta_marcado = activo
	if activo:
		if not is_instance_valid(marcador_3d) and is_instance_valid(cuerpo) and cuerpo.is_inside_tree():
			marcador_3d = Label3D.new()
			marcador_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marcador_3d.no_depth_test = true
			marcador_3d.text = "▼ OBJETIVO ▼"
			marcador_3d.font_size = 44
			marcador_3d.pixel_size = 0.0075
			marcador_3d.outline_size = 6
			marcador_3d.modulate = Color(1.0, 0.3, 0.25)
			get_tree().current_scene.add_child(marcador_3d)
			marcador_3d.global_position = cuerpo.global_position + Vector3(0.0, 2.05 * scale.y, 0.0)
	else:
		esta_marcado = false
		if is_instance_valid(marcador_3d):
			marcador_3d.queue_free()
		marcador_3d = null

func recibir_danio(cantidad: int, tipo_visual: String = "normal") -> void:

	if cantidad <= 0 or vida_actual <= 0:
		return

	var esta_marcado: bool = false
	var marcador_3d: Label3D = null

	var danio_efectivo: int = cantidad
	var visual_final: String = tipo_visual
	
	if esta_marcado and tipo_visual != "veneno":
		danio_efectivo = max(1, roundi(float(danio_efectivo) * 1.20))
		if visual_final == "normal":
			visual_final = "marcado"

	# El Blindado reduce daño plano directo (el Veneno ignora armadura)
	if armadura_plana > 0 and tipo_visual != "veneno":
		danio_efectivo = max(2, cantidad - armadura_plana)
		if danio_efectivo < cantidad and visual_final == "normal":
			visual_final = "blindado"
		
	vida_actual = max(0, vida_actual - danio_efectivo)
	actualizar_barra_vida()
	activar_hit_flash(visual_final)
	intentar_mostrar_numero_flotante(danio_efectivo, visual_final)
	
	if vida_actual <= 0:
		morir()

func activar_hit_flash(tipo_visual: String) -> void:
	if not material_enemigo:
		return
	tiempo_hit_flash = 0.09
	material_enemigo.emission_enabled = true
	match tipo_visual:
		"critico":
			material_enemigo.emission = Color(1.0, 0.85, 0.15)
		"cadena":
			material_enemigo.emission = Color(0.35, 0.85, 1.0)
		"veneno":
			material_enemigo.emission = Color(0.25, 0.95, 0.35)
		"blindado":
			material_enemigo.emission = Color(0.45, 0.55, 0.7)
		_:
			material_enemigo.emission = Color(0.85, 0.85, 0.85)

func intentar_mostrar_numero_flotante(cantidad: int, tipo_visual: String) -> void:
	if not GameManager.mostrar_numeros_danio:
		return
	if tipo_visual == "veneno" and not GameManager.mostrar_numeros_veneno:
		return
	if GameManager.numeros_flotantes_activos >= GameManager.max_numeros_flotantes_activos:
		return
		
	var camara: Camera3D = get_viewport().get_camera_3d()
	if not camara:
		return
		
	var pos_hitbox: Vector3 = cuerpo.global_position + Vector3(0.0, 1.15 * scale.y, 0.0)
	
	if camara.global_position.distance_to(pos_hitbox) > GameManager.distancia_max_numeros_danio:
		return
	if not camara.is_position_in_frustum(pos_hitbox):
		return
		
	var escena_actual: Node = get_tree().current_scene
	if not escena_actual:
		return
		
	GameManager.numeros_flotantes_activos += 1
	
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.fixed_size = false
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	
	match tipo_visual:
		"marcado":
			lbl.text = str(cantidad) + "★"
			lbl.modulate = Color(1.0, 0.42, 0.35)
		"critico":
			lbl.text = str(cantidad) + "!"
			lbl.font_size = 56
			lbl.pixel_size = 0.0085
			lbl.modulate = Color(1.0, 0.85, 0.15)
		"veneno":
			lbl.text = str(cantidad)
			lbl.font_size = 38
			lbl.pixel_size = 0.0065
			lbl.modulate = Color(0.35, 1.0, 0.4)
		"cadena":
			lbl.text = str(cantidad)
			lbl.font_size = 42
			lbl.pixel_size = 0.007
			lbl.modulate = Color(0.45, 0.85, 1.0)
		"blindado":
			lbl.text = str(cantidad)
			lbl.font_size = 34
			lbl.pixel_size = 0.006
			lbl.modulate = Color(0.68, 0.74, 0.82)
		_:
			lbl.text = str(cantidad)
			lbl.font_size = 42
			lbl.pixel_size = 0.007
			lbl.modulate = Color(1.0, 1.0, 1.0)
			
	escena_actual.add_child(lbl)
	lbl.global_position = pos_hitbox + Vector3(randf_range(-0.35, 0.35), randf_range(-0.1, 0.2), randf_range(-0.35, 0.35))
	
	var destino: Vector3 = lbl.global_position + Vector3(randf_range(-0.25, 0.25), 0.95, randf_range(-0.25, 0.25))
	var tween: Tween = lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position", destino, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.15)
	tween.chain().tween_callback(func():
		GameManager.numeros_flotantes_activos = max(0, GameManager.numeros_flotantes_activos - 1)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

func morir() -> void:
	crear_efecto_muerte()
	GameManager.ganar_oro(recompensa_oro)
	GameManager.registrar_enemigo_eliminado(es_boss)
	
	if tipo_enemigo == "divisor":
		generar_mini_divisores()
		
	if es_boss:
		GameManager.boss_finalizado.emit()
		GameManager.ofrecer_recompensa_boss(oleada_origen)
	queue_free()

func generar_mini_divisores() -> void:
	var path_padre: Node = get_parent()
	if not is_instance_valid(path_padre) or scene_file_path == "":
		return
	var escena: PackedScene = load(scene_file_path) as PackedScene
	if not escena:
		return
		
	var hijos_creados: Array[Node] = []
	var offsets: Array[float] = [-0.45, 0.45]
	for off: float in offsets:
		var mini := escena.instantiate()
		path_padre.add_child(mini)
		if "progress" in mini:
			mini.progress = max(0.0, progress + off)
		if mini.has_method("configurar_tipo"):
			mini.configurar_tipo("mini_divisor", oleada_origen, false)
		hijos_creados.append(mini)
		
	enemigo_dividido.emit(hijos_creados)

func crear_efecto_muerte() -> void:
	var escena: Node = get_tree().current_scene
	if not escena or not is_instance_valid(cuerpo):
		return
		
	var burst := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	var radio_ini: float = 0.45 * scale.x
	esfera.radius = radio_ini
	esfera.height = radio_ini * 2.0
	esfera.radial_segments = 12
	esfera.rings = 6
	burst.mesh = esfera
	
	var color_burst: Color = Color(1.0, 0.85, 0.2, 0.85) if (es_boss or es_enemigo_dorado) else Color(color_base_material.r, color_base_material.g, color_base_material.b, 0.75)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color_burst
	burst.material_override = mat
	
	escena.add_child(burst)
	burst.global_position = cuerpo.global_position + Vector3(0.0, 0.8 * scale.y, 0.0)
	
	var tw: Tween = burst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3.ONE * 1.9, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(burst.queue_free)

func llegar_a_la_base() -> void:
	if es_boss:
		GameManager.boss_finalizado.emit()
		GameManager.daniar_base(GameManager.vida_base)
	else:
		GameManager.daniar_base(5)
	queue_free()

func obtener_posicion_futura(tiempo: float) -> Vector3:
	var path := get_parent() as Path3D
	if path and path.curve:
		var longitud_total: float = path.curve.get_baked_length()
		var progreso_futuro: float = min(progress + (obtener_velocidad_efectiva() * tiempo), longitud_total)
		var pos_local_curva: Vector3 = path.curve.sample_baked(progreso_futuro)
		return path.to_global(pos_local_curva) + Vector3(0.0, 1.0, 0.0)
	return cuerpo.global_position + Vector3(0.0, 1.0, 0.0)

func aplicar_empuje(distancia: float) -> void:
	if distancia <= 0.0 or vida_actual <= 0:
		return
	var factor_resistencia: float = 0.35 if es_boss else 1.0
	progress = max(0.0, progress - (distancia * factor_resistencia))
