class_name TwoDishes
extends DriftLab

# ===========================================================================
#  TWO DISHES
#  Shared by the labs that compare two populations side by side. The run ends
#  when both dishes have settled on one color (or died out), or at the limit.
#  A lab that promises a winner says so in _undecided(), and is fast-forwarded.
# ===========================================================================

func _check_end() -> void:
	for i in range(2):
		if colors_left(i) <= 1:
			dishes[i].settled = true
	if (dishes[0].settled and dishes[1].settled) or (sim_time >= time_limit and not still_rushing()):
		finish(_verdict())

func _verdict() -> Dictionary:
	return {}

func _state_of(i: int) -> String:
	if alive_in(i).is_empty():
		return "died out"
	if winner_of(i) >= 0:
		return "%s took over" % NAMES[winner_of(i)].to_lower()
	return "still has %d colors" % colors_left(i)
