extends Node
## Handles JSON v1 snapshotting, atomic save writes, backup rotation, and safe loading.

const SCHEMA_VERSION: int = 1
const SAVE_DIR: String = "user://saves"

signal save_completed(slot: String)
signal save_failed(slot: String, error_msg: String)
signal load_completed(slot: String)
signal load_failed(slot: String, error_msg: String)
