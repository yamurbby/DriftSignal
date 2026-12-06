class_name DSSideStreet
extends Node2D
## Side-view sandbox root: hands the parallax share numbers from the tuning file to the layers.

@export var tuning: DSSideTuning


func _ready() -> void:
	$Back.scroll_scale = Vector2(tuning.back_scroll, 1.0)
	$Middle.scroll_scale = Vector2(tuning.middle_scroll, 1.0)
	$Front.scroll_scale = Vector2(tuning.front_scroll, 1.0)
