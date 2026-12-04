extends Node

signal oro_cambiado(nuevo_oro: int)
signal vida_base_cambiada(nueva_vida: int)
signal oleada_cambiada(numero_oleada: int, estado: String)
signal oleadas_simultaneas_cambiadas(activas: int, max_sim: int, ultima: int)
signal torretas_cambiadas
signal seleccion_torreta_cambiada(tipo: String)
signal armas_cambiadas
signal arma_equipada_cambiada(tipo: String)
signal estadisticas_actualizadas
signal deck_actualizado
signal juego_terminado
signal pausa_cambiada(pausado: bool)
signal torreta_inspeccion_solicitada(torreta: Node3D)
signal puntos_ola_cambiados(nuevos_puntos: float, ganados: float)

# --- SEÑALES DE JEFE (CADA 5 RONDAS) ---
signal boss_aparecido(nombre: String, vida_actual: int, vida_maxima: int)
signal boss_vida_cambiada(vida_actual: int, vida_maxima: int)
signal boss_finalizado
signal recompensa_boss_solicitada(opciones: Array[Dictionary])


# En la sección de señales:
signal objetivo_marcado_cambiado(enemigo_cuerpo: Node3D)
signal sobrecarga_jugador_actualizada(restante: float, cooldown: float)

# En variables de estado de interacción activa:
var objetivo_marcado_cuerpo: Node3D = null
var tiempo_objetivo_marcado: float = 0.0
var cooldown_sobrecarga_jugador: float = 0.0
const COOLDOWN_SOBRECARGA_BASE: float = 14.0
const DURACION_SOBRECARGA_TORRETA: float = 6.0

# --- AJUSTES INGAME ---
signal ajustes_cambiados

var sensibilidad_raton: float = 0.002
var fov_camara: float = 75.0
var velocidad_simulacion: float = 1.0

# --- PERSISTENCIA LIGERA (CONFIGFILE) ---
const RUTA_GUARDADO: String = "user://progreso_td.cfg"

# Récords máximos alcanzados en una sola partida (Run)
var record_oleada_maxima: int = 0
var record_enemigos_run: int = 0
var record_jefes_run: int = 0
var record_danio_run: int = 0
var record_oro_run: int = 0
var partidas_jugadas: int = 0

# --- META-PROGRESIÓN: PUNTOS DE OLA Y ÁRBOL DE MEJORAS ---
var puntos_ola: float = 0.0
var niveles_meta_mejoras: Dictionary = {}

const ARBOL_MEJORAS := {
	"core_inicio": {
		"nombre": "Núcleo del Bastión",
		"rama": "Núcleo",
		"pos": Vector2(0, 0),
		"req": [],
		"max_nivel": 5,
		"coste_base": 1.0,
		"mult_coste": 1.75,
		"desc": "+2 Oro inicial y +5 HP Máx. de Base por nivel al comenzar cada partida."
	},

	# ==================== RAMA NORTE: ECONOMÍA Y LOGÍSTICA ====================
	"eco_oro_ini": {
		"nombre": "Tesorería Real",
		"rama": "Economía",
		"pos": Vector2(0, -160),
		"req": ["core_inicio"],
		"max_nivel": 5,
		"coste_base": 2.5,
		"mult_coste": 1.7,
		"desc": "+3 Oro inicial adicional por nivel."
	},
	"eco_botin": {
		"nombre": "Saqueo Eficiente",
		"rama": "Economía",
		"pos": Vector2(-190, -290),
		"req": ["eco_oro_ini"],
		"max_nivel": 5,
		"coste_base": 4.0,
		"mult_coste": 1.8,
		"desc": "+5% Oro ganado por eliminaciones por nivel."
	},
	"eco_descuento": {
		"nombre": "Planos Modulares",
		"rama": "Economía",
		"pos": Vector2(190, -290),
		"req": ["eco_oro_ini"],
		"max_nivel": 5,
		"coste_base": 4.5,
		"mult_coste": 1.85,
		"desc": "-3% Coste de construcción de todas las torretas por nivel."
	},
	"eco_deck": {
		"nombre": "Grimorio Ampliado",
		"rama": "Economía",
		"pos": Vector2(-260, -450),
		"req": ["eco_botin"],
		"max_nivel": 3,
		"coste_base": 8.0,
		"mult_coste": 2.2,
		"desc": "+1 Ranura inicial en tu Deck de cartas por nivel."
	},
	"eco_cosecha": {
		"nombre": "Marea Ascendente",
		"rama": "Economía",
		"pos": Vector2(0, -450),
		"req": ["eco_botin", "eco_descuento"],
		"max_nivel": 5,
		"coste_base": 7.0,
		"mult_coste": 2.0,
		"desc": "+12% Puntos de Ola ganados al completar oleadas por nivel."
	},
	"eco_extractor": {
		"nombre": "Ingeniería Mercantil",
		"rama": "Economía",
		"pos": Vector2(260, -450),
		"req": ["eco_descuento"],
		"max_nivel": 3,
		"coste_base": 9.0,
		"mult_coste": 2.1,
		"desc": "+15 Oro inicial extra y comienza con la Torreta Básica desbloqueada en 2 ranuras."
	},

	# ==================== RAMA ESTE: ARSENAL Y TORRETAS ====================
	"tor_danio": {
		"nombre": "Pólvora Refinada",
		"rama": "Torretas",
		"pos": Vector2(210, 0),
		"req": ["core_inicio"],
		"max_nivel": 6,
		"coste_base": 3.0,
		"mult_coste": 1.75,
		"desc": "+4% Daño permanente a TODAS las torretas por nivel."
	},
	"tor_cadencia": {
		"nombre": "Engranajes de Precisión",
		"rama": "Torretas",
		"pos": Vector2(410, -120),
		"req": ["tor_danio"],
		"max_nivel": 5,
		"coste_base": 4.5,
		"mult_coste": 1.85,
		"desc": "+4% Cadencia de disparo a TODAS las torretas por nivel."
	},
	"tor_alcance": {
		"nombre": "Sensores de Largo Alcance",
		"rama": "Torretas",
		"pos": Vector2(410, 120),
		"req": ["tor_danio"],
		"max_nivel": 5,
		"coste_base": 4.0,
		"mult_coste": 1.8,
		"desc": "+4% Alcance de detección a TODAS las torretas por nivel."
	},
	"tor_critico": {
		"nombre": "Óptica Letal",
		"rama": "Torretas",
		"pos": Vector2(630, -180),
		"req": ["tor_cadencia"],
		"max_nivel": 4,
		"coste_base": 7.5,
		"mult_coste": 2.0,
		"desc": "+3% Probabilidad de Golpe Crítico global por nivel."
	},
	"tor_mejora_barata": {
		"nombre": "Taller de Campo",
		"rama": "Torretas",
		"pos": Vector2(630, 0),
		"req": ["tor_cadencia", "tor_alcance"],
		"max_nivel": 5,
		"coste_base": 6.5,
		"mult_coste": 1.9,
		"desc": "-4% Coste de las mejoras individuales T1-T4 de torretas por nivel."
	},
	"tor_perforacion": {
		"nombre": "Munición Tungsteno",
		"rama": "Torretas",
		"pos": Vector2(630, 180),
		"req": ["tor_alcance"],
		"max_nivel": 2,
		"coste_base": 14.0,
		"mult_coste": 2.6,
		"desc": "+1 Perforación nativa en todos los proyectiles por nivel."
	},

	# ==================== RAMA OESTE: COMBATE PERSONAL (FPS) ====================
	"fps_danio": {
		"nombre": "Entrenamiento Balístico",
		"rama": "Combate FPS",
		"pos": Vector2(-210, 0),
		"req": ["core_inicio"],
		"max_nivel": 6,
		"coste_base": 2.5,
		"mult_coste": 1.7,
		"desc": "+10% Daño en todas tus armas personales por nivel."
	},
	"fps_cadencia": {
		"nombre": "Gatillo Ligero",
		"rama": "Combate FPS",
		"pos": Vector2(-410, -120),
		"req": ["fps_danio"],
		"max_nivel": 5,
		"coste_base": 3.5,
		"mult_coste": 1.75,
		"desc": "+7% Velocidad de ataque/disparo en armas personales por nivel."
	},
	"fps_movilidad": {
		"nombre": "Exoesqueleto Ligero",
		"rama": "Combate FPS",
		"pos": Vector2(-410, 120),
		"req": ["fps_danio"],
		"max_nivel": 5,
		"coste_base": 3.0,
		"mult_coste": 1.75,
		"desc": "+5% Velocidad de movimiento permanente del jugador por nivel."
	},
	"fps_pistola_ini": {
		"nombre": "Cartuchera Reglamentaria",
		"rama": "Combate FPS",
		"pos": Vector2(-630, -120),
		"req": ["fps_cadencia"],
		"max_nivel": 1,
		"coste_base": 10.0,
		"mult_coste": 1.0,
		"desc": "Comienzas cada partida con la Pistola Táctica [2] desbloqueada y equipada."
	},
	"fps_veneno": {
		"nombre": "Filo y Balas Tóxicas",
		"rama": "Combate FPS",
		"pos": Vector2(-630, 120),
		"req": ["fps_movilidad"],
		"max_nivel": 4,
		"coste_base": 6.0,
		"mult_coste": 1.9,
		"desc": "+4 Veneno/s global (ignora armadura de Blindados) por nivel."
	},
	"fps_maestria": {
		"nombre": "Arsenal de Élite",
		"rama": "Combate FPS",
		"pos": Vector2(-840, 0),
		"req": ["fps_pistola_ini", "fps_veneno"],
		"max_nivel": 3,
		"coste_base": 12.0,
		"mult_coste": 2.2,
		"desc": "+1 Nivel inicial de Daño y Cadencia en todas tus armas al empezar la run."
	},

	# ==================== RAMA SUR: BASTIÓN Y RESISTENCIA ====================
	"bas_vida": {
		"nombre": "Cimientos Reforzados",
		"rama": "Bastión",
		"pos": Vector2(0, 160),
		"req": ["core_inicio"],
		"max_nivel": 6,
		"coste_base": 2.5,
		"mult_coste": 1.7,
		"desc": "+15 HP Máx. de la Base al iniciar cada partida por nivel."
	},
	"bas_regen": {
		"nombre": "Drones Reparadores",
		"rama": "Bastión",
		"pos": Vector2(-190, 290),
		"req": ["bas_vida"],
		"max_nivel": 5,
		"coste_base": 4.5,
		"mult_coste": 1.85,
		"desc": "Repara +3 HP a la Base cada vez que completas una oleada por nivel."
	},
	"bas_escudo": {
		"nombre": "Blindaje del Núcleo",
		"rama": "Bastión",
		"pos": Vector2(190, 290),
		"req": ["bas_vida"],
		"max_nivel": 3,
		"coste_base": 6.0,
		"mult_coste": 2.1,
		"desc": "Reduce en 1 el daño que los enemigos normales hacen a la base por nivel (mín. 1)."
	},
	"bas_oleadas": {
		"nombre": "Comando Táctico",
		"rama": "Bastión",
		"pos": Vector2(-190, 450),
		"req": ["bas_regen"],
		"max_nivel": 2,
		"coste_base": 11.0,
		"mult_coste": 2.4,
		"desc": "+1 Oleada simultánea máxima permitida desde el inicio por nivel."
	},
	"bas_reliquia": {
		"nombre": "Herencia Ancestral",
		"rama": "Bastión",
		"pos": Vector2(190, 450),
		"req": ["bas_escudo"],
		"max_nivel": 1,
		"coste_base": 18.0,
		"mult_coste": 1.0,
		"desc": "Comienzas cada partida con 1 Reliquia de Jefe aleatoria ya activada."
	}
}

# Contadores de la partida (Run) en curso
var enemigos_eliminados_run: int = 0
var jefes_derrotados_run: int = 0
var danio_total_run: int = 0
var oro_ganado_run: int = 0
var puntos_ola_ganados_run: float = 0.0

# --- RELIQUIAS PERMANENTES DE JEFE (RONDAS ALTAS) ---
const RELIQUIAS_BOSS := {
	"rel_potencia": {
		"nombre": "Núcleo de Sobrecarga",
		"desc": "+15% Daño permanente a TODAS las torretas."
	},
	"rel_cadencia": {
		"nombre": "Relojería Maestra",
		"desc": "+15% Cadencia de disparo a TODAS las torretas."
	},
	"rel_alcance": {
		"nombre": "Radar Orbital",
		"desc": "+15% Alcance a TODAS las torretas."
	},
	"rel_tesoro": {
		"nombre": "Cámara Áurea",
		"desc": "+25% Oro ganado en toda la run y +60 Oro inmediatos."
	},
	"rel_baluarte": {
		"nombre": "Muralla de Titanio",
		"desc": "+50 HP Máx. de Base y restaura toda la vida actual."
	},
	"rel_municion": {
		"nombre": "Ojivas de Élite",
		"desc": "+12% Prob. Crítico global y +1 Perforación de balas."
	}
}

var reliquias_run: Array[String] = []
var bonus_vida_reliquias: int = 0

# --- CONFIGURACIÓN DE RENDIMIENTO Y VISUALES ---
var mostrar_numeros_danio: bool = true
var mostrar_numeros_veneno: bool = true
var distancia_max_numeros_danio: float = 40.0
var max_numeros_flotantes_activos: int = 45
var numeros_flotantes_activos: int = 0

var oro: int = 10
var vida_base: int = 100
var vida_base_maxima: int = 100
var oleada_actual: int = 1
var esta_game_over: bool = false
var esta_pausado: bool = false

func obtener_multiplicador_vida_oleada(numero_oleada: int) -> float:
	var n: int = max(1, numero_oleada)
	if n <= 15:
		return pow(1.18, float(n - 1))
	elif n <= 25:
		return pow(1.18, 14.0) * pow(1.14, float(n - 15))
	else:
		return pow(1.18, 14.0) * pow(1.14, 10.0) * pow(1.16, float(n - 25))

# --- CONTROL DE OLEADAS SIMULTÁNEAS ---
var ultima_oleada_lanzada: int = 0
var oleadas_activas: int = 0
var max_oleadas_simultaneas: int = 3
var modo_sin_descanso: bool = false

# --- SISTEMA DE DECK Y CARTAS ROGUELITE ---
const RAREZAS_INFO := {
	"comun": {"nombre": "Común", "orden": 1, "mult_valor": 1.0, "mult_coste": 1.0, "color": Color(0.85, 0.85, 0.88)},
	"rara": {"nombre": "Rara", "orden": 2, "mult_valor": 1.5, "mult_coste": 1.65, "color": Color(0.3, 0.7, 1.0)},
	"epica": {"nombre": "Épica", "orden": 3, "mult_valor": 2.2, "mult_coste": 2.6, "color": Color(0.8, 0.4, 1.0)},
	"pacto": {"nombre": "Pacto", "orden": 1, "mult_valor": 1.0, "mult_coste": 1.0, "color": Color(1.0, 0.45, 0.35)}
}

var max_slots_deck: int = 8
var deck_cartas: Array[Dictionary] = []
var cartas_compradas_totales: int = 0
var bonus_vida_maxima_cartas: int = 0
const MAX_PRESETS_DECK: int = 3
var presets_deck: Array[Array] = [[], [], []]

func crear_diccionario_torretas_uno() -> Dictionary:
	return {
		"basica": 1.0, "rapida": 1.0, "pesada": 1.0, "francotirador": 1.0, "plasma": 1.0,
		"mortero": 1.0, "escopeta_torreta": 1.0, "criogenica": 1.0, "faro": 1.0, "extractor": 1.0
	}

# --- MULTIPLICADORES ROGUELITE (RECALCULADOS DESDE EL DECK + META) ---
var mult_danio_por_tipo: Dictionary = crear_diccionario_torretas_uno()
var mult_cadencia_por_tipo: Dictionary = crear_diccionario_torretas_uno()
var mult_alcance_por_tipo: Dictionary = crear_diccionario_torretas_uno()

var prob_critico_global: float = 0.0
var mult_danio_critico: float = 2.0
var danio_veneno_por_segundo: int = 0
var duracion_veneno: float = 3.0
var perforacion_balas: int = 0
var rebotes_cadena: int = 0

var mult_velocidad_jugador: float = 1.0
var mult_oro_ganado: float = 1.0
var mult_coste_torretas: float = 1.0
var tienda_remota_desbloqueada: bool = false

var mult_vida_enemigos: float = 1.0
var mult_velocidad_enemigos: float = 1.0
var enemigos_extra_por_oleada: int = 0

# --- ARMAS PERSONALES DEL JUGADOR ---
const ORDEN_ARMAS: Array[String] = ["cuchillo", "pistola", "escopeta", "rifle"]

const ARMAS := {
	"cuchillo": {
		"nombre": "Cuchillo Táctico",
		"es_melee": true,
		"alcance_melee": 2.8,
		"danio_min": 5,
		"danio_max": 10,
		"danio_base": 7,
		"cadencia_base": 0.45,
		"perdigones": 1,
		"dispersion": 0.0,
		"velocidad_bala": 0.0,
		"color_bala": Color.WHITE,
		"coste_mejora_base": 14,
		"prob_boss": 0.0
	},
	"pistola": {
		"nombre": "Pistola Táctica",
		"es_melee": false,
		"danio_min": 18,
		"danio_max": 18,
		"danio_base": 18,
		"cadencia_base": 0.40,
		"perdigones": 1,
		"dispersion": 0.5,
		"velocidad_bala": 42.0,
		"color_bala": Color(0.35, 0.85, 1.0),
		"coste_mejora_base": 20,
		"prob_boss": 0.85
	},
	"escopeta": {
		"nombre": "Escopeta de Combate",
		"es_melee": false,
		"danio_min": 11,
		"danio_max": 11,
		"danio_base": 11,
		"cadencia_base": 0.95,
		"perdigones": 5,
		"dispersion": 6.8,
		"velocidad_bala": 36.0,
		"color_bala": Color(1.0, 0.4, 0.2),
		"coste_mejora_base": 28,
		"prob_boss": 0.10
	},
	"rifle": {
		"nombre": "Metralleta",
		"es_melee": false,
		"danio_min": 13,
		"danio_max": 13,
		"danio_base": 13,
		"cadencia_base": 0.16,
		"perdigones": 1,
		"dispersion": 2.0,
		"velocidad_bala": 48.0,
		"color_bala": Color(1.0, 0.75, 0.2),
		"coste_mejora_base": 32,
		"prob_boss": 0.05
	}
}

var armas_desbloqueadas: Array[String] = ["cuchillo"]
var arma_equipada: String = "cuchillo"
var niveles_arma_danio: Dictionary = {"cuchillo": 0, "pistola": 0, "escopeta": 0, "rifle": 0}
var niveles_arma_cadencia: Dictionary = {"cuchillo": 0, "pistola": 0, "escopeta": 0, "rifle": 0}
var danio_infligido_por_arma: Dictionary = {}

# --- CATÁLOGO DE 10 TORRETAS ---
const TORRETAS := {
	"basica": {
		"nombre": "Torreta Básica",
		"coste_base": 7,
		"escena": "res://torreta.tscn",
		"danio_base": 35,
		"cadencia_base": 0.6,
		"alcance_base": 12.0,
		"velocidad_bala": 28.0,
		"color_bala": Color(1.0, 0.9, 0.1),
		"limite_max": 8,
		"radio_espacio": 1.35
	},
	"rapida": {
		"nombre": "Ametralladora",
		"coste_base": 15,
		"escena": "res://torreta_rapida.tscn",
		"danio_base": 14,
		"cadencia_base": 0.18,
		"alcance_base": 10.5,
		"velocidad_bala": 34.0,
		"color_bala": Color(1.0, 0.65, 0.15),
		"limite_max": 5,
		"radio_espacio": 1.45
	},
	"pesada": {
		"nombre": "Cañón Pesado",
		"coste_base": 27,
		"escena": "res://torreta_pesada.tscn",
		"danio_base": 115,
		"cadencia_base": 1.55,
		"alcance_base": 17.5,
		"velocidad_bala": 30.0,
		"color_bala": Color(1.0, 0.3, 0.15),
		"limite_max": 4,
		"radio_espacio": 1.75
	},
	"francotirador": {
		"nombre": "Francotirador",
		"coste_base": 25,
		"escena": "res://torreta_pesada.tscn",
		"danio_base": 145,
		"cadencia_base": 1.85,
		"alcance_base": 26.0,
		"velocidad_bala": 95.0,
		"bonus_critico": 0.35,
		"color_bala": Color(0.85, 0.95, 1.0),
		"limite_max": 3,
		"radio_espacio": 1.65
	},
	"plasma": {
		"nombre": "Torreta Plasma",
		"coste_base": 32,
		"escena": "res://torreta_rapida.tscn",
		"danio_base": 22,
		"cadencia_base": 0.28,
		"alcance_base": 13.0,
		"velocidad_bala": 38.0,
		"bonus_cadena": 1,
		"ralentizacion": 0.20,
		"color_bala": Color(0.25, 0.9, 1.0),
		"limite_max": 3,
		"radio_espacio": 1.55
	},
	"mortero": {
		"nombre": "Mortero Explosivo",
		"coste_base": 30,
		"escena": "res://torreta_pesada.tscn",
		"danio_base": 75,
		"cadencia_base": 1.75,
		"alcance_base": 19.0,
		"velocidad_bala": 22.0,
		"radio_explosion": 3.6,
		"color_bala": Color(1.0, 0.45, 0.05),
		"limite_max": 4,
		"radio_espacio": 1.70
	},
	"escopeta_torreta": {
		"nombre": "Cañón Metralla",
		"coste_base": 20,
		"escena": "res://torreta.tscn",
		"danio_base": 16,
		"cadencia_base": 1.05,
		"alcance_base": 6.8,
		"velocidad_bala": 36.0,
		"perdigones": 6,
		"dispersion": 14.0,
		"color_bala": Color(1.0, 0.35, 0.25),
		"limite_max": 5,
		"radio_espacio": 1.45
	},
	"criogenica": {
		"nombre": "Torre Criogénica",
		"coste_base": 22,
		"escena": "res://torreta.tscn",
		"danio_base": 12,
		"cadencia_base": 0.75,
		"alcance_base": 11.5,
		"velocidad_bala": 30.0,
		"ralentizacion": 0.45,
		"color_bala": Color(0.4, 0.95, 1.0),
		"limite_max": 4,
		"radio_espacio": 1.45
	},
	"faro": {
		"nombre": "Faro Táctico",
		"coste_base": 28,
		"escena": "res://torreta.tscn",
		"danio_base": 0,
		"cadencia_base": 1.0,
		"alcance_base": 7.5,
		"es_soporte_aura": true,
		"aura_buff": 0.20,
		"color_bala": Color(1.0, 0.85, 0.3),
		"limite_max": 3,
		"radio_espacio": 1.50
	},
	"extractor": {
		"nombre": "Extractor Áureo",
		"coste_base": 26,
		"escena": "res://torreta.tscn",
		"danio_base": 10,
		"cadencia_base": 1.2,
		"alcance_base": 9.5,
		"velocidad_bala": 26.0,
		"oro_por_ciclo": 4,
		"intervalo_oro": 6.0,
		"color_bala": Color(1.0, 0.85, 0.15),
		"limite_max": 4,
		"radio_espacio": 1.50
	}
}

# --- SISTEMA DE MEJORAS INDIVIDUALES Y EVOLUCIONES (ESTILO BLOONS TD 6) ---
const MAX_NIVEL_RAMA_PRINCIPAL: int = 4
const MAX_NIVEL_RAMA_SECUNDARIA: int = 2
const MAX_RAMAS_ACTIVAS_POR_TORRETA: int = 2
const MIN_MEJORAS_PARA_ESPECIALIZACION: int = 3

const RAMAS_POR_TORRETA := {
	"basica": {
		"rama_1": {
			"t1": {"Bala Pesada": "+25% daño"},
			"t2": {"Punta Reforzada": "Perforación +1"},
			"t3": {"Bala Explosiva": "15% del daño como AoE (2.4m)"},
			"t4": {"Munición Especial": "Perforación +1 y daño +30%"},
			"evolucion": {"Gran Bala": "+5% daño por ronda (desde su colocación) y empuje ligero cada 3 balas"}
		},
		"rama_2": {
			"t1": {"Disparo Acelerado": "+20% de cadencia"},
			"t2": {"Mira Óptica": "Alcance +20%"},
			"t3": {"Disparo Acelerado v2": "+30% cadencia"},
			"t4": {"Doble Disparo": "Cañones +1 en paralelo"},
			"evolucion": {"Drones de Apoyo": "Invoca 2 drones (25% del daño c/u) orbitando a 4m que disparan al enemigo más adelantado"}
		},
		"rama_3": {
			"t1": {"Balas Venenosas": "10% del daño como veneno/s"},
			"t2": {"Rebote": "Daño en cadena +1 salto"},
			"t3": {"Safe Zone": "Aura 3.5m: +15% daño y cadencia a torres y jugador"},
			"t4": {"Cadena Perforante": "+1 perforación y +1 cadena"},
			"evolucion": {"Torre de Vigía": "Aura 4.5m: +20% a todas las stats y +1 perforación a torres y jugador cercanos"}
		}
	},
	# Ametralladora: rol de saturación rápida a media distancia y presión continua
	"rapida": {
		"rama_1": {
			"t1": {"Calibre Caliente": "+22% daño"},
			"t2": {"Núcleo Perforante": "Perforación +1"},
			"t3": {"Carga Incendiaria": "+10 veneno/s y +20% daño"},
			"t4": {"Ráfaga DemOLEDORA": "+2 perforación y +30% daño"},
			"evolucion": {"Vulcan Rompeblindajes": "+65% daño, +2 perforación y empuje ligero cada 2 balas"}
		},
		"rama_2": {
			"t1": {"Motor Rotativo": "+25% cadencia"},
			"t2": {"Refrigeración Líquida": "+25% cadencia"},
			"t3": {"Tambor de Alta Capacidad": "+35% cadencia"},
			"t4": {"Doble Rotor": "Cañones +1 en paralelo"},
			"evolucion": {"Tormenta de Plomo": "+65% cadencia y +20% prob. crítico"}
		},
		"rama_3": {
			"t1": {"Sensor Táctico": "+20% alcance"},
			"t2": {"Punta Criogénica": "Ralentiza 20% al impactar"},
			"t3": {"Arco Estático": "Cadena +1 salto y ralentiza 25%"},
			"t4": {"Supresión de Zona": "+25% alcance y +1 perforación"},
			"evolucion": {"Nido de Supresión": "Aura 4m: +20% cadencia a aliadas y ralentiza 35%"}
		}
	},
	# Cañón Pesado: rol antiblindaje y explosiones de alto impacto
	"pesada": {
		"rama_1": {
			"t1": {"Pólvora de Combate": "+30% daño"},
			"t2": {"Ojiva Antiblindaje": "Perforación +1"},
			"t3": {"Impacto Sísmico": "Explosión AoE de 2.8m"},
			"t4": {"Carga Termobárica": "+45% daño y explosión 3.5m"},
			"evolucion": {"Obús Termonuclear": "+100% daño y explosión de 4.6m"}
		},
		"rama_2": {
			"t1": {"Hidráulica Rápida": "+22% cadencia"},
			"t2": {"Freno de Boca": "+20% cadencia"},
			"t3": {"Cargador Automático": "+28% cadencia"},
			"t4": {"Doble Cañón Pesado": "Cañones +1 en paralelo"},
			"evolucion": {"Autocañón Titán": "2 cañones pesados, +35% cadencia y empuje fuerte cada disparo"}
		},
		"rama_3": {
			"t1": {"Telemetría": "+25% alcance"},
			"t2": {"Mirilla Crítica": "+20% prob. crítico"},
			"t3": {"Proyectil de Riel": "+2 perforación y +25% alcance"},
			"t4": {"Artillería de Largo Alcance": "+35% daño y +20% alcance"},
			"evolucion": {"Coloso de Asedio": "+50% alcance, +3 perforación y +30% crítico"}
		}
	},
	# Francotirador: rol de largo alcance, objetivos prioritarios y críticos altos
	"francotirador": {
		"rama_1": {
			"t1": {"Calibre .50": "+35% daño"},
			"t2": {"Punta de Tungsteno": "Perforación +2"},
			"t3": {"Disparo Letal": "+25% prob. crítico"},
			"t4": {"Munición Antimaterial": "+50% daño y +2 perforación"},
			"evolucion": {"Cañón de Riel Orbital": "+110% daño, +4 perforación y +35% crítico"}
		},
		"rama_2": {
			"t1": {"Cerrojo Ligero": "+25% cadencia"},
			"t2": {"Supresor Táctico": "+25% cadencia"},
			"t3": {"Cargador de Precisión": "+30% cadencia"},
			"t4": {"Doble Mira": "+20% daño y +25% cadencia"},
			"evolucion": {"Tirador Semiautomático": "+85% cadencia y +25% crítico"}
		},
		"rama_3": {
			"t1": {"Óptica Satelital": "+25% alcance"},
			"t2": {"Punta Tóxica": "+18 veneno/s"},
			"t3": {"Baliza de Marcado": "Aura 5m: +15% daño/cadencia a aliadas"},
			"t4": {"Disparo Disruptor": "Ralentiza 40% y +25% alcance"},
			"evolucion": {"Designador Orbital": "+45% alcance, explosión 3.4m y aura +25%"}
		}
	},
	# Torreta Plasma: rol de control de grupos por cadena eléctrica y energía
	"plasma": {
		"rama_1": {
			"t1": {"Condensador de Arco": "Cadena eléctrica +1 salto"},
			"t2": {"Alto Voltaje": "+25% daño"},
			"t3": {"Tormenta Eléctrica": "Cadena eléctrica +2 saltos"},
			"t4": {"Sobrecarga de Plasma": "+40% daño y +2 saltos"},
			"evolucion": {"Bobina Tesla Suprema": "+80% daño y +4 saltos de cadena"}
		},
		"rama_2": {
			"t1": {"Inyector Rápido": "+22% cadencia"},
			"t2": {"Enfoque de Haz": "+20% alcance"},
			"t3": {"Pulso Continuo": "+30% cadencia"},
			"t4": {"Núcleo Dual": "Cañones +1 en paralelo"},
			"evolucion": {"Reactor Dual de Plasma": "2 cañones, +35% cadencia y +2 saltos cadena"}
		},
		"rama_3": {
			"t1": {"Campo Magnético": "Ralentiza 25%"},
			"t2": {"Ionización Tóxica": "+14 veneno/s"},
			"t3": {"Anomalía Gravitatoria": "Explosión 2.5m y ralentiza 35%"},
			"t4": {"Horizonte de Sucesos": "+25% alcance y +1 perforación"},
			"evolucion": {"Singularidad Helada": "+40% alcance, ralentiza 55% y explosión 3.2m"}
		}
	},
	# Mortero Explosivo: rol de artillería de área (AoE) y desgaste grupal
	"mortero": {
		"rama_1": {
			"t1": {"Carga Explosiva": "+28% daño"},
			"t2": {"Radio Ampliado": "Explosión 4.4m"},
			"t3": {"Fragmentación": "+35% daño y +15% crítico"},
			"t4": {"Ojiva Megatón": "+45% daño y explosión 4.8m"},
			"evolucion": {"Bombardeo Apocalíptico": "+85% daño y explosión de 5.4m"}
		},
		"rama_2": {
			"t1": {"Carga Rápida": "+22% cadencia"},
			"t2": {"Propulsores": "+20% alcance"},
			"t3": {"Salva Acelerada": "+30% cadencia"},
			"t4": {"Lanzador Doble": "Cañones +1 en paralelo"},
			"evolucion": {"Batería de Cohetes": "2 lanzadores, +55% cadencia y empuje ligero"}
		},
		"rama_3": {
			"t1": {"Gas Corrosivo": "+16 veneno/s en área"},
			"t2": {"Nube Densa": "+25% alcance"},
			"t3": {"Napalm Criogénico": "Ralentiza 35% en área"},
			"t4": {"Zona Contaminada": "+25 veneno/s y explosión 4.4m"},
			"evolucion": {"Tormenta Tóxica Glacial": "+40% alcance, +35 veneno/s y ralentiza 50%"}
		}
	},
	# Cañón Metralla (Escopeta): rol de defensa cercana explosiva y empuje
	"escopeta_torreta": {
		"rama_1": {
			"t1": {"Cartuchos Magnum": "+30% daño de cerca"},
			"t2": {"Postas de Acero": "Perforación +1"},
			"t3": {"Aliento de Fuego": "+18 veneno/s"},
			"t4": {"Calibre 4 Brutal": "+45% daño y +2 perforación"},
			"evolucion": {"Aliento de Dragón": "+90% daño, +2 perforación y empuje fuerte"}
		},
		"rama_2": {
			"t1": {"Expulsor Rápido": "+25% cadencia"},
			"t2": {"Cañón Recortado": "+25% cadencia"},
			"t3": {"Tambor Rotativo": "+35% cadencia"},
			"t4": {"Doble Cañón Recortado": "Cañones +1 en paralelo"},
			"evolucion": {"Escopeta Rotativa": "2 cañones y +75% cadencia de cerca"}
		},
		"rama_3": {
			"t1": {"Cañón Largo": "+30% alcance"},
			"t2": {"Perdigones de Arco": "Cadena eléctrica +1 salto"},
			"t3": {"Onda de Choque": "Ralentiza 35% y +20% alcance"},
			"t4": {"Dispersor Táctico": "+25% crítico y +1 salto cadena"},
			"evolucion": {"Dispersor de Arco": "+50% alcance, +3 saltos eléctricos y ralentiza 40%"}
		}
	},
	# Torre Criogénica: rol de ralentización y control de ritmo de la horda
	"criogenica": {
		"rama_1": {
			"t1": {"Hielo Afilado": "+45% daño"},
			"t2": {"Punto de Congelación": "+25% crítico"},
			"t3": {"Cristales Perforantes": "+2 perforación y +50% daño"},
			"t4": {"Fractura Térmica": "+80% daño y +30% crítico"},
			"evolucion": {"Lanzas de Cero Absoluto": "+180% daño, +40% crítico y ralentiza 55%"}
		},
		"rama_2": {
			"t1": {"Soplador Rápido": "+25% cadencia"},
			"t2": {"Escarcha Persistente": "Ralentiza 55%"},
			"t3": {"Ráfaga Glacial": "+35% cadencia"},
			"t4": {"Doble Difusor": "Cañones +1 en paralelo"},
			"evolucion": {"Ventisca Continua": "2 cañones, +55% cadencia y ralentiza 65%"}
		},
		"rama_3": {
			"t1": {"Expansión Térmica": "+25% alcance"},
			"t2": {"Niebla Ácida": "+12 veneno/s"},
			"t3": {"Nova Helada": "Explosión criogénica 3.0m"},
			"t4": {"Permafrost": "+30% alcance y ralentiza 55%"},
			"evolucion": {"Cero Absoluto AoE": "+45% alcance, explosión 4.2m y ralentiza 70%"}
		}
	},
	# Faro Táctico: rol de soporte, potenciación de torretas y logística
	"faro": {
		"rama_1": {
			"t1": {"Amplificador de Potencia": "+8% aura a aliadas"},
			"t2": {"Enlace Balístico": "+8% aura adicional"},
			"t3": {"Sobrecarga de Armamento": "+12% aura adicional"},
			"t4": {"Núcleo de Combate": "+15% aura adicional"},
			"evolucion": {"Núcleo de Sobrecarga": "+50% aura a aliadas y +20% velocidad al jugador cercano"}
		},
		"rama_2": {
			"t1": {"Suministros": "+3 Oro cada 6s en combate"},
			"t2": {"Reciclaje Táctico": "+4 Oro cada 6s"},
			"t3": {"Red Mercantil": "+5 Oro cada 6s y +6% aura"},
			"t4": {"Centro Financiero": "+7 Oro cada 6s"},
			"evolucion": {"Banco Central Táctico": "+12 Oro cada 6s y +35% aura"}
		},
		"rama_3": {
			"t1": {"Antena Extendida": "+25% radio de aura"},
			"t2": {"Sensor de Largo Alcance": "+25% radio de aura"},
			"t3": {"Baliza de Velocidad": "+25% velocidad al jugador en aura"},
			"t4": {"Cobertura Global": "+35% radio de aura y +10% aura"},
			"evolucion": {"Red Satelital": "+70% radio de aura, +40% aura y +30% vel. jugador"}
		}
	},
	# Extractor Áureo: rol híbrido de generación económica y defensa
	"extractor": {
		"rama_1": {
			"t1": {"Taladro Profundo": "+3 Oro cada 6s"},
			"t2": {"Lingotes Reforzados": "+35% daño"},
			"t3": {"Fundición Áurea": "+5 Oro cada 6s"},
			"t4": {"Cañón de Oro Fundido": "+60% daño y +6 Oro/ciclo"},
			"evolucion": {"Refinería Suprema": "+16 Oro cada 6s y +140% daño"}
		},
		"rama_2": {
			"t1": {"Compresor": "+25% cadencia y -0.8s ciclo oro"},
			"t2": {"Flujo Continuo": "-0.8s ciclo oro"},
			"t3": {"Generador Dual": "+35% cadencia"},
			"t4": {"Doble Extractor": "Cañones +1 y +3 Oro/ciclo"},
			"evolucion": {"Reactor Financiero": "2 cañones y +12 Oro cada 4s"}
		},
		"rama_3": {
			"t1": {"Munición Mercenaria": "+15% crítico"},
			"t2": {"Toxina Áurea": "+14 veneno/s"},
			"t3": {"Dividendo Aliado": "+25% alcance y +12% aura"},
			"t4": {"Red de Peaje": "+25% alcance y +5 Oro/ciclo"},
			"evolucion": {"Banco de Guerra": "+10 Oro cada 5s y +25% aura a aliadas"}
		}
	}
}

# Parámetros numéricos exactos por nivel (t1..t4 y evolucion) para cada torreta
const EFECTOS_RAMAS_TORRETA := {
	"basica": {
		"rama_1": {
			"t1": {"mult_danio": 0.25},
			"t2": {"piercing": 1},
			"t3": {"radio_explosion": 2.4, "mult_danio_area": 0.15},
			"t4": {"piercing": 1, "mult_danio": 0.30},
			"evolucion": {"coste": 75, "torreta_req": "pesada", "danio_por_ronda": 0.05, "empuje_cada_n": 3, "fuerza_empuje": 1.1, "color_bala": Color(1.0, 0.35, 0.15)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.20},
			"t2": {"mult_alcance": 0.20},
			"t3": {"mult_cadencia": 0.30},
			"t4": {"canones": 2},
			"evolucion": {"coste": 70, "torreta_req": "rapida", "drones": 2, "mult_danio_dron": 0.25, "radio_dron": 4.0, "color_bala": Color(1.0, 0.75, 0.15)}
		},
		"rama_3": {
			"t1": {"porcentaje_veneno": 0.10},
			"t2": {"cadena": 1},
			"t3": {"radio_aura": 3.5, "aura_buff": 0.15, "aura_jugador_vel": 0.15},
			"t4": {"piercing": 1, "cadena": 1},
			"evolucion": {"coste": 75, "torreta_req": "faro", "radio_aura": 4.5, "aura_buff": 0.20, "aura_piercing": 1, "aura_jugador_vel": 0.20, "color_bala": Color(0.45, 1.0, 0.6)}
		}
	},
	"rapida": {
		"rama_1": {
			"t1": {"mult_danio": 0.22},
			"t2": {"piercing": 1},
			"t3": {"veneno": 10, "mult_danio": 0.20},
			"t4": {"piercing": 2, "mult_danio": 0.30},
			"evolucion": {"coste": 90, "torreta_req": "escopeta_torreta", "mult_danio": 1.65, "piercing": 2, "empuje_cada_n": 2, "fuerza_empuje": 0.75, "color_bala": Color(1.0, 0.5, 0.2)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.25},
			"t2": {"mult_cadencia": 0.25},
			"t3": {"mult_cadencia": 0.35},
			"t4": {"canones": 2},
			"evolucion": {"coste": 95, "torreta_req": "plasma", "mult_cadencia": 1.65, "critico": 0.20, "color_bala": Color(0.2, 0.95, 1.0)}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.20},
			"t2": {"ralentizacion": 0.20},
			"t3": {"cadena": 1, "ralentizacion": 0.25},
			"t4": {"mult_alcance": 0.25, "piercing": 1},
			"evolucion": {"coste": 88, "torreta_req": "criogenica", "radio_aura": 4.0, "aura_buff": 0.20, "ralentizacion": 0.35, "color_bala": Color(0.5, 0.9, 1.0)}
		}
	},
	"pesada": {
		"rama_1": {
			"t1": {"mult_danio": 0.30},
			"t2": {"piercing": 1},
			"t3": {"radio_explosion": 2.8, "mult_danio_area": 0.55},
			"t4": {"mult_danio": 0.45, "radio_explosion": 3.5, "mult_danio_area": 0.65},
			"evolucion": {"coste": 120, "torreta_req": "mortero", "mult_danio": 2.0, "radio_explosion": 4.6, "mult_danio_area": 0.80, "color_bala": Color(1.0, 0.3, 0.1)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.22},
			"t2": {"mult_cadencia": 0.20},
			"t3": {"mult_cadencia": 0.28},
			"t4": {"canones": 2},
			"evolucion": {"coste": 115, "torreta_req": "rapida", "mult_cadencia": 1.35, "empuje_cada_n": 1, "fuerza_empuje": 1.6, "color_bala": Color(1.0, 0.6, 0.2)}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.25},
			"t2": {"critico": 0.20},
			"t3": {"piercing": 2, "mult_alcance": 0.25},
			"t4": {"mult_danio": 0.35, "mult_alcance": 0.20},
			"evolucion": {"coste": 110, "torreta_req": "francotirador", "mult_alcance": 1.50, "piercing": 3, "critico": 0.30, "color_bala": Color(1.0, 0.8, 0.3)}
		}
	},
	"francotirador": {
		"rama_1": {
			"t1": {"mult_danio": 0.35},
			"t2": {"piercing": 2},
			"t3": {"critico": 0.25},
			"t4": {"mult_danio": 0.50, "piercing": 2},
			"evolucion": {"coste": 125, "torreta_req": "plasma", "mult_danio": 2.10, "piercing": 4, "critico": 0.35, "color_bala": Color(0.3, 0.85, 1.0)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.25},
			"t2": {"mult_cadencia": 0.25},
			"t3": {"mult_cadencia": 0.30},
			"t4": {"mult_danio": 0.20, "mult_cadencia": 0.25},
			"evolucion": {"coste": 105, "torreta_req": "basica", "mult_cadencia": 1.85, "critico": 0.25, "color_bala": Color(0.9, 1.0, 0.5)}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.25},
			"t2": {"veneno": 18},
			"t3": {"radio_aura": 5.0, "aura_buff": 0.15},
			"t4": {"ralentizacion": 0.40, "mult_alcance": 0.25},
			"evolucion": {"coste": 120, "torreta_req": "faro", "mult_alcance": 1.45, "radio_explosion": 3.4, "mult_danio_area": 0.70, "radio_aura": 6.0, "aura_buff": 0.25, "color_bala": Color(1.0, 0.85, 0.2)}
		}
	},
	"plasma": {
		"rama_1": {
			"t1": {"cadena": 1},
			"t2": {"mult_danio": 0.25},
			"t3": {"cadena": 2},
			"t4": {"mult_danio": 0.40, "cadena": 2},
			"evolucion": {"coste": 130, "torreta_req": "pesada", "mult_danio": 1.80, "cadena": 4, "color_bala": Color(0.65, 0.4, 1.0)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.22},
			"t2": {"mult_alcance": 0.20},
			"t3": {"mult_cadencia": 0.30},
			"t4": {"canones": 2},
			"evolucion": {"coste": 130, "torreta_req": "rapida", "mult_cadencia": 1.35, "cadena": 2, "color_bala": Color(0.4, 1.0, 0.9)}
		},
		"rama_3": {
			"t1": {"ralentizacion": 0.25},
			"t2": {"veneno": 14},
			"t3": {"radio_explosion": 2.5, "ralentizacion": 0.35},
			"t4": {"mult_alcance": 0.25, "piercing": 1},
			"evolucion": {"coste": 125, "torreta_req": "criogenica", "mult_alcance": 1.40, "ralentizacion": 0.55, "radio_explosion": 3.2, "color_bala": Color(0.3, 0.95, 1.0)}
		}
	},
	"mortero": {
		"rama_1": {
			"t1": {"mult_danio": 0.28},
			"t2": {"radio_explosion": 4.4},
			"t3": {"mult_danio": 0.35, "critico": 0.15},
			"t4": {"mult_danio": 0.45, "radio_explosion": 4.8},
			"evolucion": {"coste": 125, "torreta_req": "pesada", "mult_danio": 1.85, "radio_explosion": 5.4, "mult_danio_area": 0.85, "color_bala": Color(1.0, 0.35, 0.1)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.22},
			"t2": {"mult_alcance": 0.20},
			"t3": {"mult_cadencia": 0.30},
			"t4": {"canones": 2},
			"evolucion": {"coste": 120, "torreta_req": "rapida", "mult_cadencia": 1.55, "empuje_cada_n": 1, "fuerza_empuje": 1.0, "color_bala": Color(1.0, 0.5, 0.1)}
		},
		"rama_3": {
			"t1": {"veneno": 16},
			"t2": {"mult_alcance": 0.25},
			"t3": {"ralentizacion": 0.35},
			"t4": {"veneno": 25, "radio_explosion": 4.4},
			"evolucion": {"coste": 115, "torreta_req": "criogenica", "mult_alcance": 1.40, "veneno": 35, "ralentizacion": 0.50, "color_bala": Color(0.45, 0.9, 1.0)}
		}
	},
	"escopeta_torreta": {
		"rama_1": {
			"t1": {"mult_danio": 0.30},
			"t2": {"piercing": 1},
			"t3": {"veneno": 18},
			"t4": {"mult_danio": 0.45, "piercing": 2},
			"evolucion": {"coste": 95, "torreta_req": "mortero", "mult_danio": 1.90, "piercing": 2, "empuje_cada_n": 1, "fuerza_empuje": 1.3, "color_bala": Color(1.0, 0.4, 0.1)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.25},
			"t2": {"mult_cadencia": 0.25},
			"t3": {"mult_cadencia": 0.35},
			"t4": {"canones": 2},
			"evolucion": {"coste": 90, "torreta_req": "rapida", "mult_cadencia": 1.75, "color_bala": Color(1.0, 0.7, 0.2)}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.30},
			"t2": {"cadena": 1},
			"t3": {"ralentizacion": 0.35, "mult_alcance": 0.20},
			"t4": {"critico": 0.25, "cadena": 1},
			"evolucion": {"coste": 95, "torreta_req": "plasma", "mult_alcance": 1.50, "cadena": 3, "ralentizacion": 0.40, "color_bala": Color(0.35, 0.85, 1.0)}
		}
	},
	"criogenica": {
		"rama_1": {
			"t1": {"mult_danio": 0.45},
			"t2": {"critico": 0.25},
			"t3": {"piercing": 2, "mult_danio": 0.50},
			"t4": {"mult_danio": 0.80, "critico": 0.30},
			"evolucion": {"coste": 95, "torreta_req": "francotirador", "mult_danio": 2.80, "critico": 0.40, "ralentizacion": 0.55, "color_bala": Color(0.6, 0.95, 1.0)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.25},
			"t2": {"ralentizacion": 0.55},
			"t3": {"mult_cadencia": 0.35},
			"t4": {"canones": 2},
			"evolucion": {"coste": 90, "torreta_req": "rapida", "mult_cadencia": 1.55, "ralentizacion": 0.65, "color_bala": Color(0.3, 0.9, 1.0)}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.25},
			"t2": {"veneno": 12},
			"t3": {"radio_explosion": 3.0},
			"t4": {"mult_alcance": 0.30, "ralentizacion": 0.55},
			"evolucion": {"coste": 100, "torreta_req": "mortero", "mult_alcance": 1.45, "radio_explosion": 4.2, "ralentizacion": 0.70, "color_bala": Color(0.8, 0.98, 1.0)}
		}
	},
	"faro": {
		"rama_1": {
			"t1": {"aura_buff": 0.08},
			"t2": {"aura_buff": 0.08},
			"t3": {"aura_buff": 0.12},
			"t4": {"aura_buff": 0.15},
			"evolucion": {"coste": 110, "torreta_req": "plasma", "aura_buff": 0.50, "aura_jugador_vel": 0.20}
		},
		"rama_2": {
			"t1": {"oro_por_ciclo": 3},
			"t2": {"oro_por_ciclo": 4},
			"t3": {"oro_por_ciclo": 5, "aura_buff": 0.06},
			"t4": {"oro_por_ciclo": 7},
			"evolucion": {"coste": 105, "torreta_req": "extractor", "oro_por_ciclo": 12, "aura_buff": 0.35}
		},
		"rama_3": {
			"t1": {"mult_alcance": 0.25},
			"t2": {"mult_alcance": 0.25},
			"t3": {"aura_jugador_vel": 0.25},
			"t4": {"mult_alcance": 0.35, "aura_buff": 0.10},
			"evolucion": {"coste": 115, "torreta_req": "francotirador", "mult_alcance": 1.70, "aura_buff": 0.40, "aura_jugador_vel": 0.30}
		}
	},
	"extractor": {
		"rama_1": {
			"t1": {"oro_por_ciclo": 3},
			"t2": {"mult_danio": 0.35},
			"t3": {"oro_por_ciclo": 5},
			"t4": {"mult_danio": 0.60, "oro_por_ciclo": 6},
			"evolucion": {"coste": 110, "torreta_req": "pesada", "oro_por_ciclo": 16, "mult_danio": 2.40, "color_bala": Color(1.0, 0.85, 0.1)}
		},
		"rama_2": {
			"t1": {"mult_cadencia": 0.25, "reduccion_intervalo_oro": 0.8},
			"t2": {"reduccion_intervalo_oro": 0.8},
			"t3": {"mult_cadencia": 0.35},
			"t4": {"canones": 2, "oro_por_ciclo": 3},
			"evolucion": {"coste": 105, "torreta_req": "rapida", "oro_por_ciclo": 12, "intervalo_oro": 4.0, "color_bala": Color(1.0, 0.9, 0.3)}
		},
		"rama_3": {
			"t1": {"critico": 0.15},
			"t2": {"veneno": 14},
			"t3": {"mult_alcance": 0.25, "aura_buff": 0.12},
			"t4": {"mult_alcance": 0.25, "oro_por_ciclo": 5},
			"evolucion": {"coste": 115, "torreta_req": "faro", "oro_por_ciclo": 10, "intervalo_oro": 5.0, "aura_buff": 0.25, "color_bala": Color(1.0, 0.95, 0.45)}
		}
	}
}

func _ready() -> void:
	cargar_progreso()

func guardar_progreso() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "sensibilidad_raton", sensibilidad_raton)
	cfg.set_value("ajustes", "fov_camara", fov_camara)
	cfg.set_value("ajustes", "velocidad_simulacion", velocidad_simulacion)
	cfg.set_value("ajustes", "mostrar_numeros_danio", mostrar_numeros_danio)
	cfg.set_value("ajustes", "mostrar_numeros_veneno", mostrar_numeros_veneno)
	
	cfg.set_value("records", "record_oleada_maxima", record_oleada_maxima)
	cfg.set_value("records", "record_enemigos_run", record_enemigos_run)
	cfg.set_value("records", "record_jefes_run", record_jefes_run)
	cfg.set_value("records", "record_danio_run", record_danio_run)
	cfg.set_value("records", "record_oro_run", record_oro_run)
	cfg.set_value("records", "partidas_jugadas", partidas_jugadas)
	
	cfg.set_value("meta", "puntos_ola", puntos_ola)
	cfg.set_value("meta", "niveles_meta_mejoras", niveles_meta_mejoras)
	cfg.save(RUTA_GUARDADO)

func cargar_progreso() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return
	sensibilidad_raton = float(cfg.get_value("ajustes", "sensibilidad_raton", sensibilidad_raton))
	fov_camara = float(cfg.get_value("ajustes", "fov_camara", fov_camara))
	velocidad_simulacion = float(cfg.get_value("ajustes", "velocidad_simulacion", velocidad_simulacion))
	mostrar_numeros_danio = bool(cfg.get_value("ajustes", "mostrar_numeros_danio", mostrar_numeros_danio))
	mostrar_numeros_veneno = bool(cfg.get_value("ajustes", "mostrar_numeros_veneno", mostrar_numeros_veneno))
	
	record_oleada_maxima = int(cfg.get_value("records", "record_oleada_maxima", 0))
	record_enemigos_run = int(cfg.get_value("records", "record_enemigos_run", 0))
	record_jefes_run = int(cfg.get_value("records", "record_jefes_run", 0))
	record_danio_run = int(cfg.get_value("records", "record_danio_run", 0))
	record_oro_run = int(cfg.get_value("records", "record_oro_run", 0))
	partidas_jugadas = int(cfg.get_value("records", "partidas_jugadas", 0))
	
	puntos_ola = float(cfg.get_value("meta", "puntos_ola", 0.0))
	var meta_guardada: Variant = cfg.get_value("meta", "niveles_meta_mejoras", {})
	if meta_guardada is Dictionary:
		niveles_meta_mejoras = (meta_guardada as Dictionary).duplicate(true)

# --- FUNCIONES DE META-PROGRESIÓN Y PUNTOS DE OLA ---
func obtener_nivel_meta(id_nodo: String) -> int:
	return int(niveles_meta_mejoras.get(id_nodo, 0))

func obtener_coste_meta(id_nodo: String) -> float:
	if not ARBOL_MEJORAS.has(id_nodo):
		return 0.0
	var cfg: Dictionary = ARBOL_MEJORAS[id_nodo]
	var niv: int = obtener_nivel_meta(id_nodo)
	var base: float = float(cfg.get("coste_base", 1.0))
	var mult: float = float(cfg.get("mult_coste", 1.5))
	var bruto: float = base * pow(mult, float(niv))
	return float(roundi(bruto * 4.0)) / 4.0

func puede_desbloquear_meta(id_nodo: String) -> bool:
	if not ARBOL_MEJORAS.has(id_nodo):
		return false
	var cfg: Dictionary = ARBOL_MEJORAS[id_nodo]
	var reqs: Array = cfg.get("req", [])
	for r_var in reqs:
		if obtener_nivel_meta(String(r_var)) <= 0:
			return false
	return true

func comprar_meta_mejora(id_nodo: String) -> bool:
	if not puede_desbloquear_meta(id_nodo):
		return false
	var cfg: Dictionary = ARBOL_MEJORAS[id_nodo]
	var niv: int = obtener_nivel_meta(id_nodo)
	var max_niv: int = int(cfg.get("max_nivel", 1))
	if niv >= max_niv:
		return false
	var coste: float = obtener_coste_meta(id_nodo)
	if puntos_ola + 0.0001 < coste:
		return false
	puntos_ola = max(0.0, puntos_ola - coste)
	niveles_meta_mejoras[id_nodo] = niv + 1
	guardar_progreso()
	return true

func calcular_puntos_ola_oleada(numero_oleada: int) -> float:
	var n: int = max(1, numero_oleada)
	var jefes_previos: int = floori(float(n - 1) / 5.0)
	var base_ronda: float = 1.0 + (0.35 * float(jefes_previos)) + (0.05 * float(n - 1))
	var bono_jefe: float = (2.0 * float(n / 5)) if (n % 5 == 0) else 0.0
	var mult_meta_cosecha: float = 1.0 + (0.12 * float(obtener_nivel_meta("eco_cosecha")))
	var total: float = (base_ronda + bono_jefe) * mult_meta_cosecha
	return float(roundi(total * 100.0)) / 100.0

func otorgar_puntos_ola_por_oleada(numero_oleada: int) -> float:
	var ganados: float = calcular_puntos_ola_oleada(numero_oleada)
	puntos_ola += ganados
	puntos_ola_ganados_run += ganados
	
	var niv_regen: int = obtener_nivel_meta("bas_regen")
	if niv_regen > 0 and vida_base < vida_base_maxima:
		curar_base(niv_regen * 3)
		
	guardar_progreso()
	puntos_ola_cambiados.emit(puntos_ola, ganados)
	return ganados

func obtener_multiplicador_coste_ramas_torreta() -> float:
	var niv: int = obtener_nivel_meta("tor_mejora_barata")
	return max(0.50, 1.0 - (0.04 * float(niv)))

func registrar_enemigo_eliminado(es_jefe: bool = false) -> void:
	var hubo_nuevo_record: bool = false
	enemigos_eliminados_run += 1
	if enemigos_eliminados_run > record_enemigos_run:
		record_enemigos_run = enemigos_eliminados_run
		hubo_nuevo_record = true
		
	if es_jefe:
		jefes_derrotados_run += 1
		if jefes_derrotados_run > record_jefes_run:
			record_jefes_run = jefes_derrotados_run
			hubo_nuevo_record = true
			
	if hubo_nuevo_record:
		guardar_progreso()

func registrar_oleada_alcanzada(numero_oleada: int) -> void:
	if numero_oleada > record_oleada_maxima:
		record_oleada_maxima = numero_oleada
		guardar_progreso()

# --- HELPERS DEL ÁRBOL DE RAMAS BTD6 Y LÍMITES T4 / EVOLUCIÓN ---
func obtener_ramas_torreta(tipo: String) -> Dictionary:
	return RAMAS_POR_TORRETA.get(tipo, RAMAS_POR_TORRETA["basica"])

func obtener_info_nivel_rama(tipo: String, rama_id: String, nivel: int) -> Dictionary:
	var ramas: Dictionary = obtener_ramas_torreta(tipo)
	var rama: Dictionary = ramas.get(rama_id, {})
	var clave: String = "evolucion" if nivel >= 5 else ("t" + str(clamp(nivel, 1, 4)))
	var par: Dictionary = rama.get(clave, {})
	var nombre_mejora: String = "Mejora T" + str(nivel)
	var desc_mejora: String = ""
	for k: String in par.keys():
		nombre_mejora = k
		desc_mejora = String(par[k])
		break
	var efectos_tipo: Dictionary = EFECTOS_RAMAS_TORRETA.get(tipo, {})
	var efectos_rama: Dictionary = efectos_tipo.get(rama_id, {})
	var efectos_nivel: Dictionary = efectos_rama.get(clave, {})
	return {
		"nombre": nombre_mejora,
		"desc": desc_mejora,
		"efectos": efectos_nivel
	}

func obtener_evolucion_de_rama(tipo: String, rama_id: String) -> Dictionary:
	var info: Dictionary = obtener_info_nivel_rama(tipo, rama_id, 5)
	var efectos: Dictionary = info.get("efectos", {})
	if efectos.is_empty():
		return {}
	var res: Dictionary = efectos.duplicate(true)
	res["id"] = tipo + "_" + rama_id + "_evo"
	res["nombre"] = "EVO: " + String(info.get("nombre", "Evolución"))
	res["desc"] = String(info.get("desc", ""))
	res["rama_req"] = rama_id
	return res

func contar_torretas_con_rama_t4(tipo: String, rama_id: String) -> int:
	var cuenta: int = 0
	for reg: Dictionary in torretas_en_mapa:
		var nodo: Node3D = reg.get("nodo") as Node3D
		if not is_instance_valid(nodo):
			continue
		if String(reg.get("tipo", "")) == tipo and nodo.has_method("obtener_nivel_rama"):
			if int(nodo.obtener_nivel_rama(rama_id)) >= MAX_NIVEL_RAMA_PRINCIPAL:
				cuenta += 1
	return cuenta

func obtener_max_misma_rama_t4(tipo: String) -> int:
	var total_tipo: int = obtener_cantidad_construida(tipo)
	if total_tipo <= 1:
		return 1
	return total_tipo - 1

func puede_subir_rama_a_t4(tipo: String, rama_id: String) -> bool:
	var actuales_t4: int = contar_torretas_con_rama_t4(tipo, rama_id)
	var max_permitido: int = obtener_max_misma_rama_t4(tipo)
	return actuales_t4 < max_permitido

func contar_torretas_t4_totales() -> int:
	var total: int = 0
	for reg: Dictionary in torretas_en_mapa:
		var nodo: Node3D = reg.get("nodo") as Node3D
		if is_instance_valid(nodo) and nodo.has_method("tiene_rama_en_t4"):
			if bool(nodo.tiene_rama_en_t4()):
				total += 1
	return total

func contar_torretas_evolucionadas_totales() -> int:
	var total: int = 0
	for reg: Dictionary in torretas_en_mapa:
		var nodo: Node3D = reg.get("nodo") as Node3D
		if is_instance_valid(nodo) and "evolucion_id" in nodo:
			if String(nodo.evolucion_id) != "":
				total += 1
	return total

func obtener_max_evoluciones_permitidas() -> int:
	var t4_totales: int = contar_torretas_t4_totales()
	if t4_totales <= 0:
		return 0
	return floori(float(t4_totales) / 2.0)

func puede_evolucionar_torreta() -> bool:
	return contar_torretas_evolucionadas_totales() < obtener_max_evoluciones_permitidas()

func solicitar_inspeccion_torreta(torreta: Node3D) -> void:
	torreta_inspeccion_solicitada.emit(torreta)

var torretas_desbloqueadas: Array[String] = ["basica"]
var arsenal_equipado: Array[String] = ["basica", "", "", ""]

var torreta_seleccionada: String = ""
var torretas_construidas: Dictionary = {}
var torretas_en_mapa: Array[Dictionary] = []
var danio_infligido_por_tipo: Dictionary = {}

func establecer_sensibilidad_raton(valor: float) -> void:
	sensibilidad_raton = clamp(valor, 0.0004, 0.008)
	ajustes_cambiados.emit()
	guardar_progreso()

func establecer_fov_camara(valor: float) -> void:
	fov_camara = clamp(valor, 65.0, 105.0)
	ajustes_cambiados.emit()
	guardar_progreso()

func establecer_velocidad_simulacion(escala: float) -> void:
	velocidad_simulacion = clamp(escala, 1.0, 2.0)
	Engine.time_scale = 1.0 if esta_pausado else velocidad_simulacion
	ajustes_cambiados.emit()
	guardar_progreso()

func _unhandled_input(event: InputEvent) -> void:
	if esta_game_over or get_tree().current_scene == null or get_tree().current_scene.name == "MenuPrincipal":
		return
	if event.is_action_pressed("ui_cancel"):
		if not esta_pausado and hay_interfaz_activa_para_cerrar():
			return
		alternar_pausa()
		get_viewport().set_input_as_handled()

func hay_interfaz_activa_para_cerrar() -> bool:
	var escena: Node = get_tree().current_scene
	if not escena:
		return false
		
	var tienda: Node = escena.find_child("TiendaUI", true, false)
	if tienda and tienda is Control and (tienda as Control).visible:
		if tienda.has_method("cerrar_tienda"):
			tienda.cerrar_tienda()
		return true
		
	var hud: Node = escena.find_child("HUD", true, false)
	if hud and "panel_mejora_torreta" in hud:
		var panel_mej: Control = hud.panel_mejora_torreta as Control
		if is_instance_valid(panel_mej) and panel_mej.visible:
			if hud.has_method("cerrar_panel_mejora_torreta"):
				hud.cerrar_panel_mejora_torreta()
			return true
			
	var jugador: Node = escena.find_child("Jugador", true, false)
	if jugador and "tablet_en_mano" in jugador and bool(jugador.tablet_en_mano):
		if jugador.has_method("alternar_tablet_mano"):
			jugador.alternar_tablet_mano()
		return true
		
	if torreta_seleccionada != "":
		seleccionar_torreta("")
		return true
		
	return false

func alternar_pausa() -> void:
	establecer_pausa(not esta_pausado)

func establecer_pausa(pausado: bool) -> void:
	if esta_game_over and pausado:
		return
	esta_pausado = pausado
	Engine.time_scale = 1.0 if esta_pausado else velocidad_simulacion
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if esta_pausado else Input.MOUSE_MODE_CAPTURED
	pausa_cambiada.emit(esta_pausado)

func reanudar_juego() -> void:
	establecer_pausa(false)

func salir_del_juego() -> void:
	esta_pausado = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()

func reiniciar_partida() -> void:
	var niv_core: int = obtener_nivel_meta("core_inicio")
	var niv_oro_ini: int = obtener_nivel_meta("eco_oro_ini")
	var niv_merc: int = obtener_nivel_meta("eco_extractor")
	var niv_vida_ini: int = obtener_nivel_meta("bas_vida")
	presets_deck = [[], [], []]

	objetivo_marcado_cambiado.emit(null) 
	sobrecarga_jugador_actualizada.emit(0.0, 0.0)

	objetivo_marcado_cuerpo = null
	tiempo_objetivo_marcado = 0.0 
	cooldown_sobrecarga_jugador = 0.0
	
	oro = 10 + (niv_core * 2) + (niv_oro_ini * 3) + (niv_merc * 15)
	vida_base_maxima = 100 + (niv_core * 5) + (niv_vida_ini * 15)
	vida_base = vida_base_maxima
	oleada_actual = 1
	esta_game_over = false
	esta_pausado = false
	numeros_flotantes_activos = 0
	Engine.time_scale = velocidad_simulacion

	reliquias_run.clear()
	bonus_vida_reliquias = 0
	enemigos_eliminados_run = 0
	jefes_derrotados_run = 0
	danio_total_run = 0
	oro_ganado_run = 0
	puntos_ola_ganados_run = 0.0
	
	ultima_oleada_lanzada = 0
	oleadas_activas = 0
	
	max_slots_deck = 8 + obtener_nivel_meta("eco_deck")
	deck_cartas.clear()
	cartas_compradas_totales = 0
	bonus_vida_maxima_cartas = 0
	recalcular_estadisticas_deck()
	
	armas_desbloqueadas = ["cuchillo"]
	arma_equipada = "cuchillo"
	if obtener_nivel_meta("fps_pistola_ini") > 0:
		armas_desbloqueadas.append("pistola")
		arma_equipada = "pistola"
		
	var niv_maestria_fps: int = obtener_nivel_meta("fps_maestria")
	niveles_arma_danio = {"cuchillo": niv_maestria_fps, "pistola": niv_maestria_fps, "escopeta": niv_maestria_fps, "rifle": niv_maestria_fps}
	niveles_arma_cadencia = {"cuchillo": niv_maestria_fps, "pistola": niv_maestria_fps, "escopeta": niv_maestria_fps, "rifle": niv_maestria_fps}
	danio_infligido_por_arma.clear()
	
	torretas_desbloqueadas = ["basica"]
	arsenal_equipado = ["basica", "", "", ""]
	if niv_merc > 0:
		arsenal_equipado = ["basica", "basica", "", ""]
		
	torretas_construidas.clear()
	torretas_en_mapa.clear()
	danio_infligido_por_tipo.clear()
	seleccionar_torreta("")
	
	if obtener_nivel_meta("bas_reliquia") > 0:
		var keys_rel: Array = RELIQUIAS_BOSS.keys()
		keys_rel.shuffle()
		if keys_rel.size() > 0:
			aplicar_reliquia_boss(String(keys_rel[0]))
	
	oro_cambiado.emit(oro)
	vida_base_cambiada.emit(vida_base)
	oleada_cambiada.emit(oleada_actual, "En espera [G]")
	oleadas_simultaneas_cambiadas.emit(oleadas_activas, max_oleadas_simultaneas, ultima_oleada_lanzada)
	torretas_cambiadas.emit()
	armas_cambiadas.emit()
	arma_equipada_cambiada.emit(arma_equipada)
	estadisticas_actualizadas.emit()
	deck_actualizado.emit()
	boss_finalizado.emit()
	pausa_cambiada.emit(false)

# --- Mecanicas FPS
func actualizar_interacciones_activas(delta: float) -> void:
	if esta_pausado or esta_game_over:
		return
	if cooldown_sobrecarga_jugador > 0.0:
		cooldown_sobrecarga_jugador = max(0.0, cooldown_sobrecarga_jugador - delta)
	if tiempo_objetivo_marcado > 0.0:
		tiempo_objetivo_marcado = max(0.0, tiempo_objetivo_marcado - delta)
		var objetivo_ok: bool = false
		if is_instance_valid(objetivo_marcado_cuerpo) and objetivo_marcado_cuerpo.is_inside_tree():
			var ene_nodo: Node = objetivo_marcado_cuerpo.get_parent()
			if is_instance_valid(ene_nodo) and ene_nodo.is_inside_tree():
				if not ("vida_actual" in ene_nodo) or int(ene_nodo.vida_actual) > 0:
					objetivo_ok = true
		if tiempo_objetivo_marcado <= 0.0 or not objetivo_ok:
			limpiar_objetivo_marcado()
	sobrecarga_jugador_actualizada.emit(0.0, cooldown_sobrecarga_jugador)

func marcar_objetivo_prioritario(cuerpo_enemigo: Node3D, duracion: float = 7.0) -> void:
	if not is_instance_valid(cuerpo_enemigo) or not cuerpo_enemigo.is_in_group("enemigos"):
		return
	var ene_nodo: Node = cuerpo_enemigo.get_parent()
	if is_instance_valid(ene_nodo) and "vida_actual" in ene_nodo and int(ene_nodo.vida_actual) <= 0:
		return
	objetivo_marcado_cuerpo = cuerpo_enemigo
	tiempo_objetivo_marcado = duracion
	objetivo_marcado_cambiado.emit(objetivo_marcado_cuerpo)

func limpiar_objetivo_marcado() -> void:
	objetivo_marcado_cuerpo = null
	tiempo_objetivo_marcado = 0.0
	objetivo_marcado_cambiado.emit(null)

func reducir_cooldown_sobrecarga(segundos: float) -> void:
	if segundos <= 0.0 or cooldown_sobrecarga_jugador <= 0.0:
		return
	cooldown_sobrecarga_jugador = max(0.0, cooldown_sobrecarga_jugador - segundos)
	sobrecarga_jugador_actualizada.emit(0.0, cooldown_sobrecarga_jugador)

# --- GESTIÓN DE ARMAS PERSONALES ---


func equipar_arma(tipo: String) -> void:
	if not (tipo in armas_desbloqueadas):
		return
	arma_equipada = tipo
	if torreta_seleccionada != "":
		seleccionar_torreta("")
	arma_equipada_cambiada.emit(tipo)

func desbloquear_arma(tipo: String) -> void:
	if not ARMAS.has(tipo) or tipo in armas_desbloqueadas:
		return
	armas_desbloqueadas.append(tipo)
	equipar_arma(tipo)
	armas_cambiadas.emit()

func obtener_coste_mejora_arma(tipo: String, stat: String) -> int:
	if not ARMAS.has(tipo):
		return 0
	var base: float = float(ARMAS[tipo]["coste_mejora_base"])
	var nivel: int = int(niveles_arma_danio.get(tipo, 0)) if stat == "danio" else int(niveles_arma_cadencia.get(tipo, 0))
	var recargo: float = obtener_multiplicador_tienda()
	return max(1, roundi(base * pow(1.42, nivel) * recargo))

func mejorar_arma(tipo: String, stat: String) -> bool:
	if not (tipo in armas_desbloqueadas):
		return false
	var coste: int = obtener_coste_mejora_arma(tipo, stat)
	if not gastar_oro(coste):
		return false
	if stat == "danio":
		niveles_arma_danio[tipo] = int(niveles_arma_danio.get(tipo, 0)) + 1
	else:
		niveles_arma_cadencia[tipo] = int(niveles_arma_cadencia.get(tipo, 0)) + 1
	armas_cambiadas.emit()
	estadisticas_actualizadas.emit()
	return true

func obtener_estadisticas_arma(tipo: String) -> Dictionary:
	if not ARMAS.has(tipo):
		return {"danio_min": 0, "danio_max": 0, "danio_proyectil": 0, "perdigones": 1, "disparos_seg": 0.0, "intervalo": 0.5, "danio_total": 0, "dps_estimado": 0.0}
	var info: Dictionary = ARMAS[tipo]
	var niv_d: int = int(niveles_arma_danio.get(tipo, 0))
	var niv_c: int = int(niveles_arma_cadencia.get(tipo, 0))
	var mult_meta_d: float = 1.0 + (0.10 * float(obtener_nivel_meta("fps_danio")))
	var mult_meta_c: float = 1.0 + (0.07 * float(obtener_nivel_meta("fps_cadencia")))
	var mult_d: float = (1.0 + 0.25 * float(niv_d)) * mult_meta_d
	
	var d_min: int = roundi(float(info["danio_min"]) * mult_d)
	var d_max: int = roundi(float(info["danio_max"]) * mult_d)
	var d_prom: float = float(d_min + d_max) * 0.5
	
	var perdigones: int = int(info["perdigones"])
	var intervalo: float = max(0.06, float(info["cadencia_base"]) / ((1.0 + 0.18 * float(niv_c)) * mult_meta_c))
	var disp_seg: float = 1.0 / intervalo
	var factor_crit: float = 1.0 + (clamp(prob_critico_global, 0.0, 1.0) * (mult_danio_critico - 1.0))
	var dps: float = (d_prom * float(perdigones)) * disp_seg * factor_crit
	
	return {
		"danio_min": d_min,
		"danio_max": d_max,
		"danio_proyectil": roundi(d_prom),
		"perdigones": perdigones,
		"disparos_seg": disp_seg,
		"intervalo": intervalo,
		"danio_total": int(danio_infligido_por_arma.get(tipo, 0)),
		"dps_estimado": dps
	}

# --- GESTIÓN DE DECK Y CARTAS ---
func mover_carta_en_deck(indice_origen: int, indice_destino: int) -> bool:
	if indice_origen < 0 or indice_origen >= deck_cartas.size():
		return false
	if indice_destino < 0 or indice_destino >= deck_cartas.size():
		return false
	if indice_origen == indice_destino:
		return false
		
	var carta_movida: Dictionary = deck_cartas[indice_origen]
	deck_cartas.remove_at(indice_origen)
	deck_cartas.insert(indice_destino, carta_movida)
	recalcular_estadisticas_deck()
	deck_actualizado.emit()
	return true

func obtener_oro_reciclaje_carta(carta: Dictionary) -> int:
	var coste_base: float = float(carta.get("coste_base_rareza", 10))
	if coste_base <= 0.0:
		return 0
	var rareza: String = String(carta.get("rareza", "comun"))
	var factor_rareza: float = 0.25
	match rareza:
		"rara": factor_rareza = 0.30
		"epica": factor_rareza = 0.35
	var reembolso: float = coste_base * factor_rareza * obtener_multiplicador_tienda()
	return max(2, roundi(reembolso))

func descartar_carta_del_deck(indice: int) -> int:
	if indice < 0 or indice >= deck_cartas.size():
		return 0
	var carta_retirada: Dictionary = deck_cartas[indice]
	var reembolso_oro: int = obtener_oro_reciclaje_carta(carta_retirada)
	deck_cartas.remove_at(indice)
	if reembolso_oro > 0 and not esta_game_over:
		oro += reembolso_oro
		oro_cambiado.emit(oro)
	recalcular_estadisticas_deck()
	deck_actualizado.emit()
	return reembolso_oro

func guardar_preset_deck(slot_preset: int) -> bool:
	if slot_preset < 0 or slot_preset >= MAX_PRESETS_DECK:
		return false
	while presets_deck.size() < MAX_PRESETS_DECK:
		presets_deck.append([])
	var copia: Array[Dictionary] = []
	for carta: Dictionary in deck_cartas:
		copia.append(carta.duplicate(true))
	presets_deck[slot_preset] = copia
	deck_actualizado.emit()
	return true

func cargar_preset_deck(slot_preset: int) -> bool:
	if slot_preset < 0 or slot_preset >= MAX_PRESETS_DECK or slot_preset >= presets_deck.size():
		return false
	var preset_raw: Array = presets_deck[slot_preset]
	if preset_raw.is_empty():
		return false
		
	var nuevo_deck: Array[Dictionary] = []
	for item: Variant in preset_raw:
		if item is Dictionary:
			var c: Dictionary = (item as Dictionary).duplicate(true)
			if String(c.get("id", "")) == "gen_slots_deck":
				continue
			if nuevo_deck.size() < max_slots_deck:
				nuevo_deck.append(c)
				
	deck_cartas = nuevo_deck
	recalcular_estadisticas_deck()
	deck_actualizado.emit()
	return true

func obtener_indice_carta_en_deck(id_carta: String) -> int:
	for i in range(deck_cartas.size()):
		if String(deck_cartas[i].get("id", "")) == id_carta:
			return i
	return -1

func obtener_orden_rareza(rareza: String) -> int:
	if RAREZAS_INFO.has(rareza):
		return int(RAREZAS_INFO[rareza]["orden"])
	return 1

func puede_equipar_o_mejorar_carta(carta: Dictionary) -> bool:
	var id_carta: String = String(carta.get("id", ""))
	if id_carta == "gen_slots_deck":
		return max_slots_deck < 16
		
	var idx: int = obtener_indice_carta_en_deck(id_carta)
	if idx >= 0:
		var rareza_actual: String = String(deck_cartas[idx].get("rareza", "comun"))
		var rareza_nueva: String = String(carta.get("rareza", "comun"))
		return obtener_orden_rareza(rareza_nueva) > obtener_orden_rareza(rareza_actual)
		
	return deck_cartas.size() < max_slots_deck

func equipar_carta_en_deck(carta: Dictionary) -> bool:
	var id_carta: String = String(carta.get("id", ""))
	
	if id_carta == "gen_slots_deck":
		var extra_slots: int = roundi(float(carta.get("valor_final", 2.0)))
		max_slots_deck = min(16, max_slots_deck + extra_slots)
		cartas_compradas_totales += 1
		deck_actualizado.emit()
		return true
		
	var idx: int = obtener_indice_carta_en_deck(id_carta)
	if idx >= 0:
		var rareza_actual: String = String(deck_cartas[idx].get("rareza", "comun"))
		var rareza_nueva: String = String(carta.get("rareza", "comun"))
		if obtener_orden_rareza(rareza_nueva) <= obtener_orden_rareza(rareza_actual):
			return false
		deck_cartas[idx] = carta.duplicate(true)
	else:
		if deck_cartas.size() >= max_slots_deck:
			return false
		deck_cartas.append(carta.duplicate(true))
		
	cartas_compradas_totales += 1
	
	if id_carta == "gen_base":
		var cura: int = roundi(float(carta.get("valor_extra", 40.0)))
		curar_base(cura)
		
	recalcular_estadisticas_deck()
	deck_actualizado.emit()
	return true

func recalcular_estadisticas_deck() -> void:
	mult_danio_por_tipo = crear_diccionario_torretas_uno()
	mult_cadencia_por_tipo = crear_diccionario_torretas_uno()
	mult_alcance_por_tipo = crear_diccionario_torretas_uno()
	
	var bonus_meta_danio_tor: float = 0.04 * float(obtener_nivel_meta("tor_danio"))
	var bonus_meta_cad_tor: float = 0.04 * float(obtener_nivel_meta("tor_cadencia"))
	var bonus_meta_alc_tor: float = 0.04 * float(obtener_nivel_meta("tor_alcance"))
	
	for k: String in mult_danio_por_tipo.keys():
		mult_danio_por_tipo[k] = 1.0 + bonus_meta_danio_tor
		mult_cadencia_por_tipo[k] = 1.0 + bonus_meta_cad_tor
		mult_alcance_por_tipo[k] = 1.0 + bonus_meta_alc_tor
		
	prob_critico_global = 0.03 * float(obtener_nivel_meta("tor_critico"))
	mult_danio_critico = 2.0
	danio_veneno_por_segundo = 4 * obtener_nivel_meta("fps_veneno")
	perforacion_balas = obtener_nivel_meta("tor_perforacion")
	rebotes_cadena = 0
	
	mult_velocidad_jugador = 1.0 + (0.05 * float(obtener_nivel_meta("fps_movilidad")))
	mult_oro_ganado = 1.0 + (0.05 * float(obtener_nivel_meta("eco_botin")))
	mult_coste_torretas = max(0.5, 1.0 - (0.03 * float(obtener_nivel_meta("eco_descuento"))))
	tienda_remota_desbloqueada = false
	
	max_oleadas_simultaneas = 3 + obtener_nivel_meta("bas_oleadas")
	modo_sin_descanso = false
	mult_vida_enemigos = 1.0
	mult_velocidad_enemigos = 1.0
	enemigos_extra_por_oleada = 0
	
	var nuevo_bonus_vida: int = 0
	
	for carta: Dictionary in deck_cartas:
		var id: String = String(carta.get("id", ""))
		var val: float = float(carta.get("valor_final", 0.0))
		var extra: float = float(carta.get("valor_extra", 0.0))
		
		match id:
			"atk_franco": mult_danio_por_tipo["francotirador"] = float(mult_danio_por_tipo["francotirador"]) + val
			"atk_plasma": mult_danio_por_tipo["plasma"] = float(mult_danio_por_tipo["plasma"]) + val
			"atk_mortero": mult_danio_por_tipo["mortero"] = float(mult_danio_por_tipo["mortero"]) + val
			"atk_escopeta": mult_danio_por_tipo["escopeta_torreta"] = float(mult_danio_por_tipo["escopeta_torreta"]) + val
			"atk_basica": mult_danio_por_tipo["basica"] = float(mult_danio_por_tipo["basica"]) + val
			"cad_basica": mult_cadencia_por_tipo["basica"] = float(mult_cadencia_por_tipo["basica"]) + val
			"atk_rapida": mult_danio_por_tipo["rapida"] = float(mult_danio_por_tipo["rapida"]) + val
			"cad_rapida": mult_cadencia_por_tipo["rapida"] = float(mult_cadencia_por_tipo["rapida"]) + val
			"atk_pesada": mult_danio_por_tipo["pesada"] = float(mult_danio_por_tipo["pesada"]) + val
			"alc_pesada": mult_alcance_por_tipo["pesada"] = float(mult_alcance_por_tipo["pesada"]) + val
			"atk_global":
				for k: String in mult_danio_por_tipo.keys():
					mult_danio_por_tipo[k] = float(mult_danio_por_tipo[k]) + val
			"eff_critico":
				prob_critico_global += val
				mult_danio_critico = max(mult_danio_critico, extra)
			"eff_veneno":
				danio_veneno_por_segundo += roundi(val)
			"eff_piercing":
				perforacion_balas += roundi(val)
			"eff_cadena":
				rebotes_cadena += roundi(val)
			"gen_oro": mult_oro_ganado += val
			"gen_vel": mult_velocidad_jugador += val
			"gen_desc": mult_coste_torretas *= max(0.4, 1.0 - val)
			"gen_base":
				nuevo_bonus_vida += roundi(val)
			"gen_oleadas":
				max_oleadas_simultaneas = min(10, max_oleadas_simultaneas + roundi(val))
			"gen_remota":
				tienda_remota_desbloqueada = true
			"dif_blindaje":
				mult_vida_enemigos += val
				mult_oro_ganado += extra
			"dif_prisa":
				mult_velocidad_enemigos += val
				mult_oro_ganado += extra
			"dif_enjambre":
				enemigos_extra_por_oleada += roundi(val)
				mult_oro_ganado += extra
			"dif_sindescanso":
				modo_sin_descanso = true
				mult_oro_ganado += extra
				
	var nuevo_bonus_vida_reliquias: int = 0
	for rel_id: String in reliquias_run:
		match rel_id:
			"rel_potencia":
				for k: String in mult_danio_por_tipo.keys():
					mult_danio_por_tipo[k] = float(mult_danio_por_tipo[k]) + 0.15
			"rel_cadencia":
				for k: String in mult_cadencia_por_tipo.keys():
					mult_cadencia_por_tipo[k] = float(mult_cadencia_por_tipo[k]) + 0.15
			"rel_alcance":
				for k: String in mult_alcance_por_tipo.keys():
					mult_alcance_por_tipo[k] = float(mult_alcance_por_tipo[k]) + 0.15
			"rel_tesoro":
				mult_oro_ganado += 0.25
			"rel_baluarte":
				nuevo_bonus_vida_reliquias += 50
			"rel_municion":
				prob_critico_global += 0.12
				perforacion_balas += 1
				
	var diff_vida: int = (nuevo_bonus_vida - bonus_vida_maxima_cartas) + (nuevo_bonus_vida_reliquias - bonus_vida_reliquias)
	bonus_vida_maxima_cartas = nuevo_bonus_vida
	bonus_vida_reliquias = nuevo_bonus_vida_reliquias
	vida_base_maxima = max(25, vida_base_maxima + diff_vida)
	vida_base = min(vida_base, vida_base_maxima)
	
	vida_base_cambiada.emit(vida_base)
	oleadas_simultaneas_cambiadas.emit(oleadas_activas, max_oleadas_simultaneas, ultima_oleada_lanzada)
	estadisticas_actualizadas.emit()
	torretas_cambiadas.emit()

# --- LÍMITES Y ESPACIO DE TORRETAS ---
func obtener_cantidad_construida(tipo: String) -> int:
	return int(torretas_construidas.get(tipo, 0))

func obtener_limite_torreta(tipo: String) -> int:
	if not TORRETAS.has(tipo):
		return 0
	return int(TORRETAS[tipo].get("limite_max", 5))

func obtener_radio_espacio(tipo: String) -> float:
	if not TORRETAS.has(tipo):
		return 1.5
	return float(TORRETAS[tipo].get("radio_espacio", 1.5))

func puede_construir_mas_torretas(tipo: String) -> bool:
	if not TORRETAS.has(tipo):
		return false
	return obtener_cantidad_construida(tipo) < obtener_limite_torreta(tipo)

func hay_espacio_libre_para_torreta(posicion: Vector3, tipo: String) -> bool:
	var radio_nuevo: float = obtener_radio_espacio(tipo)
	var pos_plana_nueva := Vector2(posicion.x, posicion.z)
	
	for registro: Dictionary in torretas_en_mapa:
		var nodo: Node3D = registro.get("nodo") as Node3D
		if not is_instance_valid(nodo):
			continue
		var pos_existente: Vector3 = registro.get("posicion", nodo.global_position)
		var radio_existente: float = float(registro.get("radio", 1.5))
		var pos_plana_existente := Vector2(pos_existente.x, pos_existente.z)
		
		if pos_plana_nueva.distance_to(pos_plana_existente) < (radio_nuevo + radio_existente):
			return false
	return true

func registrar_torreta_en_mapa(nodo: Node3D, tipo: String, posicion: Vector3, coste_pagado: int = -1) -> void:
	if "oleada_colocada" in nodo:
		nodo.oleada_colocada = ultima_oleada_lanzada
	if coste_pagado >= 0 and "oro_invertido_total" in nodo:
		nodo.oro_invertido_total = coste_pagado
	torretas_en_mapa.append({
		"nodo": nodo,
		"tipo": tipo,
		"posicion": posicion,
		"radio": obtener_radio_espacio(tipo)
	})
	torretas_cambiadas.emit()

func vender_torreta_en_mapa(nodo: Node3D, tipo: String, reembolso: int) -> void:
	if torretas_construidas.has(tipo):
		var cant: int = int(torretas_construidas[tipo])
		torretas_construidas[tipo] = max(0, cant - 1)
		
	for i in range(torretas_en_mapa.size() - 1, -1, -1):
		var registro: Dictionary = torretas_en_mapa[i]
		if registro.get("nodo") == nodo or not is_instance_valid(registro.get("nodo")):
			torretas_en_mapa.remove_at(i)
			
	if reembolso > 0:
		oro += reembolso
		oro_cambiado.emit(oro)
		
	if is_instance_valid(nodo):
		nodo.queue_free()
		
	torretas_cambiadas.emit()
	estadisticas_actualizadas.emit()

func registrar_danio_torreta(tipo: String, cantidad: int) -> void:
	if tipo == "" or cantidad <= 0:
		return
	danio_total_run += cantidad
	if danio_total_run > record_danio_run:
		record_danio_run = danio_total_run
	if tipo.begins_with("arma_"):
		var id_arma: String = tipo.trim_prefix("arma_")
		danio_infligido_por_arma[id_arma] = int(danio_infligido_por_arma.get(id_arma, 0)) + cantidad
	else:
		danio_infligido_por_tipo[tipo] = int(danio_infligido_por_tipo.get(tipo, 0)) + cantidad

func obtener_estadisticas_torreta(tipo: String) -> Dictionary:
	if not TORRETAS.has(tipo):
		return {
			"cantidad": 0,
			"danio_bala": 0,
			"disparos_seg": 0.0,
			"alcance": 0.0,
			"danio_total": 0,
			"dps_estimado": 0.0
		}
		
	var cantidad: int = int(torretas_construidas.get(tipo, 0))
	var danio_total: int = int(danio_infligido_por_tipo.get(tipo, 0))
	var info: Dictionary = TORRETAS[tipo]
	
	var danio_base: float = float(info.get("danio_base", 35))
	var perdigones: float = float(info.get("perdigones", 1))
	var cadencia_base: float = float(info.get("cadencia_base", 0.6))
	var alcance_base: float = float(info.get("alcance_base", 12.0))
	
	var mult_danio: float = float(mult_danio_por_tipo.get(tipo, 1.0))
	var mult_cad: float = float(mult_cadencia_por_tipo.get(tipo, 1.0))
	var mult_alc: float = float(mult_alcance_por_tipo.get(tipo, 1.0))
	
	var danio_disparo: int = roundi(danio_base * mult_danio)
	var intervalo_real: float = max(0.08, cadencia_base / mult_cad)
	var disparos_por_segundo: float = 1.0 / intervalo_real
	var alcance_real: float = alcance_base * mult_alc
	
	if bool(info.get("es_soporte_aura", false)):
		return {
			"cantidad": cantidad,
			"danio_bala": 0,
			"disparos_seg": 0.0,
			"alcance": alcance_real,
			"danio_total": danio_total,
			"dps_estimado": 0.0
		}
	
	var prob_crit: float = clamp(prob_critico_global + float(info.get("bonus_critico", 0.0)), 0.0, 1.0)
	var factor_critico: float = 1.0 + (prob_crit * (mult_danio_critico - 1.0))
	var dps_total: float = float(danio_disparo) * perdigones * disparos_por_segundo * factor_critico * float(cantidad)
	
	return {
		"cantidad": cantidad,
		"danio_bala": danio_disparo,
		"disparos_seg": disparos_por_segundo,
		"alcance": alcance_real,
		"danio_total": danio_total,
		"dps_estimado": dps_total
	}

func desbloquear_torreta(tipo: String) -> void:
	if not TORRETAS.has(tipo):
		return
	if not (tipo in torretas_desbloqueadas):
		torretas_desbloqueadas.append(tipo)
		for i in range(4):
			if arsenal_equipado[i] == "":
				arsenal_equipado[i] = tipo
				break
		torretas_cambiadas.emit()

# --- RECOMPENSAS DE JEFE ---
func sortear_arma_recompensa() -> String:
	var candidatas: Array[String] = ["pistola", "escopeta", "rifle"]
	var faltantes: Array[String] = []
	for a: String in candidatas:
		if not (a in armas_desbloqueadas):
			faltantes.append(a)
			
	if faltantes.is_empty():
		return ""
		
	var peso_total: float = 0.0
	for a: String in faltantes:
		peso_total += float(ARMAS[a]["prob_boss"])
		
	var tirada: float = randf() * peso_total
	var acumulado: float = 0.0
	for a: String in faltantes:
		acumulado += float(ARMAS[a]["prob_boss"])
		if tirada <= acumulado:
			return a
	return faltantes[0]

func ofrecer_recompensa_boss(oleada_boss: int = 5) -> void:
	var opciones: Array[Dictionary] = []
	
	var torretas_disp: Array[String] = []
	for key: String in TORRETAS.keys():
		if not (key in torretas_desbloqueadas):
			torretas_disp.append(key)
			
	torretas_disp.shuffle()
	var cant_torretas: int = min(2, torretas_disp.size())
	for i in range(cant_torretas):
		opciones.append({"categoria": "torreta", "id": torretas_disp[i]})
		
	if oleada_boss % 10 == 0 and randf() < 0.50:
		var arma_elegida: String = sortear_arma_recompensa()
		if arma_elegida != "":
			opciones.append({"categoria": "arma", "id": arma_elegida})
			
	if opciones.is_empty():
		var reliquias_disp: Array[String] = []
		for r_key: String in RELIQUIAS_BOSS.keys():
			reliquias_disp.append(r_key)
		reliquias_disp.shuffle()
		for i in range(min(3, reliquias_disp.size())):
			opciones.append({"categoria": "reliquia", "id": reliquias_disp[i]})
			
	recompensa_boss_solicitada.emit(opciones)

func aplicar_reliquia_boss(rel_id: String) -> void:
	if not RELIQUIAS_BOSS.has(rel_id):
		return
	reliquias_run.append(rel_id)
	recalcular_estadisticas_deck()
	if rel_id == "rel_tesoro":
		ganar_oro(60)
	elif rel_id == "rel_baluarte":
		curar_base(vida_base_maxima)
	deck_actualizado.emit()

func esta_en_combate() -> bool:
	return oleadas_activas > 0

func obtener_multiplicador_tienda() -> float:
	return 1.15 if esta_en_combate() else 1.0

func seleccionar_torreta(tipo: String) -> void:
	torreta_seleccionada = tipo
	seleccion_torreta_cambiada.emit(tipo)

func obtener_coste_torreta(tipo: String) -> int:
	if not TORRETAS.has(tipo):
		return 0
		
	var coste_base: float = float(TORRETAS[tipo]["coste_base"])
	var cantidad_mismo_tipo: int = torretas_construidas.get(tipo, 0)
	
	var cantidad_otros_tipos: int = 0
	for t: String in torretas_construidas:
		if t != tipo:
			cantidad_otros_tipos += int(torretas_construidas[t])
			
	var multiplicador: float = pow(1.15, cantidad_mismo_tipo) * pow(1.035, cantidad_otros_tipos) * mult_coste_torretas
	return max(1, roundi(coste_base * multiplicador))

func comprar_torreta(tipo: String) -> int:
	if not puede_construir_mas_torretas(tipo):
		return -1
	var coste: int = obtener_coste_torreta(tipo)
	if coste > 0 and gastar_oro(coste):
		torretas_construidas[tipo] = int(torretas_construidas.get(tipo, 0)) + 1
		torretas_cambiadas.emit()
		return coste
	return -1

func gastar_oro(cantidad: int) -> bool:
	if oro >= cantidad:
		oro -= cantidad
		oro_cambiado.emit(oro)
		return true
	return false

func ganar_oro(cantidad: int) -> void:
	if esta_game_over:
		return
	var total: int = max(1, roundi(cantidad * mult_oro_ganado))
	oro += total
	oro_ganado_run += total
	if oro_ganado_run > record_oro_run:
		record_oro_run = oro_ganado_run
	oro_cambiado.emit(oro)

func curar_base(cantidad: int) -> void:
	vida_base = min(vida_base_maxima, vida_base + cantidad)
	vida_base_cambiada.emit(vida_base)

func daniar_base(cantidad: int) -> void:
	if esta_game_over:
		return
	var reduccion_escudo: int = obtener_nivel_meta("bas_escudo")
	var danio_final: int = cantidad
	if cantidad < vida_base and reduccion_escudo > 0:
		danio_final = max(1, cantidad - reduccion_escudo)
		
	vida_base = max(0, vida_base - danio_final)
	vida_base_cambiada.emit(vida_base)
	
	if vida_base <= 0:
		esta_game_over = true
		esta_pausado = false
		partidas_jugadas += 1
		if ultima_oleada_lanzada > record_oleada_maxima:
			record_oleada_maxima = ultima_oleada_lanzada
		if danio_total_run > record_danio_run:
			record_danio_run = danio_total_run
		if oro_ganado_run > record_oro_run:
			record_oro_run = oro_ganado_run
		guardar_progreso()
		juego_terminado.emit()
