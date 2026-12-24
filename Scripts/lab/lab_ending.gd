class_name LabEnding
extends CanvasLayer

# ===========================================================================
#  LAB ENDING
#  What a run ended with. The title is the result itself. Under it: start and
#  end side by side, little facts from this very run, how the guesses went, and
#  the one line to take away. Then on to the next lab, with one quick question
#  on the way (lab_check.gd).
#
#  A run with a lot to say makes a tall page, so the page gets tighter, and in
#  the end a little smaller, until it fits the window.
# ===========================================================================

var lab: DriftLab
var outcome: Dictionary
var fresh := true                 # false when the same page is only shown again
var _sheet: PanelContainer
var _page: VBoxContainer
var _title: Label
var _star: LearnSprite
var _tight := 0

static func make(owner_lab: DriftLab, result: Dictionary, is_new: bool = true) -> LabEnding:
	var e := LabEnding.new()
	e.fresh = is_new
	e.lab = owner_lab
	e.outcome = result
	e.layer = 20
	return e

func _ready() -> void:
	var root := Control.new()
	root.theme = Look.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.03, 0.09, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	root.add_child(MenuBubbles.new())

	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(middle)
	var sheet := PanelContainer.new()
	var s := Look.glass(28, Color(0.03, 0.125, 0.295, 0.965))
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 14
	s.content_margin_bottom = 20
	s.shadow_size = 40
	sheet.add_theme_stylebox_override("panel", s)
	sheet.custom_minimum_size = Vector2(1010, 0)
	middle.add_child(sheet)
	var page := LabUI.column(11)
	sheet.add_child(page)

	# --- the result ---
	var head := LabUI.row(16)
	var star := LearnSprite.make(str(outcome["picture"]), 100)
	head.add_child(star)
	var title := Look.title(str(outcome["title"]), 46)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_theme_constant_override("line_spacing", -10)
	head.add_child(title)
	page.add_child(head)
	_sheet = sheet
	_page = page
	_title = title
	_star = star

	var halves := LabUI.row(34)
	page.add_child(halves)
	var left := LabUI.column(12)
	left.size_flags_stretch_ratio = 1.12
	halves.add_child(left)
	for b in outcome["blocks"]:
		left.add_child(b)
	var right := LabUI.column(12)
	halves.add_child(right)
	right.add_child(LearnKit.rich(str(outcome["words"]), 17))
	for r in outcome.get("replies", []):
		right.add_child(_reply(r))

	var facts := LabUI.row(10)
	for f in outcome["facts"]:
		facts.add_child(_fact(f))
	page.add_child(facts)

	# --- what to remember, and what next ---
	var foot := LabUI.row(14)
	var bulb := LearnSprite.make("bulb", 66)
	foot.add_child(bulb)
	var keep := LearnKit.rich(str(outcome["takeaway"]), 19, Look.WHITE)
	keep.add_theme_font_override("normal_font", Look.title_font())
	keep.add_theme_font_override("bold_font", Look.title_font())
	foot.add_child(keep)
	var list := LabUI.icon_button("back", lab._exit_name(), "Back to %s" % lab._exit_name(), 17, 54)
	list.pressed.connect(lab.leave)
	foot.add_child(list)
	var again := LabUI.icon_button("again", "Run it again", "Same lab, new luck", 17, 54)
	again.pressed.connect(lab.run_again)
	foot.add_child(again)
	var next := Course.after(lab.scene_file_path)
	if next.is_empty():
		again.grab_focus.call_deferred()
	else:
		var on := Look.button(next["words"], Vector2(150, 54), 19, true)
		on.tooltip_text = next["long"]
		on.pressed.connect(_move_on.bind(next))
		LabUI.boing(on)
		foot.add_child(on)
		on.grab_focus.call_deferred()
	page.add_child(foot)
	_page.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_fit)
	_fit.call_deferred()
	if not fresh:
		return

	# --- arrive with a bounce ---
	Look.play_in(self, [head, left, right, facts, foot])
	middle.scale = Vector2.ONE * 0.92
	middle.pivot_offset = middle.size * 0.5
	create_tween().set_ignore_time_scale(true).tween_property(middle, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.35, true, false, true).timeout.connect(func():
		star.poke()
		star.perform())

const ROOM := 16.0                # left free above and below the page

func _fit() -> void:
	if not is_inside_tree():
		return
	var most: float = get_viewport().get_visible_rect().size.y - ROOM
	var need: float = _sheet.get_combined_minimum_size().y
	if need > most and _tight == 0:
		_tight = 1
		_star.custom_minimum_size = Vector2(70, 70)
		_title.add_theme_font_size_override("font_size", 38)
		_page.add_theme_constant_override("separation", 7)
		var s: StyleBoxFlat = _sheet.get_theme_stylebox("panel")
		s.content_margin_top = 8
		s.content_margin_bottom = 12
		_fit.call_deferred()
		return
	_sheet.reset_size()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.scale = Vector2.ONE * minf(1.0, most / maxf(need, 1.0))

func _move_on(next: Dictionary) -> void:
	var leave := func():
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(next["scene"])
	var ask := lab._check()
	if ask.is_empty():
		leave.call()
	else:
		LabCheck.open(lab, ask, next["long"], leave)

func _fact(f: Array) -> Control:
	var plate := PanelContainer.new()
	var st := LabUI.inset(16)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", st)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := LabUI.row(8)
	line.add_child(LabUI.picture(str(f[0]), 38))
	var two := LabUI.column(-3)
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	two.add_child(Look.label(str(f[1]), 20, Look.WHITE, 900))
	two.add_child(LabUI.wrapped(str(f[2]), 13, Look.DIM, 750))
	line.add_child(two)
	plate.add_child(line)
	return plate

# [1 right, 0 wrong, -1 neither, words]
func _reply(r: Array) -> Control:
	var line := LabUI.row(9)
	line.add_child(LabUI.picture("check" if r[0] == 1 else ("x" if r[0] == 0 else "target"), 30))
	line.add_child(LearnKit.rich(str(r[1]), 16, Look.TEXT, 700))
	return line
