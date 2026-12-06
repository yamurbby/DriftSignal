class_name DSSignalMarker
extends Node2D
## World marker of one signal: a whitish-blue light column at the zone start and a dashed zone line
## on the road. Turns into a solid electric-blue line with a short post when the manager's `signal_locked` fires for this index.
## Sits on the street lap nearest to the camera. Give it (or its parent) an additive material.

var manager: DSSignalManager
var index := 0
var _locked := false
var _time := 0.0


func setup(p_manager: DSSignalManager, p_index: int) -> void:
	manager = p_manager
	index = p_index
	manager.signal_locked.connect(_on_signal_locked)


func _on_signal_locked(locked_index: int, _data: DSSignalData) -> void:
	if locked_index == index:
		_locked = true
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var t := manager.tuning
	var loop_px := manager.signal_set.loop_length_m * t.pixels_per_meter
	var base := manager.data(index).position_m * t.pixels_per_meter
	var cam := get_viewport().get_camera_2d()
	var cam_x := cam.get_screen_center_position().x if cam else 0.0
	position = Vector2(base + roundf((cam_x - base) / loop_px) * loop_px, 0.0)
	if not _locked:
		queue_redraw()


func _draw() -> void:
	var t := manager.tuning
	var half := manager.data(index).zone_half_length_m * t.pixels_per_meter
	var y := t.signal_line_y_px
	if _locked:
		draw_rect(Rect2(-half, y, half * 2.0, t.signal_locked_line_px), t.signal_locked_color)
		draw_rect(Rect2(-half, y - t.signal_locked_post_px, t.signal_locked_line_px, t.signal_locked_post_px), t.signal_locked_color)
		return
	var pulse := 1.0 - t.signal_pulse_depth * (0.5 + 0.5 * sin(_time * TAU * t.signal_pulse_hz))
	var col := Color(t.signal_color, t.signal_color.a * pulse)
	var w := t.signal_column_width_px
	draw_rect(Rect2(-half - floorf(w * 0.5), y - t.signal_column_height_px, w, t.signal_column_height_px), col)
	draw_rect(Rect2(-half, y - t.signal_column_height_px, 1.0, t.signal_column_height_px), col)
	var line := Color(t.signal_zone_color, t.signal_zone_color.a * pulse)
	var x := -half
	while x < half:
		draw_rect(Rect2(x, y, minf(t.signal_dash_px, half - x), 1.0), line)
		x += t.signal_dash_px * 2.0
