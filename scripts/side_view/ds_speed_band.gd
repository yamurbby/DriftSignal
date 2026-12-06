class_name DSSpeedBand
extends RefCounted
## Pure speed band rules (no scene needed, testable headless).

enum Band { NONE, LOW, MID, HIGH }

const NAMES := ["--", "LOW", "MID", "HIGH"]


## Which band a speed sits in. Edges count as inside.
static func band_for(speed_kmh: float, t: DSSideTuning) -> int:
	if speed_kmh >= t.low_min_kmh and speed_kmh <= t.low_max_kmh:
		return Band.LOW
	if speed_kmh >= t.mid_min_kmh and speed_kmh <= t.mid_max_kmh:
		return Band.MID
	if speed_kmh >= t.high_min_kmh and speed_kmh <= t.high_max_kmh:
		return Band.HIGH
	return Band.NONE


static func band_range(band: int, t: DSSideTuning) -> Vector2:
	match band:
		Band.LOW:
			return Vector2(t.low_min_kmh, t.low_max_kmh)
		Band.MID:
			return Vector2(t.mid_min_kmh, t.mid_max_kmh)
		Band.HIGH:
			return Vector2(t.high_min_kmh, t.high_max_kmh)
	return Vector2.ZERO


static func band_name(band: int) -> String:
	return NAMES[band]


## One physics step of the forward-only speed model. throttle = pedal position 0..1 (see pedal_step). Returns the new speed in m/s (never below 0).
static func step_speed(speed_mps: float, throttle: float, brake: float, t: DSSideTuning, delta: float) -> float:
	var max_mps := t.max_speed_kmh / 3.6
	var launch := lerpf(t.launch_accel_share, 1.0, clampf(speed_mps * 3.6 / t.launch_full_kmh, 0.0, 1.0))
	var push := t.throttle_accel * throttle * launch * maxf(0.0, 1.0 - speed_mps / max_mps)
	var slow := t.coast_decel + t.drag_per_meter * speed_mps * speed_mps + t.brake_decel * brake
	if speed_mps <= 0.0:
		slow = 0.0
	return maxf(0.0, speed_mps + (push - slow) * delta)


## Gas pedal follows the key with a ramp, so speed builds up instead of jumping.
static func pedal_step(pedal: float, key: float, t: DSSideTuning, delta: float) -> float:
	if key > pedal:
		return minf(key, pedal + t.throttle_rise_per_second * delta)
	return maxf(key, pedal - t.throttle_fall_per_second * delta)
