class_name DSSignalCaption
extends PanelContainer
## Shows a locked signal's text for a while. Connected to DSSignalManager.signal_locked.

@export var manager: DSSignalManager
@export var label: Label

var _left := 0.0


func _ready() -> void:
	visible = false
	manager.signal_locked.connect(_on_signal_locked)


func _on_signal_locked(_index: int, data: DSSignalData) -> void:
	label.text = data.text
	visible = true
	_left = manager.tuning.lock_caption_seconds


func _process(delta: float) -> void:
	if visible:
		_left -= delta
		if _left <= 0.0:
			visible = false
