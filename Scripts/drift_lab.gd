class_name DriftLab
extends Node2D

# ===========================================================================
#  DRIFT LAB
#  The base of every lesson and every Drift Event. It owns the simulation:
#  dishes, blobs, births, deaths, the clock, and when a run ends. How it all
#  looks lives in Scripts/lab/.
#
#  A lesson is a script that extends this and fills in a few functions:
#
#    _plan()        the setup: dishes, who starts where, blob size, time limit
#    _title() _question() _takeaway()
#    _start_page()  the pictures and words on the start screen
#    _guesses()     the three "guess first" questions
#    _why() _how()  the two pages behind About
#    _build_body()  what the panel shows (default: live bars and a graph)
#    _narrate()     what the little blob says during the run
#    _check_end()   when the run is over, and _results() what it shows then
#    _undecided()   true = when time runs out, fast-forward to the real ending
#    _check()       one quick question before moving on to the next lesson
#
#  FAIRNESS. Every blob follows the same rules whatever its color: same speed
#  range, same jittered lifespan, same odds. A child copies one random parent.
#  Only Drift vs Selection breaks this, on purpose, in _lifespan_of().
# ===========================================================================

const BLOB := preload("res://Scenes/blob.tscn")
const INFO_SCENE := "res://Scenes/InfoMenu.tscn"
const GROW_UP := 9.0                 # must match maturation_time in blob.gd
const SETTLE := 1.5                  # seconds before a run may end
const SAMPLE_EVERY := 0.25
const DISH_AT := Vector2(423, 344)   # the middle of the open bench
const NAMES := LabUI.NAMES
var TINTS: Array: get = _tints       # the color-blind switch can change these

# --- the setup, changed by _plan() ---
var dishes: Array = []
var colors_used := 3
var lifespan := 32.0
var life_jitter := 0.28
var time_limit := 180.0
var young_scale := 0.10              # times 214 = radius in sim pixels
var adult_scale := 0.15
var show_all_traits := false
var wide_title := false              # title and question on one line, for labs that need the height
var props: Array = []                # [[picture, position, height], ...]

# --- the run ---
var blobs: Array = []
var simulation_running := false
var held := false                    # the clock and the blobs wait while something is shown
var ended := false
var sim_time := 0.0
var births := 0
var deaths := 0
var grown := false
var lost_said: Array = [false, false, false, false]
var middle_said := false
var speed_index := 3
var rushing := false                 # time ran out, and we're fast-forwarding to the winner
var _rush_for := 0.0
var picks: Array = []                # what the player guessed, -1 = nothing yet

# --- the screen ---
var lab: LabView
var hud: CanvasLayer
var panel: LabPanel
var touch: LabTouch
var headline: Control
var bars: Array = []                 # per dish: {"tubes": [LabBar], "texts": [Label], "graph": LabGraph}
var _sample_wait := 0.0
var _track_wait := 0.0
var _overlay: Node = null
var _outcome: Dictionary = {}

# ---------------------------------------------------------------------------
#  WHAT A LESSON FILLS IN
# ---------------------------------------------------------------------------
func _plan() -> void: pass
func _title() -> String: return ""
func _question() -> String: return ""
func _takeaway() -> String: return ""
func _exit_scene() -> String: return "res://Scenes/PresetMenu.tscn"
func _exit_name() -> String: return "Lessons"
func _start_picture() -> String: return "coin"
func _start_page() -> Array: return []
func _guesses() -> Array: return []
func _why() -> Array: return []
func _how() -> Array: return []
func _on_new_run() -> void: pass
func _undecided() -> bool: return false
func _check() -> Dictionary: return {}
func _opening_line() -> String:
	return "These blobs are babies. Nobody can have kids until they grow up."

func _lifespan_of(_dish: int, _color: int) -> float:
	return lifespan * randf_range(1.0 - life_jitter, 1.0 + life_jitter)

# ---------------------------------------------------------------------------
#  SETUP
# ---------------------------------------------------------------------------
func _ready() -> void:
	randomize()
	Sight.on()                       # sets the colors before anything is drawn
	_plan()
	Sight.shapes_are_traits = show_all_traits
	for g in _guesses():
		picks.append(-1)
	lab = LabView.new()
	add_child(lab)
	_build_dishes()
	touch = LabTouch.new()
	touch.lab = self
	touch.show_all = show_all_traits
	add_child(touch)
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	_build_hud()
	set_speed(speed_index)
	_show_start()

func _build_dishes() -> void:
	for d in dishes:
		d.show_in(lab)
		_walls_of(d)
	for p in props:
		lab.add_prop(p[0], p[1], p[2])

func _walls_of(d: LabDish) -> void:
	d.build_walls(self)

func _build_hud() -> void:
	var root := Control.new()
	root.name = "Hud"
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	headline = LabUI.row(16) if wide_title else LabUI.column(-2)
	headline.position = Vector2(20, 10)
	var t := Look.title(_title(), 30)
	headline.add_child(t)
	var q := LabUI.wrapped(_question(), 14, Look.DIM, 750)
	q.custom_minimum_size.x = 420 if wide_title else 168
	if wide_title:
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	headline.add_child(q)
	root.add_child(headline)

	panel = LabPanel.make(_exit_name())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -LabPanel.WIDTH - 12.0
	panel.offset_right = -12.0
	panel.offset_top = 12.0
	panel.offset_bottom = -12.0
	root.add_child(panel)
	panel.back.connect(leave)
	panel.about.connect(open_about)
	panel.learn.connect(open_learn)
	panel.pause.connect(toggle_pause)
	panel.speed.connect(set_speed)
	_build_labels(root)
	_build_body()

# A strip of tape with the name of each dish, if it has one.
func _build_labels(root: Control) -> void:
	for d in dishes:
		if d.title != "":
			root.add_child(LabTape.make(d.title, d.edge(-PI * 0.5) - Vector2(0, 8)))

func hud_root() -> Control:
	return hud.get_node("Hud")

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _build_body() -> void:
	var many := dishes.size() > 1
	for d in dishes:
		if many:
			panel.section(d.title, d.accent)
		bars.append(_live_block(many))

# Live bars and a graph under them. Labs with two dishes get one strip per
# dish, so both dishes fit in the panel.
func _live_block(small: bool) -> Dictionary:
	var out := _strip_block() if small else _bar_block()
	var g := LabGraph.make(80 if small else 150, TINTS.slice(0, colors_used))
	g.grow_until = GROW_UP
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(g)
	out["graph"] = g
	return out

# One bar per color, with its share and how many blobs that is.
func _bar_block() -> Dictionary:
	var out := {"tubes": [], "texts": [], "graph": null}
	var col := LabUI.column(3)
	for c in range(colors_used):
		var line := LabUI.row(6)
		line.add_child(LabUI.blob_picture(c, 34))
		var tube := LabBar.make([TINTS[c]], 17)
		line.add_child(tube)
		var share := Look.label("0%", 17, Look.WHITE, 900)
		share.custom_minimum_size.x = 48
		share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(share)
		var n := Look.label("0", 14, Look.DIM, 750)
		n.custom_minimum_size.x = 22
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(n)
		col.add_child(line)
		out["tubes"].append(tube)
		out["texts"].append([share, n])
	panel.body.add_child(col)
	return out

# Every color in one strip, with the shares and counts under it.
func _strip_block(name_text: String = "", accent: Color = Look.WHITE) -> Dictionary:
	var out := {"tubes": [], "texts": [], "graph": null}
	var col := LabUI.column(2)
	var tube := LabBar.make(TINTS.slice(0, colors_used), 20)
	if name_text == "":
		col.add_child(tube)
	else:
		var top := LabUI.row(8)
		var n := LabUI.heading(name_text, 17)
		n.add_theme_color_override("font_color", accent)
		n.custom_minimum_size.x = 80 if name_text.length() > 5 else 44
		top.add_child(n)
		top.add_child(tube)
		col.add_child(top)
	out["tubes"].append(tube)
	var line := LabUI.row(4 if colors_used < 4 else 0)
	for c in range(colors_used):
		var cell := LabUI.row(4 if colors_used < 4 else 2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(LabUI.blob_picture(c, 24 if colors_used < 4 else 20))
		var share := Look.label("0%", 15 if colors_used < 4 else 14, Look.WHITE, 900)
		cell.add_child(share)
		var n := Look.label("0", 13, Look.DIM, 750)
		cell.add_child(n)
		line.add_child(cell)
		out["texts"].append([share, n])
	col.add_child(line)
	panel.body.add_child(col)
	return out

func update_tracker() -> void:
	for i in range(mini(bars.size(), dishes.size())):
		var counts := counts_in(i)
		var total := 0
		for n in counts:
			total += n
		var one_strip: bool = bars[i]["tubes"].size() == 1
		if one_strip:
			bars[i]["tubes"][0].show_counts(counts.slice(0, colors_used))
		for c in range(colors_used):
			var share: float = float(counts[c]) / float(total) if total > 0 else 0.0
			if not one_strip:
				bars[i]["tubes"][c].show_shares([share])
			bars[i]["texts"][c][0].text = "%d%%" % int(round(share * 100.0))
			bars[i]["texts"][c][1].text = str(counts[c])

func _show_stats() -> void:
	var alive := 0
	var going := 0
	for b in blobs:
		if is_instance_valid(b):
			if b.is_dying:
				going += 1
			else:
				alive += 1
	panel.show_stats(alive, room(), sim_time, births, deaths + going)

func room() -> int:
	var n := 0
	for d in dishes:
		n += d.cap
	return n

func say(text: String, who: String = "") -> void:
	panel.say(text, who)

# ---------------------------------------------------------------------------
#  A RUN
# ---------------------------------------------------------------------------
func start_simulation() -> void:
	clear_blobs()
	stop_rush()
	simulation_running = true
	ended = false
	held = false
	get_tree().paused = false
	panel.show_paused(false)
	sim_time = 0.0
	births = 0
	deaths = 0
	grown = false
	middle_said = false
	lost_said = [false, false, false, false]
	_sample_wait = 0.0
	touch.clear()
	for b in bars:
		if b["graph"]:
			b["graph"].clear_samples()
	_on_new_run()
	for i in range(dishes.size()):
		_fill_dish(i)
	for i in range(dishes.size()):
		var d: LabDish = dishes[i]
		d.settled = false
		d.samples = []
		d.start_counts = counts_in(i)
		d.start_total = alive_in(i).size()
	_take_sample()
	update_tracker()
	_show_stats()
	say(_opening_line())

func _fill_dish(i: int) -> void:
	var d: LabDish = dishes[i]
	var list: Array = []
	for c in range(d.mix.size()):
		for k in range(int(d.mix[c])):
			list.append(c)
	list.shuffle()
	var spots := d.spots(list.size(), 214.0 * adult_scale + 6.0)
	for k in range(list.size()):
		add_blob(i, list[k], spots[k])

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b = BLOB.instantiate()
	b.spawn_scale = young_scale
	b.mature_scale = adult_scale
	b.dish = dish
	add_child(b)
	b.global_position = at
	b.setup(shape, color, eyes)
	b.lifespan = _lifespan_of(dish, color)
	b.reproduce.connect(_on_reproduce)
	b.tree_exited.connect(_on_gone.bind(b))
	blobs.append(b)
	return b

# Two grown-ups bumped. The baby appears between them a moment later, unless
# the dish is full. That limit never looks at color.
func _on_reproduce(a: Dictionary, b: Dictionary, at: Vector2) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if not simulation_running:
		return
	var i := dish_at(at)
	if _is_full(i, at):
		_no_room(a, b, at)
		return
	var baby := add_blob(i, _child_color(a, b), dishes[i].clamp_point(at, 12.0))
	births += 1
	_on_birth(a, b, baby)

# A coin flip between the two parents.
func _child_color(a: Dictionary, b: Dictionary) -> int:
	return a["color_trait"] if randf() > 0.5 else b["color_trait"]

func _no_room(_a: Dictionary, _b: Dictionary, _at: Vector2) -> void: pass
func _on_birth(_a: Dictionary, _b: Dictionary, _baby: CharacterBody2D) -> void: pass

func _is_full(i: int, _at: Vector2) -> bool:
	return alive_in(i).size() >= dishes[i].cap

func _on_gone(b) -> void:
	blobs.erase(b)
	if simulation_running:
		deaths += 1

func clear_blobs() -> void:
	simulation_running = false
	for b in blobs.duplicate():
		if is_instance_valid(b):
			b.queue_free()
	blobs.clear()

func freeze(on: bool) -> void:
	for b in blobs:
		if is_instance_valid(b):
			b.set_physics_process(not on)

# Turns blobs that could have a baby toward each other. Only for labs with so
# few possible parents that they would hardly ever bump by accident. It never
# looks at color.
func seek_partners(list: Array) -> void:
	var free := list.filter(func(b): return b.is_mature and b.can_breed and b.reproduction_cooldown <= 0.0)
	for b in free:
		var near = null
		for o in free:
			if o != b and (near == null or b.global_position.distance_to(o.global_position) < b.global_position.distance_to(near.global_position)):
				near = o
		if near:
			b.direction = (near.global_position - b.global_position).normalized().rotated(randf_range(-0.35, 0.35))

# Stops time for a moment, so a hand or a meteor can do its thing without
# changing what happens in the run.
func hold(on: bool) -> void:
	held = on
	freeze(on)

func _process(delta: float) -> void:
	if not simulation_running or ended or held:
		return
	sim_time += delta
	_show_stats()
	_track_wait += delta
	if _track_wait > 0.2:
		_track_wait = 0.0
		update_tracker()
	_sample_wait += delta
	if _sample_wait >= SAMPLE_EVERY:
		_sample_wait = 0.0
		_take_sample()
	_narrate_growing()
	if sim_time < SETTLE:
		return
	if grown:
		_narrate()
	if rushing:
		_rush(delta)
	_check_end()

func _take_sample() -> void:
	for i in range(dishes.size()):
		var pct := shares_in(i)
		dishes[i].samples.append({"t": sim_time, "pct": pct})
		if i < bars.size() and bars[i]["graph"]:
			bars[i]["graph"].add_sample(sim_time, pct)

# ---------------------------------------------------------------------------
#  COUNTING
# ---------------------------------------------------------------------------
func _alive() -> Array:
	return blobs.filter(func(b): return is_instance_valid(b) and not b.is_dying)

func alive_in(i: int) -> Array:
	return blobs.filter(func(b): return is_instance_valid(b) and not b.is_dying and b.dish == i)

func counts_in(i: int) -> Array:
	var n: Array = [0, 0, 0, 0].slice(0, colors_used)
	for b in blobs:
		if is_instance_valid(b) and not b.is_dying and b.dish == i:
			n[b.color_trait] += 1
	return n

func shares_in(i: int) -> Array:
	var n := counts_in(i)
	var total := 0
	for c in n:
		total += c
	return n.map(func(c): return float(c) / float(total) * 100.0 if total > 0 else 0.0)

func colors_left(i: int) -> int:
	return counts_in(i).filter(func(c): return c > 0).size()

# The color that has taken over a dish, or -1.
func winner_of(i: int) -> int:
	return leader_of(i) if colors_left(i) == 1 else -1

func leader_of(i: int) -> int:
	var n := counts_in(i)
	return n.find(n.max())

# How far a dish has moved from its starting mix. 0 = the same, 100 = all new.
func drift_of(i: int) -> float:
	var d: LabDish = dishes[i]
	if d.start_total == 0:
		return 0.0
	if alive_in(i).is_empty():
		return 100.0
	var now := shares_in(i)
	var sum := 0.0
	for c in range(colors_used):
		sum += absf(now[c] - float(d.start_counts[c]) / float(d.start_total) * 100.0)
	return sum * 0.5

# How different two mixes are. 0 = the same, 100 = no color in common.
static func apart(a: Array, b: Array) -> float:
	var sum := 0.0
	for c in range(a.size()):
		sum += absf(a[c] - b[c])
	return sum * 0.5

func dish_at(p: Vector2) -> int:
	var best := 0
	var best_d := INF
	for i in range(dishes.size()):
		var d: float = dishes[i].depth(p)
		if d < best_d:
			best_d = d
			best = i
	return best

# ---------------------------------------------------------------------------
#  TALKING
# ---------------------------------------------------------------------------
func _narrate_growing() -> void:
	if grown:
		return
	if sim_time >= GROW_UP:
		grown = true
		say(_grown_line())
	elif sim_time > 2.5:
		say("Growing up! They can have babies in %d seconds." % int(ceil(GROW_UP - sim_time)))

func _grown_line() -> String:
	return "All grown up. Now when two blobs bump, they have a baby, and a coin flip picks whose color it gets."

func _narrate() -> void:
	var n := counts_in(0)
	for c in range(colors_used):
		if n[c] == 0 and not lost_said[c] and dishes[0].start_counts[c] > 0 and not _alive().is_empty():
			lost_said[c] = true
			say("%s is gone! With no %s parents left, there can't be any %s babies." % [NAMES[c], NAMES[c].to_lower(), NAMES[c].to_lower()], "puddle-" + LabView.COLOR_KEYS[c])
			return
	if not middle_said and sim_time > GROW_UP + 14.0:
		middle_said = true
		say("See the lines on the graph wander? Nobody is steering them. That wandering is [b]genetic drift[/b].")

# ---------------------------------------------------------------------------
#  THE END OF A RUN
# ---------------------------------------------------------------------------
func _check_end() -> void:
	if _alive().is_empty():
		finish(_died_out())
	elif winner_of(0) >= 0:
		finish(_took_over(winner_of(0)))
	elif sim_time >= time_limit and not still_rushing():
		finish(_time_up(leader_of(0)))

func _took_over(c: int) -> Dictionary:
	var name_text: String = NAMES[c]
	return {"title": "%s took over!" % name_text, "picture": LabUI.BLOB_PICS[c],
		"words": "Every blob is %s now, so the color is [b]fixed[/b]. The others are gone for good.\n\n%s wasn't better at anything. It got lucky. Run it again and you may get a different winner." % [name_text.to_lower(), name_text]}

# Stopping the clock early would favor the common colors, because a rare color
# needs longer to win. So when time runs out the same run plays on, just much
# faster, until there is a winner. The rules don't change.
const RUSH := [8.0, 18.0]            # how fast it starts, and how fast it gets
const RUSH_MOST := 1500.0            # nobody has ever needed this long

func still_rushing() -> bool:
	if not _undecided() or sim_time >= RUSH_MOST:
		return false
	if not rushing:
		rushing = true
		_rush_for = 0.0
		say("Time's up, and there's no winner yet. [b]Fast-forward![/b] Same blobs, same rules, just quicker.", "rocket")
		panel.show_rush(true)
	return true

func _rush(delta: float) -> void:
	_rush_for += delta / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = lerpf(RUSH[0], RUSH[1], clampf(_rush_for / 6.0, 0.0, 1.0))
	# more small steps instead of a few big ones, so blobs still bump properly
	Engine.physics_ticks_per_second = int(Engine.time_scale * 20.0)
	Engine.max_physics_steps_per_frame = 16

func stop_rush() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	if rushing:
		rushing = false
		panel.show_rush(false)
		set_speed(speed_index)

# More than one color shares the lead.
func tied(i: int) -> bool:
	var n := counts_in(i)
	return n.max() > 0 and n.count(n.max()) > 1

func leaders_of(i: int) -> Array:
	var n := counts_in(i)
	return range(n.size()).filter(func(c): return n[c] == n.max())

# Names joined the way you'd say them: "Red", "Red and blue".
static func names_of(idx: Array) -> String:
	var out := ""
	for i in range(idx.size()):
		var n: String = LabUI.NAMES[idx[i]]
		out += n if i == 0 else ((" and " if i == idx.size() - 1 else ", ") + n.to_lower())
	return out

func _time_up(c: int) -> Dictionary:
	if tied(0):
		return {"title": "It's a tie!", "picture": "dish-mix",
			"words": "Time ran out with %s level at %d%% each.\n\nNo color was better. With more time, one lucky color would end up with everything." % [names_of(leaders_of(0)).to_lower(), int(round(shares_in(0)[c]))]}
	return {"title": "%s is ahead!" % NAMES[c], "picture": LabUI.BLOB_PICS[c],
		"words": "Time ran out with %s at %d%%.\n\nNo color was better. Chance pushed %s ahead, and with more time one color would end up with everything." % [NAMES[c].to_lower(), int(round(shares_in(0)[c])), NAMES[c].to_lower()]}

func _died_out() -> Dictionary:
	return {"title": "Everyone died out!", "picture": "puddle-b",
		"words": "The last blobs died before they could have babies.\n\nThat happens to tiny populations. One unlucky stretch can end everything. Try it again."}

func finish(outcome: Dictionary) -> void:
	if ended:
		return
	ended = true
	simulation_running = false
	stop_rush()
	freeze(true)
	_take_sample()
	update_tracker()
	touch.clear()
	Seen.done(scene_file_path)
	outcome.merge({"blocks": _results(), "facts": _facts(), "takeaway": _takeaway(), "replies": _replies()})
	_show_end(outcome)

# The start and the end, side by side. Lessons can swap in something else.
func _results() -> Array:
	var out: Array = []
	for i in range(dishes.size()):
		out.append(LabCompare.make(dishes[i], shares_in(i), dishes[i].title if dishes.size() > 1 else "", "Start", "End", dishes.size() > 1))
	return out

# Little true stories pulled from the run: [picture, big text, small text]
func _facts() -> Array:
	var out: Array = [["clock", LabUI.clock(sim_time), "run time"], ["egg", str(births), "babies born"]]
	if dishes.size() == 1:
		out.append(["ghost", str(deaths), "deaths"])
		var s: Array = dishes[0].samples
		out.append(["chart", str(lead_changes(s)), "times the lead changed hands" if lead_changes(s) != 1 else "time the lead changed hands"])
		var w := winner_of(0)
		if w >= 0:
			var low := lowest_point(s, w)
			out.append(["heart", "%d%%" % int(round(low["pct"])), "%s's lowest point, at %s" % [NAMES[w].to_lower(), LabUI.clock(low["t"])]])
	return out

static func lead_changes(s: Array) -> int:
	var lead := -1
	var n := 0
	for x in s:
		var p: Array = x["pct"]
		var top: float = p.max()
		if top <= 0.0 or p.count(top) > 1:
			continue
		var now := p.find(top)
		if lead >= 0 and now != lead:
			n += 1
		lead = now
	return n

static func lowest_point(s: Array, c: int) -> Dictionary:
	var out := {"t": 0.0, "pct": 100.0}
	for x in s:
		if x["pct"][c] < out["pct"]:
			out = {"t": x["t"], "pct": x["pct"][c]}
	return out

# What became of the player's guesses.
func _replies() -> Array:
	var out: Array = []
	var asks := _guesses()
	for i in range(asks.size()):
		if picks[i] >= 0 and asks[i].has("reply"):
			var r: Array = asks[i]["reply"].call(picks[i])
			if not r.is_empty():
				out.append(r)
	return out

# ---------------------------------------------------------------------------
#  SCREENS ON TOP
# ---------------------------------------------------------------------------
func _show_start() -> void:
	_close_overlay()
	hud.visible = false
	_overlay = LabStart.make(self)
	add_child(_overlay)

func begin() -> void:
	_close_overlay()
	hud.visible = true
	start_simulation()
	LabWelcome.offer(self)

func _show_end(outcome: Dictionary) -> void:
	await get_tree().create_timer(0.9, true, false, true).timeout
	if not ended:
		return
	_close_overlay()
	_outcome = outcome
	_overlay = LabEnding.make(self, outcome)
	add_child(_overlay)

# The results page again, after a scoreboard changed.
func refresh_end() -> void:
	if not ended or _outcome.is_empty():
		return
	_outcome["blocks"] = _results()
	_close_overlay()
	_overlay = LabEnding.make(self, _outcome, false)
	add_child(_overlay)

func run_again() -> void:
	begin()

func _close_overlay() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null

func leave() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(_exit_scene())

func open_about() -> void:
	LabAbout.open(self, _title(), _why(), _how())

func open_learn() -> void:
	var tree := get_tree()
	if tree.get_first_node_in_group("lab_overlay") != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_to_group("lab_overlay")
	add_child(layer)
	var menu: Node = load(INFO_SCENE).instantiate()
	menu.set("overlay_mode", true)
	layer.add_child(menu)
	menu.open_guide(_title())
	var was := tree.paused
	tree.paused = true
	menu.connect("closed", func():
		tree.paused = was
		layer.queue_free())

func can_pause() -> bool:
	return simulation_running and not ended and _overlay == null and get_tree().get_first_node_in_group("lab_overlay") == null

func toggle_pause() -> void:
	if ended or not simulation_running:
		return
	get_tree().paused = not get_tree().paused
	panel.show_paused(get_tree().paused)

func set_speed(i: int) -> void:
	speed_index = clampi(i, 0, LabPanel.SPEEDS.size() - 1)
	if rushing:
		return
	Engine.time_scale = LabPanel.SPEEDS[speed_index]
	panel.show_speed(speed_index)

# ---------------------------------------------------------------------------
#  TOUCHING THE DISH
# ---------------------------------------------------------------------------
func can_touch() -> bool:
	return _overlay == null and simulation_running and get_tree().get_first_node_in_group("lab_overlay") == null

func touch_area() -> Rect2:
	return Rect2(0, 0, get_viewport_rect().size.x - LabPanel.WIDTH - 12.0, get_viewport_rect().size.y)

func blobs_age() -> bool:
	return true

func _tints() -> Array:
	return LabUI.TINTS

func _exit_tree() -> void:
	Sight.shapes_are_traits = false
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
