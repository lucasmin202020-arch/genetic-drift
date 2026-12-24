class_name QuickRuns
extends CanvasLayer

# ===========================================================================
#  QUICK RUNS
#  "Run 20 quickly": twenty whole runs in a few seconds, so a scoreboard can
#  fill up. One dish after another shows who won, and a bar underneath creeps
#  toward the odds.
#
#  race() is the same life as in the dish, without the walking around: blobs
#  grow up for 9 seconds, get old by chance, and while there is room two random
#  grown-ups have a baby that copies one of them. Nothing in it looks at color,
#  except `edge`, which only Drift vs Selection uses.
# ===========================================================================

const HOW_MANY := 20
const STEP := 0.5
const PACE := 0.17                   # seconds between two results

signal closed

var lab: DriftLab
var rows: Array = []                 # [[name, start mix, room, edge], ...]
var lifespan := 32.0
var on_win: Callable                 # (row, color)
var expected: Array = []             # shares, or empty
var _tiles: Array = []               # per row: dishes
var _bars: Array = []
var _lines: Array = []
var _won: Array = []
var _next := 0
var _wait := 0.6
var _more: Button

# One run to the very end. mix is how many of each color it starts with.
static func race(mix: Array, room: int, life: float, edge: Array = [], jitter: float = 0.28) -> int:
	var ages := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var kinds := PackedInt32Array()
	var left: Array = mix.duplicate()
	var live := func(c: int) -> float:
		return life * randf_range(1.0 - jitter, 1.0 + jitter) * (float(edge[c]) if not edge.is_empty() else 1.0)
	for c in range(mix.size()):
		for i in range(int(mix[c])):
			ages.append(0.0)
			ends.append(live.call(c))
			kinds.append(c)
	for tick in range(40000):
		var i := 0
		while i < ages.size():
			ages[i] += STEP
			if ages[i] >= ends[i]:
				left[kinds[i]] -= 1
				var z := ages.size() - 1
				ages[i] = ages[z]
				ends[i] = ends[z]
				kinds[i] = kinds[z]
				ages.resize(z)
				ends.resize(z)
				kinds.resize(z)
				continue
			i += 1
		var here := ages.size()
		if here == 0:
			return -1
		if left[kinds[0]] == here:
			return kinds[0]
		if here >= room:
			continue
		var grown := PackedInt32Array()
		for k in range(here):
			if ages[k] >= DriftLab.GROW_UP:
				grown.append(k)
		if grown.size() < 2:
			continue
		# the more grown-ups there are, the sooner two of them meet
		if randf() < clampf(float(grown.size()) * 0.07, 0.0, 0.95):
			var a := grown[randi() % grown.size()]
			var b := grown[randi() % grown.size()]
			var c: int = kinds[a] if randf() > 0.5 else kinds[b]
			ages.append(0.0)
			ends.append(live.call(c))
			kinds.append(c)
			left[c] += 1
	return -1

static func open(owner_lab: DriftLab, list: Array, life: float, odds: Array, win: Callable) -> QuickRuns:
	var q := QuickRuns.new()
	q.lab = owner_lab
	q.rows = list
	q.lifespan = life
	q.expected = odds
	q.on_win = win
	q.layer = 30
	q.add_to_group("lab_overlay")
	owner_lab.add_child(q)
	return q

func _ready() -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.03, 0.09, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(middle)
	var sheet := PanelContainer.new()
	var s := Look.glass(28, Color(0.03, 0.125, 0.295, 0.98))
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 20
	s.content_margin_bottom = 22
	sheet.add_theme_stylebox_override("panel", s)
	sheet.custom_minimum_size = Vector2(900, 0)
	middle.add_child(sheet)
	var page := LabUI.column(12)
	sheet.add_child(page)
	page.add_child(Look.title("%d quick runs" % HOW_MANY, 38))
	page.add_child(LabUI.wrapped("Same start and same rules every time. Only the walking around is skipped.", 17, Look.TEXT, 700))
	var two := rows.size() > 1
	for r in range(rows.size()):
		_won.append([0, 0, 0])
		if str(rows[r][0]) != "":
			page.add_child(LabUI.heading(str(rows[r][0]), 19))
		var grid := GridContainer.new()
		grid.columns = HOW_MANY if two else HOW_MANY / 2
		grid.add_theme_constant_override("h_separation", 2 if two else 10)
		grid.add_theme_constant_override("v_separation", 0)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tiles: Array = []
		for i in range(HOW_MANY):
			var t := LearnSprite.make("dish-mix", 40 if two else 72)
			t.modulate.a = 0.35
			grid.add_child(t)
			tiles.append(t)
		_tiles.append(tiles)
		page.add_child(grid)
		var bar := LabBar.make(LabUI.TINTS.slice(0, 3), 24)
		if not expected.is_empty():
			page.add_child(_bar_row("Should win", _still(expected)))
			page.add_child(_bar_row("Has won", bar))
		else:
			page.add_child(bar)
		_bars.append(bar)
		var line := LabUI.wrapped(" ", 17, Look.WHITE, 800)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(line)
		_lines.append(line)
	var foot := LabUI.row(12)
	foot.add_child(LabUI.spring())
	_more = LabUI.icon_button("again", "%d more" % HOW_MANY, "", 17, 52)
	_more.pressed.connect(_again)
	foot.add_child(_more)
	var done := Look.button("Back to the results", Vector2(210, 52), 19, true)
	done.pressed.connect(close)
	LabUI.boing(done)
	foot.add_child(done)
	page.add_child(foot)
	_more.disabled = true
	_more.modulate.a = 0.5
	Look.play_in(self, [sheet])

func _bar_row(words: String, bar: LabBar) -> Control:
	var line := LabUI.row(10)
	var l := Look.label(words, 15, Look.DIM, 800)
	l.custom_minimum_size.x = 84
	line.add_child(l)
	line.add_child(bar)
	return line

func _still(shares: Array) -> LabBar:
	var b := LabBar.make(LabUI.TINTS.slice(0, 3), 16)
	b.show_shares(shares, true)
	return b

func _again() -> void:
	for tiles in _tiles:
		for t in tiles:
			t.show_picture("dish-mix")
			t.modulate.a = 0.35
	_next = 0
	_wait = 0.3
	_more.disabled = true
	_more.modulate.a = 0.5

func _process(delta: float) -> void:
	if _next >= HOW_MANY:
		return
	_wait -= delta / maxf(Engine.time_scale, 0.01)
	if _wait > 0.0:
		return
	_wait = PACE
	for r in range(rows.size()):
		var w := -1
		while w < 0:                 # a dish that died out is simply run again
			w = race(rows[r][1], rows[r][2], lifespan, rows[r][3])
		_won[r][w] += 1
		on_win.call(r, w)
		var t: LearnSprite = _tiles[r][_next]
		t.modulate.a = 1.0
		t.show_picture("dish-" + LabView.COLOR_KEYS[w])
		t.poke()
		_bars[r].show_counts(_won[r])
		var n: int = _won[r][0] + _won[r][1] + _won[r][2]
		_lines[r].text = "Out of %d:  red %d,  green %d,  blue %d" % [n, _won[r][0], _won[r][1], _won[r][2]]
	_next += 1
	if _next >= HOW_MANY:
		_more.disabled = false
		_more.modulate.a = 1.0

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	queue_free()
	closed.emit()
