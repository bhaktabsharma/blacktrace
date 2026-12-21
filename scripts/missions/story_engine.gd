extends RefCounted
## Data-driven Act 1–3 story & branching dialogue engine.

const CHAR_PATH := "res://data/dialogue/characters.json"
const ACT1_PATH := "res://data/missions/act1_slice.json"
const SAVE := "user://story.json"

var characters := {}
var act1 := {}
var choice_id := ""
var ending_text := ""

func _init() -> void:
	if FileAccess.file_exists(CHAR_PATH):
		var c = JSON.parse_string(FileAccess.get_file_as_string(CHAR_PATH))
		if c is Dictionary:
			characters = c
	if FileAccess.file_exists(ACT1_PATH):
		var m = JSON.parse_string(FileAccess.get_file_as_string(ACT1_PATH))
		if m is Dictionary:
			act1 = m
	if FileAccess.file_exists(SAVE):
		var s = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if s is Dictionary:
			choice_id = str(s.get("choice_id", ""))
			ending_text = str(s.get("ending_text", ""))

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"choice_id": choice_id, "ending_text": ending_text}))
		f.close()

func choose_branch(branch_key: String, jobs) -> String:
	var branches: Dictionary = act1.get("branches", {})
	if not branches.has(branch_key):
		return "Unknown branch: %s\n" % branch_key
	if choice_id != "":
		return "Branch already chosen: %s\n" % ending_text
	var b: Dictionary = branches[branch_key]
	choice_id = branch_key
	ending_text = str(b.get("ending", ""))
	if jobs:
		jobs.rep += int(b.get("rep_delta", 0))
		jobs.money += int(b.get("money_delta", 0))
		jobs._save()
	save()
	return "Choice recorded: %s\nEnding path: %s\n" % [b.get("label", branch_key), ending_text]

func dialogue_for(char_key: String, idx := 0) -> String:
	if not characters.has(char_key):
		return ""
	var c: Dictionary = characters[char_key]
	var lines: Array = c.get("lines", [])
	if lines.is_empty():
		return ""
	return "%s: %s" % [c.get("name", char_key), lines[clampi(idx, 0, lines.size() - 1)]]
