class_name LabDish
extends RefCounted

# ===========================================================================
#  LAB DISH
#  One glass dish: its shape for the simulation (where blobs may be, where the
#  walls are) and its Blender picture. Everything here is in sim pixels.
#
#  shape "round"   a petri dish. It looks oval on screen because the camera
#                  looks down at an angle.
#  shape "tray"    a rounded square dish, used when two sit side by side.
# ===========================================================================

const SQUARE := 4.2                       # how square a tray is (2 = an ellipse)
const TRAY_HALF := Vector2(1.97, 3.55)    # matches TR in the Blender script
const ROUND_ART := Vector2(9.4, 7.0)      # picture size for a dish of radius 4
const TRAY_ART := Vector2(5.0, 6.4)
const WALL_THICK := 14.0
const SIDES := 56

var shape := "round"
var center := Vector2.ZERO
var half := Vector2(100, 72)              # half width and half height on screen
var power := 2.0
var scale := 1.0

# --- who lives here ---
var title := ""
var cap := 16
var mix: Array = [0, 0, 0]
var accent := Color("9fd0ff")
var start_counts: Array = [0, 0, 0]
var start_total := 0
var settled := false
var samples: Array = []                   # [{ "t": seconds, "pct": [r, g, b] }]

static func round_dish(at: Vector2, radius: float) -> LabDish:
	var d := LabDish.new()
	d.center = at
	d.half = Vector2(radius, radius * sin(LabView.TILT))
	d.scale = radius / 400.0
	return d

static func tray(at: Vector2, size: float = 1.0) -> LabDish:
	var d := LabDish.new()
	d.shape = "tray"
	d.center = at
	d.half = Vector2(TRAY_HALF.x, TRAY_HALF.y * sin(LabView.TILT)) * 100.0 * size
	d.power = SQUARE
	d.scale = size
	return d

func holds(cap_n: int, start_mix: Array, name_text: String = "", color: Color = Color("9fd0ff")) -> LabDish:
	cap = cap_n
	mix = start_mix
	title = name_text
	accent = color
	return self

# ---------------------------------------------------------------------------
#  SHAPE
# ---------------------------------------------------------------------------
# 1 on the rim, less inside, more outside. margin shrinks the dish first.
func depth(p: Vector2, margin: float = 0.0) -> float:
	var h := (half - Vector2.ONE * margin).max(Vector2.ONE * 4.0)
	var q := (p - center) / h
	return pow(pow(absf(q.x), power) + pow(absf(q.y), power), 1.0 / power)

func has_point(p: Vector2, margin: float = 0.0) -> bool:
	return depth(p, margin) <= 1.0

func clamp_point(p: Vector2, margin: float = 0.0) -> Vector2:
	var d := depth(p, margin)
	return p if d <= 1.0 else center + (p - center) / d

func random_point(margin: float) -> Vector2:
	for i in range(60):
		var p := center + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))
		if has_point(p, margin):
			return p
	return center

# n spots spread evenly over the dish, with a little jitter.
func spots(n: int, margin: float) -> Array:
	var out: Array = []
	var h := half - Vector2.ONE * margin
	var turn := randf() * TAU
	for i in range(n):
		var r := sqrt((float(i) + 0.5) / float(n))
		var a := turn + float(i) * 2.39996
		var p := center + Vector2(cos(a), sin(a)) * r * h
		var step: float = h.y / sqrt(float(n))
		p += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * step * 0.35
		out.append(clamp_point(p, margin))
	return out

func edge(angle: float, off: float = 0.0) -> Vector2:
	var h := half + Vector2.ONE * off
	var c := cos(angle)
	var s := sin(angle)
	var r := pow(pow(absf(c / h.x), power) + pow(absf(s / h.y), power), -1.0 / power)
	return center + Vector2(c, s) * r

func rect() -> Rect2:
	return Rect2(center - half, half * 2.0)

func outline(off: float = 0.0, steps: int = 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		pts.append(edge(TAU * float(i) / float(steps), off))
	return pts

# Invisible glass around the rim. open_side leaves a doorway (1 right, -1 left)
# that reaches `door` pixels above and below the middle.
func build_walls(parent: Node, open_side: int = 0, door: float = 0.0) -> StaticBody2D:
	var body := StaticBody2D.new()
	for i in range(SIDES):
		var a0 := TAU * float(i) / float(SIDES)
		var a1 := TAU * float(i + 1) / float(SIDES)
		var mid := edge((a0 + a1) * 0.5) - center
		if open_side != 0 and signf(mid.x) == float(open_side) and absf(mid.y) < door:
			continue
		var c := CollisionPolygon2D.new()
		c.polygon = PackedVector2Array([edge(a0), edge(a1), edge(a1, WALL_THICK), edge(a0, WALL_THICK)])
		body.add_child(c)
	parent.add_child(body)
	return body

# ---------------------------------------------------------------------------
#  PICTURE
# ---------------------------------------------------------------------------
func show_in(lab: LabView) -> void:
	var art := (ROUND_ART if shape == "round" else TRAY_ART) * 100.0 * scale
	var r := Rect2(center - art * 0.5, art)
	lab.add_picture("%s-back.png" % shape, r, -12.0, -30)
	lab.add_picture("%s-front.png" % shape, r, 14.0, 30)
