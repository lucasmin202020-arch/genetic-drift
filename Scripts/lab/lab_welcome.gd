class_name LabWelcome
extends RefCounted

# ===========================================================================
#  LAB WELCOME
#  A half-minute look around, the first time somebody starts a lesson. The
#  first Drift Event adds one more card, about its big button.
#  The lab stands still meanwhile, so nothing is missed.
# ===========================================================================

const DISH := Rect2(6, 6, 830, 636)

static func offer(lab: DriftLab) -> void:
	var event: bool = lab is DriftEvent
	var list: Array = []
	if LabTour.wanted("lab"):
		Seen.add("lab")
		list = _steps(lab)
	if event and LabTour.wanted("event"):
		Seen.add("event")
		var button: Dictionary = _event_step(lab)
		if list.is_empty():
			button["next"] = "Got it"
			list = [button]
		else:
			list.insert(list.size() - 2, button)
	if list.is_empty():
		return
	lab.get_tree().paused = true
	var t := LabTour.run(lab, list)
	t.finished.connect(func():
		lab.touch.clear()
		lab.get_tree().paused = false)

static func _steps(lab: DriftLab) -> Array:
	var p: LabPanel = lab.panel
	return [
		{"title": "Your first lab!", "art": "blob-g3",
			"words": "Let me show you around. It takes [b]half a minute[/b], and the blobs wait for you.",
			"next": "Show me", "skip": "No thanks"},
		{"title": "Meet the blobs", "art": "blob-r1",
			"words": "They roam around by themselves. When two grown-ups bump, they can have a baby. You can click any blob to follow it.",
			"look": func(): return DISH, "tap": func(): return lab._alive()[0].global_position if not lab._alive().is_empty() else null,
			"do": "Click one!", "done": func(): return lab.touch.pinned != null},
		{"title": "The numbers", "art": "blob-b1",
			"words": "How many blobs are [b]alive[/b], the [b]time[/b], [b]births[/b] and [b]deaths[/b]. Under it you see which color is ahead right now, and how that changed.",
			"look": func(): return [p.part("numbers"), p.body], "start": func(): lab.touch.clear()},
		{"title": "I'll talk you through it", "art": "blob-b2",
			"words": "Whenever something happens, it says so down here.", "look": func(): return p._says},
		{"title": "You control time", "art": "blob-g1",
			"words": "[b]Pause[/b] (or the space bar) stops everything. Drag the [b]rocket[/b] to go slower or faster. Speed never changes who wins.",
			"look": func(): return p.part("controls")},
		{"title": "Need help? Click here", "art": "blob-g3",
			"words": "[b]About[/b] explains this lab. [b]Learn[/b] explains genetic drift. Both pause the lab for you.",
			"look": func(): return p.part("guide"), "next": "Start!"},
	]

static func _event_step(lab: DriftLab) -> Dictionary:
	return {"title": "You set it off", "art": "blob-r2",
		"words": "This button starts the event. It lights up once the blobs are ready. Look at the numbers first, so you can see what changed!",
		"look": func(): return lab.get("fire_button")}
