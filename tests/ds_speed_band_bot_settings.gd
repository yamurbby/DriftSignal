class_name DSSpeedBandBotSettings
extends Resource
## Numbers for the side-view speed band bot (tests/speed_band_bot.gd).
## Also used by tests/signal_lock_bot.gd. Values live in resources/side_view/speed_band_bot_settings.tres. Separate from the game tuning on purpose.

@export_group("Attempts")
@export var seed: int                     ## attempt n uses seed + n, so runs repeat exactly
@export var attempts_per_band: int
@export var required_successes: int       ## tries that must reach hold_pass_seconds for a PASS
@export var time_limit_seconds: float     ## per try, from a standstill
@export var hold_pass_seconds: float      ## unbroken time in band that counts as success
@export var hold_cap_seconds: float       ## stop the try once one hold reaches this

@export_group("Human input")
@export var reaction_min_ms: float        ## a key change happens this long after the bot "sees" the need, at least
@export var reaction_max_ms: float        ## ... and at most (random per change)
@export var min_press_ms: float           ## a key stays in its new state at least this long

@export_group("Driver (km/h around the band center)")
@export var gas_on_below_kmh: float       ## press gas when speed < center - this
@export var gas_off_above_kmh: float      ## release gas when speed > center - this (lift early, speed keeps rising during the reaction)
@export var brake_on_above_kmh: float     ## press brake when speed > center + this
@export var brake_off_below_kmh: float    ## release brake when speed < center + this

@export_group("Brake check")
@export var brake_test_from_kmh: float    ## full brake from this speed, distance is printed

@export_group("Signal lock bot")
@export var signal_time_limit_seconds: float ## all signals must lock within this, from a standstill
