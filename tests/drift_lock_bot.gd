extends SceneTree
## Drift bot: can a keyboard player drift this car well enough for Signal Lock?
##
## Run headless. --fixed-fps 60 makes it run faster than real time (same physics, a few seconds total):
##   & $G --headless --path D:\DriftSignalGodot --fixed-fps 60 --script res://tests/drift_lock_bot.gd
##
## The bot loads the test track and drives the car only through the real input actions, like a
## player on a keyboard, with human-like timing: every key change lands a random reaction time
## after the bot "sees" the need, and a key stays put for a minimum press time.
## Each band (SHALLOW / MID / DEEP) gets three tests, several tries each with different random timing:
##   lock     the signal locks under the real Clarity rule (PORT_NOTES §3) within the time limit
##   hold     one drift stays in the band without a break for hold_pass_seconds (bot stops at hold_target_seconds);
##            prints duration together with the slip angle (mean, min-max) and the share of time in the band
##   recover  after a drift, lift and countersteer: straight again within recovery_limit_seconds, no spin
## A test passes when required_successes of the tries succeed. Exit code 0 = everything passes.
## It measures playability, not feel. Numbers: resources/drift_bot_settings.tres.

const SETTINGS_PATH := "res://resources/drift_bot_settings.tres"
const SCENE_PATH := "res://scenes/test_track.tscn"

var _car: DSCar
var _det: DSDriftDetector
var _s: DSDriftBotSettings
var _keys: HumanKeys
var _frame := 0
var _dt := 0.0
var _flick_phase := 0  # 0 none, 1 steering, 2 handbrake
var _flick_frames := 0
var _last_flick_end := -100000


## Keyboard with human timing. want() asks for a key state; tick() applies it after a random
## reaction delay, and never sooner than min_press after that key's last change.
class HumanKeys:
	const ACTIONS := ["accelerate", "brake", "steer_left", "steer_right", "handbrake"]
	var rng := RandomNumberGenerator.new()
	var react_min := 0
	var react_max := 0
	var min_press := 0
	var actual := {}
	var pending := {}
	var changed_at := {}

	func _init(seed_value: int, react_min_frames: int, react_max_frames: int, min_press_frames: int) -> void:
		rng.seed = seed_value
		react_min = react_min_frames
		react_max = react_max_frames
		min_press = min_press_frames
		release_all()

	func want(action: String, on: bool, frame: int) -> void:
		if is_on(action) == on:
			pending.erase(action)
			return
		if pending.has(action) and pending[action][0] == on:
			return
		pending[action] = [on, frame + rng.randi_range(react_min, react_max)]

	func tick(frame: int) -> void:
		for action in pending.keys():
			var p: Array = pending[action]
			if frame >= p[1] and frame - changed_at.get(action, -100000) >= min_press:
				if p[0]:
					Input.action_press(action)
				else:
					Input.action_release(action)
				actual[action] = p[0]
				changed_at[action] = frame
				pending.erase(action)

	func is_on(action: String) -> bool:
		return actual.get(action, false)

	func release_all() -> void:
		for a in ACTIONS:
			Input.action_release(a)
		actual.clear()
		pending.clear()
		changed_at.clear()


func _initialize() -> void:
	Engine.max_fps = 0
	_s = load(SETTINGS_PATH)
	var scene: Node = load(SCENE_PATH).instantiate()
	root.add_child(scene)
	_car = scene.get_node("Car")
	_det = scene.get_node("Car/DriftDetector")
	_dt = 1.0 / Engine.physics_ticks_per_second
	_run()


func _run() -> void:
	await physics_frame
	var t := _car.tuning
	var bands := [
		[DSDriftDetector.Band.SHALLOW, t.shallow_min_deg, t.shallow_max_deg],
		[DSDriftDetector.Band.MID, t.mid_min_deg, t.mid_max_deg],
		[DSDriftDetector.Band.DEEP, t.deep_min_deg, t.deep_max_deg],
	]
	var n := _s.attempts_per_band
	print("DRIFT BOT  %d tries per test, pass = %d of %d.  Reaction %d-%d ms, min press %d ms." % [
		n, _s.required_successes, n, _s.reaction_min_ms, _s.reaction_max_ms, _s.min_press_ms])
	var failed := 0
	for b in bands:
		var band: int = b[0]
		var center: float = (b[1] + b[2]) * 0.5
		var name: String = DSDriftDetector.BAND_NAMES[band]
		print("")
		print("%s (%.0f-%.0f°)" % [name, b[1], b[2]])
		var results := []

		# Lock
		var ok := 0
		var parts := []
		for i in n:
			var r: Dictionary = await _lock_try(band, center, i)
			if r.locked:
				ok += 1
				parts.append("%.1fs" % r.time)
			else:
				parts.append("no(%d%%)" % floori(r.best * 100.0))
		failed += _report("lock", ok, "locked at: " + " ".join(parts))

		# Hold
		ok = 0
		parts = []
		var best: Dictionary = {}
		for i in n:
			var r: Dictionary = await _hold_try(band, center, i)
			if r.run >= _s.hold_pass_seconds:
				ok += 1
			parts.append("%.1fs" % r.run)
			if best.is_empty() or r.run > best.run:
				best = r
		failed += _report("hold", ok, "longest in band: " + " ".join(parts))
		if not best.is_empty() and best.drift.has("time"):
			var d: Dictionary = best.drift
			print("          best try: that drift lasted %.1f s, slip mean %.0f° (%.0f-%.0f°), %.0f%% of it in %s" % [
				d.time, d.mean, d.min, d.max, d.share * 100.0, name])

		# Recover
		ok = 0
		parts = []
		var spins := 0
		for i in n:
			var r: Dictionary = await _recover_try(band, center, i)
			if r.ok:
				ok += 1
				parts.append("%.1fs" % r.time)
			else:
				parts.append(r.why)
			if r.why == "spin":
				spins += 1
		failed += _report("recover", ok, "straight after: " + " ".join(parts) + ("   (spins %d)" % spins))

	print("")
	print("RESULT: %s" % ("ALL PASS" if failed == 0 else "%d of 9 tests FAILED" % failed))
	quit(0 if failed == 0 else 1)


## Prints one line; returns 1 when the test failed.
func _report(test: String, ok: int, detail: String) -> int:
	var passed := ok >= _s.required_successes
	print("  %-4s  %-7s %d/%d   %s" % ["PASS" if passed else "FAIL", test, ok, _s.attempts_per_band, detail])
	return 0 if passed else 1


# ---------- tests ----------

func _lock_try(band: int, center: float, attempt: int) -> Dictionary:
	await _begin_try(attempt, band, 0)
	var clarity := 0.0
	var best := 0.0
	var was_spinning := false
	for i in _frames(_s.time_limit_seconds):
		_drive(center)
		await _step()
		var spin_started := _det.is_spinning and not was_spinning
		was_spinning = _det.is_spinning
		clarity = _clarity_step(clarity, band, spin_started)
		best = maxf(best, clarity)
		if clarity >= 1.0:
			return {"locked": true, "time": (i + 1) * _dt, "best": 1.0}
	return {"locked": false, "time": 0.0, "best": best}


func _hold_try(band: int, center: float, attempt: int) -> Dictionary:
	await _begin_try(attempt, band, 1)
	var run := 0
	var best_run := 0
	var best_drift := {}
	var cur := {}
	var cur_best_run := 0
	for i in _frames(_s.hold_time_limit_seconds):
		_drive(center)
		await _step()
		if _det.is_drifting:
			if cur.is_empty():
				cur = {"frames": 0, "sum": 0.0, "min": 1000.0, "max": 0.0, "in": 0}
				cur_best_run = 0
			var a := absf(_det.slip_angle_deg)
			cur.frames += 1
			cur.sum += a
			cur.min = minf(cur.min, a)
			cur.max = maxf(cur.max, a)
			if _det.current_band == band:
				cur.in += 1
				run += 1
			else:
				run = 0
			cur_best_run = maxi(cur_best_run, run)
			if cur_best_run > best_run:
				best_run = cur_best_run
				best_drift = _summary(cur)
			if run >= _frames(_s.hold_target_seconds):
				break
		else:
			run = 0
			if not cur.is_empty() and cur_best_run == best_run and best_run > 0:
				best_drift = _summary(cur)
			cur = {}
	if not cur.is_empty() and cur_best_run == best_run and best_run > 0:
		best_drift = _summary(cur)
	return {"run": best_run * _dt, "drift": best_drift}


func _recover_try(band: int, center: float, attempt: int) -> Dictionary:
	await _begin_try(attempt, band, 2)
	var drift_frames := 0
	var started := false
	for i in _frames(_s.recovery_entry_time_limit_seconds):
		_drive(center)
		await _step()
		drift_frames = drift_frames + 1 if _det.is_drifting else 0
		if drift_frames >= _frames(_s.recovery_start_after_seconds):
			started = true
			break
	if not started:
		return {"ok": false, "time": 0.0, "why": "no-drift"}

	var settle := 0
	for i in _frames(_s.recovery_limit_seconds):
		var a := absf(_det.slip_angle_deg)
		var counter := "steer_left" if _det.slip_angle_deg < 0.0 else "steer_right"
		var into := "steer_right" if counter == "steer_left" else "steer_left"
		_keys.want("accelerate", false, _frame)
		_keys.want("handbrake", false, _frame)
		_keys.want(into, false, _frame)
		_keys.want(counter, a > _s.recovery_release_deg, _frame)
		await _step()
		if _det.is_spinning:
			return {"ok": false, "time": 0.0, "why": "spin"}
		if absf(_det.slip_angle_deg) < _s.straight_slip_deg and absf(_car.yaw_rate) < _s.straight_yaw_rate:
			settle += 1
			if settle >= _frames(_s.straight_settle_seconds):
				return {"ok": true, "time": (i + 1) * _dt, "why": ""}
		else:
			settle = 0
	return {"ok": false, "time": 0.0, "why": "slow"}


# ---------- driver ----------

func _begin_try(attempt: int, band: int, test: int) -> void:
	if _keys != null:
		_keys.release_all()
	_keys = HumanKeys.new(_s.seed + attempt + 100 * band + 1000 * test,
		_frames_ms(_s.reaction_min_ms), _frames_ms(_s.reaction_max_ms), _frames_ms(_s.min_press_ms))
	_car.reset_to_spawn()
	_flick_phase = 0
	_flick_frames = 0
	_last_flick_end = -100000
	await _step()


func _step() -> void:
	_keys.tick(_frame)
	await physics_frame
	_frame += 1


## One frame of driving toward a band: flick into a slide, then W/A/D around the band center.
func _drive(center: float) -> void:
	if _flick_phase > 0:
		_drive_flick()
	elif _det.is_drifting:
		var a := absf(_det.slip_angle_deg)
		var counter := "steer_left" if _det.slip_angle_deg < 0.0 else "steer_right"
		var into := "steer_right" if counter == "steer_left" else "steer_left"
		_keys.want("handbrake", false, _frame)
		_keys.want(into, a < center - _s.angle_deadband_deg, _frame)
		_keys.want(counter, a > center + _s.angle_deadband_deg, _frame)
		_keys.want("accelerate", a < center + _s.throttle_over_center_deg or _det.speed_kmh < _s.keep_gas_below_kmh, _frame)
	else:
		_keys.want("handbrake", false, _frame)
		_keys.want("steer_left", false, _frame)
		_keys.want("steer_right", false, _frame)
		_keys.want("accelerate", true, _frame)
		if _det.speed_kmh > _s.reflick_min_speed_kmh and _frame - _last_flick_end >= _frames_ms(_s.reflick_cooldown_ms):
			_flick_phase = 1
			_flick_frames = 0


func _drive_flick() -> void:
	_keys.want("accelerate", true, _frame)
	_keys.want("steer_left", false, _frame)
	_keys.want("steer_right", true, _frame)
	if _flick_phase == 1:
		_keys.want("handbrake", false, _frame)
		if _keys.is_on("steer_right"):
			_flick_frames += 1
			if _flick_frames >= _frames_ms(_s.flick_steer_ms):
				_flick_phase = 2
				_flick_frames = 0
	else:
		_keys.want("handbrake", true, _frame)
		if _keys.is_on("handbrake"):
			_flick_frames += 1
			if _flick_frames >= _frames_ms(_s.flick_handbrake_ms):
				_flick_phase = 0
				_last_flick_end = _frame
				_keys.want("handbrake", false, _frame)


# ---------- helpers ----------

## Same rule as FDSClarityMath::Step in the Unreal project (PORT_NOTES §3).
func _clarity_step(c: float, band: int, spin_started: bool) -> float:
	if _det.is_drifting and not _det.is_spinning:
		var rate := 1.0 if _det.current_band == band else maxf(0.0, _s.wrong_band_rate)
		c += _dt / _s.lock_seconds * rate
	elif spin_started:
		c -= maxf(0.0, _s.spin_penalty)
	else:
		c -= maxf(0.0, _s.decay_per_second) * _dt
	return clampf(c, 0.0, 1.0)


func _summary(d: Dictionary) -> Dictionary:
	return {"time": d.frames * _dt, "mean": d.sum / maxi(d.frames, 1), "min": d.min, "max": d.max,
		"share": float(d.in) / maxi(d.frames, 1)}


func _frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func _frames_ms(ms: float) -> int:
	return roundi(ms / 1000.0 * Engine.physics_ticks_per_second)
