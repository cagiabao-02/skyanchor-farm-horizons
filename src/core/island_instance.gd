class_name IslandInstance
extends RefCounted
## Mutable runtime state of a single island appearance (persisted in Save JSON).

enum IslandState {
	APPROACHING,
	ACCESSIBLE,
	DEPARTING,
	DEPARTED,
	ANCHORED,
}

var instance_id: String = ""
var data_id: StringName = &""
var custom_name: String = ""
var seed: int = 0
var scene_variant_index: int = 0
var spawn_day: int = 1
var accessible_day: int = 1
var accessible_hour: int = 8
var depart_day: int = 3
var depart_hour: int = 18
var state: IslandState = IslandState.APPROACHING
var discovered: bool = false
var warned_one_day: bool = false
var warned_two_hours: bool = false

var node_states: Dictionary = {}
var farm_plots: Dictionary = {}
var buildings: Array[Dictionary] = []


func is_revealed() -> bool:
	return discovered or instance_id == "home" or instance_id.begins_with("home_")


func get_remaining_hours(current_day: int, current_hour: int) -> int:
	if state == IslandState.ANCHORED:
		return -1
	var now_total: int = current_day * 24 + current_hour
	var end_total: int = depart_day * 24 + depart_hour
	return end_total - now_total


func get_state_tag() -> String:
	match state:
		IslandState.APPROACHING:
			return "[ĐANG ĐẾN]"
		IslandState.ACCESSIBLE:
			return "[SẴN SÀNG]"
		IslandState.DEPARTING:
			return "[SẮP RỜI]"
		IslandState.DEPARTED:
			return "[ĐÃ RỜI]"
		IslandState.ANCHORED:
			return "[ĐÃ NEO]"
		_:
			return ""


func to_dict() -> Dictionary:
	return {
		"instance_id": instance_id,
		"data_id": String(data_id),
		"custom_name": custom_name,
		"seed": seed,
		"scene_variant_index": scene_variant_index,
		"spawn_day": spawn_day,
		"accessible_day": accessible_day,
		"accessible_hour": accessible_hour,
		"depart_day": depart_day,
		"depart_hour": depart_hour,
		"state": int(state),
		"discovered": discovered,
		"warned_one_day": warned_one_day,
		"warned_two_hours": warned_two_hours,
		"node_states": node_states.duplicate(true),
		"farm_plots": farm_plots.duplicate(true),
		"buildings": buildings.duplicate(true),
	}


static func from_dict(d: Dictionary) -> IslandInstance:
	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = String(d.get("instance_id", ""))
	inst.data_id = StringName(d.get("data_id", ""))
	inst.custom_name = String(d.get("custom_name", ""))
	inst.seed = int(d.get("seed", 0))
	inst.scene_variant_index = int(d.get("scene_variant_index", 0))
	inst.spawn_day = int(d.get("spawn_day", 1))
	inst.accessible_day = int(d.get("accessible_day", 1))
	inst.accessible_hour = int(d.get("accessible_hour", 8))
	inst.depart_day = int(d.get("depart_day", 3))
	inst.depart_hour = int(d.get("depart_hour", 18))
	inst.state = int(d.get("state", IslandState.APPROACHING)) as IslandState
	var default_disc: bool = (inst.instance_id == "home" or inst.instance_id.begins_with("home_"))
	inst.discovered = bool(d.get("discovered", default_disc))
	inst.warned_one_day = bool(d.get("warned_one_day", false))
	inst.warned_two_hours = bool(d.get("warned_two_hours", false))
	inst.node_states = Dictionary(d.get("node_states", {})).duplicate(true)
	inst.farm_plots = Dictionary(d.get("farm_plots", {})).duplicate(true)
	var raw_buildings: Variant = d.get("buildings", [])
	if raw_buildings is Array:
		for b in raw_buildings:
			if b is Dictionary:
				inst.buildings.append(Dictionary(b).duplicate(true))
	return inst
