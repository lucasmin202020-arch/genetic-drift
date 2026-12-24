class_name LabTour
extends CanvasLayer

# ===========================================================================
#  LAB TOUR
#  A walk through a screen: one part at a time is lit up while everything else
#  goes dark, and a card next to it says what it does. Some steps wait for you
#  to do the thing yourself; clicks only get through inside the lit part.
#
#  A step is a dictionary:
#    title, words, art     what the card says, and the blob saying it
#    look    -> what to light up: a Control, a Rect2 or a list of them
#    do      "Click the pipette": what to try (leave out for "Next" steps)
#    done    -> true once it happened
#    start   called when the step begins
#    tap     -> a spot in the dish to pulse at
#    trace   [from, to]: shows a drag
#    next, skip   other words for the two buttons
#  The last step is where help lives, so leaving early still ends there.
# ===========================================================================

signal finished

const WIDE := 296.0
const GAP := 18.0

var steps: Array = []
var at := -1
var _hole := Rect2()
var _aim := Rect2()
var _shade: ColorRect
var _hints: Control
var _card: PanelContainer
var _place := Vector2(-1, -1)
var _next: Button
var _task: Label
var _from_hole := false                  # a drag that began in the lit part may end anywhere
var _done_for := -1.0                    # seconds since the task was finished
var _t := 0.0
var _last := 0

# Shown once per visitor. The automatic checks run without a screen: no tours.
static func wanted(what: String) -> bool:
	return DisplayServer.get_name() != "headless" and not Seen.has(what)

static func run(host: Node, list: Array, from: int = 0) -> LabTour:
	var t := LabTour.new()
	t.layer = 80
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.steps = list
	t.add_to_group("lab_tour")
	host.add_child(t)
	t.show_step(from)
	return t

func _ready() -> void:
	_last = Time.get_ticks_usec()
	_shade = Dim.new()
	(_shade as Dim).tour = self
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://Scripts/lab/spotlight.gdshader")
	_shade.material = m
	add_child(_shade)
	_hints = Control.new()
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hints.draw.connect(_draw_hints)
	add_child(_hints)
	_shade.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_shade, "modulate:a", 1.0, 0.3)

# ---------------------------------------------------------------------------
#  STEPS
# ---------------------------------------------------------------------------
func step() -> Dictionary:
	return steps[at]

func show_step(i: int) -> void:
	at = i
	_done_for = -1.0
	var s := step()
	if s.has("start"):
		s["start"].call()
	_build_card()

func go_on() -> void:
	if at + 1 < steps.size():
		show_step(at + 1)
	else:
		end()

# Leaving early goes to the last step once, so everybody learns where help is.
func leave() -> void:
	if at < steps.size() - 1:
		show_step(steps.size() - 1)
	else:
		end()

func end() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()

func open_here(p: Vector2) -> bool:
	if _from_hole:
		return true
	return step().has("done") and _done_for < 0.0 and _hole.has_point(p)

# ---------------------------------------------------------------------------
#  THE CARD
# ---------------------------------------------------------------------------
func _build_card() -> void:
	if _card:
		_card.queue_free()
	var s := step()
	_card = PanelContainer.new()
	_card.theme = Look.make_theme()
	var look := Look.glass(20, Color(0.040, 0.165, 0.385, 0.99))
	look.border_color = Color(Look.AMBER, 0.85)
	look.content_margin_left = 16
	look.content_margin_right = 16
	look.content_margin_top = 12
	look.content_margin_bottom = 14
	_card.add_theme_stylebox_override("panel", look)
	_card.custom_minimum_size.x = WIDE
	var col := LabUI.column(9)
	_card.add_child(col)

	var head := LabUI.row(9)
	head.add_child(LearnSprite.make(s.get("art", "blob-b2"), 54))
	var title := Look.title(s["title"], 24)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	col.add_child(head)
	var words := LearnKit.rich(s["words"], 16, Look.WHITE, 700)
	words.custom_minimum_size.x = WIDE - 34.0
	col.add_child(words)

	_task = null
	if s.has("do"):
		var plate := PanelContainer.new()
		var ps := LabUI.inset(12)
		ps.content_margin_left = 11
		ps.content_margin_right = 11
		ps.content_margin_top = 7
		ps.content_margin_bottom = 8
		plate.add_theme_stylebox_override("panel", ps)
		_task = LabUI.wrapped(s["do"], 16, Look.AMBER, 850)
		plate.add_child(_task)
		col.add_child(plate)

	var dots := Dots.new()
	dots.many = steps.size()
	dots.now = at
	col.add_child(dots)

	var line := LabUI.row(8)
	if at < steps.size() - 1:
		var out := LabUI.icon_button("x", s.get("skip", "Skip tour"), "Leave the tour (Esc)", 14, 42)
		out.icon = null
		out.focus_mode = Control.FOCUS_NONE
		out.pressed.connect(leave)
		line.add_child(out)
	line.add_child(LabUI.spring())
	var waits: bool = s.has("done")
	_next = Look.button(s.get("next", "Skip step" if waits else ("Next" if at < steps.size() - 1 else "Let's go!")), Vector2(0, 42), 16, not waits)
	_next.focus_mode = Control.FOCUS_NONE
	_next.pressed.connect(go_on)
	LabUI.boing(_next)
	line.add_child(_next)
	col.add_child(line)
	add_child(_card)
	_place = Vector2(-1, -1)
	_card.modulate.a = 0.0
	_card.position = Vector2(-2000, 0)
	create_tween().set_ignore_time_scale(true).tween_property(_card, "modulate:a", 1.0, 0.25).set_delay(0.05)

static func _rect_of(what) -> Rect2:
	if what is Rect2:
		return what
	if what is Array:
		var all := Rect2()
		for w in what:
			var r := _rect_of(w)
			if r.size.x > 0.0:
				all = r if all.size.x <= 0.0 else all.merge(r)
		return all
	if what is Control and is_instance_valid(what) and what.is_visible_in_tree():
		return what.get_global_rect().grow(6)
	return Rect2()

# Next to the lit part, on whichever side has room.
func _best_place() -> Vector2:
	var view := _shade.size
	var box := _card.get_combined_minimum_size()
	if _aim.size.x <= 0.0:
		return (view - box) * 0.5
	var mid := clampf(_aim.get_center().y - box.y * 0.5, 12.0, view.y - box.y - 12.0)
	if _aim.end.x + GAP + box.x <= view.x - 8.0:
		return Vector2(_aim.end.x + GAP, mid)
	if _aim.position.x - GAP - box.x >= 8.0:
		return Vector2(_aim.position.x - GAP - box.x, mid)
	return Vector2(view.x - box.x - 10.0, mid)      # over the edge of the dish

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf(float(now - _last) / 1000000.0, 0.05)
	_last = now
	_t += dt
	var s := step()
	var want := _rect_of(s["look"].call()) if s.has("look") else Rect2()
	if want.size.x > 0.0 or not s.has("look"):
		_aim = want
	if _hole.size.x <= 0.0 and _aim.size.x > 0.0:
		_hole = _aim.grow(60)
	var k := 1.0 - exp(-11.0 * dt)
	_hole = Rect2(_hole.position.lerp(_aim.position, k), _hole.size.lerp(_aim.size, k)) if _aim.size.x > 0.0 else Rect2()
	var m: ShaderMaterial = _shade.material
	m.set_shader_parameter("area", _shade.size)
	m.set_shader_parameter("hole", Vector4(_hole.position.x, _hole.position.y, _hole.size.x, _hole.size.y))
	m.set_shader_parameter("pulse", 0.5 + 0.5 * sin(_t * 3.2))
	_card.size = _card.get_combined_minimum_size()
	var spot := _best_place()
	_place = spot if _place.x < 0.0 else _place.lerp(spot, k)
	_card.position = _place.round()
	_hints.queue_redraw()

	if s.has("done"):
		if _done_for >= 0.0:
			_done_for += dt
			if _done_for > 1.0:
				go_on()
		else:
			if s.has("count") and _task:
				_task.text = "%s  %s" % [s["do"], s["count"].call()]
			if s["done"].call():
				_done_for = 0.0
				_next.text = "Next"
				if _task:
					_task.text = s.get("cheer", "Nice, that's it!")
					_task.add_theme_color_override("font_color", Color("8ff0ac"))
				FxBits.burst(_hints, _card.position + Vector2(44, 40), "spark", Color("ffe08a"), 70.0)

# ---------------------------------------------------------------------------
#  HINTS IN THE DISH
# ---------------------------------------------------------------------------
func _draw_hints() -> void:
	if _done_for >= 0.0:
		return
	var s := step()
	if s.has("tap"):
		var p = s["tap"].call()
		if p is Vector2:
			_pulse(p, 1.0)
	if s.has("trace"):
		var a: Vector2 = s["trace"][0]
		var b: Vector2 = s["trace"][1]
		_hints.draw_dashed_line(a, b, Color(Look.AMBER, 0.85), 4.0, 14.0, true, true)
		var k := fposmod(_t * 0.45, 1.25)
		_pulse(a, 0.6)
		if k <= 1.0:
			var q := a.lerp(b, smoothstep(0.0, 1.0, k))
			_hints.draw_circle(q, 15.0, Color(Look.AMBER, 0.35), true, -1.0, true)
			_hints.draw_circle(q, 9.0, Color.WHITE, true, -1.0, true)

func _pulse(p: Vector2, big: float) -> void:
	for i in range(2):
		var k := fposmod(_t * 0.8 + 0.5 * i, 1.0)
		_hints.draw_arc(p, (20.0 + 34.0 * k) * big, 0.0, TAU, 40, Color(Look.AMBER, 1.0 - k), 3.0, true)

# ---------------------------------------------------------------------------
#  KEYS AND CLICKS
# ---------------------------------------------------------------------------
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if get_tree().get_first_node_in_group("lab_overlay") != null:
			return
		if e.pressed and not e.echo:
			if e.keycode == KEY_ESCAPE:
				leave()
			elif e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_SPACE] and not step().has("done"):
				go_on()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from_hole = open_here(_shade.get_global_mouse_position())
		else:
			set_deferred("_from_hole", false)

# The dark part. It swallows clicks, except inside the lit window.
class Dim extends ColorRect:
	var tour: LabTour
	func _has_point(p: Vector2) -> bool:
		return not tour.open_here(p)

class Dots extends Control:
	var many := 1
	var now := 0
	func _init() -> void:
		custom_minimum_size.y = 7
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := (size.x - 4.0 * (many - 1)) / float(many)
		for i in range(many):
			var bar := StyleBoxFlat.new()
			bar.bg_color = Look.AMBER if i <= now else Color(0.65, 0.80, 1.0, 0.22)
			bar.set_corner_radius_all(3)
			draw_style_box(bar, Rect2(i * (w + 4.0), 0, w, 6))
