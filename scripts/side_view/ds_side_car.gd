class_name DSSideCar
extends Node2D
## Forward-only side-view car. Gas = sv_throttle, brake = sv_brake, no reverse.
## Also keeps the speed band and the unbroken time spent in it (reset on leaving).
## Draws a code-made pixel car from the tuning numbers (the pack has no side-view car sprite).
## Lights (beam, brake glow) are drawn by the child DSSideCarLights with an additive material.

signal band_changed(band: int)

@export var tuning: DSSideTuning

var speed_mps := 0.0
var distance_m := 0.0
var band := DSSpeedBand.Band.NONE
var time_in_band := 0.0
var brake_input := 0.0
var throttle_pedal := 0.0  ## 0..1, ramps toward the gas key
var wheel_angle := 0.0   ## radians, grows with distance driven
var accel_smooth := 0.0  ## m/s², smoothed; tilts the body (squat on gas, dive on brake)
## Set by a test bot to drive without the keyboard; < 0 means "read the input actions".
var override_throttle := -1.0
var override_brake := -1.0


func _ready() -> void:
	position = Vector2(0.0, tuning.car_ground_y_px)
	queue_redraw()


func speed_kmh() -> float:
	return speed_mps * 3.6


func _physics_process(delta: float) -> void:
	var throttle_key := override_throttle if override_throttle >= 0.0 else Input.get_action_strength("sv_throttle")
	var brake := override_brake if override_brake >= 0.0 else Input.get_action_strength("sv_brake")
	brake_input = brake
	throttle_pedal = DSSpeedBand.pedal_step(throttle_pedal, throttle_key, tuning, delta)
	var old_speed := speed_mps
	speed_mps = DSSpeedBand.step_speed(speed_mps, throttle_pedal, brake, tuning, delta)
	accel_smooth = lerpf(accel_smooth, (speed_mps - old_speed) / delta, 1.0 - exp(-tuning.pitch_response * delta))
	distance_m += speed_mps * delta
	wheel_angle = fposmod(wheel_angle + speed_mps * delta * tuning.pixels_per_meter / tuning.car_wheel_radius_px, TAU)
	queue_redraw()
	position.x = distance_m * tuning.pixels_per_meter

	var new_band := DSSpeedBand.band_for(speed_kmh(), tuning)
	if new_band != band:
		band = new_band
		time_in_band = 0.0
		band_changed.emit(band)
	elif band != DSSpeedBand.Band.NONE:
		time_in_band += delta


func _draw() -> void:
	var t := tuning
	var length := roundf(t.car_length_m * t.pixels_per_meter)
	var body_bottom := -t.car_body_lift_px
	var body_top := body_bottom - t.car_body_height_px
	var roof := body_top - t.car_cabin_height_px

	# Shadow on the road.
	draw_rect(Rect2(-t.car_shadow_extra_px, -t.car_shadow_height_px * 0.5, length + t.car_shadow_extra_px * 2.0, t.car_shadow_height_px), t.car_shadow_color)

	# Body pitch: nose up while speeding up, nose down while braking. Pivot between the wheels.
	var pitch := deg_to_rad(clampf(-accel_smooth * t.pitch_deg_per_mps2, -t.pitch_max_deg, t.pitch_max_deg))
	var pivot := Vector2(length * 0.5, -t.car_wheel_radius_px)
	draw_set_transform_matrix(Transform2D(pitch, pivot) * Transform2D(0.0, -pivot))

	# Cabin: body-colored shell, glass inside it, a pillar in the middle.
	var c0 := roundf(length * t.car_cabin_start_share)
	var c1 := c0 + roundf(length * t.car_cabin_length_share)
	var shell := PackedVector2Array([Vector2(c0, body_top), Vector2(c0 + t.car_rear_slant_px, roof),
		Vector2(c1 - t.car_windshield_slant_px, roof), Vector2(c1, body_top)])
	draw_colored_polygon(shell, t.car_body_color)
	var g := t.car_glass_inset_px
	var glass := PackedVector2Array([Vector2(c0 + g * 2.0, body_top), Vector2(c0 + t.car_rear_slant_px + g, roof + g),
		Vector2(c1 - t.car_windshield_slant_px - g, roof + g), Vector2(c1 - g * 2.0, body_top)])
	draw_colored_polygon(glass, t.car_glass_color)
	draw_rect(Rect2(c0 + t.car_rear_slant_px + g, roof + g, g, t.car_cabin_height_px - g), t.car_glass_shine_color)
	var pillar_x := roundf((c0 + c1) * 0.5)
	draw_rect(Rect2(pillar_x, roof, t.car_pillar_px, t.car_cabin_height_px), t.car_body_color)

	# Body with a light top line and a dark bottom line.
	draw_rect(Rect2(0.0, body_top, length, t.car_body_height_px), t.car_body_color)
	draw_rect(Rect2(0.0, body_top, length, t.car_highlight_px), t.car_body_light_color)
	draw_rect(Rect2(0.0, body_bottom - t.car_stripe_px, length, t.car_stripe_px), t.car_body_dark_color)

	# Lamps. The taillight turns bright while braking.
	draw_rect(Rect2(length - t.car_light_w_px, body_top + t.car_highlight_px, t.car_light_w_px, t.car_light_h_px), t.car_headlight_color)
	var tail := t.car_brakelight_color if brake_input > t.brake_glow_min_input else t.car_taillight_color
	draw_rect(Rect2(0.0, body_top + t.car_highlight_px, t.car_light_w_px, t.car_light_h_px), tail)

	# Wheels in dark arches, a rim mark that turns with the distance driven.
	for wx in [t.car_wheel_inset_px, length - t.car_wheel_inset_px]:
		var center := Vector2(wx, -t.car_wheel_radius_px)
		draw_circle(center, t.car_wheel_radius_px + t.car_arch_extra_px, t.car_tire_color)
		draw_circle(center, t.car_hub_radius_px, t.car_rim_color)
		draw_set_transform(center, wheel_angle)
		draw_rect(Rect2(-0.5, -t.car_wheel_radius_px + 0.5, 1.0, t.car_wheel_radius_px - t.car_hub_radius_px), t.car_rim_color)
		draw_rect(Rect2(-0.5, t.car_hub_radius_px - 0.5, 1.0, t.car_wheel_radius_px - t.car_hub_radius_px), t.car_rim_color)
		draw_set_transform(Vector2.ZERO)
