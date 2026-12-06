class_name DSSideCarLights
extends Node2D
## Headlight beam and brake glow for DSSideCar. Give this node a CanvasItemMaterial with additive blend.

@onready var car: DSSideCar = get_parent()
var _braking := false


func _ready() -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	var braking := car.brake_input > car.tuning.brake_glow_min_input
	if braking != _braking:
		_braking = braking
		queue_redraw()


func _draw() -> void:
	var t := car.tuning
	var length := roundf(t.car_length_m * t.pixels_per_meter)
	var lamp_y := -t.car_body_lift_px - t.car_body_height_px + t.car_highlight_px + t.car_light_h_px * 0.5
	var lamp := Vector2(length, lamp_y)
	var clear := Color(t.beam_color, 0.0)
	draw_polygon(PackedVector2Array([lamp + Vector2(0, -1), lamp + Vector2(t.beam_length_px, -t.beam_half_height_px),
		lamp + Vector2(t.beam_length_px, t.beam_half_height_px), lamp + Vector2(0, 1)]),
		PackedColorArray([t.beam_color, clear, clear, t.beam_color]))
	if _braking:
		var tail := Vector2(t.car_light_w_px * 0.5, lamp_y)
		for i in t.brake_glow_rings:
			var r := t.brake_glow_radius_px * float(t.brake_glow_rings - i) / float(t.brake_glow_rings)
			draw_circle(tail, r, Color(t.brake_glow_color, t.brake_glow_color.a / float(t.brake_glow_rings)))
