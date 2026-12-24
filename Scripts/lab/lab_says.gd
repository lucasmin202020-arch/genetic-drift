class_name LabSays
extends HBoxContainer

# A little blob that talks you through the run. The bubble is exactly as tall
# as its words.

const PAPER := Color("eaf3ff")

var _who: LearnSprite
var _bubble: PanelContainer
var _words: RichTextLabel
var _last := ""

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	visible = false
	_who = LearnSprite.make("blob-b2", 54)
	_who.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_who)
	_bubble = PanelContainer.new()
	_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := StyleBoxFlat.new()
	s.bg_color = PAPER
	s.set_corner_radius_all(15)
	s.content_margin_left = 13
	s.content_margin_right = 11
	s.content_margin_top = 8
	s.content_margin_bottom = 9
	s.expand_margin_left = -4
	_bubble.add_theme_stylebox_override("panel", s)
	_bubble.draw.connect(_tail)
	add_child(_bubble)
	_words = LearnKit.rich("", 14, Color("0b2350"), 750)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override("line_separation", 1)
	_bubble.add_child(_words)

# A flatter one, for a narrow strip.
func small() -> void:
	_who.custom_minimum_size = Vector2(46, 46)
	_who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	for c in [self, _who, _bubble]:          # clicks go through to the dish
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _tail() -> void:
	var y := _bubble.size.y - 22.0
	_bubble.draw_colored_polygon(PackedVector2Array([Vector2(6, y - 9), Vector2(-7, y + 6), Vector2(6, y + 5)]), PAPER)

func say(text: String, who: String = "") -> void:
	visible = text != ""
	if text == _last:
		return
	# a countdown inside the same sentence shouldn't make the blob jump
	var fresh := _shape(text) != _shape(_last)
	_last = text
	_words.text = LearnKit._fill(text, 20).replace("[b]", "[b][color=#8a4300]").replace("[/b]", "[/color][/b]")
	if who != "":
		_who.show_picture(who)
	if fresh and is_inside_tree():
		_who.poke()
		_bubble.modulate.a = 0.0
		create_tween().set_ignore_time_scale(true).tween_property(_bubble, "modulate:a", 1.0, 0.25)

static func _shape(t: String) -> String:
	var re := RegEx.create_from_string("[0-9]+")
	return re.sub(t, "#", true)
