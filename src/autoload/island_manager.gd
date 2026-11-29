extends Node
## Manages island definitions, daily weighted random spawning, lifecycle, and anchoring.

enum IslandState {
	APPROACHING,
	ACCESSIBLE,
	DEPARTING,
	DEPARTED,
	ANCHORED,
}

signal island_spawned(instance: RefCounted)
signal island_state_changed(instance_id: String, old_state: IslandState, new_state: IslandState)
signal island_warning(instance_id: String, reason: String)
signal island_anchored(instance_id: String)

var last_spawned_day: int = 0
var active_instances: Dictionary = {}


func can_travel_to(instance_id: String) -> Dictionary:
	if not active_instances.has(instance_id):
		return { "allowed": false, "reason": "Island does not exist." }
	return { "allowed": true, "reason": "" }
