extends RefCounted
## Deliberately vulnerable FICTIONAL shop. Pure string simulation: no database, scripts or host files.

static func page(path: String) -> String:
	var route := path.get_slice("?", 0)
	var query := {}
	if "?" in path:
		for pair in path.substr(path.find("?") + 1).split("&"):
			var at := pair.find("=")
			if at > 0:
				query[pair.left(at)] = pair.substr(at + 1).uri_decode()
	match route:
		"", "/":
			return "NORTHBRIDGE SHOP (training target, you are authorised)\nLinks:\n  /login?user=guest&pass=guest\n  /invoice?id=1001\n  /search?q=bread\n  /download?file=menu.txt\n"
		"/login":
			var tried: String = query.get("user", "") + " " + query.get("pass", "")
			if RegEx.create_from_string("(?i)('\\s*or\\s*'?1'?\\s*=\\s*'?1|admin'\\s*(--|#))").search(tried):
				return "Welcome admin. FLAG{sql_injection}\nWhy: input was pasted into the SQL query.\nFix: use parameterised queries.\n"
			if "'" in tried:
				return "500 SQL syntax error near quote\n"
			if query.get("user") == "guest" and query.get("pass") == "guest":
				return "Welcome guest. Your invoice: /invoice?id=1001\n"
			return "401 Wrong username or password\n"
		"/invoice":
			if query.get("id") == "1001":
				return "Invoice 1001 (guest): 2 loaves, $8\n"
			if query.get("id") == "1000":
				return "Invoice 1000 (admin). Note: FLAG{broken_access_control}\nWhy: no ownership check (IDOR).\nFix: authorise every object on the server.\n"
			return "404 No such invoice\n"
		"/search":
			var q: String = query.get("q", "")
			var out := "Results for: %s\nNo products found.\n" % q
			if RegEx.create_from_string("(?i)<script[^>]*>.*alert\\(.*</script>|<img[^>]+onerror\\s*=").search(q):
				out += "[browser] your script ran. FLAG{reflected_xss}\nWhy: input was echoed without encoding.\nFix: encode output and set a Content-Security-Policy.\n"
			return out
		"/download":
			var file: String = query.get("file", "")
			if file == "menu.txt":
				return "Bread, buns, cake\n"
			if file.begins_with("../") and file.simplify_path().ends_with("secret/flag.txt"):
				return "FLAG{path_traversal}\nWhy: the file name was joined to a folder unchecked.\nFix: resolve the path and use an allow-list.\n"
			if file.begins_with("../"):
				return "404 Not found. (Server folders nearby: secret/flag.txt)\n"
			return "404 Not found\n"
	return "404 Not Found\n"

static func site(host: String, _path: String) -> String:
	match host:
		"search.lab":
			return "BLACKTRACE SEARCH\nIndexed sites:\n  bakery.lab    - Northbridge Bakery\n  ironvale.lab  - Ironvale Capital\n  secforum.lab  - Security Researchers Forum\n  shop01/       - Training Web Target\n"
		"bakery.lab":
			return "NORTHBRIDGE BAKERY\nFresh bread & pastries daily.\nStaff portal: web01.lab (authorised audits only)\n"
		"ironvale.lab":
			return "IRONVALE CAPITAL\nCorporate Finance & Infrastructure.\nMail relay: mail01.lab | Windows Portal: win01.lab (10.10.0.60)\n"
		"secforum.lab":
			return "SECFORUM.LAB — Community Disclosures\n[Tip] Always check /robots.txt and writable cron/sudo scripts.\n[Tip] Use 'win01' or Win11 VM for IIS & Event Log audits.\n"
	return "404 Not Found\n"
