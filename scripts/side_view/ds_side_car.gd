class_name DSSideCar
extends Node2D
## Forward-only side-view car. Gas = sv_throttle, brake = sv_brake, no reverse.
## Also keeps the speed band and the unbroken time spent in it (reset on leaving).
## Draws a placeholder car from the tuning colors (the pack has no side-view car sprite).

signal band_changed(band: int)

@export var tuning: DSSideTuning

var speed_mps := 0.0
var distance_m := 0.0
var band := DSSpeedBand.Band.NONE
var time_in_band := 0.0
## Set by a test bot to drive without the keyboard; < 0 means "read the input actions".
var override_throttle := -1.0
var override_brake := -1.0


func _ready() -> void:
	position = Vector2(0.0, tuning.car_ground_y_px)
	queue_redraw()


func speed_kmh() -> float:
	return speed_mps * 3.6


func _physics_process(delta: float) -> void:
	var throttle := override_throttle if override_throttle >= 0.0 else Input.get_action_strength("sv_throttle")
	var brake := override_brake if override_brake >= 0.0 else Input.get_action_strength("sv_brake")
	speed_mps = DSSpeedBand.step_speed(speed_mps, throttle, brake, tuning, delta)
	distance_m += speed_mps * delta
	position.x = distance_m * tuning.pixels_per_meter

	var new_band := DSSpeedBand.band_for(speed_kmh(), tuning)
	if new_band != band:
		band = new_band
		time_in_band = 0.0
		band_changed.emit(band)
	elif band != DSSpeedBand.Band.NONE:
		time_in_band += delta


func _draw() -> void:
	# Origin = rear wheel contact line, x grows forward (right).
	var t := tuning
	var length := t.car_length_m * t.pixels_per_meter
	var body_bottom := -t.car_body_lift_px
	var body_top := body_bottom - t.car_body_height_px
	var cabin_x := length * t.car_cabin_start_share
	var cabin_w := length * t.car_cabin_length_share
	draw_rect(Rect2(cabin_x, body_top - t.car_cabin_height_px, cabin_w, t.car_cabin_height_px), t.car_cabin_color)
	draw_rect(Rect2(0.0, body_top, length, t.car_body_height_px), t.car_body_color)
	draw_rect(Rect2(0.0, body_bottom - t.car_light_size_px, length, t.car_light_size_px), t.car_shadow_color)
	draw_rect(Rect2(length - t.car_light_size_px, body_top + t.car_light_size_px, t.car_light_size_px, t.car_light_size_px), t.car_headlight_color)
	draw_rect(Rect2(0.0, body_top + t.car_light_size_px, t.car_light_size_px, t.car_light_size_px), t.car_taillight_color)
	for wx in [t.car_wheel_inset_px, length - t.car_wheel_inset_px]:
		draw_circle(Vector2(wx, -t.car_wheel_radius_px), t.car_wheel_radius_px, t.car_wheel_color)
