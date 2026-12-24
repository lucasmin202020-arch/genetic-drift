class_name LabPosts
extends MultiMeshInstance3D

# ===========================================================================
#  LAB POSTS
#  Fences made of little red posts, standing on the dish floor. Every post in
#  the lab is one draw call. They pop up one after another and sink again when
#  a fence is removed.
# ===========================================================================

const SIZE := 0.50
const GAP := 21.0                 # sim pixels between two posts
const UP_TIME := 0.55

var _fences: Dictionary = {}      # id -> {"spots": [Vector2], "age": float, "gone": float}
var _next := 0
var _ghost: Array = []
var _dirty := true

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = LabView.shade_mesh()
	multimesh = mm
	var m := LabView._shader("shade")
	m.set_shader_parameter("art", load(LabView.ART + "prop-post.png"))
	m.render_priority = 6
	material_override = m
	custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(60, 20, 60))

static func spots(a: Vector2, b: Vector2) -> Array:
	var n := maxi(1, int(round(a.distance_to(b) / GAP)))
	var out: Array = []
	for i in range(n + 1):
		out.append(a.lerp(b, float(i) / float(n)))
	return out

func add(a: Vector2, b: Vector2) -> int:
	_next += 1
	_fences[_next] = {"spots": spots(a, b), "age": 0.0, "gone": -1.0}
	_dirty = true
	return _next

func remove(id: int) -> void:
	if _fences.has(id) and _fences[id]["gone"] < 0.0:
		_fences[id]["gone"] = 0.0
		_dirty = true

func clear() -> void:
	_fences.clear()
	_ghost = []
	_dirty = true

# See-through posts, for a fence that is still being drawn.
func preview(list: Array) -> void:
	if list.is_empty() and _ghost.is_empty():
		return
	_ghost = list
	_dirty = true

# 0 = still in the floor, 1 = standing
static func _pop(t: float) -> float:
	var k := clampf(t / UP_TIME, 0.0, 1.0)
	return 1.0 + 0.30 * sin(k * PI * 2.4) * (1.0 - k) - pow(1.0 - k, 3.0)

func _process(delta: float) -> void:
	if not _dirty:
		return
	_dirty = false
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	var rows: Array = []
	for id in _fences.keys():
		var f: Dictionary = _fences[id]
		f["age"] += dt
		if f["gone"] >= 0.0:
			f["gone"] += dt
		var last := 0.022 * float(f["spots"].size())
		for i in range(f["spots"].size()):
			var up := _pop(f["age"] - 0.022 * i)
			if f["gone"] >= 0.0:
				up *= 1.0 - smoothstep(0.0, 0.22, f["gone"] - 0.012 * i)
			if up > 0.02:
				rows.append([f["spots"][i], up, 1.0])
		if f["gone"] > 0.25 + last:
			_fences.erase(id)
		elif f["gone"] >= 0.0 or f["age"] < UP_TIME + last:
			_dirty = true
	for p in _ghost:
		rows.append([p, 1.0, 0.55])
	rows.sort_custom(func(a, b): return a[0].y < b[0].y)      # nearer posts cover farther ones
	var info := LabView.prop_info("post")
	var face := Basis(Vector3.RIGHT, -LabView.TILT)
	var data := PackedFloat32Array()
	for r in rows:
		var w: float = info[0] * SIZE * 0.5
		var h: float = info[1] * SIZE * 0.5 * r[1]
		var at: Vector3 = LabView.floor_point(r[0]) + face.y * (info[2] * SIZE * r[1])
		data.append_array(BlobView._row(face * Basis.from_scale(Vector3(w, h, 1.0)), at, Color(0, 0, 0, r[2]), Color.WHITE))
	var n := rows.size()
	if n > multimesh.instance_count:
		multimesh.instance_count = nearest_po2(n + 8)
	if n > 0:
		data.resize(multimesh.instance_count * LabView.FLOATS)
		multimesh.buffer = data
	multimesh.visible_instance_count = n
