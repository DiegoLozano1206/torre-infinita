extends Node3D
## main.gd — escena principal en 3D, **primera persona** (pedido explícito
## de Diego, basado en Moon Sweepers: barrido/demolición visto desde los
## ojos del personaje, con la herramienta en mano en cámara, no una vista de
## diorama de afuera). Estética baja poligonización + colores pastel, cielo
## + luz, y un edificio que se va demoliendo piso por piso (lo que antes
## crecía, ahora desaparece de a bloques desde arriba).
##
## Tema: a tu personaje lo mandan a arrasar una ciudad entera. Empezás con
## una casita de un piso; cada vez que terminás un edificio (lo que antes
## era "demoler la torre" / prestigio) te asignan el siguiente, cada vez
## más grande — ver Data.BUILDING_NAMES y Data.building_info(). Mientras
## avanzás desbloqueás herramientas que cubren más área por golpe (ver
## Data.GLOBAL_UPGRADES "kind": "click" — Maza/Pico 2×2/Demoledor 3×3), que
## además cambian la herramienta que se ve en primera persona.
##
## Mirar alrededor: mantener el botón derecho del mouse y arrastrar (no se
## captura el cursor, así el panel lateral se puede seguir clickeando sin
## pelearse por el mouse). Click izquierdo (o el botón "¡Demoler!") = golpe.
## WASD/flechas mueven relativo a hacia dónde mirás (ver scripts/player.gd).
##
## Ciclo de recolección (pedido de Diego, estilo Moon Sweepers): un golpe NO
## deposita escombros directo — suelta un pedazo físico (RigidBody3D, cae y
## rebota de verdad) que hay que juntar caminando encima y llevar a la
## máquina para recién ahí volverse dinero de verdad. La capacidad de carga
## (Game.carry_capacity()) arranca chica a propósito y crece con las mejoras
## "Cubo de Carga"/"Carretilla"/"Contenedor" del taller — ver
## _spawn_debris/_update_debris_pickup/_update_machine_deposit más abajo.
## A propósito NO se simula el colapso estructural del edificio en sí (sería
## carísimo en rendimiento a la escala de un incremental, y no tiene con qué
## enganchar offline progress / autocompradores que avanzan miles de pisos
## de una) — solo lo suelto, que nunca es más de MAX_DEBRIS piezas a la vez,
## tiene física real.
##
## Construido por código (no a mano en el .tscn) para evitar errores de
## formato en recursos anidados (Environment/Sky) sin usar el editor.
## La UI es un overlay 2D clásico de los idle games en 3D — el mundo es 3D,
## los botones no.
##
## El panel lateral con pestañas (Obra/Mejoras/Planos/Ciudad/Logros/Ajustes)
## vive en scripts/ui_panel.gd.
##
## Variedad por edificio: Data.BUILDING_NAMES tiene 26 entradas agrupadas en
## "familias" (casas, comercial/industrial, oficinas/rascacielos, sci-fi,
## cósmico, + la Torre Infinita en bucle) — BUILDING_BANDS de acá abajo les
## da una paleta y proporción distinta (ancho, alto por piso, color) para
## que de verdad se sientan edificios distintos y no la misma torre repintada.
##
## Pendiente (ver COORD.md / PLAN.md): assets de Kenney.nl en vez de
## primitivas, animaciones reales del personaje/herramienta, modelo real de
## la bola de demolición.

const FLOOR_HEIGHT: float = 0.6
const MAX_DRAWN_FLOORS: int = 120

## Una entrada por familia de Data.BUILDING_NAMES (ver comentario ahí): rango
## de índices [prestiges] que cubre, ancho de piso, multiplicador de alto de
## piso (los edificios "más lujosos" tienen pisos más altos), y rango de tono
## HSV + saturación/brillo/emisión para la paleta de esa familia.
## `tool_tier`: nivel mínimo de TOOL_TIERS (más abajo) que hace falta para que
## golpear este edificio sirva de algo — pedido de Diego para que el mapa
## (varios edificios visibles a la vez, ver _setup_city_map) no se pueda
## "saltear" yendo directo al más difícil: aunque te toque en la cola, si no
## tenés la herramienta todavía los golpes no hacen nada (ver _demolish_swing).
const BUILDING_BANDS: Array[Dictionary] = [
	{"upto": 2,  "footprint": 2.6, "height_mult": 0.85, "hue": [0.07, 0.11], "sat": 0.42, "val": 0.90, "glow": 0.15, "tool_tier": 0}, # casas
	{"upto": 7,  "footprint": 3.4, "height_mult": 1.00, "hue": [0.55, 0.62], "sat": 0.22, "val": 0.80, "glow": 0.18, "tool_tier": 1}, # comercial/industrial
	{"upto": 13, "footprint": 2.7, "height_mult": 1.15, "hue": [0.50, 0.56], "sat": 0.35, "val": 0.86, "glow": 0.28, "tool_tier": 2}, # oficinas/rascacielos
	{"upto": 19, "footprint": 2.2, "height_mult": 1.25, "hue": [0.76, 0.86], "sat": 0.50, "val": 0.86, "glow": 0.40, "tool_tier": 2}, # sci-fi
	{"upto": 25, "footprint": 1.9, "height_mult": 1.35, "hue": [0.11, 0.15], "sat": 0.60, "val": 0.95, "glow": 0.55, "tool_tier": 3}, # cósmico
	{"upto": -1, "footprint": 1.7, "height_mult": 1.45, "hue": [0.0, 1.0],   "sat": 0.55, "val": 1.00, "glow": 0.75, "tool_tier": 3}, # La Torre Infinita (en bucle)
]

var tower_root: Node3D
var floor_meshes: Array[MeshInstance3D] = []
var drawn_floor_count: int = -1
var drawn_band: int = -1
var current_tower_height: float = 0.0  # ya no mueve cámara (es 1ra persona); queda para un futuro altímetro de HUD
var ground_mat: StandardMaterial3D
var base_mat: StandardMaterial3D
var player: CharacterBody3D
var demolition_rig: Node3D
var rig_boom: Node3D

## Primera persona: cámara + herramienta en mano, ver _setup_player().
var head: Node3D
var camera: Camera3D
var tool_viewmodel: Node3D
var tool_head_shape: BoxMesh
var tool_head_mat: StandardMaterial3D
var tool_tier: int = -1
const SWING_DURATION: float = 0.16
var swing_t: float = -1.0  # -1.0 = quieto; 0..SWING_DURATION = golpeando

## Sacudida de cámara al golpear/derrumbar (pedido de Diego: que la
## destrucción se SIENTA, no solo "click y aparecen bloques").
var shake_t: float = -1.0
var shake_mag: float = 0.0
const SHAKE_DURATION: float = 0.18

## Pisos recién agregados: crecen desde chico en vez de aparecer de golpe
## (ver _rebuild_tower). Puramente cosmético, no afecta Game.state.
var growing_meshes: Array[MeshInstance3D] = []
var growing_t: float = 0.0
const GROW_DURATION: float = 0.18

## Ciclo de recolección física (pedido de Diego, estilo Moon Sweepers): un
## golpe YA NO deposita escombros directo — register_hit() devuelve el valor
## pero no lo suma a Game.state.bricks; eso queda en un pickup físico que hay
## que juntar (acercarse camina) y llevar a la máquina (_setup_machine) para
## recién ahí depositar de verdad con Game.add_bricks(). La capacidad de
## carga (Game.carry_capacity()) arranca chica para que no sea trivial desde
## el arranque, y crece con las mejoras "Cubo de Carga" del taller.
const PICKUP_RADIUS: float = 1.1
const DEPOSIT_RADIUS: float = 1.8
const MAX_DEBRIS: int = 20
const MACHINE_POS: Vector3 = Vector3(6.2, 0.0, 2.4)

var debris_root: Node3D
var debris_pieces: Array[Node3D] = []
var carried_amount: float = 0.0
var machine_root: Node3D
var machine_slot_mat: StandardMaterial3D

## Mapa de ciudad (pedido de Diego): se ven varios edificios a la vez, los
## de atrás ya demolidos (escombros) y los de adelante en cola (siluetas
## bloqueadas con cartel) — ver _setup_city_map/_rebuild_city_map. El activo
## (offset 0) sigue siendo tower_root/_rebuild_tower, sin cambios ahí.
const CITY_LOT_SPACING: float = 10.0
const CITY_LOTS_BEHIND: int = 2
const CITY_LOTS_AHEAD: int = 5

var city_map_root: Node3D
var drawn_map_prestiges: int = -1

var ui_building: Label
var ui_bricks: Label
var ui_bps: Label
var ui_floors: Label
var ui_mult: Label
var ui_carried: Label
var ui_locked_hint: Label
var locked_hint_t: float = -1.0
const LOCKED_HINT_DURATION: float = 2.2


func _ready() -> void:
	_setup_environment()
	_setup_light()
	_setup_ground()

	tower_root = Node3D.new()
	tower_root.name = "TowerRoot"
	add_child(tower_root)

	debris_root = Node3D.new()
	debris_root.name = "DebrisRoot"
	add_child(debris_root)

	_setup_player()
	_setup_demolition_rig()
	_setup_machine()
	_setup_city_map()
	_setup_ui()

	Game.achievement_unlocked.connect(_on_achievement_unlocked)
	Game.milestone_reached.connect(_on_milestone_reached)
	Game.prestiged.connect(_on_prestiged)
	Game.city_founded.connect(_on_city_founded)

	_rebuild_tower()
	_rebuild_city_map()
	drawn_map_prestiges = Game.state.prestiges
	set_process(true)


func _process(delta: float) -> void:
	Game.tick(delta)
	if Game.state.floors != drawn_floor_count:
		var old_n: int = drawn_floor_count
		_rebuild_tower()
		_maybe_floor_collapse_fx(old_n, Game.state.floors)
	if Game.state.prestiges != drawn_map_prestiges:
		_rebuild_city_map()
		drawn_map_prestiges = Game.state.prestiges
	_update_demolition_rig()
	_update_tool_swing(delta)
	_update_tool_tier()
	_update_debris_pickup()
	_update_machine_deposit()
	_update_locked_hint(delta)
	_update_camera_shake(delta)
	_update_growing_meshes(delta)
	_refresh_ui()


## Click izquierdo en cualquier parte del visor 3D (no sobre el panel lateral,
## que consume su propio input) = golpe. Mismo efecto que el botón
## "¡Demoler!" de abajo, para que mouse y UI hagan exactamente lo mismo.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_demolish_swing()


## El golpe YA NO conecta si el edificio actual pide más herramienta de la
## que tenés (ver BUILDING_BANDS.tool_tier) — es el freno real que pidió
## Diego para que el mapa (_setup_city_map) no se pueda saltear yendo
## directo al edificio más difícil: aunque te toque en la cola, sin la
## herramienta correcta los golpes no hacen nada.
func _demolish_swing() -> void:
	var required: int = BUILDING_BANDS[_band_for(Game.state.prestiges)].tool_tier
	if tool_tier < required:
		_show_locked_hint(TOOL_TIERS[required].name)
		Audio.play_denied()
		return

	var gain: float = Game.register_hit()
	swing_t = 0.0
	_spawn_debris(gain)
	_punch_camera(1.0)
	Audio.play_click()


## ---------- Sacudida de cámara (golpe conecta / piso se derrumba) ----------

func _punch_camera(mag: float) -> void:
	shake_t = 0.0
	shake_mag = mag


func _update_camera_shake(delta: float) -> void:
	if shake_t < 0.0 or not camera:
		return
	shake_t += delta
	if shake_t >= SHAKE_DURATION:
		shake_t = -1.0
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
		return
	var k: float = 1.0 - (shake_t / SHAKE_DURATION)
	camera.position = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.018 * shake_mag * k
	camera.rotation = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.012 * shake_mag * k


func _show_locked_hint(tool_name: String) -> void:
	ui_locked_hint.text = "🔒 Necesitás: %s" % tool_name
	ui_locked_hint.visible = true
	locked_hint_t = 0.0


func _update_locked_hint(delta: float) -> void:
	if locked_hint_t < 0.0:
		return
	locked_hint_t += delta
	if locked_hint_t >= LOCKED_HINT_DURATION:
		locked_hint_t = -1.0
		ui_locked_hint.visible = false


## ---------- Recolección física: golpear suelta escombros, no dinero ----------

## Crea un pedazo de escombro FÍSICO de verdad (RigidBody3D: cae y rebota con
## gravedad real contra el piso, que ya tiene colisión) con el valor de un
## golpe, cerca de la base del edificio. No toca Game.state — el valor recién
## se vuelve dinero de verdad cuando se deposita en la máquina (ver
## _update_machine_deposit). A propósito NO se simula el colapso del
## edificio en sí (ver nota en el header del archivo): acá solo physiquea lo
## suelto, que es barato porque nunca hay más de MAX_DEBRIS piezas a la vez.
func _spawn_debris(value: float) -> void:
	if debris_pieces.size() >= MAX_DEBRIS:
		# Se amontonó demasiado: el pedazo más viejo se recoge solo en vez de
		# perderse (nadie pierde escombros por no dar abasto a juntarlos).
		_collect_debris(debris_pieces[0])

	# Sale de la punta del edificio que estás golpeando, no de la nada — así
	# se ve de dónde viene de verdad (pedido de Diego: destrucción visible).
	var impact_y: float = max(1.0, current_tower_height - 0.3)
	var piece := RigidBody3D.new()
	piece.set_meta("value", value)
	piece.position = Vector3(
		randf_range(-0.8, 0.8), impact_y + randf_range(0.0, 0.6), randf_range(-0.8, 0.8)
	)
	piece.mass = 1.0
	piece.linear_damp = 0.3
	piece.angular_damp = 0.4

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.3, 0.3, 0.3)
	collision.shape = shape
	piece.add_child(collision)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	var mat := StandardMaterial3D.new()
	var band: Dictionary = BUILDING_BANDS[_band_for(Game.state.prestiges)]
	mat.albedo_color = Color.from_hsv(randf_range(band.hue[0], band.hue[1]), band.sat, band.val * 0.7)
	mesh_inst.mesh = box
	mesh_inst.set_surface_override_material(0, mat)
	piece.add_child(mesh_inst)

	debris_root.add_child(piece)
	debris_pieces.append(piece)

	# Empujón aleatorio al caer, como si saliera disparado del golpe —
	# después de esto es pura física del motor, no animación a mano.
	piece.linear_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(1.0, 2.5), randf_range(-1.5, 1.5))
	piece.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))


func _collect_debris(piece: Node3D) -> void:
	carried_amount += float(piece.get_meta("value"))
	debris_pieces.erase(piece)
	piece.queue_free()


## Recolección por cercanía (sin Area3D con señales: más simple y
## determinístico para testear). Solo junta si entra en la capacidad —
## si estás lleno, el pedazo se queda tirado hasta que vayas a la máquina.
func _update_debris_pickup() -> void:
	if not player or debris_pieces.is_empty():
		return
	var cap: float = Game.carry_capacity()
	var i: int = debris_pieces.size() - 1
	while i >= 0:
		var piece: Node3D = debris_pieces[i]
		if carried_amount >= cap:
			break  # lleno: ni se molesta en chequear distancia
		if player.global_position.distance_to(piece.global_position) <= PICKUP_RADIUS:
			_collect_debris(piece)
		i -= 1


## ---------- Máquina: convierte lo cargado en dinero de verdad ----------

## Prop simple (cuerpo + tolva) donde se vacía lo recolectado. Primitivas,
## igual que el resto — Antigravity la puede rehacer con assets reales.
func _setup_machine() -> void:
	machine_root = Node3D.new()
	machine_root.name = "Machine"
	machine_root.position = MACHINE_POS
	add_child(machine_root)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.6, 1.4, 1.4)
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.35, 0.4, 0.45)
	body_mat.metallic = 0.3
	body.mesh = body_mesh
	body.set_surface_override_material(0, body_mat)
	body.position = Vector3(0.0, 0.7, 0.0)
	machine_root.add_child(body)

	var slot := MeshInstance3D.new()
	var slot_mesh := BoxMesh.new()
	slot_mesh.size = Vector3(0.9, 0.15, 0.9)
	machine_slot_mat = StandardMaterial3D.new()
	machine_slot_mat.albedo_color = Color(0.15, 0.15, 0.17)
	machine_slot_mat.emission_enabled = true
	machine_slot_mat.emission = Color(0.3, 0.9, 0.5)
	machine_slot_mat.emission_energy_multiplier = 0.0  # se prende cuando hay algo que depositar
	slot.mesh = slot_mesh
	slot.set_surface_override_material(0, machine_slot_mat)
	slot.position = Vector3(0.0, 1.42, 0.0)
	machine_root.add_child(slot)


## Depositar es automático con solo acercarse (sin tecla) — mismo criterio de
## "simple, sin apuntar" que el resto de la interacción del juego. El brillo
## de la tolva avisa cuándo hay algo cargado para llevar.
func _update_machine_deposit() -> void:
	if machine_slot_mat:
		machine_slot_mat.emission_energy_multiplier = 1.2 if carried_amount > 0.0 else 0.0
	if not player or carried_amount <= 0.0:
		return
	if player.global_position.distance_to(MACHINE_POS) <= DEPOSIT_RADIUS:
		Game.add_bricks(carried_amount)
		carried_amount = 0.0
		Audio.play_deposit()


## Anima la herramienta en primera persona: un golpe corto hacia adelante y
## vuelta, en vez de un Tween, para no sumar otra dependencia al estilo ya
## usado en el resto de la escena (ver _update_demolition_rig).
func _update_tool_swing(delta: float) -> void:
	if swing_t < 0.0 or not tool_viewmodel:
		return
	swing_t += delta
	if swing_t >= SWING_DURATION:
		swing_t = -1.0
		tool_viewmodel.rotation_degrees.x = 0.0
		return
	var k: float = swing_t / SWING_DURATION
	tool_viewmodel.rotation_degrees.x = -sin(k * PI) * 55.0


## Mece el brazo de la grúa con un vaivén simple; más rápido mientras más
## producción tengas, para que se sienta "la demolición va en serio".
func _update_demolition_rig() -> void:
	if not rig_boom:
		return
	var speed: float = clamp(0.6 + log(1.0 + Game.get_production()) * 0.08, 0.6, 2.2)
	rig_boom.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * speed) * 0.35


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
	ground_mat = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.56, 0.44, 0.34)
	ground_mat.roughness = 0.9
	mesh.material = ground_mat
	ground.mesh = mesh
	ground.position = Vector3(0.0, -0.3, 0.0)
	add_child(ground)

	# Base cuadrada chica debajo de la torre, estilo "solar de 4x4"
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(5.0, 0.3, 5.0)
	base_mat = StandardMaterial3D.new()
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


## Personaje jugable en primera persona: WASD/flechas para moverse (relativo
## a hacia dónde mira), botón derecho + arrastrar para mirar alrededor,
## Espacio para saltar (ver scripts/player.gd). Sin cuerpo visible propio
## (estándar en primera persona); lo único que se ve es la herramienta en
## mano ($Head/Camera3D/ToolViewmodel, ver _setup_tool_viewmodel()).
## Antigravity: para un modelo de manos/brazos real (Kenney u otro), se
## agrega como hijo de esa Camera3D sin tocar este controlador.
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

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.6, 0.0)  # top de la cápsula (centro + mitad alto)
	player.add_child(head)

	camera = Camera3D.new()
	camera.fov = 78.0
	camera.current = true
	head.add_child(camera)

	_setup_tool_viewmodel(camera)

	add_child(player)


## Herramienta en primera persona, anclada a la cámara (no al Head) para que
## no se sienta rara con el head-bob del futuro. Tier según la mejor mejora
## de clic comprada (ver _update_tool_tier) — arranca como una maza simple.
func _setup_tool_viewmodel(camera: Camera3D) -> void:
	tool_viewmodel = Node3D.new()
	tool_viewmodel.name = "ToolViewmodel"
	tool_viewmodel.position = Vector3(0.34, -0.32, -0.55)
	tool_viewmodel.rotation_degrees = Vector3(0.0, 25.0, 15.0)
	camera.add_child(tool_viewmodel)

	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.035
	handle_mesh.bottom_radius = 0.045
	handle_mesh.height = 0.55
	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.45, 0.3, 0.18)
	handle.mesh = handle_mesh
	handle.set_surface_override_material(0, handle_mat)
	handle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	tool_viewmodel.add_child(handle)

	var tool_head_mesh := MeshInstance3D.new()
	tool_head_shape = BoxMesh.new()
	tool_head_shape.size = Vector3(0.22, 0.14, 0.14)
	tool_head_mat = StandardMaterial3D.new()
	tool_head_mat.albedo_color = Color(0.55, 0.56, 0.6)
	tool_head_mat.metallic = 0.35
	tool_head_mesh.mesh = tool_head_shape
	tool_head_mesh.set_surface_override_material(0, tool_head_mat)
	tool_head_mesh.position = Vector3(0.3, 0.0, 0.0)
	tool_viewmodel.add_child(tool_head_mesh)


## La herramienta en mano cambia de tamaño/color según la mejor mejora de
## clic comprada (Data.GLOBAL_UPGRADES "kind":"click" — ver data.gd), para
## que desbloquear una herramienta nueva se note también en primera persona
## y no solo en el número de daño.
const TOOL_TIERS: Array[Dictionary] = [
	{"upgrade": "",          "name": "Mazo de obra",                        "scale": 1.0, "color": Color(0.55, 0.56, 0.6)},
	{"upgrade": "g_guantes", "name": "Maza improvisada",                    "scale": 1.15, "color": Color(0.55, 0.56, 0.6)},
	{"upgrade": "g_maza",    "name": "Pico de Doble Cabeza (área 2×2)",     "scale": 1.4, "color": Color(0.75, 0.55, 0.25)},
	{"upgrade": "g_exo",     "name": "Demoledor Cuántico (área 3×3)",       "scale": 1.7, "color": Color(0.55, 0.85, 0.9)},
]


func _update_tool_tier() -> void:
	var tier: int = 0
	for i in range(1, TOOL_TIERS.size()):
		if Game.state.upgrades.get(TOOL_TIERS[i].upgrade, false):
			tier = i
	if tier == tool_tier or not tool_head_shape:
		return
	tool_tier = tier
	var info: Dictionary = TOOL_TIERS[tier]
	tool_head_shape.size = Vector3(0.22, 0.14, 0.14) * info.scale
	tool_head_mat.albedo_color = info.color


## Grúa de demolición junto al edificio: mástil + brazo + cable + bola de
## demolición (reemplaza a la grúa con gancho de la versión web, que era de
## construcción — acá se viene a destruir). El brazo se mece solo en
## _process(); placeholder de primitivas, igual que el resto de la escena.
func _setup_demolition_rig() -> void:
	demolition_rig = Node3D.new()
	demolition_rig.name = "DemolitionRig"
	demolition_rig.position = Vector3(-4.2, 0.0, -1.6)
	add_child(demolition_rig)

	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.12
	mast_mesh.bottom_radius = 0.16
	mast_mesh.height = 6.0
	var mast_mat := StandardMaterial3D.new()
	mast_mat.albedo_color = Color(0.95, 0.75, 0.15)  # amarillo de obra
	mast.mesh = mast_mesh
	mast.set_surface_override_material(0, mast_mat)
	mast.position = Vector3(0.0, 3.0, 0.0)
	demolition_rig.add_child(mast)

	rig_boom = Node3D.new()
	rig_boom.position = Vector3(0.0, 5.7, 0.0)
	demolition_rig.add_child(rig_boom)

	var boom := MeshInstance3D.new()
	var boom_mesh := CylinderMesh.new()
	boom_mesh.top_radius = 0.1
	boom_mesh.bottom_radius = 0.1
	boom_mesh.height = 3.4
	boom.mesh = boom_mesh
	boom.set_surface_override_material(0, mast_mat)
	boom.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	boom.position = Vector3(1.5, 0.0, 0.0)
	rig_boom.add_child(boom)

	var cable := MeshInstance3D.new()
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = 0.02
	cable_mesh.bottom_radius = 0.02
	cable_mesh.height = 2.6
	var cable_mat := StandardMaterial3D.new()
	cable_mat.albedo_color = Color(0.15, 0.15, 0.15)
	cable.mesh = cable_mesh
	cable.set_surface_override_material(0, cable_mat)
	cable.position = Vector3(2.9, -1.3, 0.0)
	rig_boom.add_child(cable)

	var ball := MeshInstance3D.new()
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = 0.5
	ball_mesh.height = 1.0
	var ball_mat := StandardMaterial3D.new()
	ball_mat.albedo_color = Color(0.2, 0.2, 0.22)
	ball_mat.metallic = 0.6
	ball_mat.roughness = 0.35
	ball.mesh = ball_mesh
	ball.set_surface_override_material(0, ball_mat)
	ball.position = Vector3(2.9, -2.6, 0.0)
	rig_boom.add_child(ball)


## ---------- Edificio actual (banda visual según Data.building_info) ----------

## Índice de BUILDING_BANDS para el edificio actual (`state.prestiges`) —
## ver el comentario junto a BUILDING_BANDS para qué representa cada franja.
func _band_for(prestiges: int) -> int:
	for i in BUILDING_BANDS.size():
		var upto: int = BUILDING_BANDS[i].upto
		if upto < 0 or prestiges <= upto:
			return i
	return BUILDING_BANDS.size() - 1


## ---------- Mapa de ciudad (edificios demolidos y en cola) ----------

func _setup_city_map() -> void:
	city_map_root = Node3D.new()
	city_map_root.name = "CityMap"
	add_child(city_map_root)


## Reconstruye la ventana de lotes alrededor del edificio activo (offset 0,
## que dibuja tower_root/_rebuild_tower — acá no se toca). Se llama cuando
## cambia Game.state.prestiges, igual que _rebuild_tower con los pisos.
func _rebuild_city_map() -> void:
	for c in city_map_root.get_children():
		c.queue_free()

	for offset in range(-CITY_LOTS_BEHIND, CITY_LOTS_AHEAD + 1):
		if offset == 0:
			continue
		var idx: int = Game.state.prestiges + offset
		if idx < 0:
			continue
		var x: float = offset * CITY_LOT_SPACING
		if offset < 0:
			_build_rubble_lot(x, idx)
		else:
			_build_locked_lot(x, idx)


## Lote ya demolido (offset negativo): un montón de cascotes estáticos y un
## cartel con el nombre, nada interactivo — es memoria visual, no progreso.
func _build_rubble_lot(x: float, idx: int) -> void:
	var lot := Node3D.new()
	lot.position = Vector3(x, 0.0, 0.0)
	city_map_root.add_child(lot)

	for i in range(5):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		var s: float = randf_range(0.3, 0.8)
		box.size = Vector3(s, s * randf_range(0.4, 0.8), s)
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.4, 0.35)
		mi.set_surface_override_material(0, mat)
		mi.position = Vector3(randf_range(-1.3, 1.3), box.size.y * 0.5, randf_range(-1.3, 1.3))
		mi.rotation_degrees = Vector3(0.0, randf_range(0.0, 360.0), 0.0)
		lot.add_child(mi)

	var info: Dictionary = Data.building_info(idx)
	var label := Label3D.new()
	label.text = "✅ %s" % info.name
	label.position = Vector3(0.0, 2.0, 0.0)
	label.modulate = Color(0.75, 0.9, 0.75)
	label.font_size = 48
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lot.add_child(label)


## Lote todavía no asignado (offset positivo): silueta translúcida del
## edificio que te toca más adelante, con un cartel que avisa qué herramienta
## va a pedir — es el "freno visible" que pidió Diego: se ve, tienta a ir
## directo ahí, pero ni siquiera está activo todavía y además, cuando le
## toque el turno, sin la herramienta correcta tampoco va a responder a los
## golpes (ver BUILDING_BANDS.tool_tier y _demolish_swing).
func _build_locked_lot(x: float, idx: int) -> void:
	var lot := Node3D.new()
	lot.position = Vector3(x, 0.0, 0.0)
	city_map_root.add_child(lot)

	var band: Dictionary = BUILDING_BANDS[_band_for(idx)]
	var floor_h: float = FLOOR_HEIGHT * band.height_mult
	const PREVIEW_FLOORS: int = 9

	for i in range(PREVIEW_FLOORS):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		var shrink: float = max(band.footprint * 0.5, band.footprint - i * 0.03)
		box.size = Vector3(shrink, floor_h, shrink)
		mi.mesh = box

		var mat := StandardMaterial3D.new()
		var hue: float = lerp(band.hue[0], band.hue[1], fmod(i * 0.07, 1.0))
		var c: Color = Color.from_hsv(hue, band.sat * 0.25, band.val * 0.55)
		c.a = 0.55
		mat.albedo_color = c
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.set_surface_override_material(0, mat)
		mi.position = Vector3(0.0, i * floor_h + floor_h * 0.5, 0.0)
		lot.add_child(mi)

	var info: Dictionary = Data.building_info(idx)
	var required: int = band.tool_tier
	var req_text: String = "" if required == 0 else "\nnecesita: %s" % TOOL_TIERS[required].name
	var label := Label3D.new()
	label.text = "🔒 %s%s" % [info.name, req_text]
	label.position = Vector3(0.0, PREVIEW_FLOORS * floor_h + 1.0, 0.0)
	label.modulate = Color(0.85, 0.85, 0.85)
	label.font_size = 42
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lot.add_child(label)


## ---------- Torre (recrea los bloques visibles cuando cambia el conteo) ----------

var window_mat: StandardMaterial3D  # compartido entre TODAS las ventanas (una sola instancia)

## Detalle procedural (sin texturas ni assets externos — ver COORD.md: la
## descarga de Kenney.nl quedó bloqueada por el clasificador de seguridad de
## la sesión): un par de "ventanas" chatas por lado en cada piso normal, para
## que no sea una caja lisa. Se salta en los pisos de hito (ya tienen su
## propio brillo) y en los pisos muy angostos de cerca de la cima.
func _add_windows(mi: MeshInstance3D, shrink: float, floor_h: float) -> void:
	if shrink < 1.1:
		return
	if not window_mat:
		window_mat = StandardMaterial3D.new()
		window_mat.albedo_color = Color(0.13, 0.16, 0.2)
		window_mat.metallic = 0.25
		window_mat.roughness = 0.12
		window_mat.emission_enabled = true
		window_mat.emission = Color(0.95, 0.88, 0.62)
		window_mat.emission_energy_multiplier = 0.1

	var half: float = shrink * 0.5
	var win_w: float = min(0.42, shrink * 0.16)
	var win_h: float = floor_h * 0.45
	const COUNT: int = 2

	for side in range(4):
		for c in range(COUNT):
			var win := MeshInstance3D.new()
			var qm := BoxMesh.new()
			qm.size = Vector3(win_w, win_h, 0.03)
			win.mesh = qm
			win.set_surface_override_material(0, window_mat)
			var offset: float = (c - (COUNT - 1) * 0.5) * (shrink / (COUNT + 0.5))
			match side:
				0:
					win.position = Vector3(offset, 0.0, half + 0.02)
				1:
					win.position = Vector3(offset, 0.0, -half - 0.02)
				2:
					win.position = Vector3(half + 0.02, 0.0, offset)
					win.rotation_degrees.y = 90.0
				_:
					win.position = Vector3(-half - 0.02, 0.0, offset)
					win.rotation_degrees.y = 90.0
			mi.add_child(win)


func _rebuild_tower() -> void:
	for m in floor_meshes:
		m.queue_free()
	floor_meshes.clear()

	var band_i: int = _band_for(Game.state.prestiges)
	var band: Dictionary = BUILDING_BANDS[band_i]
	if band_i != drawn_band:
		drawn_band = band_i
		var tint := Color.from_hsv(randf_range(band.hue[0], band.hue[1]), band.sat * 0.5, band.val * 0.75)
		ground_mat.albedo_color = tint
		base_mat.albedo_color = tint.lightened(0.15)

	var floor_h: float = FLOOR_HEIGHT * band.height_mult
	var n: int = Game.state.floors
	drawn_floor_count = n
	current_tower_height = n * floor_h
	var draw_n: int = min(n, MAX_DRAWN_FLOORS)
	var first: int = n - draw_n

	for i in range(first, n):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		var shrink: float = max(band.footprint * 0.45, band.footprint - i * 0.008)
		var is_milestone: bool = (i + 1) % int(Data.CONF.milestone_every) == 0
		box.size = Vector3(shrink, floor_h * (1.3 if is_milestone else 1.0), shrink)
		mi.mesh = box

		var mat := StandardMaterial3D.new()
		var hue: float = lerp(band.hue[0], band.hue[1], fmod(i * 0.07, 1.0))
		mat.albedo_color = Color.from_hsv(hue, band.sat, min(1.0, band.val * (1.1 if is_milestone else 1.0)))
		if is_milestone:
			mat.emission_enabled = true
			mat.emission = Color.from_hsv(hue, band.sat * 0.8, 1.0)
			mat.emission_energy_multiplier = band.glow
		else:
			_add_windows(mi, shrink, floor_h)
		mi.set_surface_override_material(0, mat)

		mi.position = Vector3(0.0, i * floor_h + floor_h * 0.5, 0.0)
		tower_root.add_child(mi)
		floor_meshes.append(mi)

	# Los últimos pisos dibujados "crecen" desde chico en vez de aparecer de
	# golpe (ver _update_growing_meshes) — puro cosmético.
	growing_meshes.clear()
	growing_t = 0.0
	var pop_count: int = min(3, floor_meshes.size())
	for i in range(floor_meshes.size() - pop_count, floor_meshes.size()):
		floor_meshes[i].scale = Vector3(0.2, 0.2, 0.2)
		growing_meshes.append(floor_meshes[i])


func _update_growing_meshes(delta: float) -> void:
	if growing_meshes.is_empty():
		return
	growing_t += delta
	var k: float = clamp(growing_t / GROW_DURATION, 0.0, 1.0)
	for m in growing_meshes:
		if is_instance_valid(m):
			m.scale = Vector3.ONE * lerp(0.2, 1.0, k)
	if k >= 1.0:
		growing_meshes.clear()


## ---------- Derrumbe: explosión de cascotes cuando se termina un piso ----------

## Se llama cada vez que Game.state.floors sube, sea por un golpe que
## justo alcanzó, por la compra manual en el panel, o por el autocomprador
## — no importa la causa, el resultado se VE como una demolición de verdad
## en vez de que el bloque aparezca solo (pedido de Diego).
func _maybe_floor_collapse_fx(old_n: int, new_n: int) -> void:
	if old_n < 0:
		return  # carga inicial de la partida, no es un golpe real
	var delta_n: int = new_n - old_n
	if delta_n <= 0:
		return
	if delta_n > 8:
		# El autocomprador o la carga offline completaron de golpe muchos
		# pisos: no tiene sentido animar un alud de decenas de explosiones,
		# así que solo se festejan los últimos (igual se nota el remate).
		delta_n = 3

	var band: Dictionary = BUILDING_BANDS[_band_for(Game.state.prestiges)]
	var floor_h: float = FLOOR_HEIGHT * band.height_mult
	var start: int = new_n - delta_n
	for i in range(start, new_n):
		_burst_floor(i, floor_h)

	_punch_camera(2.5)
	Audio.play_floor()


## Cascotes físicos reales (RigidBody3D con impulso) que explotan desde la
## posición de un piso recién terminado y se autodestruyen solos después de
## un rato — puramente cosmético, no entran al sistema de recolección
## (debris_pieces)/no dan escombros, son solo la "demolición" que se ve.
func _burst_floor(floor_index: int, floor_h: float) -> void:
	var y: float = floor_index * floor_h + floor_h * 0.5
	for c in range(5):
		var rb := RigidBody3D.new()
		rb.mass = 0.5
		rb.linear_damp = 0.2
		rb.position = Vector3(randf_range(-0.6, 0.6), y, randf_range(-0.6, 0.6))

		var shape := BoxShape3D.new()
		var s: float = randf_range(0.2, 0.42)
		shape.size = Vector3(s, s, s)
		var col := CollisionShape3D.new()
		col.shape = shape
		rb.add_child(col)

		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = shape.size
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.45, 0.4)
		mi.set_surface_override_material(0, mat)
		rb.add_child(mi)

		rb.linear_velocity = Vector3(randf_range(-3.0, 3.0), randf_range(2.0, 5.0), randf_range(-3.0, 3.0))
		rb.angular_velocity = Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))

		tower_root.add_child(rb)
		_schedule_cleanup(rb, 3.0)


func _schedule_cleanup(node: Node, seconds: float) -> void:
	var t: SceneTreeTimer = get_tree().create_timer(seconds)
	t.timeout.connect(func():
		if is_instance_valid(node):
			node.queue_free()
	)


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
	ui_carried = _make_label(top, "🪣 Cargando: 0 / 0")

	# Aviso de "te falta herramienta" — centrado, no en la columna de arriba
	# a la izquierda, porque es una respuesta inmediata al golpe, no un stat.
	ui_locked_hint = Label.new()
	ui_locked_hint.text = ""
	ui_locked_hint.visible = false
	ui_locked_hint.add_theme_font_size_override("font_size", 22)
	ui_locked_hint.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	ui_locked_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	ui_locked_hint.add_theme_constant_override("outline_size", 5)
	ui_locked_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ui_locked_hint.position = Vector2(-220, 90)
	ui_locked_hint.custom_minimum_size = Vector2(440, 0)
	ui_locked_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(ui_locked_hint)

	# El botón de golpear es la única acción rápida que queda acá abajo —
	# comprar minions/pisos/mejoras ahora vive en el panel lateral derecho
	# (ver scripts/ui_panel.gd), para no duplicar controles.
	var click_btn := _make_button("🔨 ¡Demoler!", Vector2(16, -80))
	click_btn.pressed.connect(_demolish_swing)
	root.add_child(click_btn)

	var panel := Control.new()
	panel.set_script(load("res://scripts/ui_panel.gd"))
	layer.add_child(panel)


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

	var building: Dictionary = Data.building_info(Game.state.prestiges)
	ui_building.text = "%s %s" % [building.icon, building.name]

	var cap: float = Game.carry_capacity()
	var full: bool = carried_amount >= cap
	ui_carried.text = "🪣 Cargando: %s / %s%s" % [
		Format.fmt(carried_amount), Format.fmt(cap), "  ¡llevalo a la máquina! 🏭" if full else ""
	]
	ui_carried.add_theme_color_override("font_color", Color(1.0, 0.65, 0.3) if full else Color.WHITE)


## ---------- Señales del motor (reemplazan al toast() de la versión web) ----------

func _on_achievement_unlocked(ach: Dictionary) -> void:
	print("Logro: ", ach.name)
	Audio.play_achievement()


func _on_milestone_reached(index: int) -> void:
	var info: Dictionary = Data.milestone_info(index)
	print("Piso demolido: ", info.name)
	Audio.play_floor()


## Al terminar un edificio, Game.state.prestiges ya quedó incrementado (ver
## do_prestige() en game.gd) — building_info(prestiges - 1) es el que acabás
## de demoler, building_info(prestiges) es el que te asignan ahora.
func _on_prestiged(gain: float) -> void:
	var finished: Dictionary = Data.building_info(Game.state.prestiges - 1)
	var next: Dictionary = Data.building_info(Game.state.prestiges)
	print("💥 Demoliste: ", finished.name, " (+", gain, " planos)")
	print("📋 Próximo contrato: ", next.icon, " ", next.name)
	Audio.play_prestige()


func _on_city_founded(district_name: String, gain: float) -> void:
	print("🏙️ Distrito fundado: ", district_name, " (+", gain, " distritos)")
	Audio.play_city()
