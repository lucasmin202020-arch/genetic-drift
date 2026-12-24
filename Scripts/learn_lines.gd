class_name LearnLines
extends Control

# ===========================================================================
#  LEARN LINES
#  The thin glowing lines on the Learn charts. A small blob rides the tip of
#  every line while it is being drawn. Point at a line to pick it out of the
#  bunch and read what happened to it.
#  The numbers are real simulation runs (Graphics/Learn/lines.json).
# ===========================================================================

const BLUE := Color("5aa2ff")
const RED := Color("ff5c69")
const PALE := Color("c9dcfb")
const GOLD := Color("ffc24d")
const FROST := Color("8fe3ff")
# charts that borrow the empty plate of another one
const PLATES := {"every20": "small", "crown3": "small", "families": "lost", "hidden": "lost"}
const NO_WINNER := ["flow", "families", "hidden"]      # these lines just run on to the end
const REACH := 26.0                     # how close the mouse has to be, in px

static var _all: Dictionary = {}

var chart := ""
var runs: Array = []
var plot := Rect2()
var part := 0.0                         # how much is drawn, 0 to 1
var _near := -1
var _riders := {"blob-b1": load(LearnKit.ART_DIR + "blob-b1.webp"), "blob-r1": load(LearnKit.ART_DIR + "blob-r1.webp")}
var _at := 0                            # the step under the mouse

static func _data() -> Dictionary:
	if _all.is_empty():
		_all = (load(LearnKit.ART_DIR + "lines.json") as JSON).data
	return _all

static func has(picture: String) -> bool:
	return _data().has(picture)

func show_chart(picture: String) -> void:
	chart = picture
	runs = _data()[picture]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _spot(run: Array, i: int) -> Vector2:
	return Vector2(plot.position.x + plot.size.x * float(i) / float(run.size() - 1), plot.end.y - plot.size.y * float(run[i]))

# The step where a run is over: everybody has it, or nobody does.
func _end_of(run: Array) -> int:
	if chart not in NO_WINNER:
		for i in range(run.size()):
			if run[i] <= 0.0 or run[i] >= 1.0:
				return i
	return run.size() - 1

func _color(run: Array) -> Color:
	var last: float = run[-1]
	match chart:
		"flow", "families": return GOLD
		"hidden": return BLUE if run == runs[0] else FROST
		"small", "large", "lost", "every20", "crown3": return BLUE
		"drift5", "sel5": return RED if last >= 1.0 or chart == "sel5" else (BLUE if last <= 0.0 else PALE)
	return BLUE if last >= 1.0 else RED

func _rider(run: Array) -> String:
	if chart in NO_WINNER:
		return ""
	return {BLUE: "blob-b1", RED: "blob-r1"}.get(_color(run), "")

func point_at(p: Vector2) -> void:
	var was := [_near, _at]
	_near = -1
	var best := REACH
	if part >= 1.0:
		for r in range(runs.size()):
			var run: Array = runs[r]
			for i in range(1, _end_of(run) + 1):
				var d := Geometry2D.get_closest_point_to_segment(p, _spot(run, i - 1), _spot(run, i)).distance_to(p)
				if d < best:
					best = d
					_near = r
					_at = i
	if [_near, _at] != was:
		z_index = 1 if _near >= 0 else 0      # the note goes over the words
		queue_redraw()

func _words() -> String:
	var run: Array = runs[_near]
	var last: float = run[-1]
	var pct := int(round(float(run[_at]) * 100.0))
	if chart == "flow":
		return "%d%% different" % pct
	if chart == "families":
		return "After %d seconds: %.1f of 8 families left" % [_at * 10, float(run[_at]) * 8.0]
	if chart == "hidden":
		return "After %d seconds: %d%% %s" % [_at * 3, pct, "of the blobs look blue" if _near == 0 else "of the genes are blue"]
	var who := "Blue" if chart in ["six", "small", "large", "lost", "every20", "crown3"] else "Red"
	var over := _end_of(run)
	var line := "Generation %d: %s has %d%%" % [_at, who.to_lower(), pct]
	if last >= 1.0:
		return line + "\n%s took over in generation %d" % [who, over]
	if last <= 0.0:
		return line + "\n%s was lost in generation %d" % [who, over]
	return line + "\nNobody won yet"

func _draw() -> void:
	if plot.size.x < 10.0:
		return
	var thick := clampf(size.x / 230.0, 1.8, 3.2)
	if chart == "large":
		thick *= 0.85
	for r in range(runs.size()):
		if r != _near:
			_draw_run(runs[r], thick, 1.0 if _near < 0 else 0.22)
	if _near >= 0:
		_draw_run(runs[_near], thick * 1.35, 1.0)
		var p := _spot(runs[_near], _at)
		draw_circle(p, 5.5, Color.WHITE, true, -1.0, true)
		draw_circle(p, 3.6, _color(runs[_near]), true, -1.0, true)
		_draw_words(p)

func _draw_run(run: Array, thick: float, fade: float) -> void:
	var last := _end_of(run)
	var reach: float = part * float(run.size() - 1)
	var line := PackedVector2Array()
	for i in range(mini(int(reach), last) + 1):
		line.append(_spot(run, i))
	if int(reach) < last:
		var i := int(reach)
		line.append(_spot(run, i).lerp(_spot(run, i + 1), reach - float(i)))
	if part <= 0.0 or line.size() < 2:
		return
	var c := _color(run)
	if chart == "lost" and reach > last:             # gone, and it stays gone
		var to := Vector2(plot.position.x + plot.size.x * part, plot.end.y)
		draw_dashed_line(_spot(run, last), to, Color("8fa5cc", 0.9 * fade), thick, 7.0, true, true)
	for g in [[7.0, 0.035], [5.2, 0.045], [3.6, 0.06], [2.2, 0.10]]:
		draw_polyline(line, Color(c, g[1] * fade), thick * g[0], true)
	draw_polyline(line, Color(c, fade), thick, true)
	for i in range(1, line.size() if fade == 1.0 else 0):      # round corners
		draw_circle(line[i], thick * 0.5, Color(c, fade), true, -1.0, true)
	var tip := line[-1]
	var art := _rider(run)
	var riding: bool = part < 1.0 and reach < float(last)
	if art != "" and (riding or chart not in ["large", "lost", "every20"]):
		var side := clampf(size.x / 30.0, 15.0, 24.0) * (1.25 if riding else 1.0)
		var bob := sin(reach * 2.4) * 1.5 if riding else 0.0
		draw_circle(tip, side * 0.62, Color(c, 0.16 * fade), true, -1.0, true)
		draw_texture_rect(_riders[art], Rect2(tip - Vector2(side, side) * 0.5 + Vector2(0, bob), Vector2(side, side)), false, Color(1, 1, 1, fade))
	else:
		draw_circle(tip, thick * 1.5, Color(1, 1, 1, fade), true, -1.0, true)

func _draw_words(p: Vector2) -> void:
	var f := Look.font(800)
	var lines := _words().split("\n")
	var wide := 0.0
	for l in lines:
		wide = maxf(wide, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	var box := Vector2(wide + 22.0, 12.0 + 18.0 * lines.size())
	var at := Vector2(clampf(p.x - box.x * 0.5, 4.0, size.x - box.x - 4.0), p.y - box.y - 14.0)
	if at.y < 2.0:
		at.y = p.y + 16.0
	var back := Look.glass(10, Color("0b2350", 0.96))
	back.shadow_size = 0
	draw_style_box(back, Rect2(at, box))
	for i in range(lines.size()):
		draw_string(f, at + Vector2(11, 20 + 18 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Look.WHITE if i == 0 else Look.AMBER)
