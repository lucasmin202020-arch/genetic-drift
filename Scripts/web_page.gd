extends Node

# ===========================================================================
#  WEB PAGE  (autoload)
#  On driftsim.app the landing page is a normal web page (web/shell.html) that
#  sits on top of the game. This is how the two talk to each other:
#
#    page → game   window.driftsim.open("modes" or "learn")
#    game → page   WebPage.show_landing(), used by the "Home" button
#
#  In the Godot editor there is no web page, so has_landing() is false and the
#  game shows its own Home screen instead.
# ===========================================================================

const SCENES := {
	"modes": "res://Scenes/MainMenu.tscn",
	"learn": "res://Scenes/InfoMenu.tscn",
}

var _page: JavaScriptObject = null
var _open_callback: JavaScriptObject = null   # must stay referenced or JS loses it

func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_page = JavaScriptBridge.get_interface("driftsim")
	if _page == null:
		return
	_open_callback = JavaScriptBridge.create_callback(_on_open)
	_page.open = _open_callback
	# The game always boots into the main menu; go elsewhere if a link asked to.
	if str(_page.target) == "learn":
		_open.call_deferred("learn")

func has_landing() -> bool:
	return _page != null

func show_landing() -> void:
	if _page != null:
		_page.showLanding()

func _on_open(args: Array) -> void:
	_open(str(args[0]))

func _open(target: String) -> void:
	if SCENES.has(target):
		get_tree().change_scene_to_file(SCENES[target])
