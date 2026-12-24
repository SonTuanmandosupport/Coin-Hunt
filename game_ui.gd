extends CanvasLayer
# Menu bat dau / Game Over / YOU WIN (CanvasLayer). Dung truc tiep 2 model Blender (humanoid, enemy).

const HUMANOID := "res://Assets/Models/humanoid.glb"
const ENEMY := "res://Assets/Models/enemy.glb"
const LEVEL := "res://level_1.tscn"

var overlay: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	Global.ended = false
	Global.coins = 0
	Global.set_mode("menu")
	Global.game_over.connect(_show_end.bind(false))
	Global.game_won.connect(_show_end.bind(true))
	_show_start()

func _new_overlay(color: Color) -> VBoxContainer:
	if overlay: overlay.queue_free()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var bg := ColorRect.new()
	bg.color = color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	overlay.add_child(box)
	box.offset_top = 8
	box.offset_bottom = -12
	box.clip_contents = true
	return box

func _label(text: String, size: int, color: Color, outline: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", 12)
	return l

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(cb)
	return b

func _model_view(path: String, anim: StringName, flip: bool) -> SubViewportContainer:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(200, 160)
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	c.add_child(vp)
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.rotation.y = PI + (0.5 if flip else -0.5) # quay mat ve phia camera
	vp.add_child(model)
	var cam := Camera3D.new()
	cam.fov = 40
	vp.add_child(cam)
	cam.position = Vector3(0, 1.9, 7.5)
	cam.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 20, 0)
	light.light_energy = 1.6
	vp.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(anim):
		ap.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
		ap.play(anim)
	return c

func _show_start() -> void:
	var box := _new_overlay(Color(0.1, 0.02, 0.35))
	box.add_child(_label("3D COINHUNT", 80, Color(0.75, 0.35, 0.95), Color(1, 0.9, 0.2)))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	row.add_child(_model_view(HUMANOID, &"Run", false))
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 30)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	mid.add_child(_label("Thu thập %d xu để thắng!\nTránh Quỷ Vương và đừng rơi xuống vực." % Global.NUMS_COIN_TO_WIN, 28, Color.WHITE, Color.BLACK))
	var play := _button("PLAY", _start_game)
	mid.add_child(play)
	row.add_child(_model_view(ENEMY, &"Idle", true))
	play.grab_focus()

func _start_game() -> void:
	overlay.queue_free()
	overlay = null
	get_tree().paused = false
	Global.set_mode("game")


func _show_end(won: bool) -> void:
	var box := _new_overlay(Color(0.3, 0.8, 0.6, 1.0) if won else Color(0.25, 0.0, 0.03, 1.0))
	if won:
		box.add_child(_label("YOU WIN !", 80, Color(0.1, 1, 0.6), Color.WHITE))
	else:
		box.add_child(_label("GAME OVER", 80, Color(0.9, 0.15, 0.2), Color(0.15, 0.2, 0.7)))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	row.add_child(_model_view(HUMANOID, &"Idle" if won else &"Crawl", false))
	if not won:
		row.add_child(_model_view(ENEMY, &"Run", true))
	box.add_child(_label("Xu: %d / %d" % [Global.coins, Global.NUMS_COIN_TO_WIN], 30, Color.WHITE, Color.BLACK))
	var again := _button("CHOI LAI", _restart)
	box.add_child(again)
	box.add_child(_button("MAIN MENU", _restart))
	again.grab_focus()

func _restart() -> void:
	get_tree().paused = false
	Global.coins = 0
	Global.ended = false
	get_tree().reload_current_scene() # tai lai level -> hien lai menu
