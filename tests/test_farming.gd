extends RefCounted
## Unit tests for FarmPlotData (watered growth, unwatered pause without dying, serialization).

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s: expected <%s>, got <%s>" % [label, str(expected), str(actual)])


func run() -> Dictionary:
	var turnip: CropData = load("res://data/crops/turnip.tres") as CropData
	_assert_eq(turnip != null, true, "turnip.tres loads cleanly")

	var plot: FarmPlotData = FarmPlotData.new()
	plot.tilled = true
	plot.plant(turnip.crop_id)
	_assert_eq(plot.stage, 0, "newly planted crop starts at stage 0")
	_assert_eq(plot.is_mature(turnip), false, "newly planted crop is not mature")

	# Unwatered day: crop must NOT grow and must NOT die
	plot.advance_day(turnip)
	_assert_eq(plot.has_crop(), true, "unwatered crop does not die")
	_assert_eq(plot.stage, 0, "unwatered crop does not advance stage")

	# Watered day 1 -> stage 1, watered resets to false
	plot.watered = true
	plot.advance_day(turnip)
	_assert_eq(plot.stage, 1, "watered day 1 advances turnip to stage 1")
	_assert_eq(plot.watered, false, "watered flag resets to false at dawn")
	_assert_eq(plot.is_mature(turnip), false, "turnip at stage 1 is not mature yet")

	# Watered day 2 -> stage 2 (mature!)
	plot.watered = true
	plot.advance_day(turnip)
	_assert_eq(plot.stage, 2, "watered day 2 advances turnip to stage 2")
	_assert_eq(plot.is_mature(turnip), true, "turnip at stage 2 is mature")

	# Serialization round-trip
	var d: Dictionary = plot.to_dict()
	var restored: FarmPlotData = FarmPlotData.from_dict(d)
	_assert_eq(restored.tilled, true, "restored plot keeps tilled")
	_assert_eq(restored.crop_id, &"turnip", "restored plot keeps crop_id")
	_assert_eq(restored.stage, 2, "restored plot keeps stage 2")

	return { "passed": _passed, "failed": _failed, "errors": _errors }
