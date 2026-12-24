class_name Sight
extends RefCounted

# ===========================================================================
#  SIGHT
#  The "Color-blind colors" switch. Red and green look alike to many people,
#  so with the switch on:
#
#    - every color gets its own shape: red is round, green is a star, blue is
#      a flower. Gold is round too, but much lighter than red.
#    - red gets darker and green gets lighter, so bars and lines differ in
#      brightness and not only in hue.
#
#  The names stay true, so no text has to change. The Sandbox keeps its shapes,
#  because there shape is a trait of its own.
# ===========================================================================

const PLAIN := [Color("ff5a58"), Color("58cf63"), Color("5596ff"), Color("ffc93c")]
const CLEAR := [Color("d8202f"), Color("a6f5cf"), Color("4a86ff"), Color("ffc93c")]
const SHAPES := {"g": "star", "b": "flower"}
const KINDS := [0, 1, 2, 0]                     # per color: round, star, flower, round
# what the pictures are multiplied by
const TONES := {"r": Color(0.80, 0.62, 0.68), "g": Color(1.75, 1.10, 1.60)}

static var _on := -1
static var shapes_are_traits := false           # true in the Sandbox

static func on() -> bool:
	if _on < 0:
		_on = int(Seen.recall("sight", "clear", false))
		_apply()
	return _on == 1

static func set_on(yes: bool) -> void:
	_on = int(yes)
	Seen.keep("sight", "clear", yes)
	_apply()

static func _apply() -> void:
	LabUI.TINTS = (CLEAR if _on == 1 else PLAIN).duplicate()
	LabView.forget_materials()

# The mesh for a blob: 0 round, 1 star, 2 flower.
static func kind(color: int, shape: int) -> int:
	return KINDS[color] if on() and not shapes_are_traits else shape

# "blob-g2" becomes "star-g1" while the switch is on.
static func picture(file: String) -> String:
	if not on() or shapes_are_traits or not file.begins_with("blob-") or file.length() != 7:
		return file
	var c := file[5]
	return "%s-%s%s" % [SHAPES[c], c, "3" if file[6] == "3" else "1"] if SHAPES.has(c) else file

static func tone(file: String) -> Color:
	if not on() or shapes_are_traits:
		return Color.WHITE
	var bits := file.split("-")
	if bits.size() == 2 and bits[0] in ["blob", "star", "flower", "puddle", "dish"]:
		return TONES.get(bits[1].left(1), Color.WHITE) if bits[1] != "mix" else Color.WHITE
	return Color.WHITE

# The switch itself. `after` runs when it has been flipped.
static func switch(after: Callable, high: float = 44.0) -> Button:
	var b := LabUI.icon_button("target", "Color-blind colors: off", "Red and green look alike to many people. This gives every color its own shape and a clearer shade.", 15, high)
	b.icon = load("res://Graphics/Learn/star-g1.webp")
	var say := func(): b.text = "Color-blind colors: %s" % ("on" if on() else "off")
	say.call()
	b.pressed.connect(func():
		set_on(not on())
		say.call()
		after.call())
	return b
