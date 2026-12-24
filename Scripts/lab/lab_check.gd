class_name LabCheck
extends CanvasLayer

# ===========================================================================
#  LAB CHECK
#  One quick question between two labs. It asks about a new situation, so the
#  answer has to be worked out and can't be read off the results page. Wrong
#  picks can be tried again, and it can always be skipped.
#
#  review() asks several in a row, for the "Quick review" button in the menus.
#
#  A lab writes its question in _check():
#    {"ask": words, "picks": [[picture or "", words], ...], "right": 1, "why": words}
# ===========================================================================

var ask: Dictionary
var go_words := ""                   # "Next: Gene Flow"
var go: Callable
var _buttons: Array = []
var _why: RichTextLabel
var _mark: TextureRect
var _row: HBoxContainer
var _on: Button
var _star: LearnSprite
var head_words := "One quick question"
var back_words := "Back"
var first_try := false
var _missed := false
signal answered(right: bool)       # after the first pick

static func open(host: Node, question: Dictionary, words: String, then: Callable) -> LabCheck:
	var c := LabCheck.new()
	c.ask = question
	c.go_words = words
	c.go = then
	c.layer = 40
	c.add_to_group("lab_overlay")
	host.add_child(c)
	return c

static func review(host: Node, list: Array, at: int = 0, good: int = 0) -> void:
	if at >= list.size():
		_done(host, list.size(), good)
		return
	var c := LabCheck.new()
	c.ask = list[at]
	c.head_words = "Question %d of %d" % [at + 1, list.size()]
	c.back_words = "Stop"
	c.go_words = "Next question" if at < list.size() - 1 else "Finish"
	c.go = func():
		c.queue_free()
		review(host, list, at + 1, good + int(c.first_try))
	c.answered.connect(func(right: bool): Course.answered(list[at]["key"], right))
	c.layer = 40
	c.add_to_group("lab_overlay")
	host.add_child(c)

static func _done(host: Node, all: int, good: int) -> void:
	var c := LabCheck.new()
	c.head_words = "%d of %d on the first try" % [good, all]
	c.ask = {"ask": ["Good practice! The ones you missed will come up first next time.", "All of them! Come back in a few days and see how much has stuck."][int(good == all)], "picks": [], "right": -1, "why": ""}
	c.back_words = "Close"
	c.layer = 40
	c.add_to_group("lab_overlay")
	host.add_child(c)

func _ready() -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.03, 0.09, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(middle)
	var sheet := PanelContainer.new()
	var s := Look.glass(28, Color(0.03, 0.125, 0.295, 0.985))
	s.content_margin_left = 36
	s.content_margin_right = 36
	s.content_margin_top = 22
	s.content_margin_bottom = 24
	sheet.add_theme_stylebox_override("panel", s)
	sheet.custom_minimum_size = Vector2(760, 0)
	middle.add_child(sheet)
	var page := LabUI.column(14)
	sheet.add_child(page)

	var head := LabUI.row(16)
	_star = LearnSprite.make("question", 92)
	head.add_child(_star)
	var words := LabUI.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Look.title(head_words, 34))
	words.add_child(LabUI.wrapped(str(ask["ask"]), 20, Look.WHITE, 800))
	head.add_child(words)
	page.add_child(head)

	for k in range(ask["picks"].size()):
		var p: Array = ask["picks"][k]
		var b := Look.button(str(p[1]), Vector2(0, 54), 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if str(p[0]) != "":
			b.icon = LearnKit.art(str(p[0]))
			b.add_theme_constant_override("icon_max_width", 38)
			b.add_theme_constant_override("h_separation", 10)
		b.pressed.connect(_pick.bind(k))
		LabUI.boing(b)
		page.add_child(b)
		_buttons.append(b)

	# the answer's place is kept free, so nothing jumps when it appears
	_row = LabUI.row(12)
	_row.custom_minimum_size.y = 74
	_mark = LabUI.picture("check", 40)
	_row.add_child(_mark)
	_why = LearnKit.rich("", 18, Look.TEXT, 700)
	_row.add_child(_why)
	_row.modulate.a = 0.0
	if not ask["picks"].is_empty():
		page.add_child(_row)

	var foot := LabUI.row(12)
	var back := LabUI.icon_button("back", back_words, "", 17, 52)
	back.pressed.connect(close)
	foot.add_child(back)
	foot.add_child(LabUI.spring())
	_on = Look.button("Skip", Vector2(130, 52), 18)
	_on.pressed.connect(func(): go.call())
	if go.is_valid():
		foot.add_child(_on)
	else:
		_star.show_picture("trophy")
	page.add_child(foot)
	Look.play_in(self, [head] + _buttons + [foot])

func _pick(k: int) -> void:
	var right: bool = k == int(ask["right"])
	if not _missed:
		answered.emit(right)
		first_try = right
	_missed = true
	_mark.texture = LabUI.icon("check" if right else "x")
	_why.text = LearnKit._fill(("[b]Yes![/b] " + str(ask["why"])) if right else "Not that one. Think about it once more and try another.", 26).replace("[b]", "[b][color=#ffd27a]").replace("[/b]", "[/color][/b]")
	_row.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_row, "modulate:a", 1.0, 0.25)
	_light(_buttons[k], Color("8fe59a") if right else Color("ff8f7f"))
	if not right:
		_buttons[k].disabled = true
		_buttons[k].modulate.a = 0.6
		return
	for b in _buttons:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	_star.show_picture("trophy")
	_star.poke()
	_star.perform()
	# the grey "Skip" turns into the way on
	var next := Look.button(go_words, Vector2(200, 52), 19, true)
	next.pressed.connect(func(): go.call())
	LabUI.boing(next)
	_on.get_parent().add_child(next)
	_on.queue_free()
	next.grab_focus.call_deferred()

func _light(b: Button, c: Color) -> void:
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var st: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
		st.border_color = c
		st.set_border_width_all(3)
		b.add_theme_stylebox_override(str(slot), st)
	b.add_theme_color_override("font_disabled_color", Look.WHITE)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	queue_free()
