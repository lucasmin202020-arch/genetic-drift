class_name LabUI
extends RefCounted

# ===========================================================================
#  LAB UI
#  Small shared pieces for every lesson, event and the Sandbox: icon buttons,
#  headings, tape labels. The bigger pieces have their own files:
#  lab_slider.gd, lab_bar.gd, lab_graph.gd, lab_panel.gd.
#  Fonts and colors come from look.gd, so the labs match the menus.
# ===========================================================================

const ART := "res://Graphics/Lab/"
const NAMES := ["Red", "Green", "Blue", "Gold"]
const TINTS := [Color("ff5a58"), Color("58cf63"), Color("5596ff"), Color("ffc93c")]
const BLOB_PICS := ["blob-r1", "blob-g1", "blob-b1", "blob-y1"]
const GROOVE := Color(0.0, 0.035, 0.11, 0.72)
const MARKER_FONT := "res://Fonts/PermanentMarker.ttf"

static func icon(file: String) -> Texture2D:
	return load(ART + "i-%s.png" % file)

static func picture(file: String, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(file)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# A glass button with a Blender icon. Leave text empty for a square one.
static func icon_button(file: String, text: String, tip: String, size_px: int = 15, high: float = 40.0) -> Button:
	var b := Look.button(text, Vector2(high, high), size_px)
	b.icon = icon(file)
	b.tooltip_text = tip
	b.add_theme_constant_override("icon_max_width", int(high * 0.62))
	b.add_theme_constant_override("h_separation", 6)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
	for slot in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(str(slot)).duplicate()
		s.set_corner_radius_all(13)
		s.content_margin_left = 7
		s.content_margin_right = 9 if text != "" else 7
		s.content_margin_top = 4
		s.content_margin_bottom = 4
		s.shadow_size = 3
		s.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override(str(slot), s)
	boing(b)
	return b

# Any button gets the same little squash when pressed.
static func boing(b: BaseButton) -> void:
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween().set_ignore_time_scale(true)
		tw.tween_property(b, "scale", Vector2(1.05, 0.90), 0.05)
		tw.tween_property(b, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))

static func heading(text: String, size_px: int = 18) -> Label:
	var l := Look.label(text, size_px, Look.WHITE)
	l.add_theme_font_override("font", Look.title_font())
	return l

static func wrapped(text: String, size_px: int, color: Color = Look.TEXT, weight: int = 650) -> Label:
	var l := Look.label(text, size_px, color, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func row(gap: int = 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", gap)
	return r

static func column(gap: int = 8) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_constant_override("separation", gap)
	return c

static func spring() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func gap(w: float, h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

# A dark inset plate, for things that sit "in" a panel.
static func inset(radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = GROOVE
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	s.border_color = Color(0.62, 0.80, 1.0, 0.20)
	return s

static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

# A small table. Cells are words, or a Control that is already built.
static func table(head: Array, rows: Array, size_px: int = 15) -> Control:
	var grid := GridContainer.new()
	grid.columns = head.size()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 0)
	for h in head:
		var l := Look.label(str(h), size_px - 2, Look.DIM, 750)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if str(h) != "" else Control.SIZE_FILL
		grid.add_child(l)
	for r in rows:
		for cell in r:
			if cell is Control:
				grid.add_child(cell)
			else:
				var l := Look.label(str(cell), size_px, Look.WHITE, 850)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				grid.add_child(l)
	return grid

static func blob_picture(color_idx: int, side: float) -> LearnSprite:
	return LearnSprite.make(BLOB_PICS[color_idx], side)
