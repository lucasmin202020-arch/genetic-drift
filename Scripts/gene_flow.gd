extends TwoDishes

# LESSON 5: GENE FLOW
# Two dishes joined by a wide glass bridge. Posts block the bridge, then pop
# down and up on a timer. A blob belongs to whichever side it is standing on,
# so every crossing really does move its genes to the other group.

const SEALED_FOR := 15.0
const OPEN_FOR := 15.0
const SHUT_FOR := 16.0
const MIDDLE := Vector2(425, 350)
const APART := 212.5                 # each dish's center, left and right of the middle
const DOOR := 156.0                  # half the height of the opening: 60% of the dish
const GAP := 31.0
const POSTS := 9

var gate_open := false
var gate_wait := 0.0
var opened := 0                      # times the gate has opened
var crossed := 0
var peak_gap := 0.0
var _gate: CollisionShape2D
var _posts: Array = []
var _gate_line: Label
var _gap_line: Label
var _cross_line: Label
var _graph: LabGraph
var _said: Dictionary = {}

func _plan() -> void:
	dishes = [
		LabDish.tray(MIDDLE - Vector2(APART, 0)).holds(20, [5, 5, 5], "West", Color("ffc85c")),
		LabDish.tray(MIDDLE + Vector2(APART, 0)).holds(20, [5, 5, 5], "East", Color("c5b2ff")),
	]
	young_scale = 0.075
	adult_scale = 0.11
	lifespan = 32.0
	time_limit = 175.0
	wide_title = true

func _title() -> String: return "Gene Flow"
func _question() -> String: return "What happens when two separate groups start mixing?"
func _takeaway() -> String: return "Apart, groups drift apart. [b]A few visitors[/b] pull them back together."
func _start_picture() -> String: return "gate-open"

# ---------------------------------------------------------------------------
#  THE GLASS BRIDGE
# ---------------------------------------------------------------------------
func _build_dishes() -> void:
	# one picture: two dishes already joined by the bridge
	var art := Vector2(920, 660)
	lab.add_picture("pair-back.png", Rect2(MIDDLE - art * 0.5, art), -12.0, -30)
	lab.add_picture("pair-front.png", Rect2(MIDDLE - art * 0.5, art), 14.0, 30)
	dishes[0].build_walls(self, 1, DOOR)
	dishes[1].build_walls(self, -1, DOOR)
	for side in [-1.0, 1.0]:
		_block(Vector2(MIDDLE.x, MIDDLE.y + side * (DOOR + 30.0)), Vector2(GAP + 14.0, 60.0))
	_gate = _block(MIDDLE, Vector2(GAP, DOOR * 2.0)).get_child(0)
	for i in range(POSTS):
		var p := lab.add_prop("post", MIDDLE + Vector2(0, lerpf(-DOOR + 18.0, DOOR - 6.0, float(i) / float(POSTS - 1))), 0.62, 6)
		p.clickable = false
		_posts.append(p)

func _block(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	body.add_child(c)
	body.position = at
	add_child(body)
	return body

func set_gate(on: bool, at_once: bool = false) -> void:
	gate_open = on
	_gate.set_deferred("disabled", on)
	for i in range(_posts.size()):
		var p: LabProp = _posts[i]
		var to := -0.97 if on else 0.0
		p.visible = true
		if at_once:
			p.squash = to
			continue
		var tw := p.create_tween()
		tw.tween_interval(0.045 * absf(float(i) - float(POSTS - 1) * 0.5))
		if on:
			tw.tween_property(p, "squash", 0.18, 0.10)
			tw.tween_property(p, "squash", to, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(p.hide)
		else:
			tw.tween_property(p, "squash", to, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _on_new_run() -> void:
	crossed = 0
	opened = 0
	peak_gap = 0.0
	gate_wait = 0.0
	_said = {}
	_graph.clear_samples()
	set_gate(false, true)

func _process(delta: float) -> void:
	super._process(delta)
	if not simulation_running or ended:
		return
	_run_gate(delta)
	# whoever stands in a dish belongs to it
	for b in blobs:
		if is_instance_valid(b) and not b.is_dying:
			var now := 0 if b.global_position.x < MIDDLE.x else 1
			if b.dish != now:
				b.dish = now
				crossed += 1
				if b.view:
					b.view.pop(0.8)
	_show_lines()

func _run_gate(delta: float) -> void:
	if sim_time < SEALED_FOR:
		return
	gate_wait -= delta
	if gate_wait > 0.0:
		return
	set_gate(not gate_open)
	gate_wait = OPEN_FOR if gate_open else SHUT_FOR
	if gate_open:
		opened += 1
		_graph.bands.append({"from": sim_time, "to": INF, "color": Color(0.36, 0.92, 0.55, 0.20)})
	elif not _graph.bands.is_empty():
		_graph.bands[-1]["to"] = sim_time

# How different the two mixes are. 0 = the same, 100 = no color in common.
func gap() -> float:
	if alive_in(0).is_empty() or alive_in(1).is_empty():
		return 0.0
	return apart(shares_in(0), shares_in(1))

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _build_body() -> void:
	for i in range(2):
		bars.append(_strip_block(dishes[i].title, dishes[i].accent))
	_gap_line = panel.section("0% different")
	_graph = LabGraph.make(90, [Color("ffc85c")], [""])
	_graph.grow_until = GROW_UP
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(_graph)
	_gate_line = Look.label("", 15, Look.TEXT, 800)
	_cross_line = Look.label("", 15, Look.TEXT, 800)
	var foot := LabUI.row(6)
	foot.add_child(_gate_line)
	foot.add_child(LabUI.spring())
	foot.add_child(_cross_line)
	panel.body.add_child(foot)

func update_tracker() -> void:
	super.update_tracker()
	_show_lines()

# Visitors can push a dish over its limit for a while, so only the count shows.
func room() -> int:
	return 0

func _show_lines() -> void:
	_gap_line.text = "The dishes are %d%% different" % int(round(gap()))
	_cross_line.text = "%d crossed" % crossed
	if sim_time < SEALED_FOR:
		_gate_line.text = "Shut for %ds" % int(ceil(SEALED_FOR - sim_time))
		_gate_line.add_theme_color_override("font_color", Color("ff9a8c"))
	else:
		_gate_line.text = ("Open for %ds" if gate_open else "Shut for %ds") % int(ceil(gate_wait))
		_gate_line.add_theme_color_override("font_color", Color("8fe59a") if gate_open else Color("ff9a8c"))

func _take_sample() -> void:
	super._take_sample()
	var g := gap()
	if not gate_open:
		peak_gap = maxf(peak_gap, g)
	if _graph:
		_graph.add_sample(sim_time, [g])

# ---------------------------------------------------------------------------
#  WORDS
# ---------------------------------------------------------------------------
func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "Two dishes", "15 blobs in each, 5 of every color."],
			["gate-shut", "One bridge", "Shut at first. Then it keeps opening and closing."],
		], 116),
		LearnKit.rich("The graph shows how [b]different[/b] the two dishes are. 0% means the same mix. 100% means they share no color at all.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "While the bridge is shut, the two dishes...",
			"picks": [["", "stay alike"], ["", "drift apart"]],
			"reply": func(k): return [1 if k == 1 else 0, "Cut off, they reached [b]%d%%[/b] different." % int(round(peak_gap))]},
		{"ask": "And after it opens?",
			"picks": [["", "They get more alike"], ["", "Even more different"]],
			"reply": func(k): return [1 if k == 0 else 0, "Visitors usually mix the two groups back together."]},
		{"ask": "A color dies out in one dish. Can it return?",
			"picks": [["", "Never"], ["gate-open", "Yes, over the bridge"]],
			"reply": func(k): return [1 if k == 1 else 0, "One visitor with that color is enough to bring it back."]},
	]

func _narrate() -> void:
	if not _said.has("shut") and sim_time > GROW_UP + 1.0:
		_said["shut"] = true
		say("The bridge is shut. Both dishes started the same, so watch the line climb as they drift apart.")
	elif opened >= 1 and not _said.has("open"):
		_said["open"] = true
		say("The bridge is open! A blob that crosses has its babies on the new side.")
	elif opened >= 2 and crossed >= 3 and not _said.has("mix"):
		_said["mix"] = true
		say("%d crossings so far. Look at the line in the green parts of the graph. A few visitors go a long way." % crossed)

func _check_end() -> void:
	if sim_time >= time_limit:
		finish(_verdict())

func _verdict() -> Dictionary:
	var end := int(round(gap()))
	var top := int(round(peak_gap))
	var out := {"title": "%d crossings, one mixed group" % crossed, "picture": "gate-open",
		"words": "With the bridge shut the dishes got as far as %d%% different. They finished %d%% different.\n\nEvery blob that crossed carried its color over and had babies there. That's [b]gene flow[/b], and it undoes what drift does." % [top, end]}
	if crossed == 0:
		out["title"] = "Nobody crossed!"
		out["picture"] = "gate-shut"
		out["words"] = "The bridge opened, but no blob found its way over, so the dishes stayed separate the whole time. Try it again."
	elif end >= top:
		out["title"] = "Still drifting apart!"
		out["words"] = "The dishes finished %d%% different, even with %d crossings. Drift can win for a while. Usually the visitors pull the two groups back together, so try another run." % [end, crossed]
	return out

func _facts() -> Array:
	return [["chart", "%d%%" % int(round(peak_gap)), "most different, while shut"], ["chart", "%d%%" % int(round(gap())), "different at the end"],
		["blob", str(crossed), "crossings"], ["egg", str(births), "babies born"]]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["dish-mix", "West and East", "15 blobs each, 5 of every color, room for 20."],
			["gate-shut", "Shut for 15 seconds", "Then the posts drop and rise about every 15 seconds."],
			["gate-open", "Crossing over", "A blob belongs to the side it's standing on."],
		], 104),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  While the bridge is shut, watch the line climb.\n[b]2.[/b]  When it opens, watch for crossings and see what the line does.\n[b]3.[/b]  At the end, compare the highest point with where it finished.", 19),
		LearnKit.beside("magnifier", "Green on the graph means the bridge was open.", true, 96),
	]

func _why() -> Array:
	return [
		LearnKit.rich("[b]Gene flow[/b] is what happens when genes move from one group to another: an animal wanders over, a seed blows in, pollen rides on a bee. The newcomer has babies, and its genes stay.", 19),
		LearnKit.trio([
			["coin", "Drift", "Pulls separate groups apart, each on its own random path."],
			["gate-open", "Gene flow", "Mixes them back together."],
		], 100),
		LearnKit.chart_gate(),
		LearnKit.note("The average of 600 pairs of groups. Your single run will be a lot bumpier than this."),
		LearnKit.big("About [b]one visitor per generation[/b] is enough to keep two groups alike."),
		LearnKit.rich("Sewall Wright worked that out in 1931, and it barely depends on how big the groups are. Groups have to be cut off almost completely before drift can pull them far apart. That's why oceans and mountains matter so much, and busy roads too.", 19),
		LearnKit.beside("cheetah", "People have used this on purpose. In 1995, eight female pumas from Texas were brought to Florida, where only a few dozen panthers were left and many were sick from inbreeding. The visitors had cubs, and the group got healthier and grew.", true, 140),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Berkeley: Gene flow", "https://evolution.berkeley.edu/gene-flow-details"],
			["Johnson 2010: saving the Florida panther", "https://doi.org/10.1126/science.1192891"],
		]),
	]
