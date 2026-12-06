class_name DSSignalMarkerLayer
extends Node2D
## Makes one DSSignalMarker per signal in the manager's set. Children use this node's material.

@export var manager: DSSignalManager


func _ready() -> void:
	for i in manager.count():
		var m := DSSignalMarker.new()
		m.name = "Marker%d" % i
		m.use_parent_material = true
		m.setup(manager, i)
		add_child(m)
