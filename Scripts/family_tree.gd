extends DriftLab

# LESSON 8: FAMILY TREE
# Eight founders, each with a number. Every baby copies its color from one of
# its two parents and gets that parent's family number too, so the number shows
# which founder's color gene a blob carries. The run is written down. Then time
# stops, the player picks two relatives and drags time backwards: the dish
# itself plays in reverse (lab/time_travel.gd), and babies shrink back into the
# parent they copied, until the two are one and the same blob.
#
# This follows ONE gene. A blob has two parents and many ancestors, but its
# color came down a single line. That is what biologists call a gene tree, and
# the joining of its lines is the coalescent.

enum {RUNNING, PICK_ONE, PICK_TWO, BACK_TWO, MET, BACK_ALL, DECIDE}

const FOUNDERS := 8
const FIRST_STOP := 45.0
const LAST_STOP := 1200.0
const REWIND_SECONDS := 8.0          # when the lab drags time for you

var people: Dictionary = {}
var phase := RUNNING
var stop_at := FIRST_STOP
var meet_at := -1.0                  # when the two picked blobs were still one
var joined: Array = []               # [seconds, how many lines]
var travel: TimeTravel
var _next_id := 0
var _mini: FamilyView
var _count: Label
var _hint: Label
var _go_button: Button
var _more_button: Button
var _tags: NameTags
var _bar: TimeBar
var _lost: Dictionary = {}
var _drag: Tween
var _seek_time := 0.0
var _notes := 0

func _plan() -> void:
	dishes = [LabDish.round_dish(Vector2(DISH_AT.x, 322), 336).holds(FOUNDERS, [2, 2, 2, 2])]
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
			["hourglass", "Then you rewind", "Drag time backwards and watch the babies go back into their parents."],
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
		{"ask": "Go back in time with two blobs. Do they ever share an ancestor?",
			"picks": [["tree", "Sooner or later"], ["", "Not always"]],
			"reply": func(k): return [1 if k == 0 else 0, "[b]Sooner or later[/b] they do. Sometimes it was before this run even started."]},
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
	travel = TimeTravel.make(self)
	travel.picked.connect(_on_picked)
	travel.went_home.connect(_on_went_home)
	_tags = NameTags.new()
	_tags.lab = self
	_tags.z_index = 46
	add_child(_tags)
	_bar = TimeBar.make()
	_bar.position = Vector2(DISH_AT.x - _bar.size.x * 0.5, 570)
	_bar.dragged.connect(func(v: float):
		_stop_drag()
		_go_to(v))
	hud_root().add_child(_bar)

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
	_back_to_now()
	people = {}
	travel.people = people
	phase = RUNNING
	stop_at = FIRST_STOP
	meet_at = -1.0
	joined = []
	_notes = 0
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
	people[id] = {"id": id, "color": b.color_trait, "family": family, "born": sim_time, "died": -1.0, "from": from, "other": other, "path": PackedVector3Array()}
	travel.write(id, b)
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
		while float(_notes + 1) * TimeTravel.STEP <= sim_time:
			_notes += 1
			for b in _alive():
				if b.has_meta("family") and people[b.get_meta("id")]["born"] < float(_notes) * TimeTravel.STEP:
					travel.write(b.get_meta("id"), b)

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
#  GOING BACK
# ---------------------------------------------------------------------------
func can_touch() -> bool:
	return super.can_touch() and phase == RUNNING

func can_pause() -> bool:
	return super.can_pause() and phase == RUNNING

# The numbers on tape: on the real blobs, or on the ones from the past.
func tagged() -> Array:
	var out: Array = []
	if travel.on:
		for id in travel.bodies():
			if travel.alive_at(id, travel.t):
				var b = travel.bodies()[id]
				out.append({"id": id, "family": people[id]["family"], "at": b.global_position, "r": b.view_radius()})
		return out
	for b in _alive():
		if b.has_meta("family"):
			out.append({"id": b.get_meta("id"), "family": b.get_meta("family"), "at": b.global_position, "r": b.view_radius()})
	return out

func _stop_time() -> void:
	stop_rush()
	hold(true)
	touch.clear()
	for b in blobs:
		if not is_instance_valid(b):
			continue
		if b.is_dying and people[b.get_meta("id")]["died"] < 0.0:
			people[b.get_meta("id")]["died"] = sim_time
		b.visible = false
	_mini.arrange()
	_mini.now = sim_time
	_mini.scan = sim_time
	travel.open(sim_time)
	_bar.open(sim_time)
	if stop_at > FIRST_STOP or _relatives().is_empty():
		_start_everybody()
		return
	phase = PICK_ONE
	_hint.text = "Pick two relatives"
	_count.text = "0 of 2"
	_buttons("")
	travel.picking = true
	travel.hints = _relatives()
	say("Time stopped! Some blobs have the same family number. [b]Click one of the glowing blobs.[/b]", "hourglass")

# Blobs alive now with somebody else of their family around.
func _relatives(not_this: int = 0) -> Array:
	var now := travel.today()
	return now.filter(func(id):
		if id == not_this or not_this != 0 and people[id]["family"] != people[not_this]["family"]:
			return false
		return now.any(func(o): return o != id and people[o]["family"] == people[id]["family"]))

func _on_picked(id: int) -> void:
	if not travel.hints.has(id):
		say("Nobody else has number %d." % people[id]["family"] + " Click a glowing one." if phase == PICK_ONE else "Family %d is a different family. Click one with number %d." % [people[id]["family"], people[travel.pair[0]]["family"]], LabUI.BLOB_PICS[people[id]["color"]])
		return
	travel.pair.append(id)
	FxBits.burst(travel, travel.spot(id), "spark", TimeTravel.GOLD if phase == PICK_ONE else TimeTravel.ICE, 50.0)
	travel.show_at(travel.t)
	_count.text = "%d of 2" % travel.pair.size()
	if phase == PICK_ONE:
		phase = PICK_TWO
		travel.hints = _relatives(id)
		say("Family %d. Now click another blob with number %d." % [people[id]["family"], people[id]["family"]], LabUI.BLOB_PICS[people[id]["color"]])
		return
	phase = BACK_TWO
	travel.picking = false
	travel.hints = []
	meet_at = travel.meeting_time(travel.pair[0], travel.pair[1])
	_mini.ways = travel.pair.map(func(x): return _mini.line_of(x))
	_hint.text = "Going back"
	_bar.wake()
	_buttons("Rewind for me")
	say("They got their color from the same ancestor. Which one? [b]Drag the hourglass to the left[/b] and watch your two blobs.", "hourglass")

# Every move through time ends up here: dragging, clicking and the button.
func _go_to(at: float) -> void:
	if phase == PICK_ONE or phase == PICK_TWO or not travel.on:
		return
	travel.show_at(at)
	_bar.show_time(at)
	_mini.scan = at
	var here := travel.people.keys().filter(func(id): return travel.alive_at(id, at)).size()
	panel.show_stats(here, FOUNDERS, at, people.values().filter(func(p): return p["from"] != 0 and p["born"] <= at).size(),
		people.values().filter(func(p): return p["died"] >= 0.0 and p["died"] <= at).size())
	if phase == BACK_TWO:
		_count.text = LabUI.clock(at)
		if at <= meet_at:
			_they_meet()
	elif phase == BACK_ALL:
		var n := travel.carriers(at).size()
		if joined.is_empty() or n < joined[-1][1]:
			joined.append([at, n])
			_bounce(_count)
		_count.text = "%d of %d" % [travel.carriers(at).size(), here]
		if at <= 0.05:
			_at_the_start()

func _bounce(l: Label) -> void:
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 1.5
	create_tween().set_ignore_time_scale(true).tween_property(l, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_went_home(id: int, _parent: int) -> void:
	if phase == BACK_TWO:
		say("Back at %s, the %s blob wasn't born yet. So its light jumps to the [b]parent it copied its color from[/b]." % [LabUI.clock(people[id]["born"]),
			"gold" if _mini.ways[0].has(id) else "ice blue"], "hourglass")

func _they_meet() -> void:
	phase = MET
	_stop_drag()
	var id := travel.ancestor(travel.pair[0], meet_at)
	var at := travel.spot(id)
	FxBits.burst(travel, at, "glow", Color("ffe9a0"), 80.0)
	FxBits.burst(travel, at, "ring", Color.WHITE, 70.0)
	LabFloat.words(travel, Vector2(clampf(at.x, 250.0, 600.0), maxf(at.y - 60.0, 90.0)), "They're the same blob!", 32, Color.WHITE)
	_hint.text = "Shared ancestor"
	_count.text = LabUI.clock(meet_at)
	_buttons("Now rewind everybody")
	say("Both lights sit on [b]one blob[/b]. Your two blobs carry copies of its color, so it's their [b]shared ancestor[/b].", LabUI.BLOB_PICS[people[id]["color"]])

func press_go() -> void:
	match phase:
		BACK_TWO:
			_drag_to(maxf(meet_at, 0.0))
		MET:
			_start_everybody()
		BACK_ALL:
			_drag_to(0.0)
		DECIDE:
			finish(_summary())

func _start_everybody() -> void:
	phase = BACK_ALL
	_stop_drag()
	travel.picking = false
	travel.hints = []
	travel.everybody = true
	_mini.ways = []
	joined = []
	_go_to(sim_time)
	_bar.wake()
	_hint.text = "Ancestors"
	_buttons("Rewind for me")
	say("Now all %d are lit. Drag time back again. A [b]gray[/b] blob has no family left today. A number shows how many of today's blobs come from that one." % travel.today().size(), "hourglass")

func _stop_drag() -> void:
	if _drag:
		_drag.kill()
	_drag = null

func _drag_to(at: float) -> void:
	_stop_drag()
	_drag = create_tween().set_ignore_time_scale(true)
	_drag.tween_method(_go_to, travel.t, at, maxf(1.0, REWIND_SECONDS * (travel.t - at) / FIRST_STOP * (FIRST_STOP / maxf(sim_time, FIRST_STOP))))

func _at_the_start() -> void:
	phase = DECIDE
	_stop_drag()
	var n := families_left()
	var lit := travel.carriers(0.0)
	for id in lit:
		FxBits.burst(travel, travel.spot(id), "glow", Color("ffe9a0"), 70.0)
	if n == 1:
		_buttons("See the results")
		say("All 8 founders are here, but only [b]one[/b] is an ancestor of today's colors. The other seven lines ended along the way.", "trophy")
	else:
		_buttons("See the results", true)
		say("All 8 founders are here, but only [b]%d[/b] still have family today. Let it run longer and it always comes down to [b]one[/b]." % n, "tree")

func _back_to_now() -> void:
	_stop_drag()
	travel.close()
	_bar.close()
	_mini.scan = -1.0
	_mini.ways = []

func keep_going() -> void:
	if phase != DECIDE:
		return
	_back_to_now()
	for b in blobs:
		if is_instance_valid(b):
			b.visible = true
	phase = RUNNING
	_hint.text = "Families left"
	stop_at = LAST_STOP
	_buttons("")
	hold(false)
	update_tracker()
	rushing = true
	_rush_for = 0.0
	panel.show_rush(true)
	say("[b]Fast-forward![/b] Same blobs, same rules, just quicker. Time stops when only one family is left.", "rocket")

func _rush(delta: float) -> void:
	_rush_for += delta / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = lerpf(3.0, clampf(Engine.get_frames_per_second() * 0.3, 3.0, 12.0), clampf(_rush_for / 3.0, 0.0, 1.0))
	Engine.physics_ticks_per_second = int(Engine.time_scale * 20.0)
	Engine.max_physics_steps_per_frame = 16

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _summary() -> Dictionary:
	var n := families_left()
	var half := ""
	if joined.size() >= 2 and joined[-1][1] == 1:
		half = "\n\nThe last two lines took the longest to join. That's normal: with only two left, it takes a lot of luck for them to copy the same parent."
	if n == 1:
		var f: int = people[travel.today()[0]]["family"]
		return {"title": "Everybody comes from founder %d!" % f, "picture": "tree",
			"words": "Go back far enough and all the lines join in one blob.\n\nIt wasn't the only blob alive, and it wasn't the best one. The other seven families ran out of luck." + half}
	return {"title": "%d of 8 families made it!" % n, "picture": "tree",
		"words": "The other %d ended, one unlucky blob at a time. No founder was better than another.\n\nThe families still here would join up too, further back than this run goes. In a small group that doesn't take long." % (FOUNDERS - n)}

func _results() -> Array:
	if _alive().is_empty():
		return []
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", LabUI.inset(14))
	var tree := FamilyView.new()
	tree.big = true
	tree.people = people
	tree.now = maxf(sim_time, 1.0)
	tree.scan = 0.0
	tree.custom_minimum_size = Vector2(0, 290)
	tree.arrange()
	frame.add_child(tree)
	return [LabUI.heading("The whole run in one drawing", 18), frame,
		LabUI.wrapped("Time runs upward. Bright lines lead to the blobs alive at the end. Gray ones ended along the way.", 14, Look.DIM)]

func _facts() -> Array:
	var deep := 0
	for id in people:
		if people[id]["died"] < 0.0:
			deep = maxi(deep, _mini.line_of(id).size() - 1)
	return [["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"],
		["heart", str(deep), "parents in the longest line"], ["blob", "%d of 8" % families_left(), "families left"]]

func finish(outcome: Dictionary) -> void:
	_bar.close()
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
			["hourglass", "Rewind", "The lab remembers every blob, so it can play the run backwards."],
		], 92),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Watch the family numbers. Some will disappear.\n[b]2.[/b]  When time stops, click two blobs with the same number. Then drag time backwards until both lights sit on the [b]same blob[/b].\n[b]3.[/b]  Do it again with everybody at once, all the way to the start. If more than one family is left, keep going until there's only one.", 19),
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

# ---------------------------------------------------------------------------
#  THE TIME BAR
# ---------------------------------------------------------------------------
# A long slider under the dish. Right is now, left is the start of the run.
class TimeBar extends PanelContainer:
	signal dragged(at: float)
	var _slider: LabSlider
	var _clock: Label
	var _nudge := 0.0
	static func make() -> TimeBar:
		var b := TimeBar.new()
		var s := Look.glass(20, Color(0.028, 0.115, 0.275, 0.94))
		s.set_content_margin_all(8)
		s.content_margin_left = 18
		s.content_margin_right = 18
		b.add_theme_stylebox_override("panel", s)
		b.size = Vector2(620, 66)
		b.custom_minimum_size = b.size
		b.visible = false
		var line := LabUI.row(12)
		b.add_child(line)
		line.add_child(LabUI.heading("Start", 18))
		b._slider = LabSlider.make(0.0, 1.0, 1.0, 0.0, "hourglass")
		b._slider.custom_minimum_size.y = 50
		b._slider.tooltip_text = "Drag time backwards"
		b._slider.changed.connect(func(v: float):
			b._nudge = 0.0
			b.dragged.emit(v))
		line.add_child(b._slider)
		line.add_child(LabUI.heading("Now", 18))
		b._clock = Look.label("0:00", 20, Look.AMBER, 900)
		b._clock.custom_minimum_size.x = 52
		b._clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(b._clock)
		return b
	func open(now: float) -> void:
		_slider.high = now
		show_time(now)
	# Appears, and an arrow shows which way to drag until somebody does.
	func wake() -> void:
		visible = true
		_nudge = 1.0
	func show_time(at: float) -> void:
		_slider.set_value(at)
		_clock.text = LabUI.clock(at)
		if at < _slider.high - 1.0:
			_nudge = 0.0
	func close() -> void:
		visible = false
	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()
	func _draw() -> void:
		if _nudge <= 0.0:
			return
		var k := fposmod(float(Time.get_ticks_msec()) / 1100.0, 1.0)
		var at := Vector2(_slider.position.x + _slider.size.x - 20.0 - 90.0 * k, -16.0)
		var c := Color(Look.AMBER, sin(k * PI))
		draw_polyline(PackedVector2Array([at + Vector2(12, -9), at, at + Vector2(12, 9)]), c, 5.0, true)
		draw_line(at, at + Vector2(40, 0), c, 5.0, true)
