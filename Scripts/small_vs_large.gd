extends TwoDishes

# LESSON 3: SMALL VS LARGE
# 9 blobs next to 27, same mix, same crowding. Each dish's floor matches the
# number of blobs it holds, so size is the only thing that differs.

const CAPS := [12, 36]
const RADIUS := 304.0

var _said: Array = [false, false]
var _first_settled := false

func _plan() -> void:
	var small := RADIUS * sqrt(float(CAPS[0]) / float(CAPS[1]))
	dishes = [
		LabDish.round_dish(Vector2(187, 502), small).holds(CAPS[0], [3, 3, 3], "Small", Color("ffc85c")),
		LabDish.round_dish(Vector2(525, 246), RADIUS).holds(CAPS[1], [9, 9, 9], "Large", Color("8fd0ff")),
	]
	young_scale = 0.075
	adult_scale = 0.11
	lifespan = 34.0
	time_limit = 165.0
	props = [["microscope", Vector2(752, 590), 0.52], ["flask", Vector2(610, 604), 0.5], ["scissors-0", Vector2(452, 588), 0.42]]

func _title() -> String: return "Small vs Large"
func _question() -> String: return "Why does group size change how fast drift works?"
func _takeaway() -> String: return "Drift is [b]fast and wild[/b] in small groups, slow and steady in big ones."
func _start_picture() -> String: return "dish-mix"
# play on until one of the two has settled
func _undecided() -> bool: return colors_left(0) > 1 and colors_left(1) > 1
func _check() -> Dictionary:
	return {"ask": "10 wolves live on an island and 1,000 on the mainland. Where does chance change the mix faster?",
		"picks": [["dish-b", "On the island"], ["dish-mix", "On the mainland"], ["", "The same in both"]],
		"right": 0, "why": "With 10 wolves, a single lucky or unlucky one changes a tenth of the group. Among 1,000 it hardly shows."}

func _on_new_run() -> void:
	_said = [false, false]
	_first_settled = false

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["blob-r1@66 blob-g1@66 blob-b1@66", "Small dish: 9 blobs", "Room for 12"],
			["blob-r1 blob-g1 blob-b1 blob-r1 blob-g1", "Large dish: 27 blobs", "Room for 36"],
		], 84),
		LearnKit.rich("Both dishes start with the same mix, a third of each color, and both are equally crowded. The [b]only[/b] difference is how many blobs live there.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Which dish ends up with one color first?",
			"picks": [["blob-r1", "Small"], ["dish-mix", "Large"], ["", "Same time"]],
			"reply": func(k):
				var s: bool = winner_of(0) >= 0
				var l: bool = winner_of(1) >= 0
				if not s and not l:
					return []
				if s and l:
					return [-1, "Both settled this time! Usually the small one is far ahead."]
				var first := 0 if s else 1
				return [1 if k == first else 0, "The [b]%s[/b] dish settled first%s." % ["small" if first == 0 else "large", "" if first == 0 else ", which is rare"]]},
		{"ask": "Whose final mix is easier to guess?",
			"picks": [["blob-r1", "Small"], ["dish-mix", "Large"]],
			"reply": func(k): return [1 if k == 1 else 0, "The [b]large[/b] one. It stays close to where it started."]},
		{"ask": "Same rules in both. So why does size matter?",
			"picks": [["", "Big groups are stronger"], ["", "One blob counts for more"]],
			"reply": func(k): return [1 if k == 1 else 0, "Among 9 blobs, one lucky birth is a big deal. Among 27 it barely shows."]},
	]

func _narrate() -> void:
	for i in range(2):
		if _said[i] or (colors_left(i) > 1):
			continue
		_said[i] = true
		var who: String = ["small", "large"][i]
		if alive_in(i).is_empty():
			say("The %s dish died out. Tiny groups don't just swing around, they can vanish." % who, "puddle-b")
		elif not _first_settled:
			_first_settled = true
			say("The %s dish is all %s now! Look at the %s one. Same rules, and it has hardly moved." % [who, NAMES[winner_of(i)].to_lower(), ["large", "small"][i]], LabUI.BLOB_PICS[winner_of(i)])
		else:
			say("The %s dish settled too. It just took a lot longer." % who, LabUI.BLOB_PICS[winner_of(i)])
		return
	if not middle_said and sim_time > GROW_UP + 16.0:
		middle_said = true
		say("Compare the two graphs. The small dish jumps around. The large one stays near a third each.")

func _verdict() -> Dictionary:
	var s := int(round(drift_of(0)))
	var l := int(round(drift_of(1)))
	var words := "The small dish %s. The large dish %s.\n\nThey started exactly the same. A few lucky births swing a small group a lot. In a big group they mostly cancel out." % [_state_of(0), _state_of(1)]
	if s > l:
		return {"title": "The small dish moved more!", "picture": "blob-r1", "words": words}
	return {"title": "Surprise! The large dish moved more", "picture": "dish-mix",
		"words": words + " This run was an exception. Try it again and you'll probably see the usual pattern."}

func _facts() -> Array:
	return [["chart", "%d%%" % int(round(drift_of(0))), "how far the small dish moved"], ["chart", "%d%%" % int(round(drift_of(1))), "how far the large dish moved"],
		["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"]]

func _how() -> Array:
	return [
		LearnKit.heading("How the dishes work"),
		LearnKit.trio([
			["dish-mix", "Two sealed dishes", "9 blobs and 27 blobs. Nobody can cross."],
			["blob-g1", "Same crowding", "The small dish is smaller, so both feel equally full."],
			["hourglass", "The end", "The run stops when both settle. After 2:45, one is enough."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Guess which dish settles on one color first.\n[b]2.[/b]  Watch both graphs for 20 seconds. Which one jumps more?\n[b]3.[/b]  Run it three times and compare how far each dish moved.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Flip a {coin} coin 10 times and 7 heads is no surprise. Flip it 1,000 times and 700 heads basically never happens. Small samples are wild, big samples are steady.", 19),
		LearnKit.rich("Every generation is a sample of the last one. So if one blob out of 10 dies without babies, a [b]tenth[/b] of the group's genes go with it. In a group of 100, the same accident takes 1%.", 19),
		LearnKit.chart_sizes(),
		LearnKit.note("The same idea with even bigger differences: 8 blobs against 200."),
		LearnKit.big("Small groups take [b]small samples[/b], and small samples are wild."),
		LearnKit.rich("Size also decides how long it takes. The time until one version takes over grows with the size of the group. A tiny group can get there in a few generations. For a group of millions it can take longer than the species has existed.", 19),
		LearnKit.beside("seal", "That's why biologists worry about small groups of animals. Below a few dozen parents, drift removes variety faster than new mutations can bring it back.", true, 130),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Kimura & Ohta 1969: how long it takes", "https://doi.org/10.1093/genetics/61.3.763"],
			["OpenStax: How populations change", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
		]),
	]
