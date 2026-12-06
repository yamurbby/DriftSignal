class_name DSSideTuning
extends Resource
## Every number of the side-view street: car speed physics, speed bands, camera, road, car look,
## parallax. Values live in resources/side_view/side_tuning.tres. No defaults here on purpose.
## Units: meters, seconds, km/h where the name says so, pixels (px) at the 480×270 base resolution.

@export_group("Speed physics")
@export var max_speed_kmh: float        ## throttle force reaches 0 here
@export var throttle_accel: float       ## m/s² at full throttle once past launch_full_kmh; falls linearly to 0 at max_speed_kmh
@export var launch_accel_share: float   ## share of throttle_accel available at a standstill (pull builds up from here)
@export var launch_full_kmh: float      ## full pull from this speed up
@export var throttle_rise_per_second: float ## gas pedal travel per second while the key is held (1 = full in 1 s)
@export var throttle_fall_per_second: float ## gas pedal travel back per second after release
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
@export var camera_lead_per_kmh: float  ## extra look-ahead per km/h, so the car slides left as it speeds up
@export var camera_lead_response: float ## how fast the look-ahead follows (1/s, higher = quicker)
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

@export_group("Car look (code-drawn pixel placeholder)")
## Origin = rear bumper on the ground line, x grows forward. Pixel sizes at the base resolution.
@export var car_ground_y_px: float      ## screen y where the wheels touch the road
@export var car_length_m: float
@export var car_body_lift_px: float     ## gap between road and body bottom
@export var car_body_height_px: float
@export var car_cabin_height_px: float
@export var car_cabin_start_share: float  ## share of length (from the rear) where the cabin base starts
@export var car_cabin_length_share: float ## share of length the cabin base covers
@export var car_rear_slant_px: float    ## rear window slope, horizontal run
@export var car_windshield_slant_px: float ## windshield slope, horizontal run
@export var car_glass_inset_px: float   ## body-colored frame around the glass
@export var car_pillar_px: float        ## middle pillar width
@export var car_highlight_px: float     ## light line on top of the body
@export var car_stripe_px: float        ## dark line at the bottom of the body
@export var car_wheel_radius_px: float
@export var car_wheel_inset_px: float   ## wheel center distance from each car end
@export var car_hub_radius_px: float
@export var car_arch_extra_px: float    ## wheel arch radius = wheel radius + this
@export var car_light_w_px: float
@export var car_light_h_px: float
@export var car_shadow_extra_px: float  ## shadow sticks out this far past each end
@export var car_shadow_height_px: float
@export var car_body_color: Color
@export var car_body_light_color: Color
@export var car_body_dark_color: Color
@export var car_glass_color: Color
@export var car_glass_shine_color: Color
@export var car_tire_color: Color
@export var car_rim_color: Color
@export var car_shadow_color: Color
@export var car_headlight_color: Color
@export var car_taillight_color: Color  ## not braking
@export var car_brakelight_color: Color ## braking

@export_group("Car lights (added on top, additive blend)")
@export var beam_length_px: float
@export var beam_half_height_px: float  ## at the far end
@export var beam_color: Color           ## alpha = strength at the lamp, fades to 0
@export var brake_glow_radius_px: float
@export var brake_glow_rings: int       ## stepped rings instead of a smooth gradient (pixel look)
@export var brake_glow_color: Color     ## alpha of the inner ring
@export var brake_glow_min_input: float ## brake input above this lights the brake lamp

@export_group("Speed feel")
@export var pitch_deg_per_mps2: float   ## body tilt per m/s² of speed change (nose up on gas, down on brake)
@export var pitch_max_deg: float
@export var pitch_response: float       ## how fast the tilt follows (1/s)
@export var streak_min_kmh: float       ## speed lines start above this
@export var streak_rate_per_kmh: float  ## new lines per second for each km/h above streak_min_kmh
@export var streak_length_per_kmh: float ## line length in px for each km/h above streak_min_kmh
@export var streak_speed_factor: float  ## lines move this many times the road speed
@export var streak_y_min_px: float
@export var streak_y_max_px: float
@export var streak_color: Color
@export var streak_seed: int

@export_group("Signal Lock")
@export var clarity_lock_seconds: float     ## seconds in the right band to go 0 → 100%
@export var clarity_decay_per_second: float ## Clarity lost per second out of the band inside the zone (1 = all of it)
@export var signal_reveal_ahead_m: float    ## radio shows the next signal this far before its zone
@export var lock_caption_seconds: float
@export var clarity_bar_cells: int
@export var signal_line_y_px: float         ## zone line on the road (screen y)
@export var signal_locked_line_px: float    ## locked line thickness
@export var signal_locked_post_px: float    ## height of the blue post left at the zone start
@export var signal_dash_px: float
@export var signal_column_width_px: float
@export var signal_column_height_px: float
@export var signal_pulse_hz: float
@export var signal_pulse_depth: float       ## 0..1 share of alpha the pulse takes away
@export var signal_color: Color             ## whitish blue, not locked
@export var signal_zone_color: Color        ## dashed zone line, not locked
@export var signal_locked_color: Color      ## electric blue
