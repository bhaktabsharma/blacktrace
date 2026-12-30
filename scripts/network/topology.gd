extends RefCounted
## Network map built from the simulator's own state. Unknown hosts stay hidden.

static func subnet(ip: String) -> String:
	return ip.left(ip.rfind(".")) + ".0/24"

## {subnet: [{name, ip, owned, ports}]}. A second interface appears only on owned hosts.
static func build(hosts: Dictionary, found: Dictionary, compromised: Dictionary, home := "blacktrace") -> Dictionary:
	var nets := {}
	for name: String in hosts:
		if name != home and not found.has(name) and not compromised.has(name):
			continue
		var ips: Array = hosts[name].ips
		for ip: String in (ips if compromised.has(name) else ips.slice(0, 1)):
			var key := subnet(ip)
			if not nets.has(key):
				nets[key] = []
			nets[key].append({"name": name, "ip": ip, "owned": compromised.has(name), "ports": found.get(name, []).size()})
	return nets

static func draw(canvas: Control, nets: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	var keys := nets.keys()
	keys.sort()
	var width := canvas.size.x / maxi(keys.size(), 1)
	for i in keys.size():
		var x := width * i + 8.0
		var rows: Array = nets[keys[i]]
		var step := minf(46.0, (canvas.size.y - 60.0) / maxi(rows.size(), 1))
		canvas.draw_string(font, Vector2(x, 22), keys[i], HORIZONTAL_ALIGNMENT_LEFT, width - 12, 15)
		canvas.draw_line(Vector2(x + 4, 30), Vector2(x + 4, 44 + step * (rows.size() - 1)), Color(0.3, 0.5, 0.6), 2.0)
		for j in rows.size():
			var host: Dictionary = rows[j]
			var y := 48.0 + step * j
			var color := Color(0.95, 0.45, 0.4) if host.owned else Color(0.35, 0.85, 0.95)
			canvas.draw_line(Vector2(x + 4, y - 4), Vector2(x + 16, y - 4), Color(0.3, 0.5, 0.6), 2.0)
			canvas.draw_circle(Vector2(x + 20, y - 4), 5.0, color)
			var title: String = host.name + (" (owned)" if host.owned else "")
			canvas.draw_string(font, Vector2(x + 30, y), title, HORIZONTAL_ALIGNMENT_LEFT, width - 38, 14, color)
			canvas.draw_string(font, Vector2(x + 30, y + 15), "%s  %d ports" % [host.ip, host.ports], HORIZONTAL_ALIGNMENT_LEFT, width - 38, 12, Color(0.7, 0.75, 0.8))
