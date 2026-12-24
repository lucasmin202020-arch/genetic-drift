extends DriftEvent

# EVENT 4: ONE BLOB DOWN
# The smallest possible step of drift: one random blob dies, one random
# survivor has a baby. Nobody gets old, so nothing happens unless you press.

const POP := 12
const AUTO_WAIT := 0.45

var auto := false
var died: Array = [0, 0, 0]
var had_babies: Array = [0, 0, 0]
var _auto_clock := 0.0
var _auto_button: Button

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [4, 4, 4])]
	time_limit = 600.0
	props = LabScenery.around_one_dish()

func _lifespan_of(_dish: int, _color: int) -> float: return 1000000.0
func blobs_age() -> bool: return false

func _title() -> String: return "One Blob Down"
func _question() -> String: return "How small can a step be and still change everything?"
func _takeaway() -> String: return "One random death changes almost nothing. [b]Dozens of them[/b] can wipe out a whole color."
func _start_picture() -> String: return "puddle-r"
func _check() -> Dictionary:
	return {"ask": "One random death hardly changes a group. How can drift still wipe out a whole version?",
		"picks": [["", "It can't"], ["puddle-r", "Many small steps add up"], ["crown", "The weak version dies faster"]],
		"right": 1, "why": "Each step is tiny and has no direction. But they pile up, and zero is a door that only opens one way."}

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["blob-r1 blob-g1 blob-b1", "12 blobs", "4 of each color. Nobody gets old."],
			["puddle-b", "One dies", "Picked at random."],
			["blob-g3@80", "One is born", "A random survivor has a baby."],
		], 90),
		LearnKit.rich("That's one step. The dish always holds 12, and the run ends when one color has all of them.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Who ends up with the whole dish?",
			"picks": [["blob-r1", "Red"], ["blob-g1", "Green"], ["blob-b1", "Blue"]],
			"reply": func(k):
				var w := winner_of(0)
				if w < 0: return []
				return [1 if k == w else 0, "You said %s, and %s won. Each had the same chance." % [NAMES[k].to_lower(), NAMES[w].to_lower()]]},
		{"ask": "How many presses until one color is left?",
			"picks": [["", "About 12"], ["", "About 100"], ["", "Over 500"]],
			"reply": func(k):
				if winner_of(0) < 0: return []
				var real := 0 if fired < 45 else (1 if fired < 260 else 2)
				return [1 if k == real else 0, "It took [b]%d[/b] presses this time." % fired]},
		{"ask": "A color hits zero. Can more presses bring it back?",
			"picks": [["", "Yes"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "Never. With no parents left, nobody can have that color."]},
	]

func _on_new_run() -> void:
	died = [0, 0, 0]
	had_babies = [0, 0, 0]
	set_auto(false)
	super._on_new_run()

func _build_controls() -> void:
	_auto_button = LabUI.icon_button("again", "Keep going by itself: off", "Press the button for me, twice a second", 15, 42)
	_auto_button.pressed.connect(func(): set_auto(not auto))
	panel.body.add_child(_auto_button)
	set_auto(false)

func set_auto(on: bool) -> void:
	auto = on
	_auto_clock = 0.0
	if _auto_button:
		_auto_button.text = "Keep going by itself: %s" % ("on" if on else "off")
		_auto_button.add_theme_color_override("font_color", Look.AMBER if on else Look.WHITE)

func _button() -> Array: return ["puddle-b", "One step"]
func _repeat() -> int: return AGAIN_ANYTIME
func _full_enough() -> int: return POP

func _process(delta: float) -> void:
	super._process(delta)
	if auto and simulation_running and not ended and phase == READY:
		_auto_clock += delta
		if _auto_clock >= AUTO_WAIT:
			_auto_clock = 0.0
			press_fire()

func _fire() -> void:
	var alive := _alive()
	if alive.size() < 2:
		return
	var victim = alive.pick_random()
	died[victim.color_trait] += 1
	alive.erase(victim)
	var parent = alive.pick_random()
	had_babies[parent.color_trait] += 1
	victim.die()
	LabFloat.picture(self, victim.global_position - Vector2(0, 26), LabUI.icon("ghost"), 46.0, 70.0)
	FxBits.burst(self, victim.global_position, "drop", TINTS[victim.color_trait], 44.0)
	var at: Vector2 = parent.global_position + Vector2(randf_range(-34, 34), randf_range(-34, 34))
	var baby := add_blob(0, parent.color_trait, dishes[0].clamp_point(at, 24.0))
	births += 1
	if parent.view:
		parent.view.pop(0.9)
	LabFloat.picture(self, baby.global_position - Vector2(0, 30), LabUI.icon("egg"), 40.0, 44.0, 0.12)
	FxBits.burst(self, baby.global_position, "spark", TINTS[parent.color_trait].lightened(0.4), 44.0)
	note("%s died, %s was born" % [NAMES[victim.color_trait], NAMES[parent.color_trait].to_lower()])

func _ready_line() -> String:
	return "12 blobs, 4 of each. Nothing changes until you press the button."

func _fired_line() -> String:
	var last: String = log_lines[-1][1]
	if fired == 1:
		return last + ". Hardly anything moved. Keep pressing!"
	var n := counts_in(0)
	for c in range(3):
		if n[c] == 0 and not lost_said[c]:
			lost_said[c] = true
			return "Step %d: that was the last %s one. It can't come back now." % [fired, NAMES[c].to_lower()]
	return "Step %d: %s." % [fired, last.to_lower()]

func _summary() -> Dictionary:
	var w := winner_of(0)
	if w < 0:
		return {"title": "%d colors are still in it!" % colors_left(0), "picture": "dish-mix",
			"words": "You stopped after %d steps. Any blob could die, and any survivor could be the parent, so the lines just wandered.\n\nLet it run by itself next time. One color always wins in the end." % fired}
	return {"title": "%s took over in %d steps!" % [NAMES[w], fired], "picture": LabUI.BLOB_PICS[w],
		"words": "Any blob could die and any survivor could be the parent. No color was ever better.\n\nOne step hardly shows. %d of them wiped out two colors for good. Run it again and somebody else may win." % fired}

func _results() -> Array:
	if fired == 0:
		return super._results()
	var rows: Array = []
	for c in range(3):
		rows.append([LabUI.blob_picture(c, 32), str(died[c]), str(had_babies[c])])
	var box := LabUI.column(2)
	box.add_child(LabUI.table(["", "died", "had a baby"], rows, 17))
	box.add_child(LabUI.wrapped("Common colors lose more blobs, but they have more babies too.", 14, Look.DIM))
	return [LabCompare.between(before, shares_in(0), "", Look.WHITE, "Before", "Now"), box]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["blob-r1 blob-g1 blob-b1", "12 blobs", "They never get old and never breed by themselves."],
			["puddle-b", "One step", "One random blob dies and one random survivor has a baby."],
			["hourglass", "By itself", "Turn it on and it presses for you."],
		], 90),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Press ten times and watch the graph after each one.\n[b]2.[/b]  Guess the winner, and how many more presses it needs.\n[b]3.[/b]  Let it run by itself and check your guess.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("This is drift with everything else taken away. One dies, one is born, both by chance. No step leans toward any color, but the steps [b]add up[/b].", 19),
		LearnKit.chart_six(),
		LearnKit.big("Drift ends in one of two ways: [b]100%[/b] or [b]gone[/b]."),
		LearnKit.rich("Once a version hits zero it can't come back, unless it mutates again or somebody brings it in. Drift doesn't care if it was useful.", 19),
		LearnKit.beside("dish-mix", "In a group of 10, one death takes away a tenth of the genes. In a group of 100 it takes 1%. That's why small groups drift so much faster.", true, 120),
		LearnKit.rich("Scientists call this setup the [b]Moran model[/b], after Patrick Moran, who wrote it down in 1958. In it, a color's chance of winning is exactly its share right now: 3 blobs out of 12 means a 1 in 4 chance.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Moran 1958: Random processes in genetics", "https://doi.org/10.1017/S0305004100033193"],
			["OpenStax: How populations change", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
			["Wikipedia: Genetic drift", "https://en.wikipedia.org/wiki/Genetic_drift"],
		]),
	]
