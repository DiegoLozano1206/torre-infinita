extends CharacterBody3D
## player.gd — personaje jugable. Control simple: WASD/flechas para moverse,
## Espacio/Enter para saltar (acción nativa "ui_accept"). Cámara fija tipo
## diorama (no sigue rotación del personaje), movimiento en ejes de mundo.
##
## El cuerpo visible es un placeholder (MeshInstance3D hijo llamado "Body",
## ver main.gd::_setup_player()) — Antigravity: para poner el modelo real
## (Kenney u otro), reemplazá esa malla por una escena/modelo instanciado;
## este controlador no necesita cambiar.

const SPEED: float = 5.0
const JUMP_VELOCITY: float = 6.0
const GRAVITY: float = 18.0
const TURN_SPEED: float = 12.0

@onready var mesh: MeshInstance3D = $Body


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_VELOCITY

	var input_dir: Vector2 = _get_input_dir()
	var direction: Vector3 = Vector3(input_dir.x, 0.0, input_dir.y)

	if direction.length() > 0.01:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), TURN_SPEED * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 4.0 * delta)

	move_and_slide()


## Teclado directo (sin tocar el input map de project.godot): WASD + flechas.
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
	return dir.normalized()
