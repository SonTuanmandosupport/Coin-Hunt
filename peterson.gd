extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 12.0
@export var mouse_sensitivity: float = 0.005
@export var zoom_speed: float = 0.5
@export var min_zoom: float = 0.0
@export var max_zoom: float = 12.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SHIFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		$camera_controller.rotate_y(-event.relative.x * mouse_sensitivity)
		$camera_controller/camera_target.rotate_x(-event.relative.y * mouse_sensitivity)
		$camera_controller/camera_target.rotation.x = clamp($camera_controller/camera_target.rotation.x, deg_to_rad(-60), deg_to_rad(60))
		
	# Lăn chuột lên / xuống để tiến sát hoặc lùi xa camera
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			$camera_controller/camera_target/Camera3D.position.z -= zoom_speed
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			$camera_controller/camera_target/Camera3D.position.z += zoom_speed
			
		$camera_controller/camera_target/Camera3D.position.z = clamp($camera_controller/camera_target/Camera3D.position.z, min_zoom, max_zoom)
		
func _physics_process(delta: float) -> void:
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = ($camera_controller.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		var target_angle := atan2(-direction.x, -direction.z)
		$MeshInstance3D.rotation.y = lerp_angle($MeshInstance3D.rotation.y, target_angle, 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
	$camera_controller.position = lerp($camera_controller.position, position, 0.1)
