class_name FamilyView
extends Control

# ===========================================================================
#  FAMILY VIEW
#  Draws who got their color from whom. Time runs upward: the founders stand
#  at the bottom and the blobs alive right now at the top.
#
#  `people` is written by family_tree.gd, one Dictionary for each blob:
#    id, color, family (which founder), born, died (-1 while alive),
#    from (the parent whose color it copied, 0 for a founder),
#    other (the other parent)
#
#  The small one in the panel grows live. The big one can be clicked, and can
#  light up a line all the way down to its founder.
# ===========================================================================

signal picked(id: int, top: bool)      # top = the living blob in the top row

const GOLD := Color("ffd45e")
const ICE := Color("7fe6ff")
const DEAD := Color("7f97c4")

var people: Dictionary = {}
var now := 1.0                         # the time at the top edge
var big := false
var grown := 1.0                       # how much of the tree has risen, 0 to 1
var scan := -1.0                       # rewinding: everything later than this is settled
var ways: Array = [[], []]             # the two traced lines, as ids from the top down
var runner: Dictionary = {}            # {from, to, t, way}: the light on its way down
var target := 0                        # the blob that should be clicked next
var aside := 0                         # the parent that did not pass on its color
var hints: Array = []                  # living blobs worth clicking
var meet := 0                          # where the two lines came together

var _x: Dictionary = {}                # id -> 0..1 across
var _leaf: Dictionary = {}             # id -> 0..1 across, for its spot in the top row
var _at_x: Dictionary = {}             # the same two, gliding to their place
var _at_leaf: Dictionary = {}
var _kids: Dictionary = {}
var _slots := 1
var _clock := 0.0
var _hot := 0
var _hot_top := false
var _pics: Array = []
var _font: Font
var _marker: Font
var keep: Dictionary = {}              # ids with somebody alive above them

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for p in LabUI.BLOB_PICS:
		_pics.append(load(LearnKit.ART_DIR + p + ".webp"))
	_font = Look.font(800)
	_marker = load(LabUI.MARKER_FONT)
	mouse_filter = Control.MOUSE_FILTER_STOP if big else Control.MOUSE_FILTER_IGNORE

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

func alive() -> Array:
	return people.keys().filter(func(id): return people[id]["died"] < 0.0)

# How many separate lines the blobs alive now had at time t.
func lines_at(t: float) -> int:
	var seen: Dictionary = {}
	for id in alive():
		for a in line_of(id):
			if people[a]["born"] <= t or people[a]["from"] == 0:
				seen[a] = true
				break
	return seen.size()

func _box() -> Rect2:
	if big:
		return Rect2(58, 74, size.x - 84, size.y - 146)
	return Rect2(8, 16, size.x - 16, size.y - 34)

func _high(t: float) -> float:
	var b := _box()
	return b.end.y - b.size.y * clampf(t / maxf(now, 1.0), 0.0, 1.0)

func spot(id: int) -> Vector2:
	var b := _box()
	return Vector2(b.position.x + b.size.x * _at_x.get(id, 0.5), _high(people[id]["born"]))

func top_spot(id: int) -> Vector2:
	var b := _box()
	return Vector2(b.position.x + b.size.x * _at_leaf.get(id, 0.5), b.position.y - (18.0 if big else 4.0))

func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_clock += dt
	var k := 1.0 - exp(-dt * 7.0)
	for id in _x:
		_at_x[id] = lerpf(_at_x.get(id, _at_x.get(people[id]["from"], _x[id])), _x[id], k)
	for id in _leaf:
		_at_leaf[id] = lerpf(_at_leaf.get(id, _at_x.get(id, _leaf[id])), _leaf[id], k)
	if big:
		_look_under_mouse()
	queue_redraw()

func _look_under_mouse() -> void:
	_hot = 0
	var m := get_local_mouse_position()
	var best := 30.0
	for id in people:
		var tops: Array = [[spot(id), false]]
		if _leaf.has(id) and people[id]["died"] < 0.0:
			tops.append([top_spot(id), true])
		for s in tops:
			var d: float = m.distance_to(s[0])
			if d < best:
				best = d
				_hot = id
				_hot_top = s[1]
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hot != 0 else Control.CURSOR_ARROW

func _gui_input(e: InputEvent) -> void:
	if big and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_look_under_mouse()
		if _hot != 0:
			picked.emit(_hot, _hot_top)
		accept_event()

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

func _tint(id: int) -> Color:
	return LabUI.TINTS[people[id]["color"]]

func _risen(t: float) -> bool:
	return t <= now * grown + 0.01

# 1 = still in the story, 0 = this branch died out and has been swept away.
func _alive_part(id: int) -> float:
	if keep.has(id) or scan < 0.0:
		return 1.0
	return 0.16 if people[id]["born"] > scan else 1.0

func _draw() -> void:
	if big:
		_draw_years()
	var wide := 3.0 if big else 1.8
	for id in people:
		var p: Dictionary = people[id]
		if not _risen(p["born"]):
			continue
		var part := _alive_part(id)
		var c := Color(_tint(id) if keep.has(id) or scan < 0.0 else DEAD, 0.62 * part)
		if scan >= 0.0 and keep.has(id):
			c.a = 1.0 if p["born"] > scan else 0.4
		if p["from"] != 0:
			_glow(_curve(spot(id), spot(p["from"])), c, wide)
		if p["died"] < 0.0 and _leaf.has(id):
			_glow(_curve(top_spot(id), spot(id)), c, wide)
	if aside != 0 and target != 0 and runner.is_empty():
		_draw_aside()
	for w in range(2):
		_draw_way(w)
	for id in people:
		if _risen(people[id]["born"]):
			_draw_blob(id)
	if scan >= 0.0 and scan < now:
		var y := _high(scan)
		draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(ICE, 0.25), 9.0, true)
		draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(ICE, 0.95), 2.4, true)
	if meet != 0:
		var at := spot(meet)
		var r := 32.0 + sin(_clock * 4.0) * 3.0
		draw_arc(at, r, 0, TAU, 48, Color.WHITE, 3.0, true)
		draw_arc(at, r + 6.0, 0, TAU, 48, Color(GOLD, 0.6), 2.0, true)
	if target != 0 and runner.is_empty():
		_pulse(spot(target), GOLD if ways[1].is_empty() else ICE)
	for id in hints:
		_pulse(top_spot(id), GOLD if ways[0].is_empty() else ICE)

func _pulse(at: Vector2, c: Color) -> void:
	var t := fposmod(_clock * 0.9, 1.0)
	draw_arc(at, 24.0 + t * 16.0, 0, TAU, 40, Color(c, 1.0 - t), 3.0, true)
	draw_arc(at, 24.0, 0, TAU, 40, Color(c, 0.9), 2.4, true)

# The parent whose color lost the coin flip.
func _draw_aside() -> void:
	if not people.has(aside):
		return
	var from: Vector2 = spot(ways[1][-1] if not ways[1].is_empty() else ways[0][-1])
	var pts := _curve(from, spot(aside))
	for i in range(0, pts.size() - 1, 2):
		draw_line(pts[i], pts[i + 1], Color(1, 1, 1, 0.55), 2.0, true)

func _draw_way(w: int) -> void:
	var c := GOLD if w == 0 else ICE
	var way: Array = ways[w]
	for i in range(way.size()):
		if i == 0:
			_glow(_curve(top_spot(way[0]), spot(way[0])), c, 4.6)
		else:
			_glow(_curve(spot(way[i - 1]), spot(way[i])), c, 4.6)
	if not runner.is_empty() and runner["way"] == w:
		var pts := _curve(top_spot(runner["from"]) if runner["top"] else spot(runner["from"]), spot(runner["to"]))
		var n := clampi(int(runner["t"] * 16.0), 1, 16)
		_glow(pts.slice(0, n + 1), c, 4.6)
		draw_circle(pts[n], 9.0, Color(c, 0.4), true, -1, true)
		draw_circle(pts[n], 5.0, Color.WHITE, true, -1, true)

func _draw_blob(id: int) -> void:
	var p: Dictionary = people[id]
	var part := _alive_part(id)
	var founder: bool = p["from"] == 0
	var lit: bool = ways[0].has(id) or ways[1].has(id)
	var s := (50.0 if founder else 38.0) if big else (22.0 if founder else 14.0)
	if big and (lit or id == target):
		s *= 1.25
	if big and id == _hot and not _hot_top:
		s *= 1.12
	var shade := Color(1, 1, 1, part)
	if p["died"] >= 0.0 and not keep.has(id):
		shade = Color(0.72, 0.78, 0.9, 0.72 * part)
	var at := spot(id)
	draw_texture_rect(_pics[p["color"]], Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), false, shade)
	if founder and big:
		_number(at + Vector2(0, 40), p["family"], part)
	if p["died"] < 0.0 and _leaf.has(id) and _risen(now):
		var t := top_spot(id)
		var q := (46.0 if big else 18.0) * (1.12 if id == _hot and _hot_top else 1.0)
		q *= 1.0 + sin(_clock * 2.2 + float(id)) * 0.02
		draw_texture_rect(_pics[p["color"]], Rect2(t - Vector2(q, q) * 0.5, Vector2(q, q)), false)

func _number(at: Vector2, n: int, part: float) -> void:
	var tape := Rect2(at - Vector2(14, 11), Vector2(28, 22))
	draw_rect(tape, Color(0.98, 0.95, 0.84, 0.95 * part))
	draw_string(_marker, at + Vector2(-14, 8), str(n), HORIZONTAL_ALIGNMENT_CENTER, 28, 19, Color(0.1, 0.12, 0.2, part))

func _draw_years() -> void:
	var b := _box()
	var step := 15.0 if now < 100.0 else 30.0
	var t := 0.0
	while t < now - step * 0.35:
		var y := _high(t)
		draw_line(Vector2(48, y), Vector2(size.x - 16, y), Color(0.6, 0.78, 1.0, 0.10), 1.5, true)
		draw_string(_font, Vector2(6, y + 5), "Start" if t == 0.0 else LabUI.clock(t), HORIZONTAL_ALIGNMENT_LEFT, 48, 13, Look.DIM)
		t += step
	draw_string(_font, Vector2(6, b.position.y - 12), "Now", HORIZONTAL_ALIGNMENT_LEFT, 48, 15, Look.WHITE)
