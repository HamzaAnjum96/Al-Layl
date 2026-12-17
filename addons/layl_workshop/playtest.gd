extends Node
## Explicit editor entry point. Selecting a draft never changes the shipped campaign.
const PICK := "res://.godot/editor/layl_preview.txt"

func _ready() -> void:
	var path := FileAccess.get_file_as_string(PICK) if FileAccess.file_exists(PICK) else ""
	var selected := path.get_base_dir() == "res://missions" and path.ends_with(".tres")
	if not selected or not ResourceLoader.exists(path):
		push_error("Choose a mission in the Missions dock and click Playtest.")
		get_tree().quit(1)
		return
	var game: Node = load("res://main.tscn").instantiate()
	game.contract = load(path)
	add_child(game)
