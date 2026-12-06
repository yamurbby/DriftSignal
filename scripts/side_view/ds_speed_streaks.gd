class_name DSSpeedStreaks
extends Node2D
## Thin speed lines over the road that rush backwards above streak_min_kmh.
## More, longer and faster lines as speed grows. Drawn in screen space around the camera, under the car.

@export var car: DSSideCar
@export var camera: Camera2D
@export var tuning: DSSideTuning

var _rng := RandomNumberGenerator.new()
var _lines: Array[Vector3] = []   ## x (screen), y (screen), length
var _spawn_debt := 0.0


func _ready() -> void:
	_rng.seed = tuning.streak_seed


func _process(delta: float) -> void:
	var t := tuning
	var view := get_viewport_rect().size
	var over := maxf(0.0, car.speed_kmh() - t.streak_min_kmh)
	var length := over * t.streak_length_per_kmh
	var move := car.speed_mps * t.pixels_per_meter * t.streak_speed_factor * delta
	_spawn_debt += over * t.streak_rate_per_kmh * delta
	while _spawn_debt >= 1.0:
		_spawn_debt -= 1.0
		_lines.append(Vector3(view.x + _rng.randf() * view.x * 0.25, roundf(_rng.randf_range(t.streak_y_min_px, t.streak_y_max_px)), length))
	var kept: Array[Vector3] = []
	for l in _lines:
		l.x -= move
		if l.x + l.z > 0.0:
			kept.append(l)
	_lines = kept
	position = camera.get_screen_center_position() - view * 0.5
	position.y = 0.0
	queue_redraw()


func _draw() -> void:
	for l in _lines:
		draw_rect(Rect2(roundf(l.x), l.y, maxf(1.0, roundf(l.z)), 1.0), tuning.streak_color)
