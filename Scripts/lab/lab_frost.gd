class_name LabFrost
extends Node2D

# ===========================================================================
#  LAB FROST
#  A cold snap: the whole dish turns white with frost, snowflakes drift down,
#  and it clears again. Only a picture, it decides nothing.
# ===========================================================================

const LIFE := 3.2

var dish: LabDish
var _age := 0.0
var _flakes: Array = []

static func over(parent: Node, on_dish: LabDish) -> LabFrost:
	var f := LabFrost.new()
	f.dish = on_dish
	f.z_index = 40
	parent.add_child(f)
	return f

func _ready() -> void:
	for i in range(46):
		_flakes.append({"p": dish.random_point(10.0) - Vector2(0, randf_range(60, 200)), "s": randf_range(4.0, 11.0),
			"v": Vector2(randf_range(-16, 16), randf_range(60, 120)), "a": randf() * TAU, "w": randf_range(-1.5, 1.5), "wait": randf() * 0.7})

func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_age += dt
	if _age > LIFE:
		queue_free()
		return
	for f in _flakes:
		if _age > f["wait"]:
			f["p"] += (f["v"] + Vector2(sin(_age * 3.0 + f["a"]) * 22.0, 0)) * dt
			f["a"] += f["w"] * dt
	queue_redraw()

func _draw() -> void:
	var on := smoothstep(0.0, 0.25, _age) * (1.0 - smoothstep(0.7, 2.4, _age))
	var spread := smoothstep(0.0, 0.45, _age)
	var pts := dish.outline(-4.0)
	for i in range(pts.size()):
		pts[i] = dish.center + (pts[i] - dish.center) * spread
	if spread > 0.08 and on > 0.01:
		var hue := PackedColorArray()
		for p in pts:
			hue.append(Color(0.90, 0.97, 1.0, 0.62 * on))
		# clear in the middle, thick at the rim, like a window in winter
		for i in range(pts.size() - 1):
			draw_polygon(PackedVector2Array([dish.center, pts[i], pts[i + 1]]),
				PackedColorArray([Color(0.80, 0.93, 1.0, 0.22 * on), hue[i], hue[i + 1]]))
		draw_polyline(pts, Color(1, 1, 1, 0.8 * on), 3.0, true)
	for f in _flakes:
		if _age < f["wait"]:
			continue
		var a := (1.0 - smoothstep(LIFE - 1.4, LIFE, _age)) * 0.95
		for k in range(3):
			var d: Vector2 = Vector2.from_angle(f["a"] + k * PI / 3.0) * f["s"]
			draw_line(f["p"] - d, f["p"] + d, Color(1, 1, 1, a), 1.8, true)
