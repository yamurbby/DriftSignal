class_name DSDebugHud
extends Label
## Temporary drift readout for the test track, like the old ds.DriftDebug line.

@export var car: DSCar
@export var detector: DSDriftDetector


func _process(_delta: float) -> void:
	if car == null or detector == null:
		text = "debug HUD: car or detector not set"
		return
	text = "slip %+.1f°   %d km/h   %s   %s\n" % [
		detector.slip_angle_deg, roundi(detector.speed_kmh), detector.state_label(), detector.band_label()]
	text += "steer %+.2f   throttle %.2f   brake %.2f   handbrake %s   yaw %+.2f rad/s\n" % [
		car.steer_input, car.throttle_input, car.brake_input, "ON" if car.handbrake_held else "off", car.yaw_rate]
	text += "W/↑ gas   S/↓ brake·reverse   A D/← → steer   Space handbrake   R reset"
