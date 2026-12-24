class_name BeadTags
extends Node2D

# ===========================================================================
#  BEAD TAGS
#  X-ray for the dish: shows the two color genes inside every blob.
# ===========================================================================

var lab: DriftLab
var shown := 0.0                  # fades in and out
var on := false
var _art := [load(LearnKit.ART_DIR + "bead-r.webp"), null, load(LearnKit.ART_DIR + "bead-b.webp")]

func _init() -> void:
	z_index = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
	shown = move_toward(shown, 1.0 if on else 0.0, delta / maxf(Engine.time_scale, 0.01) * 4.0)
	queue_redraw()

func _draw() -> void:
	if shown <= 0.0 or not lab.hud.visible:
		return
	for b in lab.blobs:
		if not is_instance_valid(b) or b.is_dying or not b.has_meta("pair"):
			continue
		var r: float = b.view_radius()
		var at: Vector2 = b.global_position + Vector2(0, r * 0.52)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.56))
		draw_circle(Vector2.ZERO, r * 0.74, Color(0.02, 0.07, 0.2, 0.72 * shown), true, -1, true)
		draw_arc(Vector2.ZERO, r * 0.74, 0, TAU, 40, Color(0.85, 0.95, 1.0, 0.85 * shown), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		var pair: Array = b.get_meta("pair")
		var s := r * 0.74
		for k in range(2):
			var p := at + Vector2(-0.33 + 0.66 * k, 0) * r
			draw_texture_rect(_art[pair[k]], Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, shown))
