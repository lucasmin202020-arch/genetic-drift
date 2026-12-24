class_name LabFlood
extends Node3D

# ===========================================================================
#  LAB FLOOD
#  Water rising in a dish: a gloved hand squirts it in from a wash bottle and
#  it spreads from one side. Only the picture. The lab decides who drowns.
# ===========================================================================

const NOZZLE := Vector2(-115, -121)       # from the hand's spot to the tip of the bottle
const SIZE := 0.92

# side: 0 left, 1 right, 2 top, 3 bottom. Where the stream lands, and which
# way the hand reaches in.
const FROM := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
const LANDS := [Vector2(178, 214), Vector2(672, 176), Vector2(560, 128), Vector2(560, 578)]

var _water: MeshInstance3D
var _mat: ShaderMaterial
var _hand: LabProp
var _pour: Pour
var _lands := Vector2.ZERO

static func make(lab: LabView, dish: LabDish, side: int) -> LabFlood:
	var f := LabFlood.new()
	lab.add_child(f)
	f._mat = LabView._shader("water")
	f._mat.set_shader_parameter("from", FROM[side])
	f._mat.render_priority = 8
	var square := PlaneMesh.new()
	square.size = Vector2(2, 2)
	f._water = MeshInstance3D.new()
	f._water.mesh = square
	f._water.material_override = f._mat
	f._water.position = LabView.floor_point(dish.center)
	f._water.scale = Vector3(dish.half.x * LabView.PX, 1.0, dish.half.x * LabView.PX)
	f.add_child(f._water)

	f._lands = LANDS[side]
	var flip: bool = side == 0
	f._hand = LabProp.new()
	f._hand.file = "bottle"
	f._hand.size = SIZE
	f._hand.flip = flip
	f._hand.clickable = false
	f._hand.priority = 40
	var tip := NOZZLE * SIZE * (Vector2(-1, 1) if flip else Vector2.ONE)
	var spot: Vector2 = f._lands + Vector2(-34 if flip else 34, -62) - tip
	f._hand.at = spot + Vector2(-260 if flip else 260, 60)
	f.add_child(f._hand)
	f._hand.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(f._hand, "at", spot, 0.45)
	f._pour = Pour.new()
	f._pour.ends = f._lands
	f._pour.starts = spot + tip
	f._pour.z_index = 45
	lab.get_parent().add_child(f._pour)
	return f

# level: how much of the dish is under water, 0 to 1
func show_level(level: float, pouring: bool) -> void:
	_mat.set_shader_parameter("level", level)
	_water.position.y = 0.05 + minf(level, 0.35) * 0.9
	_hand.squash = -0.05 - 0.05 * sin(Time.get_ticks_msec() * 0.02) if pouring else 0.0
	_pour.on = pouring

# The hand goes home once it has squeezed the bottle empty.
func put_away() -> void:
	var flip := _hand.flip
	var tw := _hand.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(_hand, "at", _hand.at + Vector2(-300 if flip else 300, 70), 0.6)

func hide_all(on: bool) -> void:
	visible = not on
	_pour.visible = not on

func remove() -> void:
	_pour.queue_free()
	queue_free()

# The stream itself: an arc of water with splashes where it lands.
class Pour extends Node2D:
	var starts := Vector2.ZERO
	var ends := Vector2.ZERO
	var on := false
	var _t := 0.0
	var _drop := 0.0
	func _process(delta: float) -> void:
		_t += delta / maxf(Engine.time_scale, 0.01)
		_drop -= delta / maxf(Engine.time_scale, 0.01)
		if on and _t > 0.45 and _drop < 0.0:
			_drop = 0.16
			FxBits.burst(self, ends + Vector2(randf_range(-10, 10), randf_range(-6, 6)), "drop", Color("9fdcff"), 40.0)
			FxBits.burst(self, ends, "ring", Color("e6f7ff"), 30.0)
		queue_redraw()
	func _draw() -> void:
		if not on or _t < 0.45:
			return
		var mid := Vector2(lerpf(starts.x, ends.x, 0.75), starts.y - 10.0)
		var pts := PackedVector2Array()
		for i in range(17):
			var k := float(i) / 16.0
			var p := starts.lerp(mid, k).lerp(mid.lerp(ends, k), k)
			pts.append(p + Vector2(sin(_t * 30.0 - i * 1.1) * 1.3 * k, 0))
		draw_polyline(pts, Color(0.16, 0.55, 0.98, 0.85), 10.0, true)
		draw_polyline(pts, Color(0.62, 0.88, 1.0, 0.95), 5.5, true)
		draw_polyline(pts, Color(1, 1, 1, 0.9), 1.8, true)
