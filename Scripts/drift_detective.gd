extends DriftLab

# LESSON 10: DRIFT DETECTIVE
# Three mystery cases. Six dishes start exactly the same. Lids go on, time
# flies, and something changes the colors: pure luck, a hidden advantage, or
# visitors from outside. Then the lids come off and the player says which of
# three pictures the six dishes look like:
#
#    every dish different      luck
#    same color everywhere     an advantage
#    still mixed               visitors
#
# In the first case two yes-or-no questions lead to the answer. After that the
# same questions are only there for whoever asks. Afterwards every case can be
# watched again with the lids off.
#
# The causes are real, not acted out. "Luck" is the normal rules. "Advantage"
# gives one random color a longer life (selection, as in Lesson 6). "Visitors"
# brings in random blobs from outside (gene flow). Life is faster here than in
# the other lessons, so that a case is quick.

enum {LUCK, EDGE, MIXING}
enum {SHOW, DARK, CLOSED, LOOK, SOLVED, WATCH}

const COPIES := 6
const EACH := 3                          # blobs of each color per dish
const CASE_TIME := 60.0                  # how much life goes by under the lids
const SHOW_TIME := 3.5                   # a look at the start before the lids go on
const WATCH_TIME := 45.0
const GROWN_AT := 4.0
const EDGE_LIFE := 2.4                   # how much longer the favored color lives
const VISIT_EVERY := 0.2                 # seconds between two visitors
const MANY := 5                          # "almost every dish"

const CAUSES := ["Luck", "Advantage", "Visitors"]
const CAUSE_PICS := ["coin", "crown", "boat"]
const PATTERNS := ["Every dish is different", "Same color everywhere", "Dishes stay mixed"]
# What each cause does to six dishes: red, green and blue in each one.
const PATTERN_DISHES := [
	[[6, 0, 3], [0, 9, 0], [1, 0, 8], [9, 0, 0], [0, 4, 5], [0, 8, 1]],
	[[0, 0, 9], [0, 1, 8], [0, 0, 9], [1, 0, 8], [0, 0, 9], [0, 0, 9]],
	[[3, 3, 3], [4, 2, 3], [2, 4, 3], [3, 2, 4], [2, 3, 4], [4, 3, 2]],
]

var cases: Array = []                    # one dictionary per case
var at_case := 0
var step := SHOW
var sets := 0                            # how many times six dishes were looked at

var _lids: DetectiveLids
var _pies: Array = []
var _tapes: Array = []
var _files: Array = []
var _suspects: Array = []
var _box: VBoxContainer
var _card: CanvasLayer
var _visit_wait := 0.0
var _lived := 0.0                        # time the blobs really lived, see _physics_process
var _seek_wait := 0.0
var _flying: Dictionary = {}

func _plan() -> void:
	dishes = []
	for row in range(2):
		for col in range(3):
			dishes.append(LabDish.round_dish(Vector2(146 + col * 272, 172 + row * 218), 120).holds(EACH * 3, [EACH, EACH, EACH]))
	young_scale = 0.06
	adult_scale = 0.088
	lifespan = 14.0
	wide_title = true

func _title() -> String: return "Drift Detective"
func _question() -> String: return "Something changed these dishes. Can you tell what it was?"
func _takeaway() -> String: return "One dish proves nothing. Look at [b]many[/b], and find the pattern."
func _start_picture() -> String: return "detective"

func _start_page() -> Array:
	return [
		LearnKit.rich("Six dishes start the same. The lids go on. When they come off, the colors have changed! One of these did it:", 18),
		_three_pictures(),
		LearnKit.rich("Just find the picture that looks like your six dishes. There are three cases to solve.", 18),
	]

func _three_pictures() -> Control:
	var row := LabUI.row(12)
	for k in range(3):
		var plate := PanelContainer.new()
		var s := LabUI.inset(16)
		s.set_content_margin_all(9)
		plate.add_theme_stylebox_override("panel", s)
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := LabUI.column(3)
		plate.add_child(col)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for n in PATTERN_DISHES[k]:
			grid.add_child(MiniDish.make(n, 40))
		col.add_child(grid)
		var head := LabUI.heading(["Luck", "An advantage", "Visitors"][k], 19)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(head)
		var words := LabUI.wrapped(["Every dish ends up different.", "One color lives longer, so it wins everywhere.", "New blobs keep coming in, so dishes stay mixed."][k], 15)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(words)
		row.add_child(plate)
	return row

func _guesses() -> Array:
	return [
		{"ask": "One dish ends all blue. Was blue better?",
			"picks": [["", "Yes"], ["", "No"], ["", "Can't tell"]],
			"reply": func(k): return [1 if k == 2 else 0, "[b]You can't tell[/b] from one dish. Luck can do that, and so can an advantage."]},
		{"ask": "Six dishes all end blue. Now what?",
			"picks": [["coin", "Still luck"], ["crown", "An advantage"]],
			"reply": func(k): return [1 if k == 1 else 0, "Probably an [b]advantage[/b]. Luck alone gives six matching winners only about 1 time in 240."]},
	]

func solved() -> int:
	return cases.filter(func(c): return c["said"] == c["cause"]).size()

# ---------------------------------------------------------------------------
#  THE SCREEN
# ---------------------------------------------------------------------------
func _build_labels(root: Control) -> void:
	_lids = DetectiveLids.new()
	_lids.lab = self
	add_child(_lids)
	_lids.clicked.connect(lift_lids)
	_lids.landed.connect(_on_landed)
	var night := CanvasLayer.new()
	night.layer = 3
	night.add_child(_night())
	add_child(night)
	for i in range(COPIES):
		var d: LabDish = dishes[i]
		var pie := MiniDish.make([3, 3, 3], 50)
		pie.position = d.center + Vector2(74, 46)
		pie.z_index = 20                 # under the lids and the blob cards
		add_child(pie)
		_pies.append(pie)
		var tape := LabTape.make("", d.center + Vector2(-76, -d.half.y + 4), 14, randf_range(-0.08, -0.02))
		root.add_child(tape)
		_tapes.append(tape)
	var row := LabUI.row(10)
	row.position = Vector2(14, 510)
	row.size = Vector2(810, 126)
	root.add_child(row)
	for k in range(3):
		var card := SuspectCard.make(k)
		card.pressed.connect(accuse.bind(k))
		row.add_child(card)
		_suspects.append(card)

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
	var col := LabUI.column(4)
	for i in range(3):
		var f := CaseFile.make(i)
		col.add_child(f)
		_files.append(f)
	panel.body.add_child(col)
	_box = LabUI.column(7)
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.body.add_child(_box)

func _clear_box() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()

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
	cases = draw_causes().map(func(k): return {"cause": k, "star": randi() % 3, "said": -1, "visits": 0, "counts": []})
	for f in _files:
		f.reset()
	sets = 0
	_open_case(0)
	super.begin()

func _open_case(i: int) -> void:
	at_case = i
	step = SHOW
	_files[i].open()
	_lids.off_at_once()
	_clear_box()

func next_case() -> void:
	_close_card()
	if at_case >= 2:
		finish(_verdict())
		return
	_open_case(at_case + 1)
	start_simulation()

# The same mystery with six new dishes. More copies make a clearer pattern.
func fresh_dishes() -> void:
	if step != LOOK or _card:
		return
	_open_case(at_case)
	start_simulation()

func _on_new_run() -> void:
	_flying.clear()
	_visit_wait = 0.0
	_lived = 0.0
	for s in _suspects:
		s.wake(false)

func start_simulation() -> void:
	super.start_simulation()
	_label_dishes()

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
	if step == WATCH and case()["cause"] == EDGE and color == case()["star"] and b.view:
		b.view.crown = true
	return b

func _on_gone(b) -> void:
	_flying.erase(b)
	if b.has_meta("left"):
		blobs.erase(b)
		return
	super._on_gone(b)

func _opening_line() -> String:
	if step == WATCH:
		return ["No lids this time. Nobody gets any help, so watch each dish wander off its own way.",
			"No lids this time. The crowns show who has the [b]advantage[/b]. They live more than twice as long.",
			"No lids this time. Watch the [b]visitors[/b] hop in and bring back colors."][case()["cause"]]
	return ["Case one! All six dishes start the same: 3 red, 3 green and 3 blue.", "Case two. Six new dishes, and the same start as before.",
		"Last case! It could be a new cause, or one you've already had."][at_case]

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

# Under the lids, time goes by in the blobs' own steps. On a slow computer that
# takes a little longer, but the same amount of life goes by.
func _physics_process(delta: float) -> void:
	if not simulation_running or ended or held or step not in [DARK, WATCH]:
		return
	_lived += delta
	if case()["cause"] == MIXING:
		_visit_wait -= delta
		if _visit_wait <= 0.0:
			_visit_wait += VISIT_EVERY if step == DARK else VISIT_EVERY * 2.0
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
		if _lids.is_off(i):
			_hop(old, _outside(spot), func(): old.queue_free())
		else:
			old.queue_free()
	var b := add_blob(i, randi() % 3, spot)
	b.age = b.lifespan * randf_range(0.3, 0.6)
	b.is_being_born = false
	b.scale = Vector2.ONE * adult_scale
	b.get_node("CollisionShape2D").scale = Vector2.ONE
	case()["visits"] += 1
	if _lids.is_off(i):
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

func _narrate() -> void: pass

func _check_end() -> void:
	match step:
		SHOW:
			if sim_time >= SHOW_TIME:
				step = DARK
				_hold(true)
				_lids.put_on()
				_clear_box()
				var glass := LearnSprite.make("hourglass", 130)
				glass.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				_box.add_child(glass)
				say("Lids on! Time will fly by in there, and something will change the colors.", "hourglass")
		DARK:
			if _lived >= CASE_TIME:
				stop_rush()
				_clear_box()
				_hold_dishes()
				step = CLOSED
				_lids.ready_to_lift = true
				say("Done! [b]Click a lid[/b] and see what happened.", "detective")
		WATCH:
			if sim_time >= WATCH_TIME:
				_hold_dishes()
				say("That's how it happened. On to the next one!" if at_case < 2 else "That's how it happened. Let's see how you did!", "detective")

func _hold(on_hold: bool) -> void:
	held = on_hold
	freeze(on_hold)

# All six lids are down, so nobody can see the blobs hurry.
func _on_landed() -> void:
	_hold(false)
	rushing = true
	_rush_for = 0.0
	panel.show_rush(true)

func _rush(delta: float) -> void:
	_rush_for += delta / maxf(Engine.time_scale, 0.01)
	var most := clampf(Engine.get_frames_per_second() * 0.3, 3.0, 9.0)
	Engine.time_scale = lerpf(3.0, most, clampf(_rush_for / 2.5, 0.0, 1.0))
	Engine.physics_ticks_per_second = int(Engine.time_scale * 20.0)
	Engine.max_physics_steps_per_frame = 16

func lift_lids(first: int) -> void:
	if step != CLOSED:
		return
	step = LOOK
	sets += 1
	_lids.take_off(first)
	_label_dishes()
	case()["counts"] = range(COPIES).map(func(i): return counts_in(i))
	await get_tree().create_timer(1.3, true, false, true).timeout
	if step != LOOK or ended:
		return
	_suspects[EDGE].show_winner(leads().find(leads().max()))
	for s in _suspects:
		s.wake(true)
	if at_case == 0:
		_ask(0)
	else:
		say("Which picture do your six dishes look like? [b]Click it.[/b]", "detective")
		_offer_help()

func can_touch() -> bool:
	return (super.can_touch() or step == LOOK and _overlay == null) and _card == null and not _lids.covers(get_global_mouse_position())

func can_pause() -> bool:
	return super.can_pause() and _card == null and not _lids.busy()

# What the tape on each dish says, and the small pie beside it.
func _label_dishes() -> void:
	for i in range(COPIES):
		var n := counts_in(i)
		var here := range(3).filter(func(c): return n[c] > 0)
		_tapes[i].text = ["Empty", "All " + NAMES[here[0]].to_lower() if here.size() > 0 else "", "2 colors", "3 colors"][here.size()]
		_pies[i].show_counts(n)

func update_tracker() -> void:
	if cases.is_empty():
		return
	if step == SHOW or step == WATCH:
		_label_dishes()
	for i in range(COPIES):
		var open: bool = _lids.is_off(i)
		_pies[i].visible = open
		_tapes[i].visible = open

# ---------------------------------------------------------------------------
#  TWO QUESTIONS THAT LEAD TO THE ANSWER
# ---------------------------------------------------------------------------
# How many dishes each color leads. A tie counts for nobody.
func leads() -> Array:
	var out: Array = [0, 0, 0]
	for i in range(COPIES):
		var n := counts_in(i)
		if n.max() > 0 and n.count(n.max()) == 1:
			out[leader_of(i)] += 1
	return out

func full_dishes() -> int:
	return range(COPIES).filter(func(i): return colors_left(i) == 3).size()

# What the dishes look like, which now and then isn't what really happened.
func looks_like() -> int:
	if leads().max() >= MANY:
		return EDGE
	return MIXING if full_dishes() >= COPIES - 2 else LUCK

func _tally() -> String:
	var l := leads()
	return "Red leads %d, green %d and blue %d" % l

func _offer_help() -> void:
	_clear_box()
	var a := LabUI.icon_button("target", "Help me decide", "Two yes-or-no questions", 16, 46)
	a.icon = LearnKit.art("question")
	a.pressed.connect(_ask.bind(0))
	_box.add_child(a)
	_box.add_child(_fresh_button())

func _fresh_button() -> Button:
	var b := LabUI.icon_button("again", "Try six fresh dishes", "Same mystery, new dishes", 15, 40)
	b.pressed.connect(fresh_dishes)
	return b

func _ask(q: int) -> void:
	_clear_box()
	_box.add_child(LabUI.wrapped("Question %d" % (q + 1), 14, Look.AMBER, 850))
	_box.add_child(LabUI.wrapped(["Does the same color lead in almost every dish?", "Do most dishes still have all 3 colors?"][q], 19, Look.WHITE, 850))
	var row := LabUI.row(8)
	for yes in [true, false]:
		var b := Look.button("Yes" if yes else "No", Vector2(0, 48), 20, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LabUI.boing(b)
		b.pressed.connect(answer.bind(q, yes))
		row.add_child(b)
	_box.add_child(row)
	say(["The small circle next to each dish shows its mix. Which color has the biggest slice?", "Now read the labels. How many dishes say \"3 colors\"?"][q], "detective")

func answer(q: int, yes: bool) -> void:
	if step != LOOK or _card:
		return
	if q == 0:
		var same: bool = leads().max() >= MANY
		if yes != same:
			say("Count again. %s." % _tally(), "magnifier")
		elif same:
			_point_at(EDGE, "Yes! %s leads %d of 6 dishes." % [NAMES[leads().find(leads().max())], leads().max()])
		else:
			_ask(1)
			say("Right, no color wins everywhere, so it's probably not an advantage. Now read the labels.", "bulb")
	else:
		var mixed := looks_like() == MIXING
		if yes != mixed:
			say("Count again. %d of 6 dishes still have all three." % full_dishes(), "magnifier")
		else:
			_point_at(MIXING if mixed else LUCK, "Yes, %d of 6 are still mixed." % full_dishes() if mixed else "Right, most dishes lost a color.")

func _point_at(k: int, why: String) -> void:
	_clear_box()
	_box.add_child(LabUI.wrapped(why, 18, Look.WHITE, 850))
	_box.add_child(_fresh_button())
	for i in range(3):
		_suspects[i].wake(true, i == k)
	say("So which picture fits? [b]Click it[/b] to make your choice.", "detective")

# ---------------------------------------------------------------------------
#  NAMING THE CAUSE
# ---------------------------------------------------------------------------
func accuse(k: int) -> void:
	if step != LOOK or _card or ended:
		return
	var c := case()
	step = SOLVED
	c["said"] = k
	_clear_box()
	for s in _suspects:
		s.wake(false)
	_files[at_case].solve(k == c["cause"], CAUSES[c["cause"]], CAUSE_PICS[c["cause"]])
	if c["cause"] == EDGE:
		for b in _alive():
			if b.view and b.color_trait == c["star"]:
				b.view.crown = true
				b.view.crown_drop = 1.0
	touch.clear()
	_open_card(_answer_card(c))

# The same cause once more, with nothing hidden.
func watch_it() -> void:
	_close_card()
	step = WATCH
	start_simulation()
	_clear_box()
	var go := Look.button(_next_words(), Vector2(0, 52), 19, true)
	LabUI.boing(go)
	go.pressed.connect(next_case)
	_box.add_child(go)

func _next_words() -> String:
	return "Next case" if at_case < 2 else "See my results"

func _hold_dishes() -> void:
	simulation_running = false
	freeze(true)
	touch.clear()
	update_tracker()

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

func _answer_card(c: Dictionary) -> Control:
	var right: bool = c["said"] == c["cause"]
	var col := LabUI.column(12)
	var top := LabUI.row(16)
	top.add_child(LearnSprite.make(CAUSE_PICS[c["cause"]], 104))
	var head := LabUI.column(-2)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(LabUI.wrapped("Case solved!" if right else "You said %s, but..." % ["luck", "an advantage", "visitors"][c["said"]], 18, Look.AMBER, 800))
	head.add_child(Look.title(["It was luck", "%s had an advantage" % NAMES[c["star"]], "It was visitors"][c["cause"]], 36))
	top.add_child(head)
	top.add_child(Stamp.make("SOLVED" if right else "MISSED", right))
	col.add_child(top)
	col.add_child(LearnKit.rich(_explain(c), 19))
	var foot := LabUI.row(12)
	var film := LabUI.icon_button("play", "Watch it happen", "The same cause again, with the lids off", 18, 54)
	film.pressed.connect(watch_it)
	foot.add_child(film)
	foot.add_child(LabUI.spring())
	var go := Look.button(_next_words(), Vector2(220, 54), 20, true)
	LabUI.boing(go)
	go.pressed.connect(next_case)
	foot.add_child(go)
	col.add_child(foot)
	return col

func _explain(c: Dictionary) -> String:
	var words: String = [
		"Nobody got any help. Each dish went its own way, one lucky baby and one unlucky death at a time. That's [b]genetic drift[/b].",
		"%s blobs secretly lived more than twice as long, so they had time for more babies. That pushes every dish the [b]same[/b] way. It's called [b]natural selection[/b]." % NAMES[c["star"]],
		"New blobs of every color kept coming in from outside. Whenever a dish lost a color, a visitor brought it back. That's [b]gene flow[/b].",
	][c["cause"]]
	var seen := "%s, and %d of 6 dishes still have all three colors." % [_tally(), full_dishes()]
	if looks_like() != c["cause"]:
		return words + "\n\n" + seen + " That looks more like %s, so this was a sneaky one! Chance does that now and then. It's why scientists repeat their experiments." % ["luck", "an advantage", "visitors"][looks_like()]
	return words + "\n\n[b]The clue:[/b] " + [
		"the dishes don't match each other. %s, and most dishes lost a color." % _tally(),
		"%s leads %d of 6 dishes." % [NAMES[c["star"]], leads()[c["star"]]],
		"%d of 6 dishes still have all three colors." % full_dishes(),
	][c["cause"]]

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _verdict() -> Dictionary:
	var n := solved()
	return {"title": ["The culprits got away!", "One case solved!", "Two cases solved!", "Case closed, detective!"][n], "picture": "detective",
		"words": "You solved [b]%d of 3[/b] cases.\n\nReal scientists work like this too. They can't go back and watch the past, so they compare many groups and ask which cause fits the pattern." % n}

func _results() -> Array:
	var rows: Array = []
	for c in cases:
		var trio := LabUI.row(0)
		trio.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for n in c["counts"]:
			trio.add_child(MiniDish.make(n, 34))
		rows.append([trio, CAUSES[c["cause"]], LabUI.picture("check" if c["said"] == c["cause"] else "x", 28)])
	return [LabUI.heading("Your three cases", 19), LabUI.table(["the six dishes", "it was", "you"], rows, 18)]

func _facts() -> Array:
	return [["target", "%d of 3" % solved(), "cases solved"], ["blob", str(sets * COPIES), "dishes compared"]]

# ---------------------------------------------------------------------------
#  SMALL PIECES
# ---------------------------------------------------------------------------
# A silver lid for every dish.
class DetectiveLids extends Node2D:
	signal clicked(i: int)
	signal landed                            # all of them are on
	const RIM := 0.4094                      # half the rim's width, as a part of the picture
	const MIDDLE := Vector2(0.5, 0.576)      # the middle of the rim in the picture
	const GAP := 0.13                        # seconds between two lids
	var lab: DriftLab
	var ready_to_lift := false
	var up: Array = []                       # 0 = on the dish, 1 = gone
	var _on := false
	var _wait: Array = []
	var _moving := false
	var _art: Texture2D = load(LabUI.ART + "cloche.png")
	var _hot := -1
	var _clock := 0.0
	func _init() -> void:
		z_index = 60
		process_mode = Node.PROCESS_MODE_ALWAYS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _ready() -> void:
		off_at_once()
	func off_at_once() -> void:
		up = lab.dishes.map(func(_d): return 1.0)
		_wait = lab.dishes.map(func(_d): return 0.0)
		_on = false
		_moving = false
		ready_to_lift = false
	func put_on() -> void:
		_on = true
		_moving = true
		_wait = range(up.size()).map(func(i): return GAP * float(i))
	func take_off(first: int) -> void:
		_on = false
		_moving = true
		ready_to_lift = false
		_wait = range(up.size()).map(func(i): return GAP * lab.dishes[i].center.distance_to(lab.dishes[first].center) / 200.0)
	func is_off(i: int) -> bool:
		return not _on and up[i] > 0.4
	func busy() -> bool:
		return _on or _moving
	func covers(p: Vector2) -> bool:
		return lid_at(p) >= 0
	func lid_at(p: Vector2) -> int:
		for i in range(up.size()):
			if up[i] < 0.5 and lab.dishes[i].has_point(p, -8.0):
				return i
		return -1
	func _free_to_click() -> bool:
		return ready_to_lift and lab._overlay == null and lab._card == null and get_viewport().gui_get_hovered_control() == null
	func _process(delta: float) -> void:
		var d := minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
		if lab.get_tree().paused:
			return
		_clock += d
		_hot = lid_at(get_global_mouse_position()) if _free_to_click() else -1
		if _moving:
			var goal := 0.0 if _on else 1.0
			for i in range(up.size()):
				_wait[i] -= d
				if _wait[i] <= 0.0 and up[i] != goal:
					up[i] = move_toward(up[i], goal, d * (2.4 if _on else 1.7))
					if _on and up[i] == 0.0:
						FxBits.burst(lab, lab.dishes[i].center + Vector2(0, 40), "dust", Color("cfe4ff"), 90.0)
						lab.lab.shake(0.03)
					elif not _on and up[i] > 0.0 and up[i] <= d * 1.7 + 0.001:
						FxBits.burst(lab, lab.dishes[i].center, "spark", Color("fff0c0"), 80.0)
			lab.update_tracker()
			if up.all(func(u): return u == goal):
				_moving = false
				if _on:
					landed.emit()
		queue_redraw()
	func _input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _free_to_click():
			var i := lid_at(get_global_mouse_position())
			if i >= 0:
				clicked.emit(i)
				get_viewport().set_input_as_handled()
	func _draw() -> void:
		if not lab.hud.visible:
			return
		for i in range(up.size()):
			if up[i] >= 1.0:
				continue
			var dish: LabDish = lab.dishes[i]
			var t: float = up[i]
			var rise := 190.0 * t * t * (3.0 - 2.0 * t)
			var lean := -0.32 * t
			if ready_to_lift:                # it wants to be opened
				rise += 4.0 + 3.0 * sin(_clock * 4.0 + float(i)) + (6.0 if i == _hot else 0.0)
			elif _on and not _moving:        # something is going on in there
				lean += 0.022 * sin(_clock * 31.0 + float(i) * 2.0)
				rise += absf(sin(_clock * 17.0 + float(i) * 1.7)) * 2.5
			var side: float = (dish.half.x + 7.0) / RIM
			var fade := 1.0 - smoothstep(0.55, 1.0, t)
			draw_set_transform(dish.center + Vector2(0, 8), 0.0, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, dish.half.x + 10.0, Color(0, 0.01, 0.05, 0.35 * (1.0 - t)))
			draw_set_transform(dish.center - Vector2(0, rise), lean, Vector2.ONE)
			var glow := 1.16 if i == _hot else 1.0
			draw_texture_rect(_art, Rect2(-MIDDLE * side, Vector2(side, side)), false, Color(glow, glow, glow, fade))
			var f := Look.title_font()
			var w := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
			draw_string_outline(f, Vector2(-w * 0.5, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, 12, Color(0.02, 0.10, 0.27, fade))
			draw_string(f, Vector2(-w * 0.5, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(Look.AMBER, fade))
		draw_set_transform(Vector2.ZERO)

# One of the three pictures under the dishes. Click it to name the cause.
class SuspectCard extends Button:
	var _kind := 0
	var _dishes: Array = []
	var _ready_now := false
	var _point := false
	var _clock := 0.0
	static func make(k: int) -> SuspectCard:
		var b := SuspectCard.new()
		b._kind = k
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		for slot in ["normal", "hover", "pressed", "disabled"]:
			var s := Look.glass(16, Color(0.03, 0.12, 0.29, 0.94) if slot != "hover" else Color(0.07, 0.21, 0.45, 0.97))
			if slot == "hover":
				s.border_color = Look.AMBER
			b.add_theme_stylebox_override(slot, s)
		var col := LabUI.column(-1)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(col)
		var pics := LabUI.row(2)
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		for n in PATTERN_DISHES[k]:
			var dish := MiniDish.make(n, 38)
			pics.add_child(dish)
			b._dishes.append(dish)
		col.add_child(pics)
		var line := LabUI.row(6)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		var pic := TextureRect.new()
		pic.texture = LearnKit.art(CAUSE_PICS[k])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(28, 28)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(pic)
		line.add_child(LabUI.heading(CAUSES[k], 21))
		col.add_child(line)
		var words := Look.label(PATTERNS[k], 15, Look.TEXT, 750)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(words)
		LabUI.boing(b)
		b.wake(false)
		return b
	# The favored color isn't always blue, so the card shows the one that's ahead.
	func show_winner(c: int) -> void:
		for i in range(_dishes.size()):
			var n: Array = [0, 0, 0]
			n[c] = PATTERN_DISHES[EDGE][i][2]
			n[(c + 1) % 3] = 9 - int(n[c])
			_dishes[i].show_counts(n)
	func wake(on: bool, point: bool = false) -> void:
		_ready_now = on
		_point = point
		disabled = not on
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		modulate = Color.WHITE if on else Color(0.84, 0.88, 0.96, 0.92)
		queue_redraw()
	func _process(delta: float) -> void:
		if _ready_now:
			_clock += delta / maxf(Engine.time_scale, 0.01)
			queue_redraw()
	func _draw() -> void:
		if not _ready_now:
			return
		var s := StyleBoxFlat.new()
		s.draw_center = false
		s.set_corner_radius_all(18)
		s.set_border_width_all(4 if _point else 2)
		s.border_color = Color(Look.AMBER, (0.65 + 0.35 * sin(_clock * 5.0)) if _point else 0.55)
		draw_style_box(s, Rect2(Vector2(-2, -2), size + Vector2(4, 4)))

# A dish as a small pie.
class MiniDish extends Control:
	var _counts: Array = []
	func show_counts(counts: Array) -> void:
		if counts != _counts:
			_counts = counts
			queue_redraw()
	static func make(counts: Array, side: float) -> MiniDish:
		var m := MiniDish.new()
		m._counts = counts
		m.custom_minimum_size = Vector2(side, side)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return m
	func _draw() -> void:
		var r := size.x * 0.5 - 3.0
		var mid := size * 0.5
		var total := 0.0
		for n in _counts:
			total += float(n)
		draw_circle(mid, r + 1.5, Color(0.8, 0.92, 1.0, 0.8), true, -1, true)
		draw_circle(mid, r, Color(0.02, 0.10, 0.27), true, -1, true)
		var from := -PI * 0.5
		for c in range(_counts.size()):
			if _counts[c] == 0 or total == 0.0:
				continue
			var to := from + TAU * float(_counts[c]) / total
			if float(_counts[c]) == total:
				draw_circle(mid, r - 1.0, LabUI.TINTS[c], true, -1, true)
				return
			var pts := PackedVector2Array([mid])
			for k in range(25):
				pts.append(mid + Vector2.from_angle(lerpf(from, to, float(k) / 24.0)) * (r - 1.0))
			draw_colored_polygon(pts, LabUI.TINTS[c])
			from = to

# One line per case in the panel.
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
		f._pic = LearnSprite.make("question", 34)
		row.add_child(f._pic)
		f._head = LabUI.heading("Case %d" % (i + 1), 18)
		f._text = Look.label("", 15, Look.DIM, 800)
		row.add_child(f._head)
		row.add_child(LabUI.spring())
		row.add_child(f._text)
		f.reset()
		return f
	func _look(edge: Color, dim: float) -> void:
		var s := Look.glass(16, Color(0.03, 0.12, 0.29, 0.92))
		s.border_color = edge
		s.set_content_margin_all(4)
		s.content_margin_left = 8
		s.content_margin_right = 12
		add_theme_stylebox_override("panel", s)
		modulate.a = dim
	func reset() -> void:
		_pic.show_picture("question")
		_text.text = "Waiting"
		_look(Look.EDGE, 0.55)
	func open() -> void:
		_text.text = "Now"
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
			["dish-mix", "Same start", "Six dishes with 3 of each color."],
			["hourglass", "Lids on", "A minute of blob life goes by in a few seconds."],
			["question", "One cause", "Luck, an advantage or visitors. It's the same one in all six."],
		], 92),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Watch the lids go on, wait a moment, then click one to lift them all.\n[b]2.[/b]  Compare your six dishes with the three pictures below them. Click the one that fits.\n[b]3.[/b]  Stuck? [b]Help me decide[/b] asks you two easy questions. [b]Try six fresh dishes[/b] gives you more to go on.\n[b]4.[/b]  Press [b]Watch it happen[/b] to see the same cause with the lids off.", 19),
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
