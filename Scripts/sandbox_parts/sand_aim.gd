class_name SandAim
extends Node2D

# ===========================================================================
#  SAND AIM
#  What the mouse shows over the Sandbox dish: the pipette for Spawn, a target
#  for Meteor, posts for Wall, an air blower for Stir. Circles lie on the dish
#  floor, so on screen they are ellipses.
# ===========================================================================

const FLAT := Vector2(1.0, 0.71934)         # sin of the camera angle
const FIRE := Color(1.0, 0.72, 0.36)
const AIR := Color(0.72, 0.92, 1.0)

var box                                     # the Sandbox
var _tool: LabProp
var _t := 0.0
var _strike := Vector2.INF                  # where a meteor is about to land

func _init() -> void:
	z_index = 20

func _ready() -> void:
	_tool = box.lab.add_prop("pipette", Vector2.ZERO, 0.62, 16)
	_tool.clickable = false
	_tool.hide()

func squeeze() -> void:
	_tool.squash = -0.16
	_tool.create_tween().set_ignore_time_scale(true).tween_property(_tool, "squash", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func strike(at: Vector2) -> void:
	_strike = at

func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.01)
	if not box.held:
		_strike = Vector2.INF
	var m := get_global_mouse_position()
	var here: bool = box.tools_work() and box.dishes[0].has_point(m, -40.0 if box.tool == box.WALL else 4.0) and get_viewport().gui_get_hovered_control() == null
	var file: String = {box.SPAWN: "pipette", box.STIR: "blower"}.get(box.tool, "")
	_tool.visible = visible and here and file != ""
	if _tool.visible:
		if _tool.file != file:
			_tool.show_file(file)
		_tool.at = m
		_tool.lift = (26.0 if file == "pipette" else 34.0) + sin(_t * 3.0) * 3.0
	var ghosts: Array = []
	if box.tool == box.WALL and box.tools_work():
		if box.wall_dragging:
			ghosts = LabPosts.spots(box.wall_start, box.snap_to_rim(m))
		elif here:
			ghosts = [box.snap_to_rim(m)]
	box.posts.preview(ghosts)
	queue_redraw()

func _flat(at: Vector2) -> void:
	draw_set_transform(at, 0.0, FLAT)

func _draw() -> void:
	if _strike != Vector2.INF:
		_target(_strike)
		return
	var m := get_global_mouse_position()
	if not box.tools_work() or not box.in_dish(m) or get_viewport().gui_get_hovered_control() != null:
		return
	match box.tool:
		box.SPAWN:
			var c: Color = LabUI.TINTS[box.spawn_pick[0]] if box.spawn_pick[0] >= 0 else Look.WHITE
			_flat(m)
			draw_circle(Vector2.ZERO, box.BLOB_R, Color(c, 0.25), true, -1, true)
			draw_arc(Vector2.ZERO, box.BLOB_R, 0, TAU, 48, Color(c.lightened(0.3), 0.95), 3.0, true)
		box.METEOR:
			_target(m)
		box.STIR:
			_flat(m)
			var r: float = box.stir_r * box.ON_FLOOR
			for i in range(3):
				var k := fposmod(_t * 0.5 + i / 3.0, 1.0)
				draw_arc(Vector2.ZERO, r * (0.25 + 0.75 * k), 0, TAU, 72, Color(AIR, 0.7 * (1.0 - k)), 2.5, true)
			draw_arc(Vector2.ZERO, r, 0, TAU, 80, Color(AIR, 0.85), 2.5, true)
		box.WALL:
			var i: int = box.wall_near(m)
			if i >= 0 and not box.wall_dragging:
				for p in LabPosts.spots(box.walls[i]["a"], box.walls[i]["b"]):
					_flat(p)
					draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Color(1.0, 0.85, 0.5, 0.95), 3.0, true)
	draw_set_transform(Vector2.ZERO)

func _target(at: Vector2) -> void:
	var r: float = box.meteor_r * box.ON_FLOOR
	_flat(at)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.42, 0.16, 0.20), true, -1, true)
	draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(FIRE, 0.95), 3.0, true)
	for i in range(12):
		var a := _t * 0.7 + i * TAU / 12.0
		draw_arc(Vector2.ZERO, r - 8.0, a, a + 0.26, 8, Color(1.0, 0.86, 0.55, 0.85), 3.5, true)
	var n := 0
	for b in box._alive():
		if box.in_crater(b.global_position, at):
			n += 1
			_flat(b.global_position + Vector2(0, b.view_radius() * 0.32))
			draw_arc(Vector2.ZERO, b.view_radius() * 1.35, 0, TAU, 40, Color(1.0, 0.80, 0.42, 0.95), 3.0, true)
	draw_set_transform(Vector2.ZERO)
	if _strike == Vector2.INF:
		var up := at - Vector2(0, r * FLAT.y + 12.0)
		if up.y < 74.0:
			up = at + Vector2(0, r * FLAT.y + 26.0)
		var f := Look.font(850)
		var words := "%d inside" % n
		var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string_outline(f, up - Vector2(w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.02, 0.06, 0.16, 0.9))
		draw_string(f, up - Vector2(w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9c4"))
