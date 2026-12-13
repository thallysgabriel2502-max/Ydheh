extends Node
# Módulo SaveSystem: grava/lê o progresso em JSON.

const PATH = "user://island_save.json"

func has_save() -> bool:
	return FileAccess.file_exists(PATH)

func save(data: Dictionary) -> void:
	var f = FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func load_data() -> Dictionary:
	if not has_save():
		return {}
	var f = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if d is Dictionary:
		return d
	return {}

func delete() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
