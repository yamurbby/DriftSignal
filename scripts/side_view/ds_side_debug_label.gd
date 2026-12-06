class_name DSSideDebugLabel
extends Label
## Top-left debug text: speed, band, unbroken time in band, band ranges.

@export var car: DSSideCar


func _process(_delta: float) -> void:
	var t := car.tuning
	text = "SPEED %3d km/h\nBAND  %s\nIN BAND %4.1f s\nLOW %d-%d  MID %d-%d  HIGH %d-%d" % [
		roundi(car.speed_kmh()), DSSpeedBand.band_name(car.band), car.time_in_band,
		t.low_min_kmh, t.low_max_kmh, t.mid_min_kmh, t.mid_max_kmh, t.high_min_kmh, t.high_max_kmh]
