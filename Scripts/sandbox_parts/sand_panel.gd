class_name SandPanel
extends LabPanel

# ===========================================================================
#  SAND PANEL
#  The Sandbox's version of the lab panel. Same top and bottom as every lab,
#  with four pages in between:
#    Tools    what the mouse does in the dish
#    Events   things that strike at random or by place
#    World    the rules, the same for every blob
#    Data     all three traits, the graph, and what has happened so far
# ===========================================================================

const TABS := [["dropper", "Tools", "What your mouse does in the dish"], ["meteor", "Events", "Set off random events"],
	["wheel", "World", "Change the rules for every blob at once"], ["", "Data", "Live shares, graph and diary"]]
const PACE_NAMES := ["Very slow", "Slow", "Normal", "Fast", "Very fast"]
const TOOL_ART := ["magnifier", "dropper", "meteor", "gate-shut", "swirl"]
const TOOL_SAYS := [
	"Point at a blob to read about it. Click it and its card stays open. Looking never changes anything.",
	"Click to drop a blob in, drag for a crowd. Newcomers like these are called [b]gene flow[/b].",
	"Move the ring, then click. It hits whoever stands there and can't see any trait.",
	"Drag to build a fence. Right-click one to take it down.",
	"Click to blow a gust of air. Nobody gets hurt, it only changes who meets whom."]

var box                              # the Sandbox
var _tab := 0
var _tabs: Array = []
var _pages: Array = []
var _mix: LabBar
var _tool_buttons: Array = []
var _tool_box: VBoxContainer
var _big: Array = []                 # [bar, share, count] per version, on the Tools page
var _event_line: Label
var _event_bars: Control
var _chaos: Button
var _rows: Array = []                # Data page, per trait: {"button", "bar", "texts"}
var _graph: LabGraph
var _log: VBoxContainer

static func build(sandbox) -> SandPanel:
	var p := SandPanel.new()
	p.box = sandbox
	var s := Look.glass(20, Color(0.028, 0.115, 0.275, 0.93))
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 11
	s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p._build("Modes")
	return p

func _build(exit_name: String) -> void:
	super._build(exit_name)
	var col: VBoxContainer = get_child(0)
	col.add_theme_constant_override("separation", 8)
	_says.queue_free()               # the Sandbox talks above the dish instead
	_says = LabSays.new()
	var top: HBoxContainer = col.get_child(0)
	top.get_child(1).text = "Guide"
	top.get_child(1).tooltip_text = "Pause and read how every tool, event and rule works"

	# the live mix of one trait, right under the numbers
	_mix = LabBar.make(box.HUES[0], 13)
	_mix.mouse_filter = Control.MOUSE_FILTER_PASS
	_mix.tooltip_text = "The live mix. Pick which trait it shows on the Data page."
	col.add_child(_mix)
	col.move_child(_mix, 2)

	var tabs := LabUI.row(6)
	for i in range(TABS.size()):
		var b := LabUI.icon_button("chart", TABS[i][1], TABS[i][2], 13, 48)
		if TABS[i][0] != "":
			b.icon = load(LearnKit.ART_DIR + TABS[i][0] + ".webp")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 25)
		b.add_theme_constant_override("h_separation", 0)
		_tight(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(open_tab.bind(i))
		tabs.add_child(b)
		_tabs.append(b)
	col.add_child(tabs)
	col.move_child(tabs, 3)

	for builder in [_tools_page, _events_page, _world_page, _data_page]:
		var page := LabUI.column(8)
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(page)
		_pages.append(page)
		builder.call(page)

	# half-size Pause, and New world next to it
	var controls: HBoxContainer = col.get_child(col.get_child_count() - 1)
	controls.add_theme_constant_override("separation", 7)
	pause_button.text = ""
	pause_button.custom_minimum_size.x = 46
	pause_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fresh := LabUI.icon_button("again", "New world", "Build a new world. You can still come back to this one.", 13, 44)
	for slot in ["normal", "hover", "pressed"]:
		var st: StyleBoxFlat = fresh.get_theme_stylebox(slot).duplicate()
		st.content_margin_left = 5
		st.content_margin_right = 6
		fresh.add_theme_stylebox_override(slot, st)
	fresh.add_theme_constant_override("icon_max_width", 22)
	fresh.pressed.connect(func(): box.open_setup())
	controls.add_child(fresh)
	controls.move_child(fresh, 1)
	speed_slider.custom_minimum_size.x = 90
	speed_slider.tooltip_text = "How fast time runs (- and + work too). It speeds everybody up equally."
	open_tab(0)

func part(what: String):
	match what:
		"numbers": return [super.part("numbers"), _mix]
		"guide": return get_child(0).get_child(0).get_child(1)
		"tools": return _pages[0].get_child(0)
		"tab1": return _tabs[1]
		"disasters": return _pages[1].get_child(0)
		"last": return _pages[1].get_child(_pages[1].get_child_count() - 1)
		"page": return [_tabs[_tab], _pages[_tab]]
	return super.part(what)

func show_speed(index: int) -> void:
	_speed_name.text = PACE_NAMES[index]
	speed_slider.set_value(index)

func show_paused(on: bool) -> void:
	pause_button.icon = LabUI.icon("play" if on else "pause")

func open_tab(i: int) -> void:
	_tab = i
	for k in range(_pages.size()):
		_pages[k].visible = k == i
		mark(_tabs[k], k == i)
	refresh()

static func mark(b: Button, on: bool) -> void:
	for slot in ["normal", "hover"]:
		var st: StyleBoxFlat = b.get_theme_stylebox(str(slot)).duplicate()
		st.border_color = Look.AMBER if on else Look.EDGE
		st.set_border_width_all(2 if on else 1)
		st.bg_color = Color("1c4f94") if on else Look.GLASS
		b.add_theme_stylebox_override(str(slot), st)

func refresh() -> void:
	show_live()
	show_history()
	show_last_event()
	show_log()

# ---------------------------------------------------------------------------
#  SMALL PIECES
# ---------------------------------------------------------------------------
static func _tight(b: Button) -> void:
	for slot in ["normal", "hover", "pressed"]:
		var st: StyleBoxFlat = b.get_theme_stylebox(str(slot)).duplicate()
		st.content_margin_left = 5
		st.content_margin_right = 5
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		b.add_theme_stylebox_override(str(slot), st)

# A row of buttons where one is chosen. items: [[picture, words, tooltip], ...]
static func picks(items: Array, chosen: int, on_pick: Callable, high: float = 40.0, size_px: int = 14) -> Control:
	var line := LabUI.row(4)
	var buttons: Array = []
	for i in range(items.size()):
		var b := LabUI.icon_button("x", items[i][1], items[i][2], size_px, high)
		b.icon = load(LearnKit.ART_DIR + items[i][0] + ".webp") if items[i][0] != "" else null
		b.add_theme_constant_override("icon_max_width", int(high * 0.80))
		b.custom_minimum_size.x = 0
		_tight(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			for k in range(buttons.size()):
				mark(buttons[k], k == i)
			on_pick.call(i))
		buttons.append(b)
		line.add_child(b)
		mark(b, i == chosen)
	return line

func _slider(words: String, tip: String, from: float, to: float, by: float, start: float, knob: String, says_now: Callable, on_change: Callable) -> Control:
	var col := LabUI.column(-5)
	var line := LabUI.row(6)
	line.add_child(Look.label(words, 15, Look.WHITE, 850))
	line.add_child(LabUI.spring())
	var now := Look.label(says_now.call(start), 15, Look.AMBER, 900)
	line.add_child(now)
	col.add_child(line)
	var s := LabSlider.make(from, to, start, by, knob)
	s.tooltip_text = tip
	s.custom_minimum_size.y = 33
	s.changed.connect(func(v: float):
		on_change.call(v)
		now.text = says_now.call(v))
	col.add_child(s)
	return col

# ---------------------------------------------------------------------------
#  TOOLS
# ---------------------------------------------------------------------------
func _tools_page(page: VBoxContainer) -> void:
	var line := LabUI.row(5)
	for i in range(TOOL_ART.size()):
		var b := LabUI.icon_button("x", "", "%s (key %d)" % [box.TOOLS[i], i + 1], 14, 46)
		b.icon = load(LearnKit.ART_DIR + TOOL_ART[i] + ".webp")
		b.add_theme_constant_override("icon_max_width", 36)
		_tight(b)
		b.custom_minimum_size.x = 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): box.pick_tool(i))
		line.add_child(b)
		_tool_buttons.append(b)
	page.add_child(line)
	_tool_box = LabUI.column(6)
	_tool_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_tool_box)

func show_tool() -> void:
	if _tool_box == null:
		return
	var t: int = box.tool
	for i in range(_tool_buttons.size()):
		mark(_tool_buttons[i], i == t)
	for c in _tool_box.get_children():
		_tool_box.remove_child(c)
		c.queue_free()
	_big = []
	_tool_box.add_child(LabUI.heading(box.TOOLS[t], 21))
	var words := LearnKit.rich(TOOL_SAYS[t], 15, Look.TEXT, 700)
	words.add_theme_constant_override("line_separation", 0)
	_tool_box.add_child(words)
	match t:
		box.SPAWN:
			for row in [["Color", 0, [["question", "", "Any color"], ["blob-r1", "", "Red"], ["blob-g1", "", "Green"], ["blob-b1", "", "Blue"]]],
				["Shape", 1, [["question", "", "Any shape"], ["blob-b1", "", "Round"], ["star-b1", "", "Star"], ["flower-b1", "", "Flower"]]],
				["Eyes", 2, [["question", "", "One or three"], ["blob-b1", "", "One eye"], ["blob-b3", "", "Three eyes"]]]]:
				_pick_row(row[0], row[2], box.spawn_pick[row[1]] + 1, func(i): box.spawn_pick[row[1]] = i - 1)
			_pick_row("Age", [["", "Grown up", "Can breed right away"], ["", "Baby", "Needs 9 seconds to grow up"]], 0 if box.spawn_adult else 1,
				func(i): box.spawn_adult = i == 0)
		box.METEOR:
			_tool_box.add_child(_slider("Crater", "How big the hole is. The random meteor on the Events page is this size too.", 40, 170, 5, box.meteor_r, "meteor",
				func(_v): return "%d%% of the dish" % box.crater_share(), func(v): box.meteor_r = v))
		box.WALL:
			_tool_box.add_child(LabUI.wrapped("%d of %d fences built. Go from glass to glass, and each side will drift by itself." % [box.walls.size(), box.MAX_WALLS], 15, Look.AMBER, 800))
			var clear := LabUI.icon_button("x", "Take them all down", "Remove every fence", 15, 42)
			clear.disabled = box.walls.is_empty()
			clear.modulate.a = 0.5 if clear.disabled else 1.0
			clear.add_theme_stylebox_override("disabled", clear.get_theme_stylebox("normal"))
			clear.pressed.connect(func(): box.clear_walls())
			_tool_box.add_child(clear)
		box.STIR:
			_tool_box.add_child(_slider("Gust", "How far the air reaches", 60, 260, 10, box.stir_r, "swirl",
				func(v): return "Small" if v < 110 else ("Medium" if v < 190 else "Huge"), func(v): box.stir_r = v))
		_:
			_tool_box.add_child(LabUI.wrapped("Generation 0 blobs were here from the start, or you spawned them.", 14, Look.DIM, 700))

	if t != box.SPAWN:
		_tool_box.add_child(LabUI.spring())
		_tool_box.add_child(_big_bars())
		show_live()

# The live mix again, big, where a tool leaves room for it.
func _big_bars() -> Control:
	var t: int = box.shown_trait
	var col := LabUI.column(3)
	for v in range(box.VERSIONS[t].size()):
		var line := LabUI.row(6)
		line.add_child(LearnSprite.make(box.PICTURES[t][v], 32))
		var bar := LabBar.make([box.HUES[t][v]], 17)
		line.add_child(bar)
		var share := Look.label("", 17, Look.WHITE, 900)
		share.custom_minimum_size.x = 48
		share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(share)
		var n := Look.label("", 14, Look.DIM, 750)
		n.custom_minimum_size.x = 26
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(n)
		col.add_child(line)
		_big.append([bar, share, n])
	return col

func _pick_row(words: String, items: Array, chosen: int, on_pick: Callable) -> void:
	var line := LabUI.row(6)
	var l := Look.label(words, 15, Look.WHITE, 850)
	l.custom_minimum_size.x = 48
	line.add_child(l)
	line.add_child(picks(items, chosen, on_pick, 42, 15))
	_tool_box.add_child(line)

# ---------------------------------------------------------------------------
#  EVENTS
# ---------------------------------------------------------------------------
func _events_page(page: VBoxContainer) -> void:
	var three := LabUI.row(6)
	three.add_child(_event_button("Meteor", "meteor", "Hits a random spot", box.ev_meteor))
	three.add_child(_event_button("Tornado", "twister", "Carries blobs off. About half die, the rest land anywhere, even past a fence", box.ev_tornado))
	three.add_child(_event_button("Flood", "wave", "Covers one side of the dish", box.ev_flood))
	page.add_child(three)
	var two := LabUI.row(6)
	two.add_child(_event_button("One blob down", "puddle-b", "One random blob dies", box.ev_one_down))
	two.add_child(_event_button("Bottleneck", "snow", "A cold snap kills a random share of everybody", box.ev_bottleneck))
	page.add_child(two)
	page.add_child(_slider("Bottleneck kills", "Picked at random, never by trait", 50, 95, 5, box.bottleneck_pct, "snow",
		func(v): return "%d%%" % int(v), func(v): box.bottleneck_pct = int(v)))
	_chaos = LabUI.icon_button("x", "Chaos off", "Sets off a random event every so often: mostly single deaths, sometimes a disaster or a bottleneck", 14, 46)
	_chaos.custom_minimum_size.x = 118
	_chaos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chaos.icon = load(LearnKit.ART_DIR + "wheel.webp")
	_chaos.focus_mode = Control.FOCUS_NONE
	_chaos.pressed.connect(func(): box.set_chaos(not box.chaos_on))
	var both := LabUI.row(8)
	both.add_child(_chaos)
	both.add_child(_slider("Every", "How often chaos strikes", 10, 60, 5, box.chaos_every, "hourglass",
		func(v): return "%ds" % int(v), func(v): box.set_chaos_every(v)))
	page.add_child(both)
	var plate := PanelContainer.new()
	var s := LabUI.inset(13)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", s)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := LabUI.column(4)
	plate.add_child(col)
	_event_line = LabUI.wrapped("", 14, Look.WHITE, 800)
	col.add_child(_event_line)
	_event_bars = LabUI.column(5)
	col.add_child(_event_bars)
	page.add_child(plate)

func _event_button(words: String, art: String, tip: String, action: Callable) -> Button:
	var b := LabUI.icon_button("x", words, tip, 14, 54)
	b.icon = load(LearnKit.ART_DIR + art + ".webp")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 32)
	b.add_theme_constant_override("h_separation", 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	_tight(b)
	b.pressed.connect(func():
		if box.tools_work():
			action.call())
	return b

func show_last_event() -> void:
	if _event_line == null:
		return
	for c in _event_bars.get_children():
		_event_bars.remove_child(c)
		c.queue_free()
	if box.last_event == "":
		_event_line.text = "Set something off, and the mix before and after shows up here."
		return
	_event_line.text = box.last_event
	var t: int = box.shown_trait
	for it in [["Before", box.last_before[t]], ["After", box.last_after[t]]]:
		var line := LabUI.row(6)
		var l := Look.label(it[0], 13, Look.DIM, 800)
		l.custom_minimum_size.x = 44
		line.add_child(l)
		var bar := LabBar.make(box.HUES[t], 17)
		bar.show_counts(it[1], true)
		line.add_child(bar)
		_event_bars.add_child(line)

# ---------------------------------------------------------------------------
#  WORLD
# ---------------------------------------------------------------------------
func _world_page(page: VBoxContainer) -> void:
	page.add_theme_constant_override("separation", 9)
	for it in [
		["Room for", "Small limits make drift fast and wild.", 10, 120, 5, box.max_population, "dish-mix",
			func(v): return "%d blobs" % int(v), func(v): box.set_max_population(int(v))],
		["Lifespan", "For blobs born from now on, roughly.", 15, 90, 5, box.lifespan, "hourglass",
			func(v): return "%d seconds" % int(v), func(v): box.lifespan = v],
		["Rest between babies", "How long parents wait in between.", 1, 8, 0.5, box.breed_rest, "blob-r1",
			func(v): return "%s seconds" % str(snappedf(v, 0.5)).trim_suffix(".0"), func(v): box.set_breed_rest(v)],
		["Walking pace", "Faster blobs meet and mix more.", 0.5, 2.0, 0.25, box.wander, "rocket",
			func(v): return "Normal" if is_equal_approx(v, 1.0) else "%d%%" % int(round(v * 100.0)), func(v): box.set_wander(v)]]:
		var both := LabUI.column(-3)
		both.add_child(_slider(it[0], it[1], it[2], it[3], it[4], it[5], it[6], it[7], it[8]))
		both.add_child(LabUI.wrapped(it[1], 14, Look.DIM, 700))
		page.add_child(both)
	page.add_child(LearnKit.rich("Same rules for every blob. They change how [b]fast[/b] drift works, never who wins.", 14, Look.TEXT, 700))

# ---------------------------------------------------------------------------
#  DATA
# ---------------------------------------------------------------------------
func _data_page(page: VBoxContainer) -> void:
	for t in range(3):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "Show %s on the graph" % box.TRAITS[t].to_lower()
		b.custom_minimum_size.y = 52
		for slot in ["normal", "hover", "pressed"]:
			var s := Look.glass(13, Look.GLASS)
			s.shadow_size = 0
			b.add_theme_stylebox_override(str(slot), s)
		b.pressed.connect(show_trait.bind(t))
		var col := LabUI.column(1)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		col.offset_left = 9
		col.offset_right = -9
		b.add_child(col)
		var top := LabUI.row(6)
		var l := Look.label(box.TRAITS[t], 14, Look.WHITE, 900)
		l.custom_minimum_size.x = 44
		top.add_child(l)
		var bar := LabBar.make(box.HUES[t], 15)
		top.add_child(bar)
		col.add_child(top)
		var under := LabUI.row(2)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var texts: Array = []
		for v in range(box.VERSIONS[t].size()):
			var cell := LabUI.row(3)
			var pic := LearnSprite.make(box.PICTURES[t][v], 23)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(pic)
			var n := Look.label("", 13, Look.WHITE, 850)
			cell.add_child(n)
			under.add_child(cell)
			texts.append(n)
		col.add_child(under)
		page.add_child(b)
		_rows.append({"button": b, "bar": bar, "texts": texts})
	_graph = LabGraph.make(84)
	_graph.grow_until = 9.0
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_graph)
	var plate := PanelContainer.new()
	var s := LabUI.inset(13)
	s.content_margin_left = 10
	s.content_margin_right = 4
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	plate.add_theme_stylebox_override("panel", s)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 74
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	LabAbout.style_scroll(sc)
	plate.add_child(sc)
	_log = LabUI.column(1)
	sc.add_child(_log)
	page.add_child(plate)

func show_trait(t: int) -> void:
	box.shown_trait = t
	_mix.colors = box.HUES[t]
	_mix._now = box.HUES[t].map(func(_c): return 0.0)
	_mix._vel = _mix._now.duplicate()
	show_tool()
	refresh()

func show_live() -> void:
	if _graph == null:
		return
	var alive: int = box.total
	var going: int = box.blobs.filter(func(b): return is_instance_valid(b) and b.is_dying).size()
	show_stats(alive, box.max_population, box.sim_time, box.births, box.deaths + going)
	_mix.show_counts(box.counts[box.shown_trait])
	for v in range(_big.size()):
		var many: int = box.counts[box.shown_trait][v]
		var part := float(many) / maxf(1.0, alive)
		_big[v][0].show_shares([part])
		_big[v][1].text = "%d%%" % int(round(part * 100.0))
		_big[v][2].text = str(many)
	_chaos.text = "Chaos in %ds" % int(ceil(box.chaos_left)) if box.chaos_on else "Chaos off"
	mark(_chaos, box.chaos_on)
	for t in range(3):
		var r: Dictionary = _rows[t]
		mark(r["button"], t == box.shown_trait)
		r["bar"].show_counts(box.counts[t])
		for v in range(r["texts"].size()):
			var n: int = box.counts[t][v]
			var l: Label = r["texts"][v]
			l.text = "gone" if n == 0 and alive > 0 else ("everyone" if n == alive and alive > 0 else "%d%% (%d)" % [int(round(100.0 * n / maxf(1.0, alive))), n])
			l.add_theme_color_override("font_color", Color("ff9c92") if n == 0 and alive > 0 else (Look.AMBER if n == alive and alive > 0 else Look.WHITE))

func show_history() -> void:
	if _graph == null or _tab != 3:
		return
	var t: int = box.shown_trait
	_graph.colors = box.HUES[t]
	_graph._heads = box.PICTURES[t].map(func(p): return load(LearnKit.ART_DIR + p + ".webp"))
	_graph.samples = box.history[t]
	_graph.marks = box.marks
	_graph.max_time = maxf(20.0, box.sim_time)
	_graph.queue_redraw()

func show_log() -> void:
	if _log == null:
		return
	for c in _log.get_children():
		_log.remove_child(c)
		c.queue_free()
	for it in box.log_lines.slice(0, 24):
		var line := LabUI.row(7)
		var t := Look.label(LabUI.clock(it[0]), 13, Look.AMBER, 850)
		t.custom_minimum_size.x = 34
		t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(t)
		line.add_child(LabUI.wrapped(it[1], 13, Look.TEXT, 700))
		_log.add_child(line)
