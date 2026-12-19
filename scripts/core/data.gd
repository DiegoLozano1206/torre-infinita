extends Node
## Data.gd — contenido y balance del juego (minions, herramientas, logros).
## Equivalente a web-legacy/js/data.js, reflotado con el tema nuevo que pidió
## Diego: un personaje al que mandan a demoler una ciudad entera, empezando
## por una casita y terminando en megaestructuras. Las FÓRMULAS no cambian
## (`CONF`, costos, producción) — es el mismo motor incremental de siempre,
## solo que ahora "construir" se llama "demoler" y "ladrillos" se llaman
## "escombros". Internamente los nombres de variable (`bricks`, `floors`,
## `prestiges`...) se mantienen en `Game.gd` para no arriesgar la lógica ya
## verificada; esto es un repintado de contenido, no un cambio de reglas.
##
## Autoload: se usa como `Data.CONF`, `Data.GENERATORS`, etc. Las funciones
## de condición (`check`, `unlock`, `cost`, `effect`) son Callables que
## reciben el `state` Dictionary de Game.gd — mismo patrón que `S =>` en JS.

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
	# Ciclo de recolección física (pedido de Diego, estilo Moon Sweepers):
	# cada golpe suelta escombros físicos que hay que juntar y llevar a la
	# máquina — no se depositan solos. La capacidad arranca chica a propósito
	# ("que no sea tan fácil desde el principio") y se agranda con las
	# mejoras "kind":"carry" de GLOBAL_UPGRADES (Game.carry_capacity()).
	"base_carry_capacity": 15.0,
	# Meta-prestigio "Ciudad"
	"city_min_planos": 500.0,
	"city_div": 100.0,
	"city_exp": 0.5,
	"city_mult": 1.5,
}

## ---------- Minions de demolición (antes "constructores") ----------
## Mismo costo/producción de siempre — solo cambia el disfraz.

const GENERATORS: Array[Dictionary] = [
	{"id": "peon", "name": "Aprendiz con mazo", "icon": "🔨", "cost": 12.0, "prod": 0.15, "desc": "Golpea con ganas. Despacio, pero empieza por algo."},
	{"id": "albanil", "name": "Demoledor", "icon": "🧱", "cost": 100.0, "prod": 1.0, "desc": "Sabe exactamente dónde pegarle a un muro de carga."},
	{"id": "carretilla", "name": "Carretilla de Escombros", "icon": "🛒", "cost": 1.1e3, "prod": 8.0, "desc": "Se lleva media tonelada de ruinas por viaje."},
	{"id": "hormigon", "name": "Trituradora", "icon": "🚚", "cost": 1.2e4, "prod": 47.0, "desc": "Convierte paredes enteras en escombro fino."},
	{"id": "grua", "name": "Grúa con Bola de Demolición", "icon": "🏗️", "cost": 1.3e5, "prod": 260.0, "desc": "El clásico. Nadie se cansa de verla pegar."},
	{"id": "andamio", "name": "Robot Desarmador", "icon": "🤖", "cost": 1.4e6, "prod": 1400.0, "desc": "Desatornilla un edificio entero mientras dormís."},
	{"id": "fabrica", "name": "Planta de Trituración", "icon": "🏭", "cost": 2e7, "prod": 7800.0, "desc": "Procesa escombro en vez de esperar a que caiga solo."},
	{"id": "impresora", "name": "Desintegrador Industrial", "icon": "🖨️", "cost": 3.3e8, "prod": 44000.0, "desc": "Borra plantas enteras de un edificio en una pasada."},
	{"id": "nano", "name": "Nanodestructor", "icon": "⚛️", "cost": 5.1e9, "prod": 260000.0, "desc": "Desarma átomo a átomo, muy rápido."},
	{"id": "portal", "name": "Portal al Vacío", "icon": "🌀", "cost": 7.5e10, "prod": 1.6e6, "desc": "Succiona el edificio a otra dimensión, sin escombro que limpiar."},
	{"id": "forja", "name": "Colapsador Estelar", "icon": "⭐", "cost": 1e12, "prod": 1e7, "desc": "Usa la gravedad de una estrella moribunda para aplastar todo."},
	{"id": "singular", "name": "Singularidad Devoradora", "icon": "🕳️", "cost": 1.4e13, "prod": 6.5e7, "desc": "El edificio se demuele a sí mismo, cayendo hacia adentro."},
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

## Las primeras tres son las "herramientas" que pidió Diego: cada una
## literalmente cubre más área por golpe (1x1 implícito -> 2x2 -> 3x3), y el
## valor es el área real (2×2=4, 3×3=9) para que el número tenga sentido con
## el nombre, no un multiplicador arbitrario.
const GLOBAL_UPGRADES: Array[Dictionary] = [
	{"id": "g_guantes", "name": "Maza improvisada", "icon": "🪓", "desc": "Duplica los escombros por golpe.", "cost": 500.0, "kind": "click", "value": 2.0, "unlock_min_clicks": 15},
	{"id": "g_maza", "name": "Pico de Doble Cabeza (área 2×2)", "icon": "⛏️", "desc": "Golpeás 4 bloques de una vez en vez de 1.", "cost": 5e4, "kind": "click", "value": 4.0, "unlock_min_clicks": 60},
	{"id": "g_exo", "name": "Demoledor Cuántico (área 3×3)", "icon": "🦾", "desc": "Golpeás 9 bloques de una vez en vez de 1.", "cost": 1e7, "kind": "click", "value": 9.0, "unlock_min_clicks": 150},
	{"id": "g_cafe", "name": "Termo del Minion", "icon": "☕", "desc": "+10% de producción global.", "cost": 2e3, "kind": "all", "value": 1.1, "unlock_min_bricks": 1e3},
	{"id": "g_radio", "name": "Radio de la Cuadrilla", "icon": "📻", "desc": "+15% de producción global.", "cost": 1e5, "kind": "all", "value": 1.15, "unlock_min_bricks": 5e4},
	{"id": "g_seguro", "name": "Casco Reforzado", "icon": "⛑️", "desc": "+25% de producción global.", "cost": 5e6, "kind": "all", "value": 1.25, "unlock_min_bricks": 2e6},
	{"id": "g_sindicato", "name": "Sindicato de Demoledores", "icon": "🤝", "desc": "+50% de producción global.", "cost": 8e8, "kind": "all", "value": 1.5, "unlock_min_bricks": 3e8},
	{"id": "g_drones", "name": "Enjambre de Drones Trituradores", "icon": "🛸", "desc": "Duplica la producción global.", "cost": 4e10, "kind": "all", "value": 2.0, "unlock_min_bricks": 2e10},
	{"id": "g_ia", "name": "IA de Demolición", "icon": "🧠", "desc": "Multiplica ×3 la producción global.", "cost": 9e12, "kind": "all", "value": 3.0, "unlock_min_bricks": 5e12},
	{"id": "g_ascensor", "name": "Montacargas de Escombros", "icon": "🛗", "desc": "+1% de producción por cada piso demolido.", "cost": 2e6, "kind": "floor", "value": 0.01, "unlock_min_floors": 15},
	{"id": "g_mirador", "name": "Radar de Profundidad", "icon": "🔭", "desc": "+1% de producción por cada piso demolido.", "cost": 5e9, "kind": "floor", "value": 0.01, "unlock_min_floors": 60},
	{"id": "g_satelite", "name": "Sensor Sísmico", "icon": "📡", "desc": "+2% de producción por cada piso demolido.", "cost": 3e13, "kind": "floor", "value": 0.02, "unlock_min_floors": 120},
	# Capacidad de carga (ver CONF.base_carry_capacity): cuánto podés juntar
	# antes de tener que ir a vaciarlo en la máquina. Multiplicativo, mismo
	# patrón que "kind":"all" pero aplicado en Game.carry_capacity().
	{"id": "g_cubo1", "name": "Cubo de Carga I", "icon": "🪣", "desc": "Multiplica ×4 cuánto podés cargar antes de ir a la máquina.", "cost": 60.0, "kind": "carry", "value": 4.0, "unlock_min_clicks": 5},
	{"id": "g_cubo2", "name": "Cubo de Carga II", "icon": "🧺", "desc": "Multiplica ×5 cuánto podés cargar antes de ir a la máquina.", "cost": 1500.0, "kind": "carry", "value": 5.0, "unlock_min_bricks": 2000.0},
	{"id": "g_cubo3", "name": "Carretilla de Obra", "icon": "🛒", "desc": "Multiplica ×6 cuánto podés cargar antes de ir a la máquina.", "cost": 8e4, "kind": "carry", "value": 6.0, "unlock_min_bricks": 1e5},
	{"id": "g_cubo4", "name": "Contenedor Industrial", "icon": "📦", "desc": "Multiplica ×8 cuánto podés cargar antes de ir a la máquina.", "cost": 6e7, "kind": "carry", "value": 8.0, "unlock_min_bricks": 1e8},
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

## ---------- Edificios objetivo (progresión entre demoliciones) ----------
## Indexado por `state.prestiges`: el edificio actual es BUILDING_NAMES[prestiges]
## (0 = el primero, una casita). Cada vez que `do_prestige()` incrementa
## `prestiges`, te asignan el siguiente de esta lista — "empezás con una
## casa pequeña y terminás demoliendo megaestructuras", como pidió Diego.
## El último (25, "La Torre Infinita") es un guiño al nombre del juego:
## la torre original es, en la ficción, el objetivo final y legendario.

const BUILDING_NAMES: Array[Array] = [
	["Casita de un piso", "🏚️"], ["Casa familiar", "🏠"], ["Dúplex con jardín", "🏡"],
	["Edificio de departamentos", "🏢"], ["Centro comercial de barrio", "🏬"],
	["Hotel de paso", "🏨"], ["Nave industrial", "🏭"], ["Edificio municipal", "🏛️"],
	["Torre de oficinas", "🌆"], ["Rascacielos corporativo", "🏙️"],
	["Torre de telecomunicaciones", "🗼"], ["Complejo en obra abandonada", "🏗️"],
	["Estadio cubierto", "🏟️"], ["Catedral fuera de servicio", "⛪"],
	["Estación orbital en desuso", "🛰️"], ["Colonia espacial", "🚀"],
	["Monolito interdimensional", "🌌"], ["Anillo de Dyson a medio construir", "💍"],
	["Megaestructura sin nombre", "👁️"], ["Arca generacional varada", "🛸"],
	["Templo del tiempo detenido", "⏳"], ["Fortaleza de los Arquitectos", "🏯"],
	["Última biblioteca de la Tierra", "📚"], ["Observatorio del fin del mundo", "🔭"],
	["El Archivo Municipal, completo", "🗄️"], ["La Torre Infinita", "♾️"],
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

## ---------- Crónica de la Obra (historia progresiva) ----------
## Puerto de web-legacy/js/features/story.js, retemeado para la premisa de
## demolición (ver HISTORIA.md). `check` igual que en ACHIEVEMENTS — se
## evalúa en vivo contra el estado, no se persiste nada acá; lo único que
## persiste es qué capítulos ya se leyeron (Game.state.seen_chapters, para
## el badge de "nuevo" en la pestaña — ver ui_panel.gd).

var STORY_CHAPTERS: Array[Dictionary] = []


func _ready() -> void:
	_build_upgrades()
	_build_plano_upgrades()
	_build_district_upgrades()
	_build_achievements()
	_build_story_chapters()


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
			"desc": "Multiplica ×2 los escombros por golpe, por nivel.",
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
			"id": "logistica", "name": "Logística de la Cuadrilla", "icon": "📦",
			"desc": "Los minions cuestan un 2% menos por nivel.",
			"cost": func(lvl: int) -> float: return 8.0 * pow(2.4, lvl),
			"max": 20,
			"effect": func(lvl: int) -> String: return "−%.1f%% coste de constructores" % ((1.0 - pow(0.98, lvl)) * 100.0),
		},
		{
			"id": "herencia", "name": "Contactos en la Demoledora", "icon": "💰",
			"desc": "Empezás cada edificio nuevo con más escombros de entrada (×25 por nivel).",
			"cost": func(lvl: int) -> float: return 3.0 * pow(2.6, lvl),
			"max": 15,
			"effect": func(lvl: int) -> String:
				return "Sin escombros iniciales" if lvl == 0 else "Empezás con %s escombros" % Format.fmt(1000.0 * pow(25.0, lvl - 1)),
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
			"desc": "Compra minions por vos de forma automática.",
			"cost": func(_lvl: int) -> float: return 30.0,
			"max": 1,
			"effect": func(lvl: int) -> String: return "Activo (se controla en Ajustes)" if lvl > 0 else "Inactivo",
		},
		{
			"id": "arquitecto", "name": "Topógrafo Automático", "icon": "📐",
			"desc": "Demuele pisos por vos de forma automática (sabe dónde pegarle).",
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
			"id": "gremio", "name": "Gremio de Demoledores", "icon": "⚒️",
			"desc": "Los minions cuestan un 3% menos por nivel (se suma a Logística de la Cuadrilla).",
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
		{"id": "a1", "icon": "🪨", "name": "Primer escombro", "desc": "Conseguí 1 escombro", "check": func(s): return s.total_bricks >= 1.0},
		{"id": "a2", "icon": "📦", "name": "Mil y pico", "desc": "1.000 escombros totales", "check": func(s): return s.total_bricks >= 1e3},
		{"id": "a3", "icon": "🏚️", "name": "Primera casa abajo", "desc": "1M de escombros totales", "check": func(s): return s.total_bricks >= 1e6},
		{"id": "a4", "icon": "🏢", "name": "Demoledora profesional", "desc": "1B de escombros totales", "check": func(s): return s.total_bricks >= 1e9},
		{"id": "a5", "icon": "🏙️", "name": "Terror de la ciudad", "desc": "1T de escombros totales", "check": func(s): return s.total_bricks >= 1e12},
		{"id": "a6", "icon": "🌐", "name": "No queda nada en pie", "desc": "1Qa de escombros totales", "check": func(s): return s.total_bricks >= 1e15},
		{"id": "a7", "icon": "💫", "name": "Absurdo", "desc": "1Sx de escombros totales", "check": func(s): return s.total_bricks >= 1e21},

		{"id": "b1", "icon": "1️⃣", "name": "Primer piso abajo", "desc": "Demolé 1 piso", "check": func(s): return s.floors >= 1},
		{"id": "b2", "icon": "🔟", "name": "Dos cifras", "desc": "Demolé 10 pisos", "check": func(s): return s.floors >= 10},
		{"id": "b3", "icon": "🏨", "name": "El rascacielos cruje", "desc": "Demolé 50 pisos", "check": func(s): return s.floors >= 50},
		{"id": "b4", "icon": "☁️", "name": "Ya no hay nubes que tapar", "desc": "Demolé 100 pisos", "check": func(s): return s.floors >= 100},
		{"id": "b5", "icon": "🛰️", "name": "Órbita despejada", "desc": "Demolé 200 pisos", "check": func(s): return s.floors >= 200},
		{"id": "b6", "icon": "🌙", "name": "Hasta la Luna", "desc": "Demolé 300 pisos", "check": func(s): return s.floors >= 300},

		{"id": "c1", "icon": "🔨", "name": "Primer fichaje", "desc": "Contratá 1 aprendiz con mazo", "check": func(s): return s.gens[0] >= 1},
		{"id": "c2", "icon": "👷", "name": "Cuadrilla", "desc": "50 aprendices con mazo", "check": func(s): return s.gens[0] >= 50},
		{"id": "c3", "icon": "🏗️", "name": "Maquinaria pesada", "desc": "25 grúas con bola de demolición", "check": func(s): return s.gens[4] >= 25},
		{"id": "c4", "icon": "🏭", "name": "Industrialización", "desc": "25 plantas de trituración", "check": func(s): return s.gens[6] >= 25},
		{"id": "c5", "icon": "🌀", "name": "Interdimensional", "desc": "Comprá 1 portal al vacío", "check": func(s): return s.gens[9] >= 1},
		{"id": "c6", "icon": "🕳️", "name": "Autodemolición", "desc": "Comprá 1 singularidad devoradora", "check": func(s): return s.gens[11] >= 1},

		{"id": "d1", "icon": "👆", "name": "Manos a la obra", "desc": "100 golpes manuales", "check": func(s): return s.clicks >= 100},
		{"id": "d2", "icon": "💪", "name": "Callos", "desc": "1.000 golpes manuales", "check": func(s): return s.clicks >= 1000},

		{"id": "e1", "icon": "💥", "name": "Primer edificio abajo", "desc": "Demolé un edificio entero (1.ª vez)", "check": func(s): return s.prestiges >= 1},
		{"id": "e2", "icon": "📜", "name": "Vas agarrando la mano", "desc": "Conseguí 25 planos totales", "check": func(s): return s.total_planos >= 25},
		{"id": "e3", "icon": "🏆", "name": "Jefa/e de demoliciones", "desc": "Conseguí 250 planos totales", "check": func(s): return s.total_planos >= 250},
		{"id": "e4", "icon": "♻️", "name": "Siguiente edificio, por favor", "desc": "Demolé 10 edificios", "check": func(s): return s.prestiges >= 10},

		{"id": "f1", "icon": "⏱️", "name": "Veterano", "desc": "Jugá 1 hora en total", "check": func(s): return s.playtime >= 3600.0},
		{"id": "f2", "icon": "⚡", "name": "A toda máquina", "desc": "Alcanzá 1M de escombros/s", "check": func(_s): return Game.get_production() >= 1e6},

		{"id": "g1", "icon": "🏙️", "name": "Distrito despejado", "desc": "Terminá de arrasar tu primer distrito", "check": func(s): return s.total_districts >= 1.0},
		{"id": "g2", "icon": "🌆", "name": "La ciudad entera", "desc": "Arrasá 10 distritos en total", "check": func(s): return s.total_districts >= 10.0},
		{"id": "g3", "icon": "✒️", "name": "La marca de tiza", "desc": "Arrasá 25 distritos y terminá la Crónica de la Obra", "check": func(s): return s.total_districts >= 25.0},
	]


func _build_story_chapters() -> void:
	STORY_CHAPTERS = [
		{"id": "c0", "tag": "Prólogo", "title": "El contrato que nadie quería firmar", "icon": "📜",
			"req_text": "Inicio", "check": func(_s): return true,
			"text": "Heredaste un contrato de demolición minúsculo, un mazo suelto y una llana que ya no sirve para nada. En el suelo alguien pintó con tiza: «Aquí empezó todo.» Nadie en la calle recuerda qué significa."},
		{"id": "c1", "tag": "Capítulo I", "title": "La cláusula 14-B", "icon": "🧱",
			"req_text": "1 piso", "check": func(s): return s.floors >= 1,
			"text": "Ya bajaste tu primer piso. Don Anselmo, el inspector municipal, llegó con una multa preparada… hasta que leyó el pie de página del pliego: «Se autoriza demoler sin límite de altura.» Guardó el bolígrafo muy despacio."},
		{"id": "c2", "tag": "Capítulo II", "title": "Inspección municipal", "icon": "📋",
			"req_text": "10 pisos", "check": func(s): return s.floors >= 10,
			"text": "El edificio ya le tapa el sol a la cafetera de la alcaldía. Don Anselmo volvió a subir —esta vez con casco y un termo— solo para comprobar que lo que queda en pie no se va a caer solo. «Algo aquí no me cuadra», murmuró mirando la cimentación."},
		{"id": "c3", "tag": "Capítulo III", "title": "Vecinos con vértigo", "icon": "🏘️",
			"req_text": "25 pisos", "check": func(s): return s.floors >= 25,
			"text": "Las palomas han empezado a pedir permiso para descansar en lo que queda del balcón. A esta altura los ingenieros dejan de hablar de refuerzos y empiezan a preguntarse si este edificio alguna vez estuvo, de verdad, terminado."},
		{"id": "c4", "tag": "Capítulo IV", "title": "El reverso de la factura", "icon": "💥",
			"req_text": "1.er edificio terminado", "check": func(s): return s.prestiges >= 1 or s.total_planos >= 1.0,
			"text": "Cuando el edificio cayó del todo no quedó solo escombro. Entre los cascotes aparecieron planos impecables, dibujados en el reverso de facturas antiguas con tu propia letra. Marta, del Archivo Municipal, solo dijo: «No preguntes. El próximo contrato ya está en camino.»"},
		{"id": "c5", "tag": "Capítulo V", "title": "Sobre las nubes", "icon": "☁️",
			"req_text": "100 pisos", "check": func(s): return s.floors >= 100,
			"text": "Ya no llueve sobre la obra; llueve debajo. La radio local emite el parte meteorológico mirando hacia donde trabajás, y la cuadrilla pide prima de altura y bufanda."},
		{"id": "c6", "tag": "Capítulo VI", "title": "Aduanas orbitales", "icon": "🛰️",
			"req_text": "200 pisos", "check": func(s): return s.floors >= 200,
			"text": "El Consejo Municipal abrió a toda prisa una ventanilla de Aduanas Orbitales en el piso 200. Te piden tres fotocopias del permiso de demolición por cada satélite que pasa rozando el andamio."},
		{"id": "c7", "tag": "Capítulo VII", "title": "Importación interdimensional", "icon": "🌀",
			"req_text": "1 Portal al Vacío o 1B escombros", "check": func(s): return (s.gens.size() > 9 and s.gens[9] >= 1) or s.total_bricks >= 1e9,
			"text": "Los contratistas del polígono ya no daban abasto con el escombro, así que empezaste a traer cuadrillas de otro universo. Llegan con las herramientas tibias, el trabajo ya hecho a medias, y un sello pequeño: «Favor de devolver el carrito.»"},
		{"id": "c8", "tag": "Capítulo VIII", "title": "La obra que se derriba sola", "icon": "🕳️",
			"req_text": "1 Singularidad Devoradora o 300 pisos", "check": func(s): return (s.gens.size() > 11 and s.gens[11] >= 1) or s.floors >= 300,
			"text": "El edificio ha aprendido a derribarse antes de que lo toques. Don Anselmo por fin encontró un expediente sellado bajo tres candados: la cláusula 14-B no fue un descuido. Este edificio sostenía algo."},
		{"id": "c9", "tag": "Epílogo", "title": "El primer distrito", "icon": "🌆",
			"req_text": "1.er Distrito (Ciudad)", "check": func(s): return s.total_districts >= 1.0,
			"text": "Un solo contrato ya no bastaba para lo que había que sostener en el barrio. Con el primer Distrito fundado, el Archivo te entrega un mapa nuevo, lleno de solares de 4×4 metros… y en cada uno hay una vieja marca de tiza."},
		{"id": "c10", "tag": "Interludio", "title": "Se acabaron los nombres", "icon": "🗺️",
			"req_text": "400 pisos", "check": func(s): return s.floors >= 400,
			"text": "El Consejo Municipal se quedó sin nombres de barrio y, desde entonces, numera los niveles a mano. Don Anselmo colgó su casco: el inspector nuevo ni siquiera pregunta ya qué hay ahí arriba."},
		{"id": "c11", "tag": "Capítulo IX", "title": "El archivo desborda", "icon": "🗃️",
			"req_text": "10.º edificio terminado", "check": func(s): return s.prestiges >= 10,
			"text": "Marta dejó de archivar los planos por fecha y empezó a archivarlos por número de serie. El décimo edificio cayó más rápido que los nueve anteriores juntos, y ni ella sabe ya cuál de los planos es el original."},
		{"id": "c12", "tag": "Capítulo X", "title": "La ciudad que no tiene nombre", "icon": "🏘️",
			"req_text": "5 Distritos", "check": func(s): return s.total_districts >= 5.0,
			"text": "Con cinco solares de 4×4 ya despejados, alguien en el Consejo pregunta, por fin, cómo se llama todo esto. Nadie tiene respuesta. En el acta queda anotado, provisional: «la obra de siempre, pero cinco veces»."},
		{"id": "c13", "tag": "Capítulo final", "title": "La marca de tiza", "icon": "✒️",
			"req_text": "25 Distritos", "check": func(s): return s.total_districts >= 25.0,
			"text": "En el solar original, a veinticinco ciudades de distancia, la marca de tiza sigue ahí: «Aquí empezó todo.» Nadie la borró nunca. Resulta que no hacía falta: era, desde el principio, el plano de todo lo demás."},
	]


func milestone_info(index: int) -> Dictionary:
	if index >= 0 and index < MILESTONE_NAMES.size():
		return {"name": MILESTONE_NAMES[index][0], "icon": MILESTONE_NAMES[index][1]}
	return {"name": "Nivel %d" % ((index + 1) * CONF.milestone_every), "icon": "✨"}


## Edificio objetivo según cuántos ya demoliste (`state.prestiges`). Más
## allá del último de la lista, cicla con un número de "contrato" para que
## nunca se quede sin nombre (siempre tiene sentido narrativo: más contratos
## de demolición de los que nadie puede contar).
func building_info(prestiges: int) -> Dictionary:
	if prestiges >= 0 and prestiges < BUILDING_NAMES.size():
		return {"name": BUILDING_NAMES[prestiges][0], "icon": BUILDING_NAMES[prestiges][1]}
	var extra: int = prestiges - BUILDING_NAMES.size() + 1
	return {"name": "La Torre Infinita (contrato n.º %d)" % extra, "icon": "♾️"}
