extends Control

# ===========================================================================
#  INFO MENU
#  A standalone scene. Two levels:
#    HUB   — three big cards (what drift is, how the lab works, lesson guides)
#    PAGE  — sidebar of entries on the left, scrolling content on the right,
#            with Prev / Next at the bottom of every entry.
#
#  SETUP (once):
#    1. Scene -> New Scene -> "User Interface" (a Control root).
#    2. Rename the root to InfoMenu, attach this script.
#    3. Save as res://Scenes/InfoMenu.tscn
#    4. main_menu.gd's Info button now navigates here (INFO_MENU_SCENE).
#
#  WHERE THINGS ARE
#    learn_content.gd   every word on every page
#    learn_kit.gd       the pieces pages are built from (charts, chats, ...)
#    Graphics/Learn/    the Blender pictures
#
#  OVERLAY MODE (v2)
#    A running scenario can open this same scene ON TOP of itself, without
#    leaving the run. The scenario instantiates InfoMenu.tscn, sets
#    overlay_mode = true BEFORE adding it to the tree, connects the `closed`
#    signal, and pauses the tree. In overlay mode every "back to main menu"
#    button becomes "Close" and emits `closed` instead of changing scene.
#    See DriftPreset._on_info_pressed() in coin_flip.gd.
# ===========================================================================

signal closed

# Set by the host BEFORE add_child(). When true, exits emit `closed` instead
# of changing scene, and Esc closes the overlay.
var overlay_mode: bool = false

const MENU_SCENE := "res://Scenes/MainMenu.tscn"

const SIDEBAR_W := 246.0
const COL_PANEL := Color(0.025, 0.115, 0.28, 0.95)
const COL_PANEL_DARK := Color(0.015, 0.075, 0.19, 0.95)

var hub: Control
var page: Control
var page_title: Label
var sidebar_box: VBoxContainer
var content_box: VBoxContainer
var content_scroll: ScrollContainer

var current_section: int = -1
var current_entry: int = -1
var sidebar_buttons: Array = []
var _open_for := 0.0             # seconds this page has been open

var hub_cards: Array = []
var hub_title: Label
var hub_sub: Label

# ---------------------------------------------------------------------------
#  SECTION TABLE
# ---------------------------------------------------------------------------
var SECTIONS: Array = []      # filled from learn_content.gd

# ---------------------------------------------------------------------------
#  LIFECYCLE
# ---------------------------------------------------------------------------
func _ready():
	theme = Look.make_theme()
	_fit_to_window()
	get_viewport().size_changed.connect(_fit_to_window)
	SECTIONS = LearnContent.sections()
	Look.add_backdrop(self)
	_build_hub()
	_build_page()
	_show_hub()

# The browser's back and forward arrows use these two (see web_page.gd).
func address() -> String:
	return "learn" if hub.visible else "learn/%d/%d" % [current_section, maxi(current_entry, 0)]

func open_at(section: int, entry: int) -> void:
	if section < 0 or section >= SECTIONS.size():
		_show_hub()
		return
	_open_section(section)
	_select_entry(clampi(entry, 0, SECTIONS[section]["entries"].size() - 1))

# The guide of one lab, by its name: "Gene Flow" finds "5  Gene Flow".
func open_guide(lab_name: String) -> void:
	for i in range(SECTIONS.size()):
		var entries: Array = SECTIONS[i]["entries"]
		for k in range(entries.size()):
			if str(entries[k]["group"]) != "" and str(entries[k]["title"]).ends_with(lab_name):
				open_at(i, k)
				return

func _fit_to_window():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size

func _go(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("InfoMenu: no scene found at '%s'." % path)
		return
	get_tree().change_scene_to_file(path)

# Every "leave the Info menu" button routes through here, so overlay mode
# only has to be handled once.
func _leave() -> void:
	if overlay_mode:
		closed.emit()
	else:
		_go(MENU_SCENE)

func _exit_button_text(default_text: String) -> String:
	return "Close  (Esc)" if overlay_mode else default_text

func _input(event: InputEvent) -> void:
	if not overlay_mode:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_leave()

# ---------------------------------------------------------------------------
#  HUB
# ---------------------------------------------------------------------------
func _build_hub() -> void:
	hub = Control.new()
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(hub)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hub.add_child(center)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)

	hub_title = Look.title("Learn", 46)
	hub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hub_title)

	hub_sub = Look.label("Curious about something? Pick a place to start.", 17, Look.TEXT, 650)
	hub_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hub_sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	col.add_child(gap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)

	for i in range(SECTIONS.size()):
		row.add_child(_make_hub_card(i))

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap2)

	var back := _make_button(_exit_button_text("←  Back to modes"), Vector2(220, 46), 17)
	var back_wrap := CenterContainer.new()
	back_wrap.add_child(back)
	col.add_child(back_wrap)
	back.pressed.connect(_leave)

func _make_hub_card(index: int) -> Button:
	var sec: Dictionary = SECTIONS[index]
	var card := Look.picture_card(str(sec["art"]), str(sec["title"]), str(sec["blurb"]),
		"", Vector2(342, 318), _open_section.bind(index))
	hub_cards.append(card)
	return card

# "4 of 11 read" under every card, and a tick once it's all of them.
func _refresh_hub() -> void:
	for i in range(hub_cards.size()):
		var entries: Array = SECTIONS[i]["entries"]
		var n := entries.filter(func(e): return Seen.is_read(str(e["title"]))).size()
		var foot: Label = hub_cards[i].get_meta("footer")
		foot.text = "%d topics  ·  Open  →" % entries.size() if n == 0 else ("All %d read  ·  Open  →" % n if n == entries.size() else "%d of %d read  ·  Open  →" % [n, entries.size()])
		Look.badge(hub_cards[i], n == entries.size())

# ---------------------------------------------------------------------------
#  PAGE (sidebar + content)
# ---------------------------------------------------------------------------
func _build_page() -> void:
	page = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)

	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 14)
	outer.add_theme_constant_override("margin_bottom", 14)
	page.add_child(outer)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	outer.add_child(col)

	# Header row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	col.add_child(header)

	var back := _make_button("←  Sections", Vector2(150, 40), 15)
	back.pressed.connect(_show_hub)
	header.add_child(back)

	page_title = Label.new()
	page_title.add_theme_font_override("font", Look.title_font())
	page_title.add_theme_font_size_override("font_size", 28)
	page_title.add_theme_color_override("font_color", Look.TEXT)
	page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(page_title)

	var menu := _make_button(_exit_button_text("Exit to modes"), Vector2(150, 40), 15)
	menu.pressed.connect(_leave)
	header.add_child(menu)

	# Body row
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)

	# Sidebar
	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(SIDEBAR_W, 0)
	side_panel.add_theme_stylebox_override("panel", _panel_style(COL_PANEL_DARK))
	body.add_child(side_panel)

	var side_scroll := ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)

	sidebar_box = VBoxContainer.new()
	sidebar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar_box.add_theme_constant_override("separation", 4)
	side_scroll.add_child(sidebar_box)

	# Content
	var content_panel := PanelContainer.new()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override("panel", _panel_style(COL_PANEL))
	body.add_child(content_panel)

	content_scroll = ScrollContainer.new()
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_panel.add_child(content_scroll)

	var content_pad := MarginContainer.new()
	content_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_pad.add_theme_constant_override("margin_left", 34)
	content_pad.add_theme_constant_override("margin_right", 34)
	content_pad.add_theme_constant_override("margin_top", 18)
	content_pad.add_theme_constant_override("margin_bottom", 18)
	content_scroll.add_child(content_pad)

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 22)
	content_pad.add_child(content_box)

func _panel_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(14)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

# ---------------------------------------------------------------------------
#  NAVIGATION
# ---------------------------------------------------------------------------
func _show_hub() -> void:
	_refresh_hub()
	hub.visible = true
	page.visible = false
	Look.play_in(self, [hub_title, hub_sub] + hub_cards)

func _open_section(index: int) -> void:
	current_section = index
	var sec: Dictionary = SECTIONS[index]
	page_title.text = str(sec["title"])
	_build_sidebar(sec)
	hub.visible = false
	page.visible = true
	page.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(page, "modulate:a", 1.0, 0.25)
	_select_entry(0)

func _build_sidebar(sec: Dictionary) -> void:
	for child in sidebar_box.get_children():
		child.queue_free()
	sidebar_buttons.clear()

	var entries: Array = sec["entries"]
	var last_group: String = "\u0001"
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var group: String = str(e["group"])
		if group != last_group:
			last_group = group
			if group != "":
				var g := Label.new()
				g.text = group
				g.add_theme_font_size_override("font_size", 14)
				g.add_theme_font_override("font", Look.font(900))
				g.add_theme_color_override("font_color", Look.AMBER)
				var gm := MarginContainer.new()
				gm.add_theme_constant_override("margin_top", 10 if i > 0 else 2)
				gm.add_theme_constant_override("margin_left", 10)
				gm.add_theme_constant_override("margin_bottom", 2)
				gm.add_child(g)
				sidebar_box.add_child(gm)
		var b := Button.new()
		b.text = str(e["title"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_override("font", Look.font(750))
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_select_entry.bind(i))
		b.mouse_entered.connect(_side_nudge.bind(b, true))
		b.mouse_exited.connect(_side_nudge.bind(b, false))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_constant_override("icon_max_width", 20)
		sidebar_box.add_child(b)
		sidebar_buttons.append(b)
		_show_tick(i, str(e["title"]))
	_refresh_sidebar_styles()

func _show_tick(i: int, title: String) -> void:
	var b: Button = sidebar_buttons[i]
	b.icon = LabUI.icon("check") if Seen.is_read(title) else null
	b.tooltip_text = "Read" if b.icon else ""

# A page counts as read once its end has been on the screen, or when the reader
# moves on with the button at the bottom.
func _process(_delta: float) -> void:
	if not page.visible or current_entry < 0:
		return
	_open_for += _delta / maxf(Engine.time_scale, 0.01)
	var bar := content_scroll.get_v_scroll_bar()
	if _open_for > 1.5 and bar.value + bar.page >= bar.max_value - 90.0:
		_mark_read()

func _mark_read() -> void:
	var title := str(SECTIONS[current_section]["entries"][current_entry]["title"])
	if not Seen.is_read(title):
		Seen.read(title)
		_show_tick(current_entry, title)
		FxBits.burst(sidebar_buttons[current_entry], sidebar_buttons[current_entry].size * Vector2(0.92, 0.5), "spark", Color("8fe59a"), 30.0)

func _side_nudge(b: Button, on: bool) -> void:
	b.pivot_offset = Vector2(0.0, b.size.y * 0.5)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "position:x", 6.0 if on else 0.0, 0.14)

func _refresh_sidebar_styles() -> void:
	for i in range(sidebar_buttons.size()):
		var b: Button = sidebar_buttons[i]
		var selected: bool = (i == current_entry)
		var bg: Color = Color(0.10, 0.29, 0.56) if selected else Color(0, 0, 0, 0)
		var hover: Color = Color(0.10, 0.29, 0.56) if selected else Color(0.06, 0.19, 0.40)
		b.add_theme_stylebox_override("normal", _side_style(bg))
		b.add_theme_stylebox_override("hover", _side_style(hover))
		b.add_theme_stylebox_override("pressed", _side_style(bg))
		b.add_theme_stylebox_override("focus", _side_style(bg))
		var fc: Color = Look.TEXT if selected else LearnKit.SOFT
		b.add_theme_color_override("font_color", fc)
		b.add_theme_color_override("font_hover_color", Look.TEXT)
		b.add_theme_color_override("font_pressed_color", fc)
		b.add_theme_color_override("font_focus_color", fc)

func _side_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(8)
	s.content_margin_left = 12
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _select_entry(index: int) -> void:
	var sec: Dictionary = SECTIONS[current_section]
	var entries: Array = sec["entries"]
	index = clamp(index, 0, entries.size() - 1)
	current_entry = index
	_open_for = 0.0
	_refresh_sidebar_styles()

	for child in content_box.get_children():
		child.queue_free()

	var e: Dictionary = entries[index]
	var maker: Callable = e["page"]
	for piece in maker.call():
		content_box.add_child(piece)

	if str(e["lab"]) != "" and not overlay_mode:
		content_box.add_child(_lab_button(str(e["lab"]), str(e["group"]) != ""))
	_add_prev_next(entries, index)
	content_scroll.scroll_vertical = 0
	# stagger the blocks in
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i: int = 0
	for child in content_box.get_children():
		var ctl: Control = child
		if ctl.is_queued_for_deletion():
			continue
		ctl.modulate.a = 0.0
		tw.tween_property(ctl, "modulate:a", 1.0, 0.28).set_delay(0.035 * float(i))
		i += 1

# Reading is only half of it: every page leads to the lab that shows it.
func _lab_button(scene: String, is_guide: bool) -> Control:
	var words := "Open the Sandbox"
	for part in [[Course.lessons(), "Lesson %d"], [Course.events(), ""]]:
		for i in range(part[0].size()):
			if part[0][i]["scene"] == scene:
				words = str(part[0][i]["title"])
				if part[1] != "" and not is_guide:
					words = (part[1] % (i + 1)) + ", " + words
				words = ("Open %s" if is_guide else "See it happen: %s") % words
	var b := LabUI.icon_button("play", words, "", 18, 52)
	b.pressed.connect(func():
		_mark_read()
		_go(scene))
	var mid := CenterContainer.new()
	mid.add_child(b)
	return mid

func _add_prev_next(entries: Array, index: int) -> void:
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 12)
	content_box.add_child(sep)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	content_box.add_child(row)

	if index > 0:
		var prev_e: Dictionary = entries[index - 1]
		var pb := _make_button("←  " + str(prev_e["title"]), Vector2(0, 46), 17)
		pb.pressed.connect(_select_entry.bind(index - 1))
		row.add_child(pb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	if index < entries.size() - 1:
		var next_e: Dictionary = entries[index + 1]
		var nb := _make_button(str(next_e["title"]) + "  →", Vector2(0, 46), 17, true)
		nb.pressed.connect(func():
			_mark_read()
			_select_entry(index + 1))
		row.add_child(nb)
	else:
		var hb := _make_button("Back to sections  →", Vector2(0, 46), 17, true)
		hb.pressed.connect(func():
			_mark_read()
			_show_hub())
		row.add_child(hb)

# ---------------------------------------------------------------------------
#  BUTTONS (same look as the rest of the lab)
# ---------------------------------------------------------------------------
func _make_button(text: String, min_size: Vector2, font_size: int, main: bool = false) -> Button:
	return Look.button(text, min_size, font_size, main)
