extends RefCounted
## Separate Windows-inspired virtual filesystem with NTFS-style ACLs and Registry.

const SAVE := "user://win_vfs.json"

var root := {}
var registry := {}
var events := []
var error := ""
var disk := SAVE

func _init(path := SAVE) -> void:
	disk = path
	if FileAccess.file_exists(disk):
		var data = JSON.parse_string(FileAccess.get_file_as_string(disk))
		if data is Dictionary and data.has("root"):
			root = data.root
			registry = data.get("registry", {})
			events = data.get("events", [])
			return
	_seed()

func _seed() -> void:
	root = _dir("SYSTEM", ["SYSTEM", "Administrators", "Users"])
	for d in ["C:\\Users", "C:\\Users\\Trace", "C:\\Users\\Trace\\Desktop", "C:\\Users\\Trace\\Documents", "C:\\Windows", "C:\\Windows\\System32", "C:\\ProgramData", "C:\\inetpub", "C:\\inetpub\\wwwroot"]:
		create(d, "SYSTEM", true)
	write("C:\\Users\\Trace\\Desktop\\readme.txt", "Trace", "BLACKTRACE Windows VM\nTry: whoami /priv, ipconfig, netstat -ano, tasklist, reg query HKLM\\SOFTWARE\\Blacktrace, wevtutil qe Security\n")
	write("C:\\Users\\Trace\\Documents\\notes.txt", "Trace", "Target Windows host notes:\n- Check IIS config under C:\\inetpub\\wwwroot\\web.config\n- Audit scheduled services with: sc query\n")
	write("C:\\inetpub\\wwwroot\\web.config", "Administrators", "<configuration>\n  <appSettings>\n    <add key=\"ApiToken\" value=\"WIN-LAB-2026\" />\n  </appSettings>\n</configuration>\n", ["SYSTEM", "Administrators"])
	write("C:\\Windows\\System32\\drivers\\etc\\hosts", "Administrators", "127.0.0.1 localhost\n10.10.0.60 win01.lab\n", ["SYSTEM", "Administrators", "Users"])
	registry = {
		"HKLM\\SOFTWARE\\Blacktrace": {"Version": "2.0", "Edition": "Workstation", "Telemetry": "0"},
		"HKLM\\SYSTEM\\CurrentControlSet\\Services\\WinRM": {"Start": "2 (Auto)", "ImagePath": "C:\\Windows\\System32\\svchost.exe"},
		"HKLM\\SYSTEM\\CurrentControlSet\\Services\\UpdaterSvc": {"Start": "2 (Auto)", "ImagePath": "C:\\ProgramData\\updater.exe"},
	}
	events = [
		"4624 | Security | Logon Success: Trace (Interactive)",
		"4625 | Security | Logon Failure: Administrator from 198.51.100.44",
		"4688 | Security | Process Created: C:\\Windows\\System32\\cmd.exe",
		"7045 | System   | Service Installed: UpdaterSvc (C:\\ProgramData\\updater.exe)",
	]

func save() -> void:
	var file := FileAccess.open(disk, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"root": root, "registry": registry, "events": events}))

func _dir(owner: String, acl: Array) -> Dictionary:
	return {"owner": owner, "acl": acl, "children": {}}

func _file(owner: String, acl: Array, content: String) -> Dictionary:
	return {"owner": owner, "acl": acl, "content": content}

func norm_path(path: String, cwd: String) -> String:
	var p := path.replace("/", "\\").strip_edges()
	if not p.to_upper().begins_with("C:"):
		p = cwd + "\\" + p
	var parts: PackedStringArray = []
	for seg in p.split("\\", false):
		if seg.to_upper() == "C:" and parts.is_empty():
			parts.append("C:")
		elif seg == "..":
			if parts.size() > 1:
				parts.remove_at(parts.size() - 1)
		elif seg != "." and seg != "":
			parts.append(seg)
	if parts.is_empty():
		return "C:"
	return "\\".join(parts)

func _find_ci(children: Dictionary, key: String) -> String:
	var low := key.to_lower()
	for k in children:
		if k.to_lower() == low:
			return k
	return ""

func can(node: Dictionary, user: String) -> bool:
	if user == "SYSTEM" or user == "Administrators":
		return true
	var acl: Array = node.get("acl", [])
	return user in acl or "Users" in acl or node.get("owner", "") == user

func lookup(path: String, user := "Trace") -> Dictionary:
	error = ""
	var p := norm_path(path, "C:")
	var parts := p.split("\\", false)
	var cur := root
	for i in range(1, parts.size()):
		if not cur.has("children"):
			error = "The system cannot find the path specified."
			return {}
		var k := _find_ci(cur.children, parts[i])
		if k == "":
			error = "The system cannot find the file specified."
			return {}
		cur = cur.children[k]
	if not can(cur, user):
		error = "Access is denied."
		return {}
	return cur

func create(path: String, user := "Trace", is_dir := true) -> Dictionary:
	var p := norm_path(path, "C:")
	var parts := p.split("\\", false)
	var cur := root
	for i in range(1, parts.size()):
		var k := _find_ci(cur.children, parts[i])
		if k == "":
			var leaf := (i == parts.size() - 1) and not is_dir
			cur.children[parts[i]] = _file(user, [user, "SYSTEM", "Administrators"], "") if leaf else _dir(user, [user, "SYSTEM", "Administrators", "Users"])
			k = parts[i]
		cur = cur.children[k]
	return cur

func write(path: String, user: String, content: String, acl := ["SYSTEM", "Administrators", "Users"]) -> bool:
	var p := norm_path(path, "C:")
	var parent_p := p.left(p.rfind("\\"))
	var parent := lookup(parent_p if parent_p else "C:", user)
	if parent.is_empty() or not parent.has("children"):
		if error == "":
			error = "The system cannot find the path specified."
		return false
	var name := p.substr(p.rfind("\\") + 1)
	var k := _find_ci(parent.children, name)
	if k != "":
		var target: Dictionary = parent.children[k]
		if not can(target, user):
			error = "Access is denied."
			return false
		target.content = content
	else:
		parent.children[name] = _file(user, acl, content)
	return true

func remove(path: String, user: String) -> bool:
	var p := norm_path(path, "C:")
	var parent_p := p.left(p.rfind("\\"))
	var parent := lookup(parent_p if parent_p else "C:", user)
	if parent.is_empty() or not parent.has("children"):
		return false
	var name := p.substr(p.rfind("\\") + 1)
	var k := _find_ci(parent.children, name)
	if k == "":
		error = "Could Not Find " + p
		return false
	if not can(parent.children[k], user):
		error = "Access is denied."
		return false
	parent.children.erase(k)
	return true
