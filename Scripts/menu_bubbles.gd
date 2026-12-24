class_name MenuBubbles
extends Control

# Slow glass bubbles that rise behind the menus.

const COUNT := 22

var _bubbles: Array = []     # {"x", "y", "r", "speed", "phase"}, x and y from 0 to 1
var _time: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(COUNT):
		var r: float = randf_range(2.5, 13.0)
		_bubbles.append({"x": randf(), "y": randf(), "r": r, "speed": 0.008 + r * 0.0016, "phase": randf() * TAU})

func _process(delta: float) -> void:
	_time += delta
	for b in _bubbles:
		b["y"] -= b["speed"] * delta
		if b["y"] < -0.05:
			b["y"] = 1.05
			b["x"] = randf()
	queue_redraw()

func _draw() -> void:
	for b in _bubbles:
		var r: float = b["r"]
		var p := Vector2(b["x"] * size.x + sin(_time * 0.6 + b["phase"]) * 9.0, b["y"] * size.y)
		draw_circle(p, r, Color(0.55, 0.82, 1.0, 0.07))
		draw_arc(p, r, 0.0, TAU, 28, Color(0.75, 0.92, 1.0, 0.26), 1.2, true)
		draw_arc(p, r * 0.66, PI * 1.08, PI * 1.5, 8, Color(1, 1, 1, 0.5), maxf(1.0, r * 0.14), true)
