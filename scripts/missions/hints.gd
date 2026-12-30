extends RefCounted
## Three hints per contract: direction, concept, approach. None states the answer.

const HINTS := [
	["Web servers often say which paths they don't want crawled.", "Web recon: check robots.txt, then look for directory listings and backup files.", "curl web01/robots.txt, open each disallowed path, and follow any file it lists."],
	["Use what you found to get a shell, then ask what that user may run as root.", "Privilege escalation: check sudo rights and whether you can write to what sudo runs.", "ssh in as the leaked user, run sudo -l, then ls -l the script it names. Submit the root flag before reporting."],
	["The web server records every login attempt.", "Log analysis: brute force shows as repeated 401s from one source.", "As deploy: cat /var/log/access.log | grep 401 | cut -d' ' -f1 | sort | uniq -c, then check who fetched the file."],
	["The database logs who ran which query.", "db01 is reachable only through web01, where root keeps a note.", "Read /root/db.note on web01, ssh to db01, and search /var/log/db.log for the customers table."],
	["Which file there can any user change?", "Permissions: the last digit of the mode applies to everyone else.", "Run ls -l /etc/mail and look for a w in the final permission group."],
	["Work on the image without altering it.", "Forensics: hash the evidence first, then recover deleted files.", "sha256sum the image, run recover on it, and read the results for a destination host."],
	["Look inside the file without running it.", "Static analysis: readable strings and encoded text reveal behaviour.", "Run strings on it, find the encoded text, and decode it with base64 -d."],
	["Something running on your machine doesn't belong.", "Persistence: killing a process is not enough if something restarts it.", "Spot it with ps, find its script in a hidden folder under /tmp (ls -a), kill it and remove the script."],
	["You already have the attacker's address from a log.", "OSINT: whois maps an IP address to its owner.", "Run whois on the address from contract 3 and read which gateway host it names."],
	["You can't reach the freight subnet directly.", "Pivot, then match the service version to a known flaw.", "ssh to the gateway, scan the 10.40 subnet, searchsploit the FTP service, exploit it, decipher the hash and submit the flag."],
	["Check what the portal publishes and what Windows starts by itself.", "Windows persistence often hides in service entries in the Registry.", "curl the status page, then in the Win11 VM read the Registry entry for UpdaterSvc."],
	["Use freight01 as your next stepping stone.", "Lateral movement: look for access details on a host you already control.", "Search freight01 for notes on vault01, connect from there, look in /home/vault and submit the flag."],
	["The plan is in chatter you need to capture.", "Signals workflow: locate the relay, intercept, then decrypt.", "Triangulate and intercept relay-nb01, decrypt the channel with the briefed key, and read the train's ID in comms."],
	["The rail controller sits behind the relay.", "Industrial control: Modbus on port 502 has no built-in authentication.", "Pivot through relay-nb01, exploit dispatch01, abort the hijack, and read the override log."],
	["Audit the routing, then find the rogue announcement.", "BGP hijacking: a network announces addresses it doesn't own.", "Run bgp_audit, note which AS announces the wrong route, then neutralise it on bgp-edge01 for the flag."],
	["Find the spoofing transmitter, then see who controls it.", "A spoofing radio host usually records its command server.", "Pivot via gw-blackmoor, exploit sdr-tower02, abort the hijack, and search that host for the controller."],
	["Their joint server holds the heist plan.", "Deceive first, then pivot and exploit the command server.", "Send the spoofed message, reach c2-hydra, exploit port 443 and read the plan for the fallback host."],
	["The answer is on the Harbor Windows VM.", "Incident response: read the configuration before containing the attack.", "Read lockdown.cfg under ProgramData, abort the SCADA hijack, choose a story branch, then report the token."],
]
