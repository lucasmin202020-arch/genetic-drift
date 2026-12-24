class_name LearnQuiz
extends VBoxContainer

# ===========================================================================
#  LEARN QUIZ
#  The parts of Learn that ask something back. Remembering an answer teaches
#  more than reading it again, so every page about drift ends with one question.
#
#    LearnQuiz.one(ask, picks, right, why)    one question with its answers
#    LearnQuiz.myths(list)                    "True" or "Myth" for each line
#    LearnQuiz.cards(list)                    word cards that turn over
#
#  A wrong pick is never the end: it says to try again, and picking right shows
#  why. Nothing is graded and nothing is sent anywhere.
# ===========================================================================

const GREEN := Color("8fe59a")
const CORAL := Color("ff8f7f")

var _right := 0
var _why := ""
var _buttons: Array = []
var _answer: HBoxContainer
var _mark: TextureRect
var _words: RichTextLabel
signal solved(right: bool)

static func _new(gap: int) -> LearnQuiz:
	var q := LearnQuiz.new()
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.add_theme_constant_override("separation", gap)
	return q

static func _plate(inside: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := Look.glass(20, Color(0.05, 0.19, 0.42, 0.85))
	s.shadow_size = 0
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	p.add_child(inside)
	return p

static func light(b: Button, c: Color) -> void:
	var base: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	base.border_color = c
	base.set_border_width_all(3)
	for slot in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(str(slot), base)
	b.add_theme_color_override("font_disabled_color", Look.WHITE)

# ---------------------------------------------------------------------------
#  ONE QUESTION
# ---------------------------------------------------------------------------
# picks: plain words, or [picture, words]
static func one(ask: String, picks: Array, right: int, why: String) -> Control:
	var q := _new(10)
	q._right = right
	q._why = why
	var head := LabUI.row(14)
	head.add_child(LearnSprite.make("question", 64))
	var col := LabUI.column(0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(Look.label("Check yourself", 16, Look.AMBER, 900))
	col.add_child(LearnKit.rich(ask, 20, Look.WHITE, 800))
	head.add_child(col)
	q.add_child(head)
	var line := LabUI.row(10)
	for k in range(picks.size()):
		line.add_child(q._choice(k, picks[k]))
	q.add_child(line)
	q._add_answer()
	return LearnKit._padded(_plate(q), 6, 2)

func _choice(k: int, pick) -> Button:
	var b := Look.button("", Vector2(0, 58), 17)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 10
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.text = str(pick[1]) if pick is Array else str(pick)
	if pick is Array:
		b.icon = LearnKit.art(str(pick[0]))
		b.add_theme_constant_override("icon_max_width", 34)
	LabUI.boing(b)
	b.pressed.connect(_pick.bind(k))
	_buttons.append(b)
	return b

func _add_answer() -> void:
	_answer = LabUI.row(12)
	_mark = LabUI.picture("check", 34)
	_answer.add_child(_mark)
	_words = LearnKit.rich("", 17, LearnKit.WORDS, 700)
	_answer.add_child(_words)
	_answer.hide()
	add_child(_answer)

func _tell(right: bool, words: String) -> void:
	_mark.texture = LabUI.icon("check" if right else "x")
	_words.text = LearnKit._fill(words, 26).replace("[b]", "[b][color=#ffd27a]").replace("[/b]", "[/color][/b]")
	_answer.show()
	_answer.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_answer, "modulate:a", 1.0, 0.25)

func _pick(k: int) -> void:
	var right := k == _right
	light(_buttons[k], GREEN if right else CORAL)
	if not right and not _is_pair():
		_buttons[k].disabled = true
		_buttons[k].modulate.a = 0.6
		_tell(false, "Not that one. Think it over and try another.")
		return
	for b in _buttons:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	if right:
		_tell(true, "[b]Yes![/b] " + _why)
		FxBits.burst(_buttons[k], _buttons[k].size * 0.5, "spark", Color("ffe58a"), 60.0)
	else:
		_tell(false, "[b]%s[/b] %s" % ["It's true." if _right == 0 else "It's a myth.", _why])
	solved.emit(right)

# ---------------------------------------------------------------------------
#  TRUE OR MYTH
# ---------------------------------------------------------------------------
# list: [statement, is it true, why]. In a new order on every visit, so the
# order can't be learned.
static func myths(list: Array) -> Control:
	var all := _new(12)
	var order := range(list.size())
	order.shuffle()
	var score := Look.label("", 20, Look.AMBER, 900)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var seen := {"done": 0, "first": 0}
	for i in order:
		var it: Array = list[i]
		var q := _new(8)
		q._right = 0 if it[1] else 1
		q._why = it[2]
		var line := LabUI.row(12)
		line.add_child(LearnKit.rich(str(it[0]), 19, Look.WHITE, 800))
		for k in range(2):
			var b := q._choice(k, ["True", "Myth"][k])
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size = Vector2(96, 48)
			line.add_child(b)
		q.add_child(line)
		q._add_answer()
		q.solved.connect(func(first: bool):
			seen["done"] += 1
			seen["first"] += int(first)
			score.text = "You got %d of %d" % [seen["first"], list.size()] if seen["done"] == list.size() else "%d of %d done" % [seen["done"], list.size()])
		all.add_child(_plate(q))
	all.add_child(score)
	return all

# After a wrong pick between two, the other one is given away. So it says why
# right then, and no second try is needed.
func _is_pair() -> bool:
	return _buttons.size() == 2 and _buttons[1].text == "Myth"

# ---------------------------------------------------------------------------
#  WORD CARDS
# ---------------------------------------------------------------------------
# list: [picture, word, meaning]
static func cards(list: Array) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for it in list:
		grid.add_child(WordCard.make(it))
	return grid

class WordCard extends PanelContainer:
	var _front: Control
	var _back: Control
	var _open := false
	var _busy := false

	static func make(it: Array) -> WordCard:
		var c := WordCard.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.custom_minimum_size = Vector2(10, 172)
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		c.focus_mode = Control.FOCUS_ALL
		c._look(false)
		var front := LabUI.column(4)
		front.alignment = BoxContainer.ALIGNMENT_CENTER
		var pic := LearnSprite.make(str(it[0]), 88)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.add_child(pic)
		var word := LearnKit._mid(str(it[1]), 20)
		word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		front.add_child(word)
		var back := LabUI.column(2)
		back.alignment = BoxContainer.ALIGNMENT_CENTER
		back.add_child(LearnKit._mid(str(it[1]), 17, Look.AMBER))
		var rt := LearnKit.rich("[center]%s[/center]" % it[2], 16, LearnKit.WORDS, 700)
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(rt)
		back.hide()
		c.add_child(front)
		c.add_child(back)
		c._front = front
		c._back = back
		for part in [front, back]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return c

	func _look(open: bool) -> void:
		var s := Look.glass(20, Color(0.09, 0.27, 0.54, 0.95) if open else Color(0.05, 0.19, 0.42, 0.85))
		s.shadow_size = 0
		s.set_content_margin_all(12)
		add_theme_stylebox_override("panel", s)

	func _gui_input(e: InputEvent) -> void:
		var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if click or e.is_action_pressed("ui_accept"):
			accept_event()
			turn()

	func turn() -> void:
		if _busy:
			return
		_busy = true
		pivot_offset = size * 0.5
		var tw := create_tween().set_ignore_time_scale(true)
		tw.tween_property(self, "scale:x", 0.02, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_open = not _open
			_front.visible = not _open
			_back.visible = _open
			_look(_open))
		tw.tween_property(self, "scale:x", 1.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _busy = false)
