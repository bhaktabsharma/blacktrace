extends RefCounted
## Windows CMD & PowerShell-inspired command interpreter.

const WinVFS := preload("res://scripts/os/windows/win_vfs.gd")

var fs := WinVFS.new()
var host := "WIN-TRACE"
var user := "Trace"
var cwd := "C:\\Users\\Trace"
var history: Array[String] = []
var procs := {4: ["SYSTEM", "System"], 480: ["SYSTEM", "services.exe"], 1024: ["SYSTEM", "svchost.exe"], 2210: ["Trace", "explorer.exe"], 3104: ["Trace", "cmd.exe"]}
var services := {"WinRM": "RUNNING", "W3SVC": "RUNNING", "EventLog": "RUNNING", "UpdaterSvc": "RUNNING"}

func prompt() -> String:
	return "%s> " % cwd

func run(line: String) -> String:
	var clean := line.strip_edges()
	if clean == "":
		return ""
	history.append(clean)
	var parts := _split(clean)
	if parts.is_empty():
		return ""
	var cmd: String = parts[0].to_lower()
	var args: Array = parts.slice(1)
	var out := _exec(cmd, args)
	fs.save()
	return out

func _split(line: String) -> Array:
	var out := []
	var cur := ""
	var in_q := false
	for ch in line:
		if ch == "\"":
			in_q = not in_q
		elif ch == " " and not in_q:
			if cur != "":
				out.append(cur)
				cur = ""
		else:
			cur += ch
	if cur != "":
		out.append(cur)
	return out

func _exec(cmd: String, a: Array) -> String:
	match cmd:
		"cls":
			return "\f"
		"help":
			return "Commands: dir cd type mkdir copy move del findstr where hostname systeminfo whoami ipconfig netstat tasklist taskkill sc schtasks reg wevtutil icacls powershell cls help\n"
		"hostname":
			return host + "\n"
		"systeminfo":
			return "Host Name:                 %s\nOS Name:                   BLACKTRACE Windows Workstation\nOS Version:                10.0.22631 Build 22631\nSystem Type:               x64-based PC\n" % host
		"where":
			if a.is_empty():
				return "ERROR: Invalid syntax.\n"
			var bin: String = a[0].to_lower().trim_suffix(".exe")
			if bin in ["cmd", "powershell", "reg", "sc", "wevtutil", "icacls", "schtasks", "tasklist", "netstat", "ipconfig"]:
				return "C:\\Windows\\System32\\%s.exe\n" % bin
			return "INFO: Could not find files for the given pattern(s).\n"
		"findstr":
			if a.size() < 2:
				return "FINDSTR: Bad command line\n"
			var needle: String = a[0]
			var n := fs.lookup(fs.norm_path(a[1], cwd), user)
			if n.is_empty() or n.has("children"):
				return fs.error + "\n"
			var out := ""
			for line in str(n.content).split("\n"):
				if needle.to_lower() in line.to_lower():
					out += line + "\n"
			return out
		"schtasks":
			return "TaskName                                 Next Run Time          Status\n======================================== ====================== ===============\n\\Blacktrace\\TelemetryCheck               N/A                    Ready\n\\Blacktrace\\UpdaterTask                  03:00:00               Running (C:\\ProgramData\\updater.exe)\n"
		"whoami":
			if a and a[0].to_lower() == "/priv":
				return "USER: %s\\%s\nSeChangeNotifyPrivilege    Bypass traverse checking    Enabled\nSeShutdownPrivilege        Shut down the system        Disabled\n" % [host, user]
			return "%s\\%s\n" % [host.to_lower(), user.to_lower()]
		"cd":
			if a.is_empty():
				return cwd + "\n"
			var target := fs.norm_path(a[0], cwd)
			var n := fs.lookup(target, user)
			if n.is_empty() or not n.has("children"):
				return "The system cannot find the path specified.\n"
			cwd = target
			return ""
		"dir":
			var target := fs.norm_path(a[0], cwd) if a else cwd
			var n := fs.lookup(target, user)
			if n.is_empty():
				return fs.error + "\n"
			if not n.has("children"):
				return target + "\n"
			var out := " Directory of %s\n\n" % target
			var keys: Array = n.children.keys()
			keys.sort()
			for k in keys:
				var c: Dictionary = n.children[k]
				out += "%-8s %s\n" % ["<DIR>" if c.has("children") else str(c.get("content", "").length()), k]
			return out
		"type":
			if a.is_empty():
				return "The syntax of the command is incorrect.\n"
			var n := fs.lookup(fs.norm_path(a[0], cwd), user)
			if n.is_empty():
				return fs.error + "\n"
			if n.has("children"):
				return "Access is denied.\n"
			return n.content + ("\n" if not n.content.ends_with("\n") else "")
		"mkdir", "md":
			if a.is_empty():
				return "The syntax of the command is incorrect.\n"
			if fs.create(fs.norm_path(a[0], cwd), user, true).is_empty():
				return fs.error + "\n"
			return ""
		"copy":
			if a.size() < 2:
				return "The syntax of the command is incorrect.\n"
			var src := fs.lookup(fs.norm_path(a[0], cwd), user)
			if src.is_empty() or src.has("children"):
				return fs.error + "\n"
			if not fs.write(fs.norm_path(a[1], cwd), user, src.content):
				return fs.error + "\n"
			return "        1 file(s) copied.\n"
		"move":
			if a.size() < 2:
				return "The syntax of the command is incorrect.\n"
			var sp := fs.norm_path(a[0], cwd)
			var src := fs.lookup(sp, user)
			if src.is_empty() or src.has("children"):
				return fs.error + "\n"
			if not fs.write(fs.norm_path(a[1], cwd), user, src.content):
				return fs.error + "\n"
			fs.remove(sp, user)
			return "        1 file(s) moved.\n"
		"del", "erase":
			if a.is_empty():
				return "The syntax of the command is incorrect.\n"
			if not fs.remove(fs.norm_path(a[0], cwd), user):
				return fs.error + "\n"
			return ""
		"ipconfig":
			return "Windows IP Configuration\n\nEthernet adapter Ethernet0:\n   IPv4 Address. . . . . . . . . . . : 10.10.0.60\n   Subnet Mask . . . . . . . . . . . : 255.255.255.0\n   Default Gateway . . . . . . . . . : 10.10.0.1\n"
		"netstat":
			return "Active Connections\n\n  Proto  Local Address          Foreign Address        State           PID\n  TCP    0.0.0.0:80             0.0.0.0:0              LISTENING       480\n  TCP    0.0.0.0:5985           0.0.0.0:0              LISTENING       1024\n  TCP    10.10.0.60:49152       10.10.0.20:22          ESTABLISHED     3104\n"
		"tasklist":
			var out := "Image Name                     PID Session Name\n========================= ======== ================\n"
			for pid in procs:
				out += "%-25s %8d %s\n" % [procs[pid][1], pid, procs[pid][0]]
			return out
		"taskkill":
			var idx := a.find("/PID")
			if idx == -1:
				idx = a.find("/pid")
			if idx == -1 or idx + 1 >= a.size():
				return "ERROR: Invalid syntax. Use: taskkill /PID <pid>\n"
			var pid := int(a[idx + 1])
			if not procs.has(pid):
				return "ERROR: The process \"%d\" not found.\n" % pid
			if pid <= 1024 and user != "Administrators":
				return "ERROR: Access is denied.\n"
			procs.erase(pid)
			return "SUCCESS: The process with PID %d has been terminated.\n" % pid
		"sc":
			if a.is_empty() or a[0].to_lower() == "query":
				var out := ""
				for s in services:
					out += "SERVICE_NAME: %-14s STATE: %s\n" % [s, services[s]]
				return out
			return "sc: use 'sc query'\n"
		"reg":
			if a.size() >= 2 and a[0].to_lower() == "query":
				var key: String = a[1]
				if ("\\sam" in key.to_lower() or "\\security" in key.to_lower()) and user != "SYSTEM" and user != "Administrators":
					return "ERROR: Access is denied.\n"
				for rk in fs.registry:
					if str(rk).to_lower() == key.to_lower():
						var out: String = str(rk) + "\n"
						for val in fs.registry[rk]:
							out += "    %-14s REG_SZ    %s\n" % [val, fs.registry[rk][val]]
						return out
				return "ERROR: The system was unable to find the specified registry key.\n"
			return "usage: reg query <KeyPath>\n"
		"wevtutil":
			if a.size() >= 2 and a[0].to_lower() == "qe":
				var log_name: String = a[1].to_lower()
				var out := ""
				for ev in fs.events:
					if log_name in ev.to_lower() or log_name == "all":
						out += ev + "\n"
				return out if out else "No matching events.\n"
			return "usage: wevtutil qe Security|System\n"
		"icacls":
			if a.is_empty():
				return "usage: icacls <path>\n"
			var n := fs.lookup(fs.norm_path(a[0], cwd), user)
			if n.is_empty():
				return fs.error + "\n"
			return "%s  %s\n" % [a[0], fs.format_acl(n)]
		"powershell":
			return _ps(a)
		_:
			return "'%s' is not recognized as an internal or external command.\n" % cmd

func _ps(a: Array) -> String:
	if a.is_empty():
		return "Windows PowerShell\nTry: powershell Get-Process | Get-Service | Get-NetTCPConnection | Get-Content <path>\n"
	var cmdlet: String = a[0].to_lower()
	match cmdlet:
		"get-process":
			return _exec("tasklist", [])
		"get-service":
			return _exec("sc", ["query"])
		"get-nettcpconnection":
			return _exec("netstat", ["-ano"])
		"get-netipaddress":
			return _exec("ipconfig", [])
		"get-computerinfo":
			return _exec("systeminfo", [])
		"get-childitem":
			return _exec("dir", a.slice(1))
		"get-content":
			return _exec("type", a.slice(1))
		"get-eventlog", "get-winevent":
			return _exec("wevtutil", ["qe", "all"])
		"get-scheduledtask":
			return _exec("schtasks", [])
		"get-itemproperty":
			return _exec("reg", ["query"] + a.slice(1))
	return "powershell: unknown cmdlet '%s'\n" % a[0]
