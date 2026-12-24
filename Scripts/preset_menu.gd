extends CardListMenu

# ===========================================================================
#  PRESET MENU
#  The six guided lessons. The page itself is built by card_list_menu.gd.
#
#  The order IS the difficulty curve, so nobody has to be told a lesson is
#  "advanced". Bottleneck and founder-effect style demos live in Drift Events:
#  lessons here each teach one idea about how drift behaves.
#
#  "warn" is a red flag for a preset that deliberately breaks the lab's
#  no-selection rule. Right now that's Drift vs Selection only.
#
#  TO ADD A PRESET: add one entry below. Leave "scene" as "" for "Coming soon".
# ===========================================================================

const PRESETS := [
	{
		"title": "Randomness: The Basis of Genetic Drift",
		"question": "Does a color have to be better to take over?",
		"art": "l1.webp",
		"warn": "",
		"scene": "res://Scenes/CoinFlip.tscn",
	},
	{
		"title": "The Long Shot",
		"question": "Can a rare color beat a common one on luck alone?",
		"art": "l2.webp",
		"warn": "",
		"scene": "res://Scenes/LongShot.tscn",
	},
	{
		"title": "Small vs Large",
		"question": "Why does population size change how fast drift works?",
		"art": "l3.webp",
		"warn": "",
		"scene": "res://Scenes/SmallVsLarge.tscn",
	},
	{
		"title": "Parallel Worlds",
		"question": "Same start, same rules — same ending?",
		"art": "l4.webp",
		"warn": "",
		"scene": "res://Scenes/ParallelWorlds.tscn",
	},
	{
		"title": "Gene Flow",
		"question": "What happens when two isolated groups start mixing?",
		"art": "l5.webp",
		"warn": "",
		"scene": "res://Scenes/GeneFlow.tscn",
	},
	{
		"title": "Drift vs Selection",
		"question": "How is a real advantage different from pure luck?",
		"art": "l6.webp",
		"warn": "Breaks the no-selection rule",
		"scene": "res://Scenes/DriftVsSelection.tscn",
	},
]

func _title() -> String: return "Presets"
func _subtitle() -> String: return "Six guided lessons, in order. Each one asks a question, runs on its own, then explains what happened."
func _tag(number: int) -> String: return "Lesson %d" % number
func _entries() -> Array: return PRESETS
