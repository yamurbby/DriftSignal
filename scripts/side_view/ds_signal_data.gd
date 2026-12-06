class_name DSSignalData
extends Resource
## One hidden transmission on the street. Story text and placement live in data, not code,
## so signals can move to side streets and texts can change without touching scripts.

@export var id: StringName              ## stable key (save files, voice files later)
@export var display_name: String        ## shown on the radio panel
@export_enum("LOW:1", "MID:2", "HIGH:3") var band: int = 1  ## speed band that tunes this signal
@export var position_m: float           ## zone center, meters along the street loop
@export var zone_half_length_m: float   ## Clarity counts from center - this to center + this
@export_multiline var text: String      ## voice fragment text, shown as a caption on lock
@export var is_last_transmission: bool  ## the final signal (its opening rule comes in step 4b)
