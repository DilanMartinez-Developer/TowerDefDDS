extends StaticBody3D

@export var escena_bala: PackedScene = preload("res://bala.tscn")
@export var cadencia_disparo: float = 0.6
@export var alcance_radar: float = 12.0
@export var danio_bala: int = 35
@export var velocidad_bala: float = 25.0
@export var color_bala: Color = Color(1.0, 0.9, 0.1)
@export var tipo_torreta: String = "basica"

@onready var cabeza: Node3D = $Cabeza
@onready var punto_disparo: Marker3D = $Cabeza/PuntoDisparo
@onready var radar: Area3D = $Radar
@onready var colision_radar: CollisionShape3D = $Radar/CollisionShape3D
@onready var timer_disparo: Timer = $CadenciaDisparo

var enemigos_en_rango: Array[Node3D] = []
var objetivo_actual: Node3D = null

const PRIORIDADES_OBJETIVO: Array[String] = ["primero", "ultimo", "fuerte", "cercano"]
const NOMBRES_PRIORIDAD := {
	"primero": "Primero (Más cerca de la base)",
	"ultimo": "Último (Recién entrado)",
	"fuerte": "Más Fuerte (Mayor vida)",
	"cercano": "Más Cercano a la torreta"
}

var tiempo_sobrecarga_restante: float = 0.0
const MULT_SOBRECARGA_DANIO: float = 1.45
const MULT_SOBRECARGA_CADENCIA: float = 1.40

var prioridad_objetivo: String = "primero"
var oro_invertido_total: int = 0

# --- ESTADÍSTICAS INDIVIDUALES ---
var danio_infligido_individual: int = 0
var oleada_colocada: int = 0

# --- ESTADO DE MEJORAS ESTILO BTD6 (3 RAMAS) ---
var niveles_ramas: Dictionary = {"rama_1": 0, "rama_2": 0, "rama_3": 0}
var especializacion: String = "" # "", "piercing", "veneno", "cadena"
var evolucion_id: String = ""
var nombre_personalizado: String = ""
var cantidad_canones: int = 1

var mult_evo_danio: float = 1.0
var mult_evo_cadencia: float = 1.0
var mult_evo_alcance: float = 1.0
var bonus_evo_piercing: int = 0
var bonus_evo_cadena: int = 0

var perdigones_base: int = 1
var dispersion_base: float = 0.0
var bonus_critico_base: float = 0.0
var radio_explosion_base: float = 0.0
var mult_danio_area_base: float = 0.70
var ralentizacion_base: float = 0.0
var bonus_cadena_base: int = 0
var bonus_veneno_evo: int = 0
var danio_por_ronda_evo: float = 0.0
var empuje_cada_n_balas: int = 0
var fuerza_empuje_bala: float = 0.0
var contador_balas_disparadas: int = 0

var es_soporte_aura: bool = false
var aura_buff_base: float = 0.0
var bonus_aura_cacheado: float = 0.0
var oro_por_ciclo_base: int = 0
var intervalo_oro_base: float = 6.0
var acumulador_oro: float = 0.0
var oro_generado_individual: int = 0

var label_estado_3d: Label3D

# --- FEEDBACK VISUAL DE DISPARO Y ALCANCE ---
var retroceso_canon: float = 0.0
var z_base_canon: float = 0.0
var malla_destello: MeshInstance3D
var luz_destello: OmniLight3D
var tiempo_destello: float = 0.0
var aro_alcance_visual: CSGTorus3D

func _ready() -> void:
	cargar_datos_catalogo()
	
	add_to_group("torretas_construidas")
	oro_invertido_total = GameManager.obtener_coste_torreta(tipo_torreta)
	if colision_radar.shape is SphereShape3D:
		colision_radar.shape = colision_radar.shape.duplicate()
		
	var canon_inicial: Node3D = cabeza.get_node_or_null("Canon") as Node3D
	if canon_inicial:
		z_base_canon = canon_inicial.position.z
		
	construir_etiqueta_3d()
	construir_feedback_visual()
	actualizar_estadisticas()
	GameManager.estadisticas_actualizadas.connect(actualizar_estadisticas)
	GameManager.torretas_cambiadas.connect(actualizar_estadisticas)

	radar.body_entered.connect(_on_radar_body_entered)
	radar.body_exited.connect(_on_radar_body_exited)
	timer_disparo.timeout.connect(_on_disparar_timeout)

func construir_feedback_visual() -> void:
	malla_destello = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.14
	esfera.height = 0.28
	malla_destello.mesh = esfera
	
	var mat_destello := StandardMaterial3D.new()
	mat_destello.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_destello.albedo_color = color_bala
	malla_destello.material_override = mat_destello
	malla_destello.visible = false
	punto_disparo.add_child(malla_destello)
	
	luz_destello = OmniLight3D.new()
	luz_destello.light_color = color_bala
	luz_destello.light_energy = 2.2
	luz_destello.omni_range = 3.5
	luz_destello.visible = false
	punto_disparo.add_child(luz_destello)
	
	aro_alcance_visual = CSGTorus3D.new()
	aro_alcance_visual.sides = 48
	aro_alcance_visual.ring_sides = 6
	aro_alcance_visual.position = Vector3(0.0, 0.05, 0.0)
	
	var mat_aro := StandardMaterial3D.new()
	mat_aro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_aro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if es_soporte_aura:
		mat_aro.albedo_color = Color(1.0, 0.85, 0.25, 0.35)
		aro_alcance_visual.visible = true
	else:
		mat_aro.albedo_color = Color(0.3, 0.85, 1.0, 0.42)
		aro_alcance_visual.visible = false
	aro_alcance_visual.material_override = mat_aro
	add_child(aro_alcance_visual)

func establecer_resaltado_inspeccion(activo: bool) -> void:
	if not aro_alcance_visual:
		return
	if es_soporte_aura:
		aro_alcance_visual.visible = true
		var mat := aro_alcance_visual.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = Color(1.0, 0.9, 0.3, 0.65 if activo else 0.30)
	else:
		aro_alcance_visual.visible = activo

func cargar_datos_catalogo() -> void:
	if not GameManager.TORRETAS.has(tipo_torreta):
		return
	var cfg: Dictionary = GameManager.TORRETAS[tipo_torreta]
	danio_bala = int(cfg.get("danio_base", danio_bala))
	cadencia_disparo = float(cfg.get("cadencia_base", cadencia_disparo))
	alcance_radar = float(cfg.get("alcance_base", alcance_radar))
	velocidad_bala = float(cfg.get("velocidad_bala", velocidad_bala))
	if cfg.has("color_bala"):
		color_bala = cfg["color_bala"]
		
	perdigones_base = int(cfg.get("perdigones", 1))
	dispersion_base = float(cfg.get("dispersion", 0.0))
	bonus_critico_base = float(cfg.get("bonus_critico", 0.0))
	radio_explosion_base = float(cfg.get("radio_explosion", 0.0))
	ralentizacion_base = float(cfg.get("ralentizacion", 0.0))
	bonus_cadena_base = int(cfg.get("bonus_cadena", 0))
	es_soporte_aura = bool(cfg.get("es_soporte_aura", false))
	aura_buff_base = float(cfg.get("aura_buff", 0.0))
	oro_por_ciclo_base = int(cfg.get("oro_por_ciclo", 0))
	intervalo_oro_base = float(cfg.get("intervalo_oro", 6.0))

func obtener_bonus_aura_aliada() -> float:
	if es_soporte_aura:
		return 0.0
	var mejor_aura: float = 0.0
	for nodo: Node in get_tree().get_nodes_in_group("torretas_construidas"):
		var otra: Node3D = nodo as Node3D
		if not is_instance_valid(otra) or otra == self:
			continue
		if "aura_buff_base" in otra and float(otra.aura_buff_base) > 0.0:
			var alcance_faro: float = float(otra.obtener_alcance_actual())
			if global_position.distance_to(otra.global_position) <= alcance_faro:
				mejor_aura = max(mejor_aura, float(otra.aura_buff_base))
	return mejor_aura

func registrar_danio_propio(cantidad: int) -> void:
	if cantidad > 0:
		danio_infligido_individual += cantidad

func obtener_oleadas_colocada() -> int:
	return max(0, GameManager.ultima_oleada_lanzada - oleada_colocada)

func obtener_total_mejoras() -> int:
	return int(niveles_ramas["rama_1"]) + int(niveles_ramas["rama_2"]) + int(niveles_ramas["rama_3"])

func tiene_rama_en_t4() -> bool:
	for r_id: String in niveles_ramas.keys():
		if int(niveles_ramas[r_id]) >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
			return true
	return false

func obtener_max_nivel_permitido_rama(rama_id: String) -> int:
	var niv_actual: int = obtener_nivel_rama(rama_id)
	if niv_actual >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
		return GameManager.MAX_NIVEL_RAMA_PRINCIPAL
	if tiene_rama_en_t4() and niv_actual < GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
		return GameManager.MAX_NIVEL_RAMA_SECUNDARIA
	return GameManager.MAX_NIVEL_RAMA_PRINCIPAL

func puede_ver_especializacion_unica() -> bool:
	if es_soporte_aura or especializacion != "":
		return false
	return obtener_total_mejoras() >= GameManager.MIN_MEJORAS_PARA_ESPECIALIZACION and tiene_rama_en_t4()

func construir_etiqueta_3d() -> void:
	label_estado_3d = Label3D.new()
	label_estado_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_estado_3d.pixel_size = 0.0055
	label_estado_3d.font_size = 32
	label_estado_3d.outline_size = 5
	label_estado_3d.position = Vector3(0.0, 2.35, 0.0)
	add_child(label_estado_3d)
	actualizar_etiqueta_3d()

func actualizar_etiqueta_3d() -> void:
	if not label_estado_3d:
		return
	if tiempo_sobrecarga_restante > 0.0:
		label_estado_3d.text += "\n⚡ OVERLOAD (" + ("%.1f" % tiempo_sobrecarga_restante) + "s)"
		label_estado_3d.modulate = Color(1.0, 0.55, 0.15)
	var nombre_base: String = nombre_personalizado if nombre_personalizado != "" else String(GameManager.TORRETAS.get(tipo_torreta, {}).get("nombre", "Torreta"))
	var n1: int = int(niveles_ramas["rama_1"])
	var n2: int = int(niveles_ramas["rama_2"])
	var n3: int = int(niveles_ramas["rama_3"])
	var niveles_txt: String = str(n1) + "-" + str(n2) + "-" + str(n3)
	if evolucion_id != "":
		niveles_txt += " [T5]"
	var esp_txt: String = ""
	match especializacion:
		"piercing": esp_txt = " [P]"
		"veneno": esp_txt = " [V]"
		"cadena": esp_txt = " [C]"
	label_estado_3d.text = nombre_base + "\n(" + niveles_txt + ")" + esp_txt
	label_estado_3d.modulate = Color(1.0, 0.85, 0.25) if evolucion_id != "" else Color(0.85, 0.95, 1.0)

func obtener_nivel_rama(rama_id: String) -> int:
	return int(niveles_ramas.get(rama_id, 0))

func obtener_coste_mejora_rama(rama_id: String) -> int:
	var niv: int = obtener_nivel_rama(rama_id)
	var base: float = float(GameManager.TORRETAS.get(tipo_torreta, {}).get("coste_base", 10))
	var recargo: float = GameManager.obtener_multiplicador_tienda()
	var desc_meta: float = GameManager.obtener_multiplicador_coste_ramas_torreta()
	return max(1, roundi((base * 0.85 + 6.0) * pow(1.48, niv) * recargo * desc_meta))

func mejorar_rama(rama_id: String) -> bool:
	if not niveles_ramas.has(rama_id):
		return false
	var niv: int = obtener_nivel_rama(rama_id)
	var max_niv: int = obtener_max_nivel_permitido_rama(rama_id)
	if niv >= max_niv:
		return false
	if (niv + 1) >= GameManager.MAX_NIVEL_RAMA_PRINCIPAL and not GameManager.puede_subir_rama_a_t4(tipo_torreta, rama_id):
		return false
	var coste: int = obtener_coste_mejora_rama(rama_id)
	if not GameManager.gastar_oro(coste):
		return false
	oro_invertido_total += coste
	niveles_ramas[rama_id] = niv + 1
	actualizar_estadisticas()
	actualizar_etiqueta_3d()
	return true

func obtener_coste_especializacion() -> int:
	var base: float = float(GameManager.TORRETAS.get(tipo_torreta, {}).get("coste_base", 10))
	return max(15, roundi((base * 1.4 + 18.0) * GameManager.obtener_multiplicador_tienda()))

func elegir_especializacion(tipo_esp: String) -> bool:
	if not puede_ver_especializacion_unica():
		return false
	if not (tipo_esp in ["piercing", "veneno", "cadena"]):
		return false
	var coste: int = obtener_coste_especializacion()
	if not GameManager.gastar_oro(coste):
		return false
	oro_invertido_total += coste
	especializacion = tipo_esp
	actualizar_etiqueta_3d()
	return true

func evolucionar(evo: Dictionary) -> bool:
	if evolucion_id != "":
		return false
	if not GameManager.puede_evolucionar_torreta():
		return false
	var rama_req: String = String(evo.get("rama_req", "rama_1"))
	var torreta_req: String = String(evo.get("torreta_req", ""))
	if obtener_nivel_rama(rama_req) < GameManager.MAX_NIVEL_RAMA_PRINCIPAL:
		return false
	if torreta_req != "" and not (torreta_req in GameManager.torretas_desbloqueadas):
		return false
		
	var coste: int = max(1, roundi(float(evo.get("coste", 60)) * GameManager.obtener_multiplicador_tienda()))
	if not GameManager.gastar_oro(coste):
		return false
	
	oro_invertido_total += coste
	evolucion_id = String(evo.get("id", "evo"))
	nombre_personalizado = String(evo.get("nombre", "Torreta T5"))
	mult_evo_danio = float(evo.get("mult_danio", 1.0))
	mult_evo_cadencia = float(evo.get("mult_cadencia", 1.0))
	mult_evo_alcance = float(evo.get("mult_alcance", 1.0))
	bonus_evo_piercing = int(evo.get("piercing", evo.get("bonus_piercing", 0)))
	bonus_evo_cadena = int(evo.get("cadena", evo.get("bonus_cadena", 0)))
	bonus_veneno_evo = int(evo.get("veneno", evo.get("bonus_veneno", 0)))
	cantidad_canones = int(evo.get("canones", 1))
	danio_por_ronda_evo = float(evo.get("danio_por_ronda", 0.0))
	empuje_cada_n_balas = int(evo.get("empuje_cada_n", 0))
	fuerza_empuje_bala = float(evo.get("fuerza_empuje", 0.0))
	
	var crit_evo: float = float(evo.get("critico", evo.get("bonus_critico", 0.0)))
	if crit_evo > 0.0:
		bonus_critico_base = max(bonus_critico_base, crit_evo)
	if evo.has("radio_explosion"):
		radio_explosion_base = max(radio_explosion_base, float(evo["radio_explosion"]))
	if evo.has("mult_danio_area"):
		mult_danio_area_base = max(mult_danio_area_base, float(evo["mult_danio_area"]))
	if evo.has("ralentizacion"):
		ralentizacion_base = max(ralentizacion_base, float(evo["ralentizacion"]))
	if evo.has("aura_buff"):
		aura_buff_base = max(aura_buff_base, float(evo["aura_buff"]))
	if evo.has("oro_por_ciclo"):
		oro_por_ciclo_base = max(oro_por_ciclo_base, int(evo["oro_por_ciclo"]))
	if evo.has("intervalo_oro"):
		intervalo_oro_base = float(evo["intervalo_oro"])
	if evo.has("color_bala"):
		color_bala = evo["color_bala"]
		
	aplicar_visual_evolucion()
	actualizar_estadisticas()
	actualizar_etiqueta_3d()
	return true

func aplicar_visual_evolucion() -> void:
	scale = Vector3(1.16, 1.16, 1.16)
	if malla_destello and malla_destello.material_override is StandardMaterial3D:
		(malla_destello.material_override as StandardMaterial3D).albedo_color = color_bala
	if luz_destello:
		luz_destello.light_color = color_bala
	var canon_orig: Node3D = cabeza.get_node_or_null("Canon") as Node3D
	if canon_orig and cantidad_canones >= 2 and cabeza.get_node_or_null("CanonExtra") == null:
		canon_orig.position.x = -0.18
		var canon_extra: Node3D = canon_orig.duplicate() as Node3D
		canon_extra.name = "CanonExtra"
		canon_extra.position.x = 0.18
		cabeza.add_child(canon_extra)

func obtener_bonus_ramas() -> Dictionary:
	var efectos_tipo: Dictionary = GameManager.EFECTOS_RAMAS_TORRETA.get(tipo_torreta, {})
	var sum_danio: float = 0.0
	var sum_cadencia: float = 0.0
	var sum_alcance: float = 0.0
	
	for r_id: String in ["rama_1", "rama_2", "rama_3"]:
		var niv: int = obtener_nivel_rama(r_id)
		var efectos_rama: Dictionary = efectos_tipo.get(r_id, {})
		for n_idx in range(1, niv + 1):
			var fx: Dictionary = efectos_rama.get("t" + str(n_idx), {})
			sum_danio += float(fx.get("mult_danio", 0.0))
			sum_cadencia += float(fx.get("mult_cadencia", 0.0))
			sum_alcance += float(fx.get("mult_alcance", 0.0))
			
	return {"danio": sum_danio, "cadencia": sum_cadencia, "alcance": sum_alcance}

func obtener_danio_actual() -> int:
	if danio_bala <= 0:
		return 0
	var mult_carta: float = float(GameManager.mult_danio_por_tipo.get(tipo_torreta, 1.0))
	var bonus: Dictionary = obtener_bonus_ramas()
	var mult_ind: float = 1.0 + float(bonus["danio"])
	var mult_ronda: float = 1.0 + (danio_por_ronda_evo * float(obtener_oleadas_colocada()))
	var mult_aura: float = 1.0 + bonus_aura_cacheado
	var mult_overload_d: float = MULT_SOBRECARGA_DANIO if tiempo_sobrecarga_restante > 0.0 else 1.0
	return max(1, roundi(float(danio_bala) * mult_carta * mult_ind * mult_evo_danio * mult_ronda * mult_aura * mult_overload_d))

func obtener_intervalo_actual() -> float:
	var mult_carta: float = float(GameManager.mult_cadencia_por_tipo.get(tipo_torreta, 1.0))
	var bonus: Dictionary = obtener_bonus_ramas()
	var mult_ind: float = 1.0 + float(bonus["cadencia"])
	var mult_aura: float = 1.0 + bonus_aura_cacheado
	var mult_overload_c: float = MULT_SOBRECARGA_CADENCIA if tiempo_sobrecarga_restante > 0.0 else 1.0
	return max(0.06, cadencia_disparo / (mult_carta * mult_ind * mult_evo_cadencia * mult_aura * mult_overload_c))

func obtener_alcance_actual() -> float:
	var mult_carta: float = float(GameManager.mult_alcance_por_tipo.get(tipo_torreta, 1.0))
	var bonus: Dictionary = obtener_bonus_ramas()
	var mult_ind: float = 1.0 + float(bonus["alcance"])
	return alcance_radar * mult_carta * mult_ind * mult_evo_alcance

func actualizar_estadisticas() -> void:
	bonus_aura_cacheado = obtener_bonus_aura_aliada()
	var alcance_act: float = obtener_alcance_actual()
	timer_disparo.wait_time = obtener_intervalo_actual()
	if colision_radar.shape is SphereShape3D:
		colision_radar.shape.radius = alcance_act
	if aro_alcance_visual:
		aro_alcance_visual.outer_radius = max(0.2, alcance_act)
		aro_alcance_visual.inner_radius = max(0.1, alcance_act - 0.08)

func _process(delta: float) -> void:
	if GameManager.esta_pausado:
		return
		
	actualizar_animacion_disparo(delta)
		
	if tiempo_sobrecarga_restante > 0.0:
		tiempo_sobrecarga_restante = max(0.0, tiempo_sobrecarga_restante - delta)
		timer_disparo.wait_time = obtener_intervalo_actual()
		if tiempo_sobrecarga_restante <= 0.0:
			timer_disparo.wait_time = obtener_intervalo_actual()

	if oro_por_ciclo_base > 0 and GameManager.esta_en_combate():
		acumulador_oro += delta
		if acumulador_oro >= intervalo_oro_base:
			acumulador_oro -= intervalo_oro_base
			GameManager.ganar_oro(oro_por_ciclo_base)
			oro_generado_individual += oro_por_ciclo_base
			mostrar_flotante_oro_extractor(oro_por_ciclo_base)
			
	if es_soporte_aura:
		cabeza.rotate_y(1.2 * delta)
		return
		
	limpiar_enemigos_muertos()
	
	if enemigos_en_rango.size() > 0:
		objetivo_actual = seleccionar_mejor_objetivo()
		if is_instance_valid(objetivo_actual):
			var punto_mira: Vector3 = calcular_punto_intercepcion(objetivo_actual)
			if cabeza.global_position.distance_to(punto_mira) > 0.05:
				cabeza.look_at(punto_mira, Vector3.UP)
	else:
		objetivo_actual = null

func actualizar_animacion_disparo(delta: float) -> void:
	if retroceso_canon > 0.001:
		retroceso_canon = lerp(retroceso_canon, 0.0, 18.0 * delta)
		var canon_orig: Node3D = cabeza.get_node_or_null("Canon") as Node3D
		if canon_orig:
			canon_orig.position.z = z_base_canon + retroceso_canon
		var canon_extra: Node3D = cabeza.get_node_or_null("CanonExtra") as Node3D
		if canon_extra:
			canon_extra.position.z = z_base_canon + retroceso_canon
			
	if tiempo_destello > 0.0:
		tiempo_destello -= delta
		if tiempo_destello <= 0.0:
			if malla_destello:
				malla_destello.visible = false
			if luz_destello:
				luz_destello.visible = false

func mostrar_flotante_oro_extractor(cantidad: int) -> void:
	var escena: Node = get_tree().current_scene
	if not escena:
		return
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.text = "+" + str(cantidad) + " Oro"
	lbl.font_size = 40
	lbl.pixel_size = 0.007
	lbl.outline_size = 5
	lbl.modulate = Color(1.0, 0.88, 0.2)
	escena.add_child(lbl)
	lbl.global_position = global_position + Vector3(0.0, 2.6, 0.0)
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 0.9, 0.85)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.2)
	tw.chain().tween_callback(lbl.queue_free)

func activar_sobrecarga(duracion: float = 6.0) -> void:
	if es_soporte_aura:
		return
	tiempo_sobrecarga_restante = max(tiempo_sobrecarga_restante, duracion)
	timer_disparo.wait_time = obtener_intervalo_actual()
	if not timer_disparo.is_stopped():
		timer_disparo.start()
	actualizar_etiqueta_3d()

func seleccionar_mejor_objetivo() -> Node3D:
	if enemigos_en_rango.is_empty():
		return null
	if enemigos_en_rango.size() == 1:
		return enemigos_en_rango[0]

	var mejor: Node3D = enemigos_en_rango[0]
	var mejor_valor: float = -INF if prioridad_objetivo != "ultimo" and prioridad_objetivo != "cercano" else INF
	
	for cuerpo_ene: Node3D in enemigos_en_rango:
		if is_instance_valid(GameManager.objetivo_marcado_cuerpo) and GameManager.objetivo_marcado_cuerpo in enemigos_en_rango:
			return GameManager.objetivo_marcado_cuerpo

		if not is_instance_valid(cuerpo_ene):
			continue
		var path_follow: Node = cuerpo_ene.get_parent()
		
		match prioridad_objetivo:
			"primero":
				var prog: float = float(path_follow.progress) if (path_follow and "progress" in path_follow) else 0.0
				if prog > mejor_valor:
					mejor_valor = prog
					mejor = cuerpo_ene
			"ultimo":
				var prog: float = float(path_follow.progress) if (path_follow and "progress" in path_follow) else INF
				if prog < mejor_valor:
					mejor_valor = prog
					mejor = cuerpo_ene
			"fuerte":
				var vida: float = float(path_follow.vida_actual) if (path_follow and "vida_actual" in path_follow) else 0.0
				if vida > mejor_valor:
					mejor_valor = vida
					mejor = cuerpo_ene
			"cercano":
				var dist: float = global_position.distance_squared_to(cuerpo_ene.global_position)
				if dist < mejor_valor:
					mejor_valor = dist
					mejor = cuerpo_ene
					
	return mejor

func rotar_prioridad_objetivo() -> void:
	var idx: int = PRIORIDADES_OBJETIVO.find(prioridad_objetivo)
	prioridad_objetivo = PRIORIDADES_OBJETIVO[(idx + 1) % PRIORIDADES_OBJETIVO.size()]

func obtener_nombre_prioridad() -> String:
	return String(NOMBRES_PRIORIDAD.get(prioridad_objetivo, "Primero"))

func obtener_valor_venta() -> int:
	return max(1, roundi(float(oro_invertido_total) * 0.75))

func vender() -> void:
	GameManager.vender_torreta_en_mapa(self, tipo_torreta, obtener_valor_venta())

func _on_radar_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemigos"):
		enemigos_en_rango.append(body)

func _on_radar_body_exited(body: Node3D) -> void:
	if body in enemigos_en_rango:
		enemigos_en_rango.erase(body)

func limpiar_enemigos_muertos() -> void:
	enemigos_en_rango = enemigos_en_rango.filter(func(e): return is_instance_valid(e))

func _on_disparar_timeout() -> void:
	if GameManager.esta_pausado or es_soporte_aura:
		return
	if not is_instance_valid(objetivo_actual) or not escena_bala:
		return
		
	retroceso_canon = 0.22
	tiempo_destello = 0.055
	if malla_destello:
		malla_destello.visible = true
		malla_destello.scale = Vector3.ONE * randf_range(0.85, 1.25)
	if luz_destello:
		luz_destello.visible = true
		
	var danio_calc: int = obtener_danio_actual()
	var punto_impacto: Vector3 = calcular_punto_intercepcion(objetivo_actual)
	var offsets_x: Array[float] = [0.0]
	if cantidad_canones > 1:
		offsets_x = [-0.18, 0.18]
		
	var mat_bala := StandardMaterial3D.new()
	mat_bala.albedo_color = color_bala
	mat_bala.emission_enabled = true
	mat_bala.emission = color_bala
		
	for off_x: float in offsets_x:
		for _p in range(perdigones_base):
			contador_balas_disparadas += 1
			var aplicar_empuje_ahora: bool = (empuje_cada_n_balas > 0 and fuerza_empuje_bala > 0.0 and (contador_balas_disparadas % empuje_cada_n_balas == 0))
			
			var bala: Area3D = escena_bala.instantiate() as Area3D
			bala.danio = danio_calc
			bala.tipo_origen = tipo_torreta
			bala.torreta_emisora = self
			bala.velocidad = velocidad_bala
			
			bala.bonus_perforacion = (2 if especializacion == "piercing" else 0) + bonus_evo_piercing
			bala.bonus_veneno = (15 if especializacion == "veneno" else 0) + bonus_veneno_evo
			bala.bonus_cadena = (2 if especializacion == "cadena" else 0) + bonus_cadena_base + bonus_evo_cadena
			bala.bonus_critico = bonus_critico_base
			bala.radio_explosion = radio_explosion_base
			bala.mult_danio_area = mult_danio_area_base
			bala.factor_ralentizacion = ralentizacion_base
			bala.empuje_distancia = fuerza_empuje_bala if aplicar_empuje_ahora else 0.0
			
			get_tree().current_scene.add_child(bala)
			bala.global_position = punto_disparo.global_position
			if bala.global_position.distance_to(punto_impacto) > 0.05:
				bala.look_at(punto_impacto, Vector3.UP)
			else:
				bala.global_rotation = punto_disparo.global_rotation
				
			if off_x != 0.0:
				bala.translate_object_local(Vector3(off_x, 0.0, 0.0))
			if dispersion_base > 0.0:
				bala.rotate_object_local(Vector3.UP, deg_to_rad(randf_range(-dispersion_base, dispersion_base)))
				bala.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(-dispersion_base * 0.5, dispersion_base * 0.5)))
				
			var malla_bala: CSGSphere3D = bala.get_node_or_null("CSGSphere3D") as CSGSphere3D
			if malla_bala:
				malla_bala.material_override = mat_bala

func calcular_punto_intercepcion(cuerpo_objetivo: Node3D) -> Vector3:
	var pos_actual: Vector3 = cuerpo_objetivo.global_position + Vector3(0.0, 1.0, 0.0)
	var enemigo_nodo: Node = cuerpo_objetivo.get_parent()
	if not is_instance_valid(enemigo_nodo) or not enemigo_nodo.has_method("obtener_posicion_futura"):
		return pos_actual
		
	var origen_disparo: Vector3 = punto_disparo.global_position
	var vel_proyectil: float = max(1.0, velocidad_bala)
	var punto_predicho: Vector3 = pos_actual
	
	for _i in range(3):
		var distancia: float = origen_disparo.distance_to(punto_predicho)
		var tiempo_vuelo: float = distancia / vel_proyectil
		punto_predicho = enemigo_nodo.obtener_posicion_futura(tiempo_vuelo)
		
	return punto_predicho