extends DriftLab

# LESSON 2: THE LONG SHOT
# 8 blue, 2 red, 2 green. A color's chance of taking over is its share at the
# start. A tally across runs lets you check that for yourself.

const MIX := [2, 2, 8]

# Kept for the whole visit, not just one run.
static var wins: Array = [0, 0, 0]
static var unfinished := 0

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(14, MIX.duplicate())]
	lifespan = 28.0
	time_limit = 150.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "The Long Shot"
func _question() -> String: return "Can a rare color beat a common one on luck alone?"
func _takeaway() -> String: return "Your chance of taking over is [b]your share at the start[/b]."
func _start_picture() -> String: return "blob-r2"

func _start_page() -> Array:
	return [
		LearnKit.trio([["blob-b1 blob-b1 blob-b1", "8 blue", ""], ["blob-r1", "2 red", ""], ["blob-g1", "2 green", ""]], 88),
		LearnKit.rich("Same rules as Lesson 1, but the start isn't even. Blue has a big head start, and it still isn't better at anything.", 19),
		LearnKit.rich("A scoreboard counts who wins each run. The more you run it, the more it tells you.", 19),
	]

static func expected(c: int) -> int:
	return int(round(float(MIX[c]) / 12.0 * 100.0))

func _guesses() -> Array:
	return [
		{"ask": "Blue starts with 8. Does blue have to win?",
			"picks": [["blob-b1", "Yes, always"], ["blob-r1", "No, not always"]],
			"reply": func(k): return [1 if k == 1 else 0, "Blue wins [b]about 2 runs in 3[/b]. Red and green take the rest."]},
		{"ask": "How often does red win?",
			"picks": [["", "1 in 3"], ["", "1 in 6"], ["", "Never"]],
			"reply": func(k): return [1 if k == 1 else 0, "Red starts as 2 of 12, so it wins [b]1 run in 6[/b]."]},
		{"ask": "If a rare color wins, was it better?",
			"picks": [["", "It must be"], ["", "No, just lucky"]],
			"reply": func(k): return [1 if k == 1 else 0, "Every color plays by the same rules here. A long shot is just unlikely, not impossible."]},
	]

func _took_over(c: int) -> Dictionary:
	wins[c] += 1
	if c == 2:
		return {"title": "Blue took over!", "picture": "blob-b1",
			"words": "The favorite won. Blue started with 67% of the blobs, so this is what you'd expect most of the time.\n\nBlue was never better. It just had more tickets in the draw."}
	return {"title": "The long shot came in!", "picture": LabUI.BLOB_PICS[c],
		"words": "%s started with only 17%% of the blobs and still took over.\n\nThat's rare, but it was always possible. Nothing about %s was special. This was simply its lucky run." % [NAMES[c], NAMES[c].to_lower()]}

func _time_up(c: int) -> Dictionary:
	unfinished += 1
	var out := super._time_up(c)
	out["words"] = "Time ran out before anyone won, with %s at %d%%.\n\nThis run doesn't count on the scoreboard." % [NAMES[c].to_lower(), int(round(shares_in(0)[c]))]
	return out

func _died_out() -> Dictionary:
	unfinished += 1
	return super._died_out()

func _results() -> Array:
	var out := super._results()
	var total: int = wins[0] + wins[1] + wins[2]
	var rows: Array = []
	for c in [2, 0, 1]:
		var got := "%d of %d" % [wins[c], total] if total > 0 else "none yet"
		if total > 0:
			got += "  (%d%%)" % int(round(float(wins[c]) / float(total) * 100.0))
		rows.append([LabUI.blob_picture(c, 34), "%d%%" % expected(c), got])
	var box := LabUI.column(2)
	box.add_child(LabUI.heading("Your scoreboard", 19))
	box.add_child(LabUI.table(["", "should win", "has won"], rows, 16))
	var note := "Too few runs to judge yet. Keep going!" if total < 6 else "The more you run it, the closer these get."
	if unfinished > 0:
		note += " (%d run%s didn't finish.)" % [unfinished, "" if unfinished == 1 else "s"]
	box.add_child(LabUI.wrapped(note, 14, Look.DIM))
	out.append(box)
	return out

func _narrate() -> void:
	var n := counts_in(0)
	for c in [0, 1]:
		if n[c] == 1 and not middle_said:
			middle_said = true
			say("Only one %s blob left! If it dies before having a baby, that color is finished." % NAMES[c].to_lower(), LabUI.BLOB_PICS[c])
			return
	super._narrate()

func _how() -> Array:
	return [
		LearnKit.heading("How the dish works"),
		LearnKit.trio([
			["blob-b1", "8 blue, 2 red, 2 green", "Color does nothing. Everyone lives and breeds the same way."],
			["trophy", "One color wins", "The run ends when a single color is left."],
			["wheel", "The scoreboard", "It compares who won with who should have."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Guess the winner before you start.\n[b]2.[/b]  Watch how fast a rare color drops to a single blob.\n[b]3.[/b]  Run it six times or more, then compare the two columns on the scoreboard.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Lesson 1 showed that a color can take over by luck. This lesson asks [b]how likely[/b] that is, and there's an exact answer.", 19),
		LearnKit.big("Your chance of taking over is [b]your share right now[/b]."),
		LearnKit.wheel(),
		LearnKit.rich("Half the blobs? A 50% chance. One in ten? A 10% chance. Motoo Kimura worked this out in 1962, and it holds for any population size. Size changes how [b]long[/b] it takes, not the odds.", 19),
		LearnKit.rich("So rare versions almost always disappear. A brand-new mutation starts as one single copy, which means its chance of ever becoming common is tiny, even if it's useful. That's one big reason small groups lose their variety.", 19),
		LearnKit.beside("coin", "It does [b]not[/b] say the common color always wins. A 1 in 6 shot still comes in one time in six.", true, 110),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Kimura 1962: the original math", "https://doi.org/10.1093/genetics/47.6.713"],
			["OpenStax: How populations change", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
		]),
	]
