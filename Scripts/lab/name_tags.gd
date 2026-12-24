class_name NameTags
extends Node2D

# ===========================================================================
#  NAME TAGS
#  A strip of tape with the family number on every blob in the dish.
# ===========================================================================

var lab: Node                    # has tagged(): [{id, family, at, r}, ...]
var _font: Font

func _init() -> void:
	z_index = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load(LabUI.MARKER_FONT)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not lab.hud.visible:
		return
	for tag in lab.tagged():
		var r: float = tag["r"]
		var side := clampf(r * 0.5, 10.0, 18.0)
		draw_set_transform(tag["at"] + Vector2(0, r * 0.60), sin(float(tag["id"]) * 2.1) * 0.10)
		draw_rect(Rect2(-side * 0.72, -side * 0.60, side * 1.44, side * 1.2), Color(0.98, 0.95, 0.84, 0.94))
		draw_string(_font, Vector2(-side, side * 0.42), str(tag["family"]), HORIZONTAL_ALIGNMENT_CENTER, side * 2.0, int(side * 1.12), Color(0.1, 0.12, 0.2))
	draw_set_transform(Vector2.ZERO)
