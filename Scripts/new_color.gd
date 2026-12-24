extends DriftEvent

# EVENT 6: THE NEW COLOR
# A baby is born with a color nobody has seen before: gold. It's a mutation,
# and it is no better than any other color. Nearly every time it vanishes. Once
# in a while it takes over everything. Try it as often as you like.

const POP := 12
const GOLD := 3
const ODDS := 7                       # measured over 316 golden babies: 45 took over (14%)

# Kept in the browser, so the odds get clearer the longer you play.
var vanished: int = Seen.recall("score", "gold_vanished", 0)
var won: int = Seen.recall("score", "gold_won", 0)
var tries: int = vanished + won      # one more while a golden baby is alive

var best := 0                        # the most gold blobs alive at once
var longest := 0.0
var _born_at := 0.0
var _second_said := false
var _half_said := false
var _score: Label
var due := false                     # the next baby born is the golden one
var _blocked_said := false

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [4, 4, 4, 0])]
	colors_used = 4
	lifespan = 32.0
	time_limit = 600.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "The New Color"
func _question() -> String: return "One blob is born a color nobody has. What happens to it?"
func _takeaway() -> String: return "Most new mutations [b]vanish[/b]. A very few take over, by luck alone."
func _start_picture() -> String: return "blob-y1"
func _check() -> Dictionary:
	return {"ask": "A useful new mutation shows up in one single frog. What most likely happens to it?",
		"picks": [["crown", "It spreads, because it helps"], ["puddle-y", "It gets lost by bad luck"], ["", "Every frog gets it at once"]],
		"right": 1, "why": "One copy is easy to lose. Even a useful mutation usually vanishes before selection can help it."}

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["blob-r1 blob-g1 blob-b1", "12 blobs", "The usual three colors."],
			["blob-y1", "One golden baby", "A mutation: a tiny copying mistake in a gene."],
			["wheel", "Then it's luck", "Gold isn't better or worse."],
		], 96),
		LearnKit.rich("If gold dies out, you can try again right away. Your score is kept.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "One golden blob among 12. How often does gold take over?",
			"picks": [["", "Half the time"], ["", "About 1 in 7"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "About [b]1 in 7[/b]. It's one blob in a dish of 12, but also the youngest, so it has the most time left."]},
		{"ask": "Gold did take over. Was it better?",
			"picks": [["crown", "It must be"], ["coin", "No, lucky"]],
			"reply": func(k): return [1 if k == 1 else 0, "Just lucky. Gold follows the same rules as everybody else."]},
		{"ask": "In a dish of 1,000 blobs, gold's chance is...",
			"picks": [["", "Bigger"], ["", "The same"], ["", "Much smaller"]],
			"reply": func(k): return [1 if k == 2 else 0, "Much smaller: only a few in [b]1,000[/b]. The bigger the crowd, the longer the odds for one newcomer."]},
	]

func _on_new_run() -> void:
	best = 0
	longest = 0.0
	_second_said = false
	_half_said = false
	due = false
	super._on_new_run()
	_show_score()

func _build_controls() -> void:
	_score = LabUI.wrapped("", 14, Look.TEXT, 750)
	panel.body.add_child(_score)
	_show_score()

func _show_score() -> void:
	if _score:
		_score.text = "Golden babies so far: %d. Vanished: %d. Took over: %d." % [tries, vanished, won] if tries > 0 else "No golden baby yet. Chance to take over: about 1 in %d." % ODDS

func _button() -> Array: return ["blob-y1", "Make a golden baby" if fired == 0 else "Try again"]
func _repeat() -> int: return AGAIN_WHEN_FULL
func _full_enough() -> int: return POP - 2
func _one_color_ends_it() -> bool: return false

# The next try unlocks when this gold has died out.
func _full_again() -> bool:
	return not due and gold() == 0 and _alive().size() >= POP - 2

func gold() -> int:
	return counts_in(0)[GOLD]

# A mutation happens while a gene is being copied, so it needs a birth. The
# next baby born in the dish is the golden one.
func _fire() -> void:
	due = true
	_second_said = false
	_half_said = false
	_blocked_said = false

func _child_color(a: Dictionary, b: Dictionary) -> int:
	return GOLD if due else super._child_color(a, b)

func _on_birth(a: Dictionary, b: Dictionary, baby: CharacterBody2D) -> void:
	var at := baby.global_position
	if due:
		due = false
		tries += 1
		_born_at = sim_time
		best = maxi(best, 1)
		if baby.view:
			baby.view.pop(1.4)
		FxBits.burst(self, at, "glow", Color("ffd76a"), 60.0)
		FxBits.burst(self, at, "spark", Color("ffe9a0"), 80.0)
		FxBits.burst(self, at, "ring", Color("ffd76a"), 46.0)
		LabFloat.words(self, at - Vector2(0, 40), "Mutation!", 30, Color("ffd76a"))
		say("There it is! It has to grow up and have a golden baby before it dies, or the color is gone.", "blob-y1")
		_show_score()
	elif a["color_trait"] == GOLD or b["color_trait"] == GOLD:
		if baby.color_trait == GOLD:
			LabFloat.words(self, at - Vector2(0, 40), "Golden baby!", 26, Color("ffd76a"))
			FxBits.burst(self, at, "spark", Color("ffe9a0"), 60.0)
		else:
			var name_text: String = NAMES[baby.color_trait].to_lower()
			LabFloat.words(self, at - Vector2(0, 40), "It's %s" % name_text, 26, TINTS[baby.color_trait].lightened(0.45))
			if gold() == 1:
				say("Gold had a baby, but the coin flip picked the other parent's color: %s." % name_text, "coin")

# Bumping only makes a baby when there's an empty spot, for every color.
func _no_room(a: Dictionary, b: Dictionary, at: Vector2) -> void:
	if a["color_trait"] != GOLD and b["color_trait"] != GOLD:
		return
	LabFloat.words(self, at - Vector2(0, 40), "No room!", 24, Look.WHITE)
	if not _blocked_said:
		_blocked_said = true
		say("Gold met a partner, but the dish is full. Any color has to wait until somebody dies.", "blob-y1")

# Young, grown and old blobs from the start, so births and deaths are already
# going on when gold arrives.
func start_simulation() -> void:
	super.start_simulation()
	for b in blobs:
		b.age = b.lifespan * randf_range(0.0, 0.9)
		b.is_mature = b.age >= b.maturation_time
	grown = true
	if not bars.is_empty() and bars[0]["graph"]:
		bars[0]["graph"].grow_until = 0.0

func _narrate() -> void:
	if phase != WAITING or due:
		return
	var g := gold()
	best = maxi(best, g)
	longest = maxf(longest, sim_time - _born_at)
	if g == 0:
		vanished += 1
		Seen.keep("score", "gold_vanished", vanished)
		note("Gold vanished after %d seconds" % int(sim_time - _born_at))
		phase = READY
		_show_score()
		_refresh_buttons()
		say("Gold is gone, after %d seconds. That's what happens to most mutations. Try again?" % int(sim_time - _born_at), "puddle-y")
	elif g * 2 >= _alive().size() and not _half_said and _alive().size() > 4:
		_half_said = true
		say("Half the dish is golden! It started as one single baby.", "blob-y1")
	elif g >= 2 and not _second_said:
		_second_said = true
		say("Gold had a baby! Two is much safer than one.", "blob-y1")

func _opening_line() -> String:
	return "Twelve blobs, some young and some old. Not one of them is golden."

func _ready_line() -> String:
	return "Nobody here is golden. Press the button and the next baby born will have a brand-new color."

func _fired_line() -> String:
	return "The next baby born in this dish will be golden. Watch for it!"

func _check_end() -> void:
	if fired > 0 and gold() > 0 and colors_left(0) == 1:
		won += 1
		Seen.keep("score", "gold_won", won)
		note("Gold took over the whole dish")
		_show_score()
		finish(_summary())
		return
	super._check_end()

func _summary() -> Dictionary:
	if due and fired == 1:
		return {"title": "Gold never got here", "picture": "blob-y1",
			"words": "You stopped before the next baby was born. Run it again and give it a few seconds."}
	if gold() > 0 and colors_left(0) == 1:
		return {"title": "Gold took over!", "picture": "blob-y1",
			"words": "Every blob here comes from [b]one[/b] golden baby.\n\nIt wasn't better at anything. It won a 1 in %d long shot. Every version of a gene that everybody shares today was once a single new copy like this one." % ODDS}
	if gold() == 0:
		return {"title": "Gold didn't make it", "picture": "puddle-y",
			"words": "%s\n\nThat's normal. A new mutation starts as a single copy, so one unlucky moment is enough to lose it, even if it would have been useful." % ("The golden baby's family died out." if fired - int(due) == 1 else "%d golden babies, and each family died out." % (fired - int(due)))}
	return {"title": "Gold is still in the game!", "picture": "blob-y1",
		"words": "You stopped with %d golden blob%s in the dish. It started as one baby.\n\nFrom here its chance of taking over is its share right now: %d%%." % [gold(), "" if gold() == 1 else "s", int(round(shares_in(0)[GOLD]))]}

func _results() -> Array:
	if fired == 0:
		return super._results()
	var out: Array = [LabCompare.between(before, shares_in(0), "", Look.WHITE, "Before", "Now")]
	var box := LabUI.column(4)
	box.add_child(LabUI.heading("All your golden babies", 17))
	var bar := LabBar.make([Color("7f93b8"), TINTS[GOLD]], 20)
	bar.show_counts([vanished, won], true)
	box.add_child(bar)
	box.add_child(LabUI.wrapped("%d born, %d vanished, %d took over. In the long run, about 1 in %d should." % [tries, vanished, won, ODDS], 14, Look.TEXT, 700))
	out.append(box)
	return out

func _facts() -> Array:
	if fired == 0:
		return super._facts()
	return [["egg", str(fired - int(due)), "golden bab%s this run" % ("y" if fired - int(due) == 1 else "ies")], ["blob", str(best), "most golden blobs at once"],
		["clock", LabUI.clock(longest), "longest golden family"], ["chart", LabUI.clock(sim_time), "run time"]]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["blob-r1 blob-g1 blob-b1", "12 blobs", "Young and old ones, living like in Lesson 1."],
			["blob-y1", "The golden baby", "After you press the button, the next baby born is golden."],
			["wheel", "No help", "From then on gold follows the same rules as everybody."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Make a golden baby. Click on it to follow it around.\n[b]2.[/b]  When gold dies out, try again. Do at least five.\n[b]3.[/b]  Look at your score. In the long run gold wins about 1 time in 7.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Where do new colors come from in the first place? From [b]mutations[/b]: small copying mistakes when genes are passed on. Everybody has some. Most do nothing you'd ever notice.", 19),
		LearnKit.big("A new mutation starts as [b]one copy[/b], in one single individual."),
		LearnKit.rich("Remember Lesson 2: your chance of taking over is your share at the start. One newcomer in a group of 12 has a share of 1 in 12. Here it does a bit better, about 1 in 7, because it's the youngest and has the most time left to have babies. In a big group the chance is tiny, so nearly every mutation is lost, usually within a few generations.", 19),
		LearnKit.wheel(),
		LearnKit.beside("coin", "In 1968 Motoo Kimura noticed something neat. A bigger group makes [b]more[/b] mutations, but each has a [b]smaller[/b] chance. The two cancel out, so harmless changes pile up at a steady pace. Scientists use that as a clock to work out how long ago two species split.", true, 120),
		LearnKit.rich("Even a [b]helpful[/b] mutation is usually lost while it's rare. Selection can only help once there are enough copies that bad luck can't wipe them out.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Kimura 1968: drift and DNA", "https://doi.org/10.1038/217624a0"],
			["Wikipedia: Fixation", "https://en.wikipedia.org/wiki/Fixation_(population_genetics)"],
			["Wikipedia: Molecular clock", "https://en.wikipedia.org/wiki/Molecular_clock"],
		]),
	]
