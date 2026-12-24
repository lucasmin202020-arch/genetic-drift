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
