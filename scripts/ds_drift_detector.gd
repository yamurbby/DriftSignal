class_name DSDriftDetector
extends Node
## Reads the car's slip angle and speed every physics frame and decides
## grip / DRIFT / SPIN and the drift band. Port of UDSDriftComponent (see PORT_NOTES §1).
## Runs after the car (process_physics_priority set in the scene).

signal drift_started
signal drift_ended
signal band_changed(band: Band)

enum Band { NONE, SHALLOW, MID, DEEP }

const BAND_NAMES := ["NONE", "SHALLOW", "MID", "DEEP"]

@export var car: DSCar

## Signed, degrees. Positive = velocity points to the right of the nose.
var slip_angle_deg := 0.0
var speed_kmh := 0.0
var is_drifting := false
var is_spinning := false
var current_band: Band = Band.NONE


func _physics_process(_delta: float) -> void:
	if car == null or car.tuning == null:
		_clear()
		return
	var t := car.tuning

	var vel := Vector3(car.velocity.x, 0.0, car.velocity.z)
	speed_kmh = vel.length() / DSCar.KMH_TO_MS

	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := car.global_basis.x
	right.y = 0.0
	right = right.normalized()

	var too_slow_for_slip := speed_kmh < t.drift_low_speed_grip_kmh
	var too_slow_to_spin := speed_kmh < t.spin_report_min_speed_kmh
	slip_angle_deg = 0.0
	var moving_backward := false
	if not too_slow_for_slip:
		slip_angle_deg = rad_to_deg(atan2(vel.dot(right), vel.dot(fwd)))
		moving_backward = vel.dot(fwd) < 0.0

	var abs_angle := absf(slip_angle_deg)
	# Differs from the C++: driving in reverse is never a spin (the C++ reported SPIN when reversing above 10 km/h).
	is_spinning = not too_slow_for_slip and not too_slow_to_spin and not car.is_reversing \
		and abs_angle > t.drift_spin_angle_deg
	var can_drift := not too_slow_for_slip and not too_slow_to_spin and not moving_backward \
		and not car.is_reversing and not is_spinning

	var was_drifting := is_drifting
	if not can_drift:
		is_drifting = false
	elif is_drifting:
		is_drifting = speed_kmh >= t.drift_exit_speed_kmh and abs_angle >= t.drift_exit_angle_deg
	else:
		is_drifting = speed_kmh >= t.drift_enter_speed_kmh and abs_angle >= t.drift_enter_angle_deg

	var previous_band := current_band
	current_band = _select_band(abs_angle, t) if is_drifting else Band.NONE

	if is_drifting != was_drifting:
		if is_drifting:
			drift_started.emit()
		else:
			drift_ended.emit()
	if current_band != previous_band:
		band_changed.emit(current_band)


## "DRIFT", "SPIN" or "grip".
func state_label() -> String:
	if is_drifting:
		return "DRIFT"
	if is_spinning:
		return "SPIN"
	return "grip"


## Band name, or "OVER" past the deep band's upper edge.
func band_label() -> String:
	if car != null and car.tuning != null and not car.is_reversing and absf(slip_angle_deg) > car.tuning.deep_max_deg:
		return "OVER"
	return BAND_NAMES[current_band]


func _select_band(abs_angle: float, t: DSVehicleTuning) -> Band:
	var pad := maxf(0.0, t.band_hysteresis_deg)
	match current_band:
		Band.SHALLOW:
			if _in_band(abs_angle, t.shallow_min_deg, t.shallow_max_deg, pad):
				return Band.SHALLOW
		Band.MID:
			if _in_band(abs_angle, t.mid_min_deg, t.mid_max_deg, pad):
				return Band.MID
		Band.DEEP:
			if _in_band(abs_angle, t.deep_min_deg, t.deep_max_deg, pad):
				return Band.DEEP
	# Deepest first, so a shared edge belongs to the deeper band.
	if _in_band(abs_angle, t.deep_min_deg, t.deep_max_deg, 0.0):
		return Band.DEEP
	if _in_band(abs_angle, t.mid_min_deg, t.mid_max_deg, 0.0):
		return Band.MID
	if _in_band(abs_angle, t.shallow_min_deg, t.shallow_max_deg, 0.0):
		return Band.SHALLOW
	return Band.NONE


static func _in_band(angle: float, lo: float, hi: float, pad: float) -> bool:
	if lo > hi:
		return false
	return angle >= lo - pad and angle <= hi + pad


func _clear() -> void:
	var was_drifting := is_drifting
	var previous_band := current_band
	slip_angle_deg = 0.0
	speed_kmh = 0.0
	is_drifting = false
	is_spinning = false
	current_band = Band.NONE
	if was_drifting:
		drift_ended.emit()
	if previous_band != Band.NONE:
		band_changed.emit(Band.NONE)
