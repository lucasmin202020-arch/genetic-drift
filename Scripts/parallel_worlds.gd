extends DriftLab

# LESSON 4: PARALLEL WORLDS
# Nine sealed dishes with exactly the same start. A dish that settles on one
# color goes to sleep, and its label says who won.

const WORLDS := 9

# Kept in the browser, so it grows from visit to visit.
var wins: Array = LabScore.recall("worlds")
var runs: int = Seen.recall("score", "worlds_runs", 0)

var _tapes: Array = []
var _strips: Array = []
var _rings: DishRings
var _progress: Label
var _tally: Array = []
var _all_time: Array = []
var _first_said := false
var _half_said := false

func _plan() -> void:
	dishes = []
	for row in range(3):
		for col in range(3):
			var at := Vector2(147 + col * 276, 150 + row * 197)
			dishes.append(LabDish.round_dish(at, 114).holds(9, [2, 2, 2]))
	young_scale = 0.055
	adult_scale = 0.08
	lifespan = 26.0
	time_limit = 170.0
	wide_title = true

func _title() -> String: return "Parallel Worlds"
func _question() -> String: return "Same start, same rules. Same ending?"
func _takeaway() -> String: return "Groups that are kept apart [b]grow apart[/b], even with the same start."
func _start_picture() -> String: return "dish-mix"
func _check() -> Dictionary:
	return {"ask": "Snails on two mountaintops look different, but the two places are the same. What could explain it?",
		"picks": [["coin", "Drift, because they never mix"], ["crown", "It must be adaptation"], ["", "They can't be related"]],
		"right": 0, "why": "Two groups that never meet each wander their own way. They can end up different even when neither place favors anything."}

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "Nine little worlds", "Each starts with 2 red, 2 green and 2 blue."],
			["dish-b", "Sealed shut", "Nobody ever crosses from one to another."],
		], 118),
		LearnKit.rich("When one color takes over a world, that world is finished. Its blobs fall asleep and the label tells you who won.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Nine identical starts. Nine identical endings?",
			"picks": [["", "Yes"], ["", "No"]],
			"reply": func(k):
				var w := _wins_now()
				var kinds: int = w.filter(func(x): return x > 0).size()
				return [1 if k == (1 if kinds > 1 else 0) else 0, "This time they ended in [b]%d different way%s[/b]." % [kinds, "" if kinds == 1 else "s"]]},
		{"ask": "How many worlds will the top color win?",
			"picks": [["", "3"], ["", "4 or 5"], ["", "6 or more"]],
			"reply": func(k):
				var top: int = _wins_now().max()
				var real := 0 if top <= 3 else (1 if top <= 5 else 2)
				return [1 if k == real else 0, "The top color won %d of the 9." % top]},
		{"ask": "What if red really were better?",
			"picks": [["dish-r", "Red wins most"], ["dish-mix", "Still mixed"]],
			"reply": func(k): return [1 if k == 0 else 0, "Then red would win almost everywhere. A mix of winners is the sign of luck."]},
	]

func _build_labels(root: Control) -> void:
	_rings = DishRings.new()
	add_child(_rings)
	for i in range(WORLDS):
		var d: LabDish = dishes[i]
		var t := LabTape.make("World %d" % (i + 1), d.center - Vector2(0, d.half.y + 3), 13, randf_range(-0.05, 0.05))
		_tapes.append(t)
		var strip := LabBar.make(TINTS.slice(0, 3), 12)
		strip.position = d.center + Vector2(-56, d.half.y + 3)
		strip.size = Vector2(112, 12)
		root.add_child(strip)
		root.add_child(t)
		_strips.append(strip)

func _build_body() -> void:
	_progress = panel.section("0 of 9 worlds settled")
	panel.body.add_child(LabUI.wrapped("Worlds won in this run", 14, Look.DIM, 750))
	_tally = _tally_rows(36, 16)
	panel.body.add_child(LabUI.wrapped("All your runs together", 14, Look.DIM, 750))
	_all_time = _tally_rows(27, 13)
	panel.body.add_child(LabUI.wrapped("With three equal colors, each should win about a third of the worlds in the long run.", 14, Look.DIM))

func _tally_rows(pic: float, high: float) -> Array:
	var out: Array = []
	var col := LabUI.column(2)
	for c in range(3):
		var line := LabUI.row(8)
		line.add_child(LabUI.blob_picture(c, pic))
		var tube := LabBar.make([TINTS[c]], high)
		line.add_child(tube)
		var n := Look.label("0", int(high) + 3, Look.WHITE, 900)
		n.custom_minimum_size.x = 62
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(n)
		col.add_child(line)
		out.append([tube, n])
	panel.body.add_child(col)
	return out

func _wins_now() -> Array:
	var w := [0, 0, 0]
	for i in range(WORLDS):
		if winner_of(i) >= 0:
			w[winner_of(i)] += 1
	return w

func _settled_count() -> int:
	return dishes.filter(func(d): return d.settled).size()

func update_tracker() -> void:
	for i in range(WORLDS):
		_strips[i].show_counts(counts_in(i))
	var now := _wins_now()
	var total: int = wins[0] + wins[1] + wins[2]
	_progress.text = "%d of 9 worlds settled" % _settled_count()
	for c in range(3):
		_tally[c][0].show_shares([now[c] / 9.0])
		_tally[c][1].text = str(now[c])
		_all_time[c][0].show_shares([float(wins[c]) / float(maxi(1, total))])
		_all_time[c][1].text = "%d (%d%%)" % [wins[c], int(round(float(wins[c]) / float(total) * 100.0))] if total > 0 else "none yet"

func _on_new_run() -> void:
	_first_said = false
	_half_said = false
	_rings.colors.clear()
	_rings.queue_redraw()
	for i in range(WORLDS):
		_tapes[i].text = "World %d" % (i + 1)
		_tapes[i].ink = Color("23304d")

func _process(delta: float) -> void:
	super._process(delta)
	if not simulation_running or ended or sim_time < SETTLE:
		return
	for i in range(WORLDS):
		if not dishes[i].settled and colors_left(i) <= 1:
			_settle(i)

# This world is finished: everyone in it falls asleep.
func _settle(i: int) -> void:
	dishes[i].settled = true
	var w := winner_of(i)
	_tapes[i].text = "World %d: %s" % [i + 1, NAMES[w].to_lower() if w >= 0 else "empty"]
	if w < 0:
		return
	_tapes[i].ink = (TINTS[w] as Color).darkened(0.45)
	_rings.light(i, dishes[i], TINTS[w])
	for b in alive_in(i):
		b.set_physics_process(false)
		if b.view:
			b.view.asleep = true
			b.view.pop(1.0)

func _narrate() -> void:
	var n := _settled_count()
	if n >= 1 and not _first_said:
		_first_said = true
		say("The first world has settled! They all began with the same six blobs, and they're already different.")
	elif n >= 5 and not _half_said:
		_half_said = true
		say("More than half are done, and they don't agree. Same start, different endings!")
	elif not middle_said and sim_time > GROW_UP + 14.0 and n == 0:
		middle_said = true
		say("Nine copies of the same experiment. Watch the little strips under the dishes go separate ways.")

func _check_end() -> void:
	if _settled_count() >= WORLDS or sim_time >= time_limit:
		finish(_verdict())

func _verdict() -> Dictionary:
	var w := _wins_now()
	runs += 1
	for c in range(3):
		wins[c] += w[c]
	Seen.keep("score", "worlds", wins)
	Seen.keep("score", "worlds_runs", runs)
	var kinds: int = w.filter(func(x): return x > 0).size()
	var title: String = ["Nobody finished!", "All the same? What luck!", "Two different winners!", "Nine worlds, three winners!"][kinds]
	return {"title": title, "picture": ["dish-mix", "dish-" + LabView.COLOR_KEYS[w.find(w.max())], "dish-mix", "dish-mix"][kinds],
		"words": "Every world had the same six blobs and the same rules. The only thing that differed was [b]who bumped into whom[/b].\n\nThat's why groups of one species that get cut off from each other slowly become different, with no selection needed."}

func _results() -> Array:
	var out: Array = []
	var now := _wins_now()
	var rows: Array = []
	for c in range(3):
		var pics := LabUI.row(-6)
		for k in range(now[c]):
			pics.add_child(LearnSprite.make("dish-" + LabView.COLOR_KEYS[c], 46))
		if now[c] == 0:
			pics.add_child(Look.label("none", 16, Look.DIM, 750))
		rows.append([LabUI.blob_picture(c, 40), pics, str(now[c])])
	var box := LabUI.column(4)
	box.add_child(LabUI.heading("Worlds each color won", 19))
	box.add_child(LabUI.table(["", "", ""], rows, 20))
	var total: int = wins[0] + wins[1] + wins[2]
	var left: int = WORLDS - now[0] - now[1] - now[2]
	if left > 0:
		box.add_child(LabUI.wrapped("%d world%s still undecided when time ran out." % [left, " was" if left == 1 else "s were"], 14, Look.DIM))
	if runs > 1 and total > 0:
		box.add_child(LabUI.heading("All %d runs together" % runs, 17))
		var bar := LabBar.make(TINTS.slice(0, 3), 24)
		bar.show_counts(wins, true)
		box.add_child(bar)
		box.add_child(LabUI.wrapped("Red %d, green %d, blue %d. The more worlds you run, the closer this gets to thirds." % wins, 14, Look.DIM))
	out.append(box)
	return out

func _facts() -> Array:
	var fast := -1.0
	var who := 0
	for i in range(WORLDS):
		if dishes[i].settled:
			for s in dishes[i].samples:
				if s["pct"].max() >= 99.9:
					if fast < 0.0 or s["t"] < fast:
						fast = s["t"]
						who = i
					break
	var out := [["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"], ["ghost", str(deaths), "deaths"]]
	if fast >= 0.0:
		out.append(["check", LabUI.clock(fast), "fastest to settle: World %d" % (who + 1)])
	return out

func _how() -> Array:
	return [
		LearnKit.heading("How the worlds work"),
		LearnKit.trio([
			["dish-mix", "Nine sealed dishes", "2 red, 2 green, 2 blue in each, room for 9."],
			["dish-r", "Settled", "One color left: the dish lights up and its blobs fall asleep."],
			["trophy", "The tally", "The panel counts wins for this run and for all your runs."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Guess how many worlds each color wins.\n[b]2.[/b]  Watch the nine strips slide in different directions.\n[b]3.[/b]  Run it twice more. Does the total head toward a third each?", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("If drift is luck, then groups that start the same shouldn't end the same. Each one gets its own string of lucky and unlucky moments.", 19),
		LearnKit.nine_worlds(),
		LearnKit.note("One possible ending. Yours will be different."),
		LearnKit.big("Selection pushes every group [b]the same way[/b]. Drift pushes each group [b]its own way[/b]."),
		LearnKit.rich("In 1956, Peter Buri did this with real fruit flies. He started [b]107[/b] small groups, each with 16 flies and a perfect 50/50 mix of two eye color genes. After 19 generations some groups had lost one version, some had lost the other, and the rest were spread out in between, about as much as drift predicts.", 19),
		LearnKit.beside("boat", "It happens in nature too. Put one species on two islands and the groups drift apart on their own, even if the islands are the same.", true, 140),
		LearnKit.rich("Random doesn't mean unfair. Every color has the same chance in every world. That's why, over many worlds, the wins even out to about a third each.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Buri 1956: the fruit flies", "https://doi.org/10.1111/j.1558-5646.1956.tb02864.x"],
			["Kimura 1968: drift and DNA", "https://doi.org/10.1038/217624a0"],
		]),
	]

# A soft ring of the winner's color around a finished dish.
class DishRings extends Node2D:
	var colors: Dictionary = {}
	func light(i: int, d: LabDish, c: Color) -> void:
		colors[i] = [d, c, 0.0]
		var tw := create_tween().set_ignore_time_scale(true)
		tw.tween_method(func(v):
			if colors.has(i):
				colors[i][2] = v
				queue_redraw(), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _draw() -> void:
		for i in colors:
			var d: LabDish = colors[i][0]
			var c: Color = colors[i][1]
			var v: float = colors[i][2]
			for k in range(4):
				draw_polyline(d.outline(3.0 + k * 1.5), Color(c, 0.16 * v * (4 - k)), 5.0 + k * 4.0, true)
			draw_polyline(d.outline(3.0), Color(c.lightened(0.35), v), 2.5, true)
