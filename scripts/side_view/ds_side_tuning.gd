class_name DSSideTuning
extends Resource
## Every number of the side-view street: car speed physics, speed bands, camera, road, car look,
## parallax. Values live in resources/side_view/side_tuning.tres. No defaults here on purpose.
## Units: meters, seconds, km/h where the name says so, pixels (px) at the 480×270 base resolution.

@export_group("Speed physics")
@export var max_speed_kmh: float        ## throttle force reaches 0 here
@export var throttle_accel: float       ## m/s² from a standstill at full throttle; falls linearly to 0 at max_speed_kmh
@export var coast_decel: float          ## m/s², always pulls speed down (rolling resistance)
@export var drag_per_meter: float       ## extra slowdown = this × speed², m/s² per (m/s)²
@export var brake_decel: float          ## m/s² at full brake

@export_group("Speed bands (km/h)")
@export var low_min_kmh: float
@export var low_max_kmh: float
@export var mid_min_kmh: float
@export var mid_max_kmh: float
@export var high_min_kmh: float
@export var high_max_kmh: float

@export_group("World scale and camera")
@export var pixels_per_meter: float
@export var camera_lead_px: float       ## camera center sits this far ahead of the car, so the car is left of center
@export var camera_center_y_px: float   ## camera center height (half the base resolution height keeps the layers in place)

@export_group("Parallax (share of camera movement)")
@export var back_scroll: float
@export var middle_scroll: float
@export var front_scroll: float

@export_group("Road")
@export var road_top_px: float          ## top edge of the road strip (screen y)
@export var road_bottom_px: float       ## bottom edge (screen y)
@export var curb_height_px: float
@export var lane_mark_y_px: float       ## dashed line top
@export var lane_mark_height_px: float
@export var dash_length_px: float
@export var dash_gap_px: float
@export var road_color: Color
@export var road_dark_color: Color      ## lower half of the strip
@export var curb_color: Color
@export var lane_mark_color: Color

@export_group("Car look (placeholder)")
@export var car_ground_y_px: float      ## screen y where the wheels touch the road
@export var car_length_m: float
@export var car_body_height_px: float
@export var car_body_lift_px: float     ## gap between road and body bottom (wheels show there)
@export var car_cabin_height_px: float
@export var car_cabin_start_share: float  ## from the rear, share of length where the cabin starts
@export var car_cabin_length_share: float
@export var car_wheel_radius_px: float
@export var car_wheel_inset_px: float   ## wheel center distance from each car end
@export var car_light_size_px: float
@export var car_body_color: Color
@export var car_cabin_color: Color      ## glass
@export var car_shadow_color: Color     ## lower body stripe
@export var car_wheel_color: Color
@export var car_headlight_color: Color
@export var car_taillight_color: Color
