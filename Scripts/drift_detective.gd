extends DriftLab

# LESSON 10: DRIFT DETECTIVE
# Three mystery cases. Each one is six copies of the same dish, and something is
# changing the colors in them: pure luck, a hidden advantage, or visitors
# from outside. The player lifts the lids, collects clues, names
# the cause and picks the clue that proves it.
#
# The causes are real, not acted out. "Luck" is the normal rules. "Advantage"
# gives one random color a longer life (selection, as in Lesson 6). "Visitors"
# brings in random blobs from outside (gene flow). Life is faster here than in
# the other lessons, so that a case fits in under a minute.

enum {LUCK, EDGE, MIXING}

const COPIES := 6
const EACH := 3                          # blobs of each color per dish
const CASE_TIME := 55.0
const GROWN_AT := 4.0
const EDGE_LIFE := 2.1                   # how much longer the favored color lives
const VISIT_EVERY := 0.24                # seconds between two visitors
const LIDS_NEEDED := 4                   # one dish proves nothing

const CAUSES := ["Luck", "Advantage", "Visitors"]
const CAUSE_PICS := ["coin", "crown", "boat"]
const CLUES := [
	"The dishes went different ways and lost different colors",
	"The same color leads almost everywhere",
	"Most dishes still have all three colors",
	"One dish is nearly all one color",
]

var cases: Array = []                    # one dictionary per case
var at_case := 0
var leads: Array = [0, 0, 0]             # dishes led, over every set of copies in this case
var lost := 0                            # dishes that lost a color, counted the same way
var copies_done := 0
var lives: Array = [[], [], []]          # how long each color lived, in this case
var frozen := false

var _lids: DetectiveLids
var _strips: Array = []
var _files: Array = []
var _case_name: Label
var _lead_texts: Array = []
var _more: Button
var _lost_text: Label
var _life_box: Control
var _visit_box: Control
var _accuse: Array = []
var _card: CanvasLayer
var _visit_wait := 0.0
var _seek_wait := 0.0
var _flying: Dictionary = {}

func _plan() -> void:
	dishes = []
	for row in range(2):
		for col in range(3):
			dishes.append(LabDish.round_dish(Vector2(146 + col * 272, 176 + row * 226), 124).holds(EACH * 3, [EACH, EACH, EACH]))
	young_scale = 0.06
	adult_scale = 0.088
	lifespan = 14.0
	wide_title = true

func _title() -> String: return "Drift Detective"
func _question() -> String: return "Something changed these dishes. Can you prove what it was?"
func _takeaway() -> String: return "One dish proves nothing. [b]Repeat it[/b], then look for a pattern."
func _start_picture() -> String: return "detective"

func _start_page() -> Array:
	return [
		LearnKit.rich("Three cases. In each one, six dishes started the same, and one of these changed them:", 18),
		LearnKit.trio([
			["coin", "Luck", "Pure drift. Nobody gets any help."],
			["crown", "An advantage", "One color secretly lives longer."],
			["boat", "Visitors", "New blobs keep arriving from outside."],
		], 100),
		LearnKit.rich("Lift the lids, collect clues, then name the cause [b]and[/b] the clue that gives it away.", 18),
	]

func _guesses() -> Array:
	return [
		{"ask": "One dish ends all blue. Was blue better?",
			"picks": [["", "Yes"], ["", "No"], ["", "Can't tell"]],
			"reply": func(k): return [1 if k == 2 else 0, "[b]You can't tell[/b] from one dish. Luck can do that, and so can an advantage."]},
		{"ask": "Six dishes all end blue. Now what?",
			"picks": [["coin", "Still luck"], ["crown", "An advantage"]],
			"reply": func(k): return [1 if k == 1 else 0, "Probably an [b]advantage[/b]. Luck alone gives six matching winners only about 1 time in 240."]},
		{"ask": "How many of the 3 cases will you solve?",
			"picks": [["", "0 or 1"], ["", "2"], ["", "All 3"]],
			"reply": func(k):
				var n := solved()
				return [1 if k == maxi(0, n - 1) else 0, "You solved [b]%d[/b]." % n]},
	]

func solved() -> int:
	return cases.filter(func(c): return c["said"] == c["cause"]).size()

func proven() -> int:
	return cases.filter(func(c): return c["clue"] == c["cause"]).size()

# ---------------------------------------------------------------------------
#  THE SCREEN
# ---------------------------------------------------------------------------
func _build_labels(root: Control) -> void:
	_lids = DetectiveLids.new()
	_lids.lab = self
	add_child(_lids)
	_lids.lifted.connect(_on_lifted)
	var night := CanvasLayer.new()
	night.layer = 3
	night.add_child(_night())
	add_child(night)
	for i in range(COPIES):
		var d: LabDish = dishes[i]
		var strip := LabBar.make(TINTS.slice(0, 3), 13)
		strip.position = d.center + Vector2(-58, d.half.y + 4)
		strip.size = Vector2(116, 13)
		root.add_child(strip)
		_strips.append(strip)
		root.add_child(LabTape.make("Dish %s" % "ABCDEF"[i], d.center + Vector2(-86, -d.half.y + 6), 13, randf_range(-0.08, -0.02)))
	var row := LabUI.row(12)
	row.position = Vector2(20, 548)
	row.size = Vector2(796, 84)
	root.add_child(row)
	for i in range(3):
		var f := CaseFile.make(i)
		row.add_child(f)
		_files.append(f)

# Dark corners, as if one lamp hangs over the desk.
func _night() -> Control:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.82, 0.5, 0.07), Color(0.0, 0.02, 0.10, 0.34), Color(0.0, 0.01, 0.06, 0.90)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.37, 0.42)
	t.fill_to = Vector2(0.92, 0.86)
	t.width = 256
	t.height = 144
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _build_body() -> void:
	_case_name = panel.section("Case 1 of 3")
	var line := LabUI.row(4)
	line.add_child(Look.label("Leads", 14, Look.DIM, 750))
	for c in range(3):
		line.add_child(LabUI.spring())
		line.add_child(LabUI.blob_picture(c, 28))
		var n := Look.label("0", 18, Look.WHITE, 900)
		line.add_child(n)
		_lead_texts.append(n)
	line.tooltip_text = "How many open dishes each color leads"
	panel.body.add_child(line)
	_lost_text = Look.label("", 15, Look.WHITE, 800)
	panel.body.add_child(_lost_text)
	_more = LabUI.icon_button("again", "Six more copies", "Same mystery, fresh dishes. More copies make a clearer pattern.", 15, 40)
	_more.pressed.connect(more_copies)
	panel.body.add_child(_more)
	_life_box = LabUI.column(2)
	panel.body.add_child(_life_box)
	_visit_box = LabUI.column(2)
	panel.body.add_child(_visit_box)
	panel.body.add_child(LabUI.spring())
	panel.section("What did it?")
	var row := LabUI.row(6)
	for k in range(3):
		var b := LabUI.icon_button("target", CAUSES[k], ["Pure drift", "One color lives longer", "New blobs arrive from outside"][k], 14, 78)
		b.icon = load(LearnKit.ART_DIR + CAUSE_PICS[k] + ".webp")
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(accuse.bind(k))
		row.add_child(b)
		_accuse.append(b)
	panel.body.add_child(row)

# Two clues you have to ask for. They stay open for the rest of the case.
func _fresh_clues() -> void:
	for box in [_life_box, _visit_box]:
		for c in box.get_children():
			c.queue_free()
	var a := LabUI.icon_button("heart", "Measure their lifespans", "How long did each color live, on average?", 15, 40)
	a.pressed.connect(show_lives)
	_life_box.add_child(a)
	var b := LabUI.icon_button("blob", "Count the visitors", "Did any blob come from outside?", 15, 40)
	b.pressed.connect(show_visitors)
	_visit_box.add_child(b)

func show_lives() -> void:
	case()["lives"] = true
	for c in _life_box.get_children():
		c.queue_free()
	_life_box.add_child(Look.label("Average lifespan so far", 14, Look.DIM, 750))
	var line := LabUI.row(4)
	for c in range(3):
		line.add_child(LabUI.blob_picture(c, 24))
		line.add_child(Look.label("", 15, Look.WHITE, 850))
		line.add_child(LabUI.spring())
	_life_box.add_child(line)
	_fill_lives()

func _fill_lives() -> void:
	if not case().get("lives", false) or _life_box.get_child_count() < 2:
		return
	for c in range(3):
		var v := mean_life(c)
		_life_box.get_child(-1).get_child(c * 3 + 1).text = "%.1f s" % v if v > 0.0 else "?"

func mean_life(c: int) -> float:
	return lives[c].reduce(func(a, b): return a + b, 0.0) / lives[c].size() if not lives[c].is_empty() else 0.0

func show_visitors() -> void:
	case()["counted"] = true
	for c in _visit_box.get_children():
		c.queue_free()
	var line := LabUI.row(8)
	line.add_child(LearnSprite.make("boat", 34))
	var t := Look.label("", 16, Look.WHITE, 850)
	line.add_child(t)
	_visit_box.add_child(line)
	_fill_visitors()

func _fill_visitors() -> void:
	if case().get("counted", false) and _visit_box.get_child_count() > 0:
		var n: int = case()["visits"]
		_visit_box.get_child(-1).get_child(1).text = "No visitors at all" if n == 0 else "%d visits so far" % n

# ---------------------------------------------------------------------------
#  A CASE
# ---------------------------------------------------------------------------
func case() -> Dictionary:
	return cases[at_case] if at_case < cases.size() else {}

# A cause may come up twice, so nobody can solve the last case by elimination.
static func draw_causes() -> Array:
	var out := [randi() % 3, randi() % 3, randi() % 3]
	if out[0] == out[1] and out[1] == out[2]:
		out[randi() % 3] = (out[0] + 1 + randi() % 2) % 3
	return out

func begin() -> void:
	cases = draw_causes().map(func(k): return {"cause": k, "star": randi() % 3, "said": -1, "clue": -1, "visits": 0})
	for f in _files:
		f.reset()
	_set_case(0)
	super.begin()

func _set_case(i: int) -> void:
	at_case = i
	leads = [0, 0, 0]
	lost = 0
	copies_done = 0
	lives = [[], [], []]
	_case_name.text = "Case %d of 3" % (i + 1)
	_files[i].open()
	_fresh_clues()
	_lids.cover_all(1)

func next_case() -> void:
	_close_card()
	if at_case >= 2:
		finish(_verdict())
		return
	_set_case(at_case + 1)
	start_simulation()

func more_copies() -> void:
	if _card or ended:
		return
	_count_leads()
	copies_done += COPIES
	_lids.lift_all()
	start_simulation()
	say("Six fresh dishes, same mystery. The lead counts keep adding up.", "detective")

# Adds this set of dishes to the running count.
func _count_leads() -> void:
	for i in range(COPIES):
		if not alive_in(i).is_empty():
			leads[leader_of(i)] += 1
		if colors_left(i) < 3:
			lost += 1

func _on_new_run() -> void:
	frozen = false
	_flying.clear()
	_visit_wait = 0.0

func _fill_dish(i: int) -> void:
	super._fill_dish(i)
	for b in alive_in(i):
		b.age = b.lifespan * randf_range(0.0, 0.85)
		b.is_mature = b.age >= b.maturation_time
	grown = true

func _lifespan_of(dish: int, color: int) -> float:
	var base := super._lifespan_of(dish, color)
	return base * EDGE_LIFE if case().get("cause", LUCK) == EDGE and color == case()["star"] else base

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b := super.add_blob(dish, color, at, shape, eyes)
	b.maturation_time = GROWN_AT
	return b

func _on_gone(b) -> void:
	_flying.erase(b)
	if b.has_meta("left"):
		blobs.erase(b)
		return
	if simulation_running and b.is_dying:
		lives[b.color_trait].append(b.lifespan)
	super._on_gone(b)

func _opening_line() -> String:
	return ["Case one! Dish A is open. Can one dish tell you what's going on?", "New case, new mystery. The cause may be a new one, or the same one again.",
		"Last case. Look for the pattern, not at one dish."][at_case]

func _process(delta: float) -> void:
	super._process(delta)
	if not simulation_running or ended or held:
		return
	_seek_wait -= delta
	if _seek_wait <= 0.0:
		_seek_wait = 0.5
		for i in range(COPIES):
			var few := alive_in(i)
			if few.size() <= 5:                  # so a dish doesn't die out before it can tell its story
				seek_partners(few.filter(func(b): return not _flying.has(b)))
	if case()["cause"] == MIXING and sim_time > 1.0:
		_visit_wait -= delta
		if _visit_wait <= 0.0:
			_visit_wait = VISIT_EVERY
			_visit()

# Gene flow: a blob from a big, evenly mixed crowd outside takes the place of a
# random blob in a random dish.
func _visit() -> void:
	var i := randi() % COPIES
	var home := alive_in(i).filter(func(b): return not b.is_being_born and not _flying.has(b))
	var spot: Vector2 = dishes[i].random_point(30.0)
	if alive_in(i).size() >= dishes[i].cap:
		if home.is_empty():
			return
		var old = home.pick_random()
		spot = old.global_position
		old.set_meta("left", true)
		old.dish = -1
		if _lids.is_open(i):
			_hop(old, _outside(spot), func(): old.queue_free())
		else:
			old.queue_free()
	var b := add_blob(i, randi() % 3, spot)
	b.age = b.lifespan * randf_range(0.3, 0.6)
	b.is_being_born = false
	b.scale = Vector2.ONE * adult_scale
	b.get_node("CollisionShape2D").scale = Vector2.ONE
	case()["visits"] += 1
	if _lids.is_open(i):
		b.global_position = _outside(spot)
		_hop(b, spot, func():
			FxBits.burst(self, spot, "ring", Color("bfe6ff"), 30.0, true)
			b.set_physics_process(simulation_running and not held))

func _outside(p: Vector2) -> Vector2:
	return Vector2(p.x + randf_range(-60, 60), -60.0 if p.y < 290.0 else 710.0)

func _hop(b, spot: Vector2, then: Callable) -> void:
	_flying[b] = true
	b.set_physics_process(false)
	var from: Vector2 = b.global_position
	var tw: Tween = b.create_tween()
	tw.tween_method(func(t: float):
		b.global_position = from.lerp(spot, t) - Vector2(0, sin(t * PI) * 30.0), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		_flying.erase(b)
		if b.view:
			b.view.pop(1.0)
		then.call())

func _on_lifted(_i: int) -> void:
	var n := _lids.open_count()
	if n == 3:
		say("Three open. Do they agree with each other, or not?", "detective")
	elif n == LIDS_NEEDED:
		say("Good, that's enough to compare. Look at who leads in each dish.", "detective")
	update_tracker()

func _narrate() -> void:
	if not middle_said and sim_time > 14.0:
		middle_said = true
		if _lids.open_count() < LIDS_NEEDED:
			say("One dish could mean anything. Click the other lids to lift them!", "detective")

func _check_end() -> void:
	if sim_time >= CASE_TIME and not frozen:
		frozen = true
		simulation_running = false
		freeze(true)
		_lids.lift_all()
		update_tracker()
		say("Time! Everything is frozen, so take a good look. Not sure? Run [b]six more copies[/b].", "detective")

func can_touch() -> bool:
	return (super.can_touch() or frozen and _overlay == null) and _card == null and not _lids.covers(get_global_mouse_position())

func can_pause() -> bool:
	return super.can_pause() and _card == null

func update_tracker() -> void:
	if cases.is_empty():
		return
	var now := leads.duplicate()
	var gone := lost
	for i in range(COPIES):
		var on: bool = _lids.is_open(i)
		_strips[i].modulate.a = 1.0 if on else 0.0
		var n := counts_in(i)
		if on:
			_strips[i].show_counts(n)
			if n.count(n.max()) == 1:
				now[leader_of(i)] += 1
		if on and n.has(0):
			gone += 1
	for c in range(3):
		_lead_texts[c].text = str(now[c])
	_lost_text.text = "Dishes that lost a color: %d of %d" % [gone, copies_done + _lids.open_count()]
	_fill_lives()
	_fill_visitors()

# ---------------------------------------------------------------------------
#  NAMING THE CAUSE
# ---------------------------------------------------------------------------
func accuse(k: int) -> void:
	if _card or ended or cases.is_empty():
		return
	if _lids.open_count() < LIDS_NEEDED:
		say("Not yet! Lift at least %d lids. One or two dishes can't prove anything." % LIDS_NEEDED, "detective")
		return
	if sim_time < 20.0 and not frozen and copies_done == 0:
		say("Give them a little longer. They all started the same, so let them change first.", "detective")
		return
	case()["said"] = k
	_hold_dishes()
	_open_card(_ask_clue(k))

func _hold_dishes() -> void:
	simulation_running = false
	freeze(true)
	touch.clear()

func _open_card(inside: Control) -> void:
	_close_card()
	_card = CanvasLayer.new()
	_card.layer = 12
	add_child(_card)
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.02, 0.09, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(mid)
	var box := PanelContainer.new()
	var s := Look.glass(24, Color(0.03, 0.12, 0.29, 0.97))
	s.set_content_margin_all(24)
	box.add_theme_stylebox_override("panel", s)
	box.custom_minimum_size = Vector2(700, 0)
	box.add_child(inside)
	mid.add_child(box)
	Look.play_in(self, [box])

func _close_card() -> void:
	if _card:
		_card.queue_free()
	_card = null

func _ask_clue(k: int) -> Control:
	var col := LabUI.column(10)
	var top := LabUI.row(14)
	top.add_child(LearnSprite.make(CAUSE_PICS[k], 84))
	var words := LabUI.column(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(LabUI.wrapped("You say: %s" % ["luck", "an advantage", "visitors"][k], 18, Look.AMBER, 800))
	words.add_child(Look.title("What's your best proof?", 34))
	top.add_child(words)
	col.add_child(top)
	var order := range(4)
	order.shuffle()
	for i in order:
		var b := Look.button(CLUES[i], Vector2(0, 50), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LabUI.boing(b)
		b.pressed.connect(prove.bind(i))
		col.add_child(b)
	var back := LabUI.icon_button("back", "Look at the dishes again", "", 15, 42)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_look_again)
	col.add_child(back)
	return col

func _look_again() -> void:
	case()["said"] = -1
	_close_card()
	if not frozen:
		simulation_running = true
		freeze(false)

func prove(clue: int) -> void:
	var c := case()
	c["clue"] = clue
	_count_leads()
	copies_done += COPIES
	c["leads"] = leads.duplicate()
	_lids.lift_all()
	update_tracker_done()
	_files[at_case].solve(c["said"] == c["cause"], CAUSES[c["cause"]], CAUSE_PICS[c["cause"]])
	if c["cause"] == EDGE:
		for b in _alive():
			if b.view and b.color_trait == c["star"]:
				b.view.crown = true
				b.view.crown_drop = 1.0
	_open_card(_answer_card(c))

func update_tracker_done() -> void:
	for x in range(3):
		_lead_texts[x].text = str(leads[x])
	_lost_text.text = "Dishes that lost a color: %d of %d" % [lost, copies_done]

func _answer_card(c: Dictionary) -> Control:
	var right: bool = c["said"] == c["cause"]
	var proof: bool = c["clue"] == c["cause"]
	var col := LabUI.column(10)
	var top := LabUI.row(16)
	top.add_child(LearnSprite.make(CAUSE_PICS[c["cause"]], 104))
	var head := LabUI.column(-2)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(LabUI.wrapped("Case solved!" if right else "Fooled you! It was:", 18, Look.AMBER, 800))
	head.add_child(Look.title([ "It was luck", "%s had an advantage" % NAMES[c["star"]], "It was visitors"][c["cause"]], 36))
	top.add_child(head)
	top.add_child(Stamp.make("SOLVED" if right else "MISSED", right))
	col.add_child(top)
	col.add_child(LearnKit.rich(_explain(c), 19))
	var note := PanelContainer.new()
	var s := LabUI.inset(14)
	s.set_content_margin_all(12)
	note.add_theme_stylebox_override("panel", s)
	var line := LabUI.row(12)
	line.add_child(LabUI.picture("check" if proof else "x", 30))
	line.add_child(LearnKit.rich(("Your proof holds up: " if proof else "The clue that proves it: ") + "[b]%s[/b].%s" % [CLUES[c["cause"]].to_lower(),
		" One dish on its own can end like that for any of the three reasons." if c["clue"] == 3 else ""], 17))
	note.add_child(line)
	col.add_child(note)
	var go := Look.button("Next case" if at_case < 2 else "See my results", Vector2(220, 54), 20, true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	LabUI.boing(go)
	go.pressed.connect(next_case)
	col.add_child(go)
	return col

func _explain(c: Dictionary) -> String:
	var n: int = leads[0] + leads[1] + leads[2]
	var missing := lost
	var n_dishes := copies_done
	var tally := "Red led %d, green %d and blue %d" % leads
	match int(c["cause"]):
		LUCK:
			return "%s, and [b]%d of %d[/b] dishes lost a color for good. Nobody was helped, so every dish wandered off its own way. An advantage would push them all the [b]same[/b] way." % [tally, missing, n_dishes]
		EDGE:
			return "%s led [b]%d of %d[/b] dishes. It lived about twice as long, so it had time for more babies. That's [b]natural selection[/b], and it pushes every dish the same way." % [NAMES[c["star"]], leads[c["star"]], n]
	return "[b]%d visitors[/b] came in from a big mixed crowd outside. That's [b]gene flow[/b]. It brings back any color a dish loses, so [b]%d of %d[/b] dishes still have all three. Luck alone would have wiped more of them out." % [c["visits"], n_dishes - missing, n_dishes]

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _verdict() -> Dictionary:
	var n := solved()
	return {"title": ["The culprits got away!", "One case solved!", "Two cases solved!", "Case closed, detective!"][n], "picture": "detective",
		"words": "You named the cause in [b]%d of 3[/b] cases and picked the right proof in [b]%d of 3[/b].\n\nReal scientists work the same way. They can't watch the past happen, so they compare many groups and ask which cause fits the pattern." % [n, proven()]}

func _results() -> Array:
	var rows: Array = []
	for i in range(cases.size()):
		var c: Dictionary = cases[i]
		rows.append([LearnSprite.make(CAUSE_PICS[c["cause"]], 44), CAUSES[c["cause"]], LabUI.picture("check" if c["said"] == c["cause"] else "x", 24), LabUI.picture("check" if c["clue"] == c["cause"] else "x", 24)])
	var box := LabUI.column(4)
	box.add_child(LabUI.heading("Your three cases", 19))
	box.add_child(LabUI.table(["", "it was", "cause", "proof"], rows, 18))
	return [box]

func _facts() -> Array:
	return [["target", "%d of 3" % solved(), "causes named"], ["check", "%d of 3" % proven(), "proofs picked"], ["egg", str(births), "babies born in the last case"]]

# ---------------------------------------------------------------------------
#  SMALL PIECES
# ---------------------------------------------------------------------------
# A silver lid on every dish. Click one to lift it.
class DetectiveLids extends Node2D:
	signal lifted(i: int)
	const RIM := 0.4094                      # half the rim's width, as a part of the picture
	const MIDDLE := Vector2(0.5, 0.576)      # the middle of the rim in the picture
	var lab: DriftLab
	var up: Array = []                       # 0 = on the dish, 1 = gone
	var going: Array = []
	var _art: Texture2D = load(LabUI.ART + "cloche.png")
	var _hot := -1
	var _clock := 0.0
	func _init() -> void:
		z_index = 60
		process_mode = Node.PROCESS_MODE_ALWAYS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _ready() -> void:
		cover_all(1)
	func cover_all(open: int) -> void:
		up = []
		going = []
		for i in range(lab.dishes.size()):
			up.append(1.0 if i < open else 0.0)
			going.append(i < open)
	func is_open(i: int) -> bool:
		return going[i]
	func open_count() -> int:
		return going.count(true)
	func covers(p: Vector2) -> bool:
		return lid_at(p) >= 0
	func lid_at(p: Vector2) -> int:
		for i in range(going.size()):
			if not going[i] and lab.dishes[i].has_point(p, -8.0):
				return i
		return -1
	func lift(i: int) -> void:
		if going[i]:
			return
		going[i] = true
		FxBits.burst(lab, lab.dishes[i].center, "spark", Color("fff0c0"), 80.0)
		lifted.emit(i)
	func lift_all() -> void:
		for i in range(going.size()):
			going[i] = true
	func _free_to_click() -> bool:
		return lab._overlay == null and lab._card == null and lab.hud.visible and get_viewport().gui_get_hovered_control() == null
	func _process(delta: float) -> void:
		var d := delta / maxf(Engine.time_scale, 0.01)
		_clock += d
		_hot = lid_at(get_global_mouse_position()) if _free_to_click() else -1
		for i in range(up.size()):
			if going[i]:
				up[i] = minf(1.0, up[i] + d * 1.7)
		queue_redraw()
	func _input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _free_to_click():
			var i := lid_at(get_global_mouse_position())
			if i >= 0:
				lift(i)
				get_viewport().set_input_as_handled()
	func _draw() -> void:
		if not lab.hud.visible:
			return
		for i in range(up.size()):
			if up[i] >= 1.0:
				continue
			var dish: LabDish = lab.dishes[i]
			var t: float = up[i]
			var rise := 190.0 * t * t * (3.0 - 2.0 * t) + (5.0 + 2.0 * sin(_clock * 5.0) if i == _hot and not going[i] else 0.0)
			var side: float = (dish.half.x + 7.0) / RIM
			var fade := 1.0 - smoothstep(0.55, 1.0, t)
			draw_set_transform(dish.center + Vector2(0, 8), 0.0, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, dish.half.x + 10.0, Color(0, 0.01, 0.05, 0.35 * (1.0 - t)))
			draw_set_transform(dish.center - Vector2(0, rise), -0.32 * t, Vector2.ONE)
			var glow := 1.14 if i == _hot else 1.0
			draw_texture_rect(_art, Rect2(-MIDDLE * side, Vector2(side, side)), false, Color(glow, glow, glow, fade))
			var f := Look.title_font()
			var w := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
			draw_string_outline(f, Vector2(-w * 0.5, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, 12, Color(0.02, 0.10, 0.27, fade))
			draw_string(f, Vector2(-w * 0.5, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(Look.AMBER, fade))
		draw_set_transform(Vector2.ZERO)

# One of the three folders under the dishes.
class CaseFile extends PanelContainer:
	var _number := 0
	var _pic: LearnSprite
	var _head: Label
	var _text: Label
	static func make(i: int) -> CaseFile:
		var f := CaseFile.new()
		f._number = i
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := LabUI.row(8)
		f.add_child(row)
		f._pic = LearnSprite.make("question", 58)
		row.add_child(f._pic)
		var col := LabUI.column(-3)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f._head = LabUI.heading("Case %d" % (i + 1), 20)
		f._text = Look.label("", 14, Look.DIM, 750)
		col.add_child(f._head)
		col.add_child(f._text)
		row.add_child(col)
		f.reset()
		return f
	func _look(edge: Color, dim: float) -> void:
		var s := Look.glass(16, Color(0.03, 0.12, 0.29, 0.92))
		s.border_color = edge
		s.set_content_margin_all(8)
		add_theme_stylebox_override("panel", s)
		modulate.a = dim
	func reset() -> void:
		_pic.show_picture("question")
		_text.text = "Waiting"
		_look(Look.EDGE, 0.55)
	func open() -> void:
		_text.text = "What did it?"
		_look(Look.AMBER, 1.0)
	func solve(right: bool, what: String, picture: String) -> void:
		_pic.show_picture(picture)
		_pic.poke()
		_text.text = "%s: %s" % ["Solved" if right else "Missed", what]
		_look(Color("58cf63") if right else Color("ff5a58"), 1.0)

# A rubber stamp that lands on the case.
class Stamp extends Control:
	var words := ""
	var ink := Color.WHITE
	var _t := 0.0
	static func make(text: String, good: bool) -> Stamp:
		var s := Stamp.new()
		s.words = text
		s.ink = Color("6fe07a") if good else Color("ff7a72")
		s.custom_minimum_size = Vector2(170, 90)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return s
	func _process(delta: float) -> void:
		if _t < 1.0:
			_t = minf(1.0, _t + delta / maxf(Engine.time_scale, 0.01) * 2.2)
			queue_redraw()
	func _draw() -> void:
		var t := clampf(_t * 2.0 - 1.0, 0.0, 1.0)
		if t <= 0.0:
			return
		var big := 1.0 + 1.6 * pow(1.0 - t, 3.0)
		draw_set_transform(size * 0.5, -0.20, Vector2(big, big))
		var f: Font = load(LabUI.MARKER_FONT)
		var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var c := Color(ink, t)
		draw_rect(Rect2(-w * 0.5 - 12, -25, w + 24, 50), c, false, 4.0, true)
		draw_string(f, Vector2(-w * 0.5, 11), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)

# ---------------------------------------------------------------------------
#  ABOUT
# ---------------------------------------------------------------------------
func _check() -> Dictionary:
	return {"ask": "Fish in one lake are all blue. What would show that blue helps them?",
		"picks": [["dish-b", "All of them are blue"], ["dish-b dish-b dish-b", "Blue wins in many lakes"], ["coin", "Nothing ever could"]], "right": 1,
		"why": "One lake could be luck. If blue wins again and again in separate lakes, luck becomes a very poor explanation."}

func _how() -> Array:
	return [
		LearnKit.heading("How a case works"),
		LearnKit.trio([
			["dish-mix", "Six copies", "Every dish starts with 3 of each color."],
			["question", "One cause", "Luck, an advantage or visitors. It's the same in all six."],
			["magnifier", "Your clues", "Who leads, which colors got lost, lifespans and visitors."],
		], 92),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Click the lids to lift them. You need at least four dishes.\n[b]2.[/b]  Compare. Does the same color lead everywhere? Do the dishes keep all their colors?\n[b]3.[/b]  Not sure? Press [b]Six more copies[/b]. Then name the cause and choose your best proof.", 19),
		LearnKit.note("A cause can come up twice, so you can't solve the last case by crossing out the others."),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Drift, selection and gene flow can all change which color you see. Looking at one group, you often can't tell them apart. Each one leaves a different [b]pattern[/b] when you look at many groups.", 19),
		LearnKit.trio([
			["coin", "Luck", "Dishes go different ways, and most of them lose colors."],
			["crown", "Advantage", "The same color leads almost everywhere."],
			["boat", "Visitors", "Lost colors come back, so dishes stay mixed."],
		], 100),
		LearnKit.big("Three colors, six dishes, and the same winner every time? Luck does that about [b]1 time in 240[/b]."),
		LearnKit.rich("That's strong evidence, but it isn't proof. A rare thing still happens now and then. That's why scientists repeat things, and why more copies make a better case.", 19),
		LearnKit.beside("fly", "In 1956 Peter Buri did it with fruit flies. He kept more than 100 separate groups of 16 flies for 19 generations, all with the same start. Some groups lost one version of a gene, others lost the other. Going [b]both ways[/b] like that is the mark of drift.", true, 140),
		LearnKit.rich("Mixing these causes up is really common. In one study, almost half of the biology students in advanced college classes confused drift with another cause of evolution. After three cases you've had more practice than most.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Buri 1956: the fruit flies", "https://doi.org/10.1111/j.1558-5646.1956.tb02864.x"],
			["Andrews 2012: what students get wrong about drift", "https://pmc.ncbi.nlm.nih.gov/articles/PMC3433298"],
		]),
	]
