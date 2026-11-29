extends Node
## Manages background music, ambience, and sound effects across audio buses.

signal music_changed(track_id: StringName)

var current_track_id: StringName = &""
