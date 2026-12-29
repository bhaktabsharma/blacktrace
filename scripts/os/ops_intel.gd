extends RefCounted
## NITE Team 4-inspired tactical OSINT, satellite/cell triangulation, hijack counter-ops, and dynamic bounties.

const NetworkSeed := preload("res://scripts/network/network_seed.gd")

const SAVE_PATH := "user://ops_intel.json"

const CITY_SCANS := {
	"northbridge": "SAT-SWEEP NORTHBRIDGE (10.10.0.0/24)\n  Grid: 47.61N 122.33W | Threat: Rogue Cell Relay\n  Nodes: web01 (10.10.0.20), shop01 (10.10.0.50), win01 (10.10.0.60), relay-nb01 (10.10.0.75)\n  RF Anomaly: Encrypted burst near NetPulse Alley -> triangulate relay-nb01",
	"westhaven": "SAT-SWEEP WESTHAVEN (10.20.0.0/24)\n  Grid: 47.65N 122.30W | Threat: Data Exfiltration Trail\n  Nodes: db01 (10.20.0.10 via web01)\n  Forensics Lab: University archive clean; monitoring 10.50.0.0/24 switch telemetry",
	"ironvale": "SAT-SWEEP IRONVALE (10.30.0.0/24)\n  Grid: 47.59N 122.31W | Threat: BGP Route Hijack (SPECTRE_9)\n  Nodes: mail01 (10.10.0.40), bgp-edge01 (10.10.0.88 / 10.30.0.88)\n  Alert: Rogue AS66609 prefix hijacking Capital Exchange & COURIER-07 dispatch",
	"blackmoor": "SAT-SWEEP BLACKMOOR (10.40.0.0/24)\n  Grid: 47.55N 122.36W | Threat: CRITICAL — Freight & GPS Hijack\n  Nodes: gw-blackmoor (10.10.0.254), freight01 (10.40.0.25), sdr-tower02 (10.40.0.77), vault01 (10.40.0.99)\n  Transit Link: 10.50.0.0/24 (dispatch01, c2-hydra) — BT-409 rail switch diverted!",
	"harbor": "SAT-SWEEP TRANSIT & HARBOR (10.50.0.0/24)\n  Pivot: via relay-nb01 or gw-blackmoor\n  Nodes: relay-nb01 (10.50.0.12), dispatch01 (10.50.0.20), c2-hydra (10.50.0.99)\n  SCADA Link: scada-win02 (manage HarborControl via Win11 VM)",
}

var aborted_hijacks := []
var active_bounty := {}
var bounties_done := 0

func _init() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if d is Dictionary:
			aborted_hijacks = d.get("aborted_hijacks", [])
			active_bounty = d.get("active_bounty", {})
			bounties_done = int(d.get("bounties_done", 0))

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"aborted_hijacks": aborted_hijacks, "active_bounty": active_bounty, "bounties_done": bounties_done}))
		f.close()

func run(shell, cmd: String, a: Array) -> String:
	var arg: String = str(a[0]).to_lower() if a else ""
	match cmd:
		"satscan":
			if arg == "":
				return "usage: satscan <northbridge|westhaven|ironvale|blackmoor|harbor>\n"
			if not CITY_SCANS.has(arg):
				return shell._err("satscan: unknown sector '%s'" % arg)
			shell.skills.gain("networking", 8)
			return CITY_SCANS[arg] + "\n"
		"triangulate":
			if arg == "":
				return "usage: triangulate <relay-nb01|sdr-tower02|bgp-edge01>\n"
			match arg:
				"relay-nb01":
					shell.net.found["relay-nb01"] = shell.net.found.get("relay-nb01", [])
					shell.net._save()
					return "TRIANGULATION LOCKED: relay-nb01\n  Towers: NB-North (1.2dB), NB-Pier (2.8dB), NB-Alley (0.4dB)\n  IP: 10.10.0.75 (dual-homed -> 10.50.0.12)\n  Hint: scan relay-nb01 and run 'intercept relay-nb01'\n"
				"sdr-tower02":
					shell.net.found["sdr-tower02"] = shell.net.found.get("sdr-tower02", [])
					shell.net._save()
					return "TRIANGULATION LOCKED: sdr-tower02\n  Bearing: Blackmoor Freight Smokestack Sector (10.40.0.77)\n  Port: 9001/tcp BladeRF-API 2.0 (GPS L1 spoofing active)\n"
				"bgp-edge01":
					shell.net.found["bgp-edge01"] = shell.net.found.get("bgp-edge01", [])
					shell.net._save()
					return "TRIANGULATION LOCKED: bgp-edge01\n  Location: Ironvale Exchange Basement (10.10.0.88 / 10.30.0.88)\n  Port: 179/tcp Quagga 1.2.4 (announcing AS66609)\n"
			return shell._err("triangulate: no RF signature for " + arg)
		"intercept":
			if arg == "":
				return "usage: intercept <relay-nb01|bgp-edge01|sdr-tower02>\n"
			var target: String = shell.net.find(shell.host, arg)
			if target == "":
				return shell._err("intercept: target '%s' not reachable from %s" % [arg, shell.host])
			shell.skills.gain("forensics", 15)
			match target:
				"relay-nb01":
					return "[SIGNAL INTERCEPT — relay-nb01]\n  Packet Burst: #nullgate-ops session key = NG-RAIL-409\n  SSH Pivot Hint: opsec / ng-relay-26 -> 10.50.0.0/24\n  Run: decrypt_chan #nullgate-ops NG-RAIL-409\n"
				"bgp-edge01":
					return "[SIGNAL INTERCEPT — bgp-edge01]\n  Captured #spectre-relay handshake key = SP9-BGP-88\n  Rogue ASN: AS66609 diverting ironvale.lab traffic\n  Run: decrypt_chan #spectre-relay SP9-BGP-88\n"
				"sdr-tower02":
					return "[SIGNAL INTERCEPT — sdr-tower02]\n  Target: COURIER-07 GPS receiver (1575.42 MHz)\n  Spoofed Destination: Blackmoor Pier 4\n"
			return "intercept: weak carrier, no recoverable keys on %s.\n" % target
		"camfeed":
			if arg == "" or arg == "blackmoor":
				return "[CCTV BLACKMOOR PIER 4]\n  Cam-04: Freight switch #4 flashing amber. Train BT-409 rerouted toward Pier 4.\n  Cam-09: Two Nullgate operatives near sdr-tower02.\n"
			if arg == "ironvale":
				return "[CCTV IRONVALE EXCHANGE]\n  Cam-02: Armored van COURIER-07 departing East Gate; GPS telemetry drifting.\n"
			if arg == "northbridge":
				return "[CCTV NORTHBRIDGE ALLEY]\n  Cam-01: Directional antenna mounted above NetPulse roof (relay-nb01).\n"
			return "[CCTV WESTHAVEN]\n  Cam-03: University forensics pavilion secure.\n"
		"ais_track":
			var bt_status := "RESTORED (Main Line -> Westhaven)" if "BT-409" in aborted_hijacks else "HIJACKED (Diverted -> Blackmoor Pier 4 via dispatch01)"
			var cr_status := "RESTORED (Vault Escort Route)" if "COURIER-07" in aborted_hijacks else "SPOOFED (GPS Drift via sdr-tower02)"
			return "=== TRANSIT & ASSET TRANSPONDERS ===\n  BT-409     [Cargo Train]    %s\n  COURIER-07 [Armored Van]    %s\n  HARBOR-SCADA [Port Crane]   %s\n" % [bt_status, cr_status, "LOCKED DOWN" if "HARBOR-SCADA" in aborted_hijacks else "EXPOSED TO C2-HYDRA"]
		"bgp_audit":
			var asn_line := "  Route Status: CLEAN (AS64512 verified)" if shell.net.compromised.has("bgp-edge01") else "  WARNING: Rogue announcement AS66609 -> 10.30.0.88 (bgp-edge01)"
			return "=== IRONVALE BGP EXCHANGE AUDIT ===\n  Legitimate Origin: AS64512 (Ironvale Capital)\n%s\n" % asn_line
		"hijack_abort":
			return _abort_hijack(shell, arg.to_upper())
		"bounty":
			return _bounty(shell, a)
		"opsmap":
			return "=== BLACKTRACE TACTICAL OPS MAP ===\n  [Northbridge 10.10.0.0/24] Home, web01, win01, relay-nb01 (10.10.0.75)\n  [Westhaven   10.20.0.0/24] University, db01 (10.20.0.10)\n  [Ironvale    10.30.0.0/24] mail01, bgp-edge01 (10.30.0.88 -> AS66609)\n  [Blackmoor   10.40.0.0/24] gw-blackmoor, freight01, sdr-tower02 (10.40.0.77), vault01\n  [Transit/C2  10.50.0.0/24] relay-nb01, dispatch01 (10.50.0.20), c2-hydra (10.50.0.99)\n\nTip: Click 'Ops Map' in the top bar for the interactive visual tactical map.\n"
	return ""

func _abort_hijack(shell, target: String) -> String:
	if target == "":
		return "usage: hijack_abort <BT-409|COURIER-07|HARBOR-SCADA>\n"
	if target in aborted_hijacks:
		return "%s hijack is already neutralized.\n" % target
	match target:
		"BT-409":
			if not shell.net.compromised.has("dispatch01"):
				return shell._err("hijack_abort: exploit dispatch01 port 502 first to override Modbus switch.")
			aborted_hijacks.append("BT-409")
			if "FLAG{iron_rail_saved}" not in shell.net.solved:
				shell.net.solved.append("FLAG{iron_rail_saved}")
			shell.net._save()
			shell.skills.gain("networking", 30)
			shell.groups.post_alert("RAIL-MON", "Train BT-409 switch 4 restored to main track! OP: IRON RAIL thwarted.")
			save()
			return "[+] OP: IRON RAIL ABORTED! Cargo Train BT-409 rerouted safely.\n[+] Flag captured: FLAG{iron_rail_saved}\n"
		"COURIER-07":
			if not shell.net.compromised.has("sdr-tower02"):
				return shell._err("hijack_abort: exploit sdr-tower02 port 9001 first to shut down GPS spoofer.")
			aborted_hijacks.append("COURIER-07")
			if "FLAG{courier_gps_restored}" not in shell.net.solved:
				shell.net.solved.append("FLAG{courier_gps_restored}")
			shell.net._save()
			shell.skills.gain("networking", 30)
			shell.groups.post_alert("RF-WATCH", "sdr-tower02 carrier killed. COURIER-07 GPS lock restored.")
			save()
			return "[+] GPS SPOOF NEUTRALIZED! COURIER-07 back on secure route.\n[+] Flag captured: FLAG{courier_gps_restored}\n"
		"HARBOR-SCADA":
			if not shell.net.compromised.has("c2-hydra"):
				return shell._err("hijack_abort: exploit c2-hydra port 443 first to sever C2 control.")
			aborted_hijacks.append("HARBOR-SCADA")
			shell.skills.gain("malware", 35)
			shell.groups.post_alert("SAT-CORE", "Blackmoor Harbor SCADA locked down. Syndicate C2 offline.")
			save()
			return "[+] BLACKMOOR HARBOR SCADA LOCKED DOWN! All hijacking vectors neutralized.\n"
	return shell._err("hijack_abort: unknown target '%s'" % target)

func _bounty(shell, a: Array) -> String:
	var sub: String = str(a[0]).to_lower() if a else "list"
	if sub == "list" or active_bounty.is_empty():
		var seeder := NetworkSeed.new(202612 + bounties_done * 97)
		var cities := ["Northbridge", "Westhaven", "Ironvale", "Blackmoor"]
		var city: String = cities[bounties_done % cities.size()]
		var pw := seeder.random_password("bounty_%d" % bounties_done)
		var h := pw.md5_text()
		var oct := seeder.host_octet("bounty_%d" % bounties_done)
		active_bounty = {
			"id": bounties_done + 1,
			"city": city,
			"ip": "10.%d.0.%d" % [10 * ((bounties_done % 4) + 1), oct],
			"hash": h,
			"answer": pw,
			"pay": 180 + (bounties_done % 3) * 60,
		}
		save()
	if sub == "list" or sub == "accept":
		return "=== PROCEDURAL CONTRACT BOUNTY #%d ===\n  Sector:  %s (%s)\n  Task:    Crack leaked operator hash captured from city relay:\n           %s\n  Reward:  $%d + 10 Rep\n  Submit:  bounty report <cracked_password>\n" % [active_bounty.id, active_bounty.city, active_bounty.ip, active_bounty.hash, active_bounty.pay]
	if sub == "report" and a.size() >= 2:
		if str(a[1]) == str(active_bounty.answer):
			var pay: int = int(active_bounty.pay)
			shell.jobs.money += pay
			shell.jobs.rep += 10
			shell.jobs._save()
			shell.skills.gain("forensics", 20)
			bounties_done += 1
			active_bounty = {}
			save()
			return "[+] Bounty #%d completed! +$%d, +10 Reputation. Run 'bounty' for next contract.\n" % [bounties_done, pay]
		return shell._err("bounty: hash solution does not match.")
	return "usage: bounty | bounty report <password>\n"
