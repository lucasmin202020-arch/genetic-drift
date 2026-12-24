extends DriftEvent

# EVENT 2: FOUNDER EFFECT
# A pipette sucks up a few random blobs from the mainland and drops them on an
# empty island. Nobody dies. Time stands still while it flies, so the trip
# itself changes nothing.

const RADIUS := 266.0
const TRIP := 0.75

var founders := 4
var went: Array = [0, 0, 0]
var home_then: Array = [0, 0, 0]
var home_shares: Array = []
var _pipette: LabProp
var _split_line: Label

func _plan() -> void:
	dishes = [
		LabDish.round_dish(Vector2(546, 234), RADIUS).holds(24, [8, 8, 8], "Mainland", Color("8fe0b0")),
		LabDish.round_dish(Vector2(206, 488), RADIUS * sqrt(0.5)).holds(12, [0, 0, 0], "Island", Color("ffc85c")),
	]
	young_scale = 0.075
	adult_scale = 0.11
	lifespan = 80.0
	time_limit = 240.0
	props = [["microscope", Vector2(756, 584), 0.55], ["flask", Vector2(664, 606), 0.46], ["glove", Vector2(476, 566), 0.42]]

func _title() -> String: return "Founder Effect"
func _question() -> String: return "How can a new group lose variety when nobody dies?"
func _takeaway() -> String: return "A new group only has what its [b]founders[/b] happened to bring."
func _start_picture() -> String: return "boat"
func _check() -> Dictionary:
	return {"ask": "Three birds blow to an empty island. The mainland has 5 beak colors. How many can the island start with?",
		"picks": [["", "All 5, for sure"], ["boat", "3 at most, if each bird has one color"], ["", "None"]],
		"right": 1, "why": "The island only gets what its founders bring. Three birds with one color each can't carry five."}

func _build_dishes() -> void:
	super._build_dishes()
	_pipette = lab.add_prop("pipette", Vector2(566, 592), 0.40, 12)
	_pipette.clickable = true

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "The mainland", "24 blobs, 8 of each color."],
			["dropper", "A few founders", "Picked at random and carried over."],
			["boat", "The island", "Empty. Room for 12."],
		], 96),
		LearnKit.rich("You choose how many make the trip. Everyone on the island will be their children.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Will 4 random founders match the mainland's mix?",
			"picks": [["dish-mix", "Yes, a third each"], ["blob-r1", "Probably not"]],
			"reply": func(k):
				if fired == 0: return []
				return [1 if k == 1 else 0, "%s went over. The mainland had %s." % [list_colors(went).capitalize().replace("Red", "red").replace("Green", "green").replace("Blue", "blue"), list_colors(home_then)]]},
		{"ask": "Will the island miss a color?",
			"picks": [["", "Yes"], ["", "No"]],
			"reply": func(k):
				if fired == 0: return []
				var miss := went.count(0) > 0
				return [1 if (k == 0) == miss else 0, "This time %s." % ("%d color%s never made the trip" % [went.count(0), "" if went.count(0) == 1 else "s"] if miss else "all three made the trip")]},
		{"ask": "Nobody dies. So where does the variety go?",
			"picks": [["", "It stays home"], ["", "It wears off"]],
			"reply": func(k): return [1 if k == 0 else 0, "It [b]stays home[/b]. It just wasn't in the small group that left."]},
	]

func _on_new_run() -> void:
	went = [0, 0, 0]
	home_then = [0, 0, 0]
	home_shares = []
	if _pipette:
		_rest()
	super._on_new_run()

func _rest() -> void:
	_pipette.at = Vector2(566, 592)
	_pipette.lift = 0.0
	_pipette.turn = 0.35

func _build_controls() -> void:
	add_slider("Founders", 2, 6, founders, "blob-r1", func(v): return "%d blobs" % int(v)).changed.connect(
		func(v: float): founders = int(v))

func _button() -> Array: return ["dropper", "Send them over"]

func _fire() -> void:
	var pool := alive_in(0)
	if pool.size() <= founders:
		return
	home_then = counts_in(0)
	home_shares = shares_in(0)
	pool.shuffle()                       # who goes is pure chance
	went = [0, 0, 0]
	var group := pool.slice(0, founders)
	var island: LabDish = dishes[1]
	var spots := island.spots(founders, 214.0 * adult_scale + 14.0)
	for b in group:
		went[b.color_trait] += 1
	note("%d founders crossed: %s" % [founders, list_colors(went)])
	_fly(group, spots)

func _fly(group: Array, spots: Array) -> void:
	hold(true)
	_refresh_buttons()
	var tw := _pipette.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pipette, "turn", 0.0, 0.25)
	for b in group:                      # suck them up, one at a time
		tw.tween_property(_pipette, "at", b.global_position, 0.28).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(_pipette, "lift", 26.0, 0.28)
		tw.tween_callback(_suck.bind(b))
		tw.tween_property(_pipette, "squash", -0.12, 0.09)
		tw.tween_property(_pipette, "squash", 0.0, 0.11)
	tw.tween_property(_pipette, "at", dishes[1].center, TRIP).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_pipette, "lift", 90.0, TRIP * 0.5)
	for i in range(group.size()):        # and drop them on the island
		tw.tween_property(_pipette, "at", spots[i], 0.22).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(_pipette, "lift", 40.0, 0.22)
		tw.tween_property(_pipette, "squash", 0.10, 0.08)
		tw.tween_callback(_drop.bind(group[i], spots[i]))
		tw.tween_property(_pipette, "squash", 0.0, 0.10)
	tw.tween_property(_pipette, "at", Vector2(566, 592), 0.6).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_pipette, "lift", 0.0, 0.6)
	tw.parallel().tween_property(_pipette, "turn", 0.35, 0.6)
	tw.parallel().tween_callback(_landed)

func _suck(b) -> void:
	if not is_instance_valid(b) or b.view == null:
		return
	b.view.pop(1.2)
	FxBits.burst(self, b.global_position, "bubble", Color("cfeaff"), 40.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b.view, "lift", 0.7, 0.16)
	tw.tween_property(b.view, "grow", 0.0, 0.16)

func _drop(b, at: Vector2) -> void:
	if not is_instance_valid(b):
		return
	b.dish = 1
	b.global_position = at
	if b.view:
		b.view.pop(1.4)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(b.view, "grow", 1.0, 0.18)
		tw.tween_property(b.view, "lift", 0.0, 0.30).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	FxBits.burst(self, at, "ring", Color("d8f1ff"), 34.0)

func _landed() -> void:
	hold(false)
	update_tracker()
	_refresh_buttons()
	say("They landed: %s. Compare the two dishes right now, before anything else has happened." % list_colors(went), "boat")

func _ready_line() -> String:
	return "The mainland is full and evenly mixed. Pick how many blobs go, then send them."

func _fired_line() -> String:
	return "The pipette picks %d blobs without looking at their color." % founders

func _build_body() -> void:
	for d in dishes:
		bars.append(_strip_block(d.title, d.accent))
	panel.section("The island over time")
	var g := LabGraph.make(84)
	g.grow_until = GROW_UP
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(g)
	bars[1]["graph"] = g
	_build_event_box()

func _watch_for() -> float: return 90.0

func _seen_enough() -> bool:
	return sim_time > last_fire + 20.0 and colors_left(1) == 1

func _one_color_ends_it() -> bool: return false

func _summary() -> Dictionary:
	var missing: Array = []
	for c in range(3):
		if home_then[c] > 0 and went[c] == 0:
			missing.append(c)
	if missing.is_empty():
		return {"title": "All three colors made the trip!", "picture": "boat",
			"words": "The founders were %s, so the island has every color. Its mix still isn't the mainland's.\n\nSend fewer and that stops being likely. With 2 founders it can't happen at all." % list_colors(went)}
	return {"title": "An island without %s!" % names_of(missing).to_lower(), "picture": "boat",
		"words": "The founders were %s. %s stayed behind, alive and well on the mainland.\n\nNobody died, and no color was worse. A group of %d just couldn't carry everything, so the island can never have a %s baby." % [list_colors(went), names_of(missing), went[0] + went[1] + went[2], NAMES[missing[0]].to_lower()]}

func _results() -> Array:
	if fired == 0:
		return super._results()
	var f: Array = went.map(func(n): return float(n) / float(maxi(1, went[0] + went[1] + went[2])) * 100.0)
	return [
		LabCompare.between(home_shares, shares_in(0), "Mainland", dishes[0].accent, "Before", "Now", true),
		LabCompare.between(f, shares_in(1), "Island", dishes[1].accent, "Arrived", "Now", true)]

func _facts() -> Array:
	if fired == 0:
		return super._facts()
	return [["blob", str(went[0] + went[1] + went[2]), "founders"], ["heart", str(colors_left(0)), "colors on the mainland"],
		["target", str(colors_left(1)), "colors on the island"], ["chart", "%d%%" % int(round(apart(shares_in(0), shares_in(1)))), "how different the two mixes are"]]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["dish-mix", "The mainland", "24 blobs, 8 of each color."],
			["dropper", "The trip", "The pipette grabs blobs at random. One trip per run."],
			["boat", "The island", "Starts empty and holds 12."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Wait until the mainland is full, pick a number, send them.\n[b]2.[/b]  Compare the two strips right away. That gap is the founder effect.\n[b]3.[/b]  Try 2 founders, then 6. Which colors go missing?", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("The [b]founder effect[/b] happens when a small group leaves a big one and starts over somewhere else: a few birds blown to an island, or some settlers crossing an ocean.", 19),
		LearnKit.story_founder(),
		LearnKit.big("What the founders carry is [b]everything[/b] the new group will have."),
		LearnKit.rich("In a bottleneck most of a group dies. Here nobody has to die. The old group is still there, so you can compare the two side by side.", 19),
		LearnKit.beside("boat", "The Amish of Lancaster County, Pennsylvania, come from a small group of settlers. A rare gene that gives people extra fingers and toes is much more common there than elsewhere. In South Africa, Afrikaners have an unusually high rate of Huntington's disease, because a few of the first Dutch settlers happened to carry it.", true, 150),
		LearnKit.rich("Nothing about either place made those genes useful. They were just on the boat.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Berkeley: Bottlenecks and founder effects", "https://evolution.berkeley.edu/bottlenecks-and-founder-effects"],
			["OpenStax: Population genetics", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
			["Wikipedia: Genetic drift", "https://en.wikipedia.org/wiki/Genetic_drift"],
		]),
	]
