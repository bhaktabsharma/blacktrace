extends RefCounted
## Three manual save slots with JSON corruption validation and pre-load backup.

const SAVE_VERSION := 4

static func files(dir: String) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return []
	return Array(DirAccess.get_files_at(dir)).filter(func(f): return f.ends_with(".json"))

static func wipe(dir: String) -> void:
	for f in files(dir):
		DirAccess.remove_absolute(dir.path_join(f))

static func used(slot: int) -> bool:
	return not files("user://slot%d" % slot).is_empty()

static func validate_dir(dir: String) -> bool:
	var list := files(dir)
	if list.is_empty():
		return false
	for f in list:
		var text := FileAccess.get_file_as_string(dir.path_join(f))
		if JSON.parse_string(text) == null:
			return false
	return true

static func copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	wipe(to)
	for f in files(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))

static func save_slot(slot: int) -> void:
	var meta := FileAccess.open("user://save_meta.json", FileAccess.WRITE)
	if meta:
		meta.store_string(JSON.stringify({"version": SAVE_VERSION}))
		meta.close()
	copy("user://", "user://slot%d" % slot)

static func load_slot(slot: int) -> bool:
	var slot_dir := "user://slot%d" % slot
	if not used(slot) or not validate_dir(slot_dir):
		return false
	if not files("user://").is_empty():
		copy("user://", "user://backup")
	copy(slot_dir, "user://")
	return true
