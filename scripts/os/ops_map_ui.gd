extends Control
## Interactive NITE Team 4-style Tactical Operations Map (Cities, Subnets, Hacking Groups & Hijack Vectors).

signal run_command(cmd: String)

const Topology := preload("res://scripts/network/topology.gd")
var _net_view := false
var _shell = null
var _selected := "northbridge"
var _dossier := RichTextLabel.new()
var _map_canvas: Control

const CITIES := {
	"northbridge": {"name": "NORTHBRIDGE", "cidr": "10.10.0.0/24", "pos": Vector2(0.18, 0.34), "color": Color(0.20, 0.85, 0.96), "group": "GLASS_HARBOR (#harbor-ghost)", "hosts": ["web01", "shop01", "win01", "relay-nb01"]},
	"westhaven": {"name": "WESTHAVEN", "cidr": "10.20.0.0/24", "pos": Vector2(0.45, 0.22), "color": Color(0.25, 0.88, 0.62), "group": "University Forensics", "hosts": ["db01"]},
	"ironvale": {"name": "IRONVALE", "cidr": "10.30.0.0/24", "pos": Vector2(0.74, 0.32), "color": Color(0.48, 0.68, 1.0), "group": "SPECTRE_9 (#spectre-relay)", "hosts": ["mail01", "bgp-edge01"]},
	"blackmoor": {"name": "BLACKMOOR", "cidr": "10.40.0.0/24", "pos": Vector2(0.76, 0.74), "color": Color(1.0, 0.45, 0.22), "group": "NULLGATE (#nullgate-ops)", "hosts": ["gw-blackmoor", "freight01", "sdr-tower02", "vault01"]},
	"harbor": {"name": "TRANSIT / C2", "cidr": "10.50.0.0/24", "pos": Vector2(0.36, 0.74), "color": Color(0.95, 0.25, 0.42), "group": "JOINT SYNDICATE C2", "hosts": ["relay-nb01", "dispatch01", "c2-hydra"]},
}

func bind_shell(shell_ref) -> void:
	_shell = shell_ref
	refresh()

func _ready() -> void:
	var split := HSplitContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(split)

	var left := PanelContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.65
	split.add_child(left)

	_map_canvas = Control.new()
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.draw.connect(_draw_map)
	_map_canvas.gui_input.connect(_on_map_click)
	left.add_child(_map_canvas)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	split.add_child(right)

	_dossier.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dossier.selection_enabled = true
	right.add_child(_dossier)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	right.add_child(actions)
	for pair in [["SatScan", "satscan"], ["CamFeed", "camfeed"], ["AIS Track", "ais_track"]]:
		var btn := Button.new()
		btn.text = pair[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cmd_name: String = pair[1]
		btn.pressed.connect(func():
			var full := cmd_name if cmd_name == "ais_track" else "%s %s" % [cmd_name, _selected]
			run_command.emit(full)
		)
		actions.add_child(btn)
	var net_btn := Button.new()
	net_btn.text = "Net Map"
	net_btn.toggle_mode = true
	net_btn.toggled.connect(func(on: bool):
		_net_view = on
		refresh()
	)
	actions.add_child(net_btn)

func refresh() -> void:
	if _map_canvas:
		_map_canvas.queue_redraw()
	_update_dossier()

func _on_map_click(event: InputEvent) -> void:
	if _net_view:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var sz := _map_canvas.size
		var best := _selected
		var best_d := 99999.0
		for id in CITIES:
			var p: Vector2 = CITIES[id].pos * sz
			var d := p.distance_to(event.position)
			if d < 75.0 and d < best_d:
				best_d = d
				best = id
		if best != _selected:
			_selected = best
			refresh()

func _draw_map() -> void:
	if _net_view and _shell:
		Topology.draw(_map_canvas, Topology.build(_shell.net.HOSTS, _shell.net.found, _shell.net.compromised))
		return
	var sz := _map_canvas.size
	if sz.x < 10 or sz.y < 10:
		return
	# Tactical grid
	var grid_col := Color(0.12, 0.20, 0.28, 0.45)
	for gx in 12:
		var x := sz.x * float(gx + 1) / 13.0
		_map_canvas.draw_line(Vector2(x, 0), Vector2(x, sz.y), grid_col, 1.0)
	for gy in 8:
		var y := sz.y * float(gy + 1) / 9.0
		_map_canvas.draw_line(Vector2(0, y), Vector2(sz.x, y), grid_col, 1.0)

	# Network & Transit links
	var links := [
		["northbridge", "westhaven", Color(0.25, 0.72, 0.85, 0.65)],
		["westhaven", "ironvale", Color(0.30, 0.78, 0.72, 0.65)],
		["ironvale", "blackmoor", Color(0.95, 0.45, 0.25, 0.75)],
		["northbridge", "harbor", Color(0.85, 0.30, 0.45, 0.7)],
		["harbor", "blackmoor", Color(0.98, 0.25, 0.35, 0.85)],
	]
	for lk in links:
		var a: Vector2 = CITIES[lk[0]].pos * sz
		var b: Vector2 = CITIES[lk[1]].pos * sz
		_map_canvas.draw_line(a, b, lk[2], 2.5)

	var font := ThemeDB.fallback_font
	for id in CITIES:
		var c: Dictionary = CITIES[id]
		var p: Vector2 = c.pos * sz
		var sel: bool = id == _selected
		var col: Color = c.color
		_map_canvas.draw_circle(p, 26.0 if sel else 18.0, Color(col.r, col.g, col.b, 0.22))
		_map_canvas.draw_arc(p, 26.0 if sel else 18.0, 0.0, TAU, 32, col, 2.5 if sel else 1.5)
		_map_canvas.draw_circle(p, 7.0, col)
		_map_canvas.draw_string(font, p + Vector2(-42, -26), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.96, 1.0))
		_map_canvas.draw_string(font, p + Vector2(-42, 36), c.cidr, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.65, 0.78, 0.88))

	_map_canvas.draw_string(font, Vector2(14, 24), "TACTICAL OPS MAP // CLICK A CITY NODE TO INSPECT THREAT DOSSIER", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.45, 0.86, 0.96))

func _update_dossier() -> void:
	var c: Dictionary = CITIES[_selected]
	var txt := "=== %s (%s) ===\nFaction Activity: %s\n\nHosts & Status:\n" % [c.name, c.cidr, c.group]
	if _shell:
		for h in c.hosts:
			var disc: bool = _shell.net.found.has(h)
			var comp: bool = _shell.net.compromised.has(h)
			var ips := ", ".join(PackedStringArray(_shell.net.HOSTS.get(h, {}).get("ips", [])))
			var st := "COMPROMISED" if comp else ("DISCOVERED" if disc else "UNDISCOVERED")
			txt += "  %-13s %-15s [%s]\n" % [h, ips, st]
		txt += "\nHijack Telemetry:\n" + _shell.ops.run(_shell, "ais_track", [])
	_dossier.text = txt
