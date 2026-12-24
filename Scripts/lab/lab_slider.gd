class_name LabSlider
extends Control

# ===========================================================================
#  LAB SLIDER
#  A glass groove with a jelly blob for a handle. Drag it, click the groove, or
#  use the arrow keys. With notches it glides to the nearest one on release.
# ===========================================================================

signal changed(value: float)

const KNOB := 34.0
const THICK := 14.0

var low := 0.0
var high := 1.0
var step := 0.0                  # 0 = smooth
var notches := 0                 # little dots along the groove
var value := 0.0: set = set_value
var fill := Look.AMBER_FILL
var knob_art: Texture2D
var _shown := 0.0
var _drag := false
var _squash := 0.0
var _squash_v := 0.0
var _hot := false

static func make(from: float, to: float, start: float, by: float = 1.0, knob: String = "blob-b1") -> LabSlider:
	var s := LabSlider.new()
	s.low = from
	s.high = to
	s.step = by
	s.value = start
	s._shown = start
	s.knob_art = load(LearnKit.ART_DIR + knob + ".webp")
	s.custom_minimum_size = Vector2(120, 38)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_ALL
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return s

func set_value(v: float) -> void:
	var w := clampf(snappedf(v, step) if step > 0.0 else v, low, high)
	if is_equal_approx(w, value):
		return
	value = w
	queue_redraw()

func _ready() -> void:
	mouse_entered.connect(func(): _hot = true)
	mouse_exited.connect(func(): _hot = false)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _x(v: float) -> float:
	return lerpf(KNOB * 0.5, size.x - KNOB * 0.5, inverse_lerp(low, high, v))

func _at(x: float) -> float:
	return lerpf(low, high, clampf(inverse_lerp(KNOB * 0.5, size.x - KNOB * 0.5, x), 0.0, 1.0))

func _pick(v: float) -> void:
	var before := value
	set_value(v)
	if value != before:
		_squash_v -= 3.0
		changed.emit(value)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
		if e.pressed:
			grab_focus()
			_pick(_at(e.position.x))
			_shown = _at(e.position.x)
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_shown = _at(e.position.x)
		_pick(_shown)
		accept_event()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
		var by: float = step if step > 0.0 else (high - low) / 20.0
		_pick(value + (by if e.is_action_pressed("ui_right") else -by))
		accept_event()

func _process(_delta: float) -> void:
	# real time, so the knob feels the same at every sim speed and while paused
	var dt := minf(1.0 / maxf(Engine.get_frames_per_second(), 20.0), 0.05)
	if not _drag:
		_shown = lerpf(_shown, value, 1.0 - exp(-dt * 16.0))
	_squash_v += (-190.0 * _squash - 11.0 * _squash_v) * dt
	_squash += _squash_v * dt
	queue_redraw()

func _draw() -> void:
	var y := size.y * 0.5
	var groove := LabUI.inset(int(THICK * 0.5))
	groove.set_border_width_all(1)
	draw_style_box(groove, Rect2(KNOB * 0.5 - 6, y - THICK * 0.5, size.x - KNOB + 12, THICK))
	var x := _x(_shown)
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(int(THICK * 0.5) - 2)
	draw_style_box(s, Rect2(KNOB * 0.5 - 4, y - THICK * 0.5 + 2, x - KNOB * 0.5 + 6, THICK - 4))
	s = s.duplicate()
	s.bg_color = Color(1, 1, 1, 0.35)
	s.set_corner_radius_all(2)
	draw_style_box(s, Rect2(KNOB * 0.5, y - THICK * 0.5 + 3.5, maxf(0.0, x - KNOB * 0.5 - 8), 2.5))
	for i in range(notches):
		var nx := _x(lerpf(low, high, float(i) / float(notches - 1)))
		draw_circle(Vector2(nx, y), 2.4, Color(1, 1, 1, 0.85) if nx > x else Color(0.35, 0.18, 0, 0.7), true, -1, true)
	var big := KNOB * (1.12 if _hot or _drag else 1.0) * 1.12
	var box := Vector2(big * (1.0 - _squash * 0.8), big * (1.0 + _squash))
	if has_focus():
		draw_circle(Vector2(x, y), big * 0.52, Color(1, 1, 1, 0.55), false, 1.6, true)
	draw_texture_rect(knob_art, Rect2(Vector2(x - box.x * 0.5, y + big * 0.46 - box.y), box), false)
