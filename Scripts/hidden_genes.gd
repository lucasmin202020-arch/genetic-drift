extends DriftLab

# LESSON 9: HIDDEN GENES
# The only lab where a blob carries TWO copies of the color gene, one from each
# parent. Red shows if there is at least one red copy, so blue can hide. The
# player works that out by hand on the Gene Bench first. Then the dish runs, and
# drift moves the hidden copies around like it moves everything else.
#
# Neither copy helps or hurts a blob, so nothing here is selection.

const RED := 0
const BLUE := 2
const POP := 12
# how many blobs start with each pair: red+red, red+blue, blue+blue
const START := [[[RED, RED], 8], [[RED, BLUE], 3], [[BLUE, BLUE], 1]]

static var practiced := false

var xray := false
var gone_since := -1.0               # when the last blue blob disappeared
var longest_gone := 0.0
var comebacks := 0
var blue_lost_at := -1.0
var history: Array = []              # [seconds, % blue blobs, % blue genes]
var _tags: BeadTags
var _see: LabBar
var _see_text: Array = []
var _inside: LabBar
var _inside_text: Array = []
var _inside_box: Control
var _xray_button: Button
var _graph: LabGraph
var _asked := false

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [11, 0, 1])]
	time_limit = 150.0
	young_scale = 0.12
	adult_scale = 0.175
	props = LabScenery.around_one_dish()

func _title() -> String: return "Hidden Genes"
func _question() -> String: return "A color disappears. Is it really gone?"
func _takeaway() -> String: return "What you [b]see[/b] isn't everything a group carries. A gene can hide, get lost, or come back."
func _start_picture() -> String: return "peek-rb"

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["peek-rr", "Two red genes", "Looks red."],
			["peek-rb", "One of each", "Looks red too! It hides a blue gene."],
			["peek-bb", "Two blue genes", "The only way to look blue."],
		], 104),
		LearnKit.rich("In the other lessons a blob copies one color. Here it carries [b]two[/b] color genes, one from each parent, like you do. First you make babies by hand, then you watch the dish.", 18),
	]

func _guesses() -> Array:
	return [
		{"ask": "Two red blobs have a baby. Can it be blue?",
			"picks": [["", "Yes"], ["", "No way"]],
			"reply": func(k): return [1 if k == 0 else 0, "[b]Yes[/b], if both of them hide a blue gene. Then it's a 1 in 4 chance."]},
		{"ask": "The last blue blob dies. What about the blue genes?",
			"picks": [["puddle-b", "Gone too"], ["peek-rb", "Maybe still hiding"]],
			"reply": func(k): return [1 if k == 1 else 0, "They can still be [b]hiding[/b] inside red blobs. You need the X-ray to know."]},
		{"ask": "What will your dish do with blue?",
			"picks": [["", "Lose it for good"], ["", "Bring it back"], ["", "Neither"]],
			"reply": func(k):
				var real := 0 if blue_genes() == 0 else (1 if comebacks > 0 else 2)
				return [1 if k == real else 0, ["The last blue gene was lost at %s." % LabUI.clock(blue_lost_at), "Blue came back %s." % ("once" if comebacks == 1 else "%d times" % comebacks), "Blue genes were still in there when time ran out."][real]]},
	]

# ---------------------------------------------------------------------------
#  THE BENCH COMES FIRST
# ---------------------------------------------------------------------------
func begin() -> void:
	if practiced or DisplayServer.get_name() == "headless" and not OS.has_environment("BENCH"):
		super.begin()
		return
	open_bench()

func open_bench() -> void:
	practiced = true
	_close_overlay()
	hud.visible = false
	var bench := GeneBench.open_for(self)
	bench.finished.connect(func(): super_begin())

func super_begin() -> void:
	super.begin()

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _two_colors(name_text: String) -> Array:
	var col := LabUI.column(2)
	col.add_child(LabUI.heading(name_text, 17))
	var tube := LabBar.make([TINTS[RED], TINTS[BLUE]], 20)
	col.add_child(tube)
	var line := LabUI.row(4)
	var texts: Array = []
	for c in [RED, BLUE]:
		var cell := LabUI.row(5)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(LearnSprite.make(("bead-" if name_text.begins_with("Inside") else "blob-") + ("r" if c == RED else "b") + ("" if name_text.begins_with("Inside") else "1"), 26))
		var t := Look.label("0", 16, Look.WHITE, 900)
		cell.add_child(t)
		texts.append(t)
		line.add_child(cell)
	col.add_child(line)
	panel.body.add_child(col)
	return [col, tube, texts]

func _build_body() -> void:
	var a := _two_colors("What you see")
	_see = a[1]
	_see_text = a[2]
	_xray_button = LabUI.icon_button("target", "X-ray: off", "Look inside every blob", 17, 48)
	_xray_button.icon = load(LearnKit.ART_DIR + "xray.webp")
	_xray_button.add_theme_constant_override("icon_max_width", 38)
	_xray_button.pressed.connect(func(): set_xray(not xray))
	LabUI.boing(_xray_button)
	panel.body.add_child(_xray_button)
	var b := _two_colors("Inside them")
	_inside_box = b[0]
	_inside = b[1]
	_inside_text = b[2]
	_graph = LabGraph.make(110, [TINTS[BLUE], Color("8fe3ff")], ["blob-b1", "bead-b"])
	_graph.grow_until = 0.0
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(_graph)
	_tags = BeadTags.new()
	_tags.lab = self
	add_child(_tags)

func set_xray(on: bool) -> void:
	xray = on
	_tags.on = on
	_xray_button.text = "X-ray: %s" % ("on" if on else "off")
	_xray_button.add_theme_color_override("font_color", Look.AMBER if on else Look.WHITE)
	_inside_box.modulate.a = 1.0 if on else 0.0
	_redraw_graph()
	if on and _asked and gone_since >= 0.0:
		_asked = false
		var n := blue_genes()
		say("Not gone! [b]%d[/b] blue gene%s still hiding inside red blobs." % [n, " is" if n == 1 else "s are"] if n > 0 else "Nothing blue inside either. This time it's really gone.", "xray")

func _redraw_graph() -> void:
	_graph.samples = history.map(func(h): return {"t": h[0], "pct": [h[1], h[2]] if xray else [h[1]]})
	_graph.max_time = maxf(20.0, sim_time)
	_graph.queue_redraw()

func pairs() -> Array:
	return _alive().filter(func(b): return b.has_meta("pair")).map(func(b): return b.get_meta("pair"))

func blue_genes() -> int:
	return pairs().reduce(func(n, p): return n + p.count(BLUE), 0)

func blue_blobs() -> int:
	return counts_in(0)[BLUE]

func update_tracker() -> void:
	var n := _alive().size()
	var seen := blue_blobs()
	var genes := blue_genes()
	_see.show_counts([n - seen, seen])
	_inside.show_counts([n * 2 - genes, genes])
	for x in [[_see_text, n - seen, seen], [_inside_text, n * 2 - genes, genes]]:
		x[0][0].text = str(x[1])
		x[0][1].text = str(x[2])

func _take_sample() -> void:
	super._take_sample()
	var n := maxi(1, _alive().size())
	history.append([sim_time, 100.0 * blue_blobs() / n, 50.0 * blue_genes() / n])
	_redraw_graph()

# ---------------------------------------------------------------------------
#  THE RUN
# ---------------------------------------------------------------------------
func _on_new_run() -> void:
	history = []
	gone_since = -1.0
	longest_gone = 0.0
	comebacks = 0
	blue_lost_at = -1.0
	_asked = false
	set_xray(false)

func _give(b, pair: Array) -> void:
	b.set_meta("pair", pair)

func _fill_dish(i: int) -> void:
	var list: Array = []
	for s in START:
		for k in range(s[1]):
			list.append(s[0].duplicate())
	list.shuffle()
	var spots: Array = dishes[i].spots(list.size(), 214.0 * adult_scale + 6.0)
	for k in range(list.size()):
		var b := add_blob(i, GeneBench.looks(list[k]), spots[k])
		_give(b, list[k])
		b.age = b.lifespan * randf_range(0.0, 0.9)
		b.is_mature = b.age >= b.maturation_time
	grown = true

func _opening_line() -> String:
	return "One blue blob, and three reds that hide a blue gene. Try the [b]X-ray[/b] button to find them."

# One gene from each parent, each picked by its own coin flip.
func _on_reproduce(a: Dictionary, b: Dictionary, at: Vector2) -> void:
	if a["pair"].is_empty() or b["pair"].is_empty():
		return
	var pair := [a["pair"].pick_random(), b["pair"].pick_random()]
	await get_tree().create_timer(0.2, false).timeout
	if not simulation_running or _is_full(0, at):
		return
	var baby := add_blob(0, GeneBench.looks(pair), dishes[0].clamp_point(at, 12.0))
	_give(baby, pair)
	births += 1
	var reds: bool = GeneBench.looks(a["pair"]) == RED and GeneBench.looks(b["pair"]) == RED
	if baby.color_trait == BLUE and reds:
		FxBits.burst(self, baby.global_position, "glow", Color("8fc0ff"), 60.0)
		LabFloat.words(self, baby.global_position - Vector2(0, 40), "Blue baby!", 26, TINTS[BLUE].lightened(0.45))
		if gone_since < 0.0:
			say("A blue baby from two red parents! Each of them passed on a hidden blue gene.", "blob-b1")

func _narrate() -> void:
	var seen := blue_blobs()
	var genes := blue_genes()
	if seen == 0 and gone_since < 0.0:
		gone_since = sim_time
		if genes > 0:
			_asked = not xray
			say("No blue blobs left! But are the blue genes gone? %s" % ("Look at the red blobs with a blue bead." if xray else "Press [b]X-ray[/b] to check."), "puddle-b")
	elif seen > 0 and gone_since >= 0.0:
		longest_gone = maxf(longest_gone, sim_time - gone_since)
		say("[b]Blue is back[/b] after %d seconds! Two red parents each passed on a hidden blue gene." % int(sim_time - gone_since), "blob-b1")
		gone_since = -1.0
		comebacks += 1

func _check_end() -> void:
	if _alive().is_empty():
		finish(_died_out())
		return
	var genes := blue_genes()
	if genes == 0 and blue_lost_at < 0.0:
		blue_lost_at = sim_time
		finish({"title": "The last blue gene is gone!", "picture": "puddle-b",
			"words": "Now blue can't come back. Not one blob carries it, hidden or not.\n\nBlue wasn't worse. By chance, the blobs that carried it passed on their red gene, or had no babies."})
	elif genes == _alive().size() * 2:
		finish({"title": "Blue took over!", "picture": "blob-b1",
			"words": "Every gene in the dish is blue now. It started as 5 genes out of 24, and mostly hidden ones.\n\nThat's rare, but drift can do it. Neither color was better."})
	elif sim_time >= time_limit:
		var seen := blue_blobs()
		var n := genes
		finish({"title": "Blue is still in there!" if seen == 0 else "Blue is still here!", "picture": "peek-rb" if seen == 0 else "blob-b1",
			"words": ("You can't see a single blue blob, but [b]%d[/b] blue gene%s still hiding." % [n, " is" if n == 1 else "s are"] if seen == 0 else "%d blob%s blue, and %d blue genes are in the dish." % [seen, " is" if seen == 1 else "s are", n]) + "\n\nDrift moves the hidden genes too. It works on every copy, whether you can see it or not."})

func finish(outcome: Dictionary) -> void:
	if gone_since >= 0.0:
		longest_gone = maxf(longest_gone, sim_time - gone_since)
	super.finish(outcome)
	set_xray(true)

func _results() -> Array:
	var box := LabUI.column(4)
	box.add_child(LabUI.heading("What you saw, and what was hiding", 18))
	var g := LabGraph.make(170, [TINTS[BLUE], Color("8fe3ff")], ["blob-b1", "bead-b"])
	g.grow_until = 0.0
	g.samples = history.map(func(h): return {"t": h[0], "pct": [h[1], h[2]]})
	g.max_time = maxf(20.0, sim_time)
	box.add_child(g)
	box.add_child(LabUI.wrapped("Dark line: blobs that look blue. Pale line: blue genes, hidden ones included.", 14, Look.DIM))
	return [box]

func _facts() -> Array:
	return [["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"],
		["ghost", "%ds" % int(longest_gone), "longest time with no blue blob in sight"], ["heart", str(comebacks), "time blue came back" if comebacks == 1 else "times blue came back"]]

func _check() -> Dictionary:
	return {"ask": "Two red blobs have a blue baby. What do you know for sure?",
		"picks": [["peek-rr", "Neither had a blue gene"], ["peek-rb", "Both hid a blue gene"], ["peek-rb", "Only one hid a blue gene"]], "right": 1,
		"why": "A blue baby needs two blue genes, one from each parent. So both red parents had to be hiding one."}

func _how() -> Array:
	return [
		LearnKit.heading("How the genes work"),
		LearnKit.trio([
			["peek-rr", "Two red", "Looks red."],
			["peek-rb", "One of each", "Looks red and hides a blue gene."],
			["peek-bb", "Two blue", "Looks blue."],
		], 100),
		LearnKit.rich("Every baby gets one gene from each parent, and a coin flip picks which one. The dish holds 12 blobs with 24 genes, and 5 of those are blue.", 19),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Make babies by hand and find the red blob with a secret.\n[b]2.[/b]  Watch the dish with the X-ray [b]off[/b]. When blue disappears, guess whether it's really gone.\n[b]3.[/b]  Switch the X-ray [b]on[/b] and check. Then wait and see if blue comes back.", 19),
		_practice_button(),
	]

func _practice_button() -> Control:
	var b := LabUI.icon_button("egg", "Make babies by hand again", "Opens the four small jobs", 16, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		for o in get_tree().get_nodes_in_group("lab_overlay"):
			o.queue_free()
		get_tree().paused = false
		clear_blobs()
		open_bench())
	return b

func _why() -> Array:
	return [
		LearnKit.rich("Most animals and plants carry [b]two[/b] copies of each gene, one from each parent. If the copies differ, one of them can cover up the other. The one that shows is called [b]dominant[/b]. The one that hides is [b]recessive[/b]. Here red is dominant and blue is recessive.", 19),
		LearnKit.trio([
			["peek-rb", "A carrier", "Looks red, but can pass on blue."],
			["coin", "Two coin flips", "One for each parent."],
			["peek-bb", "1 in 4", "How often two carriers have a blue baby."],
		], 100),
		LearnKit.chart_hidden(),
		LearnKit.note("One example dish. Nobody looks blue for over half a minute, but the blue genes never left."),
		LearnKit.big("Drift works on [b]every gene copy[/b], whether you can see it or not."),
		LearnKit.rich("\"Dominant\" doesn't mean stronger, better or more common. It only means that one copy is enough to show. Red genes don't push blue ones out. Here, both are passed on by the same coin flip.", 19),
		LearnKit.beside("tiger", "White tigers are a real example. An orange tiger can carry the white gene without showing it, and two carriers can have a white cub. The last known wild white tiger was shot in 1958, but wild orange tigers may still carry the gene.", true, 150),
		LearnKit.rich("Real traits are usually messier than this. Human eye color, for example, depends on many genes, so two blue-eyed parents can have a brown-eyed child.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["UCLA: the genetics of the white tiger", "https://socgen.ucla.edu/2013/05/29/genetics-of-the-white-tiger/"],
			["Myths of human genetics", "https://geneticmyths.com/mythintro.html"],
		]),
	]
