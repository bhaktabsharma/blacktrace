extends RefCounted
## Skill progression, career ranks, and Law/Investigation heat tracking.

const SAVE := "user://skills.json"

var xp := {
	"linux": 0,
	"windows": 0,
	"networking": 0,
	"web": 0,
	"forensics": 0,
	"malware": 0,
}
var heat := 0

func _init() -> void:
	if FileAccess.file_exists(SAVE):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if data is Dictionary:
			var saved_xp = data.get("xp", {})
			if saved_xp is Dictionary:
				for k in xp:
					xp[k] = int(saved_xp.get(k, 0))
			heat = int(data.get("heat", 0))

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"xp": xp, "heat": heat}))

func gain(skill: String, amount: int) -> void:
	if xp.has(skill):
		xp[skill] = int(xp[skill]) + amount
		save()

func level(skill: String) -> int:
	return 1 + int(xp.get(skill, 0)) / 50

func rank(rep: int) -> String:
	if rep >= 80:
		return "Principal Security Consultant"
	if rep >= 50:
		return "Digital Forensic Investigator"
	if rep >= 25:
		return "Penetration Tester"
	if rep >= 10:
		return "Freelance Security Analyst"
	return "Independent Researcher"

func add_heat(delta: int) -> void:
	heat = clampi(heat + delta, 0, 5)
	save()

func summary() -> String:
	var out := ""
	for k in xp:
		out += "%-12s Lv.%d (%d XP)\n" % [k.capitalize(), level(k), int(xp[k])]
	out += "\nInvestigation Heat: %d / 5" % heat
	return out
