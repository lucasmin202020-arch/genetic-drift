class_name LearnBubble
extends MarginContainer

# A speech bubble with a tail, for the blobs that talk on the Learn pages.

var tail_left: bool = true
var fill: Color = Color("eaf3ff")

static func make(text: String, from_left: bool) -> LearnBubble:
	var b := LearnBubble.new()
	b.tail_left = from_left
	if not from_left:
		b.fill = Color("ffd98a")
	# as wide as the words, up to a limit, then wrap
	var one_line: float = Look.font(750).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	b.custom_minimum_size.x = minf(one_line + 2.0, 540.0) + 66.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_constant_override("margin_left", 36 if from_left else 22)
	b.add_theme_constant_override("margin_right", 22 if from_left else 36)
	b.add_theme_constant_override("margin_top", 13)
	b.add_theme_constant_override("margin_bottom", 14)
	b.add_child(LearnKit.rich(text, 18, Color("0b2350"), 750))
	b.resized.connect(b.queue_redraw)
	return b

func _draw() -> void:
	var edge: float = 14.0
	var box := Rect2(edge if tail_left else 0.0, 0.0, size.x - edge, size.y)
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(20)
	s.corner_detail = 10
	draw_style_box(s, box)
	var y: float = size.y * 0.56
	var x: float = box.position.x + 2.0 if tail_left else box.end.x - 2.0
	var tip: float = 0.0 if tail_left else size.x
	draw_colored_polygon(PackedVector2Array([Vector2(x, y - 11.0), Vector2(tip, y + 9.0), Vector2(x, y + 9.0)]), fill)
