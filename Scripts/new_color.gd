extends DriftEvent

# EVENT 6: THE NEW COLOR
# A baby is born with a color nobody has seen before: gold. It's a mutation,
# and it is no better than any other color. Nearly every time it vanishes. Once
# in a while it takes over everything. Try it as often as you like.

const POP := 12
const GOLD := 3
const ODDS := 8                       # measured over 144 golden babies: 17 took over (12%)

# Kept for the whole visit, so the odds get clearer the longer you play.
static var tries := 0
static var vanished := 0
static var won := 0

var best := 0                        # the most gold blobs alive at once
var longest := 0.0
var _born_at := 0.0
var _second_said := false
var _half_said := false
var _score: Label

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
			"picks": [["", "Half the time"], ["", "About 1 in 8"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "About [b]1 in 8[/b]. It's one blob in a dish of 12, but also the youngest, so it has the most time left."]},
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
	super._on_new_run()
	_show_score()

func _build_controls() -> void:
	_score = LabUI.wrapped("", 14, Look.TEXT, 750)
	panel.body.add_child(_score)
	_show_score()

func _show_score() -> void:
	if _score:
		_score.text = "Golden babies so far: %d. Vanished: %d. Took over: %d." % [tries, vanished, won] if tries > 0 else "No golden baby yet. Chance to take over: about 1 in %d." % ODDS

func _button() -> Array: return ["blob-y1", "Make a golden baby" if fired == 0 else "Try another one"]
func _repeat() -> int: return AGAIN_WHEN_FULL
func _full_enough() -> int: return POP - 2
func _one_color_ends_it() -> bool: return false

# The next try unlocks when this gold has died out.
func _full_again() -> bool:
	return gold() == 0 and _alive().size() >= POP - 2

func gold() -> int:
	return counts_in(0)[GOLD]

func _fire() -> void:
	tries += 1
	_born_at = sim_time
	_second_said = false
	_half_said = false
	var grown_ups := _alive().filter(func(b): return b.is_mature)
	var parent = (grown_ups if not grown_ups.is_empty() else _alive()).pick_random()
	var at: Vector2 = dishes[0].clamp_point(parent.global_position + Vector2(randf_range(-40, 40), randf_range(-30, 30)), 26.0)
	var baby := add_blob(0, GOLD, at)
	births += 1
	best = maxi(best, 1)
	if parent.view:
		parent.view.pop(1.2)
	if baby.view:
		baby.view.pop(1.4)
	FxBits.burst(self, at, "glow", Color("ffd76a"), 60.0)
	FxBits.burst(self, at, "spark", Color("ffe9a0"), 80.0)
	FxBits.burst(self, at, "ring", Color("ffd76a"), 46.0)
	_show_score()

func _narrate() -> void:
	if phase != WAITING:
		return
	var g := gold()
	best = maxi(best, g)
	longest = maxf(longest, sim_time - _born_at)
	if g == 0:
		vanished += 1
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

func _ready_line() -> String:
	return "Nobody here is golden. Press the button and one baby will be born with a brand-new color."

func _fired_line() -> String:
	return "There it is! It has to grow up and have a baby before it dies, or the color is gone." 

func _check_end() -> void:
	if fired > 0 and gold() > 0 and colors_left(0) == 1:
		won += 1
		note("Gold took over the whole dish")
		_show_score()
		finish(_summary())
		return
	super._check_end()

func _summary() -> Dictionary:
	if gold() > 0 and colors_left(0) == 1:
		return {"title": "Gold took over!", "picture": "blob-y1",
			"words": "Every blob here comes from [b]one[/b] golden baby.\n\nIt wasn't better at anything. It won a 1 in %d long shot. Every version of a gene that everybody shares today was once a single new copy like this one." % ODDS}
	if gold() == 0:
		return {"title": "Gold didn't make it", "picture": "puddle-y",
			"words": "%s\n\nThat's normal. A new mutation starts as a single copy, so one unlucky moment is enough to lose it, even if it would have been useful." % ("The golden baby's family died out." if fired == 1 else "%d golden babies, and each family died out." % fired)}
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
	return [["egg", str(fired), "golden bab%s this run" % ("y" if fired == 1 else "ies")], ["blob", str(best), "most golden blobs at once"],
		["clock", LabUI.clock(longest), "longest golden family"], ["chart", LabUI.clock(sim_time), "run time"]]

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["blob-r1 blob-g1 blob-b1", "12 blobs", "They breed and grow old like in Lesson 1."],
			["blob-y1", "The golden baby", "The button makes one, next to a random parent."],
			["wheel", "No help", "From then on gold follows the same rules as everybody."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Make a golden baby. Click on it to follow it around.\n[b]2.[/b]  When gold dies out, try again. Do at least five.\n[b]3.[/b]  Look at your score. In the long run gold wins about 1 time in 8.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Where do new colors come from in the first place? From [b]mutations[/b]: small copying mistakes when genes are passed on. Everybody has some. Most do nothing you'd ever notice.", 19),
		LearnKit.big("A new mutation starts as [b]one copy[/b], in one single individual."),
		LearnKit.rich("Remember Lesson 2: your chance of taking over is your share at the start. One newcomer in a group of 12 has a share of 1 in 12. Here it does a bit better, about 1 in 8, because it's the youngest and has the most time left to have babies. In a big group the chance is tiny, so nearly every mutation is lost, usually within a few generations.", 19),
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
