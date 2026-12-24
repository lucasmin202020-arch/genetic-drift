class_name LabScenery
extends RefCounted

# Where the glassware and tools stand around the dishes. Every spot is outside
# the glass, so nothing ever covers a blob.

static func around_one_dish() -> Array:
	return [["flask", Vector2(70, 610), 0.62], ["tube", Vector2(738, 612), 0.46], ["microscope", Vector2(778, 118), 0.42]]
