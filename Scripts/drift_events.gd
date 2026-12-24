class_name DriftEvent
extends DriftLab

# ===========================================================================
#  DRIFT EVENT
#  The base of every Drift Event. A population grows up, then YOU set something
#  off. The mix is written down just before the first time and compared with
#  the mix at the end, so the ending shows exactly what the event did.
#
#  An event extends this and fills in, on top of the DriftLab functions:
#    _fire()            what happens when the button is pressed
#    _button()          [picture, words] on the big button
#    _repeat()          ONCE, AGAIN_ANYTIME or AGAIN_WHEN_FULL
#    _ready_line() _fired_line() _summary()
#    _build_controls()  sliders and switches above the button
# ===========================================================================

enum {GROWING, READY, WAITING, DONE}
enum {ONCE, AGAIN_ANYTIME, AGAIN_WHEN_FULL}

var phase := GROWING
var fired := 0
var first_fire := -1.0
var last_fire := -1.0
var log_lines: Array = []            # [[seconds, text], ...]
var before: Array = []               # shares just before the first event
var before_counts: Array = []
var fire_button: Button
var finish_button: Button

# ---------------------------------------------------------------------------
#  WHAT AN EVENT FILLS IN
# ---------------------------------------------------------------------------
func _exit_scene() -> String: return "res://Scenes/EventsMenu.tscn"
func _exit_name() -> String: return "Events"
func _fire() -> void: pass
func _button() -> Array: return ["crash", "Go"]
func _repeat() -> int: return ONCE
func _ready_line() -> String: return ""
func _fired_line() -> String: return ""
func _summary() -> Dictionary: return {}
func _build_controls() -> void: pass
func _watch_for() -> float: return 90.0        # ONCE: seconds to look on afterwards
func _seen_enough() -> bool: return false      # ONCE: stop earlier than that
func _one_color_ends_it() -> bool: return _repeat() != AGAIN_WHEN_FULL or _full_again()
func _full_enough() -> int: return int(float(dishes[0].cap) * 0.85)
func _full_again() -> bool: return _alive().size() >= _full_enough()

# ---------------------------------------------------------------------------
#  THE PANEL
# ---------------------------------------------------------------------------
func _build_body() -> void:
	bars.append(_live_block(true))
	_build_event_box()

func _build_event_box() -> void:
	_build_controls()
	var line := LabUI.row(8)
	fire_button = Look.button("", Vector2(0, 50), 17, true)
	fire_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fire_button.add_theme_constant_override("icon_max_width", 40)
	fire_button.add_theme_constant_override("h_separation", 8)
	fire_button.add_theme_color_override("font_disabled_color", Look.TEXT)
	fire_button.add_theme_stylebox_override("disabled", LabUI.inset(16))
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBox = fire_button.get_theme_stylebox(slot).duplicate()
		s.content_margin_left = 9
		s.content_margin_right = 11
		fire_button.add_theme_stylebox_override(slot, s)
	fire_button.pressed.connect(press_fire)
	LabUI.boing(fire_button)
	line.add_child(fire_button)
	finish_button = LabUI.icon_button("check", "Finish", "Stop here and see the results", 15, 50)
	finish_button.pressed.connect(press_finish)
	line.add_child(finish_button)
	panel.body.add_child(line)

# A slider with its name on the left and what it means right now on the right.
func add_slider(words: String, from: float, to: float, start: float, knob: String, says: Callable) -> LabSlider:
	var col := LabUI.column(-6)
	var line := LabUI.row(6)
	line.add_child(Look.label(words, 15, Look.TEXT, 800))
	line.add_child(LabUI.spring())
	var now := Look.label(says.call(start), 15, Look.AMBER, 900)
	line.add_child(now)
	col.add_child(line)
	var s := LabSlider.make(from, to, start, 1.0, knob)
	s.notches = int(to - from) + 1
	s.changed.connect(func(v: float): now.text = says.call(v))
	col.add_child(s)
	panel.body.add_child(col)
	return s

func _refresh_buttons() -> void:
	if fire_button == null:
		return
	var b := _button()
	fire_button.icon = load(LearnKit.ART_DIR + str(b[0]) + ".webp")
	fire_button.text = str(b[1])
	fire_button.disabled = phase != READY or held
	fire_button.modulate = Color(1, 1, 1, 0.8) if fire_button.disabled else Color.WHITE
	finish_button.visible = fired > 0

# ---------------------------------------------------------------------------
#  A RUN
# ---------------------------------------------------------------------------
func _on_new_run() -> void:
	phase = GROWING
	fired = 0
	first_fire = -1.0
	last_fire = -1.0
	log_lines = []
	before = []
	before_counts = []
	_refresh_buttons()

func _grown_line() -> String:
	return "All grown up. Give them a moment to fill the dish."

func _process(delta: float) -> void:
	super._process(delta)
	if not simulation_running or ended or held:
		return
	if phase == GROWING:
		if grown and _alive().size() >= _full_enough():
			_arm()
	elif phase == WAITING:
		if _repeat() == AGAIN_WHEN_FULL:
			if _full_again():
				_arm()
		elif _repeat() == ONCE and (_seen_enough() or sim_time >= last_fire + _watch_for()):
			phase = DONE

func _arm() -> void:
	phase = READY
	say(_ready_line())
	_refresh_buttons()

func press_fire() -> void:
	if phase == READY and simulation_running and not ended and not held:
		fire_now()

func fire_now() -> void:
	if fired == 0:
		before_counts = counts_in(0)
		before = shares_in(0)
		first_fire = sim_time
	fired += 1
	last_fire = sim_time
	if _repeat() != AGAIN_ANYTIME:
		phase = WAITING
	for b in bars:
		if b["graph"]:
			b["graph"].add_mark(sim_time)
	_fire()
	update_tracker()
	say(_fired_line())
	_refresh_buttons()

func press_finish() -> void:
	if fired > 0 and not held:
		phase = DONE

func note(text: String) -> void:
	log_lines.append([sim_time, text])

func _narrate() -> void:
	pass          # events talk when something happens, not on a timer

# Used by the automatic checks.
func ready_to_fire() -> bool:
	return phase == READY and not held

func test_fire() -> void:
	press_fire()

# ---------------------------------------------------------------------------
#  THE END
# ---------------------------------------------------------------------------
func _check_end() -> void:
	if _alive().is_empty():
		finish(_died_out())
	elif phase == DONE:
		finish(_summary())
	elif fired > 0 and colors_left(0) <= 1 and _one_color_ends_it():
		finish(_summary())
	elif sim_time >= time_limit:
		finish(_summary() if fired > 0 else _never_fired())

func _never_fired() -> Dictionary:
	return {"title": "Nothing happened!", "picture": "hourglass",
		"words": "Time ran out before you pressed the button, so there's nothing to compare.\n\nRun it again and press it once the dish is full."}

func _results() -> Array:
	if fired == 0:
		return super._results()
	var out: Array = [LabCompare.between(before, shares_in(0), "", Look.WHITE, "Before", "Now")]
	if not log_lines.is_empty():
		out.append(_log_box(4))
	return out

# What you set off, and when.
func _log_box(most: int) -> Control:
	var box := LabUI.column(1)
	box.add_child(LabUI.heading("What you did", 17))
	for i in range(mini(most, log_lines.size())):
		var line := LabUI.row(8)
		var t := Look.label(LabUI.clock(log_lines[i][0]), 14, Look.AMBER, 850)
		t.custom_minimum_size.x = 38
		t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(t)
		line.add_child(LabUI.wrapped(log_lines[i][1], 14, Look.TEXT, 700))
		box.add_child(line)
	if log_lines.size() > most:
		box.add_child(Look.label("...and %d more" % (log_lines.size() - most), 14, Look.DIM, 750))
	return box

func shift() -> float:
	if before.is_empty():
		return 0.0
	return 100.0 if _alive().is_empty() else apart(before, shares_in(0))

func colors_before() -> int:
	return before_counts.filter(func(n): return n > 0).size()

func _facts() -> Array:
	if fired == 0:
		return super._facts()
	return [["target", str(fired), "time you did it" if fired == 1 else "times you did it"],
		["blob", "%d of %d" % [colors_left(0), colors_before()], "colors left"],
		["chart", "%d%%" % int(round(shift())), "of the mix changed"],
		["clock", LabUI.clock(sim_time), "run time"]]

# "2 red, 1 green and 0 blue"
static func list_colors(n: Array) -> String:
	return "%d red, %d green, %d blue" % [n[0], n[1], n[2]]

# Names joined the way you'd say them: "Red", "Red and blue".
static func names_of(idx: Array) -> String:
	var out := ""
	for i in range(idx.size()):
		var n: String = LabUI.NAMES[idx[i]]
		out += n if i == 0 else ((" and " if i == idx.size() - 1 else ", ") + n.to_lower())
	return out
