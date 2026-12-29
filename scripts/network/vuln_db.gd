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
	{
		"cve": "BT-CVE-2026-0712",
		"service": "OpenPLC 3.1",
		"port": 502,
		"severity": "CRITICAL",
		"prereq": "Pivot via relay-nb01 and scan dispatch01 (port 502)",
		"detection": "nmap dispatch01",
		"remediation": "Isolate Modbus TCP behind VPN & rotate SCADA hashes",
		"exploit_cmd": "exploit dispatch01 502",
	},
	{
		"cve": "BT-CVE-2026-0833",
		"service": "Quagga 1.2.4",
		"port": 179,
		"severity": "HIGH",
		"prereq": "Scan bgp-edge01 (port 179) and run bgp_audit",
		"detection": "nmap bgp-edge01",
		"remediation": "Enforce RPKI route origin validation on AS64512",
		"exploit_cmd": "exploit bgp-edge01 179",
	},
	{
		"cve": "BT-CVE-2026-0915",
		"service": "BladeRF-API 2.0",
		"port": 9001,
		"severity": "CRITICAL",
		"prereq": "Triangulate and scan sdr-tower02 (port 9001)",
		"detection": "nmap sdr-tower02",
		"remediation": "Disable remote RF gain control & require mTLS",
		"exploit_cmd": "exploit sdr-tower02 9001",
	},
	{
		"cve": "BT-CVE-2026-0990",
		"service": "HydraC2 2.4",
		"port": 443,
		"severity": "CRITICAL",
		"prereq": "Scan c2-hydra (port 443) inside 10.50.0.0/24",
		"detection": "nmap c2-hydra",
		"remediation": "Revoke syndicate C2 certificates & lock down Harbor SCADA",
		"exploit_cmd": "exploit c2-hydra 443",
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
