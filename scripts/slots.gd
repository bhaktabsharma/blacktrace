extends RefCounted
## Three manual save slots: copies of the active game's JSON files.

static func files(dir: String) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return []
	return Array(DirAccess.get_files_at(dir)).filter(func(f): return f.ends_with(".json"))

static func wipe(dir: String) -> void:
	for f in files(dir):
		DirAccess.remove_absolute(dir.path_join(f))

static func used(slot: int) -> bool:
	return not files("user://slot%d" % slot).is_empty()

static func copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	wipe(to)
	for f in files(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))

static func save_slot(slot: int) -> void:
	copy("user://", "user://slot%d" % slot)

static func load_slot(slot: int) -> bool:
	if not used(slot):
		return false
	copy("user://slot%d" % slot, "user://")
	return true
