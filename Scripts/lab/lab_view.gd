class_name LabView
extends Node3D

# ===========================================================================
#  LAB VIEW
#  The 3D picture of the lab. It only LOOKS at the simulation: blobs keep
#  moving, bumping, breeding and dying in 2D exactly as they always did, and
#  this scene draws each one as a jelly blob in the same spot on screen.
#
#  The camera is tilted but has no perspective, so a point (x, y) in the 2D
#  sim lands on the same pixel in 3D. That is why clicks, walls and zones
#  still line up with what you see.
#
#  One 3D unit is 100 sim pixels.
# ===========================================================================

const ART := "res://Graphics/Lab/"
const PX := 0.01                       # sim pixels -> 3D units
const TILT := deg_to_rad(46.0)         # camera height angle; the art was rendered from here too
const FLOATS := 20                    # per blob: transform 12, color 4, custom 4
const COLOR_KEYS := ["r", "g", "b", "y"]
const KIND_KEYS := ["blob", "star", "flower"]
const LIDS := [Color("c8222a"), Color("2f9e3c"), Color("2c5fd6"), Color("d99a1a")]

static var _mats: Dictionary = {}
static var _eye_meshes: Dictionary = {}
static var _info: Dictionary = {}

var camera: Camera3D
var views: Array = []
var _crowds: Dictionary = {}
static var _shade_mesh: QuadMesh
var _bench: MeshInstance3D

func _init() -> void:
	name = "LabView"
	process_mode = Node.PROCESS_MODE_ALWAYS     # blobs still blink while paused
	add_to_group("lab_view")

func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 80.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(camera)
	_place_camera()
	get_viewport().size_changed.connect(_place_camera)
	camera.make_current()
	_use_step()
	_bench = add_picture("bench.png", Rect2(0, 0, 1152, 648), -24.0, -50)
	_place_camera()

func _place_camera() -> void:
	var vp := get_viewport().get_visible_rect().size
	camera.size = vp.y * PX
	camera.basis = Basis(Vector3.RIGHT, -TILT)
	camera.position = floor_point(vp * 0.5) + camera.basis.z * 40.0
	if _bench:
		(_bench.mesh as QuadMesh).size = vp * PX * 1.02
		_bench.position = screen_point(vp * 0.5, -24.0)

# ---------------------------------------------------------------------------
#  SLOW COMPUTERS
#  When frames keep taking too long, the 3D picture gets a little softer, one
#  step at a time. Words and buttons always stay sharp.
# ---------------------------------------------------------------------------
const STEPS := [[Viewport.MSAA_4X, 1.0], [Viewport.MSAA_2X, 1.0], [Viewport.MSAA_2X, 0.8], [Viewport.MSAA_DISABLED, 0.75]]
const TOO_SLOW := 0.027                  # seconds a frame, about 37 a second
static var step := 0                     # remembered from one lab to the next
var _watched := 0.0
var _frames := 0
var _last_tick := 0

func _watch_speed() -> void:
	var now := Time.get_ticks_usec()
	var took := float(now - _last_tick) / 1000000.0
	_last_tick = now
	if took > 0.4:                       # still loading, or the tab was hidden
		_watched = 0.0
		_frames = 0
		return
	_watched += took
	_frames += 1
	if _watched < 2.0:
		return
	if _watched / float(_frames) > TOO_SLOW and step < STEPS.size() - 1:
		step += 1
		_use_step()
	_watched = 0.0
	_frames = 0

func _use_step() -> void:
	get_viewport().msaa_3d = STEPS[step][0]
	get_viewport().scaling_3d_scale = STEPS[step][1]

# A short knock, like something heavy landing.
func shake(strength: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	for i in range(7):
		var k := strength * (1.0 - float(i) / 7.0)
		tw.tween_property(camera, "h_offset", randf_range(-k, k), 0.04)
		tw.parallel().tween_property(camera, "v_offset", randf_range(-k, k), 0.04)
	tw.tween_property(camera, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(camera, "v_offset", 0.0, 0.05)

# Where a sim position sits on the lab bench.
static func floor_point(p: Vector2) -> Vector3:
	return Vector3(p.x * PX, 0.0, p.y * PX / sin(TILT))

# A point that covers sim position p on screen, `near` units closer to the camera.
func screen_point(p: Vector2, near: float) -> Vector3:
	return floor_point(p) + camera.basis.z * near

# ---------------------------------------------------------------------------
#  BLOBS
# ---------------------------------------------------------------------------
func add_blob(blob: Node2D) -> BlobView:
	var v := BlobView.new()
	v.blob = blob
	views.append(v)
	return v

# Blobs that look alike are drawn together. Each crowd is one draw call however
# many blobs are in it, which is what keeps a full dish smooth in a browser.
func _crowd(key: String, mesh: Mesh, mat: Material) -> Dictionary:
	if not _crowds.has(key):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		n.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(60, 20, 60))
		add_child(n)
		_crowds[key] = {"mm": mm, "data": PackedFloat32Array()}
	return _crowds[key]

func _process(delta: float) -> void:
	if OS.has_feature("web"):
		_watch_speed()
	var dt := minf(delta, 0.05)
	for key in _crowds:
		_crowds[key]["data"].clear()
	var i := 0
	while i < views.size():
		var v: BlobView = views[i]
		if not v.step(dt):
			views.remove_at(i)
			continue
		i += 1
		if not v.showing:
			continue
		var c: int = v.color
		var k: int = v.kind
		_crowd("body%d%d" % [c, k], body_mesh(c, k), body_material(c, k))["data"].append_array(v.body_data)
		_crowd("eyes%d%d%d" % [c, k, v.eyes], eye_mesh(c, k, v.eyes), eye_material(c))["data"].append_array(v.eye_data)
		_crowd("shade%d%d" % [c, k], shade_mesh(), shade_material(c, k))["data"].append_array(v.shade_data)
		if v.crown:
			_crowd("crown", shade_mesh(), crown_material())["data"].append_array(v.crown_data)
	for key in _crowds:
		var mm: MultiMesh = _crowds[key]["mm"]
		var data: PackedFloat32Array = _crowds[key]["data"]
		var n: int = data.size() / FLOATS
		if n > mm.instance_count:
			mm.instance_count = nearest_po2(n + 8)
		if n > 0:
			data.resize(mm.instance_count * FLOATS)
			mm.buffer = data
		mm.visible_instance_count = n

static func shade_mesh() -> QuadMesh:
	if _shade_mesh == null:
		_shade_mesh = QuadMesh.new()
		_shade_mesh.size = Vector2(2, 2)
	return _shade_mesh

static func info(color: int, kind: int) -> Dictionary:
	var key := "%s-%s" % [COLOR_KEYS[color], KIND_KEYS[kind]]
	if not _info.has(key):
		_info[key] = JSON.parse_string(FileAccess.get_file_as_string(ART + "blob-%s.json" % key))
	return _info[key]

static func body_mesh(color: int, kind: int) -> Mesh:
	return load(ART + "blob-%s-%s.obj" % [COLOR_KEYS[color], KIND_KEYS[kind]])

static func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://Scripts/lab/%s.gdshader" % file)
	return m

static func body_material(color: int, kind: int) -> ShaderMaterial:
	var key := "body%d%d" % [color, kind]
	if not _mats.has(key):
		var m := _shader("jelly")
		m.set_shader_parameter("skin", load(ART + "skin-%s-%s.png" % [COLOR_KEYS[color], KIND_KEYS[kind]]))
		m.set_shader_parameter("shine", load(ART + "shine.png"))
		if Sight.on():
			if color == 0:
				m.set_shader_parameter("deep", Vector3(0.66, 0.50, 0.60))
			elif color == 1:
				m.set_shader_parameter("pale", Vector4(0.72, 1.06, 0.90, 0.72))
		_mats[key] = m
	return _mats[key]

static func forget_materials() -> void:
	_mats.clear()

static func shade_material(color: int, kind: int) -> ShaderMaterial:
	var key := "shade%d%d" % [color, kind]
	if not _mats.has(key):
		var m := _shader("shade")
		m.set_shader_parameter("art", load(ART + "shade-%s-%s.png" % [COLOR_KEYS[color], KIND_KEYS[kind]]))
		m.render_priority = -10
		_mats[key] = m
	return _mats[key]

static func crown_material() -> ShaderMaterial:
	if not _mats.has("crown"):
		var m := _shader("shade")
		m.set_shader_parameter("art", LearnKit.art("crown"))
		m.render_priority = 4
		_mats["crown"] = m
	return _mats["crown"]

static func eye_material(color: int) -> ShaderMaterial:
	var key := "eye%d" % color
	if not _mats.has(key):
		var m := _shader("eye")
		m.set_shader_parameter("ball", load(ART + "eyeball.png"))
		m.set_shader_parameter("iris", load(ART + "iris-%s.png" % COLOR_KEYS[color]))
		m.set_shader_parameter("shine", load(ART + "shine.png"))
		var c: Color = LIDS[color]
		m.set_shader_parameter("lid", Vector3(c.r, c.g, c.b))
		_mats[key] = m
	return _mats[key]

# All of one blob's eyeballs in a single mesh, so each blob is three draws.
static func eye_mesh(color: int, kind: int, eyes: int) -> ArrayMesh:
	var key := "%d%d%d" % [color, kind, eyes]
	if _eye_meshes.has(key):
		return _eye_meshes[key]
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 28
	ball.rings = 14
	var src := ball.get_mesh_arrays()
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedFloat32Array()
	var out_i := PackedInt32Array()
	for e in info(color, kind)["eyes"][str(eyes)]:
		var first := out_v.size()
		out_v.append_array(verts)
		out_n.append_array(norms)
		for i in range(verts.size()):
			out_c.append_array([e[0], e[1], e[2], e[3]])
		for i in idx:
			out_i.append(first + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = out_v
	arr[Mesh.ARRAY_NORMAL] = out_n
	arr[Mesh.ARRAY_CUSTOM0] = out_c
	arr[Mesh.ARRAY_INDEX] = out_i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	_eye_meshes[key] = mesh
	return mesh

# ---------------------------------------------------------------------------
#  PICTURES
#  A flat Blender picture that covers `rect` (sim pixels). depth: 0 lies on
#  the bench, bigger is closer to the camera.
# ---------------------------------------------------------------------------
func add_picture(file: String, rect: Rect2, near: float, priority: int = 0) -> MeshInstance3D:
	var m := _shader("picture")
	m.set_shader_parameter("art", load(file if file.begins_with("res://") else ART + file))
	m.render_priority = priority
	var quad := QuadMesh.new()
	quad.size = rect.size * PX
	var n := MeshInstance3D.new()
	n.mesh = quad
	n.material_override = m
	n.basis = Basis(Vector3.RIGHT, -TILT)
	n.position = floor_point(rect.get_center()) + n.basis.z * near
	add_child(n)
	return n

# A Blender object standing on the bench. `at` is the spot on the bench it
# stands on. Things in front of it cover it, as they should.
static var _props: Dictionary = {}

static func prop_info(file: String) -> Array:
	if _props.is_empty():
		_props = JSON.parse_string(FileAccess.get_file_as_string(ART + "props.json"))
	return _props[file]

func add_prop(file: String, at: Vector2, size: float = 1.0, priority: int = 5) -> LabProp:
	var p := LabProp.new()
	p.file = file
	p.size = size
	p.at = at
	p.priority = priority
	add_child(p)
	return p

# Click a thing on the bench and it does something small.
func poke_prop(p: Vector2) -> bool:
	for n in get_children():
		if n is LabProp and n.visible and n.clickable and n.covers(p):
			n.poke()
			return true
	return false
