class_name NameTags
extends Node2D

# ===========================================================================
#  NAME TAGS
#  A strip of tape with the family number on every blob in the dish.
# ===========================================================================

var lab: DriftLab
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
	for b in lab.blobs:
		if not is_instance_valid(b) or b.is_dying or not b.has_meta("family"):
			continue
		var r: float = b.view_radius()
		var side := clampf(r * 0.5, 10.0, 18.0)
		var at: Vector2 = b.global_position + Vector2(0, r * 0.60)
		draw_set_transform(at, sin(float(b.get_meta("id")) * 2.1) * 0.10)
		draw_rect(Rect2(-side * 0.72, -side * 0.60, side * 1.44, side * 1.2), Color(0.98, 0.95, 0.84, 0.94))
		draw_string(_font, Vector2(-side, side * 0.42), str(b.get_meta("family")), HORIZONTAL_ALIGNMENT_CENTER, side * 2.0, int(side * 1.12), Color(0.1, 0.12, 0.2))
	draw_set_transform(Vector2.ZERO)
