class_name TimeTravel
extends Node2D

# ===========================================================================
#  TIME TRAVEL
#  Plays a run backwards in the dish. While the run goes on, family_tree.gd
#  writes down where every blob was. Afterwards show_at(t) can put the dish
#  back to any moment: dead blobs return, and a baby shrinks back into the
#  parent it copied its color from.
#
#  Nothing is simulated here. Every blob on screen is a stand-in that shows
#  what really happened.
#
#  Some of today's blobs are "tracked". Each one lights up its own ancestor
#  as time goes back, so two of them can end up lighting the same blob.
# ===========================================================================

signal picked(id: int)
signal went_home(id: int, parent: int)     # a tracked line stepped back into a parent

const STEP := 0.1                          # seconds between two notes
const HOME := 0.9                          # how long a baby takes to leave its parent
const MELT := 0.7
const TRAIL := 2.2                         # seconds of glowing trail
const GOLD := Color("ffd45e")
const ICE := Color("7fe6ff")

var people: Dictionary = {}
var now := 0.0                             # when time stopped
var t := 0.0                               # the moment on screen
var on := false
var picking := false
var hints: Array = []                      # blobs worth clicking
var pair: Array = []                       # up to two ids, gold and ice
var everybody := false                     # follow all of today's blobs

var _bodies: Dictionary = {}               # id -> StandIn
var _lab: DriftLab
var _night: TextureRect
var _hot := 0
var _clock := 0.0
var _moved := 0.0
var _font: Font

static func make(owner_lab: DriftLab) -> TimeTravel:
	var n := TimeTravel.new()
	n._lab = owner_lab
	n.z_index = 45
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	n._font = Look.font(900)
	owner_lab.add_child(n)
	return n

# ---------------------------------------------------------------------------
#  WRITING IT DOWN
# ---------------------------------------------------------------------------
# path[0] is the spot where it was born, path[1] the first note after that,
# and from there on one note every STEP seconds.
func write(id: int, b: Node2D) -> void:
	people[id]["path"].append(Vector3(b.global_position.x, b.global_position.y, b.scale.x))

func _note(p: Dictionary, at: float) -> Vector3:
	var path: PackedVector3Array = p["path"]
	if path.size() == 1:
		return path[0]
	var first := (floorf(p["born"] / STEP) + 1.0) * STEP
	if at <= first:
		return path[0].lerp(path[1], clampf(inverse_lerp(p["born"], first, at), 0.0, 1.0))
	var i := 1.0 + (at - first) / STEP
	var k := mini(int(i), path.size() - 1)
	return path[k].lerp(path[mini(k + 1, path.size() - 1)], i - floorf(i))

# ---------------------------------------------------------------------------
#  WHO COMES FROM WHOM
# ---------------------------------------------------------------------------
func alive_at(id: int, at: float) -> bool:
	var p: Dictionary = people[id]
	return p["born"] <= at and (p["died"] < 0.0 or p["died"] > at)

func today() -> Array:
	return people.keys().filter(func(id): return people[id]["died"] < 0.0)

# The blob that carried this one's color at that moment.
func ancestor(id: int, at: float) -> int:
	while people[id]["born"] > at and people[id]["from"] != 0:
		id = people[id]["from"]
	return id

func tracked() -> Array:
	return today() if everybody else pair

# {ancestor: how many of the tracked blobs come from it}
func carriers(at: float) -> Dictionary:
	var out: Dictionary = {}
	for id in tracked():
		var a := ancestor(id, at)
		out[a] = out.get(a, 0) + 1
	return out

# The latest moment when both were still one blob, or -1 if that never happened.
func meeting_time(a: int, b: int) -> float:
	var moments: Array = [now, 0.0]
	for id in [a, b]:
		while id != 0:
			moments.append(people[id]["born"] - 0.001)
			id = people[id]["from"]
	moments.sort()
	moments.reverse()
	for m in moments:
		if m >= -0.001 and ancestor(a, m) == ancestor(b, m):
			return maxf(m, 0.0)
	return -1.0

# ---------------------------------------------------------------------------
#  SHOWING A MOMENT
# ---------------------------------------------------------------------------
func open(at: float) -> void:
	on = true
	now = at
	t = at
	pair = []
	everybody = false
	_dim(true)
	show_at(at)

func close() -> void:
	on = false
	picking = false
	hints = []
	for id in _bodies:
		_bodies[id].queue_free()
	_bodies = {}
	_dim(false)
	queue_redraw()

func show_at(at: float) -> void:
	at = clampf(at, 0.0, now)
	var before := t
	t = at
	var lit := carriers(at)
	var any := not tracked().is_empty()
	for id in people:
		var p: Dictionary = people[id]
		var melting: float = clampf((at - p["died"]) / MELT, 0.0, 1.0) if p["died"] >= 0.0 else 0.0
		var here: bool = p["born"] <= at and melting < 1.0
		if not here:
			if _bodies.has(id):
				_bodies[id].queue_free()
				_bodies.erase(id)
			continue
		if not _bodies.has(id):
			var fresh := StandIn.new()
			fresh.color_trait = p["color"]
			add_child(fresh)
			fresh.view = _lab.lab.add_blob(fresh)
			fresh.view.dress()
			_bodies[id] = fresh
		var body: StandIn = _bodies[id]
		var n := _note(p, at)
		var spot := Vector2(n.x, n.y)
		var size := n.z
		if p["from"] != 0 and at < p["born"] + HOME:
			var out := smoothstep(0.0, 1.0, (at - p["born"]) / HOME)
			var mum := _note(people[p["from"]], at)
			spot = Vector2(mum.x, mum.y).lerp(spot, out)
			size = maxf(_lab.young_scale, size) * lerpf(0.25, 1.0, out)
		var step := spot - body.global_position
		if step.length() > 0.3:
			body.direction = step.normalized()
		body.global_position = spot
		body.size = size * (1.0 - melting)
		body.melt = melting
		body.dull = melting if not any or lit.has(id) else maxf(melting, 0.72)
	_steps_home(before, at)
	_moved = 0.25
	queue_redraw()

func _steps_home(before: float, at: float) -> void:
	if at >= before:
		return
	var said: Dictionary = {}
	for id in tracked():
		var a := ancestor(id, before)
		while people[a]["born"] > at and people[a]["from"] != 0:
			var mum: int = people[a]["from"]
			if not said.has(a):
				said[a] = true
				if _bodies.has(mum):
					_bodies[mum].view.pop(1.2)
				if said.size() <= 4:
					var n := _note(people[mum], people[a]["born"])
					FxBits.burst(self, Vector2(n.x, n.y), "ring", _color_of(id), 46.0)
					went_home.emit(a, mum)
			a = mum

func _color_of(id: int) -> Color:
	if everybody:
		return LabUI.TINTS[people[id]["color"]].lightened(0.35)
	return GOLD if pair.find(id) == 0 else ICE

func spot(id: int) -> Vector2:
	return _bodies[id].global_position if _bodies.has(id) else Vector2.ZERO

func bodies() -> Dictionary:
	return _bodies

# The rest of the lab goes a little dark, so the glowing blobs stand out.
func _dim(yes: bool) -> void:
	if yes and _night == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
		g.colors = PackedColorArray([Color(0.02, 0.05, 0.22, 0.10), Color(0.02, 0.03, 0.16, 0.40), Color(0.0, 0.01, 0.08, 0.86)])
		var pic := GradientTexture2D.new()
		pic.gradient = g
		pic.fill = GradientTexture2D.FILL_RADIAL
		pic.fill_from = Vector2(0.5, 0.5)
		pic.fill_to = Vector2(1.0, 0.86)
		pic.width = 192
		pic.height = 128
		_night = TextureRect.new()
		_night.texture = pic
		_night.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_night.size = _lab.touch_area().size + Vector2(LabPanel.WIDTH, 0)
		_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_night.z_index = -10
		_night.modulate.a = 0.0
		add_child(_night)
	if _night:
		create_tween().set_ignore_time_scale(true).tween_property(_night, "modulate:a", 1.0 if yes else 0.0, 0.6)

# ---------------------------------------------------------------------------
#  MOUSE
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if not on:
		return
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_clock += dt
	_moved -= dt
	for id in _bodies:
		_bodies[id].set_physics_process(_moved > 0.0)      # they only hop while time moves
	_hot = _under_mouse() if picking else 0
	queue_redraw()

func _under_mouse() -> int:
	if get_viewport().gui_get_hovered_control() != null:
		return 0
	var m := get_global_mouse_position()
	var best := 0
	var near := 46.0
	for id in _bodies:
		var d: float = m.distance_to(_bodies[id].global_position)
		if d < near and alive_at(id, t):
			near = d
			best = id
	return best

func _input(e: InputEvent) -> void:
	if on and picking and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var id := _under_mouse()
		if id != 0:
			_bodies[id].view.pop(1.2)
			picked.emit(id)
			get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
#  DRAWING
# ---------------------------------------------------------------------------
func _draw() -> void:
	if not on or not _lab.hud.visible:
		return
	for i in range(pair.size()):
		if not everybody:
			_trail(pair[i], GOLD if i == 0 else ICE)
	for id in hints:
		if _bodies.has(id):
			var k := fposmod(_clock * 0.9, 1.0)
			_ring(id, 1.35 + k * 0.7, Color(GOLD if pair.is_empty() else ICE, 1.0 - k), 3.0)
	if _hot != 0:
		_ring(_hot, 1.4, Color.WHITE, 3.0)
	var lit := carriers(t)
	if everybody:
		for id in lit:
			_ring(id, 1.35, Color(Color.WHITE, 0.9), 3.0)
			_badge(id, lit[id])
	else:
		for i in range(pair.size()):
			_ring(ancestor(pair[i], t), 1.32 + 0.34 * float(i), GOLD if i == 0 else ICE, 4.0)

# A ring lying on the floor of the dish.
func _ring(id: int, wide: float, c: Color, thick: float) -> void:
	if not _bodies.has(id):
		return
	var b: StandIn = _bodies[id]
	var r := maxf(b.view_radius(), 13.0)
	draw_set_transform(b.global_position + Vector2(0, r * 0.32), 0.0, Vector2(1.0, sin(LabView.TILT)))
	draw_arc(Vector2.ZERO, r * wide, 0.0, TAU, 48, Color(c, c.a * 0.25), thick * 2.6, true)
	draw_arc(Vector2.ZERO, r * wide, 0.0, TAU, 48, c, thick, true)
	draw_set_transform(Vector2.ZERO)

# Where the line has just been. In time order, that's what comes next.
func _trail(id: int, c: Color) -> void:
	var last := Vector2.INF
	for i in range(23):
		var at := t + TRAIL * float(i) / 22.0
		if at > now:
			return
		var a := ancestor(id, at)
		var n := _note(people[a], at)
		var p := Vector2(n.x, n.y + 8.0)
		if last != Vector2.INF and last.distance_to(p) < 90.0:
			draw_line(last, p, Color(c, 0.75 * (1.0 - float(i) / 22.0)), 5.0, true)
		last = p

# How many of today's blobs come from this one.
func _badge(id: int, n: int) -> void:
	if not _bodies.has(id) or n < 2:
		return
	var b: StandIn = _bodies[id]
	var at := b.global_position - Vector2(0, b.view_radius() * 1.25 + 14.0)
	var wide := 44.0 + 4.0 * float(n)
	var s := StyleBoxFlat.new()
	s.bg_color = Look.AMBER
	s.set_corner_radius_all(14)
	s.shadow_size = 5
	s.shadow_color = Color(0, 0, 0.05, 0.5)
	draw_style_box(s, Rect2(at - Vector2(wide * 0.5, 15), Vector2(wide, 30)))
	draw_string(_font, at + Vector2(-wide * 0.5, 8), "x%d" % n, HORIZONTAL_ALIGNMENT_CENTER, wide, 21, Color(0.22, 0.11, 0.0))

# ---------------------------------------------------------------------------
# Has everything the 3D view asks a blob for, and does nothing by itself.
class StandIn extends Node2D:
	var color_trait := 0
	var shape_trait := 0
	var eye_count := 1
	var direction := Vector2.ZERO
	var is_dying := false
	var size := 0.1                        # the same scale a real blob has
	var melt := 0.0
	var dull := 0.0
	var view: BlobView
	func view_radius() -> float: return 214.0 * size
	func view_melt() -> float: return melt
	func view_grey() -> float: return dull
