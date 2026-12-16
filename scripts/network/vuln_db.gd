extends RefCounted
## Fictional CVE-style vulnerability database for structured reconnaissance & exploitation.

const ENTRIES := [
	{
		"cve": "BT-CVE-2026-0101",
		"service": "proftpd 1.3.5",
		"port": 21,
		"severity": "CRITICAL",
		"prereq": "Scan host (nmap/scan) to discover port 21",
		"detection": "nmap freight01",
		"remediation": "Upgrade ProFTPD >= 1.3.6 or disable mod_copy",
		"exploit_cmd": "exploit freight01 21",
	},
	{
		"cve": "BT-CVE-2026-0204",
		"service": "nginx 1.22",
		"port": 80,
		"severity": "HIGH",
		"prereq": "Inspect /robots.txt for exposed /backup/ directory",
		"detection": "curl web01/robots.txt",
		"remediation": "Remove backup files from web root and restrict /backup/",
		"exploit_cmd": "curl web01/backup/app.conf.bak",
	},
	{
		"cve": "BT-CVE-2026-0418",
		"service": "IIS 10.0",
		"port": 80,
		"severity": "HIGH",
		"prereq": "Audit IIS status & Windows Registry UpdaterSvc path",
		"detection": "reg query HKLM\\SYSTEM\\CurrentControlSet\\Services\\UpdaterSvc",
		"remediation": "Remove rogue UpdaterSvc service and clean ProgramData",
		"exploit_cmd": "curl win01/status.txt",
	},
	{
		"cve": "BT-CVE-2026-0509",
		"service": "postfix 3.7",
		"port": 25,
		"severity": "MEDIUM",
		"prereq": "SSH as audit and inspect /etc/mail permissions",
		"detection": "ls -l /etc/mail",
		"remediation": "chmod 644 /etc/mail/relay.conf",
		"exploit_cmd": "ls -l /etc/mail",
	},
]

static func search(query: String) -> String:
	var q := query.to_lower()
	var out := ""
	for e in ENTRIES:
		if q == "" or q in str(e.service).to_lower() or q in str(e.cve).to_lower():
			out += "[%s] %s (%s, port %d)\n  Prereq: %s\n  Action: %s\n  Fix:    %s\n" % [e.severity, e.cve, e.service, e.port, e.prereq, e.exploit_cmd, e.remediation]
	return out if out else "No matching advisories in VulnDB.\n"

static func match_port(banner: String, port: int) -> Dictionary:
	for e in ENTRIES:
		if int(e.port) == port and str(e.service).to_lower() in banner.to_lower():
			return e
	return {}
