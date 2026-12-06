extends SceneTree
## Side-view Signal Lock bot. Run:
##   godot --headless --path . --fixed-fps 60 --script res://tests/signal_lock_bot.gd
## Drives the street from a standstill like a keyboard player (human key timing), always aiming for the
## band of the next unlocked signal, and lets the real DSSignalManager lock them. Lock order, time, lap
## and the time spent in each zone are printed. Listens to DSSignalManager.signal_locked.
## Exit code 0 = every signal locked within signal_time_limit_seconds.

const SCENE := "res://scenes/side_view/side_street.tscn"
const SETTINGS := "res://resources/side_view/speed_band_bot_settings.tres"

var s: DSSpeedBandBotSettings
var scene: Node
var car: DSSideCar
var mgr: DSSignalManager
var rng := RandomNumberGenerator.new()
var gas := DSHumanKey.new()
var brake := DSHumanKey.new()
var t := 0.0
var zone_time := PackedFloat32Array()
var locks := 0


func _initialize() -> void:
	Engine.max_fps = 0
	s = load(SETTINGS)
	rng.seed = s.seed
	scene = load(SCENE).instantiate()
	root.add_child(scene)
	car = scene.get_node("Car")
	mgr = scene.get_node("Signals")
	zone_time.resize(mgr.count())
	mgr.signal_locked.connect(_on_locked)


func _on_locked(index: int, data: DSSignalData) -> void:
	locks += 1
	var lap := floori(car.distance_m / mgr.signal_set.loop_length_m) + 1
	print("LOCK %d/%d  %-17s %-4s at %6.1f s  lap %d  %.1f s in zone  speed %d km/h" % [locks, mgr.count(),
		data.display_name, DSSpeedBand.band_name(data.band), t, lap, zone_time[index], roundi(car.speed_kmh())])


func _physics_process(delta: float) -> bool:
	t += delta
	if mgr.observed >= 0:
		zone_time[mgr.observed] += delta
	var target := mgr.next_unlocked()
	if target < 0:
		print("RESULT: ALL %d LOCKED in %.1f s" % [mgr.count(), t])
		quit(0)
		return true
	if t >= s.signal_time_limit_seconds:
		print("RESULT: %d of %d locked in %.0f s (next: %s, clarity %d%%)" % [locks, mgr.count(), t,
			mgr.data(target).display_name, roundi(mgr.clarity[target] * 100.0)])
		quit(1)
		return true
	var r := DSSpeedBand.band_range(mgr.data(target).band, car.tuning)
	DSHumanKey.drive(gas, brake, car.speed_kmh(), (r.x + r.y) * 0.5, t, rng, s)
	car.override_throttle = 1.0 if gas.down else 0.0
	car.override_brake = 1.0 if brake.down else 0.0
	return false
