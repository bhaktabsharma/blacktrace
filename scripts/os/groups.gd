extends RefCounted
## Hacking groups, encrypted IRC channels, infiltration & message spoofing.

const DATA_PATH := "res://data/groups/factions.json"
const SAVE_PATH := "user://groups.json"

var channels := {}
var unlocked := ["#harbor-ghost", "#ops-alerts"]
var spoofed_channels := []

func _init() -> void:
	if FileAccess.file_exists(DATA_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			channels = parsed.get("channels", {})
	if FileAccess.file_exists(SAVE_PATH):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if saved is Dictionary:
			unlocked = saved.get("unlocked", unlocked)
			spoofed_channels = saved.get("spoofed_channels", [])
			var extra_msgs: Dictionary = saved.get("extra_msgs", {})
			for ch in extra_msgs:
				if channels.has(ch):
					for m in extra_msgs[ch]:
						channels[ch].messages.append(m)

func save() -> void:
	var extra_msgs := {}
	var base := {}
	if FileAccess.file_exists(DATA_PATH):
		var p = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if p is Dictionary:
			base = p.get("channels", {})
	for ch in channels:
		var base_len: int = base.get(ch, {}).get("messages", []).size()
		var cur: Array = channels[ch].get("messages", [])
		if cur.size() > base_len:
			extra_msgs[ch] = cur.slice(base_len)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"unlocked": unlocked, "spoofed_channels": spoofed_channels, "extra_msgs": extra_msgs}))
		f.close()

func is_unlocked(chan: String) -> bool:
	return chan in unlocked or bool(channels.get(chan, {}).get("decrypted", false))

func list_channels() -> String:
	var out := "=== HACKING GROUP CHANNELS ===\n"
	for ch in channels:
		var c: Dictionary = channels[ch]
		var state := "OPEN" if is_unlocked(ch) else "ENCRYPTED (need key)"
		out += "  %-16s %-22s [%s]\n    %s\n" % [ch, c.faction, state, c.summary]
	out += "\nCommands: comms <channel> | decrypt_chan <channel> <key> | spoof <channel> <nick> <msg>\n"
	return out

func read_channel(chan: String) -> String:
	if not channels.has(chan):
		return "comms: unknown channel '%s'\n" % chan
	var c: Dictionary = channels[chan]
	if not is_unlocked(chan):
		return "[ENCRYPTED CHANNEL %s — %s]\nThreat: %s\nRun: decrypt_chan %s <key>  (intercept relays or exploit nodes for keys)\n" % [chan, c.faction, c.threat, chan]
	var out := "=== %s (%s) ===\nThreat: %s\n" % [chan, c.faction, c.threat]
	for m in c.messages:
		out += "[%s] <%s> %s\n" % [m.time, m.nick, m.text]
	return out

func decrypt_channel(chan: String, key: String, skills_ref = null) -> String:
	if not channels.has(chan):
		return "decrypt_chan: unknown channel '%s'\n" % chan
	if is_unlocked(chan):
		return "%s is already decrypted.\n" % chan
	var want := str(channels[chan].get("key", ""))
	if want == "" or key.strip_edges() != want:
		if skills_ref:
			skills_ref.add_heat(1)
		return "decrypt_chan: invalid session key for %s.\n" % chan
	unlocked.append(chan)
	if skills_ref:
		skills_ref.gain("forensics", 25)
	save()
	return "[+] Channel %s decrypted! Use 'comms %s' to read group chatter.\n" % [chan, chan]

func spoof_message(chan: String, nick: String, msg: String, skills_ref = null) -> String:
	if not channels.has(chan):
		return "spoof: unknown channel '%s'\n" % chan
	if not is_unlocked(chan):
		return "spoof: decrypt %s first before injecting forged traffic.\n" % chan
	if msg.strip_edges() == "":
		return "spoof: message cannot be empty.\n"
	channels[chan].messages.append({"time": "LIVE", "nick": nick + "*", "text": msg})
	if chan not in spoofed_channels:
		spoofed_channels.append(chan)
	if skills_ref:
		skills_ref.gain("networking", 20)
	if chan == "#nullgate-ops":
		channels[chan].messages.append({"time": "LIVE", "nick": "Vex0r", "text": "Wait—who authorized that override? Switching c2-hydra (10.50.0.99) to fallback scada-win02!"})
	save()
	return "[+] Forged packet injected into %s as <%s>: %s\n" % [chan, nick, msg]

func post_alert(nick: String, text: String) -> void:
	if channels.has("#ops-alerts"):
		channels["#ops-alerts"].messages.append({"time": "ALERT", "nick": nick, "text": text})
		save()
