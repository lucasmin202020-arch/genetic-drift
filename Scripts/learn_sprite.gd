class_name LearnSprite
extends TextureRect

# ===========================================================================
#  LEARN SPRITE
#  One cut-out picture from res://Graphics/Learn/, sitting on its own shadow.
#  Blobs breathe a little. Anything clicked goes boing and does one small thing
#  of its own: the bulb lights up, the coin flips, the wheel spins.
#
#  ACTS says what each picture does: [move, bits, color of the bits]
#    move   "" boing only, flip, spin, sway, shake, hop, dash
#    bits   any kind from fx_bits.gd, or ""
# ===========================================================================

const ACTS := {
	"bulb": ["", "glow", "ffd873"], "coin": ["flip", "spark", "ffe58a"],
	"crown": ["hop", "spark", "ffe58a"], "trophy": ["hop", "spark", "ffe58a"],
	"magnifier": ["sway", "spark", "d8f2ff"], "question": ["sway", "", ""],
	"meteor": ["shake", "ember", "ff9a3d"], "rocket": ["hop", "ember", "ff9a3d"],
	"twister": ["sway", "dust", "cfe3ff"], "swirl": ["spin", "dust", "bfe6ff"],
	"wave": ["sway", "drop", "7fd0ff"], "hourglass": ["spin", "", ""],
	"wheel": ["sway", "spark", "ffe58a"], "hat": ["hop", "spark", "ffffff"],
	"dropper": ["", "drop", "7fd0ff"], "bag": ["shake", "drop", "7fb2ff"],
	"boat": ["sway", "drop", "9bdcff"], "bricks": ["shake", "dust", "e8c9a8"],
	"gate-open": ["", "spark", "ffd873"], "gate-shut": ["shake", "dust", "cfe3ff"],
	"cheetah": ["dash", "dash", "ffffff"], "puma": ["dash", "dash", "ffffff"], "snail": ["", "ring", "bfe6ff"],
	"seal": ["hop", "drop", "9bdcff"], "lizard": ["dash", "dust", "e8c9a8"],
	"bull": ["shake", "dust", "e8c9a8"], "tiger": ["dash", "dust", "ffffff"],
	"fly": ["hop", "dash", "ffffff"], "tree": ["sway", "drop", "7fe08a"],
	"detective": ["sway", "spark", "d8f2ff"], "xray": ["", "glow", "8fe3ff"],
	"bead-r": ["hop", "spark", "ff9a90"], "bead-b": ["hop", "spark", "9cc6ff"],
	"peek-rr": ["", "drop", "ff6a66"], "peek-rb": ["", "drop", "ff6a66"], "peek-bb": ["", "drop", "6aa8ff"],
}
const JELLY := {"r": "ff6a66", "g": "6fe07a", "b": "6aa8ff", "y": "ffd257"}

var breathes: bool = false
var exact := false                 # keep this very shape, whatever the color-blind switch says
var _tone := Color.WHITE
var act: Array = ["", "", ""]
var _clock: float = 0.0
var _boing: float = 0.0
var _speed: float = 0.0
var _move: float = 1.0              # 0 to 1 through the current move
var _light: float = 0.0
var _home := Vector2.INF

static func make(picture: String, side: float, exactly: bool = false) -> LearnSprite:
	var s := LearnSprite.new()
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.custom_minimum_size = Vector2(side, side)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_PASS      # keep the wheel scrolling the page
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s._clock = randf() * TAU
	s.exact = exactly
	s.show_picture(picture)
	return s

func show_picture(picture: String) -> void:
	texture = load(LearnKit.ART_DIR + picture + ".webp") if exact else LearnKit.art(picture)
	_tone = Sight.tone(picture)
	self_modulate = _tone
	breathes = picture.begins_with("blob") or picture.begins_with("star") or picture.begins_with("flower")
	act = ACTS.get(picture, ["", "", ""])
	if breathes:
		act = ["", "drop", JELLY[picture.split("-")[1][0]]]
	elif picture.begins_with("puddle") or picture.begins_with("dish"):
		act = ["", "ring", JELLY.get(picture.split("-")[1][0], "bfe6ff")]

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		poke()
		perform()

func poke() -> void:
	_speed = -4.2

# The picture's own little trick.
func perform() -> void:
	if act[0] != "" and _move >= 1.0:
		_move = 0.0
		_home = position
	if act[1] != "":
		var side: float = minf(size.x, size.y)
		var low: bool = act[1] == "ring"
		FxBits.burst(self, size * Vector2(0.5, 0.7 if low else 0.5), act[1], Color(act[2]), side * 0.42, act[1] in ["glow", "dash", "ring"])
		if act[1] == "glow":
			_light = 1.0

func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.04)
	_clock += delta * 1.9
	_speed += (-150.0 * _boing - 9.0 * _speed) * delta
	_boing += _speed * delta
	var tall: float = _boing + (0.018 * sin(_clock) if breathes else 0.0)
	var wide: float = 1.0 - tall * 0.7
	pivot_offset = Vector2(size.x * 0.5, size.y * 0.86)
	if _light > 0.0:
		_light = maxf(0.0, _light - delta / 1.6)
		var l: float = smoothstep(0.0, 0.7, _light)
		self_modulate = _tone * Color(1.0 + 0.55 * l, 1.0 + 0.42 * l, 1.0 + 0.12 * l)
	if _move < 1.0:
		wide *= _run_move(delta)
	scale = Vector2(wide, 1.0 + tall)

# Returns how much to squeeze the width, for the coin's flip.
func _run_move(delta: float) -> float:
	_move = minf(1.0, _move + delta / 0.8)
	var t := _move
	var fall := 1.0 - t
	var hop := sin(t * PI)
	var squeeze := 1.0
	var shift := Vector2.ZERO
	match str(act[0]):
		"flip":
			pivot_offset = size * 0.5
			squeeze = cos(t * TAU * 2.0)
			shift.y = -size.y * 0.22 * hop
		"spin":
			pivot_offset = size * 0.5
			rotation = TAU * (1.0 - fall * fall * fall)
		"sway":
			rotation = sin(t * TAU * 2.0) * 0.20 * fall
		"shake":
			shift.x = sin(t * TAU * 6.0) * size.x * 0.045 * fall
		"hop":
			shift.y = -size.y * 0.20 * absf(sin(t * TAU)) * fall
			rotation = sin(t * TAU * 2.0) * 0.07 * fall
		"dash":
			shift.x = size.x * 0.22 * sin(t * PI) * (1.0 if t < 0.5 else 0.9)
	if _home != Vector2.INF:
		position = _home + shift
	if t >= 1.0:
		rotation = 0.0
		position = _home
	return squeeze
