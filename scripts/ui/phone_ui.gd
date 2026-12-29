extends CanvasLayer
## Interactive Smartphone [P]: Contacts, Banking, News, Skills, Hacking Groups, and Tactical Map.

const UITheme := preload("res://scripts/ui_theme.gd")

var _title := Label.new()
var _body := RichTextLabel.new()
var _jobs = null
var _skills = null
var _travel = null
var _groups = null

func _ready() -> void:
	layer = 4
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	add_child(center)

	var phone := PanelContainer.new()
	phone.custom_minimum_size = Vector2(390, 540)
	center.add_child(phone)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	phone.add_child(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	_title.text = "BLACKTRACE PHONE"
	_title.add_theme_font_size_override("font_size", 17)
	_title.modulate = Color(0.35, 0.88, 1.0)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.pressed.connect(toggle.bind(false))
	top.add_child(close_btn)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 4)
	root.add_child(nav)
	for app in [["Bank", _show_bank], ["Contacts", _show_contacts], ["News", _show_news], ["Groups", _show_groups], ["Skills", _show_skills], ["Map", _show_map]]:
		var b := Button.new()
		b.text = app[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(app[1])
		nav.add_child(b)

	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.selection_enabled = true
	root.add_child(_body)

func bind_systems(jobs_ref, skills_ref, travel_ref, groups_ref = null) -> void:
	_jobs = jobs_ref
	_skills = skills_ref
	_travel = travel_ref
	_groups = groups_ref

func toggle(show_state: bool) -> void:
	visible = show_state
	if visible:
		_show_bank()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _show_bank() -> void:
	_title.text = "PHONE — BANKING"
	if _jobs == null:
		return
	var rank_str: String = _skills.rank(_jobs.rep) if _skills else "Researcher"
	_body.text = "Account: Trace\nBalance: $%d\nReputation: %d (%s)\nContracts Done: %d / %d\n\nTip: Use 'report' for story contracts or 'bounty' for endless procedural jobs." % [_jobs.money, _jobs.rep, rank_str, _jobs.done, _jobs.JOBS.size()]

func _show_contacts() -> void:
	_title.text = "PHONE — CONTACTS"
	_body.text = "1. Maya Rao (Northbridge Bakery)\n   'Check your mail for portal audits.'\n\n2. Dr. Sen (Westhaven University)\n   'Forensics, database traces & rail SCADA.'\n\n3. Mr. Kade (Ironvale Capital)\n   'Corporate audits & BGP exchange security.'\n\n4. Rook (Blackmoor)\n   'Nullgate is active around the Freight Yard.'\n\n5. Alex Lin (Northbridge Courtyard)\n   'Monitor #harbor-ghost at NetPulse Cafe.'"

func _show_news() -> void:
	_title.text = "PHONE — LOCAL NEWS"
	if _jobs:
		var idx: int = maxi(_jobs.day - 1, 0) % _jobs.NEWS.size()
		_body.text = "Day %d Headline:\n%s\n\nActive Objective:\n%s" % [_jobs.day, _jobs.NEWS[idx], _jobs.hud()]

func _show_groups() -> void:
	_title.text = "PHONE — GROUP INTEL"
	if _groups:
		_body.text = _groups.list_channels()
	else:
		_body.text = "Open your computer's Groups tab or run 'comms' in Terminal."

func _show_skills() -> void:
	_title.text = "PHONE — SKILLS & HEAT"
	if _skills:
		_body.text = _skills.summary()

func _show_map() -> void:
	_title.text = "PHONE — TACTICAL MAP"
	var loc: String = _travel.NAMES.get(_travel.zone, "Unknown") if _travel else "Northbridge"
	_body.text = "Current Location: %s\n\nCity & Tactical Subnet Map:\n- Northbridge (10.10.0.0/24): Home, NetPulse, web01, shop01, win01, relay-nb01\n- Westhaven   (10.20.0.0/24): University, Forensics Lab, db01\n- Ironvale    (10.30.0.0/24): Capital Tower, Tech Shop, mail01, bgp-edge01\n- Blackmoor   (10.40.0.0/24): Freight Yard, gw-blackmoor, freight01, sdr-tower02, vault01\n- Transit/C2  (10.50.0.0/24): dispatch01 (BT-409), c2-hydra, scada-win02\n\nTransit: Train, Intercity Bus ($12), Taxi ($25), Car" % loc
