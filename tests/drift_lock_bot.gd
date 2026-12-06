extends SceneTree
## Drift lock bot: can a keyboard player lock a signal in each drift band?
##
## Run headless (takes about a minute, real time):
##   & $G --headless --path D:\DriftSignalGodot --script res://tests/drift_lock_bot.gd
##
## The bot loads the test track and drives the car only through the real input actions
## (accelerate, steer_left, steer_right, handbrake), like a player on a keyboard:
## a handbrake flick into a right-hand slide, then W/A/D to keep |slip| near the band center,
## and a new flick whenever the slide ends. Clarity follows the real rule (PORT_NOTES §3).
## Per band: PASS if the signal locks within the time limit. Exit code 0 = all pass, 1 = any fail.
## It measures playability, not feel.

const SETTINGS_PATH := "res://resources/drift_bot_settings.tres"
const SCENE_PATH := "res://scenes/test_track.tscn"
const ACTIONS := ["accelerate", "brake", "steer_left", "steer_right", "handbrake"]

var _car: DSCar
var _det: DSDriftDetector
var _s: DSDriftBotSettings


func _initialize() -> void:
	_s = load(SETTINGS_PATH)
	var scene: Node = load(SCENE_PATH).instantiate()
	root.add_child(scene)
	_car = scene.get_node("Car")
	_det = scene.get_node("Car/DriftDetector")
	_run()


func _run() -> void:
	await physics_frame
	var t := _car.tuning
	var bands := [
		[DSDriftDetector.Band.SHALLOW, t.shallow_min_deg, t.shallow_max_deg],
		[DSDriftDetector.Band.MID, t.mid_min_deg, t.mid_max_deg],
		[DSDriftDetector.Band.DEEP, t.deep_min_deg, t.deep_max_deg],
	]
	var failed := 0
	print("DRIFT LOCK BOT  (time limit %.0f s per band)" % _s.time_limit_seconds)
	for b in bands:
		var result: Dictionary = await _try_band(b[0], b[1], b[2])
		var name: String = DSDriftDetector.BAND_NAMES[b[0]]
		if result.locked:
			print("PASS  %-7s locked at %4.1f s   flicks %d  spins %d" % [name, result.time, result.flicks, result.spins])
		else:
			failed += 1
			print("FAIL  %-7s not locked, best clarity %.1f%%   flicks %d  spins %d" % [name, result.best * 100.0, result.flicks, result.spins])
	print("RESULT: %s" % ("ALL PASS" if failed == 0 else "%d of 3 FAILED" % failed))
	quit(0 if failed == 0 else 1)


func _try_band(band: int, lo: float, hi: float) -> Dictionary:
	_car.reset_to_spawn()
	_release_all()
	await physics_frame
	var center := (lo + hi) * 0.5
	var dt := 1.0 / Engine.physics_ticks_per_second
	var frames := int(_s.time_limit_seconds * Engine.physics_ticks_per_second)
	var flick_total := _s.flick_steer_frames + _s.flick_handbrake_frames
	var flick_left := 0
	var flicks := 0
	var spins := 0
	var was_spinning := false
	var clarity := 0.0
	var best := 0.0
	for i in frames:
		var a := absf(_det.slip_angle_deg)
		if flick_left > 0:
			flick_left -= 1
			_key("accelerate", true)
			_key("steer_right", true)
			_key("steer_left", false)
			_key("handbrake", flick_left < _s.flick_handbrake_frames)
		elif _det.is_drifting:
			_key("handbrake", false)
			_key("steer_right", a < center - _s.angle_deadband_deg)
			_key("steer_left", a > center + _s.angle_deadband_deg)
			_key("accelerate", a < center + _s.throttle_over_center_deg or _det.speed_kmh < _s.keep_gas_below_kmh)
		else:
			_key("handbrake", false)
			_key("steer_left", false)
			_key("steer_right", false)
			_key("accelerate", true)
			if _det.speed_kmh > _s.reflick_min_speed_kmh:
				flick_left = flick_total
				flicks += 1
		await physics_frame

		var spin_started := _det.is_spinning and not was_spinning
		was_spinning = _det.is_spinning
		if spin_started:
			spins += 1
		clarity = _clarity_step(clarity, dt, band, spin_started)
		best = maxf(best, clarity)
		if clarity >= 1.0:
			_release_all()
			return {"locked": true, "time": (i + 1) * dt, "best": 1.0, "flicks": flicks, "spins": spins}
	_release_all()
	return {"locked": false, "time": 0.0, "best": best, "flicks": flicks, "spins": spins}


## Same rule as FDSClarityMath::Step in the Unreal project (PORT_NOTES §3).
func _clarity_step(c: float, dt: float, band: int, spin_started: bool) -> float:
	if _det.is_drifting and not _det.is_spinning:
		var rate := 1.0 if _det.current_band == band else maxf(0.0, _s.wrong_band_rate)
		c += dt / _s.lock_seconds * rate
	elif spin_started:
		c -= maxf(0.0, _s.spin_penalty)
	else:
		c -= maxf(0.0, _s.decay_per_second) * dt
	return clampf(c, 0.0, 1.0)


func _key(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)
