class_name LabStart
extends CanvasLayer

# ===========================================================================
#  LAB START
#  The screen before a run: a title that pops, what is in the dish, and three
#  guesses to make first. Guessing is optional, but the ending screen tells you
#  how your guesses turned out.
# ===========================================================================

var lab: DriftLab
var _chips: Array = []           # per question: the buttons

# As big as fits on one line.
static func _title_size(words: String) -> int:
	for s in [60, 56, 52, 48]:
		if Look.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x < 392.0:
			return s
	return 46

static func make(owner_lab: DriftLab) -> LabStart:
	var s := LabStart.new()
	s.lab = owner_lab
	s.layer = 20
	return s

func _ready() -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Look.add_backdrop(root)

	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [["left", 34], ["right", 34], ["top", 20], ["bottom", 22]]:
		frame.add_theme_constant_override("margin_" + str(side[0]), side[1])
	root.add_child(frame)
	var page := LabUI.column(12)
	frame.add_child(page)

	# --- top row: the way out, and the two doors to more reading ---
	var top := LabUI.row(10)
	var out := LabUI.icon_button("back", lab._exit_name(), "Back to %s" % lab._exit_name(), 17, 44)
	out.pressed.connect(lab.leave)
	top.add_child(out)
	if Seen.is_done(lab.scene_file_path):
		top.add_child(LabUI.picture("check", 30))
		var again := Look.label("Done before", 16, Color("a9efb2"), 850)
		again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(again)
	top.add_child(LabUI.spring())
	top.add_child(Sight.switch(func(): lab.get_tree().reload_current_scene()))
	var why := LabUI.icon_button("target", "About", "The whole story, and how to run it", 17, 44)
	why.icon = LearnKit.art("question")
	why.pressed.connect(lab.open_about)
	top.add_child(why)
	var study := LabUI.icon_button("book", "Learn", "Open Learn", 17, 44)
	study.pressed.connect(lab.open_learn)
	top.add_child(study)
	page.add_child(top)

	var halves := LabUI.row(26)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(halves)

	# --- left: the idea ---
	var left := LabUI.column(12)
	left.size_flags_stretch_ratio = 1.22
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_child(left)
	var head := LabUI.row(14)
	var words := LabUI.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Look.title(lab._title(), _title_size(lab._title()))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_constant_override("line_spacing", -12)
	words.add_child(title)
	words.add_child(LabUI.wrapped(lab._question(), 22, Look.AMBER, 850))
	head.add_child(words)
	var hero := LearnSprite.make(lab._start_picture(), 168)
	head.add_child(hero)
	left.add_child(head)
	for block in lab._start_page():
		left.add_child(block)

	# --- right: guess first ---
	var card := PanelContainer.new()
	var s := Look.glass(24, Color(0.028, 0.115, 0.275, 0.90))
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 18
	s.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", s)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	halves.add_child(card)
	var col := LabUI.column(13)
	card.add_child(col)
	col.add_child(LabUI.heading("Guess first", 28))
	var asks := lab._guesses()
	for i in range(asks.size()):
		col.add_child(_ask(i, asks[i]))
	var go := Look.button("Start the lab", Vector2(0, 60), 24, true)
	go.add_theme_font_override("font", Look.title_font())
	go.pressed.connect(lab.begin)
	LabUI.boing(go)
	col.add_child(LabUI.gap(0, 0))
	col.add_child(go)
	go.grab_focus.call_deferred()

	Look.play_in(self, [head] + left.get_children().slice(1) + [card])
	hero.poke.call_deferred()

func _ask(i: int, ask: Dictionary) -> Control:
	var col := LabUI.column(6)
	col.add_child(LabUI.wrapped(str(ask["ask"]), 17, Look.WHITE, 800))
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 8)
	line.add_theme_constant_override("v_separation", 8)
	var buttons: Array = []
	for k in range(ask["picks"].size()):
		var p: Array = ask["picks"][k]
		var b := Look.button(str(p[1]), Vector2(0, 44), 16)
		if str(p[0]) != "":
			b.icon = LearnKit.art(str(p[0]))
			b.add_theme_constant_override("icon_max_width", 34)
			b.add_theme_constant_override("h_separation", 4)
		b.toggle_mode = true
		for slot in ["normal", "hover", "pressed"]:
			var st: StyleBoxFlat = b.get_theme_stylebox(str(slot)).duplicate()
			st.content_margin_left = 9 if str(p[0]) != "" else 15
			st.content_margin_right = 14
			st.content_margin_top = 4
			st.content_margin_bottom = 4
			st.shadow_size = 3
			if slot == "pressed":
				st.bg_color = Color("1c4f94")
				st.border_color = Look.AMBER
				st.set_border_width_all(3)
			b.add_theme_stylebox_override(str(slot), st)
		b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
		LabUI.boing(b)
		b.pressed.connect(_choose.bind(i, k))
		buttons.append(b)
		line.add_child(b)
		b.set_pressed_no_signal(lab.picks[i] == k)
	_chips.append(buttons)
	col.add_child(line)
	return col

func _choose(i: int, k: int) -> void:
	lab.picks[i] = -1 if lab.picks[i] == k else k
	for j in range(_chips[i].size()):
		_chips[i][j].set_pressed_no_signal(lab.picks[i] == j)
