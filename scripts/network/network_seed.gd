extends RefCounted
## Deterministic per-save seed for randomized non-story host attributes.

const PATH := "user://net_seed.json"

var seed_value := 20261216

func _init(force_seed := -1) -> void:
	if force_seed >= 0:
		seed_value = force_seed
		save()
		return
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary and parsed.has("seed"):
			seed_value = int(parsed.seed)
			return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	seed_value = abs(rng.randi())
	save()

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"seed": seed_value}))
		f.close()

func host_octet(host_name: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(seed_value) + ":" + host_name)
	return rng.randi_range(65, 220)

func random_password(label: String) -> String:
	const WORDS := ["amber", "civic", "delta", "ember", "fiber", "grove", "harbor", "iron", "jade", "kilo"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(seed_value) + ":pw:" + label)
	return "%s-%d" % [WORDS[rng.randi() % WORDS.size()], rng.randi_range(100, 999)]
