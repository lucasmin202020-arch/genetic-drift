extends DriftEvent

# EVENT 1: BOTTLENECK
# A cold snap freezes most of the dish. Who survives is picked at random, and
# the slider only sets how many. The survivors breed back to 24.

const POP := 24

var survivors := 4
var left_over: Array = [0, 0, 0]
var lost_in: Array = [-1, -1, -1]        # which cold snap wiped out each color

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [8, 8, 8])]
	lifespan = 80.0                      # long, so old age doesn't get in the way
	time_limit = 300.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "Bottleneck"
func _question() -> String: return "If the numbers recover, does the variety recover too?"
func _takeaway() -> String: return "After a crash the numbers come back. [b]Lost colors never do.[/b]"
func _start_picture() -> String: return "snow"
func _check() -> Dictionary:
	return {"ask": "A disease killed most of a herd at random. Years later the herd is as big as before. What about its variety?",
		"picks": [["dish-mix", "It's back too"], ["dish-b", "It's still low"], ["", "It's higher than ever"]],
		"right": 1, "why": "Every new animal comes from the few that lived, so it can only have the versions they carried."}

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "A full dish", "24 blobs, 8 of each color."],
			["snow", "A cold snap", "Only a few survive, picked at random."],
			["blob-g3", "Refill", "The survivors breed back to 24."],
		], 96),
		LearnKit.rich("You choose how many make it. Then you can do it again, and again.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Once the dish is full again, is the mix back to normal?",
			"picks": [["dish-mix", "Yes"], ["dish-r", "No"]],
			"reply": func(k):
				if fired == 0: return []
				var back := shift() < 8.0
				return [1 if (k == 0) == back else 0, "The mix ended up [b]%d%%[/b] different from before." % int(round(shift()))]},
		{"ask": "With 4 survivors, do all three colors make it?",
			"picks": [["", "Always"], ["", "About half the time"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "All three make it through one crash with 4 survivors about [b]half[/b] the time."]},
		{"ask": "Which hurts variety more?",
			"picks": [["", "One big crash"], ["", "Lots of small ones"], ["", "Both can"]],
			"reply": func(k): return [1 if k == 2 else 0, "Both. Small crashes add up, because every one is another small sample."]},
	]

func _on_new_run() -> void:
	left_over = [0, 0, 0]
	lost_in = [-1, -1, -1]
	super._on_new_run()

func _build_controls() -> void:
	add_slider("Survivors", 2, 12, survivors, "blob-g1", func(v): return "%d of %d" % [int(v), POP]).changed.connect(
		func(v: float): survivors = int(v))

func _button() -> Array: return ["snow", "Cold snap!" if fired == 0 else "Do it again"]
func _repeat() -> int: return AGAIN_WHEN_FULL
func _full_again() -> bool: return _alive().size() >= POP - 2

func _fire() -> void:
	var alive := _alive()
	if alive.size() <= survivors:
		note("Only %d alive, so nobody died" % alive.size())
		return
	var had := counts_in(0)
	alive.shuffle()                      # this shuffle is the whole event
	left_over = [0, 0, 0]
	for i in range(alive.size()):
		var b = alive[i]
		if i < survivors:
			left_over[b.color_trait] += 1
			if b.view:
				b.view.pop(1.0)
		else:
			b.die()
			FxBits.burst(self, b.global_position, "spark", Color("e8f7ff"), 50.0)
	LabFrost.over(self, dishes[0])
	for c in range(3):
		if had[c] > 0 and left_over[c] == 0 and lost_in[c] < 0:
			lost_in[c] = fired
	note("%d of %d survived: %s" % [survivors, alive.size(), list_colors(left_over)])

func _ready_line() -> String:
	if fired == 0:
		return "24 blobs, a third of each color. Pick how many survive, then press the button."
	var c := colors_left(0)
	return "Back to full size, with %d color%s. It looks fine again. Is it?" % [c, "" if c == 1 else "s"]

func _fired_line() -> String:
	return "%d made it, carrying %d of 3 colors. Now watch them fill the dish again." % [left_over[0] + left_over[1] + left_over[2], colors_left(0)]

func _summary() -> Dictionary:
	var now := _alive().size()
	var gone: Array = []
	for c in range(3):
		if lost_in[c] > 0:
			gone.append(c)
	var numbers := "There are [b]%d blobs[/b] now%s." % [now, ", as many as before the cold" if now >= POP - 2 else ", out of %d" % POP]
	if gone.is_empty():
		return {"title": "All three colors made it!", "picture": "dish-mix",
			"words": "%s And every color is still here.\n\nThat's good luck. With %d survivors it won't last forever. Try more cold snaps or fewer survivors." % [numbers, survivors]}
	return {"title": "%s %s gone for good!" % [names_of(gone), "is" if gone.size() == 1 else "are"], "picture": "puddle-" + LabView.COLOR_KEYS[gone[0]],
		"words": "%s But %s didn't come back.\n\nEverybody alive comes from the few that made it, and parents can only pass on colors they have. That's why biologists care about the [b]lowest point[/b] a species ever hit." % [numbers, names_of(gone).to_lower()]}

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["dish-mix", "24 blobs", "8 of each color. They live a long time here."],
			["snow", "The cold snap", "Everyone past your number dies, picked at random."],
			["blob-g3", "The refill", "Survivors breed back to 24. Then you can go again."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Leave 4 survivors. Set off one cold snap and watch the refill.\n[b]2.[/b]  Do it again until a color disappears.\n[b]3.[/b]  Try 12 survivors, then 2. Compare.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("A [b]bottleneck[/b] is drift at its most extreme. Something kills most of a population in a short time: a fire, a cold winter, hunting. When it strikes at random, those who live aren't better. They're a small random sample, and a small sample can't carry everything.", 19),
		LearnKit.chart_crash(),
		LearnKit.big("From then on, the survivors' mix [b]is[/b] the population's mix."),
		LearnKit.beside("seal", "Northern elephant seals were hunted until only about 20 were left in the 1890s. Now there are more than 200,000, but they are still far less varied than southern elephant seals, which were never hunted that hard. The numbers came back. The variety didn't.", true, 150),
		LearnKit.rich("Two things make it worse: fewer survivors, and being hit again. Even a useful version of a gene can be lost this way.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Berkeley: Bottlenecks and founder effects", "https://evolution.berkeley.edu/bottlenecks-and-founder-effects"],
			["OpenStax: Population genetics", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
			["Wikipedia: Genetic drift", "https://en.wikipedia.org/wiki/Genetic_drift"],
		]),
	]
