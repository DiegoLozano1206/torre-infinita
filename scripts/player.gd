extends CharacterBody3D
## player.gd — personaje jugable en **primera persona** (pedido de Diego,
## igual que Moon Sweepers: ves tus propias manos/herramienta, no tu cuerpo
## desde afuera). Movimiento WASD/flechas relativo a hacia dónde mirás, no
## en ejes de mundo fijos como en la versión diorama anterior.
##
## Mirar alrededor: mantener apretado el botón DERECHO del mouse y arrastrar.
## A propósito no se captura el cursor (Input.MOUSE_MODE_CAPTURED) — el
## panel lateral de ui_panel.gd necesita el cursor libre para click
## izquierdo, y así no hay que pelearse por el modo del mouse entre mirar y
## clickear UI. Espacio/Enter salta ("ui_accept", acción nativa de Godot).
##
## La cámara real vive en $Head/Camera3D (armada por
## main.gd::_setup_player()); este script solo rota el cuerpo (yaw, eje Y)
## y el nodo Head (pitch, eje X) — nunca mueve la Camera3D directamente.

const SPEED: float = 5.0
const JUMP_VELOCITY: float = 6.0
const GRAVITY: float = 18.0
const MOUSE_SENSITIVITY: float = 0.006
const PITCH_LIMIT: float = 1.4  # ~80°, un poco menos de mirar recto arriba/abajo

@onready var head: Node3D = $Head

var pitch: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		pitch = clamp(pitch - event.relative.y * MOUSE_SENSITIVITY, -PITCH_LIMIT, PITCH_LIMIT)
		head.rotation.x = pitch


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_VELOCITY

	var input_dir: Vector2 = _get_input_dir()
	# Adelante/derecha según hacia dónde mira el CUERPO (ya rotado por el
	# mouse-look de arriba), no ejes de mundo fijos — así W siempre avanza
	# hacia donde estás mirando, como en cualquier shooter en 1ra persona.
	var basis: Basis = global_transform.basis
	var move_dir: Vector3 = (-basis.z * -input_dir.y) + (basis.x * input_dir.x)
	move_dir.y = 0.0

	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()
		velocity.x = move_dir.x * SPEED
		velocity.z = move_dir.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 4.0 * delta)

	move_and_slide()


## Teclado directo (sin tocar el input map de project.godot): WASD + flechas.
## y.negativo = adelante (W), igual que la convención ya usada en el resto
## del proyecto antes de este cambio.
func _get_input_dir() -> Vector2:
	var dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	return dir
