class_name Seen
extends RefCounted

# ===========================================================================
#  SEEN
#  Remembers which first-time tours this visitor has already been offered. On
#  the website it's kept in the browser, so it survives a reload.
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
	_file().set_value("seen", what, true)
	_file().save(FILE)
