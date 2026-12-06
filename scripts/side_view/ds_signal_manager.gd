class_name DSSignalManager
extends Node
## Runs Signal Lock on the side-view street: which zone the car is in, Clarity per signal, locks.
## Every lock goes out through `signal_locked`; markers, captions and later effects (neon, music)
## connect to that one signal.

signal signal_locked(index: int, data: DSSignalData)
signal observed_changed(index: int)   ## -1 when the car leaves every zone

@export var signal_set: DSSignalSet
@export var car: DSSideCar
@export var tuning: DSSideTuning

var clarity := PackedFloat32Array()
var locked: Array[bool] = []
var observed := -1       ## index of the zone the car is in, or -1


func _ready() -> void:
	clarity.resize(signal_set.signals.size())
	locked.resize(signal_set.signals.size())
	locked.fill(false)


func count() -> int:
	return signal_set.signals.size()


func data(index: int) -> DSSignalData:
	return signal_set.signals[index]


func lap_position_m() -> float:
	return fposmod(car.distance_m, signal_set.loop_length_m)


## Meters from the car to the start of a zone (0 while inside it).
func distance_to_zone_m(index: int) -> float:
	var d := data(index)
	if _inside(index):
		return 0.0
	return DSSignalRules.ahead_on_loop(lap_position_m(), d.position_m - d.zone_half_length_m, signal_set.loop_length_m)


## The next unlocked signal ahead (or the one the car is in), -1 when all are locked.
func next_unlocked() -> int:
	var best := -1
	var best_d := INF
	for i in count():
		if locked[i]:
			continue
		var dist := distance_to_zone_m(i)
		if dist < best_d:
			best_d = dist
			best = i
	return best


func _inside(index: int) -> bool:
	var d := data(index)
	var off := DSSignalRules.ahead_on_loop(d.position_m - d.zone_half_length_m, lap_position_m(), signal_set.loop_length_m)
	return off <= d.zone_half_length_m * 2.0


func _physics_process(delta: float) -> void:
	var now := -1
	for i in count():
		if _inside(i):
			now = i
			break
	if now != observed:
		observed = now
		observed_changed.emit(observed)
	if observed < 0 or locked[observed]:
		return
	var d := data(observed)
	clarity[observed] = DSSignalRules.clarity_step(clarity[observed], car.band == d.band, delta,
		tuning.clarity_lock_seconds, tuning.clarity_decay_per_second)
	if clarity[observed] >= 1.0:
		locked[observed] = true
		signal_locked.emit(observed, d)
