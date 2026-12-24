class_name LabScore
extends RefCounted

# ===========================================================================
#  LAB SCORE
#  A scoreboard that is kept between visits, and the box that shows it on the
#  results page: who should win how often, who did, a button that runs twenty
#  more in a few seconds, and one that starts the count over.
# ===========================================================================

static func recall(key: String) -> Array:
	return Seen.recall("score", key, [0, 0, 0])

static func add(key: String, wins: Array, c: int) -> void:
	wins[c] += 1
	Seen.keep("score", key, wins)

static func box(lab: DriftLab, key: String, wins: Array, mix: Array, life: float, order: Array) -> Control:
	var all: int = mix[0] + mix[1] + mix[2]
	var total: int = wins[0] + wins[1] + wins[2]
	var rows: Array = []
	for c in order:
		var got := "%d of %d  (%d%%)" % [wins[c], total, int(round(float(wins[c]) / float(total) * 100.0))] if total > 0 else "none yet"
		rows.append([LabUI.blob_picture(c, 32), "%d%%" % int(round(float(mix[c]) / float(all) * 100.0)), got])
	var out := LabUI.column(2)
	out.add_child(LabUI.heading("Your scoreboard", 19))
	out.add_child(LabUI.table(["", "should win", "has won"], rows, 16))
	out.add_child(LabUI.wrapped("Too few runs to judge yet. Keep going!" if total < 12 else "The more you run it, the closer these get.", 14, Look.DIM))
	out.add_child(buttons(lab, func(): QuickRuns.open(lab, [["", mix, lab.dishes[0].cap, []]], life,
			mix.map(func(n): return float(n) / float(all)), func(_r, c): add(key, wins, c)).closed.connect(lab.refresh_end),
		func():
			for c in range(3):
				wins[c] = 0
			Seen.keep("score", key, wins)
			lab.refresh_end(), total > 0))
	return out

static func buttons(_lab: DriftLab, quick: Callable, wipe: Callable, any: bool) -> Control:
	var line := LabUI.row(8)
	var b := LabUI.icon_button("again", "Run %d quickly" % QuickRuns.HOW_MANY, "%d whole runs in a few seconds, added to your scoreboard" % QuickRuns.HOW_MANY, 15, 40)
	b.pressed.connect(quick)
	line.add_child(b)
	if any:
		var x := LabUI.icon_button("x", "Start over", "Set this scoreboard back to zero", 14, 40)
		x.pressed.connect(wipe)
		line.add_child(x)
	return line
