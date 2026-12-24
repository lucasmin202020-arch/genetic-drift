class_name LabProp
extends MeshInstance3D

# ===========================================================================
#  LAB PROP
#  One Blender picture standing in the 3D lab: a flask, a gate post, a meteor.
#  Move it with `at` (the bench spot under it) and `lift` (height above it).
#  Give it several frames and it can play them, like scissors that snip.
# ===========================================================================

var file := ""
var size := 1.0
var at := Vector2.ZERO: set = _set_at
var lift := 0.0: set = _set_lift       # in sim pixels
var priority := 5
var fade := 1.0: set = _set_fade
var turn := 0.0: set = _set_turn       # tilt on screen, in radians
var squash := 0.0: set = _set_squash
var poke_frames: Array = []            # frames to flick through when clicked
var on_poke: Callable
var clickable := true
var flip := false                     # mirrored, left to right
var _up := 0.0
var _v := 0.0
var _springy := false
static var _art: Dictionary = {}       # kept, so flicking through frames never waits for the disk

func _ready() -> void:
	mesh = QuadMesh.new()
	material_override = LabView._shader("picture")
	material_override.render_priority = priority
	show_file(file)
	fade = fade

func show_file(f: String) -> void:
	file = f
	var d: Array = LabView.prop_info(f)
	(mesh as QuadMesh).size = Vector2(d[0], d[1]) * size
	_up = d[2] * size
	if not _art.has(f):
		_art[f] = load(LabView.ART + "prop-%s.png" % f)
	material_override.set_shader_parameter("art", _art[f])
	_place()

func _set_at(v: Vector2) -> void:
	at = v
	_place()

func _set_lift(v: float) -> void:
	lift = v
	_place()

func _set_turn(v: float) -> void:
	turn = v
	_place()

func _set_squash(v: float) -> void:
	squash = v
	_place()

func _set_fade(v: float) -> void:
	fade = v
	if material_override:
		material_override.set_shader_parameter("fade", v)

func _place() -> void:
	if mesh == null:
		return
	var face := Basis(Vector3.RIGHT, -LabView.TILT)
	var stretch := Vector3((1.0 - squash * 0.7) * (-1.0 if flip else 1.0), 1.0 + squash, 1.0)
	# grow and tilt from the foot, not from the middle
	var foot := LabView.floor_point(at) + face.y * lift * LabView.PX
	var spin := Basis(Vector3.BACK, -turn)
	basis = face * spin * Basis.from_scale(stretch)
	position = foot + face * (spin * Vector3(0, _up * stretch.y, 0))

# Is the picture itself (not its empty corners) under this screen point?
func covers(p: Vector2) -> bool:
	var d: Array = LabView.prop_info(file)
	var box := Vector2(d[0], d[1]) * size * 100.0 * 0.62
	var c := at - Vector2(0, _up * 100.0 + lift)
	return Rect2(c - box * 0.5, box).has_point(p)

# What each thing does when clicked: [bits, color, how high up they start]
const ACTS := {
	"flask": ["bubble", "d9b3ff", 70.0], "tube": ["bubble", "b9ff8a", 6.0],
	"microscope": ["glow", "fff2c0", 34.0], "glove": ["dust", "bfe0ff", 20.0],
}

func poke() -> void:
	_v -= 3.6
	if ACTS.has(file):
		var a: Array = ACTS[file]
		FxBits.burst(get_tree().current_scene, at - Vector2(0, a[2] * size), a[0], Color(a[1]), 46.0 * size)
	_springy = true
	if on_poke.is_valid():
		on_poke.call()
	if not poke_frames.is_empty():
		var tw := create_tween().set_ignore_time_scale(true)
		for f in poke_frames:
			tw.tween_callback(show_file.bind(f))
			tw.tween_interval(0.07)

func _process(delta: float) -> void:
	if not _springy:
		return
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.04)
	_v += (-170.0 * squash - 7.0 * _v) * dt
	squash += _v * dt
	if absf(_v) < 0.01 and absf(squash) < 0.002:
		_springy = false
		squash = 0.0
