extends DriftEvent

# EVENT 3: NATURAL DISASTER
# A meteor falls exactly where you aim and kills whoever stands there, whatever
# their color. Families live close together here: every blob has a home, the
# place where it was born, and doesn't stray far from it. So colors come in
# clumps, and a meteor takes some colors harder than others. Time stands still while the meteor falls: the blobs you
# aimed at are the blobs it hits.

const POP := 24
const REACH := [90.0, 134.0, 181.0]          # same share of the dish as always
const SIZES := ["Small", "Medium", "Large"]
const FAMILY := 4                             # the dish starts with 6 families of 4
const STRAY := [170.0, 78.0]                  # how far from home, in an empty and in a full dish

var size_index := 1
var aiming := false
var spot := DISH_AT
var hit: Array = [0, 0, 0]
var hit_all: Array = [0, 0, 0]
var _aim: AimRing
var _inside: Label

func _plan() -> void:
	dishes = [LabDish.round_dish(DISH_AT, 400).holds(POP, [8, 8, 8])]
	lifespan = 70.0
	time_limit = 260.0
	props = LabScenery.around_one_dish()

func _title() -> String: return "Natural Disaster"
func _question() -> String: return "Can something that ignores color still wipe out a color?"
func _takeaway() -> String: return "A disaster kills by [b]place[/b], not by color, and the mix still changes."
func _start_picture() -> String: return "meteor"
func _check() -> Dictionary:
	return {"ask": "Lava covers one side of a hill, where most of the white flowers grew. Why are there fewer white flowers now?",
		"picks": [["crown", "White flowers were weaker"], ["meteor", "They stood in the wrong place"], ["", "Lava looks for white"]],
		"right": 1, "why": "The lava hit a place, not a color. White was unlucky, so this is drift and not selection."}

func _build_dishes() -> void:
	super._build_dishes()
	_aim = AimRing.new()
	_aim.event = self
	add_child(_aim)

# ---------------------------------------------------------------------------
#  HOMES
#  The same for every blob, whatever its color.
# ---------------------------------------------------------------------------
func _fill_dish(i: int) -> void:
	var d: LabDish = dishes[i]
	var spots := d.spots(POP, 214.0 * adult_scale + 6.0)
	spots.sort_custom(func(a, b): return (a - d.center).angle() < (b - d.center).angle())
	var families: Array = [0, 0, 1, 1, 2, 2]
	families.shuffle()
	for k in range(POP):                      # neighbors in the ring are one family
		add_blob(i, families[k / FAMILY], spots[k])

func add_blob(dish: int, color: int, at: Vector2, shape: int = 0, eyes: int = 1) -> CharacterBody2D:
	var b := super.add_blob(dish, color, at, shape, eyes)
	b.set_meta("home", at)
	return b

# Whoever strays too far turns back. With plenty of empty space they roam
# farther, so the last few survivors still find each other.
func _stay_near_home() -> void:
	var alive := _alive()
	var far: float = lerpf(STRAY[0], STRAY[1], clampf(float(alive.size()) / float(POP), 0.0, 1.0))
	var flat := Vector2(1.0, sin(LabView.TILT))
	for b in alive:
		var back: Vector2 = (b.get_meta("home") - b.global_position) / flat
		if back.length() > far and b.direction.dot(back) < 0.0:
			b.direction = back.normalized().rotated(randf_range(-0.9, 0.9))

func _start_page() -> Array:
	return [
		LearnKit.trio([
			["dish-mix", "24 blobs", "Babies stay close to where they were born, so families live side by side."],
			["meteor", "One meteor", "You aim it. It can't see color."],
			["blob-b3", "Refill", "The survivors breed back to 24."],
		], 96),
		LearnKit.rich("Move the target around before you click, and watch how the mix inside it changes.", 19),
	]

func _guesses() -> Array:
	return [
		{"ask": "Are the colors spread evenly in the dish?",
			"picks": [["", "Evenly"], ["", "In clumps"]],
			"reply": func(k): return [1 if k == 1 else 0, "In clumps. Young ones stay near the place they were born, so relatives live side by side."]},
		{"ask": "A meteor kills 9 blobs. Is that 3 of each color?",
			"picks": [["", "Yes, about"], ["", "Often not"]],
			"reply": func(k):
				var n: int = hit_all[0] + hit_all[1] + hit_all[2]
				if n == 0: return []
				return [1 if k == 1 else 0, "Yours hit %s." % list_colors(hit_all)]},
		{"ask": "The dead weren't worse at anything. So this is...",
			"picks": [["crown", "Selection"], ["coin", "Drift"]],
			"reply": func(k): return [1 if k == 1 else 0, "[b]Drift[/b]. Standing in the wrong place isn't something you inherit."]},
	]

func _on_new_run() -> void:
	aiming = false
	hit = [0, 0, 0]
	hit_all = [0, 0, 0]
	super._on_new_run()
	_show_inside()

func _build_controls() -> void:
	add_slider("Meteor size", 0, 2, size_index, "meteor", func(v): return SIZES[int(v)]).changed.connect(
		func(v: float): size_index = int(v))
	_inside = LabUI.wrapped("", 14, Look.DIM, 750)
	panel.body.add_child(_inside)

func _button() -> Array:
	return ["question", "Cancel"] if aiming else ["meteor", "Aim a meteor" if fired == 0 else "Aim another"]

func _repeat() -> int: return AGAIN_WHEN_FULL

func press_fire() -> void:
	if aiming:
		_stop_aiming()
		say("Called off. Aim again whenever you like.")
	elif phase == READY and not held and not ended:
		aiming = true
		spot = DISH_AT
		say("Move the target over the dish and [b]click to drop the meteor[/b]. Right-click to cancel.", "blob-r2")
		_refresh_buttons()

func _stop_aiming() -> void:
	aiming = false
	_refresh_buttons()
	_show_inside()

func reach() -> float:
	return REACH[size_index]

# The target is a circle lying on the dish floor, so on screen it's an ellipse.
func in_reach(p: Vector2) -> bool:
	var d := (p - spot) / Vector2(1.0, sin(LabView.TILT))
	return d.length() <= reach()

func _process(delta: float) -> void:
	super._process(delta)
	if simulation_running and not ended and not held:
		_stay_near_home()
	if aiming and not held:
		var m := get_global_mouse_position()
		if touch_area().has_point(m):
			spot = dishes[0].clamp_point(m, 10.0)
		_show_inside()

func _show_inside() -> void:
	if _inside == null:
		return
	if not aiming:
		_inside.text = "Nothing in the target yet."
		return
	var n := [0, 0, 0]
	for b in _alive():
		if in_reach(b.global_position):
			n[b.color_trait] += 1
	_inside.text = "In the target: %s" % list_colors(n)

func _unhandled_input(e: InputEvent) -> void:
	if not aiming or held or not (e is InputEventMouseButton) or not e.pressed or get_tree().paused:
		return
	if e.button_index == MOUSE_BUTTON_RIGHT:
		press_fire()
		get_viewport().set_input_as_handled()
	elif e.button_index == MOUSE_BUTTON_LEFT and touch_area().has_point(get_global_mouse_position()):
		get_viewport().set_input_as_handled()
		_launch(get_global_mouse_position())

func can_touch() -> bool:
	return super.can_touch() and not aiming and not held

func _launch(at: Vector2) -> void:
	spot = dishes[0].clamp_point(at, 10.0)
	hold(true)
	aiming = false
	_refresh_buttons()
	_aim.falling = true
	for b in _alive():
		if in_reach(b.global_position) and b.view:
			b.view.pop(0.7)
	LabMeteor.fall(lab, spot, reach(), _land)

func _land() -> void:
	_aim.falling = false
	hold(false)
	fire_now()

func _fire() -> void:
	hit = [0, 0, 0]
	for b in _alive():
		if in_reach(b.global_position):
			hit[b.color_trait] += 1
			hit_all[b.color_trait] += 1
			b.die()
			LabMeteor.scorch(self, b)
		else:
			LabMeteor.frighten(b, spot)
	var n: int = hit[0] + hit[1] + hit[2]
	LabMeteor.boom(self, lab, spot, reach(), n)
	if n == 0:
		note("%s meteor: missed everybody" % SIZES[size_index])
	else:
		note("%s meteor hit %d: %s" % [SIZES[size_index], n, list_colors(hit)])
	_show_inside()

func _ready_line() -> String:
	if fired == 0:
		return "24 blobs. Press the button, then move the target around. See how much the mix inside it changes?"
	return "Full again. Pick a different spot this time and see if the answer changes."

func _fired_line() -> String:
	var n: int = hit[0] + hit[1] + hit[2]
	if n == 0:
		return "Nobody was standing there! Aim for a crowd next time."
	return "%d hit: %s. Now see if the old mix comes back as they breed." % [n, list_colors(hit)]

func test_fire() -> void:
	# for the checks: aim at a random blob, like a player aiming for a crowd
	spot = _alive().pick_random().global_position
	fire_now()

func _summary() -> Dictionary:
	var n: int = hit_all[0] + hit_all[1] + hit_all[2]
	if n == 0:
		return {"title": "All misses!", "picture": "meteor",
			"words": "Every meteor landed on empty floor, so nothing changed.\n\nRun it again and aim for a crowd. Watch how much the mix in the target changes as you move it."}
	var gone: Array = []
	for c in range(3):
		if before_counts[c] > 0 and counts_in(0)[c] == 0:
			gone.append(c)
	var worst: int = hit_all.find(hit_all.max())
	var words := "Your meteor%s hit %d blobs: %s." % ["" if fired == 1 else "s", n, list_colors(hit_all)]
	if float(hit_all[worst]) > float(n) / 3.0 * 1.4:
		words += " Nobody aimed at %s. It just stood where you clicked." % NAMES[worst].to_lower()
	else:
		words += " That came out fairly even, which is luck too."
	words += "\n\nThe dead weren't worse at anything. They were in the wrong [b]place[/b], and that isn't passed on to babies. So it's drift, not selection."
	if not gone.is_empty():
		return {"title": "%s got wiped out!" % names_of(gone), "picture": "puddle-" + LabView.COLOR_KEYS[gone[0]], "words": words}
	return {"title": "The mix moved %d%%" % int(round(shift())), "picture": "meteor", "words": words}

func _facts() -> Array:
	var out := super._facts()
	if fired > 0:
		out[0] = ["target", str(hit_all[0] + hit_all[1] + hit_all[2]), "hit by %d meteor%s" % [fired, "" if fired == 1 else "s"]]
	return out

func _how() -> Array:
	return [
		LearnKit.heading("How it works"),
		LearnKit.trio([
			["dish-mix", "24 blobs", "6 families of 4. Nobody strays far from where they were born."],
			["meteor", "Aim and click", "Click to drop it, right-click to cancel. Everyone in the target dies."],
			["blob-b3", "The refill", "Survivors breed back, then you can aim again."],
		], 96),
		LearnKit.heading("What to do"),
		LearnKit.rich("[b]1.[/b]  Aim, but don't click yet. Move around and watch the count in the target.\n[b]2.[/b]  Hit a clump of one color and watch the bars.\n[b]3.[/b]  Hit an even mix. Compare the two at the end.", 19),
	]

func _why() -> Array:
	return [
		LearnKit.rich("A fire, a flood or an eruption doesn't check anybody's genes. Still, the survivors can end up with a very different mix from before. That's drift: change by [b]luck[/b].", 19),
		LearnKit.story_disaster(),
		LearnKit.big("Relatives live close together, so hitting a [b]place[/b] can hit a [b]family[/b]."),
		LearnKit.rich("Real disasters are local. They hit one valley, not one kind of animal. Since young ones tend to live near their parents, the versions of a gene they share are bunched up in the same spots.", 19),
		LearnKit.beside("coin", "Selection needs a trait that changes your own chances. Being in the wrong place isn't a trait you can pass on. When biologists say drift is random, they mean random [b]with respect to genes[/b], not that everyone is in equal danger.", true, 120),
		LearnKit.heading("Read more"),
		LearnKit.links([
			["OpenStax: How populations change", "https://openstax.org/books/biology-ap-courses/pages/19-2-population-genetics"],
			["Wikipedia: Genetic drift", "https://en.wikipedia.org/wiki/Genetic_drift"],
		]),
	]

# The target on the dish floor, with a ring under everybody in it.
class AimRing extends Node2D:
	var event
	var falling := false
	var _t := 0.0
	func _init() -> void:
		z_index = 20
	func _process(delta: float) -> void:
		_t += delta / maxf(Engine.time_scale, 0.01)
		visible = event.aiming or falling
		if visible:
			queue_redraw()
	func _draw() -> void:
		var flat := Vector2(1.0, sin(LabView.TILT))
		var r: float = event.reach()
		draw_set_transform(event.spot, 0.0, flat)
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.42, 0.16, 0.20))
		draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(1.0, 0.72, 0.36, 0.95), 3.0, true)
		for i in range(12):
			var a := _t * 0.7 + i * TAU / 12.0
			draw_arc(Vector2.ZERO, r - 9.0, a, a + 0.26, 8, Color(1.0, 0.86, 0.55, 0.85), 4.0, true)
		if falling:
			draw_circle(Vector2.ZERO, r * 0.5, Color(0.02, 0.02, 0.08, 0.35))
		for b in event._alive():
			if event.in_reach(b.global_position):
				var foot: Vector2 = (b.global_position + Vector2(0, b.view_radius() * 0.32) - event.spot) / flat
				draw_arc(foot, b.view_radius() * 1.35, 0, TAU, 40, Color(1.0, 0.80, 0.42, 0.95), 3.0, true)
		draw_set_transform(Vector2.ZERO)
