class_name DSSideCamera
extends Camera2D
## Follows the car on x only. The car sits left of center by camera_lead_px, and the camera looks
## further ahead as speed grows (camera_lead_per_kmh), so rising speed shows as the car sliding left.
## Height stays fixed.

@export var target: DSSideCar
@export var tuning: DSSideTuning

var _lead := 0.0


func _ready() -> void:
	_lead = tuning.camera_lead_px
	_follow()
	reset_smoothing()


func _process(delta: float) -> void:
	var want := tuning.camera_lead_px + target.speed_kmh() * tuning.camera_lead_per_kmh
	_lead = lerpf(_lead, want, 1.0 - exp(-tuning.camera_lead_response * delta))
	_follow()


func _follow() -> void:
	if target:
		global_position = Vector2(roundf(target.global_position.x + _lead), tuning.camera_center_y_px)
