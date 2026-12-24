class_name LabGraph
extends Control

# ===========================================================================
#  LAB GRAPH
#  Each color's share of the population over time. Nothing is ever dropped: as
#  the run gets longer the whole line squeezes left to fit.
#  Move the mouse over it to read any moment.
# ===========================================================================

const LEFT := 38.0
const RIGHT := 16.0
const TOP := 12.0
const BOTTOM := 21.0

var samples: Array = []          # [{ "t": seconds, "pct": [..] }]
var marks: Array = []            # [{ "t": seconds, "text": "" }]
var colors: Array = LabUI.TINTS
var grow_until := 9.0            # nobody can breed before this
var max_time := 20.0
var bands: Array = []            # [{ "from": t, "to": t, "color": c }] shaded behind the lines
var top_value := 100.0           # the value at the top of the plot
var unit := "%"
var guide := -1.0                # a dashed level to compare the line with
var guide_words := ""
var _heads: Array = []
var _mouse := -1.0
var _box := LabUI.inset(12)

static func make(high: float, tints: Array = LabUI.TINTS, heads: Array = ["blob-r1", "blob-g1", "blob-b1", "blob-y1"]) -> LabGraph:
	var g := LabGraph.new()
	g.custom_minimum_size = Vector2(0, high)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.colors = tints
	for h in heads:
		g._heads.append(LearnKit.art(str(h)) if str(h) != "" else null)
	return g

func _ready() -> void:
	mouse_exited.connect(func():
		_mouse = -1.0
		queue_redraw())

func add_sample(t: float, pcts: Array) -> void:
	samples.append({"t": t, "pct": pcts.duplicate()})
	max_time = maxf(max_time, t)
	queue_redraw()

func clear_samples() -> void:
	samples.clear()
	marks.clear()
	bands.clear()
	guide = -1.0
	max_time = 20.0
	queue_redraw()

func add_mark(t: float, text: String = "") -> void:
	marks.append({"t": t, "text": text})
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position.x
		queue_redraw()

func _plot() -> Rect2:
	return Rect2(LEFT, TOP, size.x - LEFT - RIGHT, size.y - TOP - BOTTOM)

func _spot(p: Rect2, t: float, v: float) -> Vector2:
	return Vector2(p.position.x + p.size.x * t / max_time, p.end.y - p.size.y * clampf(v / top_value, 0.0, 1.0))

func _draw() -> void:
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	var p := _plot()
	if p.size.x < 20 or p.size.y < 12:
		return
	var f := Look.font(750)
	var lines: int = 4 if p.size.y > 70.0 else 2
	for i in range(lines + 1):
		var y: float = p.end.y - p.size.y * float(i) / float(lines)
		draw_line(Vector2(p.position.x, y), Vector2(p.end.x, y), Color(0.62, 0.80, 1.0, 0.30 if i == 0 else 0.12), 1.0)
		var v := "%d%s" % [int(top_value * float(i) / float(lines)), unit]
		draw_string(f, Vector2(0, y + 4), v, HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 6, 11, Look.DIM)
	for b in bands:
		var x0 := _spot(p, minf(b["from"], max_time), 0).x
		var x1 := _spot(p, minf(b["to"], max_time), 0).x
		draw_rect(Rect2(x0, p.position.y, x1 - x0, p.size.y), b["color"])
	# growing up: nobody can have babies yet
	if grow_until > 0.0:
		var gx: float = minf(p.size.x, p.size.x * grow_until / max_time)
		draw_rect(Rect2(p.position, Vector2(gx, p.size.y)), Color(1.0, 0.78, 0.36, 0.12))
		if gx > 58.0:
			draw_string(f, Vector2(p.position.x + 5, p.position.y + 12), "growing up", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.84, 0.5, 0.95))
	draw_string(f, Vector2(p.position.x, size.y - 6), "0:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Look.DIM)
	draw_string(f, Vector2(p.end.x - 60, size.y - 6), LabUI.clock(max_time), HORIZONTAL_ALIGNMENT_RIGHT, 60, 11, Look.DIM)
	for m in marks if marks.size() <= 24 else []:      # hundreds of lines would hide the graph
		var x: float = _spot(p, float(m["t"]), 0).x
		draw_dashed_line(Vector2(x, p.position.y), Vector2(x, p.end.y), Color("ffb03c"), 2.0, 5.0)
		if str(m["text"]) != "":
			draw_string(f, Vector2(x - 40, size.y - 6), str(m["text"]), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color("ffc85c"))
	if guide >= 0.0:
		var gy: float = _spot(p, 0, guide).y
		draw_dashed_line(Vector2(p.position.x, gy), Vector2(p.end.x, gy), Color("8fe59a"), 2.0, 7.0)
		# what it means stands in the top corner, where the line seldom goes
		var gw := f.get_string_size(guide_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_dashed_line(Vector2(p.end.x - gw - 34, p.position.y + 7), Vector2(p.end.x - gw - 8, p.position.y + 7), Color("8fe59a"), 2.0, 6.0)
		draw_string(f, Vector2(p.end.x - gw - 3, p.position.y + 11), guide_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("a9efb2"))
	if samples.is_empty():
		return
	var n: int = (samples[0]["pct"] as Array).size()
	var stride: int = maxi(1, samples.size() / 260)
	for c in range(n):
		var pts := PackedVector2Array()
		var i := 0
		while i < samples.size():
			pts.append(_spot(p, samples[i]["t"], samples[i]["pct"][c]))
			i += stride
		pts.append(_spot(p, samples[-1]["t"], samples[-1]["pct"][c]))
		if pts.size() < 2:
			continue
		var col: Color = colors[c]
		draw_polyline(pts, Color(0, 0.02, 0.08, 0.55), 6.0, true)
		draw_polyline(pts, col, 3.2, true)
	for c in range(n):
		if c < _heads.size() and _heads[c] != null:
			var at := _spot(p, samples[-1]["t"], samples[-1]["pct"][c])
			draw_texture_rect(_heads[c], Rect2(at - Vector2(11, 14), Vector2(24, 24)), false)
	if _mouse > p.position.x and _mouse < p.end.x and samples.size() > 1:
		_read_out(p, f, n)

func _read_out(p: Rect2, f: Font, n: int) -> void:
	var t: float = (_mouse - p.position.x) / p.size.x * max_time
	var best: Dictionary = samples[0]
	for s in samples:
		if absf(float(s["t"]) - t) < absf(float(best["t"]) - t):
			best = s
	var x: float = _spot(p, best["t"], 0).x
	draw_line(Vector2(x, p.position.y), Vector2(x, p.end.y), Color(1, 1, 1, 0.5), 1.0)
	var w := 58.0
	var bx: float = x + 6.0 if x + w + 8.0 < size.x else x - w - 6.0
	var box := Look.glass(8, Color(0.03, 0.11, 0.27, 0.96))
	box.shadow_size = 0
	draw_style_box(box, Rect2(bx, p.position.y, w, 17.0 + 15.0 * float(n)))
	draw_string(f, Vector2(bx, p.position.y + 13), LabUI.clock(best["t"]), HORIZONTAL_ALIGNMENT_CENTER, w, 11, Look.DIM)
	for c in range(n):
		draw_string(Look.font(900), Vector2(bx, p.position.y + 27 + 15 * c), "%d%s" % [int(round(best["pct"][c])), unit], HORIZONTAL_ALIGNMENT_CENTER, w, 12, (colors[c] as Color).lightened(0.25))
