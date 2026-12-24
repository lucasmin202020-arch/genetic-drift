extends Node

# ===========================================================================
#  SYMBOL FONT  (autoload)
#  Nunito and Godot's built-in font have no arrows, triangles, stars or ticks.
#  On a computer Godot borrows them from the system fonts. A browser has none
#  to borrow, so on the website they showed up as little boxes.
#
#  Fonts/Symbols.ttf holds just those characters (cut down from DejaVu Sans,
#  a free font). This adds it as the backup for both fonts, once, at startup.
# ===========================================================================

const SYMBOLS_PATH := "res://Fonts/Symbols.ttf"
const NUNITO_PATH := "res://Fonts/Nunito.ttf"

# Held here so Nunito stays loaded and every later load() gets this same copy.
var _nunito: Font

func _init() -> void:
	var symbols: Font = load(SYMBOLS_PATH)
	_nunito = load(NUNITO_PATH)
	_add_backup(_nunito, symbols)
	_add_backup(ThemeDB.fallback_font, symbols)

func _add_backup(font: Font, backup: Font) -> void:
	var list: Array[Font] = font.fallbacks.duplicate()
	list.append(backup)
	font.fallbacks = list
