class_name LearnKit
extends RefCounted

# ===========================================================================
#  LEARN KIT
#  The building blocks for the Learn pages. Each function returns one piece
#  of a page, ready to add. learn_content.gd uses them to write the pages.
#
#  Words can hold small pictures and links:
#    {r} {g} {b}          a small red, green or blue blob
#    {coin} {crown} ...   any picture name in res://Graphics/Learn/
#    [b]bold[/b]          bold and slightly gold, for the words to remember
# ===========================================================================

const ART_DIR := "res://Graphics/Learn/"
const WORDS := Color("f3f8ff")
const SOFT := Color("bcd6f7")
const LINK := "#8fd3ff"
const SHORT := {"r": "blob-r1", "g": "blob-g1", "b": "blob-b1"}

static var _plots: Dictionary = {}

# A picture by name. Blobs change shape while the color-blind switch is on.
static func art(file: String) -> Texture2D:
	return load(ART_DIR + Sight.picture(file) + ".webp")

static func plot_box(chart: String) -> Rect2:
	if _plots.is_empty():
		_plots = (load(ART_DIR + "plot.json") as JSON).data
	var p: Array = _plots[LearnLines.PLATES.get(chart, chart)]
	return Rect2(p[0], p[1], p[2], p[3])

# ---------------------------------------------------------------------------
#  WORDS
# ---------------------------------------------------------------------------
static func _fill(text: String, icon: int) -> String:
	var re := RegEx.create_from_string("\\{([a-z0-9-]+)\\}")
	var out := text
	for m in re.search_all(text):
		var file: String = SHORT.get(m.get_string(1), m.get_string(1))
		out = out.replace(m.get_string(), "[img=%dx%d]%s%s.webp[/img]" % [icon, icon, ART_DIR, Sight.picture(file)])
	return out

static func rich(text: String, size_px: int, color: Color = WORDS, weight: int = 650) -> RichTextLabel:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.mouse_filter = Control.MOUSE_FILTER_PASS
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rt.add_theme_color_override("default_color", color)
	rt.add_theme_font_override("normal_font", Look.font(weight))
	rt.add_theme_font_override("bold_font", Look.font(900))
	rt.add_theme_font_size_override("normal_font_size", size_px)
	rt.add_theme_font_size_override("bold_font_size", size_px)
	rt.add_theme_constant_override("line_separation", int(size_px * 0.28))
	rt.meta_clicked.connect(func(meta): OS.shell_open(str(meta)))
	var bold: String = "#ffd27a" if color.get_luminance() > 0.5 else "#7a3d00"
	rt.text = _fill(text, int(size_px * 1.6)).replace("[b]", "[b][color=%s]" % bold).replace("[/b]", "[/color][/b]")
	return rt

static func link(words: String, url: String) -> String:
	return "[color=%s][url=%s]%s[/url][/color]" % [LINK, url, words]

static func text(words: String) -> Control:
	return rich(words, 19)

static func note(words: String) -> Control:
	var rt := rich("[center]%s[/center]" % words, 16, SOFT, 700)
	return rt

static func heading(words: String) -> Control:
	var l := Look.title(words, 27)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# The top of a page: big title, optional question, one big picture.
static func opener(title_text: String, question: String, picture: String, size_px: float = 132.0) -> Control:
	var row := _row(24)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var h := Look.title(title_text, 42)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(h)
	if question != "":
		var q := Look.label(question, 21, Look.AMBER, 850)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(q)
	row.add_child(col)
	row.add_child(LearnSprite.make(picture, size_px))
	return row

# The one line to remember. No box: just big friendly type.
static func big(words: String, picture: String = "bulb") -> Control:
	var row := _row(18)
	row.add_child(LearnSprite.make(picture, 96))
	var rt := rich(words, 25, Look.WHITE)
	rt.add_theme_font_override("normal_font", Look.title_font())
	rt.add_theme_font_override("bold_font", Look.title_font())
	rt.add_theme_constant_override("line_separation", 2)
	row.add_child(rt)
	return _padded(row, 10, 10)

# ---------------------------------------------------------------------------
#  PICTURES WITH WORDS
# ---------------------------------------------------------------------------
static func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", gap)
	return row

static func _padded(node: Control, top: int, bottom: int) -> Control:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.add_child(node)
	return m

# A picture with words beside it.
static func beside(picture: String, words: String, on_left: bool = true, size_px: float = 150.0) -> Control:
	var row := _row(22)
	var pic := LearnSprite.make(picture, size_px)
	var rt := rich(words, 19)
	if on_left:
		row.add_child(pic)
		row.add_child(rt)
	else:
		row.add_child(rt)
		row.add_child(pic)
	return row

# Two to four small ideas side by side: [picture, name, words]
static func trio(items: Array, pic: float = 92.0) -> Control:
	var row := _row(20)
	for it in items:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		col.custom_minimum_size.x = 10
		col.add_theme_constant_override("separation", 4)
		var pics := _row(-18)
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		for file in str(it[0]).split(" "):
			var bits := file.split("@")              # "blob-b1@56" sets its own size
			pics.add_child(LearnSprite.make(bits[0], float(bits[1]) if bits.size() > 1 else pic))
		pics.custom_minimum_size.y = pic
		col.add_child(pics)
		var h := Look.label(str(it[1]), 20, Look.WHITE, 900)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(h)
		if str(it[2]) != "":
			var rt := rich("[center]%s[/center]" % it[2], 17)
			rt.size_flags_vertical = Control.SIZE_FILL
			col.add_child(rt)
		row.add_child(col)
	return _padded(row, 4, 4)

# Blobs talking. Each line: [picture, words]. Speakers take turns left, right.
static func chat(lines: Array) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	for i in range(lines.size()):
		var left: bool = i % 2 == 0
		var row := _row(4)
		var who := LearnSprite.make(str(lines[i][0]), 92)
		var says := LearnBubble.make(str(lines[i][1]), left)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if left:
			row.add_child(who)
			row.add_child(says)
			row.add_child(gap)
		else:
			who.flip_h = true
			row.add_child(gap)
			row.add_child(says)
			row.add_child(who)
		col.add_child(row)
	return _padded(col, 4, 4)

# ---------------------------------------------------------------------------
#  BLOBS IN ROWS
# ---------------------------------------------------------------------------
# rows: [label, colors, result]. In colors: r g b = a blob, x + color = a blob
# that just died, n + color = a newborn. An arrow goes between rows.
static func lineup(rows: Array, side: float = 50.0) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	for i in range(rows.size()):
		var row := _row(12)
		var a := Look.label(str(rows[i][0]), 17, SOFT, 800)
		a.custom_minimum_size.x = 112
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(a)
		var blobs := _row(-4)
		blobs.alignment = BoxContainer.ALIGNMENT_CENTER
		var spec: String = rows[i][1]
		var k: int = 0
		while k < spec.length():
			var ch: String = spec[k]
			if ch == "x" or ch == "n":
				k += 1
				var s := LearnSprite.make(("puddle-" if ch == "x" else "blob-") + spec[k] + ("" if ch == "x" else "1"), side)
				blobs.add_child(_halo(s) if ch == "n" else s)
			else:
				blobs.add_child(LearnSprite.make("blob-%s1" % ch, side))
			k += 1
		row.add_child(blobs)
		var b := Look.label(str(rows[i][2]), 19, Look.WHITE, 900)
		b.custom_minimum_size.x = 112
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		col.add_child(row)
		if i < rows.size() - 1:
			var arrow := Look.label("↓", 22, Look.AMBER, 900)
			arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(arrow)
	return col

static func _halo(s: LearnSprite) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.78, 0.35, 0.28)
	st.set_corner_radius_all(16)
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(s)
	return p

static func _mid(words: String, size_px: int, color: Color = Look.WHITE) -> Label:
	var l := Look.label(words, size_px, color, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

static func _named(picture: String, size_px: float, words: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", -2)
	col.add_child(LearnSprite.make(picture, size_px))
	col.add_child(_mid(words, 17))
	return col

# Parent + parent, a coin flip, then one baby.
static func coin_flip() -> Control:
	var row := _row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_named("blob-b1", 112, "parent"))
	row.add_child(_mid("+", 34, Look.AMBER))
	row.add_child(_named("blob-r1", 112, "parent"))
	row.add_child(_mid("→", 34, Look.AMBER))
	row.add_child(_named("coin", 104, "coin flip"))
	row.add_child(_mid("→", 34, Look.AMBER))
	row.add_child(_named("blob-b1", 78, "50%"))
	row.add_child(_mid("or", 20, SOFT))
	row.add_child(_named("blob-r1", 78, "50%"))
	return row

# Every kind of blob in the lab: 3 colors x 3 shapes x 2 eye counts.
static func all_kinds() -> Control:
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 0)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for head in ["", "Round", "Round", "Star", "Star", "Flower", "Flower"]:
		grid.add_child(_mid(head, 16, SOFT))
	for c in [["r", "Red"], ["g", "Green"], ["b", "Blue"]]:
		grid.add_child(_mid(str(c[1]) + "  ", 17))
		for kind in ["blob", "star", "flower"]:
			for eyes in ["1", "3"]:
				grid.add_child(LearnSprite.make("%s-%s%s" % [kind, c[0], eyes], 88, true))
	return grid

# Nine dishes that start the same and end differently.
static func nine_worlds() -> Control:
	var row := _row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var after := "brbgbrrbg"
	for side in range(2):
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 2)
		grid.add_theme_constant_override("v_separation", -14)
		for i in range(9):
			grid.add_child(LearnSprite.make("dish-mix" if side == 0 else "dish-" + after[i], 96))
		col.add_child(grid)
		col.add_child(_mid("Start: nine identical worlds" if side == 0 else "End: 4 blue, 3 red, 2 green", 17))
		row.add_child(col)
		if side == 0:
			var mid := VBoxContainer.new()
			mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mid.add_child(LearnSprite.make("hourglass", 84))
			mid.add_child(_mid("→", 34, Look.AMBER))
			row.add_child(mid)
	return row

# The prize wheel: one slice per blob.
static func wheel() -> Control:
	var row := _row(26)
	row.add_child(LearnSprite.make("wheel", 290))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	for it in [["blob-b1", "8 blue blobs, 8 slices", "67% chance blue takes over"], ["blob-r1", "2 red blobs, 2 slices", "17% chance red takes over"], ["blob-g1", "2 green blobs, 2 slices", "17% chance green takes over"]]:
		var line := _row(12)
		line.add_child(LearnSprite.make(str(it[0]), 66))
		var words := VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", -2)
		words.add_child(Look.label(str(it[2]), 20, Look.WHITE, 900))
		words.add_child(Look.label(str(it[1]), 16, SOFT, 700))
		line.add_child(words)
		col.add_child(line)
	row.add_child(col)
	return row

# ---------------------------------------------------------------------------
#  CHARTS
# ---------------------------------------------------------------------------
static func _percents(p: LearnPicture, size_px: int = 14) -> void:
	for v in [[1.0, "100%"], [0.5, "50%"], [0.0, "0%"]]:
		p.words(str(v[1]), p.on_chart(0.0, float(v[0])) - Vector2(0.012, 0), size_px, SOFT, 1.0)

# What the chart shows, in plain words, sitting right above it.
static func _titled(words: String, chart: Control) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.add_child(_mid(words, 20))
	col.add_child(chart)
	return col

static func chart_six() -> Control:
	var p := LearnPicture.make("six", true)
	_percents(p)
	p.words("generations  →", Vector2(0.066, 0.948), 15, SOFT, 0.0)
	p.words("3 became all blue", p.on_chart(0.86, 0.87), 17, Color("9cc6ff"), 0.5, true)
	p.words("3 became all red", p.on_chart(0.84, 0.13), 17, Color("ff9ea4"), 0.5, true)
	p.pin(LearnSprite.make("blob-b1", 70), Vector2(0.952, 0.16), 0.5, true)
	p.pin(LearnSprite.make("blob-r1", 70), Vector2(0.952, 0.80), 0.5, true)
	return _titled("How much of each population is blue", p)

static func chart_lost() -> Control:
	var p := LearnPicture.make("lost", true)
	_percents(p)
	p.words("generations  →", Vector2(0.066, 0.94), 15, SOFT, 0.0)
	p.words("Up to 94%. Blue looks like a sure thing...", p.on_chart(0.45, 0.80), 17, Look.WHITE, 0.0, true)
	p.words("The last blue blob is gone.\nBlue stays at 0% forever.", p.on_chart(0.82, 0.30), 17, Look.WHITE, 0.5, true)
	p.pin(LearnSprite.make("puddle-b", 62), p.on_chart(0.66, 0.04), 0.5, true)
	return _titled("How much of the population is blue", p)

static func _half(chart: String, head: String, sub: String, top: String, bottom: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.add_child(_mid(head, 21))
	col.add_child(_mid(sub, 16, SOFT))
	var p := LearnPicture.make(chart, true)
	_percents(p, 14)
	p.words("generations  →", Vector2(0.13, 0.945), 14, SOFT, 0.0)
	if top != "":
		p.words(top, p.on_chart(0.72, 0.84), 16, Look.WHITE, 0.5, true)
	if bottom != "":
		p.words(bottom, p.on_chart(0.66, 0.14), 16, Look.WHITE, 0.5, true)
	col.add_child(p)
	return col

static func chart_sizes() -> Control:
	var row := _row(16)
	row.add_child(_half("small", "8 blobs", "Wild swings, over fast", "All settled by\ngeneration 15", ""))
	row.add_child(_half("large", "200 blobs", "Small wiggles, nobody wins yet", "", "Still mixed after 40"))
	return row

static func chart_luck_or_edge() -> Control:
	var row := _row(16)
	row.add_child(_half("drift5", "Drift: red has no edge", "Five runs, all sorts of endings", "", ""))
	row.add_child(_half("sel5", "Selection: red has an edge", "Five runs, one ending", "", "Red won all five"))
	return row

static func chart_parents() -> Control:
	var row := _row(16)
	row.add_child(_half("every20", "All 20 have babies", "It takes a while", "", ""))
	row.add_child(_half("crown3", "Only 3 of the 20 do", "Over in a few generations", "", ""))
	return row

static func chart_families() -> Control:
	var p := LearnPicture.make("families", true)
	for n in [8, 4, 0]:
		p.words(str(n), p.on_chart(0.0, n / 8.0) - Vector2(0.012, 0), 15, SOFT, 1.0)
	p.words("time  →", Vector2(0.066, 0.94), 15, SOFT, 0.0)
	p.words("4 minutes", p.on_chart(1.0, 0.0) + Vector2(0, 0.07), 15, SOFT, 1.0)
	p.words("Half the families are gone\nafter half a minute", p.on_chart(0.17, 0.70), 17, Look.WHITE, 0.0, true)
	p.words("The last two hang on for a long time", p.on_chart(0.62, 0.38), 17, Look.WHITE, 0.5, true)
	return _titled("How many of the 8 families are left", p)

static func chart_hidden() -> Control:
	var p := LearnPicture.make("hidden", true)
	_percents(p)
	p.words("2 minutes  →", Vector2(0.066, 0.94), 15, SOFT, 0.0)
	p.words("Genes that are blue", p.on_chart(0.20, 0.60), 17, Color("8fe3ff"), 0.5, true)
	p.words("Blobs that look blue", p.on_chart(0.46, 0.11), 17, Color("9cc6ff"), 0.5, true)
	p.pin(LearnSprite.make("blob-b1", 58), p.on_chart(0.955, 0.10), 0.5, true)
	p.pin(LearnSprite.make("peek-rb", 58), p.on_chart(0.955, 0.52), 0.5, true)
	return _titled("Blue in one dish of 12 blobs", p)

static func chart_gate() -> Control:
	var p := LearnPicture.make("flow", true)
	_percents(p)
	p.words("time  →", Vector2(0.066, 0.94), 15, SOFT, 0.0)
	for g in [[0.23, "Gate shut: they drift apart"], [0.52, "Gate open"], [0.72, "Gate shut"], [0.93, "Gate open"]]:
		p.words(str(g[1]), Vector2(p.on_chart(float(g[0]), 0.0).x, 0.095), 15, Color("8ff0ac") if "open" in str(g[1]) else Look.WHITE)
	return _titled("How different the two groups are (0% = exactly the same mix)", p)

static func chart_crash() -> Control:
	var p := LearnPicture.make("crash", true)
	p.words("time  →", Vector2(0.066, 0.948), 15, SOFT, 0.0)
	p.words("24", p.on_chart(0.0, 24.0 / 26.0) - Vector2(0.012, 0), 15, SOFT, 1.0)
	p.words("0", p.on_chart(0.0, 0.0) - Vector2(0.012, 0), 15, SOFT, 1.0)
	p.words("CRASH! 4 left,\nand no green", p.on_chart(0.52, 0.62), 18, Look.WHITE, 0.5, true)
	p.words("24 again, but green never came back", p.on_chart(0.985, 1.05), 17, Look.WHITE, 1.0, true)
	return _titled("How many blobs of each color are alive", p)

static func chart_lesson_one() -> Control:
	var p := LearnPicture.make("lesson1", true)
	_percents(p)
	p.words("generations  →", Vector2(0.066, 0.945), 15, SOFT, 0.0)
	p.words("Green is gone", p.on_chart(0.47, 1.06), 16, Color("8ff0ac"), 0.5, true)
	p.pin(LearnSprite.make("blob-b1", 74), Vector2(0.952, 0.44), 0.5, true)
	p.words("Blue\nwins", Vector2(0.952, 0.66), 17, Look.WHITE, 0.5, true)
	return _titled("Share of each color", p)

static func chart_tracker() -> Control:
	var p := LearnPicture.make("tracker", true)
	var i: int = 0
	for it in [["r", "Red", "42%"], ["g", "Green", "33%"], ["b", "Blue", "25%"]]:
		var y: float = p.on_chart(0.0, 1.0 - (float(i) + 0.5) / 3.0).y
		p.pin(LearnSprite.make("blob-%s1" % it[0], 46), Vector2(0.036, y), 0.5)
		p.words(str(it[1]), Vector2(0.069, y), 16, Look.WHITE, 0.0)
		p.words(str(it[2]), Vector2(0.945, y), 21, Look.AMBER if i == 0 else Look.WHITE, 0.5)
		i += 1
	return p

# ---------------------------------------------------------------------------
#  STORY PICTURES
# ---------------------------------------------------------------------------
static func _steps(picture: String, names: Array) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.add_child(LearnPicture.make(picture, false))
	var row := _row(10)
	for i in range(names.size()):
		var rt := rich("[center][b]%d.[/b] %s[/center]" % [i + 1, names[i]], 17)
		rt.size_flags_vertical = Control.SIZE_FILL
		row.add_child(rt)
	col.add_child(row)
	return col

static func story_bottleneck() -> Control:
	return _steps("bottleneck", ["Every color, 12 blobs in all.", "A crash! Only 3 survive, and none is green.", "12 again, but green is gone for good."])

static func story_founder() -> Control:
	return _steps("founder", ["The mainland has every color.", "Three leave by chance, and none is green.", "So their new island has no green at all."])

static func story_disaster() -> Control:
	return LearnPicture.make("disaster", false)

# ---------------------------------------------------------------------------
#  LINKS
# ---------------------------------------------------------------------------
static func links(items: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	for it in items:
		var b := Look.button(str(it[0]), Vector2(0, 44), 16)
		b.pressed.connect(func(): OS.shell_open(str(it[1])))
		flow.add_child(b)
	return flow
