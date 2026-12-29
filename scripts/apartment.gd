extends Node3D

const Action := preload("res://scripts/action.gd")
const Art := preload("res://scripts/art.gd")
const Atmosphere := preload("res://scripts/world/atmosphere.gd")
const Computer := preload("res://scripts/computer.gd")
const Materials := preload("res://scripts/materials.gd")
const Player := preload("res://scripts/player.gd")
const Settings := preload("res://scripts/settings.gd")
const Travel := preload("res://scripts/travel.gd")
const UITheme := preload("res://scripts/ui_theme.gd")

var sky_mat := ProceduralSkyMaterial.new()
var _hw_tier1 := Node3D.new()
var _hw_tier2 := Node3D.new()

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat.sky_top_color = Color(0.14, 0.34, 0.66)
	sky_mat.sky_horizon_color = Color(0.62, 0.72, 0.84)
	sky_mat.ground_bottom_color = Color(0.08, 0.09, 0.11)
	sky_mat.ground_horizon_color = Color(0.35, 0.38, 0.42)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.48
	Atmosphere.configure_environment(env)
	world.environment = env
	add_child(world)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.4, 2.72, 0.2)
	lamp.omni_range = 9.0
	lamp.light_energy = 1.3
	lamp.light_color = Color(1.0, 0.91, 0.78)
	lamp.shadow_enabled = true
	lamp.set_meta("cast_shadow", true)
	add_child(lamp)

	var ceiling_fixture := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.24
	cyl.bottom_radius = 0.30
	cyl.height = 0.07
	cyl.material = Materials.emissive(Color(1, 0.95, 0.85), Color(1.0, 0.9, 0.72), 1.65)
	ceiling_fixture.mesh = cyl
	ceiling_fixture.position = Vector3(0.4, 2.95, 0.2)
	add_child(ceiling_fixture)

	_build_room()
	_add_player()
	var travel := Travel.new()
	travel.name = "Travel"
	add_child(travel)
	Settings.apply(get_tree())

func _build_room() -> void:
	var floor_mat := Materials.wood_floor()
	var wall_mat := Materials.wall_plaster(Color(0.75, 0.73, 0.69))
	var trim_mat := Materials.flat(Color(0.16, 0.15, 0.15), 0.52)
	var steel_mat := Materials.metal(Color(0.12, 0.14, 0.17))

	_box_mat(Vector3(6, 0.2, 6), Vector3(0, -0.1, 0), floor_mat)
	_box_mat(Vector3(6, 0.2, 6), Vector3(0, 3.1, 0), Materials.wall_plaster(Color(0.84, 0.84, 0.82)))
	# East wall (+X), North wall (-Z), South wall (+Z)
	_box_mat(Vector3(0.2, 3, 6), Vector3(3.1, 1.5, 0), wall_mat)
	_box_mat(Vector3(6, 3, 0.2), Vector3(0, 1.5, -3.1), wall_mat)
	_box_mat(Vector3(6, 3, 0.2), Vector3(0, 1.5, 3.1), wall_mat)
	# West wall (-X) with recessed window cutout looking outside
	_box_mat(Vector3(0.2, 1.0, 6), Vector3(-3.1, 0.5, 0), wall_mat)
	_box_mat(Vector3(0.2, 0.7, 6), Vector3(-3.1, 2.65, 0), wall_mat)
	_box_mat(Vector3(0.2, 1.3, 2.1), Vector3(-3.1, 1.65, -1.95), wall_mat)
	_box_mat(Vector3(0.2, 1.3, 2.1), Vector3(-3.1, 1.65, 1.95), wall_mat)

	# Detailed Window Frame, Sill, Mullion & Glass
	_box_mat(Vector3(0.22, 0.06, 1.92), Vector3(-2.98, 1.01, 0), trim_mat)
	_box_mat(Vector3(0.14, 0.06, 1.85), Vector3(-3.03, 2.28, 0), trim_mat)
	_box_mat(Vector3(0.08, 1.24, 0.06), Vector3(-3.03, 1.65, -0.90), trim_mat)
	_box_mat(Vector3(0.08, 1.24, 0.06), Vector3(-3.03, 1.65, 0.90), trim_mat)
	_box_mat(Vector3(0.06, 1.24, 0.04), Vector3(-3.03, 1.65, 0.0), trim_mat)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.55, 0.78, 0.95, 0.16)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.06
	glass_mat.metallic = 0.25
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.02, 1.24, 1.8)
	gm.material = glass_mat
	glass.mesh = gm
	glass.position = Vector3(-3.05, 1.65, 0)
	add_child(glass)

	# Crown moldings, ceiling beams & baseboards
	_box_mat(Vector3(0.04, 0.12, 6), Vector3(2.98, 0.06, 0), trim_mat)
	_box_mat(Vector3(6, 0.12, 0.04), Vector3(0, 0.06, -2.98), trim_mat)
	_box_mat(Vector3(6, 0.12, 0.04), Vector3(0, 0.06, 2.98), trim_mat)
	for bz in [-1.8, 0.2, 2.0]:
		_box_mat(Vector3(5.96, 0.10, 0.14), Vector3(0, 2.95, bz), trim_mat)

	# Wall-mounted Cyber-Ops Investigation Board on North-East Wall (+X near desk)
	_box_mat(Vector3(0.04, 0.95, 1.5), Vector3(2.97, 1.65, -2.0), Materials.concrete_panel(Color(0.14, 0.16, 0.20)))
	_box_mat(Vector3(0.05, 1.02, 1.56), Vector3(2.98, 1.65, -2.0), steel_mat)
	for pin in [Vector3(2.94, 1.85, -2.4), Vector3(2.94, 1.72, -2.05), Vector3(2.94, 1.55, -1.7), Vector3(2.94, 1.45, -2.25)]:
		_box_mat(Vector3(0.02, 0.05, 0.05), pin, Materials.emissive(Color(0.2, 0.9, 1.0), Color(0.2, 0.95, 1.0), 2.2))

	# Invisible collision proxies for KayKit furniture
	_box(Vector3(1.4, 0.5, 2.2), Vector3(-2.2, 0.25, 1.6), Color(0.2, 0.3, 0.45)).get_child(0).hide()
	_box(Vector3(1.0, 0.15, 0.4), Vector3(-2.2, 0.57, 2.4), Color(0.9, 0.9, 0.9)).get_child(0).hide()
	_box(Vector3(1.6, 0.08, 0.7), Vector3(0, 0.75, -2.6), Color(0.32, 0.21, 0.13)).get_child(0).hide()
	for x in [-0.75, 0.75]:
		_box(Vector3(0.08, 0.72, 0.6), Vector3(x, 0.36, -2.6), Color(0.32, 0.21, 0.13)).get_child(0).hide()

	Art.place(self, "bed_single_A", Vector3(-2.2, 0, 1.6), Vector3(1.4, 0.85, 2.2), PI)
	Art.place(self, "table_medium_long", Vector3(0, 0, -2.6), Vector3(1.6, 0.79, 0.75))
	Art.place(self, "chair_A", Vector3(1.2, 0, -2.3), Vector3(0.55, 1.0, 0.55), -0.6)
	Art.place(self, "rug_rectangle_stripes_A", Vector3(0, 0.01, -0.8), Vector3(2.6, 0.02, 1.8))
	Art.place(self, "shelf_B_large_decorated", Vector3(2.8, 1.3, -1.0), Vector3(1.6, 0.8, 0.35), -PI / 2)
	Art.place(self, "couch", Vector3(2.45, 0, 1.2), Vector3(2.0, 0.85, 0.9), -PI / 2)
	Art.place(self, "cactus_medium_A", Vector3(-2.6, 0, -2.6), Vector3(0.45, 0.8, 0.45))

	# Detailed Workstation Desk Setup (monitor + bezel + stand + keyboard + mouse + router + coffee mug + bloom)
	var computer := Computer.new()
	computer.name = "Computer"
	_box_mat(Vector3(0.76, 0.48, 0.04), Vector3(0, 1.12, -2.76), steel_mat, computer)
	_box_mat(Vector3(0.68, 0.41, 0.01), Vector3(0, 1.12, -2.735), Materials.emissive(Color(0.05, 0.24, 0.30), Color(0.14, 0.78, 0.92), 1.6), computer)
	_box_mat(Vector3(0.08, 0.14, 0.06), Vector3(0, 0.85, -2.76), steel_mat, computer)
	_box_mat(Vector3(0.24, 0.015, 0.16), Vector3(0, 0.79, -2.74), steel_mat, computer)
	_box_mat(Vector3(0.48, 0.025, 0.17), Vector3(-0.06, 0.81, -2.45), steel_mat, computer)
	_box_mat(Vector3(0.44, 0.008, 0.02), Vector3(-0.06, 0.826, -2.45), Materials.emissive(Color(0.1, 0.4, 0.5), Color(0.2, 0.85, 0.95), 1.3), computer)
	_box_mat(Vector3(0.07, 0.025, 0.11), Vector3(0.28, 0.81, -2.45), steel_mat, computer)
	# Desk router & coffee mug
	_box_mat(Vector3(0.18, 0.04, 0.12), Vector3(0.55, 0.81, -2.65), Materials.server_chassis(), computer)
	_box_mat(Vector3(0.04, 0.012, 0.01), Vector3(0.55, 0.815, -2.585), Materials.emissive(Color(0.1, 0.9, 0.4), Color(0.2, 1.0, 0.5), 2.2), computer)
	_box_mat(Vector3(0.07, 0.09, 0.07), Vector3(-0.46, 0.835, -2.38), Materials.flat(Color(0.75, 0.72, 0.68), 0.3), computer)
	var screen_glow := OmniLight3D.new()
	screen_glow.position = Vector3(0, 1.12, -2.55)
	screen_glow.omni_range = 1.9
	screen_glow.light_energy = 0.55
	screen_glow.light_color = Color(0.22, 0.86, 0.98)
	computer.add_child(screen_glow)
	add_child(computer)

	# Hardware Tier 1: Dual-Monitor Rig
	add_child(_hw_tier1)
	var t1 := _hw_body(_hw_tier1)
	_box_mat(Vector3(0.42, 0.56, 0.04), Vector3(-0.62, 1.14, -2.68), steel_mat, t1)
	_box_mat(Vector3(0.37, 0.50, 0.01), Vector3(-0.62, 1.14, -2.655), Materials.emissive(Color(0.04, 0.22, 0.16), Color(0.16, 0.88, 0.60), 1.5), t1)
	_box_mat(Vector3(0.06, 0.18, 0.05), Vector3(-0.62, 0.85, -2.70), steel_mat, t1)

	# Hardware Tier 2: Home Security Lab Rack (PBR server chassis + LED arrays)
	add_child(_hw_tier2)
	var rack := _hw_body(_hw_tier2)
	_box_mat(Vector3(0.55, 1.35, 0.55), Vector3(-1.35, 0.675, -2.62), Materials.server_chassis(), rack)
	for sy in [0.35, 0.65, 0.95, 1.18]:
		_box_mat(Vector3(0.08, 0.025, 0.02), Vector3(-1.18, sy, -2.33), Materials.emissive(Color(0.1, 0.85, 0.4), Color(0.2, 1.0, 0.55), 2.4), rack)
		_box_mat(Vector3(0.03, 0.025, 0.02), Vector3(-1.26, sy, -2.33), Materials.emissive(Color(0.2, 0.7, 1.0), Color(0.25, 0.85, 1.0), 2.0), rack)

	# Interactive Wardrobe, Storage Locker & Couch Sit
	_interact(Vector3(0.75, 1.85, 0.45), Vector3(-2.65, 0.925, -0.55), Materials.wood_floor(), "Customize character", func(p): p.open_customizer())
	_interact(Vector3(0.7, 0.5, 0.55), Vector3(2.55, 0.25, -1.9), Materials.server_chassis(), "Open storage & profile", func(p): p.open_inventory())
	var couch_seat := _interact(Vector3(0.8, 0.2, 1.6), Vector3(2.4, 0.42, 1.2), Materials.flat(Color(0.2, 0.2, 0.2)), "Sit on couch", func(p): p.sit_at(Vector3(2.25, 0.05, 1.2), PI / 2))
	couch_seat.get_child(0).hide()

func _hw_body(parent: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	return b

func _interact(size: Vector3, pos: Vector3, mat: Material, label: String, fn: Callable) -> StaticBody3D:
	var body := Action.new()
	body.prompt = label
	body.position = pos
	add_child(body)
	var player_ref := func():
		var p := get_node_or_null("Player")
		if p:
			fn.call(p)
	body.action = player_ref
	return _box_mat(size, Vector3.ZERO, mat, body)

func refresh_hardware(tier: int) -> void:
	_hw_tier1.visible = tier >= 1
	_hw_tier2.visible = tier >= 2

func _box(size: Vector3, pos: Vector3, color: Color, body: StaticBody3D = null) -> StaticBody3D:
	return _box_mat(size, pos, Materials.flat(color), body)

func _box_mat(size: Vector3, pos: Vector3, material: Material, body: StaticBody3D = null) -> StaticBody3D:
	if body == null:
		body = StaticBody3D.new()
		add_child(body)
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = pos
	body.add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	body.add_child(collision)
	return body

func _add_player() -> void:
	var player := Player.new()
	player.name = "Player"
	player.position = Vector3(0, 0.05, 0.5)
	var hud := CanvasLayer.new()
	add_child(hud)

	# Top-right GTA-style status card
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UITheme.pill())
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_panel.offset_left = -16
	top_panel.offset_top = 14
	top_panel.offset_right = -16
	hud.add_child(top_panel)
	var status_label := Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.add_theme_font_size_override("font_size", 15)
	top_panel.add_child(status_label)

	# Subtle top-left controls hint
	var hint := Label.new()
	hint.text = "WASD Move | Shift Sprint | C Crouch | Space Jump | V 1st/3rd | P Phone | I Profile | E Interact | Esc Pause"
	hint.position = Vector2(16, 14)
	hint.modulate = Color(0.85, 0.9, 0.96, 0.72)
	hint.add_theme_font_size_override("font_size", 13)
	hud.add_child(hint)

	# Clean center dot crosshair
	var crosshair := ColorRect.new()
	crosshair.custom_minimum_size = Vector2(4, 4)
	crosshair.size = Vector2(4, 4)
	crosshair.color = Color(1, 1, 1, 0.75)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(crosshair)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	# Bottom-center interaction prompt pill
	var prompt_panel := PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", UITheme.pill(Color(0.05, 0.08, 0.12, 0.85), Color(0.28, 0.82, 0.95, 0.85)))
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_panel.offset_top = -72
	prompt_panel.offset_bottom = -28
	prompt_panel.visible = false
	hud.add_child(prompt_panel)
	var prompt_label := Label.new()
	prompt_label.add_theme_font_size_override("font_size", 16)
	prompt_panel.add_child(prompt_label)

	var jobs = get_node("Computer").desktop.shell.jobs
	var refresh := func(text: String):
		status_label.text = jobs.hud()
		prompt_panel.visible = not text.is_empty()
		prompt_label.text = text
		crosshair.color = Color(0.3, 0.9, 1.0, 0.95) if not text.is_empty() else Color(1, 1, 1, 0.7)
	refresh.call("")
	player.prompt_changed.connect(refresh)
	add_child(player)
	refresh_hardware(int(player.profile.data.get("hardware_tier", 0)))
