extends SceneTree
## Headless checks of DSSignalRules. Run:
##   godot --headless --path . --script res://tests/signal_rules_test.gd
## Exit code 0 = all checks pass.

var failed := 0


func _check(name: String, got: float, want: float) -> void:
	var ok := absf(got - want) < 0.0001
	if not ok:
		failed += 1
	print("%s %-34s got %.4f want %.4f" % ["ok  " if ok else "FAIL", name, got, want])


func _initialize() -> void:
	_check("in band rises dt/lock", DSSignalRules.clarity_step(0.0, true, 0.5, 2.0, 0.1), 0.25)
	_check("out of band decays, no reset", DSSignalRules.clarity_step(0.5, false, 1.0, 2.0, 0.1), 0.4)
	_check("clamps at 1", DSSignalRules.clarity_step(0.9, true, 1.0, 2.0, 0.1), 1.0)
	_check("clamps at 0", DSSignalRules.clarity_step(0.05, false, 1.0, 2.0, 0.1), 0.0)
	_check("lock_seconds 0 locks at once", DSSignalRules.clarity_step(0.0, true, 0.016, 0.0, 0.1), 1.0)
	_check("negative decay ignored", DSSignalRules.clarity_step(0.5, false, 1.0, 2.0, -1.0), 0.5)
	_check("ahead on loop, plain", DSSignalRules.ahead_on_loop(100.0, 350.0, 2300.0), 250.0)
	_check("ahead on loop, wraps", DSSignalRules.ahead_on_loop(2200.0, 50.0, 2300.0), 150.0)
	print("RESULT: %s" % ("ALL PASS" if failed == 0 else "%d FAILED" % failed))
	quit(0 if failed == 0 else 1)
