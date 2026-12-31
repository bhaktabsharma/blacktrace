extends RefCounted
## Data-driven mission. An answer counts only after the player ran the lookups that prove it.

const Recon := preload("res://scripts/missions/recon_lab.gd")

static func mission() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/recon_01.json"))

static func _state(progress: Dictionary) -> Dictionary:
	var key: String = "campaign:" + mission().id
	if not progress.has(key):
		progress[key] = {"step": 0, "level": 0, "hints": 0, "wrong": 0, "seen": []}
	return progress[key]

## Records a lookup that an objective needs. Returns true if the save changed.
static func observe(progress: Dictionary, cmd: String, a: Array) -> bool:
	if a.is_empty():
		return false
	var base := (cmd + " " + str(a[0])).to_lower()
	var typed := base + " " + str(a[1] if a.size() > 1 else "a").to_lower()
	var changed := false
	for o: Dictionary in mission().objectives:
		for need: String in o.evidence:
			if (need == base or need == typed) and not _state(progress).seen.has(need):
				_state(progress).seen.append(need)
				changed = true
	return changed

static func expected(o: Dictionary) -> String:
	if o.has("answer"):
		return o.answer
	var value := str(Recon.ZONE[o.name][o.type])
	if o.has("pattern"):
		value = RegEx.create_from_string(o.pattern).search(value).get_string(1)
	return value

static func run(a: Array, progress: Dictionary) -> String:
	var m := mission()
	var s := _state(progress)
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
		for need: String in o.evidence:
			if not s.seen.has(need):
				return "No evidence yet. Run the lookups that prove your answer.\n"
		if str(a[1]).to_lower().trim_suffix(".") != expected(o).to_lower():
			s.wrong = int(s.wrong) + 1
			return "Not correct. Check your output, or use: campaign hint\n"
		s.step = step + 1
		s.level = 0
		return "Correct.\n%s\n\n%s" % [o.explain, run([], progress)]
	return "%s\n%s\nScope: %s\n[%d/%d] %s\nUse: campaign hint | campaign answer <value>\n" % [m.title, m.briefing, m.scope, step + 1, m.objectives.size(), o.ask]

static func _report(m: Dictionary, s: Dictionary) -> String:
	var score := maxi(0, 100 - 10 * int(s.hints) - 5 * int(s.wrong))
	var grade := "A" if score >= 90 else "B" if score >= 70 else "C" if score >= 50 else "D"
	var out := "REPORT: %s\n" % m.title
	for o: Dictionary in m.objectives:
		out += "- %s %s (evidence: %s)\n" % [o.finding, expected(o), ", ".join(PackedStringArray(o.evidence))]
	return out + "Score %d, grade %s. %s\n" % [score, grade, m.follow_up]
