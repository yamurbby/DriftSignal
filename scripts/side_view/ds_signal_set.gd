class_name DSSignalSet
extends Resource
## All signals of one street. The street repeats every loop_length_m, so a missed signal comes round again.

@export var loop_length_m: float
@export var signals: Array[DSSignalData] = []
