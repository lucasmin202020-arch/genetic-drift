class_name CardListMenu
extends Control

# ===========================================================================
#  CARD LIST MENU
#  The page behind Lessons and Drift Events: a title and a grid of picture
#  cards. preset_menu.gd and events_menu.gd extend this and only supply words,
#  pictures and scenes.
#
#  Each entry in _entries() is a Dictionary:
#    "title"     name on the card
#    "question"  the question it answers
#    "art"       picture in res://Graphics/Menu/
#    "scene"     scene to open, or "" for a greyed-out "Coming soon" card
# ===========================================================================

const MENU_SCENE := "res://Scenes/MainMenu.tscn"
const ART_SIZE := Vector2(176, 110)
const ART_SIZE_ROOMY := Vector2(232, 145)     # used when there are only a few cards

# --- supplied by the two menus ---
func _title() -> String: return ""
func _subtitle() -> String: return ""
func _tag(_number: int) -> String: return ""
func _entries() -> Array: return []
func _in_order() -> bool: return false          # true: the first card that isn't done says "Up next"

func _next_up() -> int:
	if not _in_order() or Course.done_in(_entries()) == 0:
		return 0
	for i in range(_entries().size()):
		if not Seen.is_done(_entries()[i]["scene"]):
			return i + 1
	return 0

func _ready() -> void:
	theme = Look.make_theme()
	_fit_to_window()
	get_viewport().size_changed.connect(_fit_to_window)
	Look.add_backdrop(self)
	_build_ui()

func _fit_to_window() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + str(side), 36)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 22)
	col.add_child(header)
	var back := Look.button("←  Modes", Vector2(132, 44), 16)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	header.add_child(back)
	header.add_child(Look.title(_title(), 44))
	_add_progress(header)

	var sub := Look.label(_subtitle(), 17, Look.TEXT, 600)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	# room for the cards to grow and glow without being cut off
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + str(side), 12)
	scroll.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 15)
	pad.add_child(grid)

	var cards: Array = []
	var entries: Array = _entries()
	for i in range(entries.size()):
		var card := _make_card(entries[i], i + 1)
		grid.add_child(card)
		cards.append(card)
	Look.play_in(self, cards)

# How far you are, and a few questions about what you have done so far.
func _add_progress(header: HBoxContainer) -> void:
	var list: Array = _entries().filter(func(e): return e["scene"] != "")
	var n := Course.done_in(list)
	header.add_child(LabUI.spring())
	var line := VBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", -2)
	var words := Look.label("All %d done!" % n if n == list.size() else "%d of %d done" % [n, list.size()], 15, Look.AMBER if n > 0 else Look.TEXT, 850)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(words)
	line.add_child(ProgressDots.make(list, _in_order()))
	header.add_child(line)
	if Course.asked().size() >= Course.REVIEW_FROM:
		var b := LabUI.icon_button("target", "Quick review", "A few questions about the lessons and events you have done", 16, 44)
		b.icon = LearnKit.art("question")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): LabCheck.review(self, Course.pick_review()))
		header.add_child(b)

func _make_card(data: Dictionary, number: int) -> Button:
	var scene_path: String = data["scene"]
	var roomy: bool = _entries().size() <= 4      # bigger cards, so the page never looks empty
	var art_size: Vector2 = ART_SIZE_ROOMY if roomy else ART_SIZE
	var card := Look.make_card(Vector2(0, art_size.y + (76.0 if roomy else 38.0)), _launch.bind(scene_path))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS     # keep the wheel scrolling the list
	if scene_path == "":
		card.disabled = true

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var art := Look.picture(str(data["art"]), art_size)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)

	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)

	var tag := _tag(number) if scene_path != "" else "Coming soon"
	if scene_path != "" and Seen.is_done(scene_path):
		tag += "  ·  Done"
		Look.badge(card, true)
	elif _next_up() == number:
		tag += "  ·  Up next"
	words.add_child(Look.label(tag, 15 if roomy else 14, Look.AMBER, 850))

	var heading := Look.label(str(data["title"]), 24 if roomy else 20, Look.WHITE, 850)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_constant_override("line_spacing", -3)
	words.add_child(heading)
	var question := Look.label(str(data["question"]), 17 if roomy else 16, Look.TEXT, 600)
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(question)
	return card

# Loud about failures: a bad path or a scene with a script error would
# otherwise just look like "the button does nothing".
func _launch(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("%s: no scene found at '%s'. Right-click the .tscn in the FileSystem dock -> Copy Path, and paste it into the list at the top of this menu's script." % [_title(), scene_path])
		return
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("%s: failed to load '%s' (error %d). The scene exists but couldn't be opened, usually because of a script error inside it." % [_title(), scene_path, err])
