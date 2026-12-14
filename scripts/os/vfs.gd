extends RefCounted
## In-memory virtual filesystem with Unix-style permissions. Never touches host files except its own save.

const SAVE := "user://vfs.json"
const GROUPS := {"root": ["root"], "trace": ["trace", "adm"]}

var root: Dictionary
var error := ""

var disk: String

func _init(path := SAVE, files := {}) -> void:
	disk = path
	if FileAccess.file_exists(disk):
		var data = JSON.parse_string(FileAccess.get_file_as_string(disk))
		if data is Dictionary and data.has("children"):
			root = data
			return
	if files:
		_seed_remote(files)
	else:
		_seed()

func _seed() -> void:
	root = make("root", 755, true)
	for d in ["/etc", "/var", "/var/log", "/tmp", "/home", "/home/trace", "/root"]:
		create(d, "root", true)
	lookup("/tmp", "root").mode = 777
	lookup("/root", "root").mode = 700
	_own("/home/trace", "trace", "trace", 750)
	write("/etc/passwd", "root", "root:x:0:0::/root:/bin/bash\ntrace:x:1000:1000::/home/trace:/bin/bash\n")
	write("/etc/shadow", "root", "root:!:20000::::::\ntrace:!:20000::::::\n")
	_own("/etc/shadow", "root", "root", 600)
	write("/var/log/auth.log", "root", "Dec 13 02:11 sshd: Failed password for root from 203.0.113.7\nDec 13 02:12 sshd: Failed password for trace from 203.0.113.7\nDec 13 02:14 sshd: Accepted password for trace from 203.0.113.7\n")
	_own("/var/log/auth.log", "root", "adm", 640)
	write("/home/trace/notes.txt", "root", "Practice:\n1. grep Failed /var/log/auth.log\n2. cat /etc/shadow   (then try: sudo cat /etc/shadow)\n3. chmod +x hello.sh; ./hello.sh\n")
	_own("/home/trace/notes.txt", "trace", "trace", 644)
	write("/home/trace/hello.sh", "root", "#!/bin/sh\necho Hello from $USER\n")
	_own("/home/trace/hello.sh", "trace", "trace", 644)

func _own(path: String, owner: String, group: String, mode: int) -> void:
	var n := lookup(path, "root")
	n.owner = owner
	n.group = group
	n.mode = mode

func save() -> void:
	var file := FileAccess.open(disk, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(root))

func make(owner: String, mode: int, dir: bool) -> Dictionary:
	var n := {"owner": owner, "group": owner, "mode": mode}
	if dir:
		n["children"] = {}
	else:
		n["content"] = ""
	return n

func can(n: Dictionary, user: String, bit: int) -> bool:
	if user == "root":
		return true
	var mode := int(n.mode)
	var digit := mode % 10
	if n.owner == user:
		digit = mode / 100
	elif n.group in groups_of(user):
		digit = (mode / 10) % 10
	return (digit & bit) != 0

func abs_path(path: String, cwd: String) -> String:
	var full := path if path.begins_with("/") else cwd + "/" + path
	var out: PackedStringArray = []
	for part in full.split("/", false):
		if part == "..":
			if not out.is_empty():
				out.remove_at(out.size() - 1)
		elif part != ".":
			out.append(part)
	return "/" + "/".join(out)

func lookup(path: String, user: String) -> Dictionary:
	var current := root
	for part in path.split("/", false):
		if not current.has("children"):
			error = "Not a directory"
			return {}
		if not can(current, user, 1):
			error = "Permission denied"
			return {}
		if not current.children.has(part):
			error = "No such file or directory"
			return {}
		current = current.children[part]
	return current

func _parent_for_change(path: String, user: String) -> Dictionary:
	var parent := lookup(path.get_base_dir(), user)
	if parent.is_empty():
		return {}
	if not parent.has("children"):
		error = "Not a directory"
		return {}
	if not (can(parent, user, 2) and can(parent, user, 1)):
		error = "Permission denied"
		return {}
	return parent

func create(path: String, user: String, dir: bool) -> Dictionary:
	if not lookup(path, user).is_empty():
		error = "File exists"
		return {}
	var parent := _parent_for_change(path, user)
	if parent.is_empty():
		return {}
	var n := make(user, 755 if dir else 644, dir)
	parent.children[path.get_file()] = n
	return n

func write(path: String, user: String, text: String, append := false) -> bool:
	var n := lookup(path, user)
	if n.is_empty():
		if error != "No such file or directory":
			return false
		n = create(path, user, false)
		if n.is_empty():
			return false
	elif n.has("children"):
		error = "Is a directory"
		return false
	elif not can(n, user, 2):
		error = "Permission denied"
		return false
	n.content = n.content + text if append else text
	return true

func remove(path: String, user: String) -> bool:
	if path == "/":
		error = "Operation not permitted"
		return false
	var parent := _parent_for_change(path, user)
	if parent.is_empty():
		return false
	parent.children.erase(path.get_file())
	return true

func move(from: String, to: String, user: String) -> bool:
	var n := lookup(from, user)
	var old_parent := _parent_for_change(from, user)
	var new_parent := _parent_for_change(to, user)
	if n.is_empty() or old_parent.is_empty() or new_parent.is_empty():
		return false
	old_parent.children.erase(from.get_file())
	new_parent.children[to.get_file()] = n
	return true

func groups_of(user: String) -> Array:
	return GROUPS.get(user, [user])

func _seed_remote(files: Dictionary) -> void:
	root = make("root", 755, true)
	for d in ["/etc", "/var", "/var/log", "/tmp", "/home", "/opt", "/root"]:
		create(d, "root", true)
	lookup("/tmp", "root").mode = 777
	lookup("/root", "root").mode = 700
	for path in files:
		var f: Array = files[path]
		var parent := ""
		for part in path.get_base_dir().split("/", false):
			parent += "/" + part
			create(parent, "root", true)
		if path.begins_with("/home/"):
			var home: String = "/".join(path.split("/").slice(0, 3))
			_own(home, f[1], f[2], 750)
		write(path, "root", f[0])
		_own(path, f[1], f[2], f[3])

## Case files are seeded once, so old saves get them too. Evidence is root-owned (read-only for trace).
func add_cases() -> void:
	if not lookup("/home/trace/cases", "root").is_empty():
		return
	create("/home/trace/cases", "root", true)
	write("/home/trace/cases/usb.img", "root", "readme.txt|live|2026-11-02 09:14|Holiday photos\nplan.txt|deleted|2026-11-03 23:41|Copy customers.csv and send it to drop.example.net on Friday.\ncustomers.csv|deleted|2026-11-03 23:52|id,name (fictional rows)\n")
	write("/home/trace/cases/invoice.pdf.sh", "root", "#!/bin/sh\n# SIMULATED SAMPLE - harmless game text\nPERSIST=/etc/cron.d/updater\nTARGET=ssh keys\nC2=%s\n" % Marshalls.utf8_to_base64("update.bad.example"))
	create("/tmp/.cache", "trace", true)
	write("/tmp/.cache/run.sh", "trace", "#!/bin/sh\n# simulated miner\n")
