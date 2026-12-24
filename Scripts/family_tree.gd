extends DriftLab

# LESSON 8: FAMILY TREE
# Eight founders, each with a number. Every baby copies its color from one of
# its two parents and gets that parent's family number too, so the number shows
# which founder's color gene a blob carries. The run is written down, then time
# stops and the player walks back through it.
#
# This follows ONE gene. A blob has two parents and many ancestors, but its
# color came down a single line. That is what biologists call a gene tree, and
# the joining of its lines is the coalescent.

enum {RUNNING, PICK_ONE, WALK_ONE, PICK_TWO, WALK_TWO, REWIND, REWINDING, DECIDE}

const FOUNDERS := 8
const FIRST_STOP := 75.0
const LAST_STOP := 300.0

var people: Dictionary = {}
var phase := RUNNING
var stop_at := FIRST_STOP
var steps_walked := 0
var met := 0                         # the shared ancestor, 0 = none found
var joined: Array = []               # [seconds, how many lines], from the rewind
var _next_id := 0
var _mini: FamilyView
var _tree: FamilyView
var _sheet: CanvasLayer
var _count: Label
var _hint: Label
var _go_button: Button
var _more_button: Button
var _tags: NameTags
var _lost: Dictionary = {}
var _scan_tween: Tween
var _seek_time := 0.0

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 372).holds(FOUNDERS, [2, 2, 2, 2])]
	colors_used = 4
	young_scale = 0.12
	adult_scale = 0.18
	time_limit = LAST_STOP
	props = LabScenery.around_one_dish()

func _title() -> String: return "Family Tree"
func _question() -> String: return "Go back far enough. Who is everybody related to?"
func _takeaway() -> String: return "Follow a gene back in time and the lines keep [b]joining[/b], until one ancestor is left."
func _start_picture() -> String: return "tree"

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["blob-r1@66 blob-g1@66 blob-y1@66", "8 founders", "Each one starts a family with its own number."],
			["coin", "One color parent", "A baby has two parents, but copies its color from one of them."],
			["tree", "Then you go back", "Time stops, and you trace the colors to the start."],
		], 88),
		LearnKit.rich("Watch the numbers on the blobs. A baby gets the family number of the parent it copied its [b]color[/b] from.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "8 families start. How many are left at the end?",
			"picks": [["", "1 to 3"], ["", "4 to 6"], ["", "7 or 8"]],
			"reply": func(k):
				var n := families_left()
				var real := 0 if n <= 3 else (1 if n <= 6 else 2)
				return [1 if k == real else 0, "[b]%d[/b] of the 8 families %s still here." % [n, "was" if n == 1 else "were"]]},
		{"ask": "Trace two blobs back in time. Their lines...",
			"picks": [["tree", "Join up"], ["", "Never meet"]],
			"reply": func(k): return [1 if k == 0 else 0, "They [b]join up[/b] if you can go back far enough. Sometimes that's before this run even started."]},
		{"ask": "Why did the last families make it?",
			"picks": [["trophy", "They were better"], ["coin", "They got lucky"]],
			"reply": func(k): return [1 if k == 1 else 0, "[b]Luck.[/b] All 8 founders followed the same rules."]},
	]

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _build_body() -> void:
	var line := LabUI.row(6)
	_hint = LabUI.heading("Families left", 17)
	line.add_child(_hint)
	line.add_child(LabUI.spring())
	_count = Look.label("8 of 8", 20, Look.AMBER, 900)
	line.add_child(_count)
	panel.body.add_child(line)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", LabUI.inset(14))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mini = FamilyView.new()
	_mini.custom_minimum_size = Vector2(0, 150)
	frame.add_child(_mini)
	panel.body.add_child(frame)
	_go_button = Look.button("", Vector2(0, 50), 18, true)
	_go_button.pressed.connect(press_go)
	LabUI.boing(_go_button)
	panel.body.add_child(_go_button)
	_more_button = LabUI.icon_button("clock", "Keep going until one is left", "Carry on from here", 15, 44)
	_more_button.pressed.connect(keep_going)
	panel.body.add_child(_more_button)
	_tags = NameTags.new()
	_tags.lab = self
	add_child(_tags)

func _buttons(go: String, more: bool = false) -> void:
	_go_button.visible = go != ""
	_go_button.text = go
	_more_button.visible = more

func update_tracker() -> void:
	if phase == RUNNING:
		_count.text = "%d of %d" % [families_left(), FOUNDERS]

func families_left() -> int:
	var seen: Dictionary = {}
	for id in people:
		if people[id]["died"] < 0.0:
			seen[people[id]["family"]] = true
	return seen.size()

# ---------------------------------------------------------------------------
#  THE RUN
# ---------------------------------------------------------------------------
func _on_new_run() -> void:
	_close_tree()
	people = {}
	phase = RUNNING
	stop_at = FIRST_STOP
	steps_walked = 0
	met = 0
	joined = []
	_lost = {}
	_next_id = 0
	_mini.people = people
	_buttons("")
	_hint.text = "Families left"

func start_simulation() -> void:
	super.start_simulation()
	for b in blobs:
		b.age = b.lifespan * randf_range(0.0, 0.8)
		b.is_mature = b.age >= b.maturation_time
	grown = true
	update_tracker()

func _opening_line() -> String:
	return "Eight founders, eight families. Watch the tree on the right grow while they have babies."

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b := super.add_blob(dish, color, at, shape, eyes)
	_next_id += 1
	b.set_meta("id", _next_id)
	if sim_time == 0.0:
		_write_down(b, 0, 0, _next_id)
	return b

func _write_down(b, from: int, other: int, family: int) -> void:
	var id: int = b.get_meta("id")
	b.set_meta("family", family)
	people[id] = {"id": id, "color": b.color_trait, "family": family, "born": sim_time, "died": -1.0, "from": from, "other": other}
	_mini.arrange()

func _on_reproduce(a: Dictionary, b: Dictionary, at: Vector2) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if not simulation_running or held or _is_full(0, at):
		return
	var gives := a if randf() > 0.5 else b
	var other := b if gives == a else a
	var baby := add_blob(0, gives["color_trait"], dishes[0].clamp_point(at, 12.0))
	births += 1
	_write_down(baby, gives["id"], other["id"], people[gives["id"]]["family"])
	LabFloat.words(self, baby.global_position - Vector2(0, 34), "Family %d" % baby.get_meta("family"), 20, TINTS[baby.color_trait].lightened(0.4))

func _process(delta: float) -> void:
	super._process(delta)
	if simulation_running and not held and not ended:
		_seek_time -= delta
		if _seek_time <= 0.0:
			_seek_time = 0.5
			if _alive().size() <= FOUNDERS - 2:      # eight blobs is a very small group
				seek_partners(_alive())
		var gone := false
		for b in blobs:
			if is_instance_valid(b) and b.is_dying and b.has_meta("id"):
				var p: Dictionary = people.get(b.get_meta("id"), {})
				if not p.is_empty() and p["died"] < 0.0:
					p["died"] = sim_time
					gone = true
		if gone:
			_mini.arrange()
			update_tracker()
			_say_losses()
		_mini.now = maxf(sim_time, 20.0)

func _say_losses() -> void:
	var left: Dictionary = {}
	for id in people:
		if people[id]["died"] < 0.0:
			left[people[id]["family"]] = true
	for f in range(1, FOUNDERS + 1):
		if not left.has(f) and not _lost.has(f):
			_lost[f] = true
			if left.size() == 1:
				say("Only family %d is left! Everybody here got their color from the same founder." % left.keys()[0], "trophy")
			elif _lost.size() <= 4:
				say("Family %d is gone. Its last blob died before it could pass its color on." % f, LabUI.BLOB_PICS[people[f]["color"]].replace("blob", "puddle").trim_suffix("1"))

func _narrate() -> void: pass

func _check_end() -> void:
	if phase != RUNNING:
		return
	if _alive().is_empty():
		finish(_died_out())
	elif sim_time >= stop_at or (stop_at > FIRST_STOP and families_left() == 1):
		_stop_time()

# ---------------------------------------------------------------------------
#  WALKING BACK
# ---------------------------------------------------------------------------
func can_touch() -> bool:
	return super.can_touch() and phase == RUNNING

func can_pause() -> bool:
	return super.can_pause() and phase == RUNNING

func _stop_time() -> void:
	hold(true)
	touch.clear()
	for b in blobs:
		if is_instance_valid(b) and b.is_dying:
			people[b.get_meta("id")]["died"] = sim_time
	_sheet = CanvasLayer.new()
	_sheet.layer = 4
	_sheet.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sheet)
	var area := touch_area()
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.145, 0.0)
	dim.size = Vector2(get_viewport_rect().size.x, area.size.y)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(dim)
	_tree = FamilyView.new()
	_tree.big = true
	_tree.people = people
	_tree.now = sim_time
	_tree.grown = 0.0
	_tree.size = area.size
	_tree.picked.connect(_on_picked)
	_sheet.add_child(_tree)
	_tree.arrange()
	_tags.visible = false
	headline.visible = false
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(dim, "color:a", 0.86, 0.5)
	tw.tween_property(_tree, "grown", 1.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if stop_at > FIRST_STOP:
		phase = REWIND
		_hint.text = "Lines"
		_count.text = str(_alive().size())
		_buttons("Rewind time")
		say("Here's the whole tree. Rewind, and see how far back the last two lines join.", "tree")
		return
	phase = PICK_ONE
	_hint.text = "Trace a color"
	_count.text = ""
	_buttons("")
	_tree.hints = [_deepest()]
	say("Time stopped! The bottom row is the start, the top row is now. [b]Click any blob in the top row.[/b]", "tree")

func _close_tree() -> void:
	if _scan_tween:
		_scan_tween.kill()
	if _sheet:
		_sheet.queue_free()
	_sheet = null
	_tree = null
	if _tags:
		_tags.visible = true
	if headline:
		headline.visible = true

# The living blob with the longest line, so there is something to walk.
func _deepest() -> int:
	var best := 0
	var most := -1
	for id in _tree.alive():
		var n: int = _tree.line_of(id).size()
		if n > most:
			most = n
			best = id
	return best

func _on_picked(id: int, top: bool) -> void:
	if not _tree.runner.is_empty() or _tree.grown < 1.0:
		return
	match phase:
		PICK_ONE, PICK_TWO:
			if not top and people[id]["died"] >= 0.0:
				say("That one is long gone. Start with a blob in the [b]top row[/b].", "blob-b1")
				return
			if phase == PICK_TWO and _tree.ways[0][0] == id:
				say("You already traced that one. Pick a different blob.", "blob-b1")
				return
			_tree.hints = []
			phase = WALK_ONE if phase == PICK_ONE else WALK_TWO
			_run_to(id, id, true)
		WALK_ONE, WALK_TWO:
			if id == _tree.target:
				_step_down()
			elif id == _tree.aside:
				say("That was its other parent. This time the coin flip picked the color of the [b]glowing[/b] one.", "coin")

func _way() -> int:
	return 0 if phase == WALK_ONE else 1

func _run_to(from: int, to: int, top: bool, quick: bool = false) -> void:
	var w := _way()
	_tree.target = 0
	_tree.runner = {"from": from, "to": to, "t": 0.0, "way": w, "top": top}
	var tree := _tree
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(v): if is_instance_valid(tree) and not tree.runner.is_empty(): tree.runner["t"] = v, 0.0, 1.0, 0.22 if quick else 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if not is_instance_valid(tree) or tree != _tree:
			return
		tree.runner = {}
		tree.ways[w].append(to)
		FxBits.burst(tree, tree.spot(to), "spark", FamilyView.GOLD if w == 0 else FamilyView.ICE, 40.0)
		_arrived(to, quick))

func _arrived(id: int, quick: bool) -> void:
	var p: Dictionary = people[id]
	if phase == WALK_TWO and _tree.ways[0].has(id):
		_they_meet(id)
		return
	if p["from"] == 0:
		_at_founder(p)
		return
	_tree.target = p["from"]
	_tree.aside = p["other"] if p["other"] != p["from"] else 0
	if quick:
		_step_down(true)
		return
	var mum: Dictionary = people[p["from"]]
	_buttons("Follow it to the start" if steps_walked >= 2 else "")
	if _tree.ways[_way()].size() == 1:
		say("This %s blob was born at %s. Who gave it its color? [b]Click the glowing parent.[/b]" % [NAMES[p["color"]].to_lower(), LabUI.clock(p["born"])], LabUI.BLOB_PICS[p["color"]])
	elif phase == WALK_ONE and steps_walked == 1:
		say("The dashed line goes to the other parent. It had a baby too, but its color lost the coin flip.", "coin")
	else:
		say("Born at %s. Its color came from the one below%s." % [LabUI.clock(p["born"]), ", a founder" if mum["from"] == 0 else ""], LabUI.BLOB_PICS[p["color"]])

func _step_down(quick: bool = false) -> void:
	steps_walked += 1
	var here: int = _tree.ways[_way()][-1]
	_run_to(here, people[here]["from"], false, quick)

func _at_founder(p: Dictionary) -> void:
	_tree.target = 0
	_tree.aside = 0
	_buttons("")
	if phase == WALK_ONE:
		phase = PICK_TWO
		_hint.text = "Now a second one"
		var cousins: Array = _tree.alive().filter(func(id): return id != _tree.ways[0][0] and people[id]["family"] == p["family"])
		_tree.hints = [cousins[0]] if not cousins.is_empty() else [_tree.alive().filter(func(id): return id != _tree.ways[0][0]).pick_random()] if _tree.alive().size() > 1 else []
		if _tree.hints.is_empty():
			phase = REWIND
			_buttons("Rewind time")
			return
		say("You reached [b]founder %d[/b], %d parents back. Now pick a second blob in the top row and see if the lines meet." % [p["family"], _tree.ways[0].size() - 1], LabUI.BLOB_PICS[p["color"]])
	else:
		phase = REWIND
		_hint.text = "All the lines"
		_count.text = str(_tree.alive().size())
		_buttons("Rewind time")
		say("Founder %d, so these two never meet here. Their shared ancestor lived [b]before[/b] the run started. Now rewind them all." % p["family"], LabUI.BLOB_PICS[p["color"]])

func _they_meet(id: int) -> void:
	met = id
	_tree.meet = id
	_tree.target = 0
	_tree.aside = 0
	phase = REWIND
	_hint.text = "All the lines"
	_count.text = str(_tree.alive().size())
	_buttons("Rewind time")
	var at := _tree.spot(id)
	FxBits.burst(_tree, at, "glow", Color("ffe9a0"), 70.0)
	FxBits.burst(_tree, at, "ring", Color.WHITE, 60.0)
	LabFloat.words(_tree, at - Vector2(0, 46), "They meet!", 30, Color.WHITE)
	say("They meet! This blob is their [b]shared ancestor[/b]. Both of them carry a copy of its color. Now rewind them all.", LabUI.BLOB_PICS[people[id]["color"]])

func press_go() -> void:
	match phase:
		WALK_ONE, WALK_TWO:
			if _tree.runner.is_empty() and _tree.target != 0:
				_buttons("")
				_step_down(true)
		REWIND:
			_rewind()
		DECIDE:
			finish(_summary())

# Sweeps time backward. Two lines become one wherever two blobs copied the
# same parent, and the branches nobody alive came from fade away.
func _rewind() -> void:
	if _tree.grown < 1.0:
		return
	phase = REWINDING
	_buttons("")
	_tree.ways = [[], []]
	_tree.meet = 0
	_hint.text = "Separate lines"
	joined = [[sim_time, _tree.lines_at(sim_time)]]
	_count.text = str(joined[0][1])
	say("Going back in time... every time two lines join, two blobs copied the same parent.", "hourglass")
	_scan_tween = create_tween().set_ignore_time_scale(true)
	_scan_tween.tween_method(_scan_to, sim_time, 0.0, 6.5)
	_scan_tween.tween_callback(_rewound)

func _scan_to(t: float) -> void:
	_tree.scan = t
	var n := _tree.lines_at(t)
	if n < joined[-1][1]:
		joined.append([t, n])
		_count.text = str(n)
		_count.pivot_offset = _count.size * 0.5
		_count.scale = Vector2.ONE * 1.5
		create_tween().set_ignore_time_scale(true).tween_property(_count, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		FxBits.burst(_tree, _count_spot(t), "spark", FamilyView.ICE, 40.0)

# Where the newest join happened, for the sparkle.
func _count_spot(t: float) -> Vector2:
	var best := _tree.size * 0.5
	var near := INF
	for id in _tree.keep:
		var d := absf(people[id]["born"] - t)
		if d < near:
			near = d
			best = _tree.spot(id if people[id]["from"] == 0 else people[id]["from"])
	return best

func _rewound() -> void:
	_tree.scan = 0.0
	phase = DECIDE
	var n := families_left()
	_hint.text = "Families left"
	_count.text = "%d of %d" % [n, FOUNDERS]
	if n == 1:
		_buttons("See the results")
		say("One founder is the ancestor of everybody's color. Seven others were alive back then too. Their lines just ended.", "trophy")
	else:
		_buttons("See the results", true)
		say("%d lines are left at the start, so %d founders still have family. Let it run longer and it always comes down to [b]one[/b]." % [n, n], "tree")

func keep_going() -> void:
	if phase != DECIDE:
		return
	_close_tree()
	phase = RUNNING
	stop_at = LAST_STOP
	_buttons("")
	hold(false)
	update_tracker()
	say("Off they go again. Time stops when only one family is left.")

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _summary() -> Dictionary:
	var n := families_left()
	var half := ""
	if joined.size() >= 2 and joined[-1][1] == 1:
		half = "\n\nThe last two lines took the longest to join. That's normal: with only two left, it takes a lot of luck for them to copy the same parent."
	if n == 1:
		var f: int = people[_tree.alive()[0]]["family"]
		return {"title": "Everybody comes from founder %d!" % f, "picture": "tree",
			"words": "Go back far enough and all the lines join in one blob.\n\nIt wasn't the only blob alive, and it wasn't the best one. The other seven families ran out of luck." + half}
	return {"title": "%d of 8 families made it!" % n, "picture": "tree",
		"words": "The other %d ended, one unlucky blob at a time. No founder was better than another.\n\nTheir lines would join too, further back than this run goes. In a small group that doesn't take long." % (FOUNDERS - n)}

func _results() -> Array:
	var box := LabUI.column(6)
	box.add_child(LabUI.heading("The eight founders", 18))
	var line := LabUI.row(2)
	var left: Dictionary = {}
	for id in people:
		if people[id]["died"] < 0.0:
			left[people[id]["family"]] = left.get(people[id]["family"], 0) + 1
	for f in range(1, FOUNDERS + 1):
		var c := LabUI.column(-2)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var here: bool = left.has(f)
		var s := LearnSprite.make(LabUI.BLOB_PICS[people[f]["color"]] if here else LabUI.BLOB_PICS[people[f]["color"]].replace("blob", "puddle").trim_suffix("1"), 56)
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		s.modulate.a = 1.0 if here else 0.55
		c.add_child(s)
		var w := Look.label(str(left.get(f, 0)), 19, Look.AMBER if here else Look.DIM, 900)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(w)
		line.add_child(c)
	box.add_child(line)
	box.add_child(LabUI.wrapped("How many blobs alive at the end carry each founder's color gene.", 14, Look.DIM))
	return [box]

func _facts() -> Array:
	var deep := 0
	for id in people:
		if people[id]["died"] < 0.0:
			deep = maxi(deep, _mini.line_of(id).size() - 1)
	return [["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"],
		["heart", str(deep), "parents back to a founder, on the longest line"], ["blob", "%d of 8" % families_left(), "families left"]]

func finish(outcome: Dictionary) -> void:
	super.finish(outcome)
	_buttons("")
	_mini.now = maxf(sim_time, 20.0)
	_mini.arrange()

func run_again() -> void:
	hold(false)
	super.run_again()

func _check() -> Dictionary:
	return {"ask": "All the blobs got their color from founder 3. What were the other founders?",
		"picks": [["blob-r1", "Weaker than founder 3"], ["coin", "Less lucky, for this gene"], ["question", "Never really there"]], "right": 1,
		"why": "Every founder had the same chance. Their lines ended when, by luck, nobody copied their color. They may still be ancestors through other genes."}

func _how() -> Array:
	return [
		LearnKit.heading("How the dish works"),
		LearnKit.trio([
			["blob-r1@60 blob-g1@60 blob-y1@60", "8 founders", "Two of each color. Every founder has its own number."],
			["coin", "One color parent", "A baby copies its color and its number from one random parent."],
			["tree", "The tree", "Every blob that ever lived is written down."],
		], 92),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Watch the family numbers. Some will disappear.\n[b]2.[/b]  When time stops, pick a blob and trace its color back, parent by parent. Then pick a second one and find where they [b]meet[/b].\n[b]3.[/b]  Rewind everybody at once. If more than one family is left, keep going until there's only one.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Drift looks messy when you watch it forward. Backward, it's simple. Every blob got its color from one parent, so each color has a single line going back in time.", 19),
		LearnKit.rich("Now and then, two of those lines lead to the same parent. They [b]join[/b], and from there back they're one line. Lines can join, but going back they never split. So sooner or later only one is left.", 19),
		LearnKit.chart_families(),
		LearnKit.note("The average of 400 dishes with 8 founders. Your own run will drop in steps."),
		LearnKit.big("Families vanish quickly at first. The [b]last two[/b] take about half of the whole wait."),
		LearnKit.rich("Biologists call this the [b]coalescent[/b]. \"Coalesce\" means to come together. They use it to work out from living animals how big a group was long ago: in a small group the lines join quickly, in a big one they take ages.", 19),
		LearnKit.heading("One gene isn't the whole family"),
		LearnKit.rich("This tree follows one gene. You have two parents, four grandparents and eight great-grandparents, but each copy of a gene came to you along just one path. Another gene would draw another tree, with another founder at the bottom.", 19),
		LearnKit.beside("magnifier", "A small piece of your DNA, the mitochondrial kind, comes only from mothers. Trace it back for everybody alive and all the lines meet in one woman in Africa. She's nicknamed [b]Mitochondrial Eve[/b]. She wasn't the first woman or the only one. Lots of others lived then, and we have genes from many of them. Her line is just the one that never broke.", true, 130),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["UConn: the coalescent", "https://darwin.eeb.uconn.edu/eeb348-notes/coalescent.html"],
			["UC San Diego: who was Mitochondrial Eve?", "https://pages.ucsd.edu/~dkjordan/resources/clarifications/MitochondrialEve.html"],
		]),
	]
