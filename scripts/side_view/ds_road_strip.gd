class_name DSRoadStrip
extends Node2D
## Flat road strip in front of the parallax: curb line, two-tone asphalt, dashed lane mark.
## Drawn only around the camera; it moves in whole dash periods so the dashes stay fixed to the world.

@export var camera: Camera2D
@export var tuning: DSSideTuning


func _process(_delta: float) -> void:
	var period := tuning.dash_length_px + tuning.dash_gap_px
	var left := camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5
	var snapped_x := floorf(left / period) * period - period
	if snapped_x != position.x:
		position.x = snapped_x
		queue_redraw()


func _draw() -> void:
	var t := tuning
	var period := t.dash_length_px + t.dash_gap_px
	var width := get_viewport_rect().size.x + period * 3.0
	var mid := (t.road_top_px + t.road_bottom_px) * 0.5
	draw_rect(Rect2(0.0, t.road_top_px, width, mid - t.road_top_px), t.road_color)
	draw_rect(Rect2(0.0, mid, width, t.road_bottom_px - mid), t.road_dark_color)
	draw_rect(Rect2(0.0, t.road_top_px, width, t.curb_height_px), t.curb_color)
	var x := 0.0
	while x < width:
		draw_rect(Rect2(x, t.lane_mark_y_px, t.dash_length_px, t.lane_mark_height_px), t.lane_mark_color)
		x += period
