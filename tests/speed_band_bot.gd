extends SceneTree
## Side-view speed band bot. Run:
##   godot --headless --path . --fixed-fps 60 --script res://tests/speed_band_bot.gd
## For each band, from a standstill: bring the speed into the band and hold it, with human key timing
## (random reaction delay, minimum key press). Prints per try the longest unbroken hold, and per band PASS/FAIL.
## Also prints the full-brake stopping distance. Exit code 0 = all bands pass.

const SCENE := "res://scenes/side_view/side_street.tscn"
const SETTINGS := "res://resources/side_view/speed_band_bot_settings.tres"


class HumanKey:
	## One key with human timing: a wanted change lands after a random reaction delay,
	## and a key keeps each state at least min_press seconds.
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


var s: DSSpeedBandBotSettings
var tuning: DSSideTuning
var scene: Node
var car: DSSideCar
var rng := RandomNumberGenerator.new()
var gas := HumanKey.new()
var brake := HumanKey.new()

var bands := [DSSpeedBand.Band.LOW, DSSpeedBand.Band.MID, DSSpeedBand.Band.HIGH]
var band_i := 0
var attempt := 0
var t := 0.0
var first_in_band := -1.0
var best_hold := 0.0
var hold_presses_start := 0
var successes := 0
var all_pass := true
var phase := "band"   # band -> brake -> done
var brake_dist_start := 0.0


func _initialize() -> void:
	Engine.max_fps = 0
	s = load(SETTINGS)
	_start_try()


func _start_try() -> void:
	if scene:
		scene.queue_free()
	scene = load(SCENE).instantiate()
	root.add_child(scene)
	car = scene.get_node("Car")
	tuning = car.tuning
	rng.seed = s.seed + attempt
	gas = HumanKey.new()
	brake = HumanKey.new()
	t = 0.0
	first_in_band = -1.0
	best_hold = 0.0


func _physics_process(delta: float) -> bool:
	if phase == "band":
		return _band_step(delta)
	if phase == "brake":
		return _brake_step()
	return true


func _band_step(delta: float) -> bool:
	t += delta
	var band: int = bands[band_i]
	var r := DSSpeedBand.band_range(band, tuning)
	var center := (r.x + r.y) * 0.5
	var v := car.speed_kmh()

	var want_gas := gas.down
	if v < center - s.gas_on_below_kmh:
		want_gas = true
	elif v > center - s.gas_off_above_kmh:
		want_gas = false
	var want_brake := brake.down
	if v > center + s.brake_on_above_kmh:
		want_brake = true
	elif v < center + s.brake_off_below_kmh:
		want_brake = false
	gas.update(want_gas, t, rng, s)
	brake.update(want_brake, t, rng, s)
	car.override_throttle = 1.0 if gas.down else 0.0
	car.override_brake = 1.0 if brake.down else 0.0

	if car.band == band:
		if first_in_band < 0.0:
			first_in_band = t
			hold_presses_start = gas.presses + brake.presses
		best_hold = maxf(best_hold, car.time_in_band)

	if best_hold >= s.hold_cap_seconds or t >= s.time_limit_seconds:
		var ok := best_hold >= s.hold_pass_seconds
		if ok:
			successes += 1
		var presses := gas.presses + brake.presses - hold_presses_start
		var in_time := maxf(0.001, t - first_in_band) if first_in_band >= 0.0 else 0.0
		print("  %-4s try %d: %s  longest hold %5.2f s  (in band after %s, key presses/s after that %.1f)" % [
			DSSpeedBand.band_name(band), attempt + 1, "ok  " if ok else "FAIL", best_hold,
			("%.1f s" % first_in_band) if first_in_band >= 0.0 else "never",
			(presses / in_time) if in_time > 0.0 else 0.0])
		attempt += 1
		if attempt >= s.attempts_per_band:
			var pass_band := successes >= s.required_successes
			all_pass = all_pass and pass_band
			print("%s %s-%s km/h: %s (%d/%d tries held %.0f s)" % [DSSpeedBand.band_name(band), r.x, r.y,
				"PASS" if pass_band else "FAIL", successes, s.attempts_per_band, s.hold_pass_seconds])
			band_i += 1
			attempt = 0
			successes = 0
			if band_i >= bands.size():
				_start_brake_test()
				return false
		_start_try()
	return false


func _start_brake_test() -> void:
	phase = "brake"
	attempt = 0
	_start_try()
	car.speed_mps = s.brake_test_from_kmh / 3.6
	car.override_throttle = 0.0
	car.override_brake = 1.0
	brake_dist_start = car.distance_m


func _brake_step() -> bool:
	t += 1.0 / Engine.physics_ticks_per_second
	if car.speed_mps <= 0.0:
		print("BRAKE %.0f -> 0 km/h: %.1f m, %.1f s" % [s.brake_test_from_kmh, car.distance_m - brake_dist_start, t])
		print("RESULT: %s" % ("ALL PASS" if all_pass else "SOME FAIL"))
		phase = "done"
		quit(0 if all_pass else 1)
	return false
