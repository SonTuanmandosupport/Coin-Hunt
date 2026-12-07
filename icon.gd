extends Sprite3D
var number = 90
var string = "robot"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Hello world")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_pressed("ui_left"):
		rotate_y(-0.05)
	elif Input.is_action_pressed("ui_right"):
		rotate_y(0.05)
	
