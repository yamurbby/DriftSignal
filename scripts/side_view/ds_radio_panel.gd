class_name DSRadioPanel
extends Label
## Top-right radio text: next signal, wanted band, distance or Clarity bar, LOCKED.

@export var manager: DSSignalManager


func _process(_delta: float) -> void:
	var t := manager.tuning
	var i := manager.observed if manager.observed >= 0 else manager.next_unlocked()
	if i < 0:
		text = "RADIO\nALL SIGNALS LOCKED"
		return
	var d := manager.data(i)
	var r := DSSpeedBand.band_range(d.band, t)
	var tune := "TUNE %s %d-%d" % [DSSpeedBand.band_name(d.band), r.x, r.y]
	if manager.observed == i:
		if manager.locked[i]:
			text = "%s\nLOCKED" % d.display_name.to_upper()
		else:
			var filled := roundi(manager.clarity[i] * t.clarity_bar_cells)
			text = "%s\n%s\n[%s%s] %d%%" % [d.display_name.to_upper(), tune,
				"#".repeat(filled), "-".repeat(t.clarity_bar_cells - filled), floori(manager.clarity[i] * 100.0)]
	else:
		var dist := manager.distance_to_zone_m(i)
		if dist > t.signal_reveal_ahead_m:
			text = "RADIO\nSCANNING..."
		else:
			text = "%s\n%s\nIN %d M" % [d.display_name.to_upper(), tune, roundi(dist)]
