class_name SandSetup
extends PanelContainer

# ===========================================================================
#  SAND SETUP
#  The "build your world" card. It sits where the panel will be, so the dish
#  stays in view: every choice shows up in the dish right away.
# ===========================================================================

const MIXES := ["Even", "Random", "One rare", "Off"]
const HELP := ["same number of each", "every blob is a surprise", "one blob is the odd one out", "everybody is the same"]

var box                              # the Sandbox
var _parts: Dictionary = {}              # what a tour can light up

func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -LabPanel.WIDTH - 12.0
	offset_right = -12.0
	offset_top = 12.0
	offset_bottom = -12.0
	var s := Look.glass(20, Color(0.028, 0.115, 0.275, 0.95))
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 11
	s.content_margin_bottom = 14
	add_theme_stylebox_override("panel", s)
	var col := LabUI.column(8)
	add_child(col)

	var top := LabUI.row(5)
	for it in [["back", "Modes", "Back to Modes", box.leave], ["", "Guide", "How everything in the Sandbox works", box.open_about], ["book", "Learn", "Open Learn", box.open_learn]]:
		var b := LabUI.icon_button(it[0] if it[0] != "" else "book", it[1], it[2], 14)
		if it[0] == "":
			b.icon = LearnKit.art("question")
		b.pressed.connect(it[3])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(b)
		_parts[it[1].to_lower()] = b
	col.add_child(top)

	col.add_child(LabUI.spring())
	var title := Look.title("Build your world", 28)
	col.add_child(title)
	var sight := Sight.switch(func(): box.get_tree().reload_current_scene(), 34.0)
	col.add_child(sight)

	var line := LabUI.row(8)
	line.add_child(_step("1", "How many blobs?"))
	line.add_child(LabUI.spring())
	var now := LabUI.heading(str(box.start_count), 24)
	now.add_theme_color_override("font_color", Look.AMBER)
	line.add_child(now)
	col.add_child(line)
	var slider := LabSlider.make(2, 40, box.start_count, 1.0, "blob-g1")
	slider.changed.connect(func(v: float):
		box.start_count = int(v)
		now.text = str(int(v))
		box.remix())
	col.add_child(slider)
	_parts["count"] = [line, slider]
	_parts["mix"] = []

	col.add_child(_step("2", "How are they mixed?"))
	for t in range(3):
		var words := LabUI.row(6)
		words.add_child(Look.label(box.TRAITS[t], 15, Look.WHITE, 900))
		var help := Look.label(HELP[box.mixes[t]], 14, Look.DIM, 700)
		help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		words.add_child(help)
		var both := LabUI.column(3)
		both.add_child(words)
		both.add_child(SandPanel.picks(MIXES.map(func(m): return ["", m, ""]), box.mixes[t], func(i):
			box.mixes[t] = i
			help.text = HELP[i]
			box.remix(), 36, 13))
		col.add_child(both)
		_parts["mix"].append(both)
	var again := LabUI.icon_button("again", "Shuffle", "Same choices, different blobs", 14, 36)
	again.pressed.connect(box.remix)
	col.add_child(again)

	col.add_child(LabUI.spring())
	var go := Look.button("Create world", Vector2(0, 58), 23, true)
	go.add_theme_font_override("font", Look.title_font())
	go.pressed.connect(box.create_world)
	LabUI.boing(go)
	col.add_child(go)
	_parts["go"] = go
	if not box._stash.is_empty():
		var back := LabUI.icon_button("back", "Back to my world", "Forget this and carry on where you were", 15, 40)
		back.pressed.connect(box.back_to_world)
		col.add_child(back)
	go.grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(self, "modulate:a", 1.0, 0.3)

func part(what: String):
	return _parts.get(what)

static func _step(number: String, words: String) -> Control:
	var r := LabUI.row(8)
	r.size_flags_horizontal = Control.SIZE_FILL
	var n := Label.new()
	n.text = number
	n.custom_minimum_size = Vector2(26, 26)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_theme_font_override("font", Look.title_font())
	n.add_theme_font_size_override("font_size", 16)
	n.add_theme_color_override("font_color", Look.INK)
	var s := StyleBoxFlat.new()
	s.bg_color = Look.AMBER_FILL
	s.set_corner_radius_all(13)
	n.add_theme_stylebox_override("normal", s)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(n)
	r.add_child(LabUI.heading(words, 18))
	return r
