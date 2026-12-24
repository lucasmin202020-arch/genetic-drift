class_name LabTape
extends Control

# A torn strip of masking tape with marker writing on it. Used to name dishes.

const ART := "res://Graphics/Lab/tape.png"

var text := "": set = _set_text
var size_px := 19
var tilt := 0.0
var ink := Color("23304d")
var _font: Font = load(LabUI.MARKER_FONT)

static func make(words: String, at: Vector2, px: int = 19, lean: float = -0.03) -> LabTape:
	var t := LabTape.new()
	t.size_px = px
	t.tilt = lean
	t.position = at
	t.text = words
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _set_text(v: String) -> void:
	text = v
	queue_redraw()

func _draw() -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var strip := Vector2(w + size_px * 2.2, size_px * 1.75)
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
	var tex: Texture2D = load(ART)
	draw_texture_rect(tex, Rect2(-strip * Vector2(0.5, 0.5) - Vector2(4, 4), strip + Vector2(8, 8)), false)
	draw_string(_font, Vector2(-w * 0.5, size_px * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, ink)
