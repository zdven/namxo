extends Control

var origin := Vector2.ZERO
var axis := Vector2.ZERO
var dragging := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw() -> void:
	var at := origin if dragging else Vector2(88.0, size.y - 90.0)
	var stick := at + axis * 43.0
	draw_circle(at, 52.0, Color(0.025, 0.06, 0.09, 0.53), true, -1.0, true)
	draw_arc(at, 51.0, 0.0, TAU, 64, Color(0.63, 0.85, 0.84, 0.49), 1.5, true)
	draw_circle(stick, 21.0, Color(0.56, 0.78, 0.75, 0.23), true, -1.0, true)
	draw_arc(stick, 21.0, 0.0, TAU, 40, Color(0.76, 0.91, 0.85, 0.68), 1.3, true)
