class_name LearnPicture
extends Control

# ===========================================================================
#  LEARN PICTURE
#  A wide Blender picture with words on top. The words are real text, placed
#  by position (0 to 1 across, 0 to 1 down), so they stay sharp and editable.
#
#  Charts draw themselves from left to right the first time they scroll into
#  view. Click to replay. There are two kinds:
#   - lines: one empty Blender picture ("name-empty"), and LearnLines draws the
#     lines on it, so they stay thin and sharp and you can point at one.
#   - columns: "name" and "name-empty", and the full one is wiped on.
#  data_box says where the plotted area sits inside a chart picture. It is
#  written by the Blender script (Graphics/Learn/plot.json).
# ===========================================================================

const WIPE_SECONDS := 2.4

var tall: float = 0.4                     # height as a share of width
var data_box := Rect2(0, 0, 1, 1)
var _clip: Control = null
var _full: TextureRect
var _lines: LearnLines = null
var _pins: Array = []                     # {node, at, align, late}
var _wipe: float = 1.0
var _waiting: bool = false

static func make(picture: String, is_chart: bool) -> LearnPicture:
	var p := LearnPicture.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var has_lines := is_chart and LearnLines.has(picture)
	p._full = p._layer(LearnLines.PLATES.get(picture, picture) + "-empty" if has_lines else picture)
	p.tall = float(p._full.texture.get_height()) / float(p._full.texture.get_width())
	if is_chart:
		p.data_box = LearnKit.plot_box(picture)
		p._wipe = 0.0
		p._waiting = true
	if has_lines:
		p.add_child(p._full)
		p._lines = LearnLines.new()
		p._lines.show_chart(picture)
		p.add_child(p._lines)
	elif is_chart:
		p.add_child(p._layer(picture + "-empty"))
		p._clip = Control.new()
		p._clip.clip_contents = true
		p._clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(p._clip)
		p._clip.add_child(p._full)
	else:
		p.add_child(p._full)
	p.resized.connect(p._place)
	if has_lines:
		p.mouse_exited.connect(func(): p._lines.point_at(Vector2(-999, -999)))
	return p

func _layer(file: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(LearnKit.ART_DIR + file + ".webp")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# Position on the picture. align: 0 left, 0.5 centered, 1 right.
func pin(node: Control, at: Vector2, align: float = 0.5, late: bool = false) -> void:
	add_child(node)
	_pins.append({"node": node, "at": at, "align": align, "late": late})
	if late and _waiting:
		node.modulate.a = 0.0

func words(text: String, at: Vector2, size_px: int = 16, color: Color = Look.WHITE, align: float = 0.5, late: bool = false) -> void:
	var l := Look.label(text, size_px, color, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if align == 0.5 else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_constant_override("line_spacing", -2)
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.05, 0.14, 0.75))
	l.add_theme_constant_override("outline_size", 5)
	pin(l, at, align, late)

# Position on the chart itself: across 0 to 1, value 0 (bottom) to 1 (top).
func on_chart(across: float, value: float) -> Vector2:
	return data_box.position + Vector2(data_box.size.x * across, data_box.size.y * (1.0 - value))

func _place() -> void:
	custom_minimum_size.y = roundf(size.x * tall)
	var box := Vector2(size.x, roundf(size.x * tall))
	for child in get_children():
		if child is TextureRect:
			child.size = box
	_full.size = box
	if _lines:
		_lines.size = box
		_lines.plot = Rect2(data_box.position * box, data_box.size * box)
		_lines.queue_redraw()
	for p in _pins:
		var node: Control = p["node"]
		var want: Vector2 = node.get_combined_minimum_size()
		node.size = want
		node.position = Vector2(p["at"]) * box - want * Vector2(float(p["align"]), 0.5)
	_show_wipe()

func _show_wipe() -> void:
	if _lines:
		_lines.part = _wipe
		_lines.queue_redraw()
	if _clip == null:
		return
	# the picture has a margin on the left, so start the wipe where the data starts
	var from: float = data_box.position.x - 0.02
	var part: float = 1.0 if _wipe >= 1.0 else lerpf(from, data_box.end.x + 0.02, _wipe)
	_clip.size = Vector2(size.x * part, roundf(size.x * tall))

func _set_wipe(v: float) -> void:
	_wipe = v
	_show_wipe()

func _process(_delta: float) -> void:
	if not _waiting or not is_visible_in_tree():
		return
	var middle: float = get_global_rect().get_center().y
	if middle > 0.0 and middle < get_viewport_rect().size.y * 0.92:
		play()

func play() -> void:
	_waiting = false
	_set_wipe(0.0)
	var tw := create_tween()
	for p in _pins:
		if p["late"]:
			p["node"].modulate.a = 0.0
	tw.tween_interval(0.25)
	tw.tween_method(_set_wipe, 0.0, 1.0, WIPE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.set_parallel(true)
	for p in _pins:
		if p["late"]:
			var node: Control = p["node"]
			tw.chain().tween_property(node, "modulate:a", 1.0, 0.18)
			if node is LearnSprite:
				tw.tween_callback(node.poke)

func _gui_input(event: InputEvent) -> void:
	if _lines and event is InputEventMouseMotion:
		_lines.point_at(event.position)
	if (_clip or _lines) and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		play()
