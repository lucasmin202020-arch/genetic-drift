class_name BlobView
extends RefCounted

# ===========================================================================
#  BLOB VIEW
#  The jelly body of one simulated blob. Everything springy lives here and is
#  only for show: it never pushes back on the simulation.
#  Each frame step() works out how the blob looks and packs it into three rows
#  of numbers (body, eyes, shadow). LabView hands those to the graphics card.
# ===========================================================================

const STIFF := 150.0          # how fast the jelly snaps back
const DAMP := 7.0             # how quickly the wobble dies out
const LOOK_AHEAD := 0.34

var blob: Node2D
var color := 0
var kind := 0
var eyes := 1
var showing := false
var body_data := PackedFloat32Array()
var eye_data := PackedFloat32Array()
var shade_data := PackedFloat32Array()

var _cu := 0.3
var _frame := 1.6
var _push := Vector2.RIGHT    # direction of the last bump, on screen
var _squash := 0.0            # squash along _push
var _squash_v := 0.0
var _tall := 0.0              # stretch upward
var _tall_v := 0.0
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _wave := 0.0
var _clock := randf() * 10.0
var _look := Vector2.ZERO
var _look_to := Vector2.ZERO
var _look_timer := 0.0
var _blink := 0.0
var _blink_wait := randf_range(0.5, 5.0)
var _glow := 0.0
var _tint := randf_range(0.93, 1.07)
var lift := 0.0               # raised off the floor (pipettes, tornadoes), in 3D units
var offset := Vector2.ZERO    # drawn this far from where it really is, in sim pixels
var grow := 1.0
var burn := 0.0
var crown := false            # wears a little gold crown
var crown_drop := 0.0         # 1 = the crown is still falling, 0 = it's on
var crown_data := PackedFloat32Array()
var asleep := false           # eyes shut

# Reads the blob's traits and puts on the matching mesh, skin and eyes.
func dress() -> void:
	color = blob.color_trait
	kind = Sight.kind(color, blob.shape_trait)
	eyes = blob.eye_count
	var d := LabView.info(color, kind)
	_cu = d["cu"]
	_frame = d["frame"]

# Boing. dir points the way the blob got pushed, strength is about 0 to 1.
func bump(dir: Vector2, strength: float = 1.0) -> void:
	if dir.length() > 0.01:
		_push = dir.normalized()
	_squash_v -= 3.1 * strength
	_tall_v += 1.7 * strength
	_lean_v += Vector2(dir.x, dir.y) * 1.5 * strength
	_wave = minf(_wave + 0.05 * strength, 0.09)
	_look_to = -dir * 0.5
	_look_timer = 0.5

func pop(strength: float = 1.0) -> void:
	_tall_v += 3.6 * strength
	_glow = maxf(_glow, 0.55 * strength)
	_wave = minf(_wave + 0.05, 0.09)

static func _row(basis: Basis, at: Vector3, a: Color, b: Color) -> PackedFloat32Array:
	return PackedFloat32Array([
		basis.x.x, basis.y.x, basis.z.x, at.x,
		basis.x.y, basis.y.y, basis.z.y, at.y,
		basis.x.z, basis.y.z, basis.z.z, at.z,
		a.r, a.g, a.b, a.a, b.r, b.g, b.b, b.a])

# False once the blob itself is gone.
func step(dt: float) -> bool:
	if blob == null or not is_instance_valid(blob) or blob.is_queued_for_deletion():
		return false
	var frozen: bool = not blob.is_physics_processing() or not blob.can_process()
	_springs(dt)
	_eyes(dt, frozen)
	var r: float = blob.view_radius() * LabView.PX * grow
	showing = r > 0.0005 and blob.visible
	if not showing:
		return true
	var at := LabView.floor_point(blob.global_position + offset + Vector2(0, _cu * blob.view_radius()))
	at.y += lift
	var walk := 0.0
	if not frozen and not blob.is_dying:
		_clock += dt
		# a little scoot: up and forward, then settle
		walk = maxf(0.0, sin(_clock * 6.0)) * 0.055
	var melt: float = blob.view_melt()
	var grey: float = clampf(blob.view_grey(), 0.0, 1.0)
	var turn := _push.angle() * 2.0
	var tall := _tall + sin(_clock * 2.4) * 0.018 + walk - melt * 0.75 - _squash * 0.35
	var bend := Color(cos(turn) * _squash, sin(turn) * _squash, tall, _wave)
	var tip: Vector2 = _lean + blob.direction * (0.0 if frozen or blob.is_dying else 0.07 + walk * 0.8)
	var wide := r * (1.0 + melt * 0.35)
	var size := Basis(Vector3(wide, 0, 0), Vector3(0, r, 0), Vector3(0, 0, wide))
	var packed := float(int(round(grey * 31.0)) * 32 + int(round(clampf(burn, 0.0, 1.0) * 31.0)))
	body_data = _row(size, at, bend, Color(tip.x, tip.y, packed, _tint + _glow))
	var shut := clampf(maxf(_blink, 1.0 if asleep else 0.0) + melt + burn, 0.0, 0.98)
	bend.a = shut + 2.0 * round(maxf(grey, burn) * 15.0)
	eye_data = _row(size, at, bend, Color(tip.x, tip.y, _look.x, -_look.y))
	# the shadow is a picture of the floor, centered where the blob's middle is on screen
	var face := Basis(Vector3.RIGHT, -LabView.TILT)
	var s := r * _frame * (1.0 - minf(lift * 0.25, 0.6))
	var under := at + face.y * (_cu * r) - Vector3(0, lift, 0) - face.z * 6.0
	shade_data = _row(face.scaled_local(Vector3(s, s, s)), under, Color(0, 0, 0, clampf(1.0 - grey * 0.8 - lift * 0.3, 0.0, 1.0)), Color.WHITE)
	if crown:
		crown_drop = move_toward(crown_drop, 0.0, dt * 1.9)
		var c := r * 0.62
		var top := at + face.y * (r * (1.18 + tall * 1.1 - _cu * 0.4)) + face.x * (tip.x * r * 0.8) + face.z * 0.6 + face.y * crown_drop * crown_drop * 2.4
		crown_data = _row(face.rotated(face.z, -tip.x * 0.8).scaled_local(Vector3(c, c, c)), top, Color(0, 0, 0, 1.0 - grey), Color.WHITE)
	return true

func _springs(dt: float) -> void:
	_squash_v += (-STIFF * _squash - DAMP * _squash_v) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.27, 0.27)
	_tall_v += (-STIFF * 0.8 * _tall - DAMP * _tall_v) * dt
	_tall = clampf(_tall + _tall_v * dt, -0.32, 0.36)
	_lean_v += (-STIFF * 0.55 * _lean - DAMP * 0.8 * _lean_v) * dt
	_lean = (_lean + _lean_v * dt).limit_length(0.5)
	_wave = move_toward(_wave, 0.004, dt * 0.09)
	_glow = move_toward(_glow, 0.0, dt * 1.1)

func _eyes(dt: float, frozen: bool) -> void:
	_look_timer -= dt
	if _look_timer <= 0.0:
		_look_timer = randf_range(0.7, 2.6)
		_look_to = blob.direction * LOOK_AHEAD if randf() < 0.7 else Vector2(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3))
	if frozen:
		_look_to = Vector2.ZERO
	_look = _look.lerp(_look_to, 1.0 - exp(-dt * 9.0))
	_blink_wait -= dt
	if _blink_wait < 0.0:
		_blink = clampf(1.0 - absf(_blink_wait + 0.09) / 0.09, 0.0, 1.0)
		if _blink_wait < -0.18:
			_blink = 0.0
			_blink_wait = randf_range(1.8, 6.0) if randf() > 0.15 else 0.12
