extends TwoDishes

# LESSON 7: ONLY A FEW PARENTS
# Two dishes with the same number of blobs. On the left everybody can have
# babies. On the right only the blobs wearing a crown can. A crown always goes
# to a random grown-up, so no color is ever favored: this is still pure drift.
#
# In both dishes a pair fills up to LITTER free spots at once. Without that, a
# handful of parents could not keep the right dish as full as the left one,
# and the lesson needs both crowds to stay the same size. For the same reason
# crowned blobs walk toward each other when there is room for babies.

const EACH := 7                          # blobs of each color, in each dish
const LITTER := 6
const FEW := 1
const CROWN_DROP := 1.6                  # seconds before the crowns come down

static var crowns := 3                   # the slider on the start page

var lost_at: Array = [-1.0, -1.0]        # when each dish lost its first color
var had_kids: Array = [{}, {}]           # every blob that ever became a parent
var _crowned := false
var _said: Array = [false, false]
var _hop_said := false
var _next_id := 0
var _seek_time := 0.0

func _plan() -> void:
	dishes = [
		LabDish.tray(Vector2(213, 350)).holds(EACH * 3, [EACH, EACH, EACH], "Everybody", Color("8fd0ff")),
		LabDish.tray(Vector2(638, 350)).holds(EACH * 3, [EACH, EACH, EACH], "%d parents" % crowns, Color("ffd76a")),
	]
	young_scale = 0.075
	adult_scale = 0.11
	time_limit = 150.0
	wide_title = true

func _title() -> String: return "Only a Few Parents"
func _question() -> String: return "Two crowds of the same size. Can one of them drift faster?"
func _takeaway() -> String: return "Drift's speed depends on [b]how many blobs have babies[/b], not on how many blobs there are."
func _start_picture() -> String: return "crown"

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["blob-r1@66 blob-g1@66 blob-b1@66", "Left dish: everybody", "21 blobs. Any two grown-ups can have babies."],
			["crown", "Right dish: crowns only", "Also 21 blobs, but only the ones with a crown can."],
		], 100),
		_crown_slider(),
		LearnKit.rich("Crowns are handed out by [b]luck[/b]. When a crowned blob dies, its crown lands on another grown-up, whatever its color.", 18),
	]

func _crown_slider() -> Control:
	var box := PanelContainer.new()
	var s := LabUI.inset(16)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", s)
	var col := LabUI.column(-4)
	box.add_child(col)
	var line := LabUI.row(6)
	line.add_child(Look.label("Crowns in the right dish", 17, Look.WHITE, 800))
	line.add_child(LabUI.spring())
	var now := Look.label(str(crowns), 20, Look.AMBER, 900)
	line.add_child(now)
	col.add_child(line)
	var slide := LabSlider.make(3, 10, crowns, 1.0, "crown")
	slide.notches = 8
	slide.changed.connect(func(v: float):
		crowns = int(v)
		now.text = str(crowns))
	col.add_child(slide)
	return box

func _guesses() -> Array:
	return [
		{"ask": "Which dish loses a color first?",
			"picks": [["blob-g1", "Everybody"], ["crown", "Only crowns"], ["", "It's a tie"]],
			"reply": func(k):
				var f := _first_loser()
				if f < 0:
					return [-1, "Neither dish lost a color this time. The crowned one usually does first."]
				return [1 if k == f else 0, "The [b]%s[/b] dish did, at %s%s." % ["crowned" if f == FEW else "everybody", LabUI.clock(lost_at[f]), "" if f == FEW else ". That's the rarer way round"]]},
		{"ask": "Both dishes hold 21 blobs. Who drifts like a small group?",
			"picks": [["blob-g1", "Everybody"], ["crown", "Only crowns"], ["", "Neither"]],
			"reply": func(k): return [1 if k == FEW else 0, "The [b]crowned[/b] one. Only the parents' genes get copied, so the rest of the crowd hardly counts."]},
		{"ask": "Crowns land by luck. Is this drift or selection?",
			"picks": [["coin", "Drift"], ["trophy", "Selection"]],
			"reply": func(k): return [1 if k == 0 else 0, "[b]Drift.[/b] No color makes a crown more likely. If the strongest blob always got it, that would be selection."]},
	]

func _first_loser() -> int:
	if lost_at[0] < 0.0 and lost_at[1] < 0.0:
		return -1
	if lost_at[0] < 0.0:
		return 1
	if lost_at[1] < 0.0:
		return 0
	return 0 if lost_at[0] < lost_at[1] else 1

# ---------------------------------------------------------------------------
#  THE RUN
# ---------------------------------------------------------------------------
func _on_new_run() -> void:
	lost_at = [-1.0, -1.0]
	had_kids = [{}, {}]
	_crowned = false
	_said = [false, false]
	_hop_said = false
	dishes[FEW].title = "%d parents" % crowns

# Blobs of every age from the start, so both crowds turn over evenly.
func start_simulation() -> void:
	super.start_simulation()
	for b in blobs:
		b.age = b.lifespan * randf_range(0.0, 0.9)
		b.is_mature = b.age >= b.maturation_time
	grown = true
	for strip in bars:
		if strip["graph"]:
			strip["graph"].grow_until = 0.0

func _opening_line() -> String:
	return "Same crowd on both sides, some young and some old. Watch the right dish. Here come the crowns!"

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b := super.add_blob(dish, color, at, shape, eyes)
	b.can_breed = dish != FEW
	_next_id += 1
	b.set_meta("id", _next_id)
	return b

func crowned() -> Array:
	return alive_in(FEW).filter(func(b): return b.can_breed)

func _process(delta: float) -> void:
	super._process(delta)
	if not simulation_running or ended or held:
		return
	if sim_time >= CROWN_DROP:
		_hand_out_crowns()
		_seek_time -= delta
		if _seek_time <= 0.0:
			_seek_time = 0.5
			if alive_in(FEW).size() < dishes[FEW].cap:
				seek_partners(crowned())
	for i in range(2):
		if lost_at[i] < 0.0 and colors_left(i) < 3:
			lost_at[i] = sim_time

# Keeps the right number of crowns in the dish. Who gets one is a lottery among
# the grown-ups without a crown, and it never looks at color.
func _hand_out_crowns() -> void:
	var missing := crowns - crowned().size()
	if missing <= 0:
		return
	var hopeful := alive_in(FEW).filter(func(b): return b.is_mature and not b.can_breed)
	hopeful.shuffle()
	for b in hopeful.slice(0, missing):
		_crown(b)
	if not _crowned:
		_crowned = true
		say("Those %d are the only ones on the right who can have babies. Luck picked them." % crowns, "crown")
	elif not _hop_said and sim_time > 8.0:
		_hop_said = true
		say("A crowned blob died, so its crown went to somebody else. Pure luck again.", "crown")

func _crown(b) -> void:
	b.can_breed = true
	FxBits.burst(self, b.global_position, "ring", Color("ffd76a"), 40.0)
	FxBits.burst(self, b.global_position - Vector2(0, 26), "spark", Color("ffe9a0"), 52.0)
	if b.view:
		b.view.crown = true
		b.view.crown_drop = 1.0
		b.view.pop(1.2)

# A pair's babies fill the free spots. Each baby gets its own coin flip.
func _on_reproduce(a: Dictionary, b: Dictionary, at: Vector2) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if not simulation_running:
		return
	var i := dish_at(at)
	var free: int = mini(LITTER, dishes[i].cap - alive_in(i).size())
	for k in range(free):
		var spread := Vector2.from_angle(randf() * TAU) * (0.0 if k == 0 else 26.0)
		add_blob(i, _child_color(a, b), dishes[i].clamp_point(at + spread, 12.0))
		births += 1
	if free > 0:
		for id in [a.get("id", 0), b.get("id", 0)]:
			had_kids[i][id] = true

func _check_end() -> void:
	for i in range(2):
		if colors_left(i) <= 1:
			dishes[i].settled = true
	if dishes[FEW].settled and (dishes[0].settled or sim_time >= 60.0) or sim_time >= time_limit:
		finish(_verdict())

func _narrate() -> void:
	for i in [FEW, 0]:
		if not _said[i] and lost_at[i] >= 0.0:
			_said[i] = true
			var gone := counts_in(i).find(0)
			if i == FEW:
				say("%s is gone on the right! None of the crowned blobs passed it on." % NAMES[gone], "puddle-" + LabView.COLOR_KEYS[gone])
			else:
				say("%s is gone on the left. With this many parents it usually takes longer." % NAMES[gone], "puddle-" + LabView.COLOR_KEYS[gone])
			return
	if not middle_said and sim_time > 22.0:
		middle_said = true
		say("Both dishes are just as crowded. Now compare how hard the two graphs swing.")

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _verdict() -> Dictionary:
	var f := _first_loser()
	var words := "Both dishes held 21 blobs the whole time. On the left, [b]%d[/b] different blobs became parents. On the right, only [b]%d[/b] did.\n\nEvery baby is a copy of a parent, so fewer parents means bigger lucky swings." % [had_kids[0].size(), had_kids[1].size()]
	if f == FEW:
		return {"title": "Fewer parents, faster drift!", "picture": "crown", "words": words}
	if f < 0:
		return {"title": "Every color hung on!", "picture": "dish-mix", "words": words + " Nobody lost a color this time, so run it again."}
	return {"title": "Surprise! The left dish lost one first", "picture": "dish-mix",
		"words": words + " This run went the rarer way. Try a few more."}

func _facts() -> Array:
	return [["blob", str(had_kids[0].size()), "blobs became parents on the left"], ["heart", str(had_kids[1].size()), "became parents on the right"],
		["chart", "%d%%" % int(round(drift_of(0))), "how far the left mix moved"], ["chart", "%d%%" % int(round(drift_of(1))), "how far the right mix moved"]]

func _check() -> Dictionary:
	return {"ask": "A herd has 100 seals, but one male fathers almost every pup. How does it drift?",
		"picks": [["blob-g1", "Slowly, like 100 seals"], ["crown", "Fast, like a tiny herd"], ["", "It doesn't drift"]], "right": 1,
		"why": "Only parents pass on genes. With one father, the herd drifts about as fast as a group of 4, however many seals lie on the beach."}

func _how() -> Array:
	return [
		LearnKit.heading("How the dishes work"),
		LearnKit.trio([
			["blob-r1@60 blob-g1@60 blob-b1@60", "Same crowd", "21 blobs in each dish, 7 of every color."],
			["blob-g1", "Left: everybody", "Any two grown-ups can have babies."],
			["crown", "Right: crowns only", "Only crowned blobs can. Luck decides who gets a crown."],
		], 92),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Set the number of crowns to 3 and make your guesses.\n[b]2.[/b]  Watch both graphs. The dishes stay equally full, but one graph swings harder.\n[b]3.[/b]  Run it again with 10 crowns. Can you still tell the dishes apart?", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("Small groups drift faster. But \"small\" doesn't mean how many are alive. It means how many get to be [b]parents[/b], because only parents pass on their genes.", 19),
		LearnKit.chart_parents(),
		LearnKit.note("Blue's share in ten example populations of 20 blobs. On the right, 3 random blobs are the parents of each new generation."),
		LearnKit.big("Count the [b]parents[/b], not the crowd."),
		LearnKit.rich("Scientists have a number for this. The [b]effective population size[/b] is the size of an ordinary group that would drift just as fast. A herd with 99 females and 1 father has 100 animals, but it drifts like a group of about [b]4[/b].", 19),
		LearnKit.beside("seal", "On an elephant seal beach, one big male can father more than [b]90%[/b] of the pups born in a year. Hundreds of seals, but very few fathers.", true, 140),
		LearnKit.beside("bull", "Nearly all Holstein bulls, the black and white dairy kind, go back to just [b]two[/b] bulls. There are more than 9 million of these cows in the US, but they have about as much variety as a herd of fewer than 50.", false, 140),
		LearnKit.rich("Is that still drift? Farmers chose those two bulls for their milk genes, and that part is selection. But all the other genes the two bulls carried got copied along with them, and which ones those were was mostly luck.", 19),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["Undark: why dairy cows are all related", "https://undark.org/2019/06/19/cows-holstein-diversity/"],
			["Memorial University: elephant seals", "https://www.mun.ca/biology/scarr/Elephant_Seals_Ano_Nuevo.html"],
			["UConn: drift and effective size", "https://darwin.eeb.uconn.edu/eeb348-notes/drift.html"],
		]),
	]
