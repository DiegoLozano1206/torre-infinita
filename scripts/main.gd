extends Node3D
## main.gd — escena principal en 3D. Primera pasada: cámara tipo diorama
## (estilo Moon Sweepers: baja poligonización, colores pastel, cámara fija
## en ángulo), cielo + luz, y un edificio que se va demoliendo piso por piso
## (lo que antes crecía, ahora desaparece de a bloques desde arriba).
##
## Tema: a tu personaje lo mandan a arrasar una ciudad entera. Empezás con
## una casita de un piso; cada vez que terminás un edificio (lo que antes
## era "demoler la torre" / prestigio) te asignan el siguiente, cada vez
## más grande — ver Data.BUILDING_NAMES y Data.building_info().
##
## Construido por código (no a mano en el .tscn) para evitar errores de
## formato en recursos anidados (Environment/Sky) sin usar el editor.
## La UI es un overlay 2D clásico de los idle games en 3D — el mundo es 3D,
## los botones no.
##
## Pendiente (ver COORD.md / PLAN.md): resto de pestañas (mejoras, planos,
## ciudad, logros), assets de Kenney.nl en vez de primitivas, animaciones.

const FLOOR_HEIGHT: float = 0.6
const FLOOR_BASE_SIZE: float = 4.0
const MAX_DRAWN_FLOORS: int = 120

var camera: Camera3D
var tower_root: Node3D
var floor_meshes: Array[MeshInstance3D] = []
var drawn_floor_count: int = -1
var player: CharacterBody3D

var ui_building: Label
var ui_bricks: Label
var ui_bps: Label
var ui_floors: Label
var ui_mult: Label
var ui_buy_peon: Button


func _ready() -> void:
	_setup_environment()
	_setup_light()
	_setup_ground()

	tower_root = Node3D.new()
	tower_root.name = "TowerRoot"
	add_child(tower_root)

	_setup_player()
	_setup_camera()
	_setup_ui()

	Game.achievement_unlocked.connect(_on_achievement_unlocked)
	Game.milestone_reached.connect(_on_milestone_reached)
	Game.prestiged.connect(_on_prestiged)

	_rebuild_tower()
	set_process(true)


func _process(delta: float) -> void:
	Game.tick(delta)
	if Game.state.floors != drawn_floor_count:
		_rebuild_tower()
	_update_camera()
	_refresh_ui()


## ---------- Mundo 3D ----------

func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.49, 0.72, 0.93)
	sky_mat.sky_horizon_color = Color(0.96, 0.82, 0.70)
	sky_mat.sky_curve = 0.15
	sky_mat.ground_bottom_color = Color(0.86, 0.68, 0.55)
	sky_mat.ground_horizon_color = Color(0.96, 0.82, 0.70)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.15

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.85, 0.8)
	env.fog_density = 0.0

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _setup_light() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_color = Color(1.0, 0.96, 0.88)
	light.light_energy = 1.15
	light.shadow_enabled = true
	add_child(light)


func _setup_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 9.0
	mesh.bottom_radius = 10.0
	mesh.height = 0.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.44, 0.34)
	mat.roughness = 0.9
	mesh.material = mat
	ground.mesh = mesh
	ground.position = Vector3(0.0, -0.3, 0.0)
	add_child(ground)

	# Base cuadrada chica debajo de la torre, estilo "solar de 4x4"
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(5.0, 0.3, 5.0)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.68, 0.62, 0.55)
	base_mesh.material = base_mat
	base.mesh = base_mesh
	base.position = Vector3(0.0, 0.0, 0.0)
	add_child(base)

	# Colisión física del piso (las mallas de arriba son solo visuales:
	# sin esto el personaje atraviesa el suelo y cae para siempre).
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(20.0, 0.2, 20.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position = Vector3(0.0, 0.0, 0.0)
	add_child(floor_body)


## Personaje jugable: WASD/flechas para moverse, Espacio para saltar (ver
## scripts/player.gd). El cuerpo es una cápsula de placeholder — Antigravity
## reemplaza esta malla por el modelo real cuando lo tenga.
func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(3.0, 1.0, 3.0)
	player.set_script(load("res://scripts/player.gd"))

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	collision.shape = shape
	player.add_child(collision)

	var body := MeshInstance3D.new()
	body.name = "Body"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	body.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.72, 0.38)  # placeholder, no es arte final
	body.set_surface_override_material(0, mat)
	player.add_child(body)

	# "Ojos" simples para que se vea hacia dónde mira (placeholder nomás)
	var eyes := MeshInstance3D.new()
	var eyes_mesh := BoxMesh.new()
	eyes_mesh.size = Vector3(0.5, 0.12, 0.12)
	var eyes_mat := StandardMaterial3D.new()
	eyes_mat.albedo_color = Color(0.15, 0.12, 0.1)
	eyes_mesh.material = eyes_mat
	eyes.mesh = eyes_mesh
	eyes.position = Vector3(0.0, 0.55, -0.32)
	player.add_child(eyes)

	add_child(player)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.0
	camera.position = Vector3(11.0, 9.0, 11.0)
	camera.current = true
	add_child(camera)
	_update_camera()


## Cámara tipo diorama: sigue la altura de la torre con un zoom suave en vez
## de quedar fija (una torre de 300 pisos no entraría nunca en cuadro).
func _update_camera() -> void:
	var h: float = Game.state.floors * FLOOR_HEIGHT
	var target_y: float = h * 0.5 + 2.0
	var target_size: float = max(12.0, h * 0.55 + 8.0)
	camera.size = lerp(camera.size, target_size, 0.06)
	camera.position.y = lerp(camera.position.y, target_y + 7.0, 0.06)
	camera.look_at(Vector3(0.0, target_y, 0.0), Vector3.UP)


## ---------- Torre (recrea los bloques visibles cuando cambia el conteo) ----------

func _rebuild_tower() -> void:
	for m in floor_meshes:
		m.queue_free()
	floor_meshes.clear()

	var n: int = Game.state.floors
	drawn_floor_count = n
	var draw_n: int = min(n, MAX_DRAWN_FLOORS)
	var first: int = n - draw_n

	for i in range(first, n):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		var shrink: float = max(1.4, FLOOR_BASE_SIZE - i * 0.01)
		var is_milestone: bool = (i + 1) % int(Data.CONF.milestone_every) == 0
		box.size = Vector3(shrink, FLOOR_HEIGHT * (1.3 if is_milestone else 1.0), shrink)
		mi.mesh = box

		var mat := StandardMaterial3D.new()
		var tier: int = i / 10
		var hue: float = fmod(tier * 0.09, 1.0)
		mat.albedo_color = Color.from_hsv(hue, 0.38, 0.92 if is_milestone else 0.82)
		if is_milestone:
			mat.emission_enabled = true
			mat.emission = Color.from_hsv(hue, 0.5, 1.0)
			mat.emission_energy_multiplier = 0.25
		mi.set_surface_override_material(0, mat)

		mi.position = Vector3(0.0, i * FLOOR_HEIGHT + FLOOR_HEIGHT * 0.5, 0.0)
		tower_root.add_child(mi)
		floor_meshes.append(mi)


## ---------- UI (overlay 2D sobre el mundo 3D) ----------

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top := VBoxContainer.new()
	top.position = Vector2(16, 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	ui_building = _make_label(top, "🏚️ Casita de un piso")
	ui_bricks = _make_label(top, "Escombros: 0")
	ui_bps = _make_label(top, "0 /s")
	ui_floors = _make_label(top, "Pisos demolidos: 0")
	ui_mult = _make_label(top, "×1")

	var click_btn := _make_button("🔨 ¡Demoler!", Vector2(16, -200))
	click_btn.pressed.connect(func(): Game.do_click())
	root.add_child(click_btn)

	ui_buy_peon = _make_button("Contratar Aprendiz con mazo", Vector2(16, -140))
	ui_buy_peon.pressed.connect(func(): Game.buy_generator(0))
	root.add_child(ui_buy_peon)

	var buy_floor_btn := _make_button("Demoler piso", Vector2(16, -80))
	buy_floor_btn.pressed.connect(func(): Game.buy_floors())
	root.add_child(buy_floor_btn)


func _make_label(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l


func _make_button(text: String, bottom_left_offset: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 52)
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b.position = bottom_left_offset
	return b


func _refresh_ui() -> void:
	ui_bricks.text = "Escombros: %s" % Format.fmt(Game.state.bricks)
	ui_bps.text = "%s /s" % Format.fmt(Game.get_production())
	ui_floors.text = "Pisos demolidos: %d" % Game.state.floors
	ui_mult.text = "×%s" % Format.fmt(Game.global_mult())
	ui_buy_peon.text = "Contratar Aprendiz con mazo (%s)" % Format.fmt(Game.gen_cost(0, 1))

	var building: Dictionary = Data.building_info(Game.state.prestiges)
	ui_building.text = "%s %s" % [building.icon, building.name]


## ---------- Señales del motor (reemplazan al toast() de la versión web) ----------

func _on_achievement_unlocked(ach: Dictionary) -> void:
	print("Logro: ", ach.name)


func _on_milestone_reached(index: int) -> void:
	var info: Dictionary = Data.milestone_info(index)
	print("Piso demolido: ", info.name)


## Al terminar un edificio, Game.state.prestiges ya quedó incrementado (ver
## do_prestige() en game.gd) — building_info(prestiges - 1) es el que acabás
## de demoler, building_info(prestiges) es el que te asignan ahora.
func _on_prestiged(gain: float) -> void:
	var finished: Dictionary = Data.building_info(Game.state.prestiges - 1)
	var next: Dictionary = Data.building_info(Game.state.prestiges)
	print("💥 Demoliste: ", finished.name, " (+", gain, " planos)")
	print("📋 Próximo contrato: ", next.icon, " ", next.name)
