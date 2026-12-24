class_name FamilyView
extends Control

# ===========================================================================
#  FAMILY VIEW
#  Draws who got their color from whom. Time runs upward: the founders stand
#  at the bottom and the blobs alive right now at the top.
#
#  `people` is written by family_tree.gd, one Dictionary for each blob:
#    id, color, family (which founder), born, died (-1 while alive),
#    from (the parent whose color it copied, 0 for a founder)
#
#  It grows live in the panel, follows along when time goes back, and shows
#  the finished tree on the results page.
# ===========================================================================

const GOLD := Color("ffd45e")
const ICE := Color("7fe6ff")
const DEAD := Color("7f97c4")

var people: Dictionary = {}
var now := 1.0                         # the time at the top edge
var big := false                       # with numbers and times, for the results page
var scan := -1.0                       # the moment on screen while time goes back
var ways: Array = []                   # up to two traced lines, as ids from the top down

var _x: Dictionary = {}                # id -> 0..1 across
var _leaf: Dictionary = {}             # id -> 0..1 across, for its spot in the top row
var _at_x: Dictionary = {}             # the same two, gliding to their place
var _at_leaf: Dictionary = {}
var _kids: Dictionary = {}
var _slots := 1
var _pics: Array = []
var _font: Font
var _marker: Font
var keep: Dictionary = {}              # ids with somebody alive above them

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for p in LabUI.BLOB_PICS:
		_pics.append(LearnKit.art(p))
	_font = Look.font(800)
	_marker = load(LabUI.MARKER_FONT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# ---------------------------------------------------------------------------
#  WHERE EVERYBODY GOES
# ---------------------------------------------------------------------------
# Every branch tip gets its own column. A parent stands in the middle of its
# branches, so lines never cross.
func arrange() -> void:
	_kids = {}
	var roots: Array = []
	for id in people:
		var p: Dictionary = people[id]
		if p["from"] == 0:
			roots.append(id)
		else:
			if not _kids.has(p["from"]):
				_kids[p["from"]] = []
			_kids[p["from"]].append(id)
	_x = {}
	_leaf = {}
	_slots = 0
	for id in roots:
		_place(id)
	for id in _x:
		_x[id] = (_x[id] + 0.5) / float(_slots)
	for id in _leaf:
		_leaf[id] = (_leaf[id] + 0.5) / float(_slots)
	keep = {}
	for id in people:
		if people[id]["died"] < 0.0:
			for a in line_of(id):
				keep[a] = true

func _place(id: int) -> float:
	var spots: Array = []
	for k in _kids.get(id, []):
		spots.append(_place(k))
	if people[id]["died"] < 0.0:
		_leaf[id] = float(_slots)
		spots.append(float(_slots))
		_slots += 1
	elif spots.is_empty():
		spots.append(float(_slots))
		_slots += 1
	var sum := 0.0
	for s in spots:
		sum += s
	_x[id] = sum / float(spots.size())
	return _x[id]

# A blob, the parent it got its color from, and so on down to a founder.
func line_of(id: int) -> Array:
	var out: Array = []
	while id != 0 and people.has(id):
		out.append(id)
		id = people[id]["from"]
	return out

func _box() -> Rect2:
	if big:
		return Rect2(52, 40, size.x - 70, size.y - 86)
	return Rect2(8, 16, size.x - 16, size.y - 34)

func _high(t: float) -> float:
	var b := _box()
	return b.end.y - b.size.y * clampf(t / maxf(now, 1.0), 0.0, 1.0)

func spot(id: int) -> Vector2:
	var b := _box()
	return Vector2(b.position.x + b.size.x * _at_x.get(id, 0.5), _high(people[id]["born"]))

func top_spot(id: int) -> Vector2:
	var b := _box()
	return Vector2(b.position.x + b.size.x * _at_leaf.get(id, 0.5), b.position.y - (10.0 if big else 4.0))

func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	var k := 1.0 - exp(-dt * 7.0)
	for id in _x:
		_at_x[id] = lerpf(_at_x.get(id, _at_x.get(people[id]["from"], _x[id])), _x[id], k)
	for id in _leaf:
		_at_leaf[id] = lerpf(_at_leaf.get(id, _at_x.get(id, _leaf[id])), _leaf[id], k)
	queue_redraw()

# ---------------------------------------------------------------------------
#  DRAWING
# ---------------------------------------------------------------------------
static func _curve(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var mid := lerpf(a.y, b.y, 0.5)
	for i in range(17):
		pts.append(a.bezier_interpolate(Vector2(a.x, mid), Vector2(b.x, mid), b, float(i) / 16.0))
	return pts

func _glow(pts: PackedVector2Array, c: Color, wide: float) -> void:
	draw_polyline(pts, Color(c, c.a * 0.16), wide * 4.4, true)
	draw_polyline(pts, Color(c, c.a * 0.30), wide * 2.4, true)
	draw_polyline(pts, c.lightened(0.15), wide, true)

# 1 = still in the story, less = this branch died out and time has gone past it.
func _alive_part(id: int) -> float:
	return 0.20 if scan >= 0.0 and not keep.has(id) and people[id]["born"] > scan else 1.0

func _draw() -> void:
	if big:
		_draw_years()
	var wide := 2.6 if big else 1.8
	for id in people:
		var p: Dictionary = people[id]
		var c: Color = LabUI.TINTS[p["color"]] if keep.has(id) or scan < 0.0 else DEAD
		c.a = 0.62 * _alive_part(id)
		if scan >= 0.0 and keep.has(id):
			c.a = 1.0 if p["born"] > scan else 0.4
		if p["from"] != 0:
			_glow(_curve(spot(id), spot(p["from"])), c, wide)
		if p["died"] < 0.0 and _leaf.has(id):
			_glow(_curve(top_spot(id), spot(id)), c, wide)
	for w in range(ways.size()):
		_draw_way(ways[w], GOLD if w == 0 else ICE)
	for id in people:
		_draw_blob(id)
	if scan >= 0.0 and scan <= now and not big:
		var y := _high(scan)
		draw_line(Vector2(6, y), Vector2(size.x - 6, y), Color(ICE, 0.25), 8.0, true)
		draw_line(Vector2(6, y), Vector2(size.x - 6, y), Color(ICE, 0.95), 2.2, true)

# A traced line, lit as far back as time has gone.
func _draw_way(way: Array, c: Color) -> void:
	for i in range(way.size()):
		if i > 0 and scan >= 0.0 and people[way[i - 1]]["born"] < scan:
			return
		_glow(_curve(top_spot(way[0]) if i == 0 else spot(way[i - 1]), spot(way[i])), c, 3.4)

func _draw_blob(id: int) -> void:
	var p: Dictionary = people[id]
	var part := _alive_part(id)
	var founder: bool = p["from"] == 0
	var s := (36.0 if founder else 24.0) if big else (22.0 if founder else 14.0)
	var shade := Color(1, 1, 1, part)
	if p["died"] >= 0.0 and not keep.has(id):
		shade = Color(0.72, 0.78, 0.9, 0.72 * part)
	var at := spot(id)
	draw_texture_rect(_pics[p["color"]], Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), false, shade)
	if founder and big:
		var tape := at + Vector2(0, 28)
		draw_rect(Rect2(tape - Vector2(11, 9), Vector2(22, 18)), Color(0.98, 0.95, 0.84, 0.95 * part))
		draw_string(_marker, tape + Vector2(-11, 6), str(p["family"]), HORIZONTAL_ALIGNMENT_CENTER, 22, 15, Color(0.1, 0.12, 0.2, part))
	if p["died"] < 0.0 and _leaf.has(id):
		var q := 32.0 if big else 18.0
		draw_texture_rect(_pics[p["color"]], Rect2(top_spot(id) - Vector2(q, q) * 0.5, Vector2(q, q)), false)

func _draw_years() -> void:
	var step := 15.0 if now < 100.0 else 60.0
	var t := 0.0
	while t < now - step * 0.35:
		var y := _high(t)
		draw_line(Vector2(46, y), Vector2(size.x - 8, y), Color(0.6, 0.78, 1.0, 0.10), 1.5, true)
		draw_string(_font, Vector2(4, y + 5), "Start" if t == 0.0 else LabUI.clock(t), HORIZONTAL_ALIGNMENT_LEFT, 48, 13, Look.DIM)
		t += step
	draw_string(_font, Vector2(4, _box().position.y - 5), "Now", HORIZONTAL_ALIGNMENT_LEFT, 48, 14, Look.WHITE)
