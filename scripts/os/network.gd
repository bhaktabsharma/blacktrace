extends RefCounted
## Isolated, fictional network spanning 5 subnets. Nothing here touches a real socket.

const VFS := preload("res://scripts/os/vfs.gd")
const VulnDB := preload("res://scripts/network/vuln_db.gd")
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
	"FLAG{syndicate_ledger}": "vault01: pivot to the Blackmoor syndicate ledger",
	"FLAG{iron_rail_saved}": "dispatch01: exploit OpenPLC & abort BT-409 rail hijack",
	"FLAG{bgp_hijack_stopped}": "bgp-edge01: neutralize Spectre_9 AS66609 BGP hijack",
	"FLAG{courier_gps_restored}": "sdr-tower02: shut down Blackmoor GPS spoofer",
	"FLAG{hydra_c2_owned}": "c2-hydra: breach joint Nullgate/Spectre_9 C2 server"}
const HASHES := {
	"9f86d081884c7d659a2feaa0c55ad015": "cargo-root-26",
	"5e884898da28047151d0e56f8dc62927": "password",
	"e10adc3949ba59abbe56e057f20f883e": "rail-plc-26",
}
const EXPLOITS := {
	"proftpd": "ProFTPD 1.3.5 mod_copy (port 21) -> use: exploit <host> 21",
	"nginx": "nginx 1.22 -> check /robots.txt or /backup/ via curl",
	"iis": "IIS 10.0 -> check /status.txt and Win11 VM Event Viewer",
	"openplc": "OpenPLC 3.1 Modbus (port 502) -> use: exploit dispatch01 502",
	"quagga": "Quagga 1.2.4 BGP (port 179) -> use: exploit bgp-edge01 179",
	"bladerf": "BladeRF-API 2.0 SDR (port 9001) -> use: exploit sdr-tower02 9001",
	"hydrac2": "HydraC2 2.4 (port 443) -> use: exploit c2-hydra 443",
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
		"files": {"/home/netops/routes.txt": ["10.40.0.25 freight01.lab\n10.40.0.77 sdr-tower02.lab\n10.40.0.99 vault01.lab\n", "netops", "netops", 640]}},
	"freight01": {"ips": ["10.40.0.25"], "ports": {21: "ftp proftpd 1.3.5", 22: "ssh OpenSSH 9.2"},
		"info": {21: "ProFTPD 1.3.5 Server (vulnerable to mod_copy)"},
		"users": {"freight": "cargo-root-26"}, "sudo": {},
		"files": {
			"/etc/shadow": ["root:!:20000::::::\nfreight:9f86d081884c7d659a2feaa0c55ad015:20000::::::\n", "root", "root", 644],
			"/home/freight/flag.txt": ["FLAG{blackmoor_freight_rce}\nNext: vault01 (10.40.0.99) user: vault / v4ult-syndicate\n", "freight", "freight", 640],
			"/home/freight/manifest.txt": ["Routing stolen ledger backups -> 10.40.0.99\n", "freight", "freight", 644]}},
	"vault01": {"ips": ["10.40.0.99"], "ports": {22: "ssh OpenSSH 9.2", 5432: "postgresql 15"},
		"users": {"vault": "v4ult-syndicate"}, "sudo": {},
		"files": {"/home/vault/ledger.db": ["FLAG{syndicate_ledger}\nAccounts: Northbridge Bakery, Ironvale Capital\n", "vault", "vault", 600]}},
	"relay-nb01": {"ips": ["10.10.0.75", "10.50.0.12"], "ports": {22: "ssh OpenSSH 9.2", 8080: "http SDR-Relay 1.0"},
		"info": {8080: "Nullgate RF Bridge -> Try: intercept relay-nb01"},
		"users": {"opsec": "ng-relay-26"}, "sudo": {},
		"files": {
			"/home/opsec/transit.note": ["OP: IRON RAIL\nTarget: dispatch01 (10.50.0.20) port 502 OpenPLC\nTrain: BT-409 -> Blackmoor Pier 4\n", "opsec", "opsec", 640]}},
	"dispatch01": {"ips": ["10.50.0.20"], "ports": {22: "ssh OpenSSH 9.2", 502: "modbus OpenPLC 3.1"},
		"info": {502: "OpenPLC 3.1 Rail Switch Controller (vulnerable Modbus write)"},
		"users": {"plc": "rail-plc-26"}, "sudo": {},
		"files": {
			"/etc/shadow": ["root:!:20000::::::\nplc:e10adc3949ba59abbe56e057f20f883e:20000::::::\n", "root", "root", 644],
			"/var/log/switch.log": ["[OVERRIDE] Train BT-409 switch 4 diverted -> Blackmoor Spur\nOrigin: #nullgate-ops\n", "root", "plc", 640]}},
	"bgp-edge01": {"ips": ["10.10.0.88", "10.30.0.88"], "ports": {22: "ssh OpenSSH 9.2", 179: "bgp Quagga 1.2.4"},
		"info": {179: "Quagga 1.2.4 BGP Daemon (vulnerable prefix leak)"},
		"users": {"bgp": "sp9-route-88"}, "sudo": {},
		"files": {
			"/etc/quagga/bgpd.conf": ["router bgp 66609\n neighbor 10.30.0.1 remote-as 64512\n network 10.30.0.0/24\n# Channel Key: SP9-BGP-88\n", "root", "bgp", 640]}},
	"sdr-tower02": {"ips": ["10.40.0.77"], "ports": {22: "ssh OpenSSH 9.2", 9001: "sdr BladeRF-API 2.0"},
		"info": {9001: "BladeRF-API 2.0 GPS L1 Spoofing Transmitter"},
		"users": {"rfops": "spoof-l1-77"}, "sudo": {},
		"files": {
			"/home/rfops/spoof.cfg": ["target=COURIER-07\nspoof_dest=Blackmoor Pier 4\nc2=10.50.0.99\n", "rfops", "rfops", 640]}},
	"c2-hydra": {"ips": ["10.50.0.99"], "ports": {22: "ssh OpenSSH 9.2", 443: "https HydraC2 2.4"},
		"info": {443: "HydraC2 2.4 Syndicate Command & Control"},
		"users": {"hydra": "hydra-c2-99"}, "sudo": {},
		"files": {
			"/home/hydra/heist.plan": ["FLAG{hydra_c2_owned}\nFinal Stage: scada-win02 HarborControl\nInspect Win11 VM: C:\\ProgramData\\HarborControl\\lockdown.cfg\n", "hydra", "hydra", 640]}}
}

var found := {}
var solved := []
var compromised := {}

func _init() -> void:
	if FileAccess.file_exists(PROGRESS):
		var data = JSON.parse_string(FileAccess.get_file_as_string(PROGRESS))
		if data is Dictionary:
			found = data.get("found", {})
			solved = data.get("solved", [])
			compromised = data.get("compromised", {})

func _save() -> void:
	var file := FileAccess.open(PROGRESS, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"found": found, "solved": solved, "compromised": compromised}))
		file.close()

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
			if arg == "route":
				var ips: Array = HOSTS[shell.host].ips
				for i in ips.size():
					out += "%s.0/24 dev eth%d proto kernel scope link src %s\n" % [_net(ips[i]), i, ips[i]]
				return out + "default via 10.10.0.1 dev eth0\n"
			var ips: Array = HOSTS[shell.host].ips
			for i in ips.size():
				out += "eth%d: inet %s/24\n" % [i, ips[i]]
		"ifconfig":
			var ips: Array = HOSTS[shell.host].ips
			for i in ips.size():
				out += "eth%d: flags=4163<UP,BROADCAST,RUNNING>  mtu 1500\n        inet %s  netmask 255.255.255.0  ether 02:42:ac:11:00:%02d\n" % [i, ips[i], i + 2]
		"ss", "netstat":
			out = "State   Recv-Q  Send-Q  Local Address:Port  Process\n"
			var ports: Dictionary = HOSTS[shell.host].ports
			for p in ports:
				out += "LISTEN  0       128     0.0.0.0:%-11d %s\n" % [int(p), ports[p]]
		"arp":
			for name in HOSTS:
				for ip in HOSTS[name].ips:
					if _linked(shell.host, ip):
						out += "%s (%s) at 02:42:0a:00:%02x:01 [ether] on eth0\n" % [name + ".lab", ip, name.hash() % 255]
		"nslookup", "dig":
			var target: String = arg.trim_suffix(".lab")
			if not HOSTS.has(target):
				return shell._err(cmd + ": can't find " + arg)
			if cmd == "dig":
				return ";; ANSWER SECTION:\n%s.lab.\t\t300\tIN\tA\t%s\n" % [target, HOSTS[target].ips[0]]
			return "Server:  10.10.0.1\nName:    %s.lab\nAddress: %s\n" % [target, ", ".join(PackedStringArray(HOSTS[target].ips))]
		"whois":
			if arg == "":
				return shell._err("usage: whois <ip|host>")
			var target: String = arg.trim_suffix(".lab")
			if target == "198.51.100.23" or target == "gw-blackmoor" or target == "freight01":
				return "OrgName: Blackmoor Freight & Logistics\nCity:    Blackmoor\nNetRange: 10.40.0.0 - 10.40.0.255\nGateway: 10.10.0.254 (gw-blackmoor.lab)\n"
			if target in ["relay-nb01", "dispatch01", "c2-hydra"]:
				return "OrgName: Nullgate Transit Relay\nCity:    Northbridge / Blackmoor\nNetRange: 10.50.0.0 - 10.50.0.255\n"
			if target == "bgp-edge01":
				return "OrgName: Ironvale Exchange (SPECTRE_9 AS66609 Anomaly)\nCity:    Ironvale\nNetRange: 10.30.0.0 - 10.30.0.255\n"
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
		"searchsploit", "vulndb":
			return VulnDB.search(arg)
		"decipher":
			if arg == "":
				return shell._err("usage: decipher <hash>")
			var cracked := _crack_hash(arg)
			if cracked != "":
				shell.skills.gain("forensics", 15)
				return "Password cracked: %s\n" % cracked
			return shell._err("decipher: hash not in dictionary")
		"exploit":
			if a.size() < 2:
				return shell._err("usage: exploit <host> <port>")
			if shell.skills.heat >= 5:
				return shell._err("exploit: blocked — investigation heat is critical (5/5). Sleep to cool down.")
			var h := find(shell.host, a[0])
			var port := int(a[1])
			if h == "":
				return shell._err("exploit: host unreachable")
			if not found.has(h) or port not in found[h]:
				return shell._err("exploit: prerequisite failed — scan %s first (nmap %s)" % [h, h])
			var banner: String = str(HOSTS[h].ports.get(port, ""))
			var vuln := VulnDB.match_port(banner, port)
			if vuln.is_empty():
				return shell._err("exploit: target service not vulnerable on port %d" % port)
			shell.skills.add_heat(1)
			var trace_dur: float = 45.0 + (int(shell.tools.levels.get("logclean", 1)) - 1) * 15.0
			shell.trace.start_trace(h, trace_dur)
			var files: Dictionary = HOSTS[h].get("files", {})
			if h == "bgp-edge01":
				compromised[h] = {"level": "root", "cve": vuln.cve}
				if "FLAG{bgp_hijack_stopped}" not in solved:
					solved.append("FLAG{bgp_hijack_stopped}")
				shell.skills.gain("networking", 25)
				_save()
				return "[+] %s (%s) succeeded! AS66609 BGP leak halted.\n[+] Dumped /etc/quagga/bgpd.conf:\n%s[+] Flag captured: FLAG{bgp_hijack_stopped}\n" % [vuln.cve, vuln.service, files["/etc/quagga/bgpd.conf"][0]]
			if h == "sdr-tower02":
				compromised[h] = {"level": "root", "cve": vuln.cve}
				shell.skills.gain("networking", 25)
				_save()
				return "[+] %s (%s) succeeded! SDR transmitter buffer dumped:\n%s[+] Run: hijack_abort COURIER-07\n" % [vuln.cve, vuln.service, files["/home/rfops/spoof.cfg"][0]]
			if h == "c2-hydra":
				compromised[h] = {"level": "root", "cve": vuln.cve}
				if "FLAG{hydra_c2_owned}" not in solved:
					solved.append("FLAG{hydra_c2_owned}")
				shell.skills.gain("malware", 30)
				_save()
				return "[+] %s (%s) succeeded! HydraC2 admin token bypassed.\n%s" % [vuln.cve, vuln.service, files["/home/hydra/heist.plan"][0]]
			if files.has("/etc/shadow"):
				var shadow_text: String = str(files["/etc/shadow"][0])
				compromised[h] = {"level": "leak", "cve": vuln.cve}
				shell.skills.gain("networking", 20)
				_save()
				var extra := "[+] Switch alert: run 'hijack_abort BT-409' to restore rail switch 4!\n" if h == "dispatch01" else ""
				return "[+] %s (%s) succeeded!\n[+] Leaked /etc/shadow:\n%s[+] Crack hashes with: decipher <hash>\n%s" % [vuln.cve, vuln.service, shadow_text, extra]
			if HOSTS[h].has("pages") and HOSTS[h].pages.has("/backup/app.conf.bak"):
				compromised[h] = {"level": "leak", "cve": vuln.cve}
				shell.skills.gain("networking", 15)
				_save()
				return "[+] %s (%s) succeeded!\n%s" % [vuln.cve, vuln.service, HOSTS[h].pages["/backup/app.conf.bak"]]
			return shell._err("exploit: no exploitable payload for %s on port %d" % [h, port])
		"wget":
			if arg == "":
				return shell._err("usage: wget <url>")
			var body := run(shell, "curl", [arg])
			if body == "":
				return ""
			var fname: String = arg.get_slice("/", arg.get_slice_count("/") - 1).get_slice("?", 0)
			if fname == "":
				fname = "index.html"
			if not shell.fs.write(shell._abs(fname), shell.user, body):
				return shell._err("wget: " + shell.fs.error)
			return "Saved '%s' (%d bytes)\n" % [fname, body.length()]
		"netmap":
			if found.is_empty():
				return "No hosts discovered yet. Run: scan 10.10.0.0/24\n"
			out = "=== DISCOVERED NETWORK MAP ===\n"
			for name in found:
				if not HOSTS.has(name):
					continue
				var ports: Array = found[name].map(func(p): return int(p))
				var status := " [COMPROMISED]" if compromised.has(name) else ""
				out += "  %-12s %s  ports: %s%s\n" % [name, ", ".join(PackedStringArray(HOSTS[name].ips)), ports if ports else "not scanned", status]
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

func _crack_hash(h: String) -> String:
	if HASHES.has(h):
		return HASHES[h]
	for host_name in HOSTS:
		var users: Dictionary = HOSTS[host_name].get("users", {})
		for u in users:
			var pw: String = str(users[u])
			if pw.md5_text() == h or pw.sha256_text() == h:
				return pw
	return ""
