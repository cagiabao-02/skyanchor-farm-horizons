class_name Main
extends Node
## Root game scene matching ARCHITECTURE.md Scene Tree.

const HOME_ISLAND_SCENE: PackedScene = preload("res://scenes/islands/home_island.tscn")
const TOAST_DURATION_SEC: float = 2.6

@onready var _island_container: Node2D = $WorldRoot/IslandContainer
@onready var _prompt_label: Label = $UI/HUD/PromptLabel
@onready var _toast_label: Label = $UI/HUD/ToastLabel

var _toast_timer: float = 0.0


func _ready() -> void:
	_prompt_label.text = ""
	_toast_label.text = ""
	_load_home_island()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""


func _load_home_island() -> void:
	for child in _island_container.get_children():
		child.queue_free()

	var island: HomeIsland = HOME_ISLAND_SCENE.instantiate() as HomeIsland
	_island_container.add_child(island)
	island.prompt_changed.connect(_on_prompt_changed)
	island.feedback_emitted.connect(_on_feedback_emitted)
	GameManager.current_island_id = "home"


func _on_prompt_changed(prompt_text: String) -> void:
	_prompt_label.text = prompt_text


func _on_feedback_emitted(message: String) -> void:
	_toast_label.text = message
	_toast_timer = TOAST_DURATION_SEC
