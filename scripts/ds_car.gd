class_name DSCar
extends CharacterBody3D
## Arcade rear-wheel-drive car on a flat-ish ground.
##
## A planar two-axle ("bicycle") tire model: each axle makes a lateral force from its
## own tire slip angle, capped by its grip and shared with the drive/brake force
## (friction circle). Drift angle is not set anywhere: it comes out of the forces.
## Power oversteer (throttle eats rear grip) and the handbrake (rear grip cut) start slides.
## There is no drift assist.
##
## Conventions: forward is -Z, up is +Y. steer_input +1 = right.
## yaw_rate > 0 turns the nose left (rotation about +Y).

## Emitted after reset_to_spawn(); the chase camera snaps on it.
signal respawned

const KMH_TO_MS := 1.0 / 3.6

@export var tuning: DSVehicleTuning

## Smoothed inputs, readable by the drift detector and the HUD.
var steer_input := 0.0
var throttle_input := 0.0
var brake_input := 0.0
var handbrake_held := false
## True while the reverse drive force is applied (reverse "gear").
var is_reversing := false
## rad/s, positive = nose turning left.
var yaw_rate := 0.0

var _spawn_transform: Transform3D


func _ready() -> void:
	_spawn_transform = global_transform
	if tuning == null:
		push_error("DSCar: no tuning resource set.")


func _physics_process(delta: float) -> void:
	if tuning == null:
		return
	if Input.is_action_just_pressed("reset_car"):
		reset_to_spawn()
		return

	_read_input(delta)

	var steps := maxi(1, tuning.substeps)
	var h := delta / steps
	for i in steps:
		_integrate(h)

	if is_on_floor():
		velocity.y = minf(velocity.y, 0.0)
	else:
		velocity.y -= tuning.gravity * delta

	move_and_slide()
	if is_on_wall():
		yaw_rate *= tuning.wall_yaw_keep


func reset_to_spawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	yaw_rate = 0.0
	steer_input = 0.0
	respawned.emit()


func get_speed_kmh() -> float:
	return Vector2(velocity.x, velocity.z).length() / KMH_TO_MS


func _read_input(delta: float) -> void:
	var target := Input.get_axis("steer_left", "steer_right")
	var toward_center := absf(target) < absf(steer_input) or signf(target) != signf(steer_input)
	var rate := tuning.steer_ramp_down if toward_center else tuning.steer_ramp_up
	steer_input = move_toward(steer_input, target, rate * delta)

	throttle_input = Input.get_action_strength("accelerate")
	brake_input = Input.get_action_strength("brake")
	handbrake_held = Input.is_action_pressed("handbrake")


func _integrate(h: float) -> void:
	var t := tuning
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := global_basis.x
	right.y = 0.0
	right = right.normalized()

	var v_long := velocity.dot(fwd)
	var v_lat := velocity.dot(right)
	var speed := Vector2(v_long, v_lat).length()

	var wheelbase := t.cg_to_front_axle + t.cg_to_rear_axle
	var load_front := t.mass * t.gravity * t.cg_to_rear_axle / wheelbase
	var load_rear := t.mass * t.gravity * t.cg_to_front_axle / wheelbase
	var grip_front := t.front_friction * load_front
	var grip_rear := t.rear_friction * load_rear

	# --- Drive and brake requests ---
	var drive := 0.0
	var brake := 0.0
	is_reversing = false
	if throttle_input > 0.0:
		if v_long >= -t.stop_speed:
			var top := t.max_speed_kmh * KMH_TO_MS
			var ratio := maxf(v_long, 0.0) / top
			drive += throttle_input * t.engine_force * clampf(1.0 - ratio * ratio, 0.0, 1.0)
		else:
			brake += throttle_input * t.brake_force
	if brake_input > 0.0:
		if v_long > t.stop_speed:
			brake += brake_input * t.brake_force
		elif v_long > -t.max_reverse_kmh * KMH_TO_MS:
			drive -= brake_input * t.reverse_force
			is_reversing = true

	# --- Rear axle (driven, not steered) ---
	var max_long_rear := grip_rear * t.max_traction_share
	var f_long_rear := drive + _brake_force(v_long, brake * (1.0 - t.brake_front_share))
	if handbrake_held:
		f_long_rear += _brake_force(v_long, t.handbrake_force)
	f_long_rear = clampf(f_long_rear, -max_long_rear, max_long_rear)
	var v_lat_rear := v_lat + yaw_rate * t.cg_to_rear_axle
	var alpha_rear := atan2(v_lat_rear, maxf(absf(v_long), t.slip_speed_floor))
	# Friction circle. While the rear tires grip, only drive_grip_use of the engine force counts
	# against lateral grip (a held W key does not slide the rear by itself). Once the rear is past
	# its peak slip angle (already sliding, wheels spinning), the share rises toward
	# sliding_drive_grip_use, so throttle keeps a slide going. Brakes always count fully.
	var rear_sliding := clampf((absf(alpha_rear) - deg_to_rad(t.rear_peak_slip_deg)) / deg_to_rad(t.slide_falloff_deg), 0.0, 1.0)
	var drive_use := lerpf(t.drive_grip_use, t.sliding_drive_grip_use, rear_sliding)
	var grip_used := clampf(f_long_rear - drive * (1.0 - drive_use), -grip_rear, grip_rear)
	var lat_cap_rear := sqrt(maxf(grip_rear * grip_rear - grip_used * grip_used, 0.0))
	if handbrake_held:
		lat_cap_rear *= t.handbrake_rear_grip
	var f_lat_rear := -_tire_force(alpha_rear, lat_cap_rear, t.rear_peak_slip_deg, t.rear_slide_ratio)

	# --- Front axle (steered). Wheel angle: positive = wheels point left. ---
	var steer_t := clampf(absf(v_long) / (t.steer_reduction_speed_kmh * KMH_TO_MS), 0.0, 1.0)
	var steer_max := lerpf(t.max_steer_deg, t.high_speed_steer_deg, steer_t)
	var wheel_angle := deg_to_rad(-steer_input * steer_max)
	var cos_w := cos(wheel_angle)
	var sin_w := sin(wheel_angle)
	var v_lat_front := v_lat - yaw_rate * t.cg_to_front_axle
	# Velocity of the front axle in the wheel's own frame.
	var vw_lat := v_lat_front * cos_w + v_long * sin_w
	var vw_long := v_long * cos_w - v_lat_front * sin_w
	var f_long_wheel := clampf(_brake_force(vw_long, brake * t.brake_front_share), -grip_front, grip_front)
	var lat_cap_front := sqrt(maxf(grip_front * grip_front - f_long_wheel * f_long_wheel, 0.0))
	var alpha_front := atan2(vw_lat, maxf(absf(vw_long), t.slip_speed_floor))
	var f_lat_wheel := -_tire_force(alpha_front, lat_cap_front, t.front_peak_slip_deg, t.front_slide_ratio)
	# Wheel frame back to the car frame.
	var f_right_front := f_lat_wheel * cos_w - f_long_wheel * sin_w
	var f_fwd_front := f_lat_wheel * sin_w + f_long_wheel * cos_w

	# --- Sum, resistances, integrate ---
	var f_fwd := f_fwd_front + f_long_rear - t.drag * v_long * speed - t.rolling_resistance * v_long
	var f_right := f_right_front + f_lat_rear - t.drag * v_lat * speed - t.rolling_resistance * v_lat
	# Torque about +Y: front axle sits at -Z (ahead), rear axle at +Z (behind).
	var torque := -t.cg_to_front_axle * f_right_front + t.cg_to_rear_axle * f_lat_rear

	var accel := (fwd * f_fwd + right * f_right) / t.mass
	velocity.x += accel.x * h
	velocity.z += accel.z * h
	yaw_rate += torque / t.yaw_inertia * h
	rotate_y(yaw_rate * h)


## Lateral tire force magnitude with sign of alpha: linear up to the peak, then falls to slide_ratio.
func _tire_force(alpha: float, cap: float, peak_deg: float, slide_ratio: float) -> float:
	var a := absf(alpha)
	var peak := deg_to_rad(peak_deg)
	var share: float
	if a <= peak:
		share = a / peak
	else:
		var over := clampf((a - peak) / deg_to_rad(tuning.slide_falloff_deg), 0.0, 1.0)
		share = lerpf(1.0, slide_ratio, over)
	return signf(alpha) * cap * share


## Brake force against the direction of motion; fades out near a stop so it never pushes backward.
func _brake_force(v: float, force: float) -> float:
	return -force * clampf(v / tuning.stop_speed, -1.0, 1.0)
