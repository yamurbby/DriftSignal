class_name DSDriftBotSettings
extends Resource
## Numbers for the drift bot (tests/drift_lock_bot.gd). Values live in resources/drift_bot_settings.tres.

@export_group("Clarity rule")
## Copies of the signal Clarity numbers (PORT_NOTES §3) until a signal data Resource exists.
@export var lock_seconds: float
@export var wrong_band_rate: float
@export var decay_per_second: float
@export var spin_penalty: float

@export_group("Attempts")
@export var seed: int                       ## random seed; attempt n uses seed + n, so runs repeat exactly
@export var attempts_per_band: int          ## tries per band and test
@export var required_successes: int         ## tries that must succeed for a PASS

@export_group("Human input")
@export var reaction_min_ms: float          ## a key change happens this long after the bot "sees" the need, at least
@export var reaction_max_ms: float          ## ... and at most (random in between, per change)
@export var min_press_ms: float             ## a key stays in its new state at least this long

@export_group("Driver")
@export var reflick_min_speed_kmh: float    ## the bot starts a new handbrake flick above this speed when not drifting
@export var flick_steer_ms: float           ## steering held before the handbrake goes on
@export var flick_handbrake_ms: float       ## handbrake held during a flick
@export var reflick_cooldown_ms: float      ## wait this long after a flick before starting another
@export var angle_deadband_deg: float       ## no steering while |slip| is this close to the band center
@export var throttle_over_center_deg: float ## gas stays on until |slip| is this far past the band center
@export var keep_gas_below_kmh: float       ## gas always on below this speed while drifting

@export_group("Lock test")
@export var time_limit_seconds: float       ## per try; not locked by then = failed try

@export_group("Hold test")
@export var hold_pass_seconds: float        ## a try succeeds when one drift stays in the band this long without a break
@export var hold_target_seconds: float      ## the bot stops holding once it reaches this
@export var hold_time_limit_seconds: float  ## per try, re-flicks allowed

@export_group("Recovery test")
@export var recovery_start_after_seconds: float  ## drift this long (in the band controller), then recover
@export var recovery_entry_time_limit_seconds: float ## no drift that long by then = failed try
@export var recovery_release_deg: float     ## countersteer until |slip| is below this, then center the wheel
@export var straight_slip_deg: float        ## "straight" means |slip| below this ...
@export var straight_yaw_rate: float        ## ... and |yaw rate| below this, rad/s ...
@export var straight_settle_seconds: float  ## ... for this long
@export var recovery_limit_seconds: float   ## straight within this long after the recovery starts = success
