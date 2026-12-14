extends RefCounted
## Persistent player profile, appearance customization, inventory, and hardware tier.

const PATH := "user://profile.json"

const JACKETS := [
	["Midnight", "#1e2a38"],
	["Olive", "#354430"],
	["Crimson", "#5c2328"],
	["Slate", "#3e444e"],
	["Cyber Cyan", "#1b4d5c"],
]
const PANTS := [
	["Charcoal", "#1c2028"],
	["Denim", "#24354c"],
	["Khaki", "#4f4636"],
]
const HAIR := [
	["Black", "#161618"],
	["Brown", "#3d281c"],
	["Blonde", "#8e7346"],
	["Silver", "#8c929c"],
]
const SKINS := [
	["Light", "#d8b49a"],
	["Medium", "#c29270"],
	["Tan", "#9c6d4c"],
	["Dark", "#63412c"],
]

var data := {
	"name": "Trace",
	"title": "Independent Researcher",
	"jacket": 0,
	"pants": 0,
	"hair": 0,
	"skin": 1,
	"glasses": true,
	"third_person": false,
	"hardware_tier": 0,
	"inventory": ["Field Laptop", "USB Recovery Stick", "Encrypted Phone"],
}

func _init() -> void:
	load_data()

func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		for k in data:
			if parsed.has(k):
				data[k] = parsed[k]

func save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func add_item(item: String) -> void:
	if item not in data.inventory:
		data.inventory.append(item)
		save()

func jacket_color() -> Color:
	return Color.html(JACKETS[clampi(int(data.jacket), 0, JACKETS.size() - 1)][1])

func pants_color() -> Color:
	return Color.html(PANTS[clampi(int(data.pants), 0, PANTS.size() - 1)][1])

func hair_color() -> Color:
	return Color.html(HAIR[clampi(int(data.hair), 0, HAIR.size() - 1)][1])

func skin_color() -> Color:
	return Color.html(SKINS[clampi(int(data.skin), 0, SKINS.size() - 1)][1])
