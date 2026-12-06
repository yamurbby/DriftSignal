class_name DSDriftBotSettings
extends Resource
## Numbers for the drift lock bot (tests/drift_lock_bot.gd). Values live in resources/drift_bot_settings.tres.

@export_group("Clarity rule")
## Copies of the signal Clarity numbers (PORT_NOTES §3) until a signal data Resource exists.
@export var lock_seconds: float
@export var wrong_band_rate: float
@export var decay_per_second: float
@export var spin_penalty: float

@export_group("Driver")
@export var time_limit_seconds: float       ## per band; not locked by then = FAIL
@export var reflick_min_speed_kmh: float    ## the bot starts a new handbrake flick above this speed when not drifting
@export var flick_steer_frames: int         ## physics frames of steering before the handbrake goes on
@export var flick_handbrake_frames: int     ## physics frames the handbrake is held
@export var angle_deadband_deg: float       ## no steering while |slip| is this close to the band center
@export var throttle_over_center_deg: float ## gas stays on until |slip| is this far past the band center
@export var keep_gas_below_kmh: float       ## gas always on below this speed while drifting
