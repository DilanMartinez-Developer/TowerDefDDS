extends Area3D

@export var velocidad: float = 25.0
@export var danio: int = 35
var tipo_origen: String = ""
var torreta_emisora: Node3D = null

var bonus_perforacion: int = 0
var bonus_veneno: int = 0
var bonus_cadena: int = 0
var bonus_critico: float = 0.0
var radio_explosion: float = 0.0
var mult_danio_area: float = 0.70
var factor_ralentizacion: float = 0.0
var duracion_ralentizacion: float = 3.0
var empuje_distancia: float = 0.0
var perforaciones_restantes: int = 0
var enemigos_impactados: Array[int] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	perforaciones_restantes = GameManager.perforacion_balas + bonus_perforacion
	get_tree().create_timer(3.0).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	if GameManager.esta_pausado:
		return
	position -= transform.basis.z * velocidad * delta

func _on_body_entered(body: Node3D) -> void:
	var enemigo: Node = body.get_parent()
	
	if not body.is_in_group("enemigos"):
		return
	
	if empuje_distancia > 0.0 and enemigo.has_method("aplicar_empuje"):
		enemigo.aplicar_empuje(empuje_distancia)

	
	if not is_instance_valid(enemigo):
		return
		
	var id_enemigo: int = enemigo.get_instance_id()
	if id_enemigo in enemigos_impactados:
		return
	enemigos_impactados.append(id_enemigo)
	
	# 1. Cálculo de Golpe Crítico
	var danio_final: int = danio
	var tipo_visual: String = "normal"
	var prob_crit_total: float = clamp(GameManager.prob_critico_global + bonus_critico, 0.0, 1.0)
	if prob_crit_total > 0.0 and randf() < prob_crit_total:
		danio_final = roundi(float(danio) * GameManager.mult_danio_critico)
		tipo_visual = "critico"
		
	# 2. Impacto Principal + Chispa visual
	var pos_impacto: Vector3 = body.global_position + Vector3(0.0, 0.85, 0.0)
	crear_chispa_impacto(pos_impacto, tipo_visual == "critico")
	
	if enemigo.has_method("recibir_danio"):
		enemigo.recibir_danio(danio_final, tipo_visual)
		GameManager.registrar_danio_torreta(tipo_origen, danio_final)
		if is_instance_valid(torreta_emisora) and torreta_emisora.has_method("registrar_danio_propio"):
			torreta_emisora.registrar_danio_propio(danio_final)
			
	# 2B. Daño en Área (Explosión AoE con onda expansiva visual)
	if radio_explosion > 0.0:
		crear_onda_explosion(body.global_position, radio_explosion, factor_ralentizacion > 0.0)
		aplicar_danio_area(body.global_position, id_enemigo, danio_final)
		
	# 2C. Ralentización Criogénica
	if factor_ralentizacion > 0.0 and enemigo.has_method("aplicar_ralentizacion"):
		enemigo.aplicar_ralentizacion(factor_ralentizacion, duracion_ralentizacion)
		
	# 3. Aplicación de Veneno
	var veneno_total: int = GameManager.danio_veneno_por_segundo + bonus_veneno
	if veneno_total > 0 and enemigo.has_method("aplicar_veneno"):
		enemigo.aplicar_veneno(veneno_total, GameManager.duracion_veneno, tipo_origen, torreta_emisora)
		
	# 4. Rebote en Cadena Eléctrica con arcos 3D
	var cadena_total: int = GameManager.rebotes_cadena + bonus_cadena
	if cadena_total > 0:
		aplicar_rebote_cadena(pos_impacto, id_enemigo, danio_final, cadena_total, veneno_total)
		
	# 5. Perforación de Balas
	if perforaciones_restantes > 0:
		perforaciones_restantes -= 1
		danio = max(1, roundi(float(danio) * 0.85))
	else:
		queue_free()

func crear_chispa_impacto(pos: Vector3, es_critico: bool) -> void:
	var escena: Node = get_tree().current_scene
	if not escena:
		return
	var chispa := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	var radio_ini: float = 0.28 if es_critico else 0.16
	esfera.radius = radio_ini
	esfera.height = radio_ini * 2.0
	esfera.radial_segments = 8
	esfera.rings = 4
	chispa.mesh = esfera
	
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.15, 0.9) if es_critico else Color(1.0, 0.95, 0.8, 0.8)
	chispa.material_override = mat
	
	escena.add_child(chispa)
	chispa.global_position = pos
	
	var tw: Tween = chispa.create_tween()
	tw.set_parallel(true)
	tw.tween_property(chispa, "scale", Vector3.ONE * 2.2, 0.14)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(chispa.queue_free)

func crear_onda_explosion(centro: Vector3, radio: float, es_crio: bool) -> void:
	var escena: Node = get_tree().current_scene
	if not escena:
		return
	var onda := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 16
	esfera.rings = 8
	onda.mesh = esfera
	
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.35, 0.92, 1.0, 0.65) if es_crio else Color(1.0, 0.45, 0.1, 0.65)
	onda.material_override = mat
	
	escena.add_child(onda)
	onda.global_position = centro + Vector3(0.0, 0.4, 0.0)
	onda.scale = Vector3.ONE * 0.2
	
	var tw: Tween = onda.create_tween()
	tw.set_parallel(true)
	tw.tween_property(onda, "scale", Vector3.ONE * radio, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(onda.queue_free)

func crear_rayo_cadena(desde: Vector3, hasta: Vector3) -> void:
	var escena: Node = get_tree().current_scene
	if not escena:
		return
	var dist: float = desde.distance_to(hasta)
	if dist <= 0.05:
		return
		
	var rayo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.045
	cil.bottom_radius = 0.045
	cil.height = dist
	cil.radial_segments = 6
	rayo.mesh = cil
	
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.45, 0.9, 1.0, 0.95)
	rayo.material_override = mat
	
	escena.add_child(rayo)
	rayo.global_position = (desde + hasta) * 0.5
	rayo.look_at(hasta, Vector3.UP)
	rayo.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))
	
	var tw: Tween = rayo.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(rayo.queue_free)

func aplicar_rebote_cadena(origen_pos: Vector3, id_inicial: int, danio_base_impacto: int, saltos_max: int, veneno_total: int) -> void:
	var radio_salto: float = 5.5
	var danio_salto: int = max(1, roundi(float(danio_base_impacto) * 0.65))
	
	var visitados: Array[int] = [id_inicial]
	var pos_actual: Vector3 = origen_pos
	var nodos_enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
	
	for _s in range(saltos_max):
		var mejor_cuerpo: Node3D = null
		var mejor_dist: float = radio_salto
		
		for nodo: Node in nodos_enemigos:
			var cuerpo_ene: Node3D = nodo as Node3D
			if not is_instance_valid(cuerpo_ene):
				continue
			var padre_ene: Node = cuerpo_ene.get_parent()
			if not is_instance_valid(padre_ene):
				continue
			var id_cand: int = padre_ene.get_instance_id()
			if id_cand in visitados:
				continue
				
			var dist: float = pos_actual.distance_to(cuerpo_ene.global_position)
			if dist < mejor_dist:
				mejor_dist = dist
				mejor_cuerpo = cuerpo_ene
				
		if mejor_cuerpo == null:
			break
			
		var enemigo_objetivo: Node = mejor_cuerpo.get_parent()
		visitados.append(enemigo_objetivo.get_instance_id())
		var destino_rayo: Vector3 = mejor_cuerpo.global_position + Vector3(0.0, 0.85, 0.0)
		crear_rayo_cadena(pos_actual, destino_rayo)
		pos_actual = destino_rayo
		
		if enemigo_objetivo.has_method("recibir_danio"):
			enemigo_objetivo.recibir_danio(danio_salto, "cadena")
			GameManager.registrar_danio_torreta(tipo_origen, danio_salto)
			if is_instance_valid(torreta_emisora) and torreta_emisora.has_method("registrar_danio_propio"):
				torreta_emisora.registrar_danio_propio(danio_salto)
		if veneno_total > 0 and enemigo_objetivo.has_method("aplicar_veneno"):
			enemigo_objetivo.aplicar_veneno(veneno_total, GameManager.duracion_veneno, tipo_origen, torreta_emisora)

func aplicar_danio_area(centro: Vector3, id_principal: int, danio_base_impacto: int) -> void:
	var danio_splash: int = max(1, roundi(float(danio_base_impacto) * mult_danio_area))
	for nodo: Node in get_tree().get_nodes_in_group("enemigos"):
		var cuerpo_ene: Node3D = nodo as Node3D
		if not is_instance_valid(cuerpo_ene):
			continue
		var padre_ene: Node = cuerpo_ene.get_parent()
		if not is_instance_valid(padre_ene) or padre_ene.get_instance_id() == id_principal:
			continue
		if centro.distance_to(cuerpo_ene.global_position) <= radio_explosion:
			if padre_ene.has_method("recibir_danio"):
				padre_ene.recibir_danio(danio_splash, "normal")
				GameManager.registrar_danio_torreta(tipo_origen, danio_splash)
				if is_instance_valid(torreta_emisora) and torreta_emisora.has_method("registrar_danio_propio"):
					torreta_emisora.registrar_danio_propio(danio_splash)
			if factor_ralentizacion > 0.0 and padre_ene.has_method("aplicar_ralentizacion"):
				padre_ene.aplicar_ralentizacion(factor_ralentizacion, duracion_ralentizacion)
