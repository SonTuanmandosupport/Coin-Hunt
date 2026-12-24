extends CharacterBody3D

const SPEED = 5.0
const SPRINT_SPEED = 8.0
const CRAWL_SPEED = 2.5
const JUMP_VELOCITY = 12.0
const STAND_HEIGHT = 1.5
const CRAWL_HEIGHT = 0.9

@export var mouse_sensitivity: float = 0.005
@export var zoom_speed: float = 0.5
@export var min_zoom: float = 0.0
@export var max_zoom: float = 12.0

@onready var humanoid: Node3D = $Humanoid
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var camera_controller: Node3D = $camera_controller
@onready var camera_target: Node3D = $camera_controller/camera_target
@onready var camera_3d: Camera3D = $camera_controller/camera_target/Camera3D
@onready var raycast: RayCast3D = $RayCast3D

var anim_player: AnimationPlayer
var current_anim: StringName = &""
var crawl_toggled: bool = false
var xform: Transform3D
var spawn_transform: Transform3D

func respawn() -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	camera_controller.global_position = global_position

func _ready() -> void:
	spawn_transform = global_transform
	$camera_controller.global_position = global_position
	anim_player = humanoid.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player:
		for anim_name in [&"Idle", &"Run", &"Crawl"]:
			if anim_player.has_animation(anim_name):
				anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		if anim_player.has_animation(&"Jump"):
			anim_player.get_animation(&"Jump").loop_mode = Animation.LOOP_NONE
		_play_anim(&"Idle", 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Khóa / mở khóa chuột bằng Tab (Shift dùng để chạy nhanh)
		if event.keycode == KEY_TAB:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		# Bật / tắt chế độ bò bằng phím C (hoặc giữ Ctrl)
		elif event.physical_keycode == KEY_C:
			crawl_toggled = not crawl_toggled

	# Quay camera bằng chuột theo hướng dọc và ngang
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		$camera_controller.rotate_y(-event.relative.x * mouse_sensitivity)
		$camera_controller/camera_target.rotate_x(-event.relative.y * mouse_sensitivity)
		$camera_controller/camera_target.rotation.x = clamp($camera_controller/camera_target.rotation.x, deg_to_rad(-60), deg_to_rad(60))

	# Lăn chuột lên / xuống để thu phóng camera
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			$camera_controller/camera_target/Camera3D.position.z -= zoom_speed
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			$camera_controller/camera_target/Camera3D.position.z += zoom_speed
		$camera_controller/camera_target/Camera3D.position.z = clamp($camera_controller/camera_target/Camera3D.position.z, min_zoom, max_zoom)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		crawl_toggled = false
		velocity.y = JUMP_VELOCITY

	var is_crawling := is_on_floor() and (crawl_toggled or Input.is_physical_key_pressed(KEY_CTRL))
	_update_capsule(is_crawling)

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction: Vector3 = (camera_controller.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Căn chỉnh hướng nhân vật theo mặt phẳng tiếp xúc
	if is_on_floor():
		var floor_normal: Vector3 = raycast.get_collision_normal() if raycast.is_colliding() else get_floor_normal()
		align_with_floor(floor_normal)
		global_transform = global_transform.interpolate_with(xform, 0.3)
	else:
		align_with_floor(Vector3.UP)
		global_transform = global_transform.interpolate_with(xform, 0.3)

	var move_speed := CRAWL_SPEED if is_crawling else (SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else SPEED)
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		var target_angle := atan2(-direction.x, -direction.z)
		humanoid.rotation.y = lerp_angle(humanoid.rotation.y, target_angle, 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	move_and_slide()
	_update_animation(direction, is_crawling)

	$camera_controller.position = lerp($camera_controller.position, position, 0.1)

func _update_capsule(is_crawling: bool) -> void:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule == null:
		return
	var target_h := CRAWL_HEIGHT if is_crawling else STAND_HEIGHT
	if not is_equal_approx(capsule.height, target_h):
		capsule.height = target_h
		collision_shape.position.y = -0.5 + target_h * 0.5

func _update_animation(direction: Vector3, is_crawling: bool) -> void:
	if anim_player == null:
		return
	var moving := direction.length() > 0.05
	if not is_on_floor():
		_play_anim(&"Jump", 1.0)
	elif is_crawling or _on_slope():
		_play_anim(&"Crawl", 1.0 if moving else 0.0)
	elif moving:
		_play_anim(&"Run", 1.0)
	else:
		_play_anim(&"Idle", 1.0)

# Raycast nghiêng so với phương thẳng đứng (dốc) -> chuyển sang animation bò
func _on_slope() -> bool:
	if not raycast.is_colliding():
		return false
	return raycast.get_collision_normal().angle_to(Vector3.UP) > deg_to_rad(10.0)

func _play_anim(anim_name: StringName, speed: float) -> void:
	if anim_player == null or not anim_player.has_animation(anim_name):
		return
	anim_player.speed_scale = speed
	if current_anim != anim_name:
		current_anim = anim_name
		anim_player.play(anim_name, 0.15)

func align_with_floor(floor_normal: Vector3) -> void:
	var target_y := floor_normal.normalized()
	if target_y.length_squared() < 0.001:
		target_y = Vector3.UP
	var target_x := -Vector3.BACK.cross(target_y)
	if target_x.length_squared() < 0.001:
		target_x = Vector3.RIGHT
	var target_z := target_x.cross(target_y)
	var target_basis := Basis(target_x, target_y, target_z).orthonormalized()
	xform = Transform3D(target_basis, global_transform.origin)

func _on_fall_zone_body_entered(body: Node3D) -> void:
	if body == self:
		Global.lose()
