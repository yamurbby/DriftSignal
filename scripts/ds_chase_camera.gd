class_name DSChaseCamera
extends Camera3D
## Follows the car from behind. The camera's heading blends between the car's nose and its
## direction of travel, so a drift angle stays visible. Position has no lag; only the heading
## is smoothed. Runs after the car (process_physics_priority set in the scene).

@export var target: DSCar
@export var tuning: DSChaseCameraTuning

var _heading := Vector3.FORWARD
var _last_target_pos := Vector3.ZERO


func _ready() -> void:
	if target != null:
		target.respawned.connect(snap_behind)
		snap_behind()


## Put the camera straight behind the car at once (start, respawn).
func snap_behind() -> void:
	_heading = _flat_forward()
	_last_target_pos = target.global_position
	_place()


func _physics_process(delta: float) -> void:
	if target == null or tuning == null:
		return

	var target_pos := target.global_position
	var snap := target_pos.distance_to(_last_target_pos) > tuning.snap_distance
	_last_target_pos = target_pos

	var desired := _flat_forward()
	var vel := Vector3(target.velocity.x, 0.0, target.velocity.z)
	var speed_kmh := vel.length() / DSCar.KMH_TO_MS
	if speed_kmh > tuning.velocity_min_speed_kmh and vel.dot(desired) > 0.0:
		desired = desired.slerp(vel.normalized(), tuning.velocity_weight).normalized()

	if snap:
		_heading = _flat_forward()
	else:
		var k := 1.0 - exp(-tuning.yaw_smoothing * delta)
		_heading = _heading.slerp(desired, k).normalized()

	fov = tuning.base_fov + tuning.speed_fov_add * clampf(speed_kmh / tuning.fov_full_speed_kmh, 0.0, 1.0)
	_place()


func _place() -> void:
	if tuning == null:
		return
	var target_pos := target.global_position
	global_position = target_pos - _heading * tuning.distance + Vector3.UP * tuning.height
	look_at(target_pos + Vector3.UP * tuning.look_height, Vector3.UP)


func _flat_forward() -> Vector3:
	var f := -target.global_basis.z
	f.y = 0.0
	return f.normalized()
