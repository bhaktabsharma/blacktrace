extends RefCounted
## Command interpreter for the in-game Linux system.

const VFS := preload("res://scripts/os/vfs.gd")
const COMMANDS := "pwd ls cd cat touch mkdir cp mv rm find grep chmod chown whoami id groups ps kill top echo export env history man help clear sh sudo ip ifconfig ss netstat arp dig wget ping scan nmap enum curl netmap ssh exit challenges submit mail report reply status news strings sha256sum base64 file xxd journalctl recover sandbox apt systemctl nslookup whois traceroute searchsploit vulndb exploit decipher skills trace cleanlogs tools story comms irc decrypt_chan spoof opsmap satscan triangulate intercept camfeed ais_track bgp_audit hijack_abort bounty"
const TextTools := preload("res://scripts/os/text_tools.gd")
const Recon := preload("res://scripts/missions/recon_lab.gd")
const Campaign := preload("res://scripts/missions/campaign.gd")
const MAN := {
	"netdrill": "netdrill  (network enumeration drill)",
	"recon": "recon  (passive reconnaissance drill)", "dig": "dig name [type]", "crt": "crt domain  (certificate log)", "campaign": "campaign [hint | answer <value>]  (evidence-based mission)",
	"grades": "grades  (your grade for each reported contract)",
	"hint": "hint  (unlocks the next of 3 hints for the open contract)",
	"sort": "sort [-n] [-r] [file]", "uniq": "uniq [-c] [file]  (adjacent lines)", "cut": "cut -d' ' -f1 [file]",
	"ls": "ls [-l] [-a] [path]", "cd": "cd [dir]", "cat": "cat [file...]", "mkdir": "mkdir [-p] dir...",
	"cp": "cp [-r] source dest", "mv": "mv source dest", "rm": "rm [-r] [-f] path...",
	"find": "find [dir] [-name glob]", "grep": "grep [-i] [-n] [-v] text [file...]  (plain text, not regex)",
	"chmod": "chmod 640 file | chmod u+x file", "chown": "sudo chown user[:group] file",
	"sudo": "sudo command  (run as root)", "sh": "sh script", "kill": "kill pid...", "export": "export NAME=value",
	"ip": "ip a", "ping": "ping host", "scan": "scan host | scan 10.10.0.0/24", "enum": "enum host port",
	"curl": "curl host/path", "ssh": "ssh user@host", "submit": "submit 'FLAG{...}'",
	"apt": "apt update | apt list | sudo apt install <pkg>",
	"systemctl": "systemctl status [svc] | sudo systemctl start|stop <svc>",
	"comms": "comms [#channel] | decrypt_chan <#ch> <key> | spoof <#ch> <nick> <msg>",
	"satscan": "satscan <city> | triangulate <node> | intercept <node> | hijack_abort <target>"}
const Groups := preload("res://scripts/os/groups.gd")
const Missions := preload("res://scripts/os/missions.gd")
const Network := preload("res://scripts/os/network.gd")
const OpsIntel := preload("res://scripts/os/ops_intel.gd")
const Skills := preload("res://scripts/os/skills.gd")
const StoryEngine := preload("res://scripts/missions/story_engine.gd")
const Tools := preload("res://scripts/os/tools.gd")
const TraceSystem := preload("res://scripts/network/trace_system.gd")

var fs := VFS.new()
var net := Network.new()
var jobs := Missions.new()
var groups := Groups.new()
var ops := OpsIntel.new()
var skills := Skills.new()
var story := StoryEngine.new()
var tools := Tools.new()
var trace := TraceSystem.new()
var host := "blacktrace"
var sessions := []
var pending := {}
var user := "trace"
var cwd := "/home/trace"
var env := {"HOME": "/home/trace", "USER": "trace"}
var history: Array[String] = []
var procs := {1: ["root", "init"], 412: ["root", "sshd"], 903: ["trace", "bash"]}
var packages := ["bash", "openssh-client", "curl", "grep"]
var services := {"sshd": "active", "networkd": "active", "firewalld": "inactive"}
var errors := ""
var depth := 0

func _init() -> void:
	fs.add_cases()
	if not fs.lookup("/tmp/.cache/run.sh", "root").is_empty():
		procs[666] = ["trace", "cryptod /tmp/.cache/run.sh"]

func prompt() -> String:
	if pending:
		return "%s@%s's password: " % [pending.user, pending.host]
	return "%s@%s:%s$ " % [user, host, cwd.replace(env.HOME, "~")]

func run(line: String) -> String:
	errors = ""
	if pending:
		var reply := _login(line)
		return reply + errors
	if line.strip_edges() != "":
		history.append(line)
	var out := _script(line)
	if Campaign.prove(jobs.hint_levels, line, host, out + errors):
		jobs._save()
	fs.save()
	return out + errors

func _err(message: String) -> String:
	errors += message + "\n"
	return ""

func _abs(path: String) -> String:
	return fs.abs_path(path, cwd)

func _tokenize(line: String):
	var tokens := []
	var word := ""
	var started := false
	var quote := ""
	var i := 0
	while i < line.length():
		var c := line[i]
		if quote == "'" and c != "'":
			word += c
		elif c == "$":
			var key := ""
			while i + 1 < line.length() and (line[i + 1].is_valid_ascii_identifier() or (key != "" and line[i + 1].is_valid_int())):
				i += 1
				key += line[i]
			word += str(env.get(key, "")) if key != "" else "$"
			started = true
		elif c == quote:
			quote = ""
		elif quote != "":
			word += c
		elif c == "'" or c == "\"":
			quote = c
			started = true
		elif c in " \t|;>":
			if started:
				tokens.append([word, false])
				word = ""
				started = false
			if c == ">" and i + 1 < line.length() and line[i + 1] == ">":
				tokens.append([">>", true])
				i += 1
			elif c in "|;>":
				tokens.append([c, true])
		elif c == "~" and not started:
			word = env.HOME
			started = true
		elif c == "#" and not started and tokens.is_empty():
			break
		else:
			word += c
			started = true
		i += 1
	if quote != "":
		return null
	if started:
		tokens.append([word, false])
	return tokens

func _script(line: String) -> String:
	var tokens = _tokenize(line)
	if tokens == null:
		return _err("syntax error: unterminated quote")
	var out := ""
	var stages := [[]]
	for t in tokens + [[";", true]]:
		if t[1] and t[0] == ";":
			out += _pipeline(stages)
			stages = [[]]
		elif t[1] and t[0] == "|":
			stages.append([])
		else:
			stages[-1].append(t)
	return out

func _pipeline(stages: Array) -> String:
	var data := ""
	for tokens in stages:
		var args := []
		var target := ""
		var append := false
		var i := 0
		while i < tokens.size():
			if tokens[i][1]:
				if i + 1 >= tokens.size() or tokens[i + 1][1]:
					return _err("syntax error near redirection")
				append = tokens[i][0] == ">>"
				target = tokens[i + 1][0]
				i += 2
			else:
				args.append(tokens[i][0])
				i += 1
		if args.is_empty() and stages.size() > 1:
			return _err("syntax error near |")
		data = "" if args.is_empty() else _exec(args, data)
		if target != "":
			if not fs.write(_abs(target), user, data, append):
				_err(target + ": " + fs.error)
			data = ""
	return data

func _read(path: String, cmd: String) -> String:
	var n := fs.lookup(_abs(path), user)
	if n.is_empty():
		return _err("%s: %s: %s" % [cmd, path, fs.error])
	if n.has("children"):
		return _err("%s: %s: Is a directory" % [cmd, path])
	if not fs.can(n, user, 4):
		return _err("%s: %s: Permission denied" % [cmd, path])
	return n.content

func _exec(args: Array, input: String) -> String:
	var cmd: String = args[0]
	var flags := ""
	var a := []
	for x in args.slice(1):
		if cmd not in ["echo", "sudo", "find", "chmod", "cut"] and x.begins_with("-") and x.length() > 1:
			flags += x.substr(1)
		else:
			a.append(x)
	if "/" in cmd:
		return _run_file(cmd, 1)
	if cmd in ["dig", "crt"] and Campaign.observe(jobs.hint_levels, cmd, a):
		jobs._save()
	# Public DNS for the recon drill; lab hosts still go to the virtual network.
	if cmd == "dig" and not a.is_empty() and Recon.ZONE.has(str(a[0]).to_lower()):
		return Recon.dig(a[0], a[1] if a.size() > 1 else "A")
	var out := ""
	match cmd:
		"help":
			return COMMANDS + "\n"
		"man":
			return str(MAN.get(a[0] if a else "", "No manual entry")) + "\n"
		"pwd":
			return cwd + "\n"
		"echo":
			return " ".join(PackedStringArray(a)) + "\n"
		"whoami":
			return user + "\n"
		"id":
			var uid := 0 if user == "root" else 1000
			return "uid=%d(%s) groups=%s\n" % [uid, user, ",".join(PackedStringArray(fs.groups_of(user)))]
		"groups":
			return " ".join(PackedStringArray(fs.groups_of(user))) + "\n"
		"history":
			for i in history.size():
				out += "%4d  %s\n" % [i + 1, history[i]]
		"env":
			for key in env:
				out += "%s=%s\n" % [key, env[key]]
		"export":
			for x in a:
				var pair: PackedStringArray = x.split("=", true, 1)
				if pair.size() == 2:
					env[pair[0]] = pair[1]
		"clear":
			return "\f"
		"sudo":
			if a.is_empty():
				return _err("usage: sudo command")
			var allowed: String = "ALL" if host == "blacktrace" else net.HOSTS[host].sudo.get(user, "")
			if a[0] == "-l":
				return "%s may run as root: %s\n" % [user, allowed if allowed else "nothing"]
			if user != "root" and allowed != "ALL" and " ".join(PackedStringArray(a)) != allowed:
				skills.add_heat(1)
				return _err("sudo: %s is not allowed to run that" % user)
			var old := user
			var level := sessions.size()
			user = "root"
			out = _exec(a, input)
			if sessions.size() == level:
				user = old
		"cd":
			var path := _abs(a[0] if a else env.HOME)
			var n := fs.lookup(path, user)
			if n.is_empty():
				return _err("cd: " + fs.error)
			if not n.has("children"):
				return _err("cd: Not a directory")
			if not fs.can(n, user, 1):
				return _err("cd: Permission denied")
			cwd = path
		"ls":
			var path: String = a[0] if a else "."
			var n := fs.lookup(_abs(path), user)
			if n.is_empty():
				return _err("ls: %s: %s" % [path, fs.error])
			var is_dir := n.has("children")
			if is_dir and not fs.can(n, user, 4):
				return _err("ls: %s: Permission denied" % path)
			var entries: Dictionary = n.children if is_dir else {path: n}
			var names := entries.keys()
			names.sort()
			for name in names:
				if is_dir and name.begins_with(".") and "a" not in flags:
					continue
				var e: Dictionary = entries[name]
				if "l" in flags:
					out += "%s%s %-6s %-6s %5d %s\n" % ["d" if e.has("children") else "-", _rwx(int(e.mode)), e.owner, e.group, str(e.get("content", "")).length(), name]
				else:
					out += name + ("/" if e.has("children") else "") + "\n"
		"cat":
			if a.is_empty():
				return input
			for f in a:
				out += _read(f, "cat")
		"touch", "mkdir":
			if a.is_empty():
				return _err(cmd + ": missing operand")
			for f in a:
				var ok := true
				if cmd == "touch":
					ok = fs.write(_abs(f), user, "", true)
				elif "p" in flags:
					var current := ""
					for part in _abs(f).split("/", false):
						current += "/" + part
						if fs.lookup(current, user).is_empty() and fs.create(current, user, true).is_empty():
							ok = false
							break
				else:
					ok = not fs.create(_abs(f), user, true).is_empty()
				if not ok:
					_err("%s: %s: %s" % [cmd, f, fs.error])
		"rm":
			for f in a:
				var n := fs.lookup(_abs(f), user)
				if n.is_empty():
					if "f" not in flags:
						_err("rm: %s: %s" % [f, fs.error])
				elif n.has("children") and "r" not in flags:
					_err("rm: %s: Is a directory" % f)
				elif not fs.remove(_abs(f), user):
					_err("rm: %s: %s" % [f, fs.error])
		"cp", "mv":
			if a.size() != 2:
				return _err("usage: %s source dest" % cmd)
			var from := _abs(a[0])
			var to := _abs(a[1])
			var n := fs.lookup(from, user)
			if n.is_empty():
				return _err("%s: %s: %s" % [cmd, a[0], fs.error])
			if cmd == "cp" and n.has("children") and "r" not in flags:
				return _err("cp: omitting directory (use -r)")
			if fs.lookup(to, user).has("children"):
				to = to.path_join(from.get_file())
			if from == "/" or to == from or to.begins_with(from + "/"):
				return _err(cmd + ": invalid destination")
			var ok := _copy(from, to) if cmd == "cp" else fs.move(from, to, user)
			if not ok:
				_err("%s: %s" % [cmd, fs.error])
		"find":
			var start: String = a[0] if a and not a[0].begins_with("-") else "."
			var at := a.find("-name")
			var pattern: String = a[at + 1] if at >= 0 and at + 1 < a.size() else "*"
			out = _walk(_abs(start), start, pattern)
		"sort", "uniq", "cut":
			var delim := "\t"
			var field := 0
			var files := []
			for x: String in a:
				if cmd == "cut" and x.begins_with("-d"):
					delim = x.substr(2)
				elif cmd == "cut" and x.begins_with("-f"):
					field = x.substr(2).to_int()
				else:
					files.append(x)
			var text := input
			if not files.is_empty():
				text = ""
				for f in files:
					text += _read(f, cmd)
			out += TextTools.run(cmd, text, flags, delim, field)
		"grep":
			if a.is_empty():
				return _err("usage: grep text [file...]")
			var files := a.slice(1)
			for f in (files if files else [""]):
				var lines := (input if f == "" else _read(f, "grep")).split("\n")
				if lines[-1] == "":
					lines.remove_at(lines.size() - 1)
				for j in lines.size():
					var hit := lines[j].containsn(a[0]) if "i" in flags else lines[j].contains(a[0])
					if hit != ("v" in flags):
						out += (f + ":" if files.size() > 1 else "") + (str(j + 1) + ":" if "n" in flags else "") + lines[j] + "\n"
		"chmod":
			if a.size() < 2:
				return _err("usage: chmod mode file")
			for f in a.slice(1):
				var n := fs.lookup(_abs(f), user)
				if n.is_empty():
					_err("chmod: %s: %s" % [f, fs.error])
				elif user != "root" and n.owner != user:
					_err("chmod: %s: Operation not permitted" % f)
				else:
					var mode := _mode(a[0], int(n.mode))
					if mode < 0:
						return _err("chmod: invalid mode")
					n.mode = mode
		"chown":
			if user != "root":
				return _err("chown: Operation not permitted")
			if a.size() < 2:
				return _err("usage: chown user[:group] file")
			var who: PackedStringArray = a[0].split(":")
			if not fs.GROUPS.has(who[0]) or (who.size() > 1 and who[1] not in ["root", "trace", "adm"]):
				return _err("chown: invalid user or group")
			for f in a.slice(1):
				var n := fs.lookup(_abs(f), user)
				if n.is_empty():
					_err("chown: %s: %s" % [f, fs.error])
					continue
				n.owner = who[0]
				if who.size() > 1:
					n.group = who[1]
		"ps":
			out = "PID  USER   CMD\n"
			for pid in procs:
				out += "%-4d %-6s %s\n" % [pid, procs[pid][0], procs[pid][1]]
		"kill":
			for x in a:
				var pid := int(x)
				if not procs.has(pid):
					_err("kill: %s: No such process" % x)
				elif pid == 1 or (user != "root" and procs[pid][0] != user):
					_err("kill: %s: Operation not permitted" % x)
				else:
					procs.erase(pid)
		"ip", "ifconfig", "ss", "netstat", "arp", "dig", "wget", "ping", "scan", "nmap", "enum", "curl", "netmap", "challenges", "submit", "nslookup", "whois", "traceroute", "searchsploit", "vulndb", "exploit", "decipher":
			return net.run(self, cmd, a)
		"opsmap", "satscan", "triangulate", "intercept", "camfeed", "ais_track", "bgp_audit", "hijack_abort", "bounty":
			return ops.run(self, cmd, a)
		"comms", "irc":
			if a.is_empty():
				return groups.list_channels()
			return groups.read_channel(a[0])
		"decrypt_chan":
			if a.size() < 2:
				return _err("usage: decrypt_chan <#channel> <key>")
			return groups.decrypt_channel(a[0], a[1], skills)
		"spoof":
			if a.size() < 3:
				return _err("usage: spoof <#channel> <nick> <message...>")
			return groups.spoof_message(a[0], a[1], " ".join(PackedStringArray(a.slice(2))), skills)
		"skills":
			return skills.summary() + "\n"
		"trace":
			return trace.status() + "\n"
		"cleanlogs":
			return trace.cleanup()
		"tools":
			if a.size() >= 2 and a[0] == "upgrade":
				return tools.upgrade(a[1], jobs)
			return tools.listing()
		"story":
			if a.size() >= 2 and a[0] == "choose":
				return story.choose_branch(a[1], jobs)
			var out_s := "=== %s ===\n" % str(story.act1.get("title", "Act 1"))
			for st in story.act1.get("stages", []):
				out_s += "- [%s] %s\n" % [st.location, st.goal]
			if story.choice_id != "":
				out_s += "\nOutcome: %s\n" % story.ending_text
			else:
				out_s += "\nBranches: story choose expose_public | academic_review | quiet_mirror\n"
			return out_s
		"grades":
			return jobs.scorecard()
		"campaign":
			var text := Campaign.run(a, jobs.hint_levels)
			jobs._save()
			return text
		"crt":
			return Recon.crt(a[0] if not a.is_empty() else "harbor.example")
		"recon":
			var reply := Recon.run(a, jobs.hint_levels)
			jobs._save()
			return reply
		"netdrill":
			var result := Recon.run(a, jobs.hint_levels, Recon.NET_TASKS, "netdrill")
			jobs._save()
			return result
		"hint":
			return jobs.hint()
		"mail", "report", "reply", "status", "news":
			return jobs.run(self, cmd, a)
		"strings":
			for line in (_read(a[0], cmd) if a else input).split("\n"):
				if line.length() >= 4:
					out += line + "\n"
		"sha256sum":
			if not a:
				return _err("usage: sha256sum file")
			var before := errors.length()
			var data := _read(a[0], cmd)
			if errors.length() == before:
				out = "%s  %s\n" % [data.sha256_text(), a[0]]
		"base64":
			var data := _read(a[0], cmd) if a else input
			if "d" not in flags:
				return Marshalls.utf8_to_base64(data) + "\n"
			var clean := data.strip_edges()
			if clean.length() % 4 != 0 or not RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(clean):
				return _err("base64: invalid input")
			return Marshalls.base64_to_utf8(clean) + "\n"
		"recover":
			if not a:
				return _err("usage: recover image [name]")
			for line in _read(a[0], cmd).split("\n", false):
				var f: PackedStringArray = line.split("|")
				if f.size() < 4:
					continue
				if a.size() < 2:
					out += "%-8s %s  %s\n" % [f[1], f[2], f[0]]
				elif f[0] == a[1]:
					if not fs.write(_abs("recovered_" + f[0]), user, f[3] + "\n"):
						return _err("recover: " + fs.error)
					return "Saved recovered_%s\n" % f[0]
			if a.size() > 1:
				return _err("recover: no such record")
		"sandbox":
			if not a:
				return _err("usage: sandbox file")
			if "SIMULATED SAMPLE" in _read(a[0], cmd):
				out = "[simulated sandbox]\n- writes /etc/cron.d/updater\n- reads SSH keys\n- looks up an encoded domain (see strings)\nVerdict: credential stealer\n"
			elif errors == "":
				out = "No suspicious behaviour observed.\n"
		"ssh":
			var parts: PackedStringArray = str(a[0] if a else "").split("@")
			if parts.size() != 2:
				return _err("usage: ssh user@host")
			var target: String = net.find(host, parts[1])
			if target == "":
				return _err("ssh: %s: Network is unreachable or unknown host" % parts[1])
			if not net.HOSTS[target].ports.has(22) or sessions.size() >= 4:
				return _err("ssh: connection refused")
			pending = {"host": target, "user": parts[0]}
		"exit":
			if sessions.is_empty():
				return _err("exit: not in a remote session")
			fs.save()
			var last: Array = sessions.pop_back()
			fs = last[0]
			user = last[1]
			cwd = last[2]
			env = last[3]
			host = last[4]
			procs = last[5]
			return "Connection closed.\n"
		"sh":
			return _run_file(a[0], 4) if a else _err("usage: sh file")
		"top":
			return _pipeline_ps()
		"journalctl":
			return _read("/var/log/auth.log", cmd)
		"file":
			if a.is_empty():
				return _err("usage: file <path>")
			var content := _read(a[0], cmd)
			if content == "" and errors != "":
				return ""
			if "#!/" in content:
				return "%s: POSIX shell script, ASCII text executable\n" % a[0]
			return "%s: ASCII text\n" % a[0]
		"xxd":
			if a.is_empty():
				return _err("usage: xxd <file>")
			var content := _read(a[0], cmd)
			if content == "" and errors != "":
				return ""
			var hex := ""
			var limit := mini(content.length(), 32)
			for idx in limit:
				hex += "%02x " % content.unicode_at(idx)
			return "00000000: %s | %s\n" % [hex.strip_edges(), content.left(16).replace("\n", ".")]
		"apt":
			return _apt(a)
		"systemctl":
			return _systemctl(a)
		_:
			return _err(cmd + ": command not found")
	return out

func _pipeline_ps() -> String:
	var out := "Tasks: %d total\nPID  USER   CMD\n" % procs.size()
	for pid in procs:
		out += "%-4d %-6s %s\n" % [pid, procs[pid][0], procs[pid][1]]
	return out

func _apt(a: Array) -> String:
	const AVAIL := ["nmap", "hydra", "tcpdump", "sqlite3", "jq", "whois"]
	if a.is_empty():
		return _err("usage: apt update | apt list | sudo apt install <pkg>")
	match a[0]:
		"update":
			return "Hit:1 https://repo.blacktrace.lab/stable InRelease\nAll packages are up to date.\n"
		"list":
			var out := ""
			for p in packages + AVAIL:
				out += "%-16s %s\n" % [p, "[installed]" if p in packages else "[available]"]
			return out
		"install":
			if user != "root":
				return _err("E: Could not open lock file - Permission denied (try sudo)")
			if a.size() < 2:
				return _err("usage: sudo apt install <pkg>")
			var pkg: String = a[1]
			if pkg in packages:
				return "%s is already the newest version.\n" % pkg
			if pkg not in AVAIL:
				return _err("E: Unable to locate package " + pkg)
			packages.append(pkg)
			return "Unpacking %s ...\nSetting up %s ...\n" % [pkg, pkg]
	return _err("apt: unknown subcommand")

func _systemctl(a: Array) -> String:
	if a.is_empty() or a[0] == "status":
		var svc: String = a[1] if a.size() > 1 else ""
		if svc != "":
			if not services.has(svc):
				return _err("Unit %s.service could not be found." % svc)
			return "%s.service - %s\n" % [svc, services[svc]]
		var out := ""
		for s in services:
			out += "%-12s %s\n" % [s + ".service", services[s]]
		return out
	if a[0] in ["start", "stop", "restart"]:
		if user != "root":
			return _err("Interactive authentication required (try sudo).")
		if a.size() < 2 or not services.has(a[1]):
			return _err("systemctl: specify a valid service")
		services[a[1]] = "inactive" if a[0] == "stop" else "active"
		return "%s.service: %s\n" % [a[1], services[a[1]]]
	return _err("usage: systemctl status|start|stop|restart [service]")

func _run_file(path: String, need: int) -> String:
	var n := fs.lookup(_abs(path), user)
	if n.is_empty():
		return _err("%s: %s" % [path, fs.error])
	if n.has("children"):
		return _err(path + ": Is a directory")
	var mode := int(n.mode)
	var no_exec := mode % 2 == 0 and (mode / 10) % 2 == 0 and (mode / 100) % 2 == 0
	if not fs.can(n, user, need) or (need == 1 and no_exec):
		return _err(path + ": Permission denied")
	if depth >= 5:
		return _err(path + ": too much recursion")
	depth += 1
	var out := ""
	for line in n.content.split("\n"):
		out += _script(line)
	depth -= 1
	return out

func _copy(from: String, to: String) -> bool:
	var n := fs.lookup(from, user)
	if n.is_empty():
		return false
	if not fs.can(n, user, 4):
		fs.error = "Permission denied"
		return false
	if not n.has("children"):
		return fs.write(to, user, n.content)
	if fs.lookup(to, user).is_empty() and fs.create(to, user, true).is_empty():
		return false
	for name in n.children.keys():
		if not _copy(from.path_join(name), to.path_join(name)):
			return false
	return true

func _walk(path: String, shown: String, pattern: String) -> String:
	var n := fs.lookup(path, user)
	if n.is_empty():
		return _err("find: %s: %s" % [shown, fs.error])
	var out: String = shown + "\n" if pattern == "*" or path.get_file().match(pattern) else ""
	if n.has("children"):
		if not fs.can(n, user, 4):
			_err("find: %s: Permission denied" % shown)
			return out
		for name in n.children:
			out += _walk(path.path_join(name), shown.path_join(name), pattern)
	return out

func _rwx(mode: int) -> String:
	var out := ""
	for d in [mode / 100, (mode / 10) % 10, mode % 10]:
		out += ("r" if d & 4 else "-") + ("w" if d & 2 else "-") + ("x" if d & 1 else "-")
	return out

func _mode(spec: String, old: int) -> int:
	if spec.length() == 3 and spec.is_valid_int() and spec[0] not in "+-":
		for c in spec:
			if int(c) > 7:
				return -1
		return int(spec)
	var found := RegEx.create_from_string("^([ugoa]*)([+-])([rwx]+)$").search(spec)
	if not found:
		return -1
	var who := found.get_string(1)
	if who == "" or "a" in who:
		who = "ugo"
	var bits := 0
	for c in found.get_string(3):
		bits |= {"r": 4, "w": 2, "x": 1}[c]
	var digits := [old / 100, (old / 10) % 10, old % 10]
	for i in 3:
		if "ugo"[i] in who:
			digits[i] = digits[i] | bits if found.get_string(2) == "+" else digits[i] & ~bits
	return digits[0] * 100 + digits[1] * 10 + digits[2]

func complete(line: String) -> String:
	var cut := line.rfind(" ") + 1
	var word := line.substr(cut)
	var options := []
	if cut == 0 and "/" not in word:
		for c in COMMANDS.split(" "):
			if c.begins_with(word):
				options.append(c + " ")
	else:
		var slash := word.rfind("/") + 1
		var base := word.left(slash)
		var n := fs.lookup(_abs(base.replace("~", env.HOME) if base else "."), user)
		if n.has("children") and fs.can(n, user, 4):
			for name in n.children:
				if name.begins_with(word.substr(slash)):
					options.append(base + name + ("/" if n.children[name].has("children") else " "))
	return line.left(cut) + options[0] if options.size() == 1 else line

func _login(password: String) -> String:
	var target := pending
	pending = {}
	if skills.heat >= 5:
		return _err("ssh: connection locked — investigation heat is 5/5. Sleep to cool down.")
	var users: Dictionary = net.HOSTS[target.host].users
	if password == "" or str(users.get(target.user, "")) != password:
		skills.add_heat(1)
		return _err("Permission denied, please try again.")
	fs.save()
	sessions.append([fs, user, cwd, env, host, procs])
	host = target.host
	user = target.user
	fs = net.open(host)
	env = {"HOME": "/home/" + user, "USER": user}
	cwd = env.HOME
	procs = {1: ["root", "init"], 412: ["root", "sshd"], 900: [user, "bash"]}
	return "Welcome to %s\n" % host
