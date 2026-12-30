extends RefCounted
## Phase 01 (passive recon) and 02 (network enumeration) drills, easiest task first.

const ZONE := {
	"harbor.example": {"A": "10.10.0.80", "MX": "mail.harbor.example", "NS": "ns1.harbor.example", "TXT": "v=spf1 ip4:198.51.100.40 -all"},
	"mail.harbor.example": {"A": "10.10.0.25"},
	"ns1.harbor.example": {"A": "10.10.0.53"},
	"vpn.harbor.example": {"A": "198.51.100.77"},
	"dev.harbor.example": {"CNAME": "old-build.hosting.example"},
}
## [question, answer, three hints]
const TASKS := [
	["Which host receives mail for harbor.example?", "mail.harbor.example", ["DNS has a record type for mail.", "Look up the MX record.", "Run dig with the domain and MX."]],
	["Which outside IP may send mail for the domain?", "198.51.100.40", ["Sender policy is published in DNS.", "SPF lives in a TXT record.", "Query TXT and read the ip4 entry."]],
	["Which certificate name suggests remote access?", "vpn.harbor.example", ["Certificates are logged publicly.", "Certificate transparency reveals subdomains.", "Run crt on the domain and read the names."]],
	["Which subdomain points outside the company and no longer resolves?", "dev.harbor.example", ["Check where each name leads.", "A CNAME can point at a service that is gone.", "dig each name, then dig any CNAME target."]],
	["What attack does that dangling record invite? (two words)", "subdomain takeover", ["Think about who could claim the target.", "Whoever registers the missing target serves your name.", "Name it: a takeover of which part of DNS?"]],
]

## Phase 02 answers come from the hosts in scripts/os/network.gd.
const NET_TASKS := [
	["Which port serves the website on web01?", "80", ["Scan the host first.", "Port scanning lists open services.", "Run nmap on web01 and find the http line."]],
	["Which web server and version does web01 run? (name version)", "nginx 1.22", ["The version matters as much as the port.", "Service detection reads banners.", "Run nmap -sV on web01 and read the http line."]],
	["Which DNS software and version does the gateway run?", "dnsmasq 2.89", ["The gateway is a host too.", "DNS usually listens on port 53.", "Run nmap -sV on gateway."]],
	["Which second subnet can web01 reach? (CIDR)", "10.20.0.0/24", ["Look from inside web01.", "A dual-homed host has two interfaces.", "Get a shell on web01, run ip a, and give the other network."]],
	["Which database port is open on the host behind web01?", "5432", ["You need to scan from a foothold.", "Pivot: scan the hidden subnet from web01.", "From web01, run nmap -sV on db01."]],
]

static func dig(name: String, kind := "A") -> String:
	var record: Dictionary = ZONE.get(name.to_lower(), {})
	if record.is_empty():
		return "status: NXDOMAIN\n"
	var type := "CNAME" if record.has("CNAME") else kind.to_upper()
	if not record.has(type):
		return "status: NOERROR, no %s record\n" % type
	return "%s. 300 IN %s %s\n" % [name, type, record[type]]

static func crt(domain: String) -> String:
	var out := ""
	for name: String in ZONE:
		if name.ends_with("." + domain):
			out += name + "\n"
	return out if out != "" else "no certificates logged\n"

## `progress` is the saved dictionary that also holds contract hint levels.
static func run(args: Array, progress: Dictionary, tasks: Array = TASKS, tag := "recon") -> String:
	if args.is_empty():
		var list := "Drill: %s <n> <answer> | %s hint <n>\n" % [tag, tag]
		for i in tasks.size():
			list += "%d. [%s] %s\n" % [i + 1, "x" if progress.has("%s_done_%d" % [tag, i + 1]) else " ", tasks[i][0]]
		return list
	var asking: bool = args[0] == "hint"
	var number := str(args[1] if asking and args.size() > 1 else args[0]).to_int()
	if number < 1 or number > tasks.size():
		return "%s: choose a task from 1 to %d\n" % [tag, tasks.size()]
	var task: Array = tasks[number - 1]
	if asking:
		var key := "%s_hint_%d" % [tag, number]
		progress[key] = mini(int(progress.get(key, 0)) + 1, 3)
		var out := ""
		for i in int(progress[key]):
			out += "Level %d: %s\n" % [i + 1, task[2][i]]
		return out
	if " ".join(PackedStringArray(args.slice(1))).to_lower().strip_edges() != task[1]:
		return "Not yet. Check your evidence, or use %s hint %d.\n" % [tag, number]
	progress["%s_done_%d" % [tag, number]] = 1
	return "Correct.\n"
