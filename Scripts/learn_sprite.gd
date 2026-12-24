class_name LearnSprite
extends TextureRect

# ===========================================================================
#  LEARN SPRITE
#  One cut-out picture from res://Graphics/Learn/, sitting on its own shadow.
#  Blobs breathe a little. Anything clicked goes boing.
# ===========================================================================

var breathes: bool = false
var _clock: float = 0.0
var _boing: float = 0.0
var _speed: float = 0.0

static func make(picture: String, side: float) -> LearnSprite:
	var s := LearnSprite.new()
	s.texture = load(LearnKit.ART_DIR + picture + ".webp")
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.custom_minimum_size = Vector2(side, side)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_PASS      # keep the wheel scrolling the page
	s.breathes = picture.begins_with("blob") or picture.begins_with("star") or picture.begins_with("flower")
	s._clock = randf() * TAU
	return s

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		poke()

func poke() -> void:
	_speed = -4.2

func _process(delta: float) -> void:
	delta = minf(delta, 0.04)
	_clock += delta * 1.9
	_speed += (-150.0 * _boing - 9.0 * _speed) * delta
	_boing += _speed * delta
	var tall: float = _boing + (0.018 * sin(_clock) if breathes else 0.0)
	pivot_offset = Vector2(size.x * 0.5, size.y * 0.86)
	scale = Vector2(1.0 - tall * 0.7, 1.0 + tall)
