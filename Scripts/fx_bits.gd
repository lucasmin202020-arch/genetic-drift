class_name FxBits
extends Node2D

# ===========================================================================
#  FX BITS
#  A small puff of something: sparkles, droplets, embers, dust, bubbles, or a
#  soft glow. Made for clicks, so it is short and stays close to the picture.
#    FxBits.burst(self, Vector2(40, 30), "spark", Color.WHITE)
# ===========================================================================

const LOOKS := {
	# kind: [how many, speed, upward push, gravity, size, seconds]
	"spark": [7, 70.0, 20.0, 30.0, 6.0, 0.75],
	"drop": [7, 80.0, 90.0, 420.0, 4.2, 0.7],
	"ember": [10, 45.0, 95.0, -20.0, 4.0, 0.85],
	"dust": [8, 48.0, 14.0, -10.0, 8.0, 0.8],
	"bubble": [7, 16.0, 62.0, -14.0, 4.5, 1.2],
	"dash": [5, 0.0, 0.0, 0.0, 16.0, 0.45],
	"glow": [1, 0.0, 0.0, 0.0, 1.0, 1.7],
	"ring": [2, 0.0, 0.0, 0.0, 1.0, 0.8],
}

static var _halo: GradientTexture2D

var kind := "spark"
var tint := Color.WHITE
var reach := 1.0                  # about half the picture's width, in pixels
var _bits: Array = []
var _age := 0.0
var _life := 1.0

static func burst(owner_node: Node, at: Vector2, what: String, color: Color, size: float = 60.0, behind: bool = false) -> FxBits:
	var f := FxBits.new()
	f.kind = what
	f.tint = color
	f.reach = size
	f.position = at
	f.show_behind_parent = behind
	f.process_mode = Node.PROCESS_MODE_ALWAYS
	owner_node.add_child(f)
	return f

func _ready() -> void:
	var l: Array = LOOKS[kind]
	_life = l[5]
	var k := reach / 60.0
	for i in range(int(l[0])):
		var a := randf() * TAU
		_bits.append({
			"p": Vector2(cos(a), sin(a) * 0.7) * reach * randf_range(0.25, 0.8),
			"v": Vector2(cos(a) * l[1], sin(a) * l[1] * 0.6 - l[2] * randf_range(0.6, 1.2)) * k * randf_range(0.7, 1.3),
			"s": l[4] * k * randf_range(0.6, 1.2), "wait": randf() * 0.16, "g": l[3] * k})

func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_age += dt
	if _age > _life + 0.2:
		queue_free()
		return
	for b in _bits:
		if _age > b["wait"]:
			b["v"].y += b["g"] * dt
			b["p"] += b["v"] * dt
	queue_redraw()

func _draw() -> void:
	if kind == "glow":
		_draw_glow()
		return
	for i in range(_bits.size()):
		var b: Dictionary = _bits[i]
		var t: float = clampf((_age - b["wait"]) / _life, 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var c := Color(tint, 1.0 - t * t)
		var s: float = b["s"]
		match kind:
			"spark":
				var w: float = s * sin(t * PI) * 1.5
				if w < 0.6:
					continue
				for q in range(4):
					var d := Vector2.from_angle(float(q) * PI * 0.5)
					var n := d.orthogonal() * w * 0.16
					draw_colored_polygon(PackedVector2Array([b["p"] + n, b["p"] + d * w, b["p"] - n]), c)
			"dust":
				draw_circle(b["p"], s * (0.6 + t), Color(tint, 0.30 * (1.0 - t)), true, -1, true)
			"bubble":
				draw_circle(b["p"], s, Color(tint, 0.30 * (1.0 - t)), true, -1, true)
				draw_circle(b["p"], s, Color(tint.lightened(0.5), 0.9 * (1.0 - t)), false, 1.2, true)
			"dash":
				var y: float = reach * (float(i) / 4.0 - 0.5)
				var x: float = -reach * (0.9 + t * 0.7)
				draw_line(Vector2(x - s * (1.0 - t) * 1.4, y), Vector2(x, y), c, 2.6, true)
			"ring":
				var t2: float = clampf(_age / _life - float(i) * 0.25, 0.0, 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
				draw_arc(Vector2.ZERO, maxf(1.0, reach * (0.3 + t2)), 0, TAU, 48, Color(tint, (1.0 - t2) * 0.8), 2.4, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_:
				draw_circle(b["p"], s * (1.0 - t * 0.5), c, true, -1, true)
				draw_circle(b["p"] - Vector2(s, s) * 0.3, s * 0.28, Color(1, 1, 1, c.a * 0.8), true, -1, true)

func _draw_glow() -> void:
	if _halo == null:
		_halo = GradientTexture2D.new()
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 128
		_halo.height = 128
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
		_halo.gradient = g
	var t := clampf(_age / _life, 0.0, 1.0)
	var on := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.35, 1.0, t))
	on *= 1.0 - 0.35 * float(t > 0.13 and t < 0.17)          # one flicker, like a real bulb
	var r := reach * (1.9 + 0.12 * sin(_age * 9.0))
	draw_texture_rect(_halo, Rect2(-Vector2(r, r), Vector2(r, r) * 2.0), false, Color(tint, on))
