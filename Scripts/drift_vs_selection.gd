extends TwoDishes

# LESSON 6: DRIFT VS SELECTION
# The only lab where a color really is better: red lives 55% longer in the
# right dish. Everything else about the two dishes is the same.

const EDGE := 1.55
const HELPED := 0            # red
const RIGHT := 1

static var wins: Array = [[0, 0, 0], [0, 0, 0]]
static var runs := 0

var _said: Array = [false, false]
var _climb_said := false

func _plan() -> void:
	dishes = [
		LabDish.tray(Vector2(213, 350)).holds(24, [6, 6, 6], "Just luck", Color("8fd0ff")),
		LabDish.tray(Vector2(638, 350)).holds(24, [6, 6, 6], "Red lives longer", Color("ff9a8c")),
	]
	young_scale = 0.075
	adult_scale = 0.11
	lifespan = 30.0
	time_limit = 170.0
	wide_title = true

func _title() -> String: return "Drift vs Selection"
func _question() -> String: return "How is a real advantage different from pure luck?"
func _takeaway() -> String: return "Drift wanders anywhere. Selection climbs [b]the same way every time[/b]."
func _start_picture() -> String: return "crown"

# Selection, in one line: a trait that changes how many babies you get to have.
func _lifespan_of(dish: int, color: int) -> float:
	var base := super._lifespan_of(dish, color)
	return base * EDGE if dish == RIGHT and color == HELPED else base

func _on_new_run() -> void:
	_said = [false, false]
	_climb_said = false

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b := super.add_blob(dish, color, at, shape, eyes)
	if b.view:
		b.view.crown = dish == RIGHT and color == HELPED
	return b

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["coin", "Left dish: just luck", "18 blobs, 6 of each. Nobody gets help."],
			["crown", "Right dish: red gets help", "Also 6 of each, but red lives [b]55% longer[/b]. Those blobs wear a crown."],
		], 104),
		LearnKit.rich("This is the [b]only[/b] lesson where a color really is better. That's the point: you get to see what a real advantage looks like.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Who leads the left dish at the end?",
			"picks": [["blob-r1", "Red"], ["blob-g1", "Green"], ["blob-b1", "Blue"]],
			"reply": func(k):
				var w := leader_of(0)
				return [1 if k == w else 0, "Left dish: you said %s, and it was %s. Nobody could have known." % [NAMES[k].to_lower(), NAMES[w].to_lower()]]},
		{"ask": "And the right dish, where red lives longer?",
			"picks": [["blob-r1", "Red"], ["blob-g1", "Green"], ["blob-b1", "Blue"]],
			"reply": func(k):
				var w := leader_of(1)
				return [1 if k == w else 0, "Right dish: %s led%s." % [NAMES[w].to_lower(), ". Red is the smart guess here" if w == HELPED else ". Even with an advantage, red can be unlucky"]]},
		{"ask": "Run it again. Which winner will repeat?",
			"picks": [["coin", "The left one"], ["crown", "The right one"]],
			"reply": func(k): return [1 if k == 1 else 0, "The [b]right[/b] one. A real advantage pushes the same way every time."]},
	]

func _narrate() -> void:
	for i in range(2):
		if not _said[i] and winner_of(i) >= 0:
			_said[i] = true
			var w: String = NAMES[winner_of(i)].to_lower()
			if i == RIGHT:
				say("The right dish is all %s. %s" % [w, "Run it again and red will probably win again." if winner_of(i) == HELPED else "Red lived longer and still lost. Luck can beat an advantage."], LabUI.BLOB_PICS[winner_of(i)])
			else:
				say("The left dish is all %s, for no reason at all. Next time it could be anyone." % w, LabUI.BLOB_PICS[winner_of(i)])
			return
	if not _climb_said and shares_in(RIGHT)[HELPED] >= 60.0:
		_climb_said = true
		say("Red is pulling away on the right. A steady climb like that is what [b]selection[/b] looks like.", "blob-r1")
	elif not middle_said and sim_time > GROW_UP + 15.0:
		middle_said = true
		say("Compare the two graphs. The left lines wander around. On the right, red has somewhere to go.")

func _verdict() -> Dictionary:
	runs += 1
	for i in range(2):
		if winner_of(i) >= 0:
			wins[i][winner_of(i)] += 1
	var red := int(round(shares_in(RIGHT)[HELPED]))
	var left := leader_of(0)
	var words := "Same number of blobs, same crowding, same luck. The only difference was that red lived longer on the right.\n\nOn the left, red ended at %d%%, purely by accident. Next time that number could be anything." % int(round(shares_in(0)[HELPED]))
	if leader_of(RIGHT) == HELPED:
		return {"title": "Red climbed to %d%% on the right!" % red, "picture": "crown", "words": words}
	return {"title": "Red got unlucky!", "picture": LabUI.BLOB_PICS[leader_of(RIGHT)],
		"words": "Red lived longer on the right and still ended at %d%%. An advantage makes winning more likely, not certain.\n\nRun it a few more times and red should come out ahead." % red}

func _results() -> Array:
	var out := super._results()
	var rows: Array = []
	for i in range(2):
		rows.append([dishes[i].title, str(wins[i][0]), str(wins[i][1]), str(wins[i][2])])
	var box := LabUI.column(2)
	box.add_child(LabUI.heading("Full wins so far (%d run%s)" % [runs, "" if runs == 1 else "s"], 17))
	box.add_child(LabUI.table(["dish", "red", "green", "blue"], rows, 15))
	out.append(box)
	return out

func _facts() -> Array:
	return [["blob", "%d%%" % int(round(shares_in(0)[HELPED])), "red at the end, left dish"], ["heart", "%d%%" % int(round(shares_in(1)[HELPED])), "red at the end, right dish"],
		["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"]]

func _how() -> Array:
	return [
		LearnKit.heading("How the dishes work"),
		LearnKit.trio([
			["dish-mix", "Two equal dishes", "18 blobs in each, 6 of every color, room for 24."],
			["coin", "On the left", "Color does nothing."],
			["crown", "On the right", "Red lives 55% longer, so it has time for more babies."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Guess the winner in each dish.\n[b]2.[/b]  Compare the graphs: jumpy on the left, a climb on the right.\n[b]3.[/b]  Run it three times. The left winner keeps changing. The right one shouldn't.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Drift and [b]natural selection[/b] both change the mix, and both have some luck in them. What's different is the direction.", 19),
		LearnKit.trio([
			["crown", "Selection", "A trait helps its owner have more babies, so it spreads. Do it again and the same trait spreads again."],
			["coin", "Drift", "Nothing helps anybody. Do it again and something else may spread."],
		], 100),
		LearnKit.chart_luck_or_edge(),
		LearnKit.note("Red's share in ten example populations of 20 blobs, all starting half red."),
		LearnKit.big("Drift's winners are [b]all over the place[/b]. Selection's winners [b]pile up[/b]."),
		LearnKit.rich("In nature both happen at once. In a small group, luck can drown out a small advantage. In a big group even a tiny advantage wins, because the luck averages out.", 19),
		LearnKit.beside("lizard", "Scientists tell them apart just like you do here: they check whether it [b]repeats[/b]. If separate groups in the same kind of place keep ending up with the same trait, that points to selection. If they end up all over the place, that points to drift.", true, 140),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["OpenStax: Mechanisms of evolution", "https://openstax.org/books/concepts-biology/pages/11-2-mechanisms-of-evolution"],
			["Wikipedia: Natural selection", "https://en.wikipedia.org/wiki/Natural_selection"],
		]),
	]
