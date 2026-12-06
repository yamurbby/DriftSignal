class_name DSSideCamera
extends Camera2D
## Follows the car on x only; the car sits left of center by camera_lead_px. Height stays fixed.

@export var target: DSSideCar
@export var tuning: DSSideTuning


func _ready() -> void:
	_follow()
	reset_smoothing()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if target:
		global_position = Vector2(roundf(target.global_position.x + tuning.camera_lead_px), tuning.camera_center_y_px)
