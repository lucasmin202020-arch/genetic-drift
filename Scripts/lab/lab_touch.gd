class_name LabTouch
extends Node2D

# ===========================================================================
#  LAB TOUCH
#  Point at a blob to see its card. Click it and the card stays, even while the
#  blob runs around. Click it again, or an empty spot, to let go.
#  Works while the lab is paused too.
# ===========================================================================

const REACH := 24.0              # small blobs are still easy to hit
const CARD := Vector2(214, 128)
const HL := Color("ffd34d")
const SHAPES := ["Round", "Star", "Flower"]

var lab: DriftLab
var pinned = null
var hovered = null
var show_all := false            # shape and eyes too, or just color
var _font: Font
var _pics: Dictionary = {}

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	_font = Look.font(800)

func clear() -> void:
	pinned = null
	hovered = null

func blob_at(p: Vector2):
	var best = null
	var best_d := INF
	for b in lab.blobs:
		if not is_instance_valid(b) or b.is_dying:
			continue
		var d: float = p.distance_to(b.global_position)
		if d <= maxf(REACH, b.view_radius()) and d < best_d:
			best_d = d
			best = b
	return best

func _process(_delta: float) -> void:
	if pinned != null and (not is_instance_valid(pinned) or pinned.is_dying):
		pinned = null
	hovered = null
	if lab.can_touch() and get_viewport().gui_get_hovered_control() == null:
		hovered = blob_at(get_global_mouse_position())
	queue_redraw()

# Space pauses every lab, whatever button was clicked last.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE and lab.can_pause():
		lab.toggle_pause()
		get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if not lab.can_touch():
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var hit = blob_at(get_global_mouse_position())
		if hit == null and lab.lab.poke_prop(get_global_mouse_position()):
			return
		if hit != null and hit.view:
			hit.view.pop(1.1)
		pinned = null if hit == pinned else hit

func _draw() -> void:
	var b = pinned if pinned != null else hovered
	if b == null or not is_instance_valid(b):
		return
	var at: Vector2 = b.global_position
	var r: float = b.view_radius()
	# a ring lying on the dish floor
	var foot := at + Vector2(0, r * 0.32)
	draw_set_transform(foot, 0.0, Vector2(1.0, sin(LabView.TILT)))
	draw_arc(Vector2.ZERO, r * 1.35, -0.22 * PI, 1.22 * PI, 48, Color(HL, 0.95 if pinned != null else 0.6), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var area := lab.touch_area()
	var family: bool = b.has_meta("gen")
	var card := CARD + (Vector2(0, 76 if family else 40) if show_all else Vector2.ZERO)
	var right: bool = at.x < area.get_center().x
	var pos := Vector2(at.x + r + 34 if right else at.x - r - 34 - card.x, at.y - card.y * 0.5)
	pos.x = clampf(pos.x, area.position.x + 6, area.end.x - card.x - 6)
	pos.y = clampf(pos.y, area.position.y + 6, area.end.y - card.y - 6)
	var s := Look.glass(14, Color(0.03, 0.12, 0.29, 0.95))
	if pinned != null:
		s.border_color = Look.AMBER
		s.set_border_width_all(2)
	var near := Vector2(pos.x if right else pos.x + card.x, clampf(at.y, pos.y + 16, pos.y + card.y - 16))
	draw_line(at + (near - at).normalized() * r, near, Color(HL, 0.8), 2.0, true)
	draw_style_box(s, Rect2(pos, card))
	draw_texture_rect(_picture(b), Rect2(pos + Vector2(6, (card.y - 84) * 0.5), Vector2(84, 84)), false)
	var x := pos.x + 96
	var y := pos.y + 28
	var tint: Color = LabUI.TINTS[b.color_trait]
	draw_string(Look.title_font(), Vector2(x, y), LabUI.NAMES[b.color_trait], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint.lightened(0.25))
	y += 21
	if show_all:
		draw_string(_font, Vector2(x, y), SHAPES[b.shape_trait], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Look.WHITE)
		draw_string(_font, Vector2(x, y + 19), "%d eye%s" % [b.eye_count, "" if b.eye_count == 1 else "s"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Look.WHITE)
		y += 40
	if family:
		var kids: int = b.get_meta("kids")
		draw_string(_font, Vector2(x, y), "Generation %d" % b.get_meta("gen"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)
		draw_string(_font, Vector2(x, y + 17), "%d child%s" % [kids, "" if kids == 1 else "ren"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)
		y += 37
	var stage := "Grown up" if b.is_mature else "Growing: %ds to go" % int(ceil(b.maturation_time - b.age))
	draw_string(_font, Vector2(x, y), stage, HORIZONTAL_ALIGNMENT_LEFT, card.x - 100, 13, Look.TEXT)
	y += 12
	if lab.blobs_age():
		var left: float = maxf(0.0, b.lifespan - b.age)
		var part: float = clampf(left / b.lifespan, 0.0, 1.0)
		var tube := Rect2(x, y, card.x - 110, 11)
		draw_style_box(LabUI.inset(6), tube)
		var jelly := StyleBoxFlat.new()
		jelly.set_corner_radius_all(4)
		jelly.bg_color = Color("ff6a5e") if left < 5.0 else (Color("ffc24a") if left < 12.0 else Color("6fd87a"))
		draw_style_box(jelly, Rect2(tube.position + Vector2(2, 2), Vector2(maxf(5.0, (tube.size.x - 4) * part), 7)))
		draw_string(_font, Vector2(x, y + 27), "%.1f seconds left" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)
	else:
		draw_string(_font, Vector2(x, y + 10), "Never gets old here", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)

func _picture(b) -> Texture2D:
	var key := "%s-%s%d" % [LabView.KIND_KEYS[Sight.kind(b.color_trait, b.shape_trait)], LabView.COLOR_KEYS[b.color_trait], b.eye_count]
	if not _pics.has(key):
		_pics[key] = load(LearnKit.ART_DIR + key + ".webp")
	return _pics[key]
