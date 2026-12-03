class_name FarmPlotData
extends RefCounted
## Serializable state of a single farm soil cell (tilled, watered, crop stage).

const EMPTY_DAYS_TO_REVERT: int = 3

var tilled: bool = false
var watered: bool = false
var crop_id: StringName = &""
var stage: int = 0
var days_in_stage: int = 0
var empty_days: int = 0


func has_crop() -> bool:
	return crop_id != &""


func is_mature(crop_data: CropData) -> bool:
	if not has_crop() or crop_data == null:
		return false
	return stage >= crop_data.get_max_stage()


func plant(new_crop_id: StringName) -> void:
	crop_id = new_crop_id
	stage = 0
	days_in_stage = 0
	empty_days = 0


func clear_crop() -> void:
	crop_id = &""
	stage = 0
	days_in_stage = 0
	empty_days = 0


## Advances one in-game day.
## GDD rule: unwatered crops pause growth and never die; watered resets to false each morning.
## Empty tilled soil with no crop reverts to grass after EMPTY_DAYS_TO_REVERT consecutive days.
func advance_day(crop_data: CropData) -> void:
	if has_crop():
		empty_days = 0
		if crop_data != null and watered and not is_mature(crop_data):
			days_in_stage += 1
			var needed: int = crop_data.days_per_stage[stage]
			if days_in_stage >= needed:
				stage += 1
				days_in_stage = 0
	elif tilled:
		empty_days += 1
		if empty_days >= EMPTY_DAYS_TO_REVERT:
			tilled = false
			watered = false
			empty_days = 0
			return
	watered = false


func to_dict() -> Dictionary:
	return {
		"tilled": tilled,
		"watered": watered,
		"crop_id": String(crop_id),
		"stage": stage,
		"days_in_stage": days_in_stage,
		"empty_days": empty_days,
	}


static func from_dict(data: Dictionary) -> FarmPlotData:
	var plot: FarmPlotData = FarmPlotData.new()
	plot.tilled = bool(data.get("tilled", false))
	plot.watered = bool(data.get("watered", false))
	plot.crop_id = StringName(data.get("crop_id", ""))
	plot.stage = int(data.get("stage", 0))
	plot.days_in_stage = int(data.get("days_in_stage", 0))
	plot.empty_days = int(data.get("empty_days", 0))
	return plot
