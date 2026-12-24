extends CharacterBody3D

@export var target: Node3D
@export var fly_speed: float = 4.17 # Peterson chạy 5.0, quỷ vương chậm hơn 1.2 lần
@export var steering_accel: float = 5.0
@export var bob_amplitude: float = 0.15
@export var bob_frequency: float = 2.5
@export var obstacle_climb_speed: float = 5.0
@export var catch_distance: float = 2.2

@onready var enemy_model: Node3D = $EnemyModel

var anim_player: AnimationPlayer
var hover_time: float = 0.0
var climb_timer: float = 0.0
var spawn_transform: Transform3D

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	spawn_transform = global_transform
	if target == null and get_parent():
		target = get_parent().get_node_or_null("Peterson") as Node3D
	anim_player = enemy_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player:
		for n in [&"Idle", &"Run", &"Crawl"]:
			if anim_player.has_animation(n):
				anim_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		if anim_player.has_animation(&"Run"):
			anim_player.play(&"Run")
			anim_player.speed_scale = 0.8

func respawn() -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	climb_timer = 0.0

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	hover_time += delta
	if Global.mode == "game":
		var dist := global_position.distance_to(target.global_position) if target else 999.0
		Global.set_enemy_near(dist < (15.0 if Global.enemy_near else 13.0))
	# Bay sát mặt đất: đích là chân của Peterson
	var goal := target.global_position + Vector3(0.0, -0.5 + 0.3 + sin(hover_time * bob_frequency) * bob_amplitude, 0.0)
	var to_goal := goal - global_position
	var desired := Vector3.ZERO
	if to_goal.length() > 0.05:
		desired = to_goal.normalized() * fly_speed
	if climb_timer > 0.0:
		climb_timer -= delta
		desired.y = maxf(desired.y, obstacle_climb_speed)

	velocity = velocity.lerp(desired, clampf(steering_accel * delta, 0.0, 1.0))
	move_and_slide()

	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col.get_collider() == target:
			_catch()
			return
		if absf(col.get_normal().y) < 0.65:
			climb_timer = 0.4

	# Dự phòng: chạm khi đủ gần
	var d := target.global_position - (global_position + Vector3(0, 2.0, 0))
	if d.length() < catch_distance + 1.0:
		_catch()
		return

	var flat := Vector3(to_goal.x, 0.0, to_goal.z)
	if flat.length_squared() > 0.001:
		enemy_model.global_rotation.y = lerp_angle(enemy_model.global_rotation.y, atan2(-flat.x, -flat.z), 6.0 * delta)

func _catch() -> void:
	if Global.ended:
		return
	Global.sfx("Die")
	Global.lose()
	return
	if target.has_method("respawn"):
		target.respawn()
	respawn()
