extends Node
## Game.gd — estado de la partida y reglas del juego.
## Equivalente a web-legacy/js/state.js + web-legacy/js/game.js fusionados.
## Autoload: `Game.state`, `Game.do_click()`, etc. La UI se conecta a las
## señales de abajo en vez de llamar a un toast() directo (no hay DOM acá).

signal milestone_reached(index: int)
signal achievement_unlocked(ach: Dictionary)
signal prestiged(gain: float)
signal city_founded(district_name: String, gain: float)

const SAVE_PATH: String = "user://savegame.json"

var state: Dictionary = {}


func _ready() -> void:
	state = default_state()
	load_game()


## ---------- Estado ----------

func default_state() -> Dictionary:
	return {
		"version": 1,
		"bricks": 0.0,
		"total_bricks": 0.0,
		"gens": _zero_array(Data.GENERATORS.size()),
		"gen_levels": _zero_array(Data.GENERATORS.size()),
		"upgrades": {},
		"floors": 0,
		"planos": 0.0,
		"total_planos": 0.0,
		"prestiges": 0,
		"plano_levels": {},
		"auto_plano": false,
		"districts": 0.0,
		"total_districts": 0.0,
		"district_levels": {},
		"city_foundings": 0,
		"achievements": {},
		"seen_chapters": {},
		"buffs": [],
		"buy_amount": 1,
		"auto_gen": false,
		"auto_floor": false,
		"sfx_enabled": true,
		"music_enabled": false,
		"audio_volume": 0.35,
		"clicks": 0,
		"playtime": 0.0,
		"all_time_bricks": 0.0,
		"last_save": Time.get_unix_time_from_system(),
		"started_at": Time.get_unix_time_from_system(),
	}


func _zero_array(n: int) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill(0)
	return a


## ---------- Helpers de prestigio (planos) y meta-prestigio (distritos) ----------

func plano_lvl(id: String) -> int:
	return int(state.plano_levels.get(id, 0))


func plano_cost(def: Dictionary) -> float:
	return ceil(def.cost.call(plano_lvl(def.id)))


func is_plano_maxed(def: Dictionary) -> bool:
	return plano_lvl(def.id) >= def.max


func district_lvl(id: String) -> int:
	return int(state.district_levels.get(id, 0))


func district_cost(def: Dictionary) -> float:
	return ceil(def.cost.call(district_lvl(def.id)))


func is_district_maxed(def: Dictionary) -> bool:
	return district_lvl(def.id) >= def.max


## ---------- Constructores ----------

func gen_cost_mult() -> float:
	return pow(0.98, plano_lvl("logistica")) * pow(0.97, district_lvl("gremio"))


func gen_cost(i: int, amount: int) -> float:
	return Format.geom_cost(Data.GENERATORS[i].cost * gen_cost_mult(), Data.CONF.gen_growth, state.gens[i], amount)


func gen_max_buy(i: int) -> int:
	return Format.geom_max(Data.GENERATORS[i].cost * gen_cost_mult(), Data.CONF.gen_growth, state.gens[i], state.bricks)


func gen_base_output(i: int) -> float:
	return state.gens[i] * Data.GENERATORS[i].prod * pow(2.0, state.gen_levels[i])


func is_gen_visible(i: int) -> bool:
	if i == 0:
		return true
	if state.gens[i] > 0:
		return true
	return state.gens[i - 1] >= 1 and state.total_bricks >= Data.GENERATORS[i].cost * 0.35


## ---------- Pisos ----------

func floor_cost_mult() -> float:
	return pow(0.97, plano_lvl("modular")) * pow(0.96, district_lvl("banco"))


func floor_cost(amount: int) -> float:
	return Format.geom_cost(Data.CONF.floor_base_cost * floor_cost_mult(), Data.CONF.floor_growth, state.floors, amount)


func floor_max_buy() -> int:
	return Format.geom_max(Data.CONF.floor_base_cost * floor_cost_mult(), Data.CONF.floor_growth, state.floors, state.bricks)


func floor_upgrade_bonus() -> float:
	var extra: float = 0.0
	for u in Data.UPGRADES:
		if u.kind == "floor" and state.upgrades.get(u.id, false):
			extra += u.value
	return extra


func floor_mult() -> float:
	var per_floor: float = Data.CONF.floor_linear_bonus + floor_upgrade_bonus()
	return (1.0 + per_floor * state.floors) * pow(Data.CONF.floor_exp_bonus, state.floors)


func milestone_count() -> int:
	return int(state.floors / int(Data.CONF.milestone_every))


func milestone_mult() -> float:
	return pow(Data.CONF.milestone_mult, milestone_count())


## ---------- Multiplicadores ----------

func plano_mult() -> float:
	return 1.0 + Data.CONF.plano_bonus * state.total_planos


func ach_count() -> int:
	return state.achievements.size()


func ach_mult() -> float:
	return 1.0 + Data.CONF.ach_bonus * ach_count()


func upgrade_global_mult() -> float:
	var m: float = 1.0
	for u in Data.UPGRADES:
		if u.kind == "all" and state.upgrades.get(u.id, false):
			m *= u.value
	return m


## Cuánto podés juntar (ver register_hit() en main.gd) antes de que la
## máquina te quede obligatoria: base chica a propósito + "Cubo de Carga"
## ("kind":"carry" en Data.GLOBAL_UPGRADES), mismo patrón que upgrade_global_
## mult() para "kind":"all".
func carry_capacity() -> float:
	var cap: float = Data.CONF.base_carry_capacity
	for u in Data.UPGRADES:
		if u.kind == "carry" and state.upgrades.get(u.id, false):
			cap *= u.value
	return cap


func cimientos_mult() -> float:
	return pow(1.5, plano_lvl("cimientos"))


## ---------- Buffs temporales ----------
## Pensada para features autocontenidas (eventos aleatorios, etc.): basta
## con llamar a Game.add_buff({...}) desde cualquier otro script.

func add_buff(buff: Dictionary) -> String:
	var id: String = buff.get("id", "")
	if id == "":
		id = "buff_%d_%d" % [Time.get_ticks_msec(), randi() % 100000]
	state.buffs = state.buffs.filter(func(b): return b.id != id)
	var mult: float = buff.get("mult", 1.0)
	state.buffs.append({
		"id": id,
		"label": buff.get("label", "Bonus"),
		"icon": buff.get("icon", "✨"),
		"mult": mult if mult > 0.0 else 1.0,
		"ends_at": Time.get_unix_time_from_system() + max(0.0, float(buff.get("duration_ms", 0)) / 1000.0),
	})
	return id


func active_buffs() -> Array:
	var now: float = Time.get_unix_time_from_system()
	var expired: bool = false
	for b in state.buffs:
		if b.ends_at <= now:
			expired = true
			break
	if expired:
		state.buffs = state.buffs.filter(func(b): return b.ends_at > now)
	return state.buffs


func buff_mult() -> float:
	var m: float = 1.0
	for b in active_buffs():
		m *= b.mult
	return m


## ---------- Meta-prestigio "Ciudad" ----------

func city_mult() -> float:
	return pow(Data.CONF.city_mult, state.total_districts)


func avenida_mult() -> float:
	return pow(1.4, district_lvl("avenida"))


func global_mult() -> float:
	return floor_mult() * milestone_mult() * plano_mult() * ach_mult() \
		* upgrade_global_mult() * cimientos_mult() * buff_mult() \
		* city_mult() * avenida_mult()


## ---------- Producción y clic ----------

func base_production() -> float:
	var p: float = 0.0
	for i in Data.GENERATORS.size():
		p += gen_base_output(i)
	return p


func get_production() -> float:
	return base_production() * global_mult()


func click_value() -> float:
	var v: float = 1.0
	for u in Data.UPGRADES:
		if u.kind == "click" and state.upgrades.get(u.id, false):
			v *= u.value
	v *= pow(2.0, plano_lvl("martillo"))
	return v * global_mult() + get_production() * Data.CONF.click_from_bps


## ---------- Acciones ----------

func do_click() -> float:
	var gain: float = click_value()
	add_bricks(gain)
	state.clicks += 1
	return gain


## Como do_click(), pero NO deposita los escombros todavía — los deja para
## que una capa de juego los convierta en un pickup físico que el jugador
## tiene que llevar a la máquina (ver main.gd _spawn_debris/_update_machine_
## deposit). Cuenta igual para el contador de golpes/logros; usar add_bricks()
## cuando el jugador los deposite de verdad. do_click() sigue existiendo tal
## cual para quien no necesite el paso físico (p.ej. test_game_runner.gd, que
## simula la curva de balance sin jugar la parte física).
func register_hit() -> float:
	var gain: float = click_value()
	state.clicks += 1
	return gain


func add_bricks(n: float) -> void:
	state.bricks += n
	state.total_bricks += n
	state.all_time_bricks += n


func _resolve_amount(max_fn: Callable) -> int:
	# Comparar int == String tira un error de runtime en GDScript (a
	# diferencia de JS, donde simplemente da false) — hay que chequear el
	# tipo antes de comparar contra "max".
	if typeof(state.buy_amount) == TYPE_STRING and state.buy_amount == "max":
		return max(1, int(max_fn.call()))
	return int(state.buy_amount)


func buy_generator(i: int, forced_amount: int = -1) -> bool:
	var amount: int = forced_amount if forced_amount >= 0 else _resolve_amount(func(): return gen_max_buy(i))
	if amount <= 0:
		return false
	var cost: float = gen_cost(i, amount)
	if cost > state.bricks:
		return false
	state.bricks -= cost
	state.gens[i] += amount
	return true


func buy_floors(forced_amount: int = -1) -> bool:
	var amount: int = forced_amount if forced_amount >= 0 else _resolve_amount(floor_max_buy)
	if amount <= 0:
		return false
	var cost: float = floor_cost(amount)
	if cost > state.bricks:
		return false
	var before: int = milestone_count()
	state.bricks -= cost
	state.floors += amount
	var after: int = milestone_count()
	if after > before and forced_amount < 0:
		milestone_reached.emit(after - 1)
	return true


func _find_upgrade(id: String) -> Dictionary:
	for u in Data.UPGRADES:
		if u.id == id:
			return u
	return {}


func buy_upgrade(id: String) -> bool:
	var u: Dictionary = _find_upgrade(id)
	if u.is_empty() or state.upgrades.get(id, false) or u.cost > state.bricks:
		return false
	state.bricks -= u.cost
	state.upgrades[id] = true
	if u.kind == "gen":
		state.gen_levels[u.target] += 1
	return true


func is_upgrade_available(u: Dictionary) -> bool:
	return not state.upgrades.get(u.id, false) and u.unlock.call(state)


func available_upgrades() -> Array:
	return Data.UPGRADES.filter(func(u): return is_upgrade_available(u))


func affordable_upgrade_count() -> int:
	return available_upgrades().filter(func(u): return u.cost <= state.bricks).size()


func _find_plano(id: String) -> Dictionary:
	for p in Data.PLANO_UPGRADES:
		if p.id == id:
			return p
	return {}


func buy_plano_upgrade(id: String) -> bool:
	var def: Dictionary = _find_plano(id)
	if def.is_empty() or is_plano_maxed(def):
		return false
	var cost: float = plano_cost(def)
	if cost > state.planos:
		return false
	state.planos -= cost
	state.plano_levels[id] = plano_lvl(id) + 1
	if id == "capataz":
		state.auto_gen = true
	if id == "arquitecto":
		state.auto_floor = true
	return true


func _find_district(id: String) -> Dictionary:
	for d in Data.DISTRICT_UPGRADES:
		if d.id == id:
			return d
	return {}


func buy_district_upgrade(id: String) -> bool:
	var def: Dictionary = _find_district(id)
	if def.is_empty() or is_district_maxed(def):
		return false
	var cost: float = district_cost(def)
	if cost > state.districts:
		return false
	state.districts -= cost
	state.district_levels[id] = district_lvl(id) + 1
	if id == "consejo":
		state.auto_plano = true
	return true


## ---------- Prestigio ----------

func planos_on_reset() -> float:
	if state.floors < Data.CONF.prestige_min_floors:
		return 0.0
	var raw: float = pow(max(0.0, state.total_bricks) / Data.CONF.prestige_div, Data.CONF.prestige_exp)
	return floor(raw * pow(1.15, plano_lvl("compuesto")))


func can_prestige() -> bool:
	return planos_on_reset() > 0.0


func do_prestige() -> bool:
	var gain: float = planos_on_reset()
	if gain <= 0.0:
		return false

	state.planos += gain
	state.total_planos += gain
	state.prestiges += 1

	var herencia: int = plano_lvl("herencia")
	var start_bricks: float = 1000.0 * pow(25.0, herencia - 1) if herencia > 0 else 0.0

	state.bricks = start_bricks
	state.total_bricks = start_bricks
	state.gens = _zero_array(Data.GENERATORS.size())
	state.gen_levels = _zero_array(Data.GENERATORS.size())
	state.upgrades = {}
	state.floors = 0

	prestiged.emit(gain)
	return true


## ---------- Meta-prestigio "Ciudad" ----------

func districts_on_found() -> float:
	if state.total_planos < Data.CONF.city_min_planos:
		return 0.0
	var raw: float = pow(state.total_planos / Data.CONF.city_div, Data.CONF.city_exp)
	return floor(raw)


func can_found_city() -> bool:
	return districts_on_found() > 0.0


func do_found_city() -> bool:
	var gain: float = districts_on_found()
	if gain <= 0.0:
		return false

	var district_name: String = Data.DISTRICT_NAMES[state.city_foundings % Data.DISTRICT_NAMES.size()]

	state.districts += gain
	state.total_districts += gain
	state.city_foundings += 1

	var carry_pct: float = min(1.0, district_lvl("archivo") * 0.2)
	var carried: Dictionary = {}
	if carry_pct > 0.0:
		for id in state.plano_levels:
			var lvl: int = int(state.plano_levels[id] * carry_pct)
			if lvl > 0:
				carried[id] = lvl

	state.bricks = 0.0
	state.total_bricks = 0.0
	state.gens = _zero_array(Data.GENERATORS.size())
	state.gen_levels = _zero_array(Data.GENERATORS.size())
	state.upgrades = {}
	state.floors = 0
	state.planos = 0.0
	state.total_planos = 0.0
	state.prestiges = 0
	state.plano_levels = carried

	city_founded.emit(district_name, gain)
	return true


## ---------- Logros ----------

func check_achievements() -> void:
	for a in Data.ACHIEVEMENTS:
		if not state.achievements.get(a.id, false) and a.check.call(state):
			state.achievements[a.id] = true
			achievement_unlocked.emit(a)


## ---------- Automatización ----------

func run_autobuyers() -> void:
	if state.auto_floor and plano_lvl("arquitecto") > 0:
		if floor_cost(1) <= state.bricks:
			buy_floors(1)

	if state.auto_gen and plano_lvl("capataz") > 0:
		var best: int = -1
		var best_ratio: float = INF
		for i in Data.GENERATORS.size():
			if not is_gen_visible(i):
				continue
			var cost: float = gen_cost(i, 1)
			if cost > state.bricks:
				continue
			var added: float = Data.GENERATORS[i].prod * pow(2.0, state.gen_levels[i])
			var ratio: float = cost / added
			if ratio < best_ratio:
				best_ratio = ratio
				best = i
		if best >= 0:
			buy_generator(best, 1)

	if state.auto_plano and district_lvl("consejo") > 0:
		var best_id: String = ""
		var best_cost: float = INF
		for def in Data.PLANO_UPGRADES:
			if is_plano_maxed(def):
				continue
			var cost: float = plano_cost(def)
			if cost > state.planos:
				continue
			if cost < best_cost:
				best_cost = cost
				best_id = def.id
		if best_id != "":
			buy_plano_upgrade(best_id)


## ---------- Tick ----------

func tick(dt: float) -> void:
	active_buffs()
	var produced: float = get_production() * dt
	if produced > 0.0:
		add_bricks(produced)
	state.playtime += dt
	run_autobuyers()
	check_achievements()


## ---------- Progreso sin conexión ----------

func offline_cap_seconds() -> float:
	return (Data.CONF.offline_base_hours + plano_lvl("turno") * 2) * 3600.0


func compute_offline() -> Dictionary:
	var now: float = Time.get_unix_time_from_system()
	var elapsed: float = now - float(state.last_save)
	if elapsed < 30.0:
		return {}
	var capped: float = min(elapsed, offline_cap_seconds())
	var gained: float = get_production() * capped * Data.CONF.offline_rate
	if gained <= 0.0:
		return {"elapsed": elapsed, "capped": capped, "gained": 0.0}
	add_bricks(gained)
	return {"elapsed": elapsed, "capped": capped, "gained": gained}


## ---------- Guardado ----------

func save_game() -> bool:
	state.last_save = Time.get_unix_time_from_system()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state))
	f.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	state = _migrate(parsed)
	return true


func _migrate(data: Dictionary) -> Dictionary:
	var base: Dictionary = default_state()
	for k in data:
		base[k] = data[k]

	var n: int = Data.GENERATORS.size()
	var raw_gens: Array = data.get("gens", [])
	var raw_gen_levels: Array = data.get("gen_levels", [])
	var gens: Array = []
	var gen_levels: Array = []
	for i in n:
		gens.append(int(raw_gens[i]) if i < raw_gens.size() else 0)
		gen_levels.append(int(raw_gen_levels[i]) if i < raw_gen_levels.size() else 0)
	base.gens = gens
	base.gen_levels = gen_levels

	base.upgrades = data.get("upgrades", {})
	base.plano_levels = data.get("plano_levels", {})
	base.district_levels = data.get("district_levels", {})
	base.achievements = data.get("achievements", {})
	base.seen_chapters = data.get("seen_chapters", {})
	base.buffs = data.get("buffs", [])

	return base


func wipe_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	state = default_state()
