class_name LabMeteor
extends RefCounted

# ===========================================================================
#  LAB METEOR
#  The picture of a meteor strike: it falls, it lands, it leaves a scorched
#  mark that fades. reach is the crater's radius on the dish floor in sim
#  pixels. Who gets hit is up to the lab that called it.
# ===========================================================================

const FALL := 0.62

static func fall(lab: LabView, at: Vector2, reach: float, on_land: Callable) -> void:
	var m := lab.add_prop("meteor", at + Vector2(420, 0), 0.72 * maxf(reach / 134.0, 0.5), 14)
	m.clickable = false
	m.lift = 760.0
	var tw := m.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_ignore_time_scale(true)
	tw.tween_property(m, "at", at, FALL)
	tw.tween_property(m, "lift", 0.0, FALL)
	tw.chain().tween_callback(func():
		m.queue_free()
		on_land.call())

static func boom(host: Node2D, lab: LabView, at: Vector2, reach: float, hits: int) -> void:
	var k := reach / 134.0
	lab.shake(0.10 * k)
	var hole := lab.add_prop("crater", at, 0.98 * k, 1)
	hole.clickable = false
	hole.fade = 0.0
	hole.add_to_group("lab_marks")
	var tw := hole.create_tween()
	tw.tween_property(hole, "fade", 1.0, 0.08)
	tw.tween_interval(3.0)
	tw.tween_property(hole, "fade", 0.0, 2.5)
	tw.tween_callback(hole.queue_free)
	FxBits.burst(host, at, "ring", Color("ffb36b"), reach * 0.95)
	FxBits.burst(host, at, "glow", Color("ffab52"), reach * 0.8)
	for i in range(3):
		FxBits.burst(host, at + Vector2(randf_range(-0.5, 0.5), randf_range(-0.3, 0.3)) * reach, "ember", Color("ffb648"), 90.0 * k)
	FxBits.burst(host, at, "dust", Color("d9c4b0"), reach)
	LabFloat.words(host, at - Vector2(0, 30), "-%d" % hits if hits > 0 else "Miss!", 54, Color("fff2dc"), 60.0)

# One blob that got hit burns up. Everybody else gets a fright, only for show.
static func scorch(host: Node2D, b) -> void:
	if b.view:
		b.view.burn = 1.0
	FxBits.burst(host, b.global_position, "ember", Color("ff9a3c"), 46.0)

static func frighten(b, at: Vector2) -> void:
	if b.view:
		var away: Vector2 = b.global_position - at
		b.view.bump(away.normalized(), clampf(260.0 / maxf(away.length(), 1.0), 0.3, 1.4))
