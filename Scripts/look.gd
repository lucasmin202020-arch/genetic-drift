class_name Look
extends RefCounted

# ===========================================================================
#  LOOK
#  The shared style for every menu, so they all match the landing page:
#  deep blue lab glass, chunky title font, amber main buttons.
#  Change a color or a font size rule here and every menu follows.
#
#  The pictures in res://Graphics/Menu/ were rendered in Blender.
# ===========================================================================

const TITLE_FONT_PATH := "res://Fonts/BagelFatOne.ttf"
const TEXT_FONT_PATH := "res://Fonts/Nunito.ttf"
const ART_DIR := "res://Graphics/Menu/"

const AMBER := Color("ffc85c")
const AMBER_FILL := Color("ffbe48")
const AMBER_LIP := Color("b8740f")
const INK := Color("2b1900")               # text on amber
const WHITE := Color(1, 1, 1)
const TEXT := Color("e6f1ff")
const DIM := Color("a9c6ea")
const NAVY := Color("03204c")
const GLASS := Color(0.035, 0.135, 0.31, 0.86)
const GLASS_HOT := Color(0.065, 0.215, 0.44, 0.92)
const EDGE := Color(0.62, 0.80, 1.0, 0.30)

static var _weights: Dictionary = {}

# ---------------------------------------------------------------------------
#  FONTS
# ---------------------------------------------------------------------------
static func title_font() -> Font:
	return load(TITLE_FONT_PATH)

static func font(weight: int) -> Font:
	if not _weights.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load(TEXT_FONT_PATH)
		var ts: TextServer = TextServerManager.get_primary_interface()
		fv.variation_opentype = {ts.name_to_tag("wght"): float(weight)}
		_weights[weight] = fv
	return _weights[weight]

static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font(550)
	th.default_font_size = 16
	th.set_font("bold_font", "RichTextLabel", font(800))
	return th

static func label(text: String, size_px: int, color: Color = TEXT, weight: int = 550) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l

# Page titles: the landing page's font, with its soft blue lower edge.
static func title(text: String, size_px: int) -> Label:
	var l := label(text, size_px, WHITE)
	l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_shadow_color", Color("7fb0dd"))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(2, int(size_px * 0.055)))
	return l

# ---------------------------------------------------------------------------
#  BACKGROUND
# ---------------------------------------------------------------------------
# Adds the lab picture behind everything, plus slow bubbles.
static func add_backdrop(page: Control, picture: String = "backdrop.webp") -> void:
	var art := TextureRect.new()
	art.texture = load(ART_DIR + picture)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(art)
	page.add_child(MenuBubbles.new())

# ---------------------------------------------------------------------------
#  PICTURES
# ---------------------------------------------------------------------------
# A picture that fills its space. The rounded corners are part of the file.
static func picture(file: String, min_size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(ART_DIR + file)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = min_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# ---------------------------------------------------------------------------
#  PANELS AND BUTTONS
# ---------------------------------------------------------------------------
static func glass(radius: int = 20, fill: Color = GLASS) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	s.border_color = EDGE
	s.shadow_color = Color(0, 0.05, 0.15, 0.40)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 7)
	return s

# main = the one amber button on a page. Everything else is a glass button.
static func button(text: String, min_size: Vector2, size_px: int, main: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font(850 if main else 750))
	b.add_theme_font_size_override("font_size", size_px)
	var ink: Color = INK if main else WHITE
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(str(slot), ink)
	b.add_theme_stylebox_override("normal", _button_style(main, false, false))
	b.add_theme_stylebox_override("hover", _button_style(main, true, false))
	b.add_theme_stylebox_override("pressed", _button_style(main, true, true))
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_corner_radius_all(18)
	ring.set_border_width_all(2)
	ring.border_color = Color(1, 1, 1, 0.85)
	b.add_theme_stylebox_override("focus", ring)
	return b

static func _button_style(main: bool, hot: bool, down: bool) -> StyleBoxFlat:
	var s := glass(16, GLASS_HOT if hot else GLASS)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if main:
		s.bg_color = AMBER_FILL.lightened(0.18) if hot else AMBER_FILL
		s.set_border_width_all(0)
		s.border_width_bottom = 1 if down else 5
		s.border_color = AMBER_LIP
		s.content_margin_top = 11 if down else 7
		s.content_margin_bottom = 9 if down else 13
	return s

# Makes a whole glass card clickable, with the lift every menu card has.
static func make_card(min_size: Vector2, on_press: Callable) -> Button:
	var card := Button.new()
	card.custom_minimum_size = min_size
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var style := glass()
	for slot in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(str(slot), style)
	card.pressed.connect(on_press)
	var lift := func(on: bool) -> void:
		card.pivot_offset = card.size * 0.5
		var grow: float = 1.0 + 9.0 / maxf(card.size.x, 1.0)
		var tw := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE * (grow if on else 1.0), 0.18)
		tw.tween_property(style, "bg_color", GLASS_HOT if on else GLASS, 0.18)
		tw.tween_property(style, "border_color", AMBER if on else EDGE, 0.18)
		tw.tween_property(style, "shadow_size", 24 if on else 12, 0.18)
	card.mouse_entered.connect(lift.bind(true))
	card.mouse_exited.connect(lift.bind(false))
	card.focus_entered.connect(lift.bind(true))
	card.focus_exited.connect(lift.bind(false))
	return card

# The tall picture cards on Modes and Learn.
static func picture_card(art: String, heading: String, blurb: String, footer: String, card_size: Vector2, on_press: Callable) -> Button:
	var card := make_card(card_size, on_press)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	col.add_child(picture(art, Vector2(0, card_size.x / 2.2)))

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + str(side), 20)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 16)
	col.add_child(pad)

	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 6)
	pad.add_child(words)
	var h := label(heading, 23, WHITE)
	h.add_theme_font_override("font", title_font())
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(h)
	var b := label(blurb, 15, TEXT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_child(b)
	var foot := label(footer, 14, AMBER, 800)
	words.add_child(foot)
	card.set_meta("footer", foot)
	return card

# A green tick on the corner of a card that is finished.
static func badge(card: Control, on: bool) -> void:
	var old := card.get_node_or_null("Badge")
	if old:
		old.visible = on
		return
	if not on:
		return
	var t := TextureRect.new()
	t.name = "Badge"
	t.texture = load("res://Graphics/Lab/i-check.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	t.offset_left = -50
	t.offset_right = -10
	t.offset_top = 10
	t.offset_bottom = 50
	card.add_child(t)

# Fade and grow a list of controls in, one after another.
static func play_in(owner: Node, items: Array) -> void:
	var tw := owner.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in range(items.size()):
		var c: Control = items[i]
		c.modulate.a = 0.0
		tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(0.05 * float(i))
