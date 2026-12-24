extends Node

# ===========================================================================
#  WEB PAGE  (autoload)
#  On driftsim.app the landing page is a normal web page (web/shell.html) that
#  sits on top of the game. This is how the two talk to each other:
#
#    page → game   window.driftsim.open("play", "learn", "sandbox", ...)
#    game → page   WebPage.show_landing(), used by the "Home" button
#                  and visit(name) whenever another screen opens, so the
#                  browser's back and forward arrows walk through the screens
#
#  Every screen has its own address, like driftsim.app/#lesson-gene-flow.
#  In the Godot editor there is no web page, so has_landing() is false and the
#  game shows its own Home screen instead.
# ===========================================================================

const SCENES := {
	"play": "res://Scenes/MainMenu.tscn",
	"learn": "res://Scenes/InfoMenu.tscn",
	"lessons": "res://Scenes/PresetMenu.tscn",
	"events": "res://Scenes/EventsMenu.tscn",
	"sandbox": "res://Scenes/Sandbox.tscn",
	"lesson-pure-luck": "res://Scenes/CoinFlip.tscn",
	"lesson-long-shot": "res://Scenes/LongShot.tscn",
	"lesson-small-vs-large": "res://Scenes/SmallVsLarge.tscn",
	"lesson-parallel-worlds": "res://Scenes/ParallelWorlds.tscn",
	"lesson-gene-flow": "res://Scenes/GeneFlow.tscn",
	"lesson-drift-vs-selection": "res://Scenes/DriftVsSelection.tscn",
	"lesson-few-parents": "res://Scenes/FewParents.tscn",
	"lesson-family-tree": "res://Scenes/FamilyTree.tscn",
	"lesson-hidden-genes": "res://Scenes/HiddenGenes.tscn",
	"lesson-drift-detective": "res://Scenes/DriftDetective.tscn",
	"event-bottleneck": "res://Scenes/Bottleneck.tscn",
	"event-founder-effect": "res://Scenes/FounderEffect.tscn",
	"event-natural-disaster": "res://Scenes/NaturalDisaster.tscn",
	"event-one-blob-down": "res://Scenes/UnluckyDeath.tscn",
	"event-habitat-split": "res://Scenes/HabitatSplit.tscn",
	"event-new-color": "res://Scenes/NewColor.tscn",
}

var _page: JavaScriptObject = null
var _open_callback: JavaScriptObject = null   # must stay referenced or JS loses it
var _here := ""                               # the screen the page last heard about
var _waiting_for := ""                        # on its way there, so say nothing yet

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if not OS.has_feature("web"):
		return
	_page = JavaScriptBridge.get_interface("driftsim")
	if _page == null:
		return
	_open_callback = JavaScriptBridge.create_callback(_on_open)
	_page.open = _open_callback
	set_process(true)
	# The game always boots into the main menu; go elsewhere if a link asked to.
	var first := str(_page.target)
	if first != "play":
		_open.call_deferred(first)

func has_landing() -> bool:
	return _page != null

func show_landing() -> void:
	if _page != null:
		_page.showLanding()

func _on_open(args: Array) -> void:
	_open(str(args[0]))

# "learn/1/3" is the fourth topic of the second Learn section.
func _open(address: String) -> void:
	var parts := address.split("/")
	if not SCENES.has(parts[0]):
		parts = PackedStringArray(["play"])
	var tree := get_tree()
	# Back closes whatever is open on top of a lab first.
	var on_top := tree.get_first_node_in_group("lab_overlay")
	if on_top != null and address != _here:
		if on_top.has_method("close"):
			on_top.close()
		else:
			for menu in on_top.get_children():
				if menu.has_signal("closed"):
					menu.emit_signal("closed")
		_page.visit(_here)
		return
	if address == _here:
		return
	_waiting_for = "/".join(parts)
	tree.paused = false
	Engine.time_scale = 1.0
	if tree.current_scene == null or tree.current_scene.scene_file_path != SCENES[parts[0]]:
		tree.change_scene_to_file(SCENES[parts[0]])
		await tree.process_frame
		await tree.process_frame
	if parts[0] == "learn" and tree.current_scene.has_method("open_at"):
		tree.current_scene.open_at(int(parts[1]) if parts.size() > 1 else -1, int(parts[2]) if parts.size() > 2 else 0)

func _address() -> String:
	var now := get_tree().current_scene
	if now == null:
		return ""
	var key = SCENES.find_key(now.scene_file_path)
	if key == null:
		return ""
	return now.address() if now.has_method("address") else str(key)

func _process(_delta: float) -> void:
	var now := _address()
	if now == "" or now == _here:
		return
	if _waiting_for != "" and now != _waiting_for:
		return
	_waiting_for = ""
	_here = now
	_page.visit(now)
