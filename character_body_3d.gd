extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var run_speed: float = 10.0
@export var jump_force: float = 8.0
@export var gravity: float = 20.0
@export var mouse_sensitivity: float = 0.003
@export var flip_speed: float = 1.5  # controla no Inspector
@export_group("Camera")
@export var camera_height: float = 1.25
@export var camera_distance: float = 6.0
@export var camera_fov: float = 68.0
@export var min_camera_pitch: float = -50.0
@export var max_camera_pitch: float = 35.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var anim: AnimationPlayer = $gobot/AnimationPlayer

var current_anim: String = ""
var jump_count: int = 0
var max_jumps: int = 2
var is_double_jumping: bool = false

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	spring_arm.add_excluded_object(get_rid())
	apply_camera_settings()

func apply_camera_settings() -> void:
	camera_pivot.position = Vector3(0.0, camera_height, 0.0)
	spring_arm.spring_length = camera_distance
	spring_arm.margin = 0.15
	camera.fov = camera_fov

func play_anim(anim_name: String) -> void:
	if current_anim != anim_name:
		current_anim = anim_name
		anim.play(anim_name)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotate_x(-event.relative.y * mouse_sensitivity)
		spring_arm.rotation.x = clamp(
			spring_arm.rotation.x,
			deg_to_rad(min_camera_pitch),
			deg_to_rad(max_camera_pitch)
		)

	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta: float) -> void:
	if is_on_floor():
		jump_count = 0
		is_double_jumping = false

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and jump_count < max_jumps:
		velocity.y = jump_force
		jump_count += 1
		if jump_count == 2:
			is_double_jumping = true
			anim.speed_scale = flip_speed  # usa o valor do Inspector
			anim.play("Flip")
			current_anim = "Flip"
			await anim.animation_finished
			anim.speed_scale = 1.0  # volta ao normal
			is_double_jumping = false
			current_anim = ""

	var is_running: bool = Input.is_action_pressed("run")
	var current_speed: float = run_speed if is_running else walk_speed

	var input := Vector2.ZERO
	input.x = Input.get_axis("move_left", "move_right")
	input.y = Input.get_axis("move_forward", "move_back")

	var direction := Vector3.ZERO
	if input.length() > 0:
		direction = (camera_pivot.global_transform.basis * Vector3(input.x, 0, input.y)).normalized()

	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed

	if direction.length() > 0:
		var target_angle = atan2(direction.x, direction.z)
		$gobot.rotation.y = lerp_angle($gobot.rotation.y, target_angle, 0.15)

	camera_pivot.position = Vector3(0.0, camera_height, 0.0)

	move_and_slide()
	update_animations(direction, is_running)

func update_animations(direction: Vector3, is_running: bool) -> void:
	if is_double_jumping:
		return

	if not is_on_floor():
		if velocity.y > 0:
			play_anim("Jump")
		else:
			play_anim("Fall")
	elif direction.length() > 0:
		if is_running:
			play_anim("Run")
		else:
			play_anim("Walk")
	else:
		play_anim("Idle")
