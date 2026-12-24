extends DriftLab

# ===========================================================================
#  SANDBOX
#  The free-play lab. The player builds a population, then shapes it with five
#  mouse tools, sets off events, changes the rules and chases optional goals.
#  Blobs wander, bump and breed by themselves, exactly as in the lessons.
#
#  PURE DRIFT RULE
#  Nothing here gives any trait an edge. Every tool and event is blind to
#  traits (the meteor hits a place, the bottleneck picks at random), and every
#  World slider changes all blobs by the same amount. Spawning lets the player
#  choose traits, which is migration (gene flow), not selection. There is
#  deliberately NO tool that kills a blob the player picked by hand.
#
#  This file runs the world. The rest lives in Scripts/sandbox_parts/:
#    sand_setup.gd   the "build your world" card
#    sand_panel.gd   the panel: Tools, Events, World, Data
#    sand_aim.gd     what the mouse shows over the dish
#    sand_goals.gd   the six goals, their checks and their page
#    sand_guide.gd   the words behind the Guide button
#
#  KEYS   Space pause   1-5 pick a tool   - and + time speed
#         Esc let go of a blob, or drop the fence you are drawing
# ===========================================================================

# The dish is a bit smaller than the old square lab, so blobs are too, and they
# walk a bit slower. Together that keeps crowding and meetings the same.
const K := 0.885
const ON_FLOOR := 1.043              # old crater sizes, as the same share of the dish
const BLOB_R := 32.0 * K
const TWISTER_TIME := 6.5
const TWISTER_R := 85.0 * ON_FLOOR
const TWISTER_DEATHS := 0.5          # chance that a carried blob doesn't make it
const FLOOD_RISE := 2.4
const FLOOD_HOLD := 1.6
const FLOOD_DRAIN := 2.0
const FLOOD_DEPTH := 14.0            # this far under the edge, a blob drowns

# index 0 = Color, 1 = Shape, 2 = Eyes. Eyes are stored as 1 or 3 on the blob;
# here they are version 0 (one eye) and 1 (three eyes).
const TRAITS := ["Color", "Shape", "Eyes"]
const VERSIONS := [["Red", "Green", "Blue"], ["Round", "Star", "Flower"], ["One eye", "Three eyes"]]
var HUES := [
	(Sight.CLEAR if Sight.on() else Sight.PLAIN).slice(0, 3),   # follows the color-blind switch
	[Color("cfe2f7"), Color("ffc93c"), Color("c792ff")],
	[Color("64d8ff"), Color("ff9d6b")]]
const PICTURES := [["blob-r1", "blob-g1", "blob-b1"], ["blob-b1", "star-b1", "flower-b1"], ["blob-b1", "blob-b3"]]

enum { INSPECT, SPAWN, METEOR, WALL, STIR }
const TOOLS := ["Inspect", "Spawn", "Meteor", "Fence", "Stir"]
const WALL_T := 14.0
const MAX_WALLS := 12
const PAINT_GAP := 36.0
const CLOCK_SPEEDS := [0.25, 0.5, 1.0, 2.0, 3.0]

# --- the rules (World page; all of them treat every blob the same) ---
var max_population := 50
var breed_rest := 2.0
var wander := 1.0

# --- the starting mix. Per trait: 0 even, 1 random, 2 one rare, 3 off ---
var start_count := 16
var mixes: Array = [0, 0, 0]

# --- tools ---
var tool := INSPECT
var spawn_pick: Array = [-1, -1, -1]     # -1 = any
var spawn_adult := true
var meteor_r := 80.0
var stir_r := 150.0
var walls: Array = []                    # [{"a", "b", "body", "posts"}]
var wall_dragging := false
var wall_start := Vector2.ZERO
var _wall_pressed := -1              # the fence under the mouse when it went down
var painting := false
var _last_paint := Vector2(-9999, -9999)
var _boost: Dictionary = {}              # blob -> seconds of extra speed left

# --- events ---
var bottleneck_pct := 80
var chaos_on := false
var chaos_every := 25.0
var chaos_left := 25.0
var disaster: Dictionary = {}            # the tornado or flood that is going on
var last_event := ""
var last_before: Array = []
var last_after: Array = []

# --- numbers ---
var counts: Array = [[0, 0, 0], [0, 0, 0], [0, 0]]
var total := 0
var shown_trait := 0
var history: Array = [[], [], []]        # per trait: [{"t", "pct"}]
var marks: Array = []
var log_lines: Array = []                # newest first: [seconds, text]
var _present: Array = []                 # which versions were alive a moment ago

var spawned := 0                         # blobs added by hand
var running := false
var world := 0                           # every new world gets its own number
var _last_world := 0
var goals: SandGoals
var aim: SandAim
var posts: LabPosts
var says: LabSays
var _says_queue: Array = []
var _says_hold := 0.0
var _chip: Button
var _chip_line: Label
var _setup: SandSetup
var _stash: Dictionary = {}              # the old world, while a new one is being built
var _count_wait := 0.0
var _goal_wait := 0.0

# ---------------------------------------------------------------------------
#  SETUP
# ---------------------------------------------------------------------------
func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(max_population, [0, 0, 0])]
	young_scale = 0.10 * K
	adult_scale = 0.15 * K
	lifespan = 40.0
	show_all_traits = true
	speed_index = 2
	props = LabScenery.around_one_dish()
	goals = SandGoals.new()
	goals.box = self

func _title() -> String: return "Sandbox"
func _exit_scene() -> String: return "res://Scenes/MainMenu.tscn"
func _exit_name() -> String: return "Modes"

func _build_dishes() -> void:
	super._build_dishes()
	posts = LabPosts.new()
	lab.add_child(posts)
	aim = SandAim.new()
	aim.box = self
	add_child(aim)

func _build_hud() -> void:
	var root := Control.new()
	root.name = "Hud"
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	var t := Look.title("Sandbox", 32)
	t.position = Vector2(18, 6)
	root.add_child(t)

	# what is happening, said by a blob, in the free strip above the dish
	says = LabSays.new()
	says.position = Vector2(176, 5)
	says.size = Vector2(640, 40)
	says.small()
	root.add_child(says)

	# the goals, in the free corner next to the dish
	_chip = LabUI.icon_button("target", "Goals", "Six things to try, if you want a target", 15, 42)
	_chip.icon = LearnKit.art("trophy")
	_chip.position = Vector2(16, 52)
	_chip.pressed.connect(func(): goals.open_page())
	root.add_child(_chip)
	_chip_line = LabUI.wrapped("", 13, Look.AMBER, 800)
	_chip_line.position = Vector2(20, 98)
	_chip_line.size = Vector2(118, 40)
	root.add_child(_chip_line)

	panel = SandPanel.build(self)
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
	pick_tool(INSPECT)

func open_about() -> void:
	LabAbout.open_pages(self, "Sandbox guide", SandGuide.pages(self))

func set_speed(i: int) -> void:
	speed_index = clampi(i, 0, CLOCK_SPEEDS.size() - 1)
	Engine.time_scale = CLOCK_SPEEDS[speed_index]
	panel.show_speed(speed_index)

# ---------------------------------------------------------------------------
#  BUILDING A WORLD
#  The blobs you see in the dish while you choose are the ones you get.
# ---------------------------------------------------------------------------
func _show_start() -> void:
	open_setup()
	SandTour.offer(self)

func open_setup() -> void:
	if _setup or held:
		return
	if simulation_running:              # put the old world aside, in case you change your mind
		_stash = {"blobs": blobs, "running": running, "world": world}
		_set_running(false)
		for b in blobs:
			b.visible = false
		blobs = []
		_show_world_things(false)
	_last_world += 1
	world = _last_world
	simulation_running = false
	wall_dragging = false
	painting = false
	touch.clear()
	panel.visible = false
	_chip.visible = false
	_chip_line.visible = false
	_setup = SandSetup.new()
	_setup.box = self
	hud_root().add_child(_setup)
	remix()
	_says_queue = []
	_says_hold = 0.0
	says.say("This is your dish. Change something and watch it change here.", "blob-b2")

# Rebuilds the starting blobs from the choices on the card.
func remix() -> void:
	var lists: Array = []
	for t in range(3):
		lists.append(_mix_list(t, start_count))
	while blobs.size() > start_count:
		blobs.pop_back().queue_free()
	var spots: Array = dishes[0].spots(start_count, BLOB_R + 10.0)
	for i in range(start_count):
		var eyes: int = [1, 3][lists[2][i]]
		if i < blobs.size():
			blobs[i].setup(lists[1][i], lists[0][i], eyes)
			blobs[i].global_position = spots[i]
		else:
			new_blob(spots[i], lists[0][i], lists[1][i], eyes)
		var b = blobs[i]
		b.is_being_born = false
		b.get_node("CollisionShape2D").scale = Vector2.ONE
		b.set_physics_process(false)
		if b.view:
			b.view.pop(randf_range(0.5, 1.0))
	_count()

# n versions of one trait, following the chosen mix.
func _mix_list(t: int, n: int) -> Array:
	var k: int = VERSIONS[t].size()
	var out: Array = []
	match int(mixes[t]):
		0:
			for i in range(n):
				out.append(i % k)
		1:
			for i in range(n):
				out.append(randi() % k)
		2:
			var rare := randi() % k
			var others := range(k).filter(func(v): return v != rare)
			out.append(rare)
			for i in range(n - 1):
				out.append(others[i % others.size()])
		_:
			for i in range(n):
				out.append(0)
	out.shuffle()
	return out

func close_setup() -> void:
	_setup.queue_free()
	_setup = null
	panel.visible = true
	_chip.visible = true
	_chip_line.visible = true

func back_to_world() -> void:
	for b in blobs:
		b.queue_free()
	blobs = _stash["blobs"]
	world = _stash["world"]
	for b in blobs:
		if is_instance_valid(b):
			b.visible = true
	close_setup()
	_show_world_things(true)
	simulation_running = true
	_set_running(_stash["running"])
	_stash = {}
	_count()
	says.say("Right where you left it.")

func create_world() -> void:
	if not _stash.is_empty():
		for b in _stash["blobs"]:
			if is_instance_valid(b):
				b.queue_free()
		_stash = {}
	close_setup()
	_clear_things()
	sim_time = 0.0
	births = 0
	deaths = 0
	history = [[], [], []]
	marks = []
	log_lines = []
	last_event = ""
	last_before = []
	last_after = []
	chaos_left = chaos_every
	goals.new_world()
	simulation_running = true
	_count()
	_present = counts.map(func(row): return row.map(func(n): return n > 0))
	note("New world: %d blobs" % blobs.size())
	for b in blobs:
		b.set_meta("gen", 0)
		if b.view:
			b.view.pop(1.2)
	_set_running(true)
	_sample()
	panel.refresh()
	announce("They're all babies. Nobody can breed for the first 9 seconds.", "blob-g1")

func _show_world_things(on: bool) -> void:
	posts.visible = on
	aim.visible = on
	if disaster.has("picture"):
		if disaster["kind"] == "flood":
			disaster["picture"].hide_all(not on)
		else:
			disaster["picture"].visible = on
	for m in get_tree().get_nodes_in_group("lab_marks"):
		m.visible = on

func _clear_things() -> void:
	_boost.clear()
	if disaster.has("picture"):
		_drop_picture()
	disaster = {}
	held = false
	for w in walls:
		w["body"].queue_free()
	walls = []
	posts.clear()
	posts.visible = true
	aim.visible = true
	goals.regions_old = true
	for m in get_tree().get_nodes_in_group("lab_marks"):
		m.queue_free()

# ---------------------------------------------------------------------------
#  BLOBS
# ---------------------------------------------------------------------------
func new_blob(at: Vector2, color: int, shape: int, eyes: int) -> CharacterBody2D:
	var b = BLOB.instantiate()
	b.spawn_scale = young_scale
	b.mature_scale = adult_scale
	add_child(b)
	b.global_position = at
	b.setup(shape, color, eyes)
	b.lifespan = lifespan * randf_range(1.0 - life_jitter, 1.0 + life_jitter)
	b.reproduction_cooldown_max = breed_rest
	b.set_meta("pace", b.speed * K)
	b.speed = b.speed * K * wander
	b.set_meta("gen", 0)
	b.set_meta("kids", 0)
	b.reproduce.connect(_on_pair.bind(b, world))
	b.tree_exited.connect(_on_gone.bind(b))
	blobs.append(b)
	if not running or held:
		b.set_physics_process(false)
	return b

func _on_pair(a: Dictionary, b: Dictionary, at: Vector2, parent, in_world: int) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if in_world != world or not simulation_running or _alive().size() >= max_population:
		return
	var here: Vector2 = parent.global_position if is_instance_valid(parent) else at
	var other = _nearest(at * 2.0 - here, parent)
	var color: int = a["color_trait"] if randf() > 0.5 else b["color_trait"]
	var shape: int = a["shape_trait"] if randf() > 0.5 else b["shape_trait"]
	var eyes: int = a["eye_count"] if randf() > 0.5 else b["eye_count"]
	var baby := new_blob(dishes[0].clamp_point(at, 12.0), color, shape, eyes)
	var gen := 0
	for p in [parent, other]:
		if p != null and is_instance_valid(p):
			gen = maxi(gen, p.get_meta("gen"))
			p.set_meta("kids", int(p.get_meta("kids")) + 1)
	baby.set_meta("gen", gen + 1)
	births += 1

func _on_gone(b) -> void:
	blobs.erase(b)
	_boost.erase(b)
	if simulation_running and b.is_dying:
		deaths += 1

func _nearest(p: Vector2, but):
	var best = null
	var best_d := INF
	for b in _alive():
		var d: float = b.global_position.distance_to(p)
		if b != but and d < best_d:
			best_d = d
			best = b
	return best

func kill(b) -> void:
	if not is_instance_valid(b) or b.is_dying:
		return
	b.die()
	b.set_physics_process(true)          # it melts even while the world is paused

func freeze(on: bool) -> void:
	for b in blobs:
		if is_instance_valid(b) and not b.is_dying and not b.has_meta("flying"):
			b.set_physics_process(not on)

func hold(on: bool) -> void:
	held = on
	freeze(on or not running)

func _set_running(on: bool) -> void:
	running = on
	freeze(held or not on)
	panel.show_paused(not on)

func can_pause() -> bool:
	return tools_work()

func toggle_pause() -> void:
	if simulation_running and _setup == null:
		_set_running(not running)

# ---------------------------------------------------------------------------
#  THE CLOCK
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	_talk(delta / maxf(Engine.time_scale, 0.01))
	if not simulation_running:
		return
	if running and not held:
		if sim_time < GROW_UP and sim_time + delta >= GROW_UP:
			announce("All grown up! For each trait, a baby copies one of its parents at random.", "blob-b1")
		sim_time += delta
		_tick_boost(delta)
		_tick_disaster(delta)
		_tick_chaos(delta)
		_sample_wait += delta
		if _sample_wait >= SAMPLE_EVERY:
			_sample_wait = 0.0
			_sample()
		_goal_wait += delta
		if _goal_wait >= 0.5:
			goals.check(_goal_wait)
			_goal_wait = 0.0
	_count_wait += delta
	if _count_wait >= 0.2:
		_count_wait = 0.0
		_count()
		_watch_versions()
		panel.show_live()
		_chip.text = "Goals %d/%d" % [goals.done_count(), goals.LIST.size()]
		_chip_line.text = goals.chip_text()

static func version_of(b, t: int) -> int:
	match t:
		0: return b.color_trait
		1: return b.shape_trait
	return 0 if b.eye_count == 1 else 1

static func count_list(list: Array) -> Array:
	var out: Array = [[0, 0, 0], [0, 0, 0], [0, 0]]
	for b in list:
		for t in range(3):
			out[t][version_of(b, t)] += 1
	return out

func _count() -> void:
	var alive := _alive()
	counts = count_list(alive)
	total = alive.size()

static func shares(row: Array) -> Array:
	var n := 0
	for c in row:
		n += int(c)
	return row.map(func(c): return float(c) / float(n) * 100.0 if n > 0 else 0.0)

func _sample() -> void:
	_count()
	for t in range(3):
		history[t].append({"t": sim_time, "pct": shares(counts[t])})
		if history[t].size() > 1600:       # hours of play still fit
			var thin: Array = []
			for i in range(history[t].size()):
				if i % 2 == 0 or i == history[t].size() - 1:
					thin.append(history[t][i])
			history[t] = thin
	panel.show_history()

# Speaks up when a version is lost, comes back, or is the only one left.
func _watch_versions() -> void:
	if total == 0:
		if _present.any(func(row): return row.has(true)):
			_present = counts.map(func(row): return row.map(func(_n): return false))
			announce("Everybody died out. Spawn some blobs or make a new world.", "puddle-b")
			note("Everybody died out")
		return
	for t in range(3):
		var before: int = _present[t].count(true)
		for v in range(counts[t].size()):
			var name_text: String = VERSIONS[t][v]
			var now: bool = counts[t][v] > 0
			if _present[t][v] and not now:
				var last_one: String = "puddle-" + LabView.COLOR_KEYS[v] if t == 0 else "question"
				announce("%s is gone. It can only come back if you spawn it in." % name_text, last_one)
				note("%s lost" % name_text)
			elif now and not _present[t][v]:
				announce("%s is back in the dish!" % name_text, PICTURES[t][v])
				note("%s came back" % name_text)
			_present[t][v] = now
		if before >= 2 and _present[t].count(true) == 1:
			var only: int = _present[t].find(true)
			announce("%s took over! Every blob has it now, so it's [b]fixed[/b]." % VERSIONS[t][only], PICTURES[t][only])
			note("%s took over" % VERSIONS[t][only])
			goals.complete("fix")

# ---------------------------------------------------------------------------
#  TALKING
#  One line at a time, so nothing important is wiped away at once.
# ---------------------------------------------------------------------------
func announce(text: String, who: String = "blob-b2") -> void:
	_says_queue.append([text, who])
	if _says_queue.size() > 4:
		_says_queue.pop_front()

func _talk(real: float) -> void:
	_says_hold -= real
	if _says_hold > 0.0 or _says_queue.is_empty():
		return
	var line: Array = _says_queue.pop_front()
	says.say(line[0], line[1])
	_says_hold = 2.6

func note(text: String) -> void:
	log_lines.push_front([sim_time, text])
	if log_lines.size() > 40:
		log_lines.resize(40)
	panel.show_log()

# ---------------------------------------------------------------------------
#  THE MOUSE
# ---------------------------------------------------------------------------
func can_touch() -> bool:
	return tool == INSPECT and tools_work()

func tools_work() -> bool:
	return simulation_running and _setup == null and not held and get_tree().get_first_node_in_group("lab_overlay") == null

func in_dish(p: Vector2) -> bool:
	return dishes[0].has_point(p, 4.0)

func pick_tool(i: int) -> void:
	tool = clampi(i, 0, TOOLS.size() - 1)
	wall_dragging = false
	painting = false
	if panel:
		panel.show_tool()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if _setup or get_tree().get_first_node_in_group("lab_overlay") != null:
			return
		match e.keycode:
			KEY_MINUS, KEY_KP_SUBTRACT:
				set_speed(speed_index - 1)
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				set_speed(speed_index + 1)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				panel.open_tab(0)
				pick_tool(e.keycode - KEY_1)
			KEY_ESCAPE:
				touch.clear()
				wall_dragging = false
				painting = false
			_:
				return
		get_viewport().set_input_as_handled()
		return
	var p := get_global_mouse_position()
	if _setup:                           # poke the blobs you are about to get
		if e is InputEventMouseButton and e.pressed:
			var b = touch.blob_at(p)
			if b and b.view:
				b.view.pop(1.2)
			else:
				lab.poke_prop(p)
		return
	if not tools_work():
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if not e.pressed:
				_release(p)
			elif in_dish(p) or (tool == WALL and dishes[0].has_point(p, -40.0)):
				_press(p)
			elif tool != INSPECT:
				lab.poke_prop(p)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if tool == WALL and not wall_dragging and wall_near(p) >= 0:
				remove_wall(wall_near(p))
			wall_dragging = false
	elif e is InputEventMouseMotion and painting and tool == SPAWN and in_dish(p):
		if p.distance_to(_last_paint) >= PAINT_GAP:
			spawn_at(p, false)

func _press(p: Vector2) -> void:
	match tool:
		SPAWN:
			painting = true
			spawn_at(p, true)
		METEOR:
			meteor(p, "Meteor")
		WALL:
			_wall_pressed = wall_near(p)
			if walls.size() >= MAX_WALLS and _wall_pressed < 0:
				announce("That's all %d fences. Click one to take it down." % MAX_WALLS)
				return
			wall_dragging = true
			wall_start = snap_to_rim(p)
		STIR:
			stir(p)

func _release(p: Vector2) -> void:
	painting = false
	if tool == WALL and wall_dragging:
		wall_dragging = false
		var b := snap_to_rim(p)
		if wall_start.distance_to(b) >= 24.0 and walls.size() < MAX_WALLS:
			add_wall(wall_start, b)
		elif _wall_pressed >= 0 and _wall_pressed < walls.size():
			remove_wall(_wall_pressed)   # a short click on a fence takes it down

# ---------------------------------------------------------------------------
#  TOOLS
# ---------------------------------------------------------------------------
func spawn_at(p: Vector2, first: bool) -> void:
	_last_paint = p
	if _alive().size() >= max_population:
		if first:
			announce("The dish is full at %d. Raise the limit on the World page." % max_population)
		return
	for w in walls:
		if _to_wall(p, w).distance_to(p) < WALL_T * 0.5 + BLOB_R * 0.6:
			if first:
				announce("There's a fence there. Try a spot next to it.")
			return
	var color: int = spawn_pick[0] if spawn_pick[0] >= 0 else randi() % 3
	var shape: int = spawn_pick[1] if spawn_pick[1] >= 0 else randi() % 3
	var eyes: int = [1, 3][spawn_pick[2] if spawn_pick[2] >= 0 else randi() % 2]
	var b := new_blob(dishes[0].clamp_point(p, 8.0), color, shape, eyes)
	if spawn_adult:
		b.age = b.maturation_time
	spawned += 1
	aim.squeeze()
	FxBits.burst(self, p, "ring", LabUI.TINTS[color].lightened(0.3), 34.0)
	if b.view:
		b.view.lift = 0.5
		b.view.pop(1.2)
		create_tween().tween_property(b.view, "lift", 0.0, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if first:
		note("Newcomer: %s %s" % [VERSIONS[0][color].to_lower(), VERSIONS[1][shape].to_lower()])

# Distance along the dish floor, which the camera sees at an angle.
static func floor_distance(a: Vector2, b: Vector2) -> float:
	return ((a - b) / Vector2(1.0, sin(LabView.TILT))).length()

func in_crater(p: Vector2, at: Vector2) -> bool:
	return floor_distance(p, at) <= meteor_r * ON_FLOOR

func crater_share() -> int:
	return int(round(PI * pow(meteor_r * ON_FLOOR, 2.0) * sin(LabView.TILT) / (PI * dishes[0].half.x * dishes[0].half.y) * 100.0))

# Time stops while it falls, so the blobs in the ring are the blobs it hits.
func meteor(at: Vector2, label: String) -> void:
	if held:
		return
	hold(true)
	aim.strike(at)
	LabMeteor.fall(lab, at, meteor_r * ON_FLOOR, _meteor_lands.bind(at, label, world))

func _meteor_lands(at: Vector2, label: String, in_world: int) -> void:
	if in_world != world:
		return
	hold(false)
	var before := _alive()
	var dead := before.filter(func(b): return in_crater(b.global_position, at) and not b.has_meta("flying"))
	for b in before:
		if dead.has(b):
			LabMeteor.scorch(self, b)
			kill(b)
		else:
			LabMeteor.frighten(b, at)
	LabMeteor.boom(self, lab, at, meteor_r * ON_FLOOR, dead.size())
	var hit := count_list(dead)
	note("%s hit %d%s" % [label, dead.size(), ": " + _colors(hit[0]) if not dead.is_empty() else ""])
	_event_done(label, count_list(before), before.size(), dead.size())
	_check_wipeout(count_list(before))

static func _colors(n: Array) -> String:
	var parts: Array = []
	for v in range(3):
		if n[v] > 0:
			parts.append("%d %s" % [n[v], VERSIONS[0][v].to_lower()])
	return ", ".join(parts)

func stir(at: Vector2) -> void:
	var n := 0
	for b in _alive():
		var d: Vector2 = b.global_position - at
		if floor_distance(b.global_position, at) <= stir_r * ON_FLOOR and not b.has_meta("flying"):
			n += 1
			var away := d.normalized() if d.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU)
			b.direction = away.rotated(randf_range(-0.3, 0.3))
			_boost[b] = 0.8
			if b.view:
				b.view.bump(away, 1.2)
	aim.squeeze()
	FxBits.burst(self, at, "ring", Color("cdeeff"), stir_r)
	for i in range(5):
		FxBits.burst(self, at + Vector2.from_angle(i * TAU / 5.0) * stir_r * Vector2(0.4, 0.28), "dust", Color("d6ecff"), stir_r * 0.6)
	if n > 0:
		note("Gust scattered %d" % n)

func _tick_boost(delta: float) -> void:
	for b in _boost.keys():
		if not is_instance_valid(b):
			_boost.erase(b)
			continue
		var left: float = _boost[b] - delta
		var pace: float = b.get_meta("pace") * wander
		if left <= 0.0:
			b.speed = pace
			_boost.erase(b)
		else:
			b.speed = pace * (1.0 + 2.2 * left / 0.8)
			_boost[b] = left

func set_wander(v: float) -> void:
	wander = v
	for b in _alive():
		if not _boost.has(b):
			b.speed = b.get_meta("pace") * v

func set_breed_rest(v: float) -> void:
	breed_rest = v
	for b in _alive():
		b.reproduction_cooldown_max = v

func set_max_population(v: int) -> void:
	max_population = v
	dishes[0].cap = v

# --- fences ---
# A fence that nearly reaches the glass should reach it, or blobs slip past.
func snap_to_rim(p: Vector2) -> Vector2:
	var d: LabDish = dishes[0]
	return d.clamp_point(d.center + (p - d.center) * 1.4, 3.0) if d.depth(p, 34.0) > 1.0 else p

func add_wall(a: Vector2, b: Vector2) -> void:
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(a.distance_to(b) + WALL_T, WALL_T)
	cs.shape = shape
	body.add_child(cs)
	body.position = (a + b) * 0.5
	body.rotation = (b - a).angle()
	add_child(body)
	var w := {"a": a, "b": b, "body": body, "posts": posts.add(a, b)}
	walls.append(w)
	goals.regions_old = true
	for bl in _alive():                  # step aside, nobody gets stuck in a fence
		var near := _to_wall(bl.global_position, w)
		var off: Vector2 = bl.global_position - near
		var need := WALL_T * 0.5 + BLOB_R + 2.0
		if off.length() < need:
			var n := off.normalized() if off.length() > 0.5 else (b - a).orthogonal().normalized()
			bl.global_position = dishes[0].clamp_point(near + n * need, 8.0)
	for i in range(3):
		FxBits.burst(self, a.lerp(b, 0.2 + 0.3 * i), "dust", Color("cfe6ff"), 40.0)
	note("Fence built")
	panel.show_tool()

func remove_wall(i: int) -> void:
	var w: Dictionary = walls[i]
	w["body"].queue_free()
	posts.remove(w["posts"])
	FxBits.burst(self, (w["a"] + w["b"]) * 0.5, "dust", Color("cfe6ff"), 60.0)
	walls.remove_at(i)
	goals.regions_old = true
	note("Fence taken down")
	panel.show_tool()

func clear_walls() -> void:
	while not walls.is_empty():
		var w: Dictionary = walls.pop_back()
		w["body"].queue_free()
		posts.remove(w["posts"])
	goals.regions_old = true
	note("All fences taken down")
	panel.show_tool()

func wall_near(p: Vector2) -> int:
	var best := -1
	var best_d := 22.0
	for i in range(walls.size()):
		var d := _to_wall(p + Vector2(0, 8), walls[i]).distance_to(p + Vector2(0, 8))
		if d < best_d:
			best_d = d
			best = i
	return best

static func _to_wall(p: Vector2, w: Dictionary) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, w["a"], w["b"])

# ---------------------------------------------------------------------------
#  EVENTS. All of them pick at random or by place.
# ---------------------------------------------------------------------------
# Keeps the mix from just before and just after, and marks the graph.
func _event_done(label: String, before: Array, had: int, died: int) -> void:
	_count()
	last_event = "%s: %d of %d died" % [label, died, had]
	last_before = before
	last_after = counts.duplicate(true)
	marks.append({"t": sim_time, "text": ""})
	goals.crashed(had, total)
	panel.show_history()
	panel.show_last_event()

func _check_wipeout(before: Array) -> void:
	for t in range(3):
		for v in range(before[t].size()):
			if before[t][v] > 0 and counts[t][v] == 0:
				goals.complete("wipeout")

func ev_one_down() -> void:
	var alive := _alive()
	if alive.is_empty():
		announce("There's nobody left. Spawn some blobs first.")
		return
	var b = alive.pick_random()
	var who := "%s %s" % [VERSIONS[0][b.color_trait].to_lower(), VERSIONS[1][b.shape_trait].to_lower()]
	var before := count_list(alive)
	LabFloat.picture(self, b.global_position - Vector2(0, 26), LabUI.icon("ghost"), 46.0, 70.0)
	FxBits.burst(self, b.global_position, "drop", TINTS[b.color_trait], 44.0)
	kill(b)
	note("One blob down: a %s one" % who)
	_event_done("One blob down", before, alive.size(), 1)

func ev_bottleneck() -> void:
	var alive := _alive()
	if alive.size() < 2:
		announce("Too few blobs for a bottleneck.")
		return
	var before := count_list(alive)
	alive.shuffle()                      # this shuffle decides who lives
	var k := clampi(int(round(alive.size() * bottleneck_pct / 100.0)), 1, alive.size() - 1)
	for i in range(alive.size()):
		if i < k:
			FxBits.burst(self, alive[i].global_position, "spark", Color("e8f7ff"), 50.0)
			kill(alive[i])
		elif alive[i].view:
			alive[i].view.pop(1.0)
	LabFrost.over(self, dishes[0])
	note("Bottleneck: %d of %d died" % [k, alive.size()])
	_event_done("Bottleneck", before, alive.size(), k)

func ev_meteor() -> void:
	meteor(dishes[0].random_point(meteor_r * 0.5), "Random meteor")

func _can_start() -> bool:
	if not simulation_running:
		return false
	if not disaster.is_empty():
		announce("Wait for the %s to pass." % disaster["kind"])
		return false
	if _alive().is_empty():
		announce("There's nobody left. Spawn some blobs first.")
		return false
	return true

# ---------------------------------------------------------------------------
#  TORNADO AND FLOOD
#  The tornado crosses the dish and lifts every blob it touches. About half
#  die. The rest land anywhere, even past a fence, so it also mixes groups
#  that were apart. The flood covers one side: blobs under water drown, blobs
#  on dry ground live. Neither one ever looks at a trait.
# ---------------------------------------------------------------------------
func ev_tornado() -> bool:
	if not _can_start():
		return false
	var d: LabDish = dishes[0]
	var a := d.edge(PI + randf_range(-0.55, 0.55), 40.0)
	var b := d.edge(randf_range(-0.55, 0.55), 40.0)
	if randf() < 0.5:
		var c := a
		a = b
		b = c
	var pic := lab.add_prop("twister-0", a, 0.86, 12)
	pic.clickable = false
	pic.fade = 0.0
	disaster = {"kind": "tornado", "t": 0.0, "a": a, "b": b, "bend": randf_range(-150.0, 150.0), "at": a, "carried": [],
		"caught": 0, "picture": pic, "dust": 0.0}
	_begin_disaster()
	return true

func ev_flood() -> bool:
	if not _can_start():
		return false
	var side := randi() % 4
	disaster = {"kind": "flood", "t": 0.0, "side": side, "level": 0.0,
		"reach": flood_span(side) * randf_range(0.40, 0.65), "picture": LabFlood.make(lab, dishes[0], side)}
	_begin_disaster()
	return true

func _begin_disaster() -> void:
	disaster["dead"] = [[0, 0, 0], [0, 0, 0], [0, 0]]
	disaster["died"] = 0
	disaster["had"] = _alive().size()
	if not running:
		announce("Paused. The %s starts when you press Play." % disaster["kind"])
	elif disaster["kind"] == "tornado":
		announce("Tornado! It carries off whoever it touches.", "twister")
	else:
		announce("Flood! Watch who happens to be on the dry side.", "wave")

# How far the water could go from this side: 0 left, 1 right, 2 top, 3 bottom.
func flood_span(side: int) -> float:
	return dishes[0].rect().size.x if side < 2 else dishes[0].rect().size.y

func _tick_disaster(delta: float) -> void:
	if disaster.is_empty():
		return
	disaster["t"] += delta
	if disaster["kind"] == "tornado":
		_tick_tornado(delta)
	else:
		_tick_flood()

func _disaster_kill(b) -> void:
	for t in range(3):
		disaster["dead"][t][version_of(b, t)] += 1
	disaster["died"] += 1
	kill(b)

func _tick_tornado(delta: float) -> void:
	var u: float = clampf(disaster["t"] / TWISTER_TIME, 0.0, 1.0)
	var foot: Vector2 = disaster["a"].lerp(disaster["b"], u) + Vector2(0.0, sin(u * PI * 2.0) * disaster["bend"])
	foot = dishes[0].clamp_point(foot, -50.0)
	foot.y = maxf(foot.y, 212.0)         # so the whole funnel stays on screen
	disaster["at"] = foot
	var carried: Array = disaster["carried"]
	var pic: LabProp = disaster["picture"]
	pic.at = foot
	pic.show_file("twister-%d" % (int(disaster["t"] * 16.0) % 8))
	pic.turn = sin(disaster["t"] * 5.0) * 0.05
	pic.fade = clampf(minf(disaster["t"], TWISTER_TIME + 0.5 - disaster["t"]) / 0.5, 0.0, 1.0)
	disaster["dust"] -= delta
	if disaster["dust"] < 0.0 and u < 1.0:
		disaster["dust"] = 0.18
		FxBits.burst(self, foot, "dust", Color("e2d4c2"), 70.0)

	# lift everyone it touches, once each
	for b in _alive():
		if b.has_meta("flying") or b.has_meta("landed") or floor_distance(b.global_position, foot) > TWISTER_R:
			continue
		b.set_meta("flying", true)
		carried.append({"b": b, "t": 0.0, "drop": randf_range(0.7, 1.7), "turn": (b.global_position - foot).angle(),
			"layer": b.collision_layer, "mask": b.collision_mask})
		b.collision_layer = 0
		b.collision_mask = 0
		b.set_physics_process(false)
		disaster["caught"] += 1
		if b.view:
			b.view.pop(1.0)

	for i in range(carried.size() - 1, -1, -1):
		var c: Dictionary = carried[i]
		if not is_instance_valid(c["b"]) or c["b"].is_dying:
			carried.remove_at(i)
			continue
		var b = c["b"]
		c["t"] += delta
		c["turn"] += delta * 9.0
		if not c.has("to"):              # round and round, up the funnel
			var up: float = minf(c["t"] / 0.9, 1.0)
			var wide := lerpf(22.0, 64.0, up)
			var spot := foot + Vector2(cos(c["turn"]), sin(c["turn"]) * sin(LabView.TILT)) * wide
			b.global_position = b.global_position.lerp(spot, minf(1.0, delta * 14.0))
			if b.view:
				b.view.lift = lerpf(b.view.lift, 1.9 * up, minf(1.0, delta * 8.0))
				b.view.bump(Vector2.from_angle(c["turn"] + PI * 0.5), delta * 6.0)
			if c["t"] >= c["drop"] or u >= 1.0:
				if randf() < TWISTER_DEATHS:
					_let_go(c)
					carried.remove_at(i)
					LabFloat.picture(self, b.global_position - Vector2(0, 60), LabUI.icon("ghost"), 40.0, 50.0)
					_fall(b)
					_disaster_kill(b)
				else:
					c["from"] = b.global_position
					c["high"] = b.view.lift if b.view else 0.0
					c["to"] = _landing_spot()
					c["t"] = 0.0
		else:                            # thrown clear, in an arc
			var k: float = minf(c["t"] / 0.75, 1.0)
			b.global_position = c["from"].lerp(c["to"], k)
			if b.view:
				b.view.lift = lerpf(c["high"], 0.0, k) + sin(k * PI) * 0.9
			if k >= 1.0:
				_let_go(c)
				b.set_meta("landed", true)
				b.set_physics_process(running and not held)
				if b.view:
					b.view.lift = 0.0
					b.view.bump(Vector2.UP, 1.4)
				FxBits.burst(self, b.global_position, "dust", Color("d6ecff"), 40.0)
				carried.remove_at(i)

	if u >= 1.0 and carried.is_empty():
		note("Tornado caught %d, %d died" % [disaster["caught"], disaster["died"]])
		_end_disaster()

func _fall(b) -> void:
	if b.view:
		create_tween().tween_property(b.view, "lift", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _let_go(c: Dictionary) -> void:
	var b = c["b"]
	b.collision_layer = c["layer"]
	b.collision_mask = c["mask"]
	b.remove_meta("flying")

# Anywhere in the dish that isn't on a fence or on top of another blob.
func _landing_spot() -> Vector2:
	var best: Vector2 = dishes[0].center
	for attempt in range(30):
		var p: Vector2 = dishes[0].random_point(40.0)
		if walls.any(func(w): return _to_wall(p, w).distance_to(p) < WALL_T * 0.5 + BLOB_R + 4.0):
			continue
		best = p
		var near = _nearest(p, null)
		if near == null or near.global_position.distance_to(p) > BLOB_R * 2.0:
			return p
	return best

func _tick_flood() -> void:
	var t: float = disaster["t"]
	var reach: float = disaster["reach"]
	var side: int = disaster["side"]
	var rising: bool = t < FLOOD_RISE + FLOOD_HOLD
	if t < FLOOD_RISE:
		disaster["level"] = reach * smoothstep(0.0, 1.0, t / FLOOD_RISE)
	elif rising:
		disaster["level"] = reach
		if not disaster.has("away"):
			disaster["away"] = true
			disaster["picture"].put_away()
	else:
		disaster["level"] = reach * (1.0 - smoothstep(0.0, 1.0, (t - FLOOD_RISE - FLOOD_HOLD) / FLOOD_DRAIN))
	disaster["picture"].show_level(disaster["level"] / flood_span(side), t < FLOOD_RISE)
	if rising:
		var dry: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP][side]
		for b in _alive():
			var under: float = disaster["level"] - _from_side(b.global_position, side)
			if under > FLOOD_DEPTH:
				FxBits.burst(self, b.global_position, "bubble", Color("d8f3ff"), 46.0)
				_disaster_kill(b)
			elif under > -BLOB_R * 1.4 and t >= FLOOD_RISE and b.direction.dot(dry) < 0.0:
				b.direction = b.direction.bounce(dry)      # dry blobs turn back at the water
	if t >= FLOOD_RISE + FLOOD_HOLD + FLOOD_DRAIN:
		note("Flood drowned %d" % disaster["died"])
		_end_disaster()

func _from_side(p: Vector2, side: int) -> float:
	var r: Rect2 = dishes[0].rect()
	match side:
		0: return p.x - r.position.x
		1: return r.end.x - p.x
		2: return p.y - r.position.y
	return r.end.y - p.y

func _drop_picture() -> void:
	if disaster["kind"] == "flood":
		disaster["picture"].remove()
	else:
		disaster["picture"].queue_free()

# "Before" is everyone alive now plus everyone the disaster killed, so births
# during the storm don't blur what the disaster itself did.
func _end_disaster() -> void:
	var kind: String = disaster["kind"]
	var dead: Array = disaster["dead"]
	var died: int = disaster["died"]
	_drop_picture()
	disaster = {}
	_count()
	for b in _alive():
		if b.has_meta("landed"):
			b.remove_meta("landed")
	var before := counts.duplicate(true)
	for t in range(3):
		for v in range(dead[t].size()):
			before[t][v] += dead[t][v]
	_event_done(kind.capitalize(), before, total + died, died)
	_check_wipeout(before)
	if kind == "tornado":
		announce("The tornado killed %d. The others it caught landed somewhere new." % died, "twister")
	else:
		announce("The flood drowned %d. Only the dry side made it." % died, "wave")

func set_chaos(on: bool) -> void:
	chaos_on = on
	chaos_left = chaos_every
	note("Chaos mode %s" % ("on" if on else "off"))
	panel.show_live()

func set_chaos_every(v: float) -> void:
	chaos_every = v
	chaos_left = minf(chaos_left, v)

func _tick_chaos(delta: float) -> void:
	if not chaos_on:
		return
	chaos_left -= delta
	if chaos_left > 0.0:
		return
	chaos_left = chaos_every
	if _alive().size() < 3:
		return
	var roll := randf()
	if roll < 0.5:
		announce("Chaos: one blob down.", "puddle-b")
		ev_one_down()
	elif roll < 0.8:
		match randi() % 3:
			0:
				announce("Chaos: a meteor!", "meteor")
				ev_meteor()
			1:
				ev_tornado()
			2:
				ev_flood()
	else:
		announce("Chaos: a bottleneck. %d%% freeze." % bottleneck_pct, "snow")
		ev_bottleneck()
