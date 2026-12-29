extends RefCounted
## Purchasable & upgradeable fictional cybersecurity and OSINT tools.

const SAVE := "user://tools.json"
const CATALOG := {
	"portscan": {"name": "NetSweep Pro", "base_cost": 120, "desc": "Faster host & service enumeration"},
	"decipher": {"name": "HashLift", "base_cost": 180, "desc": "Expanded offline hash dictionary"},
	"logclean": {"name": "GhostScrub", "base_cost": 150, "desc": "Scrubs intrusion logs to abort traces"},
	"forensics": {"name": "TraceKit DFIR", "base_cost": 200, "desc": "Enhanced timeline & recovery analysis"},
	"signaltap": {"name": "SignalTap RF", "base_cost": 220, "desc": "Boosts cell triangulation & IRC key intercept"},
	"spoofguard": {"name": "SpoofGuard AIS", "base_cost": 240, "desc": "Counter-hijack SCADA & GPS telemetry shield"},
}

var levels := {"portscan": 1, "decipher": 1, "logclean": 1, "forensics": 1, "signaltap": 1, "spoofguard": 1}

func _init() -> void:
	if FileAccess.file_exists(SAVE):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if parsed is Dictionary:
			for k in levels:
				levels[k] = int(parsed.get(k, 1))

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(levels))
		f.close()

func cost(id: String) -> int:
	if not CATALOG.has(id):
		return -1
	var lv := int(levels.get(id, 1))
	return int(CATALOG[id].base_cost) * lv

func upgrade(id: String, jobs) -> String:
	if not CATALOG.has(id):
		return "tools: unknown tool '%s'\n" % id
	var lv := int(levels.get(id, 1))
	if lv >= 3:
		return "%s is already at max level (Lv.3).\n" % CATALOG[id].name
	var price := cost(id)
	if jobs.money < price:
		return "Not enough money ($%d needed).\n" % price
	jobs.money -= price
	jobs._save()
	levels[id] = lv + 1
	save()
	return "Upgraded %s to Lv.%d (-$%d).\n" % [CATALOG[id].name, lv + 1, price]

func listing() -> String:
	var out := "=== BLACKTRACE TOOLKIT ===\n"
	for id in CATALOG:
		var lv := int(levels.get(id, 1))
		var price_str := "MAX" if lv >= 3 else "$%d" % cost(id)
		out += "%-11s Lv.%d  Next: %-5s  %s — %s\n" % [id, lv, price_str, CATALOG[id].name, CATALOG[id].desc]
	return out + "Upgrade with: tools upgrade <id>\n"
