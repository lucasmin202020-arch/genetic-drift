class_name GeneBench
extends CanvasLayer

# ===========================================================================
#  GENE BENCH
#  The hands-on half of Hidden Genes, before the dish starts. Four small jobs:
#    1  look inside three blobs
#    2  make a blue baby from two red parents, bead by bead
#    3  let chance pick the beads and count what comes out
#    4  find out which red blob hides a blue bead, by its babies
#  A pair is two color numbers: 0 = red, 2 = blue. Red shows if there is one.
# ===========================================================================

signal finished

const RED := 0
const BLUE := 2
const NAMES := ["Look inside", "Make a baby", "Let luck pick", "Find the hidden one"]
const MIDDLE := Vector2(500, 170)          # of the stage, which is 1000 x 340

var _title: Label
var _words: RichTextLabel
var _stage: Control
var _next: Button
var _dots: HBoxContainer
var _at := 0
var _seen: Dictionary = {}
var _picked: Array = [-1, -1]
var _busy := false
var _tally: Array = [0, 0]                 # red and blue babies in job 3
var _pairs: Array = []                     # job 4: the three red blobs
var _kids: Array = [[], [], []]

static func looks(pair: Array) -> int:
	return RED if pair.has(RED) else BLUE

static func closed(pair: Array) -> String:
	return "blob-r1" if looks(pair) == RED else "blob-b1"

static func opened(pair: Array) -> String:
	return ["peek-rr", "peek-rb", "peek-bb"][pair.count(BLUE)]

static func open_for(host: Node) -> GeneBench:
	var b := GeneBench.new()
	b.layer = 22
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(b)
	return b

func _ready() -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Look.add_backdrop(root)
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + str(side), 24)
	root.add_child(frame)
	var page := LabUI.column(8)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(page)
	_title = Look.title("", 46)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_title)
	_words = LearnKit.rich("", 20)
	_words.custom_minimum_size = Vector2(0, 86)
	page.add_child(_words)
	var hold := CenterContainer.new()
	page.add_child(hold)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(1000, 340)
	hold.add_child(_stage)
	var foot := LabUI.row(14)
	var skip := LabUI.icon_button("play", "Skip to the dish", "Go straight to the lab", 15, 46)
	skip.pressed.connect(_done)
	foot.add_child(skip)
	foot.add_child(LabUI.spring())
	_dots = LabUI.row(8)
	foot.add_child(_dots)
	foot.add_child(LabUI.spring())
	_next = Look.button("Next", Vector2(190, 52), 20, true)
	_next.pressed.connect(_go_on)
	LabUI.boing(_next)
	foot.add_child(_next)
	page.add_child(foot)
	show_job(0)

func _say(text: String) -> void:
	_words.text = "[center]%s[/center]" % LearnKit._fill(text, 30)

func _go_on() -> void:
	if _at >= 3:
		_done()
	else:
		show_job(_at + 1)

func _done() -> void:
	finished.emit()
	queue_free()

func show_job(i: int) -> void:
	_at = i
	_busy = false
	_picked = [-1, -1]
	_title.text = NAMES[i]
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()
	for c in _dots.get_children():
		c.queue_free()
	for k in range(4):
		var d := Panel.new()
		d.custom_minimum_size = Vector2(34 if k == i else 14, 10)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(5)
		s.bg_color = Look.AMBER if k <= i else Color(0.6, 0.78, 1.0, 0.3)
		d.add_theme_stylebox_override("panel", s)
		_dots.add_child(d)
	_next.text = "Start the dish" if i == 3 else "Next"
	_ready_next(false)
	[_look_inside, _make_baby, _let_luck, _find_hidden][i].call()

func _ready_next(on: bool) -> void:
	_next.disabled = not on
	_next.modulate.a = 1.0 if on else 0.35
	if on:
		_next.grab_focus()

# ---------------------------------------------------------------------------
#  PIECES
# ---------------------------------------------------------------------------
func _put(picture: String, at: Vector2, side: float) -> LearnSprite:
	var s := LearnSprite.make(picture, side)
	s.size = Vector2(side, side)
	s.position = at - s.size * 0.5
	_stage.add_child(s)
	return s

func _write(text: String, at: Vector2, size_px: int, color: Color = Look.WHITE) -> Label:
	var l := Look.label(text, size_px, color, 850)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(300, size_px * 1.5)
	l.position = at - l.size * 0.5
	_stage.add_child(l)
	return l

func _on_click(s: LearnSprite, what: Callable) -> void:
	s.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			what.call())

func _fly(s: Control, to: Vector2, seconds: float) -> Tween:
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(s, "position", to - s.size * 0.5, seconds)
	return tw

func _pop_in(s: Control, wait: float = 0.0) -> void:
	s.pivot_offset = s.size * 0.5
	s.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(wait + 0.001)
	tw.tween_property(s, "modulate:a", 1.0, 0.15)
	tw.tween_callback(func(): if s is LearnSprite: s.poke())

# ---------------------------------------------------------------------------
#  1  LOOK INSIDE
# ---------------------------------------------------------------------------
func _look_inside() -> void:
	_seen = {}
	_say("Every blob here carries [b]two[/b] color genes, one from each parent.\nClick all three blobs to look inside.")
	var pairs := [[RED, RED], [RED, BLUE], [BLUE, BLUE]]
	for i in range(3):
		var at := Vector2(180 + 320 * i, 150)
		var s := _put(closed(pairs[i]), at, 230)
		var l := _write("?", Vector2(at.x, 300), 20, Look.DIM)
		_on_click(s, func():
			if _seen.has(i):
				return
			_seen[i] = true
			s.show_picture(opened(pairs[i]))
			FxBits.burst(_stage, at + Vector2(0, 40), "spark", Color("d8f2ff"), 90.0)
			l.text = ["two red genes", "one red, one blue", "two blue genes"][i]
			l.add_theme_color_override("font_color", Look.WHITE)
			if _seen.size() == 3:
				_say("Two of them look the same, but the middle one [b]hides[/b] a blue gene. One red gene is enough to look red.\nA blob is only blue when [b]both[/b] genes are blue.")
				_ready_next(true))

# ---------------------------------------------------------------------------
#  2  MAKE A BABY
# ---------------------------------------------------------------------------
var _bead_views: Array = []

func _make_baby() -> void:
	_say("A baby gets [b]one[/b] gene from each parent. Click one bead on the left and one on the right.\nCan two red parents have a [b]blue[/b] baby?")
	for p in range(2):
		var x := 170.0 + 660.0 * p
		_put("blob-r1", Vector2(x, 110), 210)
	_put_beads()

func _put_beads() -> void:
	for b in _bead_views:
		if is_instance_valid(b):
			b.queue_free()
	_bead_views = []
	_picked = [-1, -1]
	for p in range(2):
		for k in range(2):
			var color: int = [RED, BLUE][k]
			var at := Vector2(170.0 + 660.0 * p - 52 + 104 * k, 265)
			var s := _put("bead-r" if color == RED else "bead-b", at, 88)
			_bead_views.append(s)
			_on_click(s, func(): _take_bead(p, color, s))

func _take_bead(p: int, color: int, s: LearnSprite) -> void:
	if _busy or _picked[p] >= 0:
		return
	_picked[p] = color
	_fly(s, MIDDLE + Vector2(-44 + 88 * p, 95), 0.45)
	if _picked[0] < 0 or _picked[1] < 0:
		return
	_busy = true
	await get_tree().create_timer(0.6).timeout
	if _at != 1:
		return
	var pair := _picked.duplicate()
	var old := _stage.get_node_or_null("Baby")
	if old:
		old.free()
	var baby := _put(opened(pair), MIDDLE - Vector2(0, 50), 210)
	baby.name = "Baby"
	_pop_in(baby)
	FxBits.burst(_stage, MIDDLE - Vector2(0, 30), "glow", Color("ffe9a0"), 90.0)
	if looks(pair) == BLUE:
		_say("A [b]blue baby[/b] from two red parents! Both of them were hiding a blue gene, and you picked both.")
		_ready_next(true)
	elif pair.has(BLUE):
		_say("Red, but it hides a blue gene, just like its parents. Pick again.\nWhich two beads make a [b]blue[/b] baby?")
	else:
		_say("Two red genes make a red baby with nothing to hide. Pick again.\nWhich two beads make a [b]blue[/b] baby?")
	await get_tree().create_timer(0.7).timeout
	if _at == 1:
		_put_beads()
		_busy = false

# ---------------------------------------------------------------------------
#  3  LET LUCK PICK
# ---------------------------------------------------------------------------
var _grid: Control
var _count: Label

func _let_luck() -> void:
	_tally = [0, 0]
	_say("In real life nobody picks. Each parent passes on one gene by a {coin} coin flip.\nThat gives four pairs, all equally likely. [b]One in four[/b] is blue.")
	var beads := [RED, BLUE]
	for i in range(2):
		_put("bead-r" if beads[i] == RED else "bead-b", Vector2(150 + 118 * i, 36), 54)
		_put("bead-r" if beads[i] == RED else "bead-b", Vector2(62, 118 + 116 * i), 54)
		for j in range(2):
			var s := _put(opened([beads[i], beads[j]]), Vector2(150 + 118 * j, 118 + 116 * i), 112)
			_pop_in(s, 0.25 * float(i * 2 + j))
	var go := Look.button("Have 20 babies", Vector2(230, 52), 19, true)
	go.position = Vector2(560, 8)
	go.pressed.connect(_have_twenty)
	LabUI.boing(go)
	_stage.add_child(go)
	_grid = Control.new()
	_grid.position = Vector2(400, 78)
	_stage.add_child(_grid)
	_count = _write("", Vector2(675, 322), 22, Look.AMBER)

func _have_twenty() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var blue := 0
	for i in range(20):
		var pair := [[RED, BLUE].pick_random(), [RED, BLUE].pick_random()]
		if looks(pair) == BLUE:
			blue += 1
		var s := LearnSprite.make(opened(pair), 62)
		s.size = Vector2(62, 62)
		s.position = Vector2(55 * (i % 10), 72 * (i / 10) + 18)
		_grid.add_child(s)
		_pop_in(s, 0.05 * float(i))
	_tally[0] += 20 - blue
	_tally[1] += blue
	var n: int = _tally[0] + _tally[1]
	_count.text = "%d of %d blue: %d%%" % [_tally[1], n, int(round(100.0 * float(_tally[1]) / float(n)))]
	_say("%d of these 20 are blue. You'd expect about 5, but luck moves it around.\nPress it a few more times and the total gets closer to [b]25%%[/b]." % blue)
	_ready_next(true)

# ---------------------------------------------------------------------------
#  4  FIND THE HIDDEN ONE
# ---------------------------------------------------------------------------
var _answers: Array = []

func _find_hidden() -> void:
	_pairs = [[RED, RED], [RED, RED], [RED, BLUE]]
	_pairs.shuffle()
	_kids = [[], [], []]
	_answers = []
	_say("One of these three hides a blue gene. You can't look inside this time!\nClick each one to give it [b]4 babies[/b] with a blue blob.")
	for i in range(3):
		var x := 180.0 + 320.0 * i
		var s := _put("blob-r1", Vector2(x - 34, 92), 176)
		s.name = "Red%d" % i
		_put("blob-b1", Vector2(x + 78, 122), 92)
		var row := Control.new()
		row.name = "Kids%d" % i
		row.position = Vector2(x - 128, 176)
		_stage.add_child(row)
		_on_click(s, _test_cross.bind(i))
		var pick := Look.button("It's this one", Vector2(170, 44), 16)
		pick.position = Vector2(x - 85, 296)
		pick.visible = false
		pick.pressed.connect(_answer.bind(i))
		_stage.add_child(pick)
		_answers.append(pick)

func _test_cross(i: int) -> void:
	if _busy or _kids[i].size() >= 12:
		return
	var row: Control = _stage.get_node("Kids%d" % i)
	for k in range(4):
		var pair := [_pairs[i].pick_random(), BLUE]
		_kids[i].append(looks(pair))
		var n: int = _kids[i].size() - 1
		var s := LearnSprite.make(closed(pair), 60)
		s.size = Vector2(60, 60)
		s.position = Vector2(64 * (n % 4), 36 * (n / 4))
		row.add_child(s)
		_pop_in(s, 0.12 * float(k))
	if _kids.all(func(l): return not l.is_empty()):
		for b in _answers:
			b.visible = true
		if _kids.any(func(l): return l.has(BLUE)):
			_say("Look at the babies. Every one got a blue gene from its blue parent.\nSo a [b]blue baby[/b] must have got its other blue gene from... who?")
		else:
			_say("All red so far, so the hidden gene got lucky. Click them again for 4 more babies each.")

func _answer(i: int) -> void:
	if _busy:
		return
	if not _pairs[i].has(BLUE):
		if _kids.any(func(l): return l.has(BLUE)):
			_say("Not that one. All of its babies are red.\nLook for a parent with a [b]blue baby[/b].")
		else:
			_say("Nobody can tell yet! Click them again for more babies, until a blue one shows up.")
		return
	_busy = true
	for b in _answers:
		b.visible = false
	for k in range(3):
		var s: LearnSprite = _stage.get_node("Red%d" % k)
		s.show_picture(opened(_pairs[k]))
		s.poke()
	FxBits.burst(_stage, Vector2(146 + 320 * i, 92), "spark", Color("ffe9a0"), 120.0)
	_say("Found it! A red blob with a blue baby must be hiding a blue gene. Scientists call it a [b]carrier[/b].\nNow put them all in a dish and see what luck does to the hidden genes.")
	_ready_next(true)
