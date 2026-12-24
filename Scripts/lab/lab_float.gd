class_name LabFloat
extends Node2D

# ===========================================================================
#  LAB FLOAT
#  A picture or a few big letters that pop up in the dish, rise a little and
#  fade: a ghost where a blob died, "-9" where the meteor hit.
# ===========================================================================

static func picture(parent: Node, at: Vector2, art: Texture2D, side: float, rise: float = 54.0, wait: float = 0.0) -> LabFloat:
	var f := LabFloat.new()
	var s := Sprite2D.new()
	s.texture = art
	s.scale = Vector2.ONE * side / art.get_size().x
	f.add_child(s)
	f._go(parent, at, rise, wait)
	return f

static func words(parent: Node, at: Vector2, text: String, size_px: int, color: Color = Look.WHITE, rise: float = 40.0) -> LabFloat:
	var f := LabFloat.new()
	var l := Look.title(text, size_px)
	l.add_theme_color_override("font_color", color)
	l.size = Vector2(400, size_px * 1.4)
	l.position = -l.size * 0.5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_child(l)
	f._go(parent, at, rise, 0.0)
	return f

func _go(parent: Node, at: Vector2, rise: float, wait: float) -> void:
	position = at
	z_index = 60
	scale = Vector2.ZERO
	parent.add_child(self)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(wait + 0.001)
	tw.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "position:y", at.y - rise, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.9)
	tw.tween_callback(queue_free)
