extends Control
## ui_panel.gd — panel lateral con pestañas: Obra / Mejoras / Planos /
## Ciudad / Logros / Ajustes. Equivalente a web-legacy/js/ui.js, construido
## con Controls de Godot en vez de DOM.
##
## Dominio "natural" de Antigravity (ver COORD.md) — lo armé yo mientras no
## tiene tokens. Es funcional pero visualmente básico (colores planos, sin
## assets): bienvenido que se rediseñe el look, mientras se siga llamando a
## las funciones de Game/Data (nunca mutar Game.state directo desde acá).
##
## Se reconstruye la pestaña activa cada REFRESH_INTERVAL segundos en vez de
## por frame — a esta escala (unas pocas docenas de filas) es más simple y
## barato que diffear, y no se nota a 3-4 refrescos por segundo.

const REFRESH_INTERVAL: float = 0.3
const PANEL_WIDTH: float = 380.0

const TABS: Array[Dictionary] = [
	{"id": "obra", "label": "Obra"},
	{"id": "mejoras", "label": "Mejoras"},
	{"id": "planos", "label": "Planos"},
	{"id": "ciudad", "label": "Ciudad"},
	{"id": "stats", "label": "Stats"},
	{"id": "cronica", "label": "Crónica"},
	{"id": "logros", "label": "Logros"},
	{"id": "ajustes", "label": "Ajustes"},
]

## Historial de producción para la pestaña Stats (ver _render_stats): puerto
## de web-legacy/js/features/stats.js. Se muestrea siempre, no solo con la
## pestaña abierta, para que ya haya datos cuando la mirás.
const STATS_SAMPLE_INTERVAL: float = 2.0
const STATS_MAX_SAMPLES: int = 60
var stats_history: Array[float] = []
var stats_sample_elapsed: float = 0.0

var current_tab: String = "obra"
var tab_buttons: Dictionary = {}
var content: VBoxContainer
var scroll: ScrollContainer
var refresh_elapsed: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_render()


func _process(delta: float) -> void:
	refresh_elapsed += delta
	if refresh_elapsed >= REFRESH_INTERVAL:
		refresh_elapsed = 0.0
		_render()

	stats_sample_elapsed += delta
	if stats_sample_elapsed >= STATS_SAMPLE_INTERVAL:
		stats_sample_elapsed = 0.0
		stats_history.append(Game.get_production())
		if stats_history.size() > STATS_MAX_SAMPLES:
			stats_history.pop_front()

	_update_story_badge()


## ---------- Estructura ----------

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.09, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.anchor_left = 1.0
	bg.offset_left = -PANEL_WIDTH
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.anchor_left = 1.0
	root.offset_left = -PANEL_WIDTH
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var tab_bar := HFlowContainer.new()
	tab_bar.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	root.add_child(tab_bar)

	for tab in TABS:
		var btn := Button.new()
		btn.text = tab.label
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(60, 36)
		btn.pressed.connect(_on_tab_pressed.bind(tab.id))
		tab_bar.add_child(btn)
		tab_buttons[tab.id] = btn

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	root.add_child(scroll)

	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(PANEL_WIDTH - 16, 0)
	content.add_theme_constant_override("separation", 6)
	content.set("theme_override_constants/margin_left", 8)
	scroll.add_child(content)

	_update_tab_visuals()


func _on_tab_pressed(tab_id: String) -> void:
	current_tab = tab_id
	if tab_id == "cronica":
		# Marcar como leído TODO lo desbloqueado al abrir la pestaña, igual
		# que el markAllRead() de la versión web.
		for c in _unlocked_chapters():
			Game.state.seen_chapters[c.id] = true
	_update_tab_visuals()
	_render(true)


func _update_tab_visuals() -> void:
	for id in tab_buttons:
		tab_buttons[id].button_pressed = (id == current_tab)


## ---------- Crónica de la Obra (historia progresiva) ----------

func _unlocked_chapters() -> Array:
	return Data.STORY_CHAPTERS.filter(func(c): return c.check.call(Game.state))


func _unread_chapter_count() -> int:
	var n: int = 0
	for c in _unlocked_chapters():
		if not Game.state.seen_chapters.get(c.id, false):
			n += 1
	return n


## El label del botón de pestaña necesita refrescarse solo (no pasa por
## _render(), que únicamente redibuja el contenido de la pestaña activa).
func _update_story_badge() -> void:
	if not tab_buttons.has("cronica"):
		return
	var unread: int = _unread_chapter_count()
	tab_buttons["cronica"].text = "Crónica (%d)" % unread if unread > 0 else "Crónica"


## ---------- Helpers de construcción de filas ----------

func _clear_content() -> void:
	for c in content.get_children():
		c.queue_free()


func _section_label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.95, 0.75, 0.3))
	content.add_child(l)


func _info_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(l)
	return l


## Fila clicable genérica: ícono + nombre + descripción/efecto + costo.
func _row(icon: String, title: String, desc: String, cost_text: String, affordable: bool, on_click: Callable) -> void:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.35, 0.2, 0.9) if affordable else Color(0.16, 0.17, 0.2, 0.9)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel", style)
	content.add_child(box)

	var h := HBoxContainer.new()
	box.add_child(h)

	var icon_label := Label.new()
	icon_label.text = icon
	icon_label.add_theme_font_size_override("font_size", 22)
	icon_label.custom_minimum_size = Vector2(32, 0)
	h.add_child(icon_label)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)

	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 14)
	v.add_child(title_label)

	var desc_label := Label.new()
	desc_label.text = desc
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(desc_label)

	var cost_label := Label.new()
	cost_label.text = cost_text
	cost_label.add_theme_font_size_override("font_size", 13)
	cost_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if affordable else Color(1.0, 0.55, 0.5))
	cost_label.custom_minimum_size = Vector2(90, 0)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(cost_label)

	if on_click.is_valid():
		var btn := Button.new()
		btn.flat = true
		btn.custom_minimum_size = Vector2(0, 0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.modulate = Color(1, 1, 1, 0.01)  # invisible, cubre toda la fila como botón
		btn.pressed.connect(on_click)
		box.add_child(btn)


## ---------- Render por pestaña ----------

func _render(_force: bool = false) -> void:
	_clear_content()
	match current_tab:
		"obra":
			_render_obra()
		"mejoras":
			_render_mejoras()
		"planos":
			_render_planos()
		"ciudad":
			_render_ciudad()
		"stats":
			_render_stats()
		"cronica":
			_render_cronica()
		"logros":
			_render_logros()
		"ajustes":
			_render_ajustes()


func _render_obra() -> void:
	_section_label("Minions de demolición")
	# El selector de cantidad (×1/×10/×100/Máx) vive en la pestaña Ajustes
	# para no saturar esta lista con controles repetidos por fila.
	for i in Data.GENERATORS.size():
		if not Game.is_gen_visible(i):
			continue
		var g: Dictionary = Data.GENERATORS[i]
		var owned: int = Game.state.gens[i]
		var amount: int = _buy_amount_for(func(): return Game.gen_max_buy(i))
		var cost: float = Game.gen_cost(i, amount)
		var afford: bool = cost <= Game.state.bricks
		var each: float = g.prod * pow(2.0, Game.state.gen_levels[i]) * Game.global_mult()
		_row(
			g.icon,
			"%s  (×%d)" % [g.name, owned],
			"%s/u · ×%d" % [Format.fmt(each), amount],
			Format.fmt(cost),
			afford,
			func(): _buy_sfx(Game.buy_generator(i, amount))
		)


func _render_mejoras() -> void:
	var avail: Array = Game.available_upgrades()
	if avail.is_empty():
		_info_label("No hay mejoras disponibles todavía. Conseguí más minions y pisos demolidos para desbloquear.")
		return
	_section_label("Mejoras y herramientas")
	avail.sort_custom(func(a, b): return a.cost < b.cost)
	for u in avail:
		var afford: bool = u.cost <= Game.state.bricks
		_row(u.icon, u.name, u.desc, Format.fmt(u.cost), afford, func(): _buy_sfx(Game.buy_upgrade(u.id)))


func _render_planos() -> void:
	var building: Dictionary = Data.building_info(Game.state.prestiges)
	_section_label("Edificio actual")
	_info_label("%s %s · piso %d demolido · %s escombros/s" % [
		building.icon, building.name, Game.state.floors, Format.fmt(Game.get_production())
	])

	var floor_amount: int = _buy_amount_for(Game.floor_max_buy)
	var floor_cost: float = Game.floor_cost(floor_amount)
	_row("🔨", "Demoler %d piso(s)" % floor_amount, "Multiplica toda la producción", Format.fmt(floor_cost),
		floor_cost <= Game.state.bricks, func(): _floor_buy_sfx(Game.buy_floors(floor_amount)))

	var gain: float = Game.planos_on_reset()
	var next_building: Dictionary = Data.building_info(Game.state.prestiges + 1)
	_row("💥", "Terminar este edificio", "Siguiente: %s %s · +%s planos" % [next_building.icon, next_building.name, Format.fmt(gain)],
		"" if gain > 0 else "falta", gain > 0, func(): Game.do_prestige())

	_section_label("Taller de planos — %s disponibles" % Format.fmt(Game.state.planos))
	for def in Data.PLANO_UPGRADES:
		var lvl: int = Game.plano_lvl(def.id)
		var maxed: bool = Game.is_plano_maxed(def)
		var cost: float = Game.plano_cost(def)
		var afford: bool = not maxed and cost <= Game.state.planos
		var title: String = "%s (niv. %d)" % [def.name, lvl]
		_row(def.icon, title, def.effect.call(lvl), ("MÁX" if maxed else Format.fmt(cost) + " 📜"),
			afford, Callable() if maxed else (func(): _buy_sfx(Game.buy_plano_upgrade(def.id))))


func _render_ciudad() -> void:
	var gain: float = Game.districts_on_found()
	var min_planos: float = Data.CONF.city_min_planos
	_section_label("Fundar distrito")
	_info_label("%s / %s planos totales · distritos: %s · mult. ciudad: ×%s" % [
		Format.fmt(Game.state.total_planos), Format.fmt(min_planos),
		Format.fmt(Game.state.districts), Format.fmt(Game.city_mult() * Game.avenida_mult())
	])
	_row("🏙️", "Fundar distrito", "Reinicia edificio y taller de planos (conservás distritos y logros)",
		Format.fmt(gain) if gain > 0 else "falta", gain > 0, func(): Game.do_found_city())

	_section_label("Taller municipal — %s disponibles" % Format.fmt(Game.state.districts))
	for def in Data.DISTRICT_UPGRADES:
		var lvl: int = Game.district_lvl(def.id)
		var maxed: bool = Game.is_district_maxed(def)
		var cost: float = Game.district_cost(def)
		var afford: bool = not maxed and cost <= Game.state.districts
		var title: String = "%s (niv. %d)" % [def.name, lvl]
		_row(def.icon, title, def.effect.call(lvl), ("MÁX" if maxed else Format.fmt(cost) + " 🏙️"),
			afford, Callable() if maxed else (func(): _buy_sfx(Game.buy_district_upgrade(def.id))))


## Puerto de web-legacy/js/features/stats.js: resumen, sparkline de
## producción, desglose de multiplicadores activos y reparto por minion.
func _render_stats() -> void:
	_section_label("Resumen")
	var total_owned: int = 0
	for n in Game.state.gens:
		total_owned += n
	var bps: float = Game.get_production()
	var peak: float = bps
	for v in stats_history:
		peak = max(peak, v)
	var pct_ach: int = roundi(float(Game.ach_count()) / max(1, Data.ACHIEVEMENTS.size()) * 100.0)
	_info_label("Producción actual: %s/s\nPico (sesión): %s/s\nMinions contratados: %s\nValor de golpe: %s\nLogros: %d/%d (%d%%)" % [
		Format.fmt(bps), Format.fmt(peak), Format.fmt_int(total_owned), Format.fmt(Game.click_value()),
		Game.ach_count(), Data.ACHIEVEMENTS.size(), pct_ach
	])

	_section_label("Historial de producción (últimos 2 min)")
	if stats_history.size() < 2:
		_info_label("Recopilando datos de producción…")
	else:
		var spark := Control.new()
		spark.set_script(load("res://scripts/sparkline.gd"))
		spark.custom_minimum_size = Vector2(PANEL_WIDTH - 24, 84)
		content.add_child(spark)
		spark.set_history(stats_history)
		var peak_label := _info_label("Máx: %s/s · Ahora: %s/s" % [Format.fmt(peak), Format.fmt(bps)])
		peak_label.add_theme_font_size_override("font_size", 11)

	_section_label("Multiplicadores activos")
	var mult_rows: Array = [
		["Pisos (altura)", Game.floor_mult()],
		["Hitos cada 10 pisos", Game.milestone_mult()],
		["Planos (prestigio)", Game.plano_mult()],
		["Cimientos (taller)", Game.cimientos_mult()],
		["Logros", Game.ach_mult()],
		["Mejoras globales", Game.upgrade_global_mult()],
		["Buffs temporales", Game.buff_mult()],
		["Ciudad (distritos)", Game.city_mult()],
		["Avenidas (taller)", Game.avenida_mult()],
	]
	for row in mult_rows:
		_stat_kv(row[0], "×%s" % Format.fmt(row[1]), row[1] > 1.0)
	_stat_kv("Total combinado", "×%s" % Format.fmt(Game.global_mult()), true)

	_section_label("Reparto de producción por minion")
	var total: float = Game.get_production()
	if total <= 0.0:
		_info_label("Contratá al menos un minion para ver el reparto.")
		return
	var items: Array = []
	for i in Data.GENERATORS.size():
		if Game.state.gens[i] <= 0:
			continue
		var out: float = Game.gen_base_output(i) * Game.global_mult()
		items.append({
			"icon": Data.GENERATORS[i].icon, "name": Data.GENERATORS[i].name,
			"owned": Game.state.gens[i], "out": out, "pct": out / total * 100.0,
			"hue": fmod(i * 30.0, 360.0) / 360.0
		})
	items.sort_custom(func(a, b): return a.out > b.out)
	for it in items:
		_bar_row(it)


func _stat_kv(label_text: String, value_text: String, active: bool) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 12)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var v := Label.new()
	v.text = value_text
	v.add_theme_font_size_override("font_size", 12)
	v.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if active else Color(0.75, 0.75, 0.75))
	row.add_child(v)


func _bar_row(it: Dictionary) -> void:
	var box := VBoxContainer.new()
	content.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var name_label := Label.new()
	name_label.text = "%s %s ×%d" % [it.icon, it.name, it.owned]
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	var pct_text: String = "<0.1%%" if it.pct < 0.1 else "%.1f%%" % it.pct
	var num_label := Label.new()
	num_label.text = "%s/s (%s)" % [Format.fmt(it.out), pct_text]
	num_label.add_theme_font_size_override("font_size", 11)
	num_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	head.add_child(num_label)

	var track := ColorRect.new()
	track.color = Color(0.16, 0.17, 0.2)
	track.custom_minimum_size = Vector2(PANEL_WIDTH - 24, 7)
	box.add_child(track)
	var fill := ColorRect.new()
	fill.color = Color.from_hsv(it.hue, 0.65, 0.85)
	fill.custom_minimum_size = Vector2(max(3.0, (PANEL_WIDTH - 24) * it.pct / 100.0), 7)
	track.add_child(fill)


## Puerto de web-legacy/js/features/story.js, con la premisa retemeada a
## demolición (ver HISTORIA.md). Los capítulos no leídos se marcan al entrar
## a la pestaña (ver _on_tab_pressed) — acá solo se dibuja el estado actual.
func _render_cronica() -> void:
	var unlocked_ids: Dictionary = {}
	for c in _unlocked_chapters():
		unlocked_ids[c.id] = true
	_section_label("Crónica de la Obra — %d/%d capítulos" % [unlocked_ids.size(), Data.STORY_CHAPTERS.size()])

	for c in Data.STORY_CHAPTERS:
		var open: bool = unlocked_ids.has(c.id)
		var unread: bool = open and not Game.state.seen_chapters.get(c.id, false)

		var box := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.3, 0.26, 0.12, 0.9) if unread else (Color(0.16, 0.19, 0.22, 0.9) if open else Color(0.12, 0.12, 0.13, 0.6))
		style.set_corner_radius_all(6)
		style.set_content_margin_all(8)
		box.add_theme_stylebox_override("panel", style)
		content.add_child(box)

		var v := VBoxContainer.new()
		box.add_child(v)

		var head := HBoxContainer.new()
		v.add_child(head)
		var icon_label := Label.new()
		icon_label.text = c.icon if open else "🔒"
		icon_label.add_theme_font_size_override("font_size", 18)
		icon_label.custom_minimum_size = Vector2(28, 0)
		head.add_child(icon_label)

		var titles := VBoxContainer.new()
		titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(titles)
		var tag_label := Label.new()
		tag_label.text = (c.tag + " · Nuevo") if unread else c.tag
		tag_label.add_theme_font_size_override("font_size", 10)
		tag_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.3) if unread else Color(0.6, 0.6, 0.6))
		titles.add_child(tag_label)
		var title_label := Label.new()
		title_label.text = c.title if open else "Capítulo bloqueado"
		title_label.add_theme_font_size_override("font_size", 13)
		titles.add_child(title_label)

		var req_label := Label.new()
		req_label.text = c.req_text
		req_label.add_theme_font_size_override("font_size", 10)
		req_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
		head.add_child(req_label)

		if open:
			var body := Label.new()
			body.text = c.text
			body.add_theme_font_size_override("font_size", 11)
			body.autowrap_mode = TextServer.AUTOWRAP_WORD
			v.add_child(body)


func _render_logros() -> void:
	_section_label("Logros — %d / %d" % [Game.ach_count(), Data.ACHIEVEMENTS.size()])
	var grid := GridContainer.new()
	grid.columns = 1
	content.add_child(grid)
	for a in Data.ACHIEVEMENTS:
		var unlocked: bool = Game.state.achievements.get(a.id, false)
		var box := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.3, 0.26, 0.1, 0.9) if unlocked else Color(0.14, 0.14, 0.15, 0.6)
		style.set_corner_radius_all(6)
		style.set_content_margin_all(6)
		box.add_theme_stylebox_override("panel", style)
		grid.add_child(box)
		var h := HBoxContainer.new()
		box.add_child(h)
		var icon_label := Label.new()
		icon_label.text = a.icon if unlocked else "🔒"
		icon_label.add_theme_font_size_override("font_size", 18)
		icon_label.custom_minimum_size = Vector2(28, 0)
		h.add_child(icon_label)
		var v := VBoxContainer.new()
		h.add_child(v)
		var name_label := Label.new()
		name_label.text = a.name if unlocked else "???"
		name_label.add_theme_font_size_override("font_size", 12)
		v.add_child(name_label)
		var desc_label := Label.new()
		desc_label.text = a.desc
		desc_label.add_theme_font_size_override("font_size", 10)
		desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		v.add_child(desc_label)


func _render_ajustes() -> void:
	_section_label("Cantidad de compra")
	var row := HBoxContainer.new()
	content.add_child(row)
	for opt in [1, 10, 100, "max"]:
		var b := Button.new()
		var is_max: bool = typeof(opt) == TYPE_STRING
		b.text = "Máx" if is_max else "×%s" % opt
		b.toggle_mode = true
		# Mismo cuidado que en Game._resolve_amount: no comparar int == String.
		b.button_pressed = (typeof(Game.state.buy_amount) == typeof(opt) and Game.state.buy_amount == opt)
		b.pressed.connect(func(): Game.state.buy_amount = opt)
		row.add_child(b)

	_section_label("Sonido")
	_toggle_row("Efectos de sonido", true, Game.state.sfx_enabled,
		func(v): Audio.set_sfx(v))
	_toggle_row("Música ambiente", true, Game.state.music_enabled,
		func(v): Audio.set_music(v))
	var vol_row := HBoxContainer.new()
	content.add_child(vol_row)
	var vol_label := Label.new()
	vol_label.text = "Volumen"
	vol_label.add_theme_font_size_override("font_size", 12)
	vol_label.custom_minimum_size = Vector2(70, 0)
	vol_row.add_child(vol_label)
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = Game.state.audio_volume
	vol_slider.custom_minimum_size = Vector2(PANEL_WIDTH - 110, 0)
	vol_slider.value_changed.connect(func(v: float): Audio.set_volume(v))
	vol_row.add_child(vol_slider)

	_section_label("Automatización (requiere mejoras del taller)")
	_toggle_row("Capataz (minions)", Game.plano_lvl("capataz") > 0, Game.state.auto_gen,
		func(v): Game.state.auto_gen = v)
	_toggle_row("Topógrafo (pisos)", Game.plano_lvl("arquitecto") > 0, Game.state.auto_floor,
		func(v): Game.state.auto_floor = v)
	_toggle_row("Consejo (taller de planos)", Game.district_lvl("consejo") > 0, Game.state.auto_plano,
		func(v): Game.state.auto_plano = v)

	_section_label("Partida")
	_info_label("Jugado: %s · golpes: %d · logros: %d" % [
		Format.fmt_time(Game.state.playtime), Game.state.clicks, Game.ach_count()
	])
	var save_btn := Button.new()
	save_btn.text = "💾 Guardar ahora"
	save_btn.pressed.connect(func(): Game.save_game())
	content.add_child(save_btn)

	var wipe_btn := Button.new()
	wipe_btn.text = "🗑️ Borrar partida"
	wipe_btn.pressed.connect(func(): Game.wipe_save())
	content.add_child(wipe_btn)


func _toggle_row(label_text: String, enabled: bool, checked: bool, on_toggle: Callable) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var cb := CheckBox.new()
	cb.disabled = not enabled
	cb.button_pressed = checked and enabled
	cb.pressed.connect(func(): on_toggle.call(cb.button_pressed))
	row.add_child(cb)
	var l := Label.new()
	l.text = label_text if enabled else "%s (bloqueado)" % label_text
	l.add_theme_font_size_override("font_size", 12)
	row.add_child(l)


func _buy_amount_for(max_fn: Callable) -> int:
	# Comparar int == String tira error en GDScript (a diferencia de JS);
	# hay que chequear el tipo primero.
	if typeof(Game.state.buy_amount) == TYPE_STRING and Game.state.buy_amount == "max":
		return max(1, int(max_fn.call()))
	return int(Game.state.buy_amount)


## Un `if` no entra en un lambda de una sola línea en GDScript (a diferencia
## de JS), así que el sonido de compra se resuelve acá en vez de inline en
## cada fila — mismos callbacks `func(): _buy_sfx(Game.buy_x(...))` de arriba.
func _buy_sfx(ok: bool) -> void:
	if ok:
		Audio.play_buy()


func _floor_buy_sfx(ok: bool) -> void:
	if ok:
		Audio.play_floor()
