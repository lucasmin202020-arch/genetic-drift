class_name SandTour
extends RefCounted

# ===========================================================================
#  SAND TOUR
#  The Sandbox walk-through, two to three minutes long. It opens by itself the
#  first time somebody comes in, and from the Guide after that. You build a
#  world, add blobs, draw a fence and set off a disaster along the way.
# ===========================================================================

const DISH := Rect2(10, 42, 826, 598)

static func offer(box) -> void:
	if LabTour.wanted("sandbox"):
		Seen.add("sandbox")
		_begin(box, 0)

# From the Guide: always in a fresh world.
static func again(box) -> void:
	while box.held:
		await box.get_tree().process_frame
	box.open_setup()
	_begin(box, 1)

static func _begin(box, from: int) -> void:
	var t := LabTour.run(box, steps(box), from)
	t.finished.connect(func():
		if box._setup == null:
			box.panel.open_tab(0)
			box.pick_tool(box.INSPECT))

static func steps(box) -> Array:
	var p: SandPanel = box.panel
	var kept := {}                       # small notes a step makes when it starts
	var setup := func(part: String): return box._setup.part(part) if box._setup else null
	return [
		{"title": "New in the Sandbox?", "art": "blob-g3",
			"words": "This is your own drift lab. I can show you around in about [b]2 minutes[/b]. You'll build a world, add blobs and set off a disaster.",
			"next": "Show me around", "skip": "No thanks"},
		{"title": "Fill your dish", "art": "blob-b1", "words": "These are your blobs. The dish changes while you choose.",
			"look": func(): return setup.call("count"),
			"start": func(): kept["n"] = box.start_count,
			"do": "Drag the slider to change how many there are.", "done": func(): return box.start_count != kept["n"]},
		{"title": "Pick the mix", "art": "blob-r1",
			"words": "Every blob has a color, a shape and eyes. Start each trait [b]even[/b], [b]random[/b], or with [b]one rare[/b] blob. [b]Off[/b] makes everybody the same.",
			"look": func(): return setup.call("mix")},
		{"title": "Ready?", "art": "blob-g1", "words": "Whatever you see in the dish now is what you start with.",
			"look": func(): return setup.call("go"),
			"do": "Click Create world.", "done": func(): return box._setup == null and box.simulation_running},
		{"title": "It's alive!", "art": "blob-b3",
			"words": "Babies grow up in 9 seconds. When two grown-ups bump, they have a baby.\n\nUp here: how many blobs are [b]alive[/b], the [b]time[/b], [b]births[/b] and [b]deaths[/b]. The strip shows the mix.",
			"look": func(): return p.part("numbers"), "start": func(): p.open_tab(0)},
		{"title": "Meet a blob", "art": "blob-r3", "words": "Every blob has a card with its age, its generation and its children.",
			"look": func(): return DISH, "tap": func(): return _tap_blob(box, kept),
			"start": func():
				box.pick_tool(box.INSPECT)
				box.touch.clear(),
			"do": "Click any blob.", "done": func(): return box.touch.pinned != null},
		{"title": "Your five tools", "art": "blob-g2",
			"words": "Look at blobs, add blobs, aim a meteor, build fences and blow wind. The keys 1 to 5 work too.",
			"look": func(): return p.part("tools"),
			"start": func():
				p.open_tab(0)
				box.touch.clear(),
			"do": "Click the pipette, the second one.", "done": func(): return box.tool == box.SPAWN},
		{"title": "Add some blobs", "art": "blob-b2",
			"words": "Newcomers can bring back a color that was lost. You can choose their looks in the panel.",
			"look": func(): return DISH, "start": func(): kept["s"] = box.spawned,
			"tap": func(): return Vector2(423, 330),
			"do": "Click in the dish 3 times.", "count": func(): return "%d of 3" % mini(3, box.spawned - kept["s"]),
			"done": func(): return box.spawned - kept["s"] >= 3},
		{"title": "Build a fence", "art": "blob-r1",
			"words": "Blobs can't cross it, so each side drifts by itself. I picked the fence tool for you. Click a fence to take it down again.",
			"look": func(): return DISH, "trace": [Vector2(423, 66), Vector2(423, 622)],
			"start": func():
				p.open_tab(0)
				box.pick_tool(box.WALL)
				kept["w"] = box.walls.size(),
			"do": "Hold the mouse and drag along the line.", "done": func(): return box.walls.size() > kept["w"]},
		{"title": "Now some chaos", "art": "blob-g3", "words": "The Events page has things that strike by chance.",
			"look": func(): return p.part("tab1"),
			"do": "Open Events.", "done": func(): return p._tab == 1},
		{"title": "Set one off", "art": "blob-b1",
			"words": "A meteor hits one spot, a tornado carries blobs away, and a flood covers one side.",
			"look": func(): return p.part("disasters"),
			"start": func():
				p.open_tab(1)
				kept["m"] = box.last_event,
			"do": "Pick one!", "cheer": "Look out!", "done": func(): return box.held or not box.disaster.is_empty() or box.last_event != kept["m"]},
		{"title": "Watch the dish", "art": "blob-r2",
			"words": "Nobody chooses who gets hit. It can't see color or shape, only [b]where you stand[/b].",
			"look": func(): return DISH, "start": func(): kept["t"] = Time.get_ticks_msec(),
			"do": "Wait until it's over...", "cheer": "Over!",
			"done": func(): return Time.get_ticks_msec() - kept["t"] > 2500 and not box.held and box.disaster.is_empty()},
		{"title": "What did it change?", "art": "blob-b3",
			"words": "Here's the mix just before and just after. One random moment can change it for good. That's [b]drift[/b].",
			"look": func(): return p.part("last"), "start": func(): p.open_tab(1)},
		{"title": "Change the rules", "art": "blob-g1",
			"words": "The World page sets the rules for [b]every[/b] blob: how many fit, how long they live, how fast they walk.\n\nTry a small limit. Small groups drift much faster.",
			"look": func(): return p.part("page"), "start": func(): p.open_tab(2)},
		{"title": "See who's winning", "art": "blob-r1",
			"words": "The Data page tracks color, shape and eyes. Click one to put it on the graph. Under it is a diary of everything that happened.",
			"look": func(): return p.part("page"), "start": func(): p.open_tab(3)},
		{"title": "You control time", "art": "blob-b2",
			"words": "[b]Pause[/b] (or the space bar) stops everything, and your tools still work. Drag the [b]rocket[/b] to go up to 3 times as fast. [b]New world[/b] starts over.",
			"look": func(): return p.part("controls")},
		{"title": "Need an idea?", "art": "blob-g2", "words": "The trophy has six things to try, like a comeback after a crash.",
			"look": func(): return box._chip if box._chip.visible else null},
		{"title": "Need help? Click here", "art": "blob-g3",
			"words": "The [b]Guide[/b] explains every tool, event and rule. You can take this tour again from there too.\n\nHave fun!",
			"look": func(): return setup.call("guide") if box._setup else p.part("guide")},
	]

# The grown blob nearest the middle, and it stays the same one.
static func _tap_blob(box, kept: Dictionary):
	var b = kept.get("b")
	if b == null or not is_instance_valid(b) or b.is_dying:
		b = null
		for c in box._alive():
			if b == null or c.global_position.distance_to(DISH.get_center()) < b.global_position.distance_to(DISH.get_center()):
				b = c
		kept["b"] = b
	return b.global_position if b != null else null
