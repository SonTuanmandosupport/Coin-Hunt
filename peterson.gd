extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 12.0
@export var mouse_sensitivity: float = 0.005
@export var zoom_speed: float = 0.5
@export var min_zoom: float = 0.0
@export var max_zoom: float = 12.0

var xform :Transform3D

func _unhandled_input(event: InputEvent) -> void:
	# Khóa chuột
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SHIFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	#Cho phép quay camera bằng chuột theo hướng dọc và hướng ngang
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
	
	#Rotate the player to align the floor
	if is_on_floor():
		align_with_floor($RayCast3D.get_collision_normal())
		global_transform = global_transform.interpolate_with(xform, 0.3) #Thay doi cai transform cua nhan vat bang cach assign no voi xform da bien doi o trong ham align
		#Them interpolate_with de lam muot trong bien doi
	elif not is_on_floor(): #Lam cho khi nhay o mat phang nghieng thi tu dieu chinh ve transform binh thuong
		align_with_floor(Vector3.UP)
		global_transform = global_transform.interpolate_with(xform, 0.3)
	#Update the velocity and move the character
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		#Rotate the MeshInstance make it oriented towards the direction we are moving
		var target_angle := atan2(-direction.x, -direction.z)
		$MeshInstance3D.rotation.y = lerp_angle($MeshInstance3D.rotation.y, target_angle, 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
	#Make camera controller match the position of myself
	$camera_controller.position = lerp($camera_controller.position, position, 0.1)

#My Func
func align_with_floor(floor_normal): #Dung raycast3D de xac dich truc Y cua mat phang tiep xuc
	#xform = global_transform
	#xform.basis.y = floor_normal 
	#xform.basis.x = -xform.basis.z.cross(floor_normal) #Dung phep tich co huong tinh truc X moi
	#xform.basis = xform.basis.orthonormalized() #Dung he truc chuan dieu chinh not truc z
	
	#New method
	var target_y = floor_normal.normalized()
	var target_x = -Vector3.BACK.cross(target_y)
	var target_z = target_x.cross(target_y)
	var target_basis = Basis(target_x, target_y, target_z).orthonormalized()
	xform = Transform3D(target_basis, global_transform.origin)


func _on_fall_zone_body_entered(body: Node3D) -> void:
	get_tree().call_deferred("change_scene_to_file", "res://level_1.tscn") #reset ca man choi sau khi nhan vat roi xuong
