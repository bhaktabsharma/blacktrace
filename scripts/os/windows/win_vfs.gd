extends RefCounted
## Separate Windows-inspired virtual filesystem with NTFS-style ACLs (R/W/X) and Registry.

const SAVE := "user://win_vfs.json"
const SYS_ACL := {"SYSTEM": "RWX", "Administrators": "RWX", "Users": "R"}
const ADMIN_ACL := {"SYSTEM": "RWX", "Administrators": "RWX"}
const TRACE_ACL := {"SYSTEM": "RWX", "Administrators": "RWX", "Trace": "RWX"}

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
	root = _dir("SYSTEM", SYS_ACL.duplicate())
	for d in [
		"C:\\Users", "C:\\Windows", "C:\\Windows\\System32",
		"C:\\Windows\\System32\\drivers", "C:\\Windows\\System32\\drivers\\etc",
		"C:\\ProgramData", "C:\\ProgramData\\HarborControl", "C:\\inetpub", "C:\\inetpub\\wwwroot"
	]:
		_seed_dir(d, "SYSTEM", SYS_ACL.duplicate())
	for d in ["C:\\Users\\Trace", "C:\\Users\\Trace\\Desktop", "C:\\Users\\Trace\\Documents"]:
		_seed_dir(d, "Trace", TRACE_ACL.duplicate())

	write("C:\\Users\\Trace\\Desktop\\readme.txt", "Trace", "BLACKTRACE Windows VM\nTry: whoami /priv, ipconfig, netstat -ano, tasklist, reg query HKLM\\SOFTWARE\\Blacktrace, wevtutil qe Security\n")
	write("C:\\Users\\Trace\\Documents\\notes.txt", "Trace", "Target Windows host notes:\n- Check IIS config under C:\\inetpub\\wwwroot\\web.config\n- Audit scheduled services with: sc query\n- Harbor SCADA config: C:\\ProgramData\\HarborControl\\lockdown.cfg\n")
	write("C:\\ProgramData\\HarborControl\\lockdown.cfg", "SYSTEM", "SCADA_HOST=scada-win02\nLOCKDOWN_TOKEN=HARBOR-LOCK-26\nFAILSAFE_MODE=MANUAL\n", SYS_ACL.duplicate())
	write("C:\\inetpub\\wwwroot\\web.config", "Administrators", "<configuration>\n  <appSettings>\n    <add key=\"ApiToken\" value=\"WIN-LAB-2026\" />\n  </appSettings>\n</configuration>\n", ADMIN_ACL.duplicate())
	write("C:\\Windows\\System32\\drivers\\etc\\hosts", "Administrators", "127.0.0.1 localhost\n10.10.0.60 win01.lab\n10.50.0.99 c2-hydra.lab\n", SYS_ACL.duplicate())
	registry = {
		"HKLM\\SOFTWARE\\Blacktrace": {"Version": "4.0", "Edition": "Workstation", "Telemetry": "0"},
		"HKLM\\SYSTEM\\CurrentControlSet\\Services\\WinRM": {"Start": "2 (Auto)", "ImagePath": "C:\\Windows\\System32\\svchost.exe"},
		"HKLM\\SYSTEM\\CurrentControlSet\\Services\\UpdaterSvc": {"Start": "2 (Auto)", "ImagePath": "C:\\ProgramData\\updater.exe"},
		"HKLM\\SAM\\Domains\\Account": {"AdminOnly": "Restricted"},
	}
	events = [
		"4624 | Security | Logon Success: Trace (Interactive)",
		"4625 | Security | Logon Failure: Administrator from 198.51.100.44",
		"4688 | Security | Process Created: C:\\Windows\\System32\\cmd.exe",
		"7045 | System   | Service Installed: UpdaterSvc (C:\\ProgramData\\updater.exe)",
		"8001 | System   | HarborControl SCADA override alert from 10.50.0.99 (c2-hydra)",
	]

func _seed_dir(path: String, owner: String, acl: Dictionary) -> void:
	var p := norm_path(path, "C:")
	var parts := p.split("\\", false)
	var cur := root
	for i in range(1, parts.size()):
		var k := _find_ci(cur.children, parts[i])
		if k == "":
			cur.children[parts[i]] = _dir(owner, acl.duplicate())
			k = parts[i]
		cur = cur.children[k]

func save() -> void:
	var file := FileAccess.open(disk, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"root": root, "registry": registry, "events": events}))

func _dir(owner: String, acl: Dictionary) -> Dictionary:
	return {"owner": owner, "acl": acl, "children": {}}

func _file(owner: String, acl: Dictionary, content: String) -> Dictionary:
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
		if str(k).to_lower() == low:
			return str(k)
	return ""

func can(node: Dictionary, user: String, need := "R") -> bool:
	if user == "SYSTEM" or user == "Administrators":
		return true
	var raw_acl = node.get("acl", {})
	if raw_acl is Array:
		if need == "W":
			return node.get("owner", "") == user
		return user in raw_acl or "Users" in raw_acl or node.get("owner", "") == user
	if raw_acl is Dictionary:
		var u_perm: String = str(raw_acl.get(user, ""))
		var g_perm: String = str(raw_acl.get("Users", ""))
		return need in u_perm or need in g_perm
	return false

func lookup(path: String, user := "Trace", need := "R") -> Dictionary:
	error = ""
	var p := norm_path(path, "C:")
	var parts := p.split("\\", false)
	var cur := root
	for i in range(1, parts.size()):
		if not can(cur, user, "R"):
			error = "Access is denied."
			return {}
		if not cur.has("children"):
			error = "The system cannot find the path specified."
			return {}
		var k := _find_ci(cur.children, parts[i])
		if k == "":
			error = "The system cannot find the file specified."
			return {}
		cur = cur.children[k]
	if not can(cur, user, need):
		error = "Access is denied."
		return {}
	return cur

func create(path: String, user := "Trace", is_dir := true) -> Dictionary:
	error = ""
	var p := norm_path(path, "C:")
	if p == "C:":
		return root
	var parent_p := p.left(p.rfind("\\"))
	var parent := lookup(parent_p if parent_p else "C:", user, "W")
	if parent.is_empty():
		return {}
	if not parent.has("children"):
		error = "The system cannot find the path specified."
		return {}
	var name := p.substr(p.rfind("\\") + 1)
	var existing := _find_ci(parent.children, name)
	if existing != "":
		return parent.children[existing]
	var inherited_acl: Dictionary = parent.get("acl", TRACE_ACL).duplicate(true)
	if not inherited_acl.has(user) and user != "SYSTEM" and user != "Administrators":
		inherited_acl[user] = "RWX"
	var node: Dictionary = _file(user, inherited_acl, "") if not is_dir else _dir(user, inherited_acl)
	parent.children[name] = node
	return node

func write(path: String, user: String, content: String, acl_override := {}) -> bool:
	error = ""
	var p := norm_path(path, "C:")
	var parent_p := p.left(p.rfind("\\"))
	var parent := lookup(parent_p if parent_p else "C:", user, "W")
	if parent.is_empty() or not parent.has("children"):
		if error == "":
			error = "The system cannot find the path specified."
		return false
	var name := p.substr(p.rfind("\\") + 1)
	var k := _find_ci(parent.children, name)
	if k != "":
		var target: Dictionary = parent.children[k]
		if target.has("children"):
			error = "Access is denied."
			return false
		if not can(target, user, "W"):
			error = "Access is denied."
			return false
		target.content = content
	else:
		var acl: Dictionary = acl_override if not acl_override.is_empty() else parent.get("acl", TRACE_ACL).duplicate(true)
		parent.children[name] = _file(user, acl, content)
	return true

func remove(path: String, user: String) -> bool:
	error = ""
	var p := norm_path(path, "C:")
	if p == "C:":
		error = "Access is denied."
		return false
	var parent_p := p.left(p.rfind("\\"))
	var parent := lookup(parent_p if parent_p else "C:", user, "W")
	if parent.is_empty() or not parent.has("children"):
		return false
	var name := p.substr(p.rfind("\\") + 1)
	var k := _find_ci(parent.children, name)
	if k == "":
		error = "Could Not Find " + p
		return false
	var target: Dictionary = parent.children[k]
	if not can(target, user, "W"):
		error = "Access is denied."
		return false
	parent.children.erase(k)
	return true

func format_acl(node: Dictionary) -> String:
	var raw_acl = node.get("acl", {})
	if raw_acl is Dictionary:
		var parts: PackedStringArray = []
		for k in raw_acl:
			parts.append("%s:(%s)" % [k, raw_acl[k]])
		return " ".join(parts)
	return str(raw_acl)
