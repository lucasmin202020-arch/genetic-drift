extends DriftEvent

# EVENT 5: HABITAT SPLIT
# A wall rises through the dish and cuts one group in two. Nobody dies, but
# from then on each side drifts by itself. Take the wall down and they mix.

const POP := 30
const OFFSET := [0.0, -0.265, -0.404]        # wall position that leaves 1/2, 1/3 or 1/4 on the left
const PART := [0.5, 0.3333, 0.25]
const PART_NAMES := ["half", "a third", "a quarter"]
const THICK := 26.0

var part := 0
var wall_up := false
var up_since := -1.0
var up_for := 0.0
var peak := 0.0
var then: Array = [[], []]                   # each side's mix the moment the wall went up
var _said_apart := false
var _wall: CollisionShape2D
var _shape: RectangleShape2D
var _posts: Array = []
var _gap_line: Label
var _graph: LabGraph
var _slider: LabSlider
var _tapes: Array = []

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [9, 9, 9])]
	young_scale = 0.085
	adult_scale = 0.125
	lifespan = 32.0
	time_limit = 240.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "Habitat Split"
func _question() -> String: return "What happens to a group that gets cut in two?"
func _takeaway() -> String: return "One group, two sides, [b]two different futures[/b]."
func _start_picture() -> String: return "gate-shut"
func _check() -> Dictionary:
	return {"ask": "A new highway cuts a forest in two. Which plan keeps the two groups of lizards alike?",
		"picks": [["gate-open", "A tunnel under the road"], ["bricks", "A higher fence"], ["", "More food on both sides"]],
		"right": 0, "why": "Lizards that cross and have babies carry their genes over. That gene flow undoes what drift does to each side."}

func _build_dishes() -> void:
	super._build_dishes()
	var body := StaticBody2D.new()
	_wall = CollisionShape2D.new()
	_shape = RectangleShape2D.new()
	_wall.shape = _shape
	_wall.disabled = true
	body.add_child(_wall)
	add_child(body)
	for i in range(18):
		var p := lab.add_prop("post", DISH_AT, 0.62, 6)
		p.clickable = false
		p.hide()
		_posts.append(p)

func wall_x() -> float:
	return dishes[0].center.x + dishes[0].half.x * float(OFFSET[part])

# Each side has its own limit once the wall is up, so only the count shows.
func room() -> int:
	return 0

func side_of(p: Vector2) -> int:
	return 0 if p.x < wall_x() else 1

func alive_on(side: int) -> Array:
	return _alive().filter(func(b): return side_of(b.global_position) == side)

func mix_on(side: int) -> Array:
	var n := [0, 0, 0]
	for b in alive_on(side):
		n[b.color_trait] += 1
	return n

func share_on(side: int) -> Array:
	var n := mix_on(side)
	var total: int = n[0] + n[1] + n[2]
	return n.map(func(c): return float(c) / float(total) * 100.0 if total > 0 else 0.0)

func room_on(side: int) -> int:
	var left := int(round(POP * float(PART[part])))
	return left if side == 0 else POP - left

# With the wall up each side fills up by itself.
func _is_full(i: int, at: Vector2) -> bool:
	if not wall_up:
		return super._is_full(i, at)
	return alive_on(side_of(at)).size() >= room_on(side_of(at))

func difference() -> float:
	if alive_on(0).is_empty() or alive_on(1).is_empty():
		return 0.0
	return apart(share_on(0), share_on(1))

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "One group", "27 blobs, 9 of each color, all mixed together."],
			["gate-shut", "A wall goes up", "Like a new river, a road or rising water."],
			["dish-r dish-b", "Two groups", "Each side drifts by itself."],
		], 92),
		LearnKit.rich("Nobody dies and nobody moves. You only decide where the wall goes, and if it ever comes down again.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "One minute after the split, the two sides are...",
			"picks": [["dish-mix", "Still alike"], ["dish-r", "Clearly different"]],
			"reply": func(k):
				if fired == 0: return []
				return [1 if (k == 1) == (peak >= 30.0) else 0, "At most they were [b]%d%%[/b] different." % int(round(peak))]},
		{"ask": "You cut off a small corner. Which side changes faster?",
			"picks": [["blob-r1", "The small side"], ["dish-mix", "The big side"]],
			"reply": func(k): return [1 if k == 0 else 0, "Usually the [b]small[/b] side. Fewer blobs means wilder luck."]},
		{"ask": "Take the wall down. What happens?",
			"picks": [["", "They stay different"], ["", "They mix again"]],
			"reply": func(k): return [1 if k == 1 else 0, "They [b]mix[/b]. But a color that died out on both sides stays gone."]},
	]

func _on_new_run() -> void:
	set_wall(false, true)
	up_for = 0.0
	peak = 0.0
	then = [[], []]
	_said_apart = false
	if _graph:
		_graph.clear_samples()
	super._on_new_run()

# ---------------------------------------------------------------------------
#  THE WALL
# ---------------------------------------------------------------------------
func set_wall(on: bool, at_once: bool = false) -> void:
	wall_up = on
	up_since = sim_time if on else -1.0
	if _slider:
		_slider.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
		_slider.modulate.a = 0.45 if on else 1.0
	var d: LabDish = dishes[0]
	var x := wall_x()
	var high: float = d.half.y * sqrt(maxf(0.0, 1.0 - pow(float(OFFSET[part]), 2.0)))
	if on:
		_shape.size = Vector2(THICK, high * 2.0 + 40.0)
		_wall.get_parent().position = Vector2(x, d.center.y)
		for b in _alive():               # step aside, nobody gets stuck in the wall
			var keep: float = THICK * 0.5 + b.view_radius() + 2.0
			if absf(b.global_position.x - x) < keep:
				b.global_position.x = x + (keep if b.global_position.x >= x else -keep)
	_wall.set_deferred("disabled", not on)
	var n := _posts.size()
	for i in range(n):
		var p: LabProp = _posts[i]
		if on:
			p.at = Vector2(x, d.center.y + lerpf(-high + 16.0, high - 4.0, float(i) / float(n - 1)))
		if at_once:
			p.hide()
			continue
		p.show()
		var tw := p.create_tween()
		tw.tween_interval(0.03 * i)
		if on:
			p.squash = -0.97
			tw.tween_property(p, "squash", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if i % 3 == 0:
				tw.parallel().tween_callback(func(): FxBits.burst(self, p.at, "dust", Color("cfe6ff"), 34.0))
		else:
			tw.tween_property(p, "squash", 0.18, 0.10)
			tw.tween_property(p, "squash", -0.97, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(p.hide)

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _build_body() -> void:
	for i in range(2):
		bars.append(_strip_block(["Left side", "Right side"][i], [Color("ffc85c"), Color("8fd0ff")][i]))
	_gap_line = panel.section("")
	_graph = LabGraph.make(90, [Color("ffc85c")], [""])
	_graph.grow_until = GROW_UP
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(_graph)
	_build_event_box()

func _build_controls() -> void:
	_slider = add_slider("Left side gets", 0, 2, part, "gate-shut", func(v): return PART_NAMES[int(v)])
	_slider.changed.connect(func(v: float):
		if not wall_up:
			part = int(v)
			update_tracker())

func update_tracker() -> void:
	for i in range(2):
		var n := mix_on(i)
		var s := share_on(i)
		bars[i]["tubes"][0].show_counts(n)
		for c in range(3):
			bars[i]["texts"][c][0].text = "%d%%" % int(round(s[c]))
			bars[i]["texts"][c][1].text = str(n[c])
	_gap_line.text = "The sides are %d%% different" % int(round(difference()))

func _take_sample() -> void:
	super._take_sample()
	if _graph:
		_graph.add_sample(sim_time, [difference()])
	if wall_up:
		peak = maxf(peak, difference())

func _button() -> Array:
	return ["gate-open", "Take it down"] if wall_up else ["gate-shut", "Raise the wall" if fired == 0 else "Raise it again"]

func _repeat() -> int: return AGAIN_ANYTIME
func _one_color_ends_it() -> bool: return true

func _fire() -> void:
	if wall_up:
		up_for += sim_time - up_since
		_graph.bands[-1]["to"] = sim_time
		note("Wall down, with the sides %d%% different" % int(round(difference())))
		set_wall(false)
	else:
		then = [share_on(0), share_on(1)]
		_said_apart = false
		set_wall(true)
		_graph.bands.append({"from": sim_time, "to": INF, "color": Color(1.0, 0.45, 0.36, 0.20)})
		note("Wall up: %d blobs on the left, %d on the right" % [alive_on(0).size(), alive_on(1).size()])

func _ready_line() -> String:
	return "One big mixed group. Decide where the wall goes, then raise it."

func _fired_line() -> String:
	if wall_up:
		return "Cut in two! Babies only join the side they're born on now. Watch the line."
	return "The wall is gone, so the two sides can mix again. Watch the line drop."

func _narrate() -> void:
	if wall_up and not _said_apart and difference() >= 40.0:
		_said_apart = true
		say("The two sides are %d%% different, and all that happened was a wall. Leave it, or take it down?" % int(round(difference())))

func _check_end() -> void:
	if wall_up and mix_on(0).count(0) >= 2 and mix_on(1).count(0) >= 2 and sim_time > up_since + 5.0:
		finish(_summary())
		return
	super._check_end()

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _summary() -> Dictionary:
	var gap := int(round(difference()))
	var a := share_on(0)
	var b := share_on(1)
	var out := {"title": "%d%% different!" % gap, "picture": "gate-shut",
		"words": "It was one group with one mix. A wall went up, and each side got its own lucky and unlucky moments.\n\nNobody was better and nobody died from the wall. Give it enough time and two cut-off groups can become so different that they turn into [b]two species[/b]."}
	if wall_up and a.max() >= 99.9 and b.max() >= 99.9:
		out["title"] = "%s on one side, %s on the other!" % [NAMES[a.find(a.max())], NAMES[b.find(b.max())].to_lower()]
		if a.find(a.max()) == b.find(b.max()):
			out["title"] = "Both sides went %s!" % NAMES[a.find(a.max())].to_lower()
			out["words"] = "Both sides ended up with the same color, by luck. That happens about one time in three with three equal colors.\n\nRun it again and they'll probably split differently."
	elif not wall_up:
		out["title"] = "Back together, %d%% different" % gap
		out["picture"] = "gate-open"
		out["words"] = "With the wall up, the sides got as far as %d%% apart. Then it came down, and blobs wandering across mixed them again.\n\nThat's gene flow. It only works while the two groups can still have babies together." % int(round(peak))
	return out

func _results() -> Array:
	if fired == 0 or then[0].is_empty():
		return super._results()
	return [
		LabCompare.between(then[0], share_on(0), "Left side", Color("ffc85c"), "Split", "Now", true),
		LabCompare.between(then[1], share_on(1), "Right side", Color("8fd0ff"), "Split", "Now", true)]

func _facts() -> Array:
	if fired == 0:
		return super._facts()
	var up := up_for + (sim_time - up_since if wall_up else 0.0)
	return [["divide", LabUI.clock(up), "with the wall up"], ["chart", "%d%%" % int(round(peak)), "most different"],
		["blob", "%d and %d" % [alive_on(0).size(), alive_on(1).size()], "blobs left and right"], ["egg", str(births), "babies born"]]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["dish-mix", "One group", "27 blobs with room for 30. Everybody can meet everybody."],
			["gate-shut", "The wall", "Cuts the dish in two. Each side fills up by itself."],
			["gate-open", "Take it down", "The same button removes it, as often as you like."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Raise the wall in the middle. Watch the line for a minute.\n[b]2.[/b]  Take it down and watch the line drop.\n[b]3.[/b]  Run it again with only a quarter on the left. Which side changes faster?", 19),
		LearnKit.beside("magnifier", "Red on the graph means the wall was up.", true, 90),
	]

func _why() -> Array:
	return [
		LearnKit.rich("A river changes course, a road gets built, the sea rises. One group becomes two, and genes stop moving between them. Biologists call this [b]habitat fragmentation[/b].", 19),
		LearnKit.trio([
			["dish-mix", "Before", "One big group, with a slow drift."],
			["dish-r dish-b", "After", "Two smaller groups, each with its own faster drift."],
		], 104),
		LearnKit.big("Splitting a group makes [b]two small ones[/b], and small groups drift fast."),
		LearnKit.beside("cheetah", "Southern California's mountain lions live this. Freeways cut the hills around Los Angeles into pieces, and the lions trapped in the smallest pieces have some of the lowest genetic variety ever measured in their species. In December 2026 a huge wildlife bridge opened over the 101 freeway so they can meet again.", true, 150),
		LearnKit.rich("If the split lasts long enough, the two sides collect so many differences that they can't have babies together anymore. That's one of the main ways new species begin.", 19),
		LearnKit.beside("coin", "Drift isn't alone in real life. The two sides also get different mutations, and the places themselves may favor different traits.", true, 100),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["National Park Service: Mountain lions and genetic diversity", "https://www.nps.gov/articles/mountain-lions-face-loss-of-genetic-diversity.htm"],
			["Berkeley: Gene flow", "https://evolution.berkeley.edu/gene-flow-details"],
			["Wikipedia: Habitat fragmentation", "https://en.wikipedia.org/wiki/Habitat_fragmentation"],
		]),
	]
