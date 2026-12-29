extends RefCounted
## Contracts 1-18 (Grey Hack + NITE Team 4 campaign), client mail, money, and reputation.

const SAVE := "user://missions.json"
const JOBS := [
	{"subject": "Our orders portal", "pay": 150, "rep": 5, "needs": "",
		"body": "Hi, I'm Maya Rao, owner of Northbridge Bakery. A customer says our portal on web01 leaks something. You have written permission to test web01. Which URL path exposes credentials?\n\nAnswer: report 1 /path/to/file",
		"answer": "/backup/app.conf.bak", "thanks": "I found that file too. Removing it today. Payment sent."},
	{"subject": "How bad could it get?", "pay": 300, "rep": 10, "needs": "FLAG{writable_sudo_script}",
		"body": "If someone used that password, could they take over the whole server? Prove it, then tell me which script is the weak point. db01 is in scope too.\n\nAnswer: report 2 /path/to/script",
		"answer": "/opt/backup.sh", "thanks": "A writable script run as root. Our admin went very quiet. Paid."},
	{"subject": "Were we already hit?", "pay": 250, "rep": 10, "needs": "",
		"body": "Please check the web server's access log (as deploy). Did someone guess their way in and take that file? Which IP?\n\nAnswer: report 3 <ip>",
		"answer": "198.51.100.23", "thanks": "So it really was taken. I have a hard decision now. Read the next mail."},
	{"subject": "Who pulled the table?", "pay": 300, "rep": 10, "needs": "",
		"body": "Dr. Sen here. Maya asked me to check db01. Log in there and find which database account read the customers table.\n\nAnswer: report 4 <account>",
		"answer": "svc_report", "thanks": "A reporting account reading everything. Good catch."},
	{"subject": "Ironvale mail audit", "pay": 400, "rep": 15, "needs": "",
		"body": "Kade, Ironvale Capital. You are authorised to audit mail01 (10.10.0.40). Login: audit / Audit-2026. Which config file under /etc/mail can anyone change?\n\nAnswer: report 5 /path",
		"answer": "/etc/mail/relay.conf", "thanks": "World-writable mail relay. Fixed today."},
	{"subject": "The lost USB stick", "pay": 350, "rep": 10, "needs": "",
		"body": "Dr. Sen here. A disk image from a departing employee is in ~/cases/usb.img. Note its sha256sum, then use recover. Where did they plan to send the data?\n\nAnswer: report 6 <host>",
		"answer": "drop.example.net", "thanks": "Recovered without touching the original. Proper work."},
	{"subject": "Suspicious invoice", "pay": 400, "rep": 15, "needs": "",
		"body": "Kade. ~/cases/invoice.pdf.sh arrived by mail. Do not run it. Try strings, sandbox and base64 -d. Which domain does it call?\n\nAnswer: report 7 <domain>",
		"answer": "update.bad.example", "thanks": "Domain blocked across Ironvale."},
	{"subject": "Look at your own machine", "pay": 300, "rep": 15, "needs": "",
		"body": "Rook. Something of mine says you're not alone on your computer. Find the process, stop it, and remove what restarts it.\n\nAnswer: report 8 contained",
		"answer": "contained", "thanks": "Clean. Blackmoor will remember."},
	{"subject": "Trace the attacker IP", "pay": 350, "rep": 15, "needs": "",
		"body": "Maya Rao: Remember 198.51.100.23? Run 'whois 198.51.100.23' to find which gateway host in Blackmoor owns it.\n\nAnswer: report 9 <host>",
		"answer": "gw-blackmoor", "thanks": "Blackmoor Freight's gateway. We have a trail."},
	{"subject": "Breach freight01", "pay": 500, "rep": 20, "needs": "FLAG{blackmoor_freight_rce}",
		"body": "Rook: Pivot through gw-blackmoor (netops / bm-router-26), scan 10.40.0.0/24, use 'searchsploit proftpd', exploit port 21 on freight01, 'decipher' the hash, and submit the flag. Where are they routing stolen ledgers?\n\nAnswer: report 10 <ip>",
		"answer": "10.40.0.99", "thanks": "Vault01 is next."},
	{"subject": "Windows portal audit", "pay": 450, "rep": 15, "needs": "",
		"body": "Kade: Check our Windows server win01 (10.10.0.60) via curl win01/status.txt and inspect the Win11 VM Registry (UpdaterSvc). What executable does UpdaterSvc launch?\n\nAnswer: report 11 <exe>",
		"answer": "updater.exe", "thanks": "Rogue persistence service removed."},
	{"subject": "The Syndicate Ledger", "pay": 800, "rep": 30, "needs": "FLAG{syndicate_ledger}",
		"body": "Dr. Sen: Pivot from freight01 to vault01 (10.40.0.99) and recover /home/vault/ledger.db. Submit the flag and confirm the ledger filename.\n\nAnswer: report 12 <filename>",
		"answer": "ledger.db", "thanks": "The Blackmoor syndicate is exposed. All cities are safer."},
	{"subject": "Act 2: Nullgate Signal Intercept", "pay": 550, "rep": 20, "needs": "",
		"body": "Alex Lin (#harbor-ghost): Nullgate Collective is planning a rail hijack in IRC. Run 'triangulate relay-nb01', 'intercept relay-nb01', and 'decrypt_chan #nullgate-ops NG-RAIL-409'. Read 'comms #nullgate-ops' — which train ID are they hijacking?\n\nAnswer: report 13 <train_id>",
		"answer": "BT-409", "thanks": "Confirmed. Stop OP: IRON RAIL before BT-409 reaches Blackmoor spur!"},
	{"subject": "OP: IRON RAIL (Hijack Prevention)", "pay": 700, "rep": 25, "needs": "FLAG{iron_rail_saved}",
		"body": "Dr. Sen: Pivot via relay-nb01 (opsec / ng-relay-26), scan 10.50.0.0/24, nmap & exploit dispatch01 port 502, then run 'hijack_abort BT-409'. Which Modbus switch number did Nullgate flip?\n\nAnswer: report 14 <switch_num>",
		"answer": "4", "thanks": "Switch 4 restored! Cargo Train BT-409 is back on the main line."},
	{"subject": "Ironvale BGP Route Hijack", "pay": 650, "rep": 25, "needs": "FLAG{bgp_hijack_stopped}",
		"body": "Mr. Kade: SPECTRE_9 hijacked our exchange routing! Run 'bgp_audit', 'nmap bgp-edge01', 'exploit bgp-edge01 179', and 'decrypt_chan #spectre-relay SP9-BGP-88'. Which rogue ASN was announced?\n\nAnswer: report 15 <asn>",
		"answer": "AS66609", "thanks": "AS66609 filtered. Check #spectre-relay — they're targeting an armored courier next!"},
	{"subject": "Armored Courier GPS Spoof", "pay": 750, "rep": 25, "needs": "FLAG{courier_gps_restored}",
		"body": "Rook: SPECTRE_9 is spoofing COURIER-07 from Blackmoor. Run 'satscan blackmoor', 'camfeed blackmoor', pivot via gw-blackmoor, nmap & exploit sdr-tower02 port 9001, then run 'hijack_abort COURIER-07'. What C2 IP controls the spoofer?\n\nAnswer: report 16 <ip>",
		"answer": "10.50.0.99", "thanks": "Courier GPS lock restored. Time to hit their joint C2."},
	{"subject": "Infiltrate & Counter-Hijack C2", "pay": 850, "rep": 30, "needs": "FLAG{hydra_c2_owned}",
		"body": "Alex Lin: Forge a misdirection packet into #nullgate-ops ('spoof #nullgate-ops Kestrel abort'), pivot to 10.50.0.0/24, nmap & exploit c2-hydra port 443, and read their heist plan. Which Windows SCADA host is their final fallback?\n\nAnswer: report 17 <host>",
		"answer": "scada-win02", "thanks": "HydraC2 neutralized. One final lock in the Harbor Windows VM."},
	{"subject": "Act 3 Finale: Blackmoor Harbor Lockdown", "pay": 1200, "rep": 40, "needs": "",
		"body": "Dr. Sen & Maya Rao: Open Win11 VM and inspect C:\\ProgramData\\HarborControl\\lockdown.cfg, then run 'hijack_abort HARBOR-SCADA' and 'story choose <branch>'. Submit the Harbor override token to close the case.\n\nAnswer: report 18 <token>",
		"answer": "HARBOR-LOCK-26", "thanks": "All syndicate hijackings thwarted across all four cities. BLACKTRACE complete!"}
]

var money := 200
var rep := 0
var done := 0
var choice := 0
var day := 1
const NEWS := [
	"Northbridge shops report a wave of phishing mail.",
	"Ironvale Capital announces a security review.",
	"Westhaven University opens a forensics lab.",
	"Blackmoor freight delayed by a systems outage.",
	"Transit Authority warns of anomalous RF bursts near rail corridors.",
	"Joint taskforce credits anonymous cyber-investigator for thwarting hijackings."
]

func _init() -> void:
	if FileAccess.file_exists(SAVE):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if data is Dictionary:
			money = int(data.get("money", money))
			rep = int(data.get("rep", rep))
			done = int(data.get("done", done))
			choice = int(data.get("choice", choice))

func _save() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"money": money, "rep": rep, "done": done, "choice": choice}))

func hud() -> String:
	var goal := "Type mail on the computer"
	if done < JOBS.size():
		goal = "Contract %d: %s" % [done + 1, JOBS[done].subject]
	elif choice:
		goal = "All 18 contracts complete (Try 'bounty')"
	return "$%d | Reputation %d | %s" % [money, rep, goal]

func inbox() -> Array:
	var mail := []
	for i in mini(done + 1, JOBS.size()):
		mail.append([JOBS[i].subject, JOBS[i].body])
		if i < done:
			mail.append(["Re: " + JOBS[i].subject, JOBS[i].thanks])
	if done >= 3:
		mail.append(["Your advice?", "Customer data may be exposed. What do you recommend?\n\nreply 1 = tell the customers\nreply 2 = fix it quietly (I'd pay a $200 bonus)"])
	if choice == 1:
		mail.append(["Thank you", "We told everyone. It hurt, but people respect it. Two other shops asked for your name."])
	elif choice == 2:
		mail.append(["About last week", "A customer found out from someone else. People are asking who advised me."])
	return mail

func run(shell, cmd: String, a: Array) -> String:
	if shell.host != "blacktrace":
		return shell._err(cmd + ": only available on your own machine (type exit)")
	var mail := inbox()
	var out := ""
	match cmd:
		"news":
			out = "Day %d: %s\n" % [day, NEWS[(day - 1) % NEWS.size()]]
			if choice == 1:
				out += "Northbridge Bakery praised for its honesty.\n"
			elif choice == 2:
				out += "Bakery faces questions over a quiet breach.\n"
			return out
		"status":
			return hud() + "\n"
		"mail":
			if a:
				var i := int(a[0]) - 1
				if i < 0 or i >= mail.size():
					return shell._err("mail: no such message")
				return "Subject: %s\n\n%s\n" % [mail[i][0], mail[i][1]]
			for i in mail.size():
				out += "%d. %s\n" % [i + 1, mail[i][0]]
			return out + "Read with: mail <number>\n"
		"report":
			if a.size() < 2:
				return shell._err("usage: report <contract> <answer>")
			if int(a[0]) != done + 1 or done >= JOBS.size():
				return shell._err("report: that contract is closed or not available")
			var job: Dictionary = JOBS[done]
			if a[1] != job.answer:
				return shell._err("Client: that doesn't match what our admin sees. Check again.")
			if job.needs != "" and job.needs not in shell.net.solved:
				return shell._err("Client: prove it first (submit the root flag).")
			if done == 7 and (shell.procs.has(666) or not shell.fs.lookup("/tmp/.cache/run.sh", "root").is_empty()):
				return shell._err("Client: it is still active.")
			if done == 9 and not shell.net.compromised.has("freight01"):
				return shell._err("Client: freight01 has not been breached yet.")
			if done == 13 and "BT-409" not in shell.ops.aborted_hijacks:
				return shell._err("Client: run 'hijack_abort BT-409' first.")
			if done == 15 and "COURIER-07" not in shell.ops.aborted_hijacks:
				return shell._err("Client: run 'hijack_abort COURIER-07' first.")
			if done == 17 and "HARBOR-SCADA" not in shell.ops.aborted_hijacks:
				return shell._err("Client: run 'hijack_abort HARBOR-SCADA' first.")
			money += job.pay
			rep += job.rep
			done += 1
			out = "Report accepted: +$%d, reputation +%d. Check mail.\n" % [job.pay, job.rep]
		"reply":
			if done < 3 or choice != 0 or not a or a[0] not in ["1", "2"]:
				return shell._err("reply: nothing to answer, or use reply 1 / reply 2")
			choice = int(a[0])
			rep += 10 if choice == 1 else -15
			money += 200 if choice == 2 else 0
			out = "Reply sent. Check mail.\n"
	_save()
	return out
