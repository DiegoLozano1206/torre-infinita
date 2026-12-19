extends Node
## Data.gd — contenido y balance del juego (constructores, mejoras, logros).
## Equivalente a web-legacy/js/data.js. Autoload: se usa como `Data.CONF`,
## `Data.GENERATORS`, etc. Las funciones de condición (`check`, `unlock`,
## `cost`, `effect`) son Callables que reciben el `state` Dictionary de
## Game.gd (ver scripts/autoload/game.gd) — mismo patrón que `S =>` en JS.

## ---------- Balance ----------

const CONF: Dictionary = {
	"gen_growth": 1.15,
	"floor_base_cost": 100.0,
	"floor_growth": 1.13,
	"floor_linear_bonus": 0.05,
	"floor_exp_bonus": 1.006,
	"milestone_every": 10,
	"milestone_mult": 1.2,
	"plano_bonus": 0.10,
	"prestige_min_floors": 25,
	"prestige_div": 1e4,
	"prestige_exp": 0.15,
	"ach_bonus": 0.02,
	"click_from_bps": 0.03,
	"offline_base_hours": 4.0,
	"offline_rate": 0.75,
	# Meta-prestigio "Ciudad"
	"city_min_planos": 500.0,
	"city_div": 100.0,
	"city_exp": 0.5,
	"city_mult": 1.5,
}

## ---------- Constructores ----------

const GENERATORS: Array[Dictionary] = [
	{"id": "peon", "name": "Peón", "icon": "🧍", "cost": 12.0, "prod": 0.15, "desc": "Carga ladrillos a mano. Despacio, pero empieza por algo."},
	{"id": "albanil", "name": "Albañil", "icon": "🧱", "cost": 100.0, "prod": 1.0, "desc": "Sabe lo que hace. Pone hileras rectas."},
	{"id": "carretilla", "name": "Carretilla Motorizada", "icon": "🛒", "cost": 1.1e3, "prod": 8.0, "desc": "Mueve media tonelada por viaje."},
	{"id": "hormigon", "name": "Hormigonera", "icon": "🚚", "cost": 1.2e4, "prod": 47.0, "desc": "Masa continua de material fresco."},
	{"id": "grua", "name": "Grúa Torre", "icon": "🏗️", "cost": 1.3e5, "prod": 260.0, "desc": "Lo sube todo a cualquier altura."},
	{"id": "andamio", "name": "Andamio Autónomo", "icon": "🪜", "cost": 1.4e6, "prod": 1400.0, "desc": "Se monta solo mientras duermes."},
	{"id": "fabrica", "name": "Fábrica de Ladrillos", "icon": "🏭", "cost": 2e7, "prod": 7800.0, "desc": "Produce material en vez de comprarlo."},
	{"id": "impresora", "name": "Impresora 3D Colosal", "icon": "🖨️", "cost": 3.3e8, "prod": 44000.0, "desc": "Extruye plantas enteras en una pasada."},
	{"id": "nano", "name": "Nanoensamblador", "icon": "⚛️", "cost": 5.1e9, "prod": 260000.0, "desc": "Construye átomo a átomo, muy rápido."},
	{"id": "portal", "name": "Portal de Materia", "icon": "🌀", "cost": 7.5e10, "prod": 1.6e6, "desc": "Importa ladrillos de otra dimensión."},
	{"id": "forja", "name": "Forja Estelar", "icon": "⭐", "cost": 1e12, "prod": 1e7, "desc": "Fundes una estrella pequeña. Rinde."},
	{"id": "singular", "name": "Singularidad Obrera", "icon": "🕳️", "cost": 1.4e13, "prod": 6.5e7, "desc": "La obra se construye a sí misma."},
]

const UPGRADE_TIERS: Array[Dictionary] = [
	{"req": 10, "mult": 10.0, "label": "I"},
	{"req": 25, "mult": 120.0, "label": "II"},
	{"req": 50, "mult": 1200.0, "label": "III"},
	{"req": 100, "mult": 2e4, "label": "IV"},
	{"req": 175, "mult": 5e5, "label": "V"},
	{"req": 250, "mult": 2e7, "label": "VI"},
]

## Mejoras de generador + globales de clic/producción/altura. Se arma en
## _ready() porque necesita Callables que capturan el índice de generador.
var UPGRADES: Array[Dictionary] = []

const GLOBAL_UPGRADES: Array[Dictionary] = [
	{"id": "g_guantes", "name": "Guantes reforzados", "icon": "🧤", "desc": "Duplica los ladrillos por clic.", "cost": 500.0, "kind": "click", "value": 2.0, "unlock_min_clicks": 15},
	{"id": "g_maza", "name": "Maza de obra", "icon": "🔨", "desc": "Duplica los ladrillos por clic.", "cost": 5e4, "kind": "click", "value": 2.0, "unlock_min_clicks": 60},
	{"id": "g_exo", "name": "Exoesqueleto", "icon": "🦾", "desc": "Multiplica ×5 los ladrillos por clic.", "cost": 1e7, "kind": "click", "value": 5.0, "unlock_min_clicks": 150},
	{"id": "g_cafe", "name": "Café de obra", "icon": "☕", "desc": "+10% de producción global.", "cost": 2e3, "kind": "all", "value": 1.1, "unlock_min_bricks": 1e3},
	{"id": "g_radio", "name": "Radio en la obra", "icon": "📻", "desc": "+15% de producción global.", "cost": 1e5, "kind": "all", "value": 1.15, "unlock_min_bricks": 5e4},
	{"id": "g_seguro", "name": "Seguro de obra", "icon": "📋", "desc": "+25% de producción global.", "cost": 5e6, "kind": "all", "value": 1.25, "unlock_min_bricks": 2e6},
	{"id": "g_sindicato", "name": "Convenio colectivo", "icon": "🤝", "desc": "+50% de producción global.", "cost": 8e8, "kind": "all", "value": 1.5, "unlock_min_bricks": 3e8},
	{"id": "g_drones", "name": "Enjambre de drones", "icon": "🛸", "desc": "Duplica la producción global.", "cost": 4e10, "kind": "all", "value": 2.0, "unlock_min_bricks": 2e10},
	{"id": "g_ia", "name": "IA de planificación", "icon": "🧠", "desc": "Multiplica ×3 la producción global.", "cost": 9e12, "kind": "all", "value": 3.0, "unlock_min_bricks": 5e12},
	{"id": "g_ascensor", "name": "Ascensor expreso", "icon": "🛗", "desc": "+1% de producción por cada piso construido.", "cost": 2e6, "kind": "floor", "value": 0.01, "unlock_min_floors": 15},
	{"id": "g_mirador", "name": "Mirador panorámico", "icon": "🔭", "desc": "+1% de producción por cada piso construido.", "cost": 5e9, "kind": "floor", "value": 0.01, "unlock_min_floors": 60},
	{"id": "g_satelite", "name": "Antena satelital", "icon": "📡", "desc": "+2% de producción por cada piso construido.", "cost": 3e13, "kind": "floor", "value": 0.02, "unlock_min_floors": 120},
]

## ---------- Mejoras de planos (permanentes) ----------
## `cost` y `effect` son Callables: cost.call(lvl) -> float, effect.call(lvl) -> String.

var PLANO_UPGRADES: Array[Dictionary] = []

## ---------- Mejoras de distrito (meta-prestigio Ciudad) ----------

var DISTRICT_UPGRADES: Array[Dictionary] = []

const DISTRICT_NAMES: Array[String] = [
	"Distrito de la Tiza",
	"Distrito de las Facturas Viejas",
	"Distrito de Don Anselmo",
	"Distrito del Archivo",
	"Distrito de la Cuadrilla",
	"Distrito de las Aduanas Orbitales",
	"Distrito de la Cláusula 14-B",
	"Distrito del Pie de Página",
	"Distrito del Solar de 4×4",
	"Distrito de la Letra que Aún No Nace",
]

## ---------- Hitos de altura (cada 10 pisos) ----------

const MILESTONE_NAMES: Array[Array] = [
	["Cimentación", "🪨"], ["Planta baja", "🚪"], ["Primer mirador", "🪟"],
	["Zona residencial", "🛏️"], ["Oficinas", "💼"], ["Centro comercial", "🛍️"],
	["Jardín colgante", "🌿"], ["Piscina en altura", "🏊"], ["Nivel de las nubes", "☁️"],
	["Helipuerto", "🚁"], ["Observatorio", "🔭"], ["Estación de radio", "📡"],
	["Hotel de lujo", "🛎️"], ["Sobre la tormenta", "⛈️"], ["Estratosfera", "🎈"],
	["Puerto de drones", "🛸"], ["Laboratorio", "🧪"], ["Mesosfera", "❄️"],
	["Termosfera", "🔥"], ["Órbita baja", "🛰️"], ["Ascensor espacial", "🛗"],
	["Astillero orbital", "🚀"], ["Anillo exterior", "💍"], ["Hacia la Luna", "🌙"],
	["Base lunar", "🌕"], ["Cinturón", "☄️"], ["Rumbo a Marte", "🔴"],
	["Más allá", "🪐"], ["Borde del sistema", "🌌"], ["Infinito", "♾️"],
]

## ---------- Logros ----------
## `check` es un Callable: check.call(state) -> bool.

var ACHIEVEMENTS: Array[Dictionary] = []


func _ready() -> void:
	_build_upgrades()
	_build_plano_upgrades()
	_build_district_upgrades()
	_build_achievements()


func _build_upgrades() -> void:
	UPGRADES.clear()
	for gi in GENERATORS.size():
		var gen: Dictionary = GENERATORS[gi]
		for ti in UPGRADE_TIERS.size():
			var tier: Dictionary = UPGRADE_TIERS[ti]
			UPGRADES.append({
				"id": "%s_%d" % [gen.id, ti],
				"name": "%s %s" % [gen.name, tier.label],
				"icon": gen.icon,
				"desc": "Duplica la producción de %s." % gen.name,
				"cost": gen.cost * tier.mult,
				"kind": "gen",
				"target": gi,
				"unlock": (func(s: Dictionary, idx: int, req: int) -> bool:
					return s.gens[idx] >= req).bind(gi, tier.req),
			})
	for u in GLOBAL_UPGRADES:
		UPGRADES.append(u.duplicate())
	for u in UPGRADES:
		if u.has("unlock_min_clicks"):
			u.unlock = (func(s: Dictionary, n: int) -> bool: return s.clicks >= n).bind(u.unlock_min_clicks)
		elif u.has("unlock_min_bricks"):
			u.unlock = (func(s: Dictionary, n: float) -> bool: return s.total_bricks >= n).bind(u.unlock_min_bricks)
		elif u.has("unlock_min_floors"):
			u.unlock = (func(s: Dictionary, n: int) -> bool: return s.floors >= n).bind(u.unlock_min_floors)


func _build_plano_upgrades() -> void:
	PLANO_UPGRADES = [
		{
			"id": "cimientos", "name": "Cimientos de acero", "icon": "🏛️",
			"desc": "Multiplica ×1.5 toda la producción por nivel.",
			"cost": func(lvl: int) -> float: return 2.0 * pow(1.8, lvl),
			"max": INF,
			"effect": func(lvl: int) -> String: return "×%s producción" % Format.fmt(pow(1.5, lvl)),
		},
		{
			"id": "martillo", "name": "Martillo neumático", "icon": "🔧",
			"desc": "Multiplica ×2 los ladrillos por clic por nivel.",
			"cost": func(lvl: int) -> float: return 1.0 * pow(1.7, lvl),
			"max": INF,
			"effect": func(lvl: int) -> String: return "×%s por clic" % Format.fmt(pow(2.0, lvl)),
		},
		{
			"id": "modular", "name": "Andamiaje modular", "icon": "🧩",
			"desc": "Los pisos cuestan un 3% menos por nivel.",
			"cost": func(lvl: int) -> float: return 5.0 * pow(2.1, lvl),
			"max": 25,
			"effect": func(lvl: int) -> String: return "−%.1f%% coste de pisos" % ((1.0 - pow(0.97, lvl)) * 100.0),
		},
		{
			"id": "logistica", "name": "Logística de obra", "icon": "📦",
			"desc": "Los constructores cuestan un 2% menos por nivel.",
			"cost": func(lvl: int) -> float: return 8.0 * pow(2.4, lvl),
			"max": 20,
			"effect": func(lvl: int) -> String: return "−%.1f%% coste de constructores" % ((1.0 - pow(0.98, lvl)) * 100.0),
		},
		{
			"id": "herencia", "name": "Herencia de la obra", "icon": "💰",
			"desc": "Empiezas cada demolición con más ladrillos (×25 por nivel).",
			"cost": func(lvl: int) -> float: return 3.0 * pow(2.6, lvl),
			"max": 15,
			"effect": func(lvl: int) -> String:
				return "Sin ladrillos iniciales" if lvl == 0 else "Empiezas con %s ladrillos" % Format.fmt(1000.0 * pow(25.0, lvl - 1)),
		},
		{
			"id": "turno", "name": "Turno nocturno", "icon": "🌙",
			"desc": "+2 horas de progreso sin conexión por nivel.",
			"cost": func(lvl: int) -> float: return 4.0 * pow(2.0, lvl),
			"max": 10,
			"effect": func(lvl: int) -> String: return "%s h de progreso offline" % str(CONF.offline_base_hours + lvl * 2),
		},
		{
			"id": "compuesto", "name": "Prestigio compuesto", "icon": "📈",
			"desc": "Ganas un 15% más de planos al demoler, por nivel.",
			"cost": func(lvl: int) -> float: return 10.0 * pow(3.0, lvl),
			"max": 20,
			"effect": func(lvl: int) -> String: return "×%.2f planos ganados" % pow(1.15, lvl),
		},
		{
			"id": "capataz", "name": "Capataz automático", "icon": "👷",
			"desc": "Compra constructores por ti de forma automática.",
			"cost": func(_lvl: int) -> float: return 30.0,
			"max": 1,
			"effect": func(lvl: int) -> String: return "Activo (se controla en Ajustes)" if lvl > 0 else "Inactivo",
		},
		{
			"id": "arquitecto", "name": "Arquitecto automático", "icon": "📐",
			"desc": "Construye pisos por ti de forma automática.",
			"cost": func(_lvl: int) -> float: return 80.0,
			"max": 1,
			"effect": func(lvl: int) -> String: return "Activo (se controla en Ajustes)" if lvl > 0 else "Inactivo",
		},
	]


func _build_district_upgrades() -> void:
	DISTRICT_UPGRADES = [
		{
			"id": "avenida", "name": "Avenida principal", "icon": "🛣️",
			"desc": "Multiplica ×1.4 toda la producción por nivel.",
			"cost": func(lvl: int) -> float: return 5.0 * pow(1.9, lvl),
			"max": INF,
			"effect": func(lvl: int) -> String: return "×%s producción" % Format.fmt(pow(1.4, lvl)),
		},
		{
			"id": "banco", "name": "Banco municipal", "icon": "🏦",
			"desc": "Los pisos cuestan un 4% menos por nivel (se suma al Andamiaje modular).",
			"cost": func(lvl: int) -> float: return 8.0 * pow(2.2, lvl),
			"max": 15,
			"effect": func(lvl: int) -> String: return "−%.1f%% coste de pisos" % ((1.0 - pow(0.96, lvl)) * 100.0),
		},
		{
			"id": "gremio", "name": "Gremio de constructores", "icon": "⚒️",
			"desc": "Los constructores cuestan un 3% menos por nivel (se suma a Logística de obra).",
			"cost": func(lvl: int) -> float: return 8.0 * pow(2.2, lvl),
			"max": 15,
			"effect": func(lvl: int) -> String: return "−%.1f%% coste de constructores" % ((1.0 - pow(0.97, lvl)) * 100.0),
		},
		{
			"id": "archivo", "name": "Archivo municipal", "icon": "🗄️",
			"desc": "Al fundar el próximo distrito, conservas un 20% de los niveles del taller de planos por nivel (100% con nivel 5).",
			"cost": func(lvl: int) -> float: return 20.0 * pow(3.0, lvl),
			"max": 5,
			"effect": func(lvl: int) -> String: return "No se conserva nada" if lvl == 0 else "Se conserva %d%% del taller de planos" % (lvl * 20),
		},
		{
			"id": "consejo", "name": "Consejo automático", "icon": "🏛️",
			"desc": "Compra mejoras del taller de planos por ti de forma automática.",
			"cost": func(_lvl: int) -> float: return 50.0,
			"max": 1,
			"effect": func(lvl: int) -> String: return "Activo (se controla en Ajustes)" if lvl > 0 else "Inactivo",
		},
	]


func _build_achievements() -> void:
	ACHIEVEMENTS = [
		{"id": "a1", "icon": "🧱", "name": "Primer ladrillo", "desc": "Consigue 1 ladrillo", "check": func(s): return s.total_bricks >= 1.0},
		{"id": "a2", "icon": "📦", "name": "Mil y pico", "desc": "1.000 ladrillos totales", "check": func(s): return s.total_bricks >= 1e3},
		{"id": "a3", "icon": "🏚️", "name": "Pequeña obra", "desc": "1M de ladrillos totales", "check": func(s): return s.total_bricks >= 1e6},
		{"id": "a4", "icon": "🏢", "name": "Constructora", "desc": "1B de ladrillos totales", "check": func(s): return s.total_bricks >= 1e9},
		{"id": "a5", "icon": "🏙️", "name": "Imperio", "desc": "1T de ladrillos totales", "check": func(s): return s.total_bricks >= 1e12},
		{"id": "a6", "icon": "🌐", "name": "Monopolio", "desc": "1Qa de ladrillos totales", "check": func(s): return s.total_bricks >= 1e15},
		{"id": "a7", "icon": "💫", "name": "Absurdo", "desc": "1Sx de ladrillos totales", "check": func(s): return s.total_bricks >= 1e21},

		{"id": "b1", "icon": "1️⃣", "name": "Planta uno", "desc": "Construye 1 piso", "check": func(s): return s.floors >= 1},
		{"id": "b2", "icon": "🔟", "name": "Dos cifras", "desc": "Construye 10 pisos", "check": func(s): return s.floors >= 10},
		{"id": "b3", "icon": "🏨", "name": "Rascacielos", "desc": "Construye 50 pisos", "check": func(s): return s.floors >= 50},
		{"id": "b4", "icon": "☁️", "name": "Sobre las nubes", "desc": "Construye 100 pisos", "check": func(s): return s.floors >= 100},
		{"id": "b5", "icon": "🛰️", "name": "Órbita", "desc": "Construye 200 pisos", "check": func(s): return s.floors >= 200},
		{"id": "b6", "icon": "🌙", "name": "A la Luna", "desc": "Construye 300 pisos", "check": func(s): return s.floors >= 300},

		{"id": "c1", "icon": "🧍", "name": "Primer fichaje", "desc": "Contrata 1 peón", "check": func(s): return s.gens[0] >= 1},
		{"id": "c2", "icon": "👷", "name": "Cuadrilla", "desc": "50 peones", "check": func(s): return s.gens[0] >= 50},
		{"id": "c3", "icon": "🏗️", "name": "Maquinaria pesada", "desc": "25 grúas torre", "check": func(s): return s.gens[4] >= 25},
		{"id": "c4", "icon": "🏭", "name": "Industrialización", "desc": "25 fábricas de ladrillos", "check": func(s): return s.gens[6] >= 25},
		{"id": "c5", "icon": "🌀", "name": "Interdimensional", "desc": "Compra 1 portal de materia", "check": func(s): return s.gens[9] >= 1},
		{"id": "c6", "icon": "🕳️", "name": "Autoconstrucción", "desc": "Compra 1 singularidad obrera", "check": func(s): return s.gens[11] >= 1},

		{"id": "d1", "icon": "👆", "name": "Manos a la obra", "desc": "100 clics manuales", "check": func(s): return s.clicks >= 100},
		{"id": "d2", "icon": "💪", "name": "Callos", "desc": "1.000 clics manuales", "check": func(s): return s.clicks >= 1000},

		{"id": "e1", "icon": "💥", "name": "Abajo todo", "desc": "Demuele la torre una vez", "check": func(s): return s.prestiges >= 1},
		{"id": "e2", "icon": "📜", "name": "Arquitecto", "desc": "Consigue 25 planos totales", "check": func(s): return s.total_planos >= 25},
		{"id": "e3", "icon": "🏆", "name": "Maestro de obras", "desc": "Consigue 250 planos totales", "check": func(s): return s.total_planos >= 250},
		{"id": "e4", "icon": "♻️", "name": "Reciclador", "desc": "Demuele 10 veces", "check": func(s): return s.prestiges >= 10},

		{"id": "f1", "icon": "⏱️", "name": "Veterano", "desc": "Juega 1 hora en total", "check": func(s): return s.playtime >= 3600.0},
		{"id": "f2", "icon": "⚡", "name": "A toda máquina", "desc": "Alcanza 1M de ladrillos/s", "check": func(_s): return Game.get_production() >= 1e6},

		{"id": "g1", "icon": "🏙️", "name": "Nueva ciudad", "desc": "Funda tu primer distrito", "check": func(s): return s.total_districts >= 1.0},
		{"id": "g2", "icon": "🌆", "name": "Metrópolis", "desc": "Funda 10 distritos en total", "check": func(s): return s.total_districts >= 10.0},
		{"id": "g3", "icon": "✒️", "name": "La marca de tiza", "desc": "Funda 25 distritos y termina la Crónica de la Obra", "check": func(s): return s.total_districts >= 25.0},
	]


func milestone_info(index: int) -> Dictionary:
	if index >= 0 and index < MILESTONE_NAMES.size():
		return {"name": MILESTONE_NAMES[index][0], "icon": MILESTONE_NAMES[index][1]}
	return {"name": "Nivel %d" % ((index + 1) * CONF.milestone_every), "icon": "✨"}
