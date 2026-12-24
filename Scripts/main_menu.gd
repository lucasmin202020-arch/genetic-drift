extends Control

# ===========================================================================
#  MAIN MENU
#  Built entirely in code; the scene is a single Control named "MainMenu".
#
#  MODES   "Choose a mode": three picture cards and one Learn bar.
#  HOME    Title, pitch and Start. Only seen when running from the Godot
#          editor: on driftsim.app the landing page (web/shell.html) is home.
#
#  Colors, fonts, cards and buttons all come from Scripts/look.gd.
# ===========================================================================

const PLAYGROUND_SCENE := "res://Scenes/Sandbox.tscn"
const PRESET_MENU_SCENE := "res://Scenes/PresetMenu.tscn"
const EVENTS_MENU_SCENE := "res://Scenes/EventsMenu.tscn"
const INFO_MENU_SCENE := "res://Scenes/InfoMenu.tscn"

const CARD_SIZE := Vector2(342, 312)

# Coming back from a lesson lands on Modes, not Home. A static var survives
# scene changes within one run.
static var seen_home: bool = false

var home: Control
var modes: Control
var _home_items: Array = []
var _mode_items: Array = []

func _ready() -> void:
	theme = Look.make_theme()
	_fit_to_window()
	get_viewport().size_changed.connect(_fit_to_window)
	Look.add_backdrop(self)
	_build_home()
	_build_modes()
	# On the website the landing page is the home page, so go straight to Modes.
	if seen_home or WebPage.has_landing():
		_show_modes()
	else:
		_show_home()
	seen_home = true

func _fit_to_window() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size

func _go(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("MainMenu: no scene found at '%s'. Right-click the .tscn in the FileSystem dock -> Copy Path, and paste it into the constant at the top of main_menu.gd." % path)
		return
	get_tree().change_scene_to_file(path)

# A full-screen page with one centred column.
func _make_page() -> Array:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col)
	return [page, col]

func _centred(col: VBoxContainer, c: Control) -> void:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(c)

func _gap(col: VBoxContainer, h: int) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(g)

# ---------------------------------------------------------------------------
#  HOME
# ---------------------------------------------------------------------------
func _build_home() -> void:
	var made: Array = _make_page()
	home = made[0]
	var col: VBoxContainer = made[1]
	var title := Look.title("DriftSim", 104)
	_centred(col, title)
	var pitch := Look.label("No color is better. One still takes over.", 22, Look.TEXT, 750)
	_centred(col, pitch)
	_gap(col, 18)
	var start := Look.button("Play the sim", Vector2(220, 60), 22, true)
	start.pressed.connect(_show_modes)
	_centred(col, start)
	_gap(col, 4)
	var learn := Look.button("New to genetic drift? Learn the basics", Vector2(0, 44), 15)
	learn.pressed.connect(func(): _go(INFO_MENU_SCENE))
	_centred(col, learn)
	_home_items = [title, pitch, start, learn]

# ---------------------------------------------------------------------------
#  MODES
# ---------------------------------------------------------------------------
func _build_modes() -> void:
	var made: Array = _make_page()
	modes = made[0]
	var col: VBoxContainer = made[1]

	# Top-left, outside the centred column so it never shifts it.
	var home_btn := Look.button("←  Home", Vector2(126, 44), 16)
	home_btn.position = Vector2(20, 18)
	home_btn.pressed.connect(_on_home_pressed)
	modes.add_child(home_btn)

	var title := Look.title("Choose a mode", 46)
	_centred(col, title)
	var sub := Look.label("New here? Start with Lessons. There are six, and they're short.", 17, Look.TEXT, 650)
	_centred(col, sub)
	_gap(col, 14)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	var cards: Array = [
		Look.picture_card("presets.webp", "Lessons", "Six guided lessons. Predict, run, then read what happened.", "L1 – L6  ·  Start here  →", CARD_SIZE, _go.bind(PRESET_MENU_SCENE)),
		Look.picture_card("events.webp", "Drift Events", "Four experiments. Take a reading, fire the event, compare.", "4 events  ·  Hands-on  →", CARD_SIZE, _go.bind(EVENTS_MENU_SCENE)),
		Look.picture_card("sandbox.webp", "Sandbox", "Your own lab. Paint blobs, drop meteors, build walls, set the rules.", "Free play  ·  Goals  →", CARD_SIZE, _go.bind(PLAYGROUND_SCENE)),
	]
	for c in cards:
		row.add_child(c)
	_gap(col, 14)

	var learn := Look.button("Learn  ·  theory and how-tos  →", Vector2(340, 54), 18)
	learn.pressed.connect(func(): _go(INFO_MENU_SCENE))
	_centred(col, learn)
	_mode_items = [title, sub] + cards + [learn]

# ---------------------------------------------------------------------------
#  SWITCHING PAGES
# ---------------------------------------------------------------------------
func _show_modes() -> void:
	home.visible = false
	modes.visible = true
	Look.play_in(self, _mode_items)

func _show_home() -> void:
	modes.visible = false
	home.visible = true
	Look.play_in(self, _home_items)

func _on_home_pressed() -> void:
	if WebPage.has_landing():
		WebPage.show_landing()
	else:
		_show_home()
