class_name LabAbout
extends CanvasLayer

# ===========================================================================
#  LAB ABOUT
#  The page behind the About button. It stops the lab while it is open and has
#  two halves: "Why it happens" and "How to run it". The Sandbox uses the same
#  sheet for its guide and its goals, with its own pages. Written with the same
#  pieces as the Learn pages, so everything in it can be poked.
#  Close it with the button, with Esc, or by clicking outside.
# ===========================================================================

var _was_paused := false
var _pages: Array = []
var _tabs: Array = []
var _scroll: ScrollContainer
var _holder: VBoxContainer

static func open(host: Node, title: String, why: Array, how: Array) -> void:
	open_pages(host, title, [["Why it happens", "bulb", why], ["How to run it", "magnifier", how]])

# pages: [[name, picture, blocks], ...]. A single page has no buttons.
static func open_pages(host: Node, title: String, pages: Array) -> LabAbout:
	if host.get_tree().get_first_node_in_group("lab_overlay") != null:
		for p in pages:
			for b in p[2]:
				b.free()
		return null
	var a := LabAbout.new()
	a.layer = 90
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	a.add_to_group("lab_overlay")
	a._pages = pages
	host.add_child(a)
	a._build(title)
	a._was_paused = host.get_tree().paused
	host.get_tree().paused = true
	return a

func _build(title: String) -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.03, 0.09, 0.70)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	root.add_child(dim)
	var sheet := PanelContainer.new()
	var s := Look.glass(28, Color(0.03, 0.125, 0.295, 0.975))
	s.content_margin_left = 30
	s.content_margin_right = 20
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	s.shadow_size = 40
	sheet.add_theme_stylebox_override("panel", s)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_bottom = 1.0
	sheet.offset_left = -430
	sheet.offset_right = 430
	sheet.offset_top = 28 if _pages.size() > 1 else 14
	sheet.offset_bottom = -sheet.offset_top
	root.add_child(sheet)
	var col := LabUI.column(12)
	sheet.add_child(col)

	var head := LabUI.row(12)
	var t := Look.title(title, 34)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	head.add_child(LabUI.gap(6, 0))
	for i in range(_pages.size() if _pages.size() > 1 else 0):
		var b := LabUI.icon_button("target", _pages[i][0], "", 17 if _pages.size() < 3 else 16, 46)
		b.icon = load(LearnKit.ART_DIR + str(_pages[i][1]) + ".webp")
		b.pressed.connect(show_page.bind(i))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(b)
		_tabs.append(b)
	head.add_child(LabUI.spring())
	var x := LabUI.icon_button("x", "", "Close and carry on (Esc)", 17, 46)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(close)
	head.add_child(x)
	col.add_child(head)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	LabAbout.style_scroll(_scroll)
	col.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_bottom", 12)
	_scroll.add_child(pad)
	_holder = LabUI.column(0)
	pad.add_child(_holder)
	for p in _pages:
		var page := LabUI.column(16)
		for b in p[2]:
			page.add_child(b)
		_holder.add_child(page)
	show_page(0)
	sheet.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(sheet, "modulate:a", 1.0, 0.18)

func show_page(i: int) -> void:
	for k in range(_holder.get_child_count()):
		_holder.get_child(k).visible = k == i
	for k in range(_tabs.size()):
		for slot in ["normal", "hover"]:
			var st: StyleBoxFlat = _tabs[k].get_theme_stylebox(str(slot)).duplicate()
			st.border_color = Look.AMBER if k == i else Look.EDGE
			st.set_border_width_all(3 if k == i else 1)
			st.bg_color = Color("1c4f94") if k == i else Look.GLASS
			_tabs[k].add_theme_stylebox_override(str(slot), st)
	_scroll.scroll_vertical = 0
	if is_inside_tree():
		Look.play_in(self, _holder.get_child(i).get_children().slice(0, 6))

static func style_scroll(sc: ScrollContainer) -> void:
	var bar := sc.get_v_scroll_bar()
	bar.custom_minimum_size.x = 12
	var groove := LabUI.inset(6)
	groove.content_margin_left = 6
	groove.content_margin_right = 6
	bar.add_theme_stylebox_override("scroll", groove)
	for slot in [["grabber", 0.55], ["grabber_highlight", 0.8], ["grabber_pressed", 1.0]]:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(Look.AMBER, slot[1])
		g.set_corner_radius_all(6)
		bar.add_theme_stylebox_override(slot[0], g)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	get_tree().paused = _was_paused
	queue_free()
