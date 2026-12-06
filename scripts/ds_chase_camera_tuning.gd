class_name DSChaseCameraTuning
extends Resource
## Chase camera numbers. Values live in resources/chase_camera_tuning.tres.

@export var distance: float               ## m behind the car
@export var height: float                 ## m above the car origin
@export var look_height: float            ## m above the car origin the camera aims at
@export var yaw_smoothing: float          ## 1/s; higher follows the car's turn faster
@export var velocity_weight: float        ## 0 = sit behind the nose, 1 = sit behind the direction of travel
@export var velocity_min_speed_kmh: float ## below this, ignore the direction of travel
@export var base_fov: float               ## degrees
@export var speed_fov_add: float          ## extra degrees at fov_full_speed_kmh
@export var fov_full_speed_kmh: float
@export var snap_distance: float          ## m; a target jump larger than this (reset) snaps the camera
