class_name LabBar
extends Control

# ===========================================================================
#  LAB BAR
#  A glass tube filled with jelly. parts are shares from 0 to 1, so one part is
#  a live bar and three parts are a whole population in one strip.
#  The jelly springs to its new length and sloshes a little.
# ===========================================================================

var parts: Array = [0.0]
var colors: Array = [Color.WHITE]
var _now: Array = [0.0]
var _vel: Array = [0.0]
var _groove := LabUI.inset(8)

static func make(tints: Array, high: float) -> LabBar:
	var b := LabBar.new()
	b.colors = tints
	b.parts = []
	b._now = []
	b._vel = []
	for t in tints:
		b.parts.append(0.0)
		b._now.append(0.0)
		b._vel.append(0.0)
	b.custom_minimum_size = Vector2(40, high)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b._groove.set_corner_radius_all(int(high * 0.5))
	return b

func show_shares(shares: Array, at_once: bool = false) -> void:
	parts = shares.duplicate()
	if at_once:
		_now = shares.duplicate()

func show_counts(counts: Array, at_once: bool = false) -> void:
	var total := 0.0
	for c in counts:
		total += float(c)
	var out: Array = []
	for c in counts:
		out.append(float(c) / total if total > 0.0 else 0.0)
	show_shares(out, at_once)

func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(1.0 / maxf(Engine.get_frames_per_second(), 20.0), 0.05)
	var moving := false
	for i in range(parts.size()):
		_vel[i] += ((float(parts[i]) - _now[i]) * 130.0 - _vel[i] * 14.0) * dt
		_now[i] += _vel[i] * dt
		if absf(_vel[i]) > 0.001 or absf(float(parts[i]) - _now[i]) > 0.0008:
			moving = true
	if moving:
		queue_redraw()

func _draw() -> void:
	draw_style_box(_groove, Rect2(Vector2.ZERO, size))
	var pad := 2.0
	var w := size.x - pad * 2.0
	var h := size.y - pad * 2.0
	var x := pad
	var last := -1
	for i in range(_now.size()):
		if w * _now[i] > 0.8:
			last = i
	var first := true
	for i in range(_now.size()):
		var seg: float = clampf(w * _now[i], 0.0, pad + w - x)
		if seg <= 0.8:
			continue
		var r := int(h * 0.5)
		var s := StyleBoxFlat.new()
		var c: Color = colors[i]
		s.bg_color = c.darkened(0.10)
		s.corner_radius_top_left = r if first else 0
		s.corner_radius_bottom_left = r if first else 0
		s.corner_radius_top_right = r if i == last else 0
		s.corner_radius_bottom_right = r if i == last else 0
		draw_style_box(s, Rect2(x, pad, seg, h))
		s = s.duplicate()
		s.bg_color = c.lightened(0.16)
		draw_style_box(s, Rect2(x, pad, seg, h * 0.62))
		var shine: float = seg - (float(r) if first else 2.0) - (float(r) if i == last else 2.0)
		if shine > 2.0:
			draw_rect(Rect2(x + (float(r) if first else 2.0), pad + h * 0.16, shine, maxf(1.0, h * 0.14)), Color(1, 1, 1, 0.55))
		x += seg
		first = false
