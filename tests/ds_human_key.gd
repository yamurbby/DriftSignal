class_name DSHumanKey
extends RefCounted
## One key pressed like a person would: a wanted change lands after a random reaction delay,
## and the key keeps each state at least min_press. Used by the side-view bots.

var down := false
var pending := false
var pending_at := 0.0
var last_change := -1000.0
var presses := 0


func update(want: bool, now: float, rng: RandomNumberGenerator, s: DSSpeedBandBotSettings) -> void:
	if want == down:
		pending = false
		return
	if not pending:
		pending = true
		pending_at = now + rng.randf_range(s.reaction_min_ms, s.reaction_max_ms) / 1000.0
	if now >= pending_at and now - last_change >= s.min_press_ms / 1000.0:
		down = want
		pending = false
		last_change = now
		if down:
			presses += 1


## Band-holding driver used by both bots: gas taps below the band center, brake when clearly over.
static func drive(gas: DSHumanKey, brake: DSHumanKey, speed_kmh: float, center_kmh: float, now: float,
		rng: RandomNumberGenerator, s: DSSpeedBandBotSettings) -> void:
	var want_gas := gas.down
	if speed_kmh < center_kmh - s.gas_on_below_kmh:
		want_gas = true
	elif speed_kmh > center_kmh - s.gas_off_above_kmh:
		want_gas = false
	var want_brake := brake.down
	if speed_kmh > center_kmh + s.brake_on_above_kmh:
		want_brake = true
	elif speed_kmh < center_kmh + s.brake_off_below_kmh:
		want_brake = false
	gas.update(want_gas, now, rng, s)
	brake.update(want_brake, now, rng, s)
