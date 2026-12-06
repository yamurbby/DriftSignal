class_name DSSignalRules
extends RefCounted
## Pure Signal Lock rules (no scene needed, testable headless).


## One Clarity step inside an unlocked zone. In the band: rises to 1 in lock_seconds.
## Out of the band: falls slowly at decay_per_second (not a reset). Result is clamped to 0..1.
static func clarity_step(clarity: float, in_band: bool, delta: float, lock_seconds: float, decay_per_second: float) -> float:
	if in_band:
		if lock_seconds <= 0.0:
			return 1.0
		clarity += delta / lock_seconds
	else:
		clarity -= maxf(0.0, decay_per_second) * delta
	return clampf(clarity, 0.0, 1.0)


## Meters from `from_m` forward to `to_m` on a loop (0 .. loop_length).
static func ahead_on_loop(from_m: float, to_m: float, loop_length_m: float) -> float:
	return fposmod(to_m - from_m, loop_length_m)
