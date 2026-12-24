extends CardListMenu

# ===========================================================================
#  EVENTS MENU
#  The four hands-on experiments. The page itself is built by
#  card_list_menu.gd. They say "Event" rather than "Lesson" because these
#  aren't a course: any order works.
#
#  TO ADD AN EVENT: add one entry below. Leave "scene" as "" for "Coming soon".
# ===========================================================================

const EVENTS := [
	{
		"title": "Bottleneck",
		"question": "If the population recovers, does its diversity recover too?",
		"art": "e1.webp",
		"scene": "res://Scenes/Bottleneck.tscn",
	},
	{
		"title": "Founder Effect",
		"question": "How does a new population lose diversity when nobody dies?",
		"art": "e2.webp",
		"scene": "res://Scenes/FounderEffect.tscn",
	},
	{
		"title": "Natural Disaster",
		"question": "Can something that ignores color still wipe out a color?",
		"art": "e3.webp",
		"scene": "res://Scenes/NaturalDisaster.tscn",
	},
	{
		"title": "One Unlucky Death",
		"question": "How small can a drift step be and still change everything?",
		"art": "e4.webp",
		"scene": "res://Scenes/UnluckyDeath.tscn",
	},
]

func _title() -> String: return "Drift Events"
func _subtitle() -> String: return "Four ways a population gets shoved around. Each takes a reading before it fires and another after, so you see exactly what changed."
func _tag(number: int) -> String: return "Event %d" % number
func _entries() -> Array: return EVENTS
