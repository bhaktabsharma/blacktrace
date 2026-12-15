extends RefCounted
## Isolated, fictional network. Nothing here touches a real socket.

const VFS := preload("res://scripts/os/vfs.gd")
const Web := preload("res://scripts/os/web.gd")
const PROGRESS := "user://progress.json"
const FLAGS := {
	"FLAG{exposed_backup}": "Foothold: get a shell on web01",
	"FLAG{writable_sudo_script}": "Become root on web01",
	"FLAG{pivot_through_web01}": "Reach the isolated database server",
	"FLAG{sql_injection}": "shop01: log in as admin without the password",
	"FLAG{broken_access_control}": "shop01: read another customer's invoice",
	"FLAG{reflected_xss}": "shop01: make the search page run your script",
	"FLAG{path_traversal}": "shop01: download a file you should not",
	"FLAG{blackmoor_freight_rce}": "freight01: exploit proftpd and crack admin hash",
	"FLAG{syndicate_ledger}": "vault01: pivot to the Blackmoor syndicate ledger"}
const HASHES := {
	"9f86d081884c7d659a2feaa0c55ad015": "cargo-root-26",
	"5e884898da28047151d0e56f8dc62927": "password",
}
const EXPLOITS := {
	"proftpd": "ProFTPD 1.3.5 mod_copy (port 21) -> use: exploit <host> 21",
	"nginx": "nginx 1.22 -> check /robots.txt or /backup/ via curl",
	"iis": "IIS 10.0 -> check /status.txt and Win11 VM Event Viewer",
}
const HOSTS := {
	"blacktrace": {"ips": ["10.10.0.5"], "ports": {}, "users": {}, "sudo": {}},
	"gateway": {"ips": ["10.10.0.1"], "ports": {53: "dns dnsmasq 2.89"}, "users": {}, "sudo": {}},
	"web01": {"ips": ["10.10.0.20", "10.20.0.2"],
		"ports": {22: "ssh OpenSSH 9.2", 80: "http nginx 1.22"},
		"info": {80: "Server: nginx/1.22\nPaths seen: /  /robots.txt\nTry: curl web01/robots.txt"},
		"pages": {
			"/": "Northbridge Bakery - orders portal\n",
			"/robots.txt": "User-agent: *\nDisallow: /backup/\n",
			"/backup/": "Index of /backup/\napp.conf.bak\n",
			"/backup/app.conf.bak": "# temporary copy, delete later\nssh_user=deploy\nssh_pass=Spring2026!\n"},
		"users": {"deploy": "Spring2026!"},
		"sudo": {"deploy": "sh /opt/backup.sh"},
		"files": {
			"/home/deploy/flag.txt": ["FLAG{exposed_backup}\nHint: sudo -l\n", "deploy", "deploy", 640],
			"/var/log/access.log": ["10.10.0.5 GET / 200\n203.0.113.50 POST /login 401\n198.51.100.23 POST /login 401\n198.51.100.23 POST /login 401\n198.51.100.23 POST /login 401\n10.10.0.5 GET /robots.txt 200\n198.51.100.23 POST /login 401\n203.0.113.50 GET / 200\n198.51.100.23 GET /robots.txt 200\n198.51.100.23 GET /backup/app.conf.bak 200\n", "root", "deploy", 640],
			"/opt/backup.sh": ["#!/bin/sh\necho backup complete\n", "root", "deploy", 664],
			"/root/flag.txt": ["FLAG{writable_sudo_script}\n", "root", "root", 600],
			"/root/db.note": ["db01 (10.20.0.10) login: dbadmin / n0rth-bridge\n", "root", "root", 600]}},
	"db01": {"ips": ["10.20.0.10"], "ports": {22: "ssh OpenSSH 9.2", 5432: "postgresql 15"},
		"users": {"dbadmin": "n0rth-bridge"}, "sudo": {},
		"files": {"/home/dbadmin/flag.txt": ["FLAG{pivot_through_web01}\n", "dbadmin", "dbadmin", 600],
			"/var/log/db.log": ["app_web SELECT orders from 10.20.0.2\nbackup DUMP orders from 10.20.0.10\nsvc_report SELECT * FROM customers from 10.20.0.2\napp_web INSERT orders from 10.20.0.2\n", "root", "dbadmin", 640]}},
	"shop01": {"ips": ["10.10.0.50"], "ports": {80: "http shop (training app)"}, "users": {}, "sudo": {}, "files": {}, "app": true},
	"mail01": {"ips": ["10.10.0.40"], "ports": {22: "ssh OpenSSH 9.2", 25: "smtp postfix 3.7"},
		"users": {"audit": "Audit-2026"}, "sudo": {},
		"files": {"/home/audit/brief.txt": ["Check permissions under /etc/mail\n", "audit", "audit", 644],
			"/etc/mail/main.conf": ["domain=ironvale.lab\n", "root", "root", 644],
			"/etc/mail/relay.conf": ["relay_host=smtp.ironvale.lab\n", "root", "root", 666]}},
	"win01": {"ips": ["10.10.0.60"], "ports": {80: "http IIS 10.0", 5985: "winrm PowerShell"},
		"info": {80: "Microsoft-IIS/10.0\nPaths: /  /status.txt", 5985: "WinRM endpoint (manage via Win11 VM)"},
		"pages": {"/": "Ironvale Windows Portal (IIS 10.0)\n", "/status.txt": "Host: WIN-TRACE\nToken: WIN-LAB-2026\n"},
		"users": {}, "sudo": {}, "files": {}},
	"gw-blackmoor": {"ips": ["10.10.0.254", "10.40.0.1"], "ports": {22: "ssh OpenSSH 9.2", 53: "dns bind9"},
		"users": {"netops": "bm-router-26"}, "sudo": {},
		"files": {"/home/netops/routes.txt": ["10.40.0.25 freight01.lab\n10.40.0.99 vault01.lab\n", "netops", "netops", 640]}},
	"freight01": {"ips": ["10.40.0.25"], "ports": {21: "ftp proftpd 1.3.5", 22: "ssh OpenSSH 9.2"},
		"info": {21: "ProFTPD 1.3.5 Server (vulnerable to mod_copy)"},
		"users": {"freight": "cargo-root-26"}, "sudo": {},
		"files": {
			"/etc/shadow": ["root:!:20000::::::\nfreight:9f86d081884c7d659a2feaa0c55ad015:20000::::::\n", "root", "root", 644],
			"/home/freight/flag.txt": ["FLAG{blackmoor_freight_rce}\nNext: vault01 (10.40.0.99) user: vault / v4ult-syndicate\n", "freight", "freight", 640],
			"/home/freight/manifest.txt": ["Routing stolen ledger backups -> 10.40.0.99\n", "freight", "freight", 644]}},
	"vault01": {"ips": ["10.40.0.99"], "ports": {22: "ssh OpenSSH 9.2", 5432: "postgresql 15"},
		"users": {"vault": "v4ult-syndicate"}, "sudo": {},
		"files": {"/home/vault/ledger.db": ["FLAG{syndicate_ledger}\nAccounts: Northbridge Bakery, Ironvale Capital\n", "vault", "vault", 600]}}}

var found := {}
var solved := []

func _init() -> void:
	if FileAccess.file_exists(PROGRESS):
		var data = JSON.parse_string(FileAccess.get_file_as_string(PROGRESS))
		if data is Dictionary:
			found = data.get("found", {})
			solved = data.get("solved", [])

func _save() -> void:
	var file := FileAccess.open(PROGRESS, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"found": found, "solved": solved}))

func open(host: String):
	return VFS.new("user://host_%s_v6.json" % host, HOSTS[host].files)

func _net(ip: String) -> String:
	return ip.left(ip.rfind("."))

func _linked(from: String, ip: String) -> bool:
	return HOSTS[from].ips.any(func(mine): return _net(mine) == _net(ip))

func find(from: String, target: String) -> String:
	if target == "localhost":
		return from
	for name in HOSTS:
		var ips: Array = HOSTS[name].ips
		if target == name or target == name + ".lab" or target in ips:
			for ip in ips:
				if (not target.is_valid_ip_address() or ip == target) and _linked(from, ip):
					return name
	return ""

func run(shell, cmd: String, a: Array) -> String:
	var arg: String = a[0] if a else ""
	var out := ""
	match cmd:
		"ip":
			var ips: Array = HOSTS[shell.host].ips
			for i in ips.size():
				out += "eth%d: inet %s/24\n" % [i, ips[i]]
		"nslookup":
			var target: String = arg.trim_suffix(".lab")
			if not HOSTS.has(target):
				return shell._err("nslookup: can't find " + arg)
			return "Server:  10.10.0.1\nName:    %s.lab\nAddress: %s\n" % [target, ", ".join(PackedStringArray(HOSTS[target].ips))]
		"whois":
			if arg == "":
				return shell._err("usage: whois <ip|host>")
			var target: String = arg.trim_suffix(".lab")
			if target == "198.51.100.23" or target == "gw-blackmoor" or target == "freight01":
				return "OrgName: Blackmoor Freight & Logistics\nCity:    Blackmoor\nNetRange: 10.40.0.0 - 10.40.0.255\nGateway: 10.10.0.254 (gw-blackmoor.lab | netops / bm-router-26)\n"
			if HOSTS.has(target):
				return "OrgName: %s.lab\nAddress: %s\nStatus:  Active (Authorised Lab)\n" % [target, ", ".join(PackedStringArray(HOSTS[target].ips))]
			return shell._err("whois: no record for " + arg)
		"traceroute":
			if arg == "":
				return shell._err("usage: traceroute <host>")
			var t_host := find(shell.host, arg)
			if t_host == "":
				return "1  10.10.0.1 (gateway)  0.4 ms\n2  10.10.0.254 (gw-blackmoor)  1.2 ms\n3  * * * Request timed out (use ssh pivot)\n"
			return "1  10.10.0.1 (gateway)  0.4 ms\n2  %s (%s)  0.9 ms\n" % [HOSTS[t_host].ips[0], t_host]
		"searchsploit":
			var q := arg.to_lower()
			var res := ""
			for k in EXPLOITS:
				if q == "" or q in k:
					res += "[exploit] %s: %s\n" % [k, EXPLOITS[k]]
			return res if res else "No exploits found.\n"
		"decipher":
			if arg == "":
				return shell._err("usage: decipher <hash>")
			if HASHES.has(arg):
				shell.skills.gain("forensics", 15)
				return "Password cracked: %s\n" % HASHES[arg]
			return shell._err("decipher: hash not in dictionary")
		"exploit":
			if a.size() < 2:
				return shell._err("usage: exploit <host> <port>")
			var h := find(shell.host, a[0])
			var port := int(a[1])
			if h == "":
				return shell._err("exploit: host unreachable")
			if h == "freight01" and port == 21:
				shell.skills.gain("networking", 20)
				return "[+] ProFTPD 1.3.5 mod_copy succeeded!\n[+] Leaked /etc/shadow hash for freight: 9f86d081884c7d659a2feaa0c55ad015\n[+] Crack with: decipher 9f86d081884c7d659a2feaa0c55ad015\n"
			return shell._err("exploit: target service not vulnerable on port %d" % port)
		"netmap":
			out = "=== GREY HACK TOPOLOGY MAP ===\n"
			out += "[10.10.0.0/24 Northbridge] -> blacktrace, gateway, web01, shop01, mail01, win01, gw-blackmoor\n"
			out += "[10.20.0.0/24 Westhaven]   -> web01 (pivot) -> db01\n"
			out += "[10.40.0.0/24 Blackmoor]   -> gw-blackmoor (pivot) -> freight01 -> vault01\n\nDiscovered:\n"
			for name in found:
				var ports: Array = found[name].map(func(p): return int(p))
				out += "  %-12s %s  ports: %s\n" % [name, ", ".join(PackedStringArray(HOSTS[name].ips)), ports if ports else "not scanned"]
		"challenges":
			for flag in FLAGS:
				out += "[%s] %s\n" % ["x" if flag in solved else " ", FLAGS[flag]]
			out += "Start: ip, then scan 10.10.0.0/24. Finish each with: submit 'FLAG{...}'\n"
		"submit":
			if not FLAGS.has(arg):
				return shell._err("submit: wrong flag")
			if arg not in solved:
				solved.append(arg)
				shell.skills.gain("web" if "sql" in arg or "xss" in arg or "access" in arg or "traversal" in arg else "networking", 25)
			out = "Correct: %s\n" % FLAGS[arg]
		"scan" when arg.ends_with("/24"):
			var base := arg.trim_suffix("/24")
			if not _linked(shell.host, base):
				return shell._err("scan: network unreachable")
			for name in HOSTS:
				for ip in HOSTS[name].ips:
					if _net(ip) == _net(base):
						out += "%s  %s.lab  up\n" % [ip, name]
						found[name] = found.get(name, [])
		"scan", "nmap", "ping", "enum", "curl":
			var url := arg.trim_prefix("http://")
			var target := url.get_slice("/", 0) if cmd == "curl" else arg
			if cmd == "curl" and target in ["search.lab", "bakery.lab", "ironvale.lab", "secforum.lab"]:
				return Web.site(target, url.substr(target.length()))
			var name := find(shell.host, target)
			if name == "":
				return shell._err("%s: %s: Network is unreachable or unknown host" % [cmd, target])
			var info: Dictionary = HOSTS[name]
			if cmd == "ping":
				for i in 3:
					out += "64 bytes from %s: icmp_seq=%d time=0.%d ms\n" % [name, i + 1, 4 + i]
			elif cmd == "scan" or cmd == "nmap":
				if cmd == "nmap":
					out += "Nmap scan report for %s (%s)\n" % [name, ", ".join(PackedStringArray(info.ips))]
				for port in info.ports:
					out += "%d/tcp open  %s\n" % [port, info.ports[port]]
				found[name] = info.ports.keys()
			elif cmd == "enum":
				var port := int(a[1]) if a.size() > 1 else 0
				if not info.ports.has(port):
					return shell._err("usage: enum host open-port")
				out = info.ports[port] + "\n" + info.get("info", {}).get(port, "No further detail") + "\n"
			else:
				if not info.ports.has(80):
					return shell._err("curl: connection refused")
				var path := url.substr(target.length())
				if target in ["search.lab", "bakery.lab", "ironvale.lab", "secforum.lab"]:
					out = Web.site(target, path)
				else:
					out = Web.page(path) if info.has("app") else info.pages.get(path if path else "/", "404 Not Found\n")
	_save()
	return out
