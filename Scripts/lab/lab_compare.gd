class_name LabCompare
extends VBoxContainer

# ===========================================================================
#  LAB COMPARE
#  "Start" and "End" as two tubes of jelly. The end tube first shows the
#  starting mix, then sloshes over to where the run finished, while the
#  numbers count along.
# ===========================================================================

const HOLD := 0.7
const SLOSH := 1.5

var _end_bar: LabBar
var _from: Array = []
var _to: Array = []
var _numbers: Array = []
var _clock := 0.0
var _high := 26.0

static func make(dish: LabDish, now: Array, name_text: String = "", start_word: String = "Start", end_word: String = "End", tight: bool = false) -> LabCompare:
	var from: Array = []
	for n in dish.start_counts:
		from.append(float(n) / float(maxi(1, dish.start_total)) * 100.0)
	return between(from, now, name_text, dish.accent, start_word, end_word, tight)

static func between(from: Array, to: Array, name_text: String = "", accent: Color = Look.WHITE, start_word: String = "Start", end_word: String = "End", tight: bool = false) -> LabCompare:
	var c := LabCompare.new()
	c._from = from
	c._to = to
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 2 if tight else 6)
	if name_text != "":
		var h := LabUI.heading(name_text, 17 if tight else 19)
		h.add_theme_color_override("font_color", accent)
		c.add_child(h)
	var tints: Array = LabUI.TINTS.slice(0, from.size())
	c._high = 18.0 if tight else 26.0
	c._tube(start_word, tints).show_shares(from.map(func(v): return v / 100.0), true)
	c._end_bar = c._tube(end_word, tints)
	c._end_bar.show_shares(from.map(func(v): return v / 100.0), true)
	var line := LabUI.row(6)
	for i in range(from.size()):
		var cell := LabUI.row(2)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(LabUI.blob_picture(i, 32 if tight else 44))
		var two := LabUI.column(-5)
		two.alignment = BoxContainer.ALIGNMENT_CENTER
		two.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var big := Look.label("", 17 if tight else 21, Look.WHITE, 900)
		var small := Look.label("", 12 if tight else 13, Look.DIM, 750)
		two.add_child(big)
		two.add_child(small)
		cell.add_child(two)
		line.add_child(cell)
		c._numbers.append([big, small])
	c.add_child(line)
	c._show(0.0)
	return c

func _tube(word: String, tints: Array) -> LabBar:
	var line := LabUI.row(10)
	var l := Look.label(word, 15, Look.DIM, 800)
	l.custom_minimum_size.x = 48
	line.add_child(l)
	var b := LabBar.make(tints, _high)
	line.add_child(b)
	add_child(line)
	return b

func _process(delta: float) -> void:
	if _clock > HOLD + SLOSH + 0.1:
		return
	_clock += delta / maxf(Engine.time_scale, 0.01)
	var k := clampf((_clock - HOLD) / SLOSH, 0.0, 1.0)
	_show(k * k * (3.0 - 2.0 * k))

func _show(k: float) -> void:
	var now: Array = []
	for i in range(_from.size()):
		now.append(lerpf(_from[i], _to[i], k) / 100.0)
		_numbers[i][0].text = "%d%%" % int(round(now[i] * 100.0))
		var diff := int(round(now[i] * 100.0)) - int(round(_from[i]))
		var small: Label = _numbers[i][1]
		small.text = "no change" if diff == 0 else ("%s%d%s" % ["up " if diff > 0 else "down ", absi(diff), " points" if absi(diff) != 1 else " point"])
		if round(_to[i]) == 0 and _from[i] > 0 and k >= 1.0:
			small.text = "gone"
		small.add_theme_color_override("font_color", Color("8fe59a") if diff > 0 else (Color("ff9d90") if diff < 0 else Look.DIM))
	_end_bar.show_shares(now)
