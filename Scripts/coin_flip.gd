extends DriftLab

# LESSON 1: PURE LUCK
# 12 blobs, 4 of each color, one dish. A color can take over without being
# better at anything.

# Kept in the browser, so it grows from visit to visit.
var wins: Array = LabScore.recall("pure_luck")

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(16, [4, 4, 4])]
	lifespan = 32.0
	time_limit = 180.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "Pure Luck"
func _question() -> String: return "Does a color have to be better to take over?"
func _takeaway() -> String: return "A color can take over with [b]no advantage at all[/b]. Luck is enough."
func _start_picture() -> String: return "coin"
func _undecided() -> bool: return true          # always play to a real winner

func _took_over(c: int) -> Dictionary:
	LabScore.add("pure_luck", wins, c)
	return super._took_over(c)

func _results() -> Array:
	return super._results() + [LabScore.box(self, "pure_luck", wins, [4, 4, 4], lifespan, [0, 1, 2])]

func _check() -> Dictionary:
	return {"ask": "Green took over a dish. What does that tell you about green?",
		"picks": [["crown", "It was better at surviving"], ["coin", "It got lucky"], ["blob-g1", "It started with more blobs"]],
		"right": 1, "why": "Every color had the same rules and the same start. One of them had to win in the end, and this time luck picked green."}

func _start_page() -> Array:
	return [
		LearnKit.trio([["blob-r1", "4 red", ""], ["blob-g1", "4 green", ""], ["blob-b1", "4 blue", ""]], 96),
		LearnKit.rich("No color gets any help. When two grown-ups bump, they have a baby, and a {coin} [b]coin flip[/b] picks which parent's color it gets.", 19),
		LearnKit.rich("Watch until one color is all that's left. If that takes longer than 3 minutes, the lab fast-forwards to the winner.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "All three start even. Who wins?",
			"picks": [["blob-r1", "Red"], ["blob-g1", "Green"], ["blob-b1", "Blue"]],
			"reply": func(k):
				var w := winner_of(0)
				if w < 0:
					return [-1, "You picked %s. Nobody had won yet when time ran out." % NAMES[k].to_lower()]
				if w == k:
					return [1, "You picked %s, and %s won. Nice guess! There was no way to know." % [NAMES[k].to_lower(), NAMES[k].to_lower()]]
				return [0, "You picked %s, but %s won. A 1 in 3 guess is hard!" % [NAMES[k].to_lower(), NAMES[w].to_lower()]]},
		{"ask": "Run it ten times. How often does the same color win?",
			"picks": [["", "All ten"], ["", "About a third"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "Equal starts mean equal chances, so each color wins [b]about a third[/b] of the time."]},
		{"ask": "Can a color come back from just one blob?",
			"picks": [["", "Yes, with luck"], ["", "No way"]],
			"reply": func(k): return [1 if k == 0 else 0, "It can! One lucky blob can have lots of babies. From [b]zero[/b], though, there's no way back."]},
	]

func _how() -> Array:
	return [
		LearnKit.heading("How the dish works"),
		LearnKit.trio([
			["blob-r1@56 blob-r1", "They grow up", "Babies need 9 seconds before they can have kids."],
			["coin", "They bump", "Two grown-ups make one baby. A coin flip picks its color."],
			["puddle-b", "They get old", "Each blob lives about 32 seconds, whatever its color."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Pick the color you think will win.\n[b]2.[/b]  Watch the graph. Notice when a color first drops under 20%.\n[b]3.[/b]  Run it three times and write down each winner.", 19),
		LearnKit.beside("magnifier", "Click any blob to see how old it is. Click the graph's lines to read any moment. You can pause whenever you like.", true, 100),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Every blob carries a version of the color trait. Scientists call each version an [b]allele[/b]. When the mix of alleles changes over time, that's [b]evolution[/b].", 19),
		LearnKit.coin_flip(),
		LearnKit.rich("Natural selection is one way the mix can change: a version that helps its owner becomes more common. But here no color helps anybody. Some blobs just happen to have more babies, and some die before they have any. Each new generation is a [b]random sample[/b] of the last one, and a random sample never matches perfectly.", 19),
		LearnKit.big("Small random changes add up. That's [b]genetic drift[/b]."),
		LearnKit.chart_lesson_one(),
		LearnKit.note("One example run. Blue won this time, but red or green could have."),
		LearnKit.rich("Leave it running long enough and drift has only two endings for a color. It reaches 100%, which is called [b]fixed[/b], or it hits 0% and is [b]lost[/b]. Once it's lost, only a mutation or a visitor could bring it back.", 19),
		LearnKit.beside("wheel", "If a color doesn't help or hurt, its chance of winning is simply [b]its share right now[/b]. Three equal colors get one chance in three each, and one of them always wins in the end.", false, 170),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["OpenStax: How populations change", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
			["Wikipedia: Genetic drift", "https://en.wikipedia.org/wiki/Genetic_drift"],
		]),
	]
