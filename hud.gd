extends CanvasLayer

func _ready() -> void:
	$CoinsLabel.text = "0"

# Du xu: doi bang nhiem vu thanh "Da du [anh xu] hay ve dich!"
func show_goal_message() -> void:
	if has_node("GoalMsg"): return
	$TextureRect.hide()
	$Label.hide()
	$CoinsLabel.hide()
	$Panel.anchor_right = 0.0
	$Panel.offset_right = 760.0
	var font: Font = $CoinsLabel.get_theme_font("font")
	var col: Color = $CoinsLabel.get_theme_color("font_color")
	var row := HBoxContainer.new()
	row.name = "GoalMsg"
	row.position = Vector2(36, 22)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	row.add_child(_txt("Đã đủ", font, col))
	var coin := $TextureRect.duplicate() as TextureRect # anh xu co san trong HUD
	coin.show()
	coin.custom_minimum_size = Vector2(70, 70)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	row.add_child(_txt("!!  Hãy về đích!", font, col))

func _txt(text: String, font: Font, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 50)
	l.add_theme_color_override("font_color", col)
	return l
