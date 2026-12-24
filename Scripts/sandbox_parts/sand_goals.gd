class_name SandGoals
extends RefCounted

# ===========================================================================
#  SAND GOALS
#  Six optional things to try. Each one ticks itself off the moment it
#  happens. Nothing to win, no score. They stay ticked for next time.
#    do     what has to happen        how    how to make it likely
#    saw    the drift idea you just watched, shown once it is done
# ===========================================================================

const LIST := [
	{"id": "fix", "title": "First takeover", "art": "crown",
		"do": "Get a trait down to one version, like every blob red or every blob one-eyed.",
		"how": "Fastest with a small population limit (World).",
		"saw": "Chance alone can wipe out variety. The winner wasn't better."},
	{"id": "underdog", "title": "The underdog", "art": "blob-g2",
		"do": "See a version drop below 10%, then climb back over 50%.",
		"how": "Needs 10 blobs or more. It's rare, so let it run.",
		"saw": "Luck can carry a version up as easily as down."},
	{"id": "comeback", "title": "Comeback", "art": "snow",
		"do": "Crash from 10 or more blobs to 12 or fewer, then grow back to 40 (or to your limit).",
		"how": "An 80% bottleneck does it in one go (Events).",
		"saw": "The numbers came back. Versions that were lost didn't."},
	{"id": "fullhouse", "title": "Full house", "art": "dish-mix",
		"do": "Keep all 8 versions alive for 2 minutes: 3 colors, 3 shapes, 2 kinds of eyes.",
		"how": "Raise the limit, and spawn a newcomer if one runs low.",
		"saw": "Big populations hold on to variety for longer."},
	{"id": "islands", "title": "Island life", "art": "gate-shut",
		"do": "Fence off two areas that each become one color, with 4 or more blobs, in two different colors.",
		"how": "Draw fences from glass to glass, then wait.",
		"saw": "Groups that can't meet drift apart."},
	{"id": "wipeout", "title": "Wipeout", "art": "meteor",
		"do": "Lose every last blob of a version to one meteor, tornado or flood.",
		"how": "Find a rare version standing close together and aim the meteor.",
		"saw": "One random event can erase a version for good."},
]
const CELL := 20.0

var box                              # the Sandbox
var done: Dictionary = kept()
var picked := ""                     # the goal shown under the button
var regions_old := true
var _low: Array = []
var _comeback := false
var _all_here := 0.0
var _grid := PackedInt32Array()
var _w := 0
var _h := 0
var _page: LabAbout

func new_world() -> void:
	_low = [[false, false, false], [false, false, false], [false, false]]
	_comeback = false
	_all_here = 0.0
	regions_old = true

static func kept() -> Dictionary:
	return Seen.recall("goals", "done", {})

func done_count() -> int:
	return done.size()

static func get_goal(id: String) -> Dictionary:
	for g in LIST:
		if g["id"] == id:
			return g
	return {}

func complete(id: String) -> void:
	if done.has(id):
		return
	done[id] = true
	Seen.keep("goals", "done", done)
	var g := get_goal(id)
	box.announce("Goal done: [b]%s![/b] %s" % [g["title"], g["saw"]], "trophy")
	box.note("Goal done: %s" % g["title"])
	FxBits.burst(box.hud_root(), Vector2(64, 74), "spark", Color("ffe08a"), 90.0)
	FxBits.burst(box.hud_root(), Vector2(64, 74), "glow", Color("ffc85c"), 60.0)
	if picked == id:
		picked = ""

# An event just cut the population. That's the first half of the comeback.
func crashed(before: int, after: int) -> void:
	if before >= 10 and after <= 12 and after > 0 and after < before:
		_comeback = true

func _target() -> int:
	return mini(40, box.max_population)

func check(dt: float) -> void:
	var n: int = box.total
	if n <= 0:
		_all_here = 0.0
		return
	var counts: Array = box.counts
	var all_here := true
	for t in range(3):
		for v in range(counts[t].size()):
			var share := float(counts[t][v]) / float(n)
			all_here = all_here and share > 0.0
			if n >= 10 and share > 0.0 and share < 0.10:
				_low[t][v] = true
			elif n >= 10 and _low[t][v] and share >= 0.5:
				complete("underdog")
	if _comeback and n >= _target():
		_comeback = false
		complete("comeback")
	_all_here = _all_here + dt if all_here else 0.0
	if _all_here >= 120.0:
		complete("fullhouse")
	if not box.walls.is_empty() and not done.has("islands"):
		_check_islands()

# How close the player is, for the goals that build up over time.
func progress(id: String) -> String:
	if done.has(id):
		return ""
	if id == "fullhouse" and _all_here > 0.0:
		return "%s of 2:00" % LabUI.clock(_all_here)
	if id == "comeback" and _comeback:
		return "%d of %d blobs" % [box.total, _target()]
	return ""

func chip_text() -> String:
	if picked == "":
		return ""
	var p := progress(picked)
	return get_goal(picked)["title"] + ("" if p == "" else "\n" + p)

# ---------------------------------------------------------------------------
#  ISLANDS
#  Fills the dish cell by cell to find the areas that fences cut off, then
#  looks for two areas with 4 or more blobs of one color each.
# ---------------------------------------------------------------------------
func _build_regions() -> void:
	var d: LabDish = box.dishes[0]
	var r := d.rect()
	_w = int(ceil(r.size.x / CELL))
	_h = int(ceil(r.size.y / CELL))
	_grid.resize(_w * _h)
	for i in range(_grid.size()):
		var p := r.position + Vector2(i % _w + 0.5, i / _w + 0.5) * CELL
		var blocked: bool = not d.has_point(p, 2.0) or box.walls.any(func(w): return box._to_wall(p, w).distance_to(p) < 13.0)
		_grid[i] = -2 if blocked else -1
	var next := 0
	for start in range(_grid.size()):
		if _grid[start] != -1:
			continue
		var stack: Array = [start]
		_grid[start] = next
		while not stack.is_empty():
			var i: int = stack.pop_back()
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var c := Vector2i(i % _w, i / _w) + step as Vector2i
				if c.x < 0 or c.y < 0 or c.x >= _w or c.y >= _h or _grid[c.y * _w + c.x] != -1:
					continue
				_grid[c.y * _w + c.x] = next
				stack.append(c.y * _w + c.x)
		next += 1
	regions_old = false

func _check_islands() -> void:
	if regions_old:
		_build_regions()
	var corner: Vector2 = box.dishes[0].rect().position
	var per: Dictionary = {}         # area -> how many of each color
	for b in box._alive():
		var c := Vector2i((b.global_position - corner) / CELL)
		if c.x < 0 or c.y < 0 or c.x >= _w or c.y >= _h or _grid[c.y * _w + c.x] < 0:
			continue
		var area := _grid[c.y * _w + c.x]
		if not per.has(area):
			per[area] = [0, 0, 0]
		per[area][b.color_trait] += 1
	var pure: Dictionary = {}
	for n in per.values():
		if n[0] + n[1] + n[2] >= 4 and n.count(0) == 2:
			pure[n.find(n.max())] = true
	if pure.size() >= 2:
		complete("islands")

# ---------------------------------------------------------------------------
#  THE PAGE
# ---------------------------------------------------------------------------
func open_page() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	for g in LIST:
		grid.add_child(_card(g))
	var top := LearnKit.rich("You can't win or lose in here. Each of these ticks itself off when it happens.", 16)
	_page = LabAbout.open_pages(box, "Six things to try", [["", "", [top, grid]]])

func _card(g: Dictionary) -> Control:
	var id: String = g["id"]
	var ok := done.has(id)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var s := Look.glass(18, Color(0.05, 0.19, 0.42, 0.75))
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 15
	s.content_margin_right = 15
	s.content_margin_top = 7
	s.content_margin_bottom = 11
	if ok or picked == id:
		s.border_color = Look.AMBER
		s.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", s)
	var col := LabUI.column(4)
	card.add_child(col)
	var top := LabUI.row(8)
	top.add_child(LearnSprite.make(g["art"], 42))
	var name_text := LabUI.heading(g["title"], 19)
	name_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(name_text)
	if ok:
		top.add_child(LabUI.picture("check", 34))
	col.add_child(top)
	col.add_child(LabUI.wrapped(g["do"], 14, Look.WHITE, 700))
	var p := progress(id)
	var small: String = g["saw"] if ok else ("So far: " + p if p != "" else str(g["how"]))
	col.add_child(LabUI.wrapped(small, 13, Look.AMBER if ok or p != "" else Look.DIM, 750))
	col.add_child(LabUI.spring())
	if not ok:
		var b := Look.button("Trying this one" if picked == id else "Try this one", Vector2(0, 34), 14)
		LabUI.boing(b)
		b.pressed.connect(func():
			picked = "" if picked == id else id
			box._chip_line.text = chip_text()
			_page.close())
		col.add_child(b)
	return card
