class_name DSVehicleTuning
extends Resource
## Every driving and drift-detection number for one car.
## Values live in resources/vehicle_tuning.tres. No defaults here on purpose:
## a field missing from the .tres reads 0, which shows up fast in a test.
## Units: meters, seconds, kilograms, newtons, degrees, km/h where the name says so.

@export_group("Body")
@export var mass: float                 ## kg
@export var gravity: float              ## m/s²
@export var yaw_inertia: float          ## kg·m² around the vertical axis
@export var cg_to_front_axle: float     ## m, center of gravity to the front axle
@export var cg_to_rear_axle: float      ## m, center of gravity to the rear axle

@export_group("Tires")
@export var front_friction: float       ## peak friction coefficient, front axle
@export var rear_friction: float        ## peak friction coefficient, rear axle
@export var front_peak_slip_deg: float  ## tire slip angle where the front force peaks
@export var rear_peak_slip_deg: float   ## tire slip angle where the rear force peaks
@export var front_slide_ratio: float    ## share of peak force left when the front is fully sliding
@export var rear_slide_ratio: float     ## share of peak force left when the rear is fully sliding
@export var slide_falloff_deg: float    ## degrees past the peak over which force falls to the slide ratio
@export var slip_speed_floor: float     ## m/s, smallest forward speed used in the slip-angle division (keeps low speed stable)
@export var max_traction_share: float   ## share of rear grip the drive/brake force may use; the rest stays lateral
@export var drive_grip_use: float       ## 0..1, share of the engine force that eats rear lateral grip while the rear grips (1 = real friction circle, lower = throttle slides less)
@export var sliding_drive_grip_use: float ## 0..1, the same share once the rear is sliding (past its peak slip); higher = throttle sustains a drift more

@export_group("Engine and brakes")
@export var engine_force: float         ## N at the rear wheels from a standstill
@export var max_speed_kmh: float        ## drive force reaches 0 here
@export var reverse_force: float        ## N
@export var max_reverse_kmh: float
@export var brake_force: float          ## N, total foot brake
@export var brake_front_share: float    ## 0..1 of the foot brake on the front axle
@export var handbrake_force: float      ## N on the rear axle
@export var handbrake_rear_grip: float  ## rear lateral grip multiplier while the handbrake is held
@export var stop_speed: float           ## m/s; below this, brakes fade out instead of pushing backward
@export var drag: float                 ## N per (m/s)², air drag
@export var rolling_resistance: float   ## N per m/s

@export_group("Steering")
@export var max_steer_deg: float        ## front wheel angle at low speed
@export var high_speed_steer_deg: float ## front wheel angle at steer_reduction_speed_kmh and above
@export var steer_reduction_speed_kmh: float
@export var steer_ramp_up: float        ## input units per second away from center
@export var steer_ramp_down: float      ## input units per second back toward center / across

@export_group("Simulation")
@export var substeps: int               ## force integration steps per physics frame
@export var wall_yaw_keep: float        ## share of yaw rate kept on a frame that touches a wall

@export_group("Drift detection")
@export var drift_low_speed_grip_kmh: float   ## below this, slip is forced to 0
@export var spin_report_min_speed_kmh: float  ## below this, never SPIN
@export var drift_spin_angle_deg: float       ## |slip| above this is a spin
@export var drift_enter_speed_kmh: float
@export var drift_exit_speed_kmh: float
@export var drift_enter_angle_deg: float
@export var drift_exit_angle_deg: float
@export var band_hysteresis_deg: float        ## the current band is kept this far past its edges

@export_group("Drift bands")
@export var shallow_min_deg: float
@export var shallow_max_deg: float
@export var mid_min_deg: float
@export var mid_max_deg: float
@export var deep_min_deg: float
@export var deep_max_deg: float
