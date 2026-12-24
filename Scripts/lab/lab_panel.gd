class_name LabPanel
extends PanelContainer

# ===========================================================================
#  LAB PANEL
#  The control panel to the right of the dish, the same in every lab:
#
#    way out, About, Learn
#    population, time, births, deaths
#    body              whatever this lab wants to show (bars, graph, sliders)
#    a blob that talks you through the run
#    Pause and the speed slider
# ===========================================================================

signal back
signal about
signal learn
signal pause
signal speed(index: int)

const WIDTH := 304.0
const SPEEDS := [0.25, 0.5, 0.75, 1.0, 2.0]
const SPEED_NAMES := ["Very slow", "Slow", "Relaxed", "Normal", "Fast"]

var body: VBoxContainer
var pause_button: Button
var speed_slider: LabSlider
var _speed_name: Label
var _count: Label
var _time: Label
var _births: Label
var _deaths: Label
var _says: LabSays

static func make(exit_name: String) -> LabPanel:
	var p := LabPanel.new()
	var s := Look.glass(20, Color(0.028, 0.115, 0.275, 0.93))
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 11
	s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p._build(exit_name)
	return p

func _build(exit_name: String) -> void:
	var col := LabUI.column(9)
	add_child(col)

	var top := LabUI.row(5)
	var out := LabUI.icon_button("back", exit_name, "Back to %s" % exit_name, 14)
	out.pressed.connect(func(): back.emit())
	var why := LabUI.icon_button("target", "About", "Pause and read what this lab shows and how to run it", 14)
	why.icon = LearnKit.art("question")
	why.pressed.connect(func(): about.emit())
	var study := LabUI.icon_button("book", "Learn", "Pause and open Learn", 14)
	study.pressed.connect(func(): learn.emit())
	for b in [out, why, study]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(b)
	col.add_child(top)

	var plate := PanelContainer.new()
	var ps := LabUI.inset(13)
	ps.content_margin_left = 6
	ps.content_margin_right = 6
	ps.content_margin_top = 5
	ps.content_margin_bottom = 5
	plate.add_theme_stylebox_override("panel", ps)
	var stats := LabUI.row(0)
	plate.add_child(stats)
	_count = _stat(stats, "blob", "Blobs alive, and how many fit")
	_time = _stat(stats, "clock", "Time")
	_births = _stat(stats, "egg", "Births")
	_deaths = _stat(stats, "ghost", "Deaths")
	col.add_child(plate)

	body = LabUI.column(8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)

	_says = LabSays.new()
	col.add_child(_says)

	var controls := LabUI.row(10)
	pause_button = LabUI.icon_button("pause", "Pause", "Pause or carry on (Space)", 16, 44.0)
	pause_button.custom_minimum_size.x = 112
	pause_button.pressed.connect(func(): pause.emit())
	controls.add_child(pause_button)
	var pace := LabUI.column(-4)
	var line := LabUI.row(4)
	line.add_child(Look.label("Speed", 13, Look.DIM, 750))
	line.add_child(LabUI.spring())
	_speed_name = Look.label("Normal", 13, Look.WHITE, 850)
	line.add_child(_speed_name)
	pace.add_child(line)
	speed_slider = LabSlider.make(0, 4, 3, 1.0, "rocket")
	speed_slider.notches = 5
	speed_slider.custom_minimum_size = Vector2(100, 34)
	speed_slider.tooltip_text = "How fast time runs. It never changes who wins."
	speed_slider.changed.connect(func(v: float):
		show_speed(int(v))
		speed.emit(int(v)))
	pace.add_child(speed_slider)
	controls.add_child(pace)
	col.add_child(controls)

func _stat(row: HBoxContainer, art: String, tip: String) -> Label:
	var cell := LabUI.row(3)
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.tooltip_text = tip
	cell.add_child(LabUI.picture(art, 24))
	var l := Look.label("0", 16, Look.WHITE, 850)
	cell.add_child(l)
	row.add_child(cell)
	return l

# The parts a tour can light up.
func part(what: String):
	var col := get_child(0)
	match what:
		"numbers": return col.get_child(1)
		"controls": return col.get_child(col.get_child_count() - 1)
		"guide": return [col.get_child(0).get_child(1), col.get_child(0).get_child(2)]
	return null

func show_stats(alive: int, room: int, seconds: float, births: int, deaths: int) -> void:
	_count.text = "%d/%d" % [alive, room] if room > 0 else str(alive)
	_time.text = LabUI.clock(seconds)
	_births.text = str(births)
	_deaths.text = str(deaths)

func show_speed(index: int) -> void:
	_speed_name.text = SPEED_NAMES[index]
	speed_slider.set_value(index)

# While a lab fast-forwards, the slider only watches.
func show_rush(on: bool) -> void:
	speed_slider.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	speed_slider.modulate.a = 0.45 if on else 1.0
	_speed_name.text = "Fast-forward" if on else SPEED_NAMES[int(speed_slider.value)]
	_speed_name.add_theme_color_override("font_color", Look.AMBER if on else Look.WHITE)

func show_paused(on: bool) -> void:
	pause_button.text = "Play" if on else "Pause"
	pause_button.icon = LabUI.icon("play" if on else "pause")

func say(text: String, who: String = "") -> void:
	_says.say(text, who)

func section(text: String, color: Color = Look.WHITE) -> Label:
	var l := LabUI.heading(text, 17)
	l.add_theme_color_override("font_color", color)
	body.add_child(l)
	return l
