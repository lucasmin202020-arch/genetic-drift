class_name Course
extends RefCounted

# ===========================================================================
#  COURSE
#  What comes after what. The order is simply the order of the cards in
#  preset_menu.gd and events_menu.gd, so a new lesson only has to be added
#  there.
# ===========================================================================

static func lessons() -> Array:
	return load("res://Scripts/preset_menu.gd").PRESETS

static func events() -> Array:
	return load("res://Scripts/events_menu.gd").EVENTS

static func done_in(list: Array) -> int:
	return list.filter(func(e): return e["scene"] != "" and Seen.is_done(e["scene"])).size()

# ---------------------------------------------------------------------------
#  QUICK REVIEW
#  Coming back to an idea later makes it last. So a review mixes questions from
#  the labs that are done, starting with the ones not asked for the longest.
# ---------------------------------------------------------------------------
const REVIEW_FROM := 3               # labs done before there is anything to review
const REVIEW_LONG := 5

static func asked() -> Array:
	return (lessons() + events()).filter(func(e): return e["scene"] != "" and Seen.is_done(e["scene"]))

static func pick_review() -> Array:
	var list := asked()
	list.shuffle()
	list.sort_custom(func(a, b): return _last(a) < _last(b))
	var out: Array = []
	for e in list:
		var lab: Node = (load(e["scene"]) as PackedScene).instantiate()
		var q: Dictionary = lab._check()
		lab.free()
		if q.is_empty():
			continue
		q["from"] = e["title"]
		q["key"] = str(e["scene"]).get_file().get_basename()
		out.append(q)
		if out.size() == REVIEW_LONG:
			break
	out.shuffle()
	return out

static func _last(e: Dictionary) -> int:
	return Seen.recall("review", str(e["scene"]).get_file().get_basename(), 0)

# Right first time: ask again much later. Wrong: it comes up again next time.
static func answered(key: String, right: bool) -> void:
	Seen.keep("review", key, int(Time.get_unix_time_from_system()) if right else 0)

# {"words", "tip", "scene"} for the button on the results page.
static func after(scene: String) -> Dictionary:
	for part in [[lessons(), "lesson"], [events(), "event"]]:
		var list: Array = part[0].filter(func(e): return e["scene"] != "")
		for i in range(list.size()):
			if list[i]["scene"] != scene:
				continue
			if i < list.size() - 1:
				return {"words": "Next %s" % part[1], "long": "Next: %s" % list[i + 1]["title"], "scene": list[i + 1]["scene"]}
			if part[1] == "lesson":
				return {"words": "Drift Events", "long": "On to Drift Events", "scene": "res://Scenes/EventsMenu.tscn"}
			return {"words": "Sandbox", "long": "On to the Sandbox", "scene": "res://Scenes/Sandbox.tscn"}
	return {}
