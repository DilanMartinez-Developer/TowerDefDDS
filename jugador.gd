extends CharacterBody3D

@export var velocidad: float = 7.0
@export var velocidad_salto: float = 5.5
@export var sensibilidad_raton: float = 0.002

@onready var cabeza: Node3D = $Cabeza
@onready var camara: Camera3D = $Cabeza/Camera3D
@onready var raycast: RayCast3D = $Cabeza/Camera3D/RayCast3D
@onready var rueda_torretas: RuedaTorretas = get_tree().current_scene.find_child("RuedaTorretas", true, false) as RuedaTorretas

var escena_bala: PackedScene = preload("res://bala.tscn")
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var holograma_actual: Node3D = null
var material_holograma: StandardMaterial3D
var torreta_resaltada_actual: Node3D = null

# --- ARMA PERSONAL EN PRIMERA PERSONA ---
var pivote_arma: Node3D
var malla_cuerpo_arma: MeshInstance3D
var malla_canon_arma: MeshInstance3D
var boca_canon: Marker3D
var cooldown_disparo_arma: float = 0.0
var impulso_anim_arma: float = 0.0

const POS_ARMA_BASE := Vector3(0.32, -0.24, -0.48)

# --- TABLET FÍSICA 3D EN LA MANO ---
var pivote_tablet: Node3D
var viewport_tablet: SubViewport
var ui_tablet_3d: TabletUI
var tablet_en_mano: bool = false
var tablet_en_zoom: bool = false
var tiempo_balanceo: float = 0.0
var fov_base: float = 75.0

const FOV_ZOOM_TABLET: float = 52.0

const POS_TABLET_GUARDADA := Vector3(-0.34, -0.68, -0.35)
const ROT_TABLET_GUARDADA := Vector3(deg_to_rad(-65.0), deg_to_rad(25.0), deg_to_rad(-10.0))

const POS_TABLET_MANO := Vector3(-0.30, -0.17, -0.52)
const ROT_TABLET_MANO := Vector3(deg_to_rad(-14.0), deg_to_rad(22.0), deg_to_rad(-4.0))

const POS_TABLET_ZOOM := Vector3(0.0, 0.0, -0.34)
const ROT_TABLET_ZOOM := Vector3.ZERO

func _ready() -> void:
	sensibilidad_raton = GameManager.sensibilidad_raton
	fov_base = GameManager.fov_camara
	camara.fov = fov_base
	GameManager.ajustes_cambiados.connect(_on_ajustes_cambiados)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	raycast.add_exception(self)

	material_holograma = StandardMaterial3D.new()
	material_holograma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_holograma.albedo_color = Color(0.0, 1.0, 0.3, 0.45)

	construir_arma_3d()
	construir_tablet_3d()
	actualizar_visual_arma(GameManager.arma_equipada)
	
	GameManager.seleccion_torreta_cambiada.connect(_on_seleccion_torreta_cambiada)
	GameManager.arma_equipada_cambiada.connect(actualizar_visual_arma)
	GameManager.pausa_cambiada.connect(_on_pausa_cambiada)
	GameManager.objetivo_marcado_cambiado.connect(_on_objetivo_marcado_cambiado)

func construir_arma_3d() -> void:
	pivote_arma = Node3D.new()
	pivote_arma.position = POS_ARMA_BASE
	camara.add_child(pivote_arma)
	
	malla_cuerpo_arma = MeshInstance3D.new()
	var caja_cuerpo := BoxMesh.new()
	caja_cuerpo.size = Vector3(0.09, 0.13, 0.34)
	malla_cuerpo_arma.mesh = caja_cuerpo
	pivote_arma.add_child(malla_cuerpo_arma)
	
	malla_canon_arma = MeshInstance3D.new()
	var caja_canon := BoxMesh.new()
	caja_canon.size = Vector3(0.055, 0.055, 0.28)
	malla_canon_arma.mesh = caja_canon
	malla_canon_arma.position = Vector3(0.0, 0.025, -0.24)
	pivote_arma.add_child(malla_canon_arma)
	
	boca_canon = Marker3D.new()
	boca_canon.position = Vector3(0.0, 0.025, -0.42)
	pivote_arma.add_child(boca_canon)

func actualizar_visual_arma(tipo: String) -> void:
	if not malla_cuerpo_arma or not malla_canon_arma:
		return
		
	var mat_cuerpo := StandardMaterial3D.new()
	mat_cuerpo.metallic = 0.65
	mat_cuerpo.roughness = 0.3
	
	var mat_canon := StandardMaterial3D.new()
	mat_canon.metallic = 0.75
	mat_canon.roughness = 0.25
	
	match tipo:
		"cuchillo":
			mat_cuerpo.albedo_color = Color(0.15, 0.12, 0.1)
			mat_canon.albedo_color = Color(0.78, 0.82, 0.88)
			mat_canon.metallic = 0.92
			mat_canon.roughness = 0.18
			malla_cuerpo_arma.scale = Vector3(0.45, 0.45, 0.48)
			malla_canon_arma.scale = Vector3(0.22, 0.72, 1.05)
			malla_canon_arma.position = Vector3(0.0, 0.015, -0.21)
			boca_canon.position = Vector3(0.0, 0.015, -0.35)
		"rifle":
			mat_cuerpo.albedo_color = Color(0.22, 0.28, 0.35)
			mat_canon.albedo_color = Color(0.18, 0.22, 0.28)
			malla_cuerpo_arma.scale = Vector3(0.95, 1.0, 1.35)
			malla_canon_arma.scale = Vector3(0.85, 0.85, 1.45)
			malla_canon_arma.position = Vector3(0.0, 0.025, -0.32)
			boca_canon.position = Vector3(0.0, 0.025, -0.54)
		"escopeta":
			mat_cuerpo.albedo_color = Color(0.45, 0.24, 0.14)
			mat_canon.albedo_color = Color(0.2, 0.2, 0.22)
			malla_cuerpo_arma.scale = Vector3(1.25, 1.15, 1.2)
			malla_canon_arma.scale = Vector3(1.35, 1.25, 1.15)
			malla_canon_arma.position = Vector3(0.0, 0.025, -0.27)
			boca_canon.position = Vector3(0.0, 0.025, -0.46)
		_:
			mat_cuerpo.albedo_color = Color(0.16, 0.18, 0.22)
			mat_canon.albedo_color = Color(0.25, 0.28, 0.32)
			malla_cuerpo_arma.scale = Vector3(0.9, 0.95, 0.85)
			malla_canon_arma.scale = Vector3(0.9, 0.9, 0.8)
			malla_canon_arma.position = Vector3(0.0, 0.025, -0.20)
			boca_canon.position = Vector3(0.0, 0.025, -0.34)
			
	malla_cuerpo_arma.material_override = mat_cuerpo
	malla_canon_arma.material_override = mat_canon

func construir_tablet_3d() -> void:
	pivote_tablet = Node3D.new()
	pivote_tablet.position = POS_TABLET_GUARDADA
	pivote_tablet.rotation = ROT_TABLET_GUARDADA
	pivote_tablet.visible = false
	camara.add_child(pivote_tablet)
	
	viewport_tablet = SubViewport.new()
	viewport_tablet.size = Vector2i(1280, 800)
	viewport_tablet.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	pivote_tablet.add_child(viewport_tablet)
	
	ui_tablet_3d = TabletUI.new()
	viewport_tablet.add_child(ui_tablet_3d)
	
	var carcasa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.46, 0.30, 0.018)
	carcasa.mesh = caja
	
	var mat_carcasa := StandardMaterial3D.new()
	mat_carcasa.albedo_color = Color(0.12, 0.14, 0.18)
	mat_carcasa.metallic = 0.75
	mat_carcasa.roughness = 0.35
	carcasa.material_override = mat_carcasa
	pivote_tablet.add_child(carcasa)
	
	var pantalla_mesh := MeshInstance3D.new()
	var plano := QuadMesh.new()
	plano.size = Vector2(0.435, 0.275)
	pantalla_mesh.mesh = plano
	pantalla_mesh.position = Vector3(0.0, 0.0, 0.0105)
	
	var mat_pantalla := StandardMaterial3D.new()
	mat_pantalla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_pantalla.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat_pantalla.albedo_texture = viewport_tablet.get_texture()
	pantalla_mesh.material_override = mat_pantalla
	pivote_tablet.add_child(pantalla_mesh)

func alternar_tablet_mano() -> void:
	if GameManager.esta_game_over or GameManager.esta_pausado:
		return
	tablet_en_mano = not tablet_en_mano
	if tablet_en_mano:
		tablet_en_zoom = false
		pivote_tablet.visible = true
		ui_tablet_3d.establecer_texto_ayuda(false)
		ui_tablet_3d.actualizar_datos()
		if GameManager.torreta_seleccionada != "":
			GameManager.seleccionar_torreta("")
	else:
		tablet_en_zoom = false

func alternar_zoom_tablet() -> void:
	if not tablet_en_mano:
		return
	tablet_en_zoom = not tablet_en_zoom
	ui_tablet_3d.establecer_texto_ayuda(tablet_en_zoom)
	ui_tablet_3d.actualizar_datos()

func _on_pausa_cambiada(pausado: bool) -> void:
	if pausado and tablet_en_mano:
		tablet_en_mano = false
		tablet_en_zoom = false

func _on_ajustes_cambiados() -> void:
	sensibilidad_raton = GameManager.sensibilidad_raton
	fov_base = GameManager.fov_camara

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.esta_game_over or GameManager.esta_pausado:
		return
		
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			alternar_tablet_mano()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_1:
			GameManager.equipar_arma("cuchillo")
			return
		elif event.keycode == KEY_2:
			GameManager.equipar_arma("pistola")
			return
		elif event.keycode == KEY_3:
			GameManager.equipar_arma("escopeta")
			return
		elif event.keycode == KEY_4:
			GameManager.equipar_arma("rifle")
			return
		elif event.keycode == KEY_Q and GameManager.torreta_seleccionada != "":
			GameManager.seleccionar_torreta("")
			return
		elif event.keycode == KEY_R:
			intentar_sobrecargar_torreta_mirada()
			get_viewport().set_input_as_handled()
			return
			
	if event.is_action_pressed("interactuar"):
		var torreta_mirada: Node3D = obtener_torreta_mirada()
		if is_instance_valid(torreta_mirada):
			GameManager.solicitar_inspeccion_torreta(torreta_mirada)
			get_viewport().set_input_as_handled()
			return

	if rueda_torretas and rueda_torretas.activa:
		return
		
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not tablet_en_zoom:
			rotate_y(-event.relative.x * sensibilidad_raton)
			cabeza.rotate_x(-event.relative.y * sensibilidad_raton)
			cabeza.rotation.x = clamp(cabeza.rotation.x, deg_to_rad(-80), deg_to_rad(80))
		
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if tablet_en_zoom:
				alternar_zoom_tablet()
				get_viewport().set_input_as_handled()
			elif GameManager.torreta_seleccionada != "":
				GameManager.seleccionar_torreta("")
				get_viewport().set_input_as_handled()
			else:
				var enemigo_mirado: Node3D = obtener_enemigo_mirado()
				if is_instance_valid(enemigo_mirado):
					GameManager.marcar_objetivo_prioritario(enemigo_mirado)
					var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
					if hud and hud.has_method("mostrar_aviso_rapido"):
						hud.mostrar_aviso_rapido("Objetivo prioritario marcado (+20% daño)", Color(1.0, 0.35, 0.3))
					get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if tablet_en_mano:
				alternar_zoom_tablet()
				get_viewport().set_input_as_handled()
			elif GameManager.torreta_seleccionada != "":
				intentar_construir_torreta()
			else:
				intentar_disparar_arma()
					

func _physics_process(delta: float) -> void:
	GameManager.actualizar_interacciones_activas(delta)
	if cooldown_disparo_arma > 0.0:
		cooldown_disparo_arma = max(0.0, cooldown_disparo_arma - delta)
		
	if not is_on_floor():
		velocity.y -= gravedad * delta
		
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = velocidad_salto
		
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not tablet_en_mano and GameManager.torreta_seleccionada == "" and not (rueda_torretas and rueda_torretas.activa):
			intentar_disparar_arma()
		
	var velocidad_actual: float = velocidad * GameManager.mult_velocidad_jugador * (1.0 + float(obtener_buffs_aura_torretas()["buff"]))
	var input_dir: Vector2 = Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var direccion: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direccion:
		velocity.x = direccion.x * velocidad_actual
		velocity.z = direccion.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0, velocidad_actual)
		velocity.z = move_toward(velocity.z, 0, velocidad_actual)
		
	move_and_slide()
	actualizar_animacion_arma(delta, direccion.length() > 0.1)
	actualizar_animacion_tablet(delta, direccion.length() > 0.1)
	actualizar_holograma()

func intentar_disparar_arma() -> void:
	
	if cooldown_disparo_arma > 0.0:
		return
		
	var tipo: String = GameManager.arma_equipada
	if not GameManager.ARMAS.has(tipo):
		return
		
	var info: Dictionary = GameManager.ARMAS[tipo]
	var stats: Dictionary = GameManager.obtener_estadisticas_arma(tipo)
	cooldown_disparo_arma = float(stats["intervalo"])
	
	# --- ATAQUE CUERPO A CUERPO (CUCHILLO) ---
	if bool(info.get("es_melee", false)):
		impulso_anim_arma = 1.0
		ejecutar_ataque_melee(tipo, info, stats)
		return
		
	if not escena_bala:
		return
		
	impulso_anim_arma = 0.08
	var danio_proj: int = int(stats["danio_proyectil"])
	var perdigones: int = int(stats["perdigones"])
	var bonus_perf: int = int(stats.get("bonus_perforacion", 0))
	var bonus_cad: int = int(stats.get("bonus_cadena", 0))
	var dispersion: float = float(info["dispersion"])
	var vel_bala: float = float(info["velocidad_bala"])
	var color_bala: Color = info["color_bala"]
	
	var punto_objetivo: Vector3 = camara.global_position - camara.global_transform.basis.z * 60.0
	if raycast.is_colliding():
		punto_objetivo = raycast.get_collision_point()
		
	var mat_bala := StandardMaterial3D.new()
	mat_bala.albedo_color = color_bala
	mat_bala.emission_enabled = true
	mat_bala.emission = color_bala
	
	var origen_disparo: Vector3 = boca_canon.global_position if is_instance_valid(boca_canon) else camara.global_position
		
	for _i in range(perdigones):
		var bala: Area3D = escena_bala.instantiate() as Area3D
		bala.danio = danio_proj
		bala.tipo_origen = "arma_" + tipo
		bala.torreta_emisora = null
		bala.velocidad = vel_bala
		bala.bonus_perforacion = bonus_perf
		bala.bonus_cadena = bonus_cad
		
		get_tree().current_scene.add_child(bala)
		bala.global_position = origen_disparo
		if bala.global_position.distance_to(punto_objetivo) > 0.05:
			bala.look_at(punto_objetivo, Vector3.UP)
		else:
			bala.global_rotation = camara.global_rotation
			
		if dispersion > 0.0:
			bala.rotate_object_local(Vector3.UP, deg_to_rad(randf_range(-dispersion, dispersion)))
			bala.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(-dispersion * 0.5, dispersion * 0.5)))
			
		var malla_bala: CSGSphere3D = bala.get_node_or_null("CSGSphere3D") as CSGSphere3D
		if malla_bala:
			malla_bala.material_override = mat_bala

func ejecutar_ataque_melee(tipo: String, info: Dictionary, stats: Dictionary) -> void:
	var alcance: float = float(info.get("alcance_melee", 2.8))
	var origen: Vector3 = camara.global_position
	var frente: Vector3 = -camara.global_transform.basis.z.normalized()
	
	var mejor_enemigo: Node = null
	var mejor_dist: float = alcance
	
	# 1. Comprobación directa con la mira
	if raycast.is_colliding():
		var col: Object = raycast.get_collider()
		if col is Node and (col as Node).is_in_group("enemigos"):
			var d: float = origen.distance_to(raycast.get_collision_point())
			if d <= alcance:
				mejor_enemigo = (col as Node).get_parent()
				mejor_dist = d
				
	# 2. Cono frontal cercano para facilitar el golpe en movimiento
	if mejor_enemigo == null:
		for nodo: Node in get_tree().get_nodes_in_group("enemigos"):
			var cuerpo_ene: Node3D = nodo as Node3D
			if not is_instance_valid(cuerpo_ene):
				continue
			var pos_centro: Vector3 = cuerpo_ene.global_position + Vector3(0.0, 0.9, 0.0)
			var vec: Vector3 = pos_centro - origen
			var dist: float = vec.length()
			if dist <= mejor_dist and frente.dot(vec.normalized()) > 0.72:
				mejor_dist = dist
				mejor_enemigo = cuerpo_ene.get_parent()
				
	if is_instance_valid(mejor_enemigo) and mejor_enemigo.has_method("recibir_danio"):
		var danio_base: int = randi_range(int(stats["danio_min"]), int(stats["danio_max"]))
		var danio_final: int = danio_base
		var tipo_visual: String = "normal"
		
		if GameManager.prob_critico_global > 0.0 and randf() < clamp(GameManager.prob_critico_global, 0.0, 1.0):
			danio_final = roundi(float(danio_base) * GameManager.mult_danio_critico)
			tipo_visual = "critico"
			
		var vida_antes: int = int(mejor_enemigo.vida_actual) if "vida_actual" in mejor_enemigo else danio_final
		var vida_max_ene: int = int(mejor_enemigo.vida_maxima) if "vida_maxima" in mejor_enemigo else vida_antes
		var umbral_remate: int = max(1, roundi(float(vida_max_ene) * 0.35))
		var es_remate_habil: bool = (vida_antes <= umbral_remate) or (danio_final >= vida_antes)
		
		mejor_enemigo.recibir_danio(danio_final, tipo_visual)
		GameManager.registrar_danio_torreta("arma_" + tipo, danio_final)
		
		if GameManager.danio_veneno_por_segundo > 0 and mejor_enemigo.has_method("aplicar_veneno"):
			mejor_enemigo.aplicar_veneno(GameManager.danio_veneno_por_segundo, GameManager.duracion_veneno, "arma_" + tipo)
			
		if es_remate_habil:
			var oro_base_ene: int = int(mejor_enemigo.recompensa_oro) if "recompensa_oro" in mejor_enemigo else 2
			var bono_oro_remate: int = max(2, roundi(float(oro_base_ene) * 0.5))
			GameManager.ganar_oro(bono_oro_remate)
			GameManager.reducir_cooldown_sobrecarga(2.5)
			var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
			if hud and hud.has_method("mostrar_aviso_rapido"):
				hud.mostrar_aviso_rapido("¡Remate melee! +" + str(bono_oro_remate) + " Oro | -2.5s CD Sobrecarga", Color(1.0, 0.78, 0.2))

func actualizar_animacion_arma(delta: float, en_movimiento: bool) -> void:
	if not pivote_arma:
		return
		
	var mostrar_arma: bool = not tablet_en_mano and GameManager.torreta_seleccionada == ""
	pivote_arma.visible = mostrar_arma
	if not mostrar_arma:
		return
		
	impulso_anim_arma = lerp(impulso_anim_arma, 0.0, 16.0 * delta)
	var pos_obj: Vector3 = POS_ARMA_BASE
	var rot_obj := Vector3.ZERO
	
	if GameManager.arma_equipada == "cuchillo":
		pos_obj += Vector3(-impulso_anim_arma * 0.14, -impulso_anim_arma * 0.04, -impulso_anim_arma * 0.24)
		rot_obj = Vector3(-impulso_anim_arma * 0.65, impulso_anim_arma * 0.45, impulso_anim_arma * 0.55)
	else:
		pos_obj += Vector3(0.0, 0.0, impulso_anim_arma)
		rot_obj = Vector3(impulso_anim_arma * 1.8, 0.0, 0.0)
	
	if en_movimiento and not tablet_en_mano:
		pos_obj.y += sin(tiempo_balanceo * 1.4) * 0.008
		pos_obj.x += cos(tiempo_balanceo * 0.7) * 0.007
		
	pivote_arma.position = pivote_arma.position.lerp(pos_obj, 18.0 * delta)
	pivote_arma.rotation = pivote_arma.rotation.lerp(rot_obj, 18.0 * delta)

func actualizar_animacion_tablet(delta: float, en_movimiento: bool) -> void:
	if not pivote_tablet:
		return
		
	var pos_objetivo: Vector3 = POS_TABLET_GUARDADA
	var rot_objetivo: Vector3 = ROT_TABLET_GUARDADA
	var fov_objetivo: float = fov_base
	
	if tablet_en_mano:
		if tablet_en_zoom:
			pos_objetivo = POS_TABLET_ZOOM
			rot_objetivo = ROT_TABLET_ZOOM
			fov_objetivo = FOV_ZOOM_TABLET
		else:
			pos_objetivo = POS_TABLET_MANO
			rot_objetivo = ROT_TABLET_MANO
			if en_movimiento:
				tiempo_balanceo += delta * 9.0
				pos_objetivo.y += sin(tiempo_balanceo) * 0.008
				pos_objetivo.x += cos(tiempo_balanceo * 0.5) * 0.006
			else:
				tiempo_balanceo = 0.0
	else:
		if en_movimiento:
			tiempo_balanceo += delta * 9.0
		else:
			tiempo_balanceo = 0.0
				
	var rapidez: float = 12.0 * delta
	pivote_tablet.position = pivote_tablet.position.lerp(pos_objetivo, rapidez)
	pivote_tablet.rotation = pivote_tablet.rotation.lerp(rot_objetivo, rapidez)
	camara.fov = lerp(camara.fov, fov_objetivo, rapidez)
	
	if not tablet_en_mano and pivote_tablet.position.distance_to(POS_TABLET_GUARDADA) < 0.03:
		pivote_tablet.visible = false

func intentar_sobrecargar_torreta_mirada() -> void:
	var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
	if GameManager.cooldown_sobrecarga_jugador > 0.0:
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Sobrecarga en enfriamiento (%.1fs)" % GameManager.cooldown_sobrecarga_jugador, Color(1.0, 0.55, 0.25))
		return
		
	var torreta_mirada: Node3D = obtener_torreta_mirada()
	if not is_instance_valid(torreta_mirada):
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Apunta a una torreta cercana para sobrecargarla [R]", Color(0.85, 0.85, 0.9))
		return
		
	if torreta_mirada.has_method("activar_sobrecarga"):
		torreta_mirada.activar_sobrecarga(GameManager.DURACION_SOBRECARGA_TORRETA)
		GameManager.cooldown_sobrecarga_jugador = GameManager.COOLDOWN_SOBRECARGA_BASE
		GameManager.sobrecarga_jugador_actualizada.emit(GameManager.DURACION_SOBRECARGA_TORRETA, GameManager.cooldown_sobrecarga_jugador)
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("¡Torreta sobrecargada! +45% Daño / +40% Cadencia (6s)", Color(1.0, 0.65, 0.15))

func obtener_enemigo_mirado() -> Node3D:
	if not raycast.is_colliding():
		return null
	var col: Object = raycast.get_collider()
	if col is Node3D and (col as Node3D).is_in_group("enemigos"):
		return col as Node3D
	return null

func _on_objetivo_marcado_cambiado(cuerpo_marcado: Node3D) -> void:
	for nodo: Node in get_tree().get_nodes_in_group("enemigos"):
		var cuerpo_ene: Node3D = nodo as Node3D
		if not is_instance_valid(cuerpo_ene):
			continue
		var ene_nodo: Node = cuerpo_ene.get_parent()
		if is_instance_valid(ene_nodo) and ene_nodo.has_method("establecer_marcado"):
			ene_nodo.establecer_marcado(cuerpo_ene == cuerpo_marcado)

func _on_seleccion_torreta_cambiada(tipo: String) -> void:
	if tipo != "" and tablet_en_mano:
		tablet_en_mano = false
		tablet_en_zoom = false
		
	if is_instance_valid(holograma_actual):
		holograma_actual.queue_free()
		holograma_actual = null
		
	if tipo == "" or not GameManager.TORRETAS.has(tipo):
		return
		
	var ruta_escena: String = GameManager.TORRETAS[tipo]["escena"]
	var escena_cargada: PackedScene = load(ruta_escena)
	if escena_cargada:
		holograma_actual = escena_cargada.instantiate()
		holograma_actual.process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().current_scene.add_child(holograma_actual)
		aplicar_estilo_fantasma(holograma_actual)
		
		agregar_aro_espacio(holograma_actual, GameManager.obtener_radio_espacio(tipo), Color(0.2, 1.0, 0.4, 0.55))
		
		var stats_t: Dictionary = GameManager.obtener_estadisticas_torreta(tipo)
		var alcance_t: float = float(stats_t.get("alcance", 10.0))
		agregar_aro_espacio(holograma_actual, alcance_t, Color(0.25, 0.85, 1.0, 0.32))

func agregar_aro_espacio(padre: Node3D, radio: float, color_aro: Color) -> void:
	var aro := CSGTorus3D.new()
	aro.inner_radius = max(0.1, radio - 0.06)
	aro.outer_radius = radio
	aro.sides = 48
	aro.ring_sides = 6
	aro.position = Vector3(0.0, 0.04, 0.0)
	
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color_aro
	aro.material_override = mat
	padre.add_child(aro)

func actualizar_holograma() -> void:
	actualizar_resaltado_torreta_mirada()
	
	if not is_instance_valid(holograma_actual):
		return
		
	if tablet_en_mano or (rueda_torretas and rueda_torretas.activa) or not raycast.is_colliding():
		holograma_actual.visible = false
		return
		
	var normal: Vector3 = raycast.get_collision_normal()
	if normal.y > 0.8:
		var punto: Vector3 = raycast.get_collision_point()
		holograma_actual.visible = true
		holograma_actual.global_position = punto
		holograma_actual.rotation.y = rotation.y
		
		var tipo: String = GameManager.torreta_seleccionada
		if puede_colocar_en(punto, tipo):
			material_holograma.albedo_color = Color(0.0, 1.0, 0.3, 0.45)
		else:
			material_holograma.albedo_color = Color(1.0, 0.15, 0.15, 0.45)
	else:
		holograma_actual.visible = false

func actualizar_resaltado_torreta_mirada() -> void:
	var mirada: Node3D = obtener_torreta_mirada()
	if mirada != torreta_resaltada_actual:
		if is_instance_valid(torreta_resaltada_actual) and torreta_resaltada_actual.has_method("establecer_resaltado_inspeccion"):
			torreta_resaltada_actual.establecer_resaltado_inspeccion(false)
		torreta_resaltada_actual = mirada
		if is_instance_valid(torreta_resaltada_actual) and torreta_resaltada_actual.has_method("establecer_resaltado_inspeccion"):
			torreta_resaltada_actual.establecer_resaltado_inspeccion(true)

func puede_colocar_en(punto: Vector3, tipo: String) -> bool:
	var coste: int = GameManager.obtener_coste_torreta(tipo)
	if GameManager.oro < coste:
		return false
	if not GameManager.puede_construir_mas_torretas(tipo):
		return false
	if not GameManager.hay_espacio_libre_para_torreta(punto, tipo):
		return false
	return true

func intentar_construir_torreta() -> void:
	var tipo: String = GameManager.torreta_seleccionada
	if tipo == "" or not is_instance_valid(holograma_actual) or not holograma_actual.visible:
		return
		
	var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
	var punto: Vector3 = raycast.get_collision_point()
	
	if not GameManager.puede_construir_mas_torretas(tipo):
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Límite máximo alcanzado para esta torreta", Color(1.0, 0.4, 0.35))
		GameManager.seleccionar_torreta("")
		return
		
	var coste: int = GameManager.obtener_coste_torreta(tipo)
	if GameManager.oro < coste:
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Oro insuficiente (" + str(coste) + " Oro)", Color(1.0, 0.4, 0.35))
		return
		
	if not GameManager.hay_espacio_libre_para_torreta(punto, tipo):
		if hud and hud.has_method("mostrar_aviso_rapido"):
			hud.mostrar_aviso_rapido("Espacio bloqueado por otra torreta", Color(1.0, 0.65, 0.25))
		return
		
	if GameManager.comprar_torreta(tipo):
		var ruta_escena: String = GameManager.TORRETAS[tipo]["escena"]
		var escena_cargada: PackedScene = load(ruta_escena)
		var nueva_torreta: Node3D = escena_cargada.instantiate()
		if "tipo_torreta" in nueva_torreta:
			nueva_torreta.tipo_torreta = tipo
		get_tree().current_scene.add_child(nueva_torreta)
		nueva_torreta.global_position = punto
		nueva_torreta.rotation.y = rotation.y
		GameManager.registrar_torreta_en_mapa(nueva_torreta, tipo, punto)
		
		var siguiente_coste: int = GameManager.obtener_coste_torreta(tipo)
		if not GameManager.puede_construir_mas_torretas(tipo) or GameManager.oro < siguiente_coste:
			GameManager.seleccionar_torreta("")

func obtener_torreta_mirada() -> Node3D:
	if tablet_en_mano or GameManager.torreta_seleccionada != "" or not raycast.is_colliding():
		return null
	var col: Object = raycast.get_collider()
	if col is Node3D and (col as Node3D).is_in_group("torretas_construidas"):
		if global_position.distance_to((col as Node3D).global_position) <= 8.5:
			return col as Node3D
	return null

func aplicar_estilo_fantasma(nodo: Node) -> void:
	if nodo is CollisionShape3D or nodo is CollisionPolygon3D:
		nodo.disabled = true
	if nodo is MeshInstance3D:
		nodo.material_override = material_holograma
	elif nodo is CSGShape3D:
		nodo.material_override = material_holograma
		nodo.use_collision = false
	for hijo: Node in nodo.get_children():
		aplicar_estilo_fantasma(hijo)

# Añadir en jugador.gd:
func obtener_buffs_aura_torretas() -> Dictionary:
	var mejor_buff: float = 0.0
	var mejor_piercing: int = 0
	for nodo: Node in get_tree().get_nodes_in_group("torretas_construidas"):
		var t: Node3D = nodo as Node3D
		if not is_instance_valid(t):
			continue
		if "aura_jugador_buff_base" in t and (float(t.aura_jugador_buff_base) > 0.0 or int(t.aura_piercing_base) > 0):
			var radio: float = float(t.obtener_radio_aura_efectivo()) if t.has_method("obtener_radio_aura_efectivo") else 4.0
			if global_position.distance_to(t.global_position) <= radio:
				mejor_buff = max(mejor_buff, float(t.aura_jugador_buff_base))
				mejor_piercing = max(mejor_piercing, int(t.aura_piercing_base))
	return {"buff": mejor_buff, "piercing": mejor_piercing}
