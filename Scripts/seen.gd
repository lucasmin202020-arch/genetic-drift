class_name Seen
extends RefCounted

# ===========================================================================
#  SEEN
#  Everything DriftSim remembers about this visitor: which first-time tours
#  were offered, which lessons are done, the scoreboards, and the color-blind
#  switch. On the website it's kept in the browser, so it survives a reload.
#  Nothing here is ever sent anywhere.
# ===========================================================================

const FILE := "user://seen.cfg"
static var _kept: ConfigFile = null

static func _file() -> ConfigFile:
	if _kept == null:
		_kept = ConfigFile.new()
		_kept.load(FILE)             # no file yet is fine
	return _kept

static func has(what: String) -> bool:
	return _file().get_value("seen", what, false)

static func add(what: String) -> void:
	keep("seen", what, true)

# --- finished lessons and events, by the scene they live in ---
static func is_done(scene: String) -> bool:
	return _file().get_value("done", scene.get_file().get_basename(), false)

static func done(scene: String) -> void:
	if not is_done(scene):
		keep("done", scene.get_file().get_basename(), true)

# --- pages of Learn that were read to the end, by their title ---
static func is_read(page: String) -> bool:
	return _file().get_value("read", page, false)

static func read(page: String) -> void:
	if not is_read(page):
		keep("read", page, true)

# Is there anything to forget?
static func any_progress() -> bool:
	for group in ["done", "read", "score", "goals", "review"]:
		if _file().has_section(group):
			return true
	return false

# For a shared computer: the next student starts fresh. Only the color-blind
# switch stays.
static func forget_all() -> void:
	for group in _file().get_sections():
		if group != "sight":
			_file().erase_section(group)
	_file().save(FILE)

# --- anything else: scoreboards and switches ---
static func recall(group: String, what: String, or_else):
	var v = _file().get_value(group, what, or_else)
	return v.duplicate(true) if v is Array or v is Dictionary else v

static func keep(group: String, what: String, value) -> void:
	_file().set_value(group, what, value)
	_file().save(FILE)
