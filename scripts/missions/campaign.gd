extends RefCounted
## Data-driven missions, played in order. An answer counts only with evidence from the player's own commands.

const Recon := preload("res://scripts/missions/recon_lab.gd")
const Network := preload("res://scripts/os/network.gd")
const IDS := ["recon_01", "enum_01", "web_01"]

static func load_mission(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/%s.json" % id))

## First unfinished mission, or the last one when all are done.
static func mission(progress: Dictionary = {}) -> Dictionary:
	var m := {}
	for id: String in IDS:
		m = load_mission(id)
		if int(progress.get("campaign:" + id, {}).get("step", 0)) < m.objectives.size():
			break
	return m

static func _state(progress: Dictionary, m: Dictionary) -> Dictionary:
	var key: String = "campaign:" + m.id
	if not progress.has(key):
		progress[key] = {"step": 0, "level": 0, "hints": 0, "wrong": 0, "seen": []}
	return progress[key]

static func _needs(o: Dictionary) -> Array:
	return o.get("evidence", ["proof:" + str(o.get("proof", ""))])

static func _mark(progress: Dictionary, m: Dictionary, key: String) -> bool:
	var seen: Array = _state(progress, m).seen
	if seen.has(key):
		return false
	seen.append(key)
	return true

## Lookup missions: records that a required command was run. Returns true if the save changed.
static func observe(progress: Dictionary, cmd: String, a: Array) -> bool:
	if a.is_empty():
		return false
	var base := (cmd + " " + str(a[0])).to_lower()
	var typed := base + " " + str(a[1] if a.size() > 1 else "a").to_lower()
	var m := mission(progress)
	var changed := false
	for o: Dictionary in m.objectives:
		for need: String in o.get("evidence", []):
			if (need == base or need == typed) and _mark(progress, m, need):
				changed = true
	return changed

## Output missions: the right tool, on the right host, must have printed the fact.
static func prove(progress: Dictionary, line: String, host: String, output: String) -> bool:
	var tool := line.strip_edges().get_slice(" ", 0)
	var m := mission(progress)
	var changed := false
	for o: Dictionary in m.objectives:
		if o.has("proof") and tool in o.tools and o.get("on", host) == host and str(o.proof) in output:
			if _mark(progress, m, _needs(o)[0]):
				changed = true
	return changed

static func expected(o: Dictionary) -> String:
	if o.has("answer"):
		return o.answer
	if o.has("subnet_of"):
		var ip: String = Network.HOSTS[o.subnet_of].ips[1]
		return ip.substr(0, ip.rfind(".")) + ".0/24"
	if o.has("service_of"):
		var banner: String = Network.HOSTS[o.service_of].ports[int(o.port)]
		return banner.trim_prefix(o.get("strip", ""))
	var value := str(Recon.ZONE[o.name][o.type])
	if o.has("pattern"):
		value = RegEx.create_from_string(o.pattern).search(value).get_string(1)
	return value

static func run(a: Array, progress: Dictionary) -> String:
	var m := mission(progress)
	var s := _state(progress, m)
	var step := int(s.step)
	if step >= m.objectives.size():
		return _report(m, s)
	var o: Dictionary = m.objectives[step]
	var sub: String = str(a[0]).to_lower() if a else ""
	if sub == "hint":
		if int(s.level) < 3:
			s.level = int(s.level) + 1
			s.hints = int(s.hints) + 1
		return "Hint %d/3: %s\n" % [int(s.level), o.hints[int(s.level) - 1]]
	if sub == "answer" and a.size() > 1:
		for need: String in _needs(o):
			if not s.seen.has(need):
				return "No evidence yet. Run the commands that prove your answer.\n"
		if " ".join(PackedStringArray(a.slice(1))).to_lower().trim_suffix(".") != expected(o).to_lower():
			s.wrong = int(s.wrong) + 1
			return "Not correct. Check your output, or use: campaign hint\n"
		s.step = step + 1
		s.level = 0
		var next := _report(m, s) + "Type campaign to continue.\n" if step + 1 >= m.objectives.size() else run([], progress)
		return "Correct.\n%s\n\n%s" % [o.explain, next]
	return "%s\n%s\nScope: %s\n[%d/%d] %s\nUse: campaign hint | campaign answer <value>\n" % [m.title, m.briefing, m.scope, step + 1, m.objectives.size(), o.ask]

static func _report(m: Dictionary, s: Dictionary) -> String:
	var score := maxi(0, 100 - 10 * int(s.hints) - 5 * int(s.wrong))
	var grade := "A" if score >= 90 else "B" if score >= 70 else "C" if score >= 50 else "D"
	var out := "REPORT: %s\n" % m.title
	for o: Dictionary in m.objectives:
		out += "- %s %s (evidence: %s)\n" % [o.finding, expected(o), ", ".join(PackedStringArray(o.get("evidence", [o.get("proof", "")])))]
	return out + "Score %d, grade %s. %s\n" % [score, grade, m.follow_up]
