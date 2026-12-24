class_name ProgressDots
extends Control

# ===========================================================================
#  PROGRESS DOTS
#  One bead per lesson or event. Finished ones are filled green. In a course,
#  the next one has a yellow ring.
# ===========================================================================

const R := 9.0
const STEP := 25.0

var done: Array = []             # true or false, in order
var ring := false                # mark the next one

static func make(list: Array, in_order: bool) -> ProgressDots:
	var p := ProgressDots.new()
	p.ring = in_order
	p.done = list.map(func(e): return Seen.is_done(e["scene"]))
	p.custom_minimum_size = Vector2(STEP * p.done.size(), 26)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _draw() -> void:
	var next := done.find(false) if ring else -1
	var y := size.y * 0.5
	draw_line(Vector2(STEP * 0.5, y), Vector2(STEP * (done.size() - 0.5), y), Color(0.62, 0.80, 1.0, 0.28), 3.0, true)
	for i in range(done.size()):
		var at := Vector2(STEP * (i + 0.5), y)
		draw_circle(at, R + 1.5, Color(0.01, 0.07, 0.2), true, -1, true)
		if done[i]:
			draw_circle(at, R, Color("46b95a"), true, -1, true)
			draw_circle(at + Vector2(-2.5, -3.2), 3.0, Color(1, 1, 1, 0.55), true, -1, true)
		else:
			draw_circle(at, R, Color(0.10, 0.27, 0.52), true, -1, true)
			draw_arc(at, R, 0, TAU, 28, Look.AMBER if i == next else Color(0.62, 0.80, 1.0, 0.35), 2.5 if i == next else 1.5, true)
