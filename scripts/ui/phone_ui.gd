extends CanvasLayer
## Interactive Smartphone [P]: Contacts, Banking, News, Skills, and Map.

const UITheme := preload("res://scripts/ui_theme.gd")

var _title := Label.new()
var _body := RichTextLabel.new()
var _jobs = null
var _skills = null
var _travel = null

func _ready() -> void:
	layer = 4
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	add_child(center)

	var phone := PanelContainer.new()
	phone.custom_minimum_size = Vector2(360, 520)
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
	for app in [["Bank", _show_bank], ["Contacts", _show_contacts], ["News", _show_news], ["Skills", _show_skills], ["Map", _show_map]]:
		var b := Button.new()
		b.text = app[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(app[1])
		nav.add_child(b)

	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.selection_enabled = true
	root.add_child(_body)

func bind_systems(jobs_ref, skills_ref, travel_ref) -> void:
	_jobs = jobs_ref
	_skills = skills_ref
	_travel = travel_ref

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
	_body.text = "Account: Trace\nBalance: $%d\nReputation: %d (%s)\nContracts Done: %d / 12\n\nTip: Complete contracts via 'report' in Terminal to earn payouts." % [_jobs.money, _jobs.rep, rank_str, _jobs.done]

func _show_contacts() -> void:
	_title.text = "PHONE — CONTACTS"
	_body.text = "1. Maya Rao (Northbridge Bakery)\n   'Check your mail for portal audits.'\n\n2. Dr. Sen (Westhaven University)\n   'Forensics & database traces.'\n\n3. Mr. Kade (Ironvale Capital)\n   'Corporate security reviews.'\n\n4. Rook (Blackmoor)\n   'Keep an eye on your own machine.'\n\n5. Alex Lin (Northbridge Courtyard)\n   'Try NetPulse Internet Cafe terminals.'"

func _show_news() -> void:
	_title.text = "PHONE — LOCAL NEWS"
	if _jobs:
		var idx: int = maxi(_jobs.day - 1, 0) % _jobs.NEWS.size()
		_body.text = "Day %d Headline:\n%s\n\nActive Objective:\n%s" % [_jobs.day, _jobs.NEWS[idx], _jobs.hud()]

func _show_skills() -> void:
	_title.text = "PHONE — SKILLS & HEAT"
	if _skills:
		_body.text = _skills.summary()

func _show_map() -> void:
	_title.text = "PHONE — CITY TRANSIT"
	var loc: String = _travel.NAMES.get(_travel.zone, "Unknown") if _travel else "Northbridge"
	_body.text = "Current Location: %s\n\nCity & Grey Hack Subnet Map:\n- Northbridge (10.10.0.0/24): Home, Cafe, NetPulse, web01, shop01, win01\n- Westhaven   (10.20.0.0/24): University, Forensics Lab, db01\n- Ironvale    (10.30.0.0/24): Capital Tower, Tech Shop, mail01\n- Blackmoor   (10.40.0.0/24): Freight Yard, gw-blackmoor, freight01, vault01\n\nTransit: Train, Intercity Bus ($12), Taxi ($25), Car" % loc
