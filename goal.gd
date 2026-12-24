extends RigidBody3D
# Khoi dich: dung yen giua vuon keo bong. Cham vao khi du xu -> thang.

const SIZE_SCALE := 2.2

func _ready() -> void:
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	$MeshInstance3D.scale *= SIZE_SCALE
	var shape := ($CollisionShape3D as CollisionShape3D)
	shape.shape = shape.shape.duplicate()
	(shape.shape as BoxShape3D).size *= SIZE_SCALE
	# Vung cam ung: Peterson dung duoi/cham vao khoi deu tinh
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 5.0, 4.0)
	cs.shape = box
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_touch)

func _process(delta: float) -> void:
	$MeshInstance3D.rotate_y(delta)

func _on_touch(body: Node3D) -> void:
	if body.name == "Peterson" and Global.coins >= Global.NUMS_COIN_TO_WIN:
		Global.win()
