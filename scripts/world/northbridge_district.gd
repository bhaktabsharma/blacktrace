extends RefCounted
## Multi-neighborhood Northbridge district with detailed brick/glass architecture, neon signs,
## park fountain, cyber cafe, and planar-reflective riverfront canal.

const Art := preload("res://scripts/art.gd")
const CityBuilder := preload("res://scripts/world/city_builder.gd")
const Materials := preload("res://scripts/materials.gd")
const WaterMat := preload("res://scripts/world/water_mat.gd")

static func build(city: Node3D, buy_coffee_fn: Callable, open_pc_fn: Callable, talk_fn: Callable, action_fn: Callable, road_mat: Material = null, refl_rig = null) -> void:
	# East Cross-Street & Park Plaza (X = +12 to +34)
	var east_road_mat := road_mat if road_mat else Materials.asphalt()
	var road_body := CityBuilder.box(city, Vector3(24, 0.2, 8.0), Vector3(23, -0.1, 2.0), east_road_mat)
	if road_mat:
		(road_body.get_child(0) as MeshInstance3D).layers = 2
	CityBuilder.box(city, Vector3(24, 0.28, 8.0), Vector3(23, -0.06, -6.0), Materials.sidewalk())
	CityBuilder.box(city, Vector3(24, 0.28, 8.0), Vector3(23, -0.06, 10.0), Materials.sidewalk())
	# Raised granite curbs & bollards
	CityBuilder.box(city, Vector3(24, 0.14, 0.22), Vector3(23, 0.08, -2.05), Materials.concrete_panel(Color(0.45, 0.46, 0.49)))
	CityBuilder.box(city, Vector3(24, 0.14, 0.22), Vector3(23, 0.08, 6.05), Materials.concrete_panel(Color(0.45, 0.46, 0.49)))
	for bx in [15.5, 22.0, 29.0, 34.0]:
		CityBuilder.add_bollard(city, Vector3(bx, 0.08, -2.35))
		CityBuilder.add_bollard(city, Vector3(bx, 0.08, 6.35))

	# Boundary walls with brick PBR facades
	CityBuilder.box(city, Vector3(24, 4.4, 0.4), Vector3(23.0, 2.2, -10.2), Materials.brick_facade(Color(0.40, 0.24, 0.22)))
	CityBuilder.box(city, Vector3(24, 4.4, 0.4), Vector3(23.0, 2.2, 14.2), Materials.brick_facade(Color(0.32, 0.30, 0.34)))

	# Park Plaza (X = 16..22, Z = -9..-3) with stone water fountain
	CityBuilder.box(city, Vector3(6.0, 0.04, 6.0), Vector3(18.5, 0.09, -6.2), Materials.flat(Color(0.15, 0.30, 0.15), 0.92))
	CityBuilder.add_tree(city, Vector3(16.5, 0.08, -8.2))
	CityBuilder.add_tree(city, Vector3(20.5, 0.08, -8.2))
	Art.place(city, "bench", Vector3(18.5, 0.08, -4.5), Vector3(1.6, 0.8, 0.6))
	CityBuilder.box(city, Vector3(2.0, 0.55, 2.0), Vector3(18.5, 0.35, -6.5), Materials.marble_tile(Color(0.65, 0.67, 0.70)))
	CityBuilder.visual_cyl(city, 0.25, 0.35, 1.0, Vector3(18.5, 0.9, -6.5), Materials.marble_tile(Color(0.70, 0.72, 0.74)))
	var fwater := MeshInstance3D.new()
	var fw_m := PlaneMesh.new()
	fw_m.size = Vector2(1.6, 1.6)
	var fw_mat := WaterMat.create()
	if refl_rig:
		refl_rig.register_material(fw_mat)
	fw_m.material = fw_mat
	fwater.mesh = fw_m
	fwater.position = Vector3(18.5, 0.64, -6.5)
	fwater.layers = 2
	city.add_child(fwater)

	# Walk-in Interior 1: Northbridge Cafe (brick shell + awning + neon sign + espresso counter)
	_build_interior_shell(city, Vector3(29.0, 0.08, -6.2), Vector3(7.5, 3.2, 6.0), Materials.brick_facade(Color(0.50, 0.34, 0.28)), true)
	CityBuilder.visual_box(city, Vector3(7.2, 0.28, 0.9), Vector3(29.0, 2.65, -2.85), Materials.flat(Color(0.55, 0.16, 0.14), 0.75))
	CityBuilder.visual_box(city, Vector3(3.6, 0.38, 0.12), Vector3(29.0, 3.05, -2.98), Materials.emissive(Color(0.95, 0.55, 0.2), Color(1.0, 0.65, 0.22), 2.1))
	CityBuilder.sign3d(city, "Northbridge Cafe", Vector3(29.0, 3.05, -2.90), 0.007, Color(1.0, 0.92, 0.75))
	CityBuilder.box(city, Vector3(3.2, 1.0, 0.7), Vector3(29.0, 0.58, -7.8), Materials.wood_floor())
	action_fn.call(city, Vector3(0.6, 0.5, 0.5), Vector3(29.0, 1.33, -7.8), Color(0.25, 0.16, 0.12), "Buy espresso ($8)", buy_coffee_fn)
	Art.place(city, "chair_A", Vector3(27.0, 0.08, -5.2), Vector3(0.55, 1.0, 0.55), 0.4)
	Art.place(city, "chair_A", Vector3(31.0, 0.08, -5.2), Vector3(0.55, 1.0, 0.55), -0.4)

	# Walk-in Interior 2: NetPulse Internet Cafe (concrete/glass + cyan neon + server rack)
	_build_interior_shell(city, Vector3(29.0, 0.08, 9.8), Vector3(7.5, 3.2, 6.0), Materials.concrete_panel(Color(0.18, 0.22, 0.28)), false)
	CityBuilder.visual_box(city, Vector3(4.2, 0.36, 0.12), Vector3(29.0, 2.95, 6.62), Materials.emissive(Color(0.1, 0.75, 0.95), Color(0.15, 0.88, 1.0), 2.4))
	CityBuilder.sign3d(city, "NetPulse Internet Cafe", Vector3(29.0, 2.95, 6.54), 0.007, Color(0.75, 0.96, 1.0))
	CityBuilder.box(city, Vector3(4.5, 0.78, 0.8), Vector3(29.0, 0.47, 11.4), Materials.server_chassis())
	CityBuilder.box(city, Vector3(0.7, 1.6, 0.6), Vector3(26.1, 0.88, 11.4), Materials.server_chassis())
	CityBuilder.visual_box(city, Vector3(0.15, 0.8, 0.04), Vector3(26.1, 1.0, 11.09), Materials.emissive(Color(0.1, 0.9, 0.5), Color(0.15, 1.0, 0.6), 2.2))
	for tx in [27.5, 29.0, 30.5]:
		CityBuilder.visual_box(city, Vector3(0.7, 0.45, 0.04), Vector3(tx, 1.12, 11.6), Materials.metal(Color(0.08, 0.09, 0.11)))
		CityBuilder.visual_box(city, Vector3(0.64, 0.39, 0.01), Vector3(tx, 1.12, 11.57), Materials.emissive(Color(0.05, 0.25, 0.3), Color(0.18, 0.85, 1.0), 1.8))
	action_fn.call(city, Vector3(0.8, 0.6, 0.5), Vector3(29.0, 1.12, 11.5), Color(0.1, 0.4, 0.5), "Use public terminal", open_pc_fn).get_child(0).hide()

	# West Residential Courtyard & Alley (X = -12 to -28, Z = -4 to +10)
	CityBuilder.box(city, Vector3(16, 0.28, 16.0), Vector3(-20.0, -0.06, 2.0), Materials.sidewalk())
	CityBuilder.box(city, Vector3(0.4, 4.4, 16.4), Vector3(-28.0, 2.2, 2.0), Materials.brick_facade(Color(0.42, 0.32, 0.30)))
	CityBuilder.box(city, Vector3(16.4, 4.4, 0.4), Vector3(-20.0, 2.2, -6.2), Materials.brick_facade(Color(0.42, 0.32, 0.30)))
	CityBuilder.box(city, Vector3(16.4, 4.4, 0.4), Vector3(-20.0, 2.2, 10.2), Materials.brick_facade(Color(0.42, 0.32, 0.30)))
	Art.place(city, "building_B", Vector3(-24.0, 0.08, -2.0), Vector3(6.5, 6.0, 4.5), PI / 2)
	Art.place(city, "bench", Vector3(-18.0, 0.08, 6.5), Vector3(1.6, 0.8, 0.6), PI)
	CityBuilder.add_tree(city, Vector3(-16.5, 0.08, -3.5))
	CityBuilder.add_tree(city, Vector3(-22.5, 0.08, 6.5))

	# Riverfront Pier & Planar-Reflective Water Canal (X = 35..65)
	CityBuilder.box(city, Vector3(0.6, 1.1, 26), Vector3(34.8, 0.55, 2.0), Materials.concrete_panel(Color(0.36, 0.38, 0.42)))
	for rz in range(-10, 14, 4):
		CityBuilder.add_bollard(city, Vector3(34.4, 0.08, float(rz)))
	var water_mesh := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(36.0, 46.0)
	var w_mat := WaterMat.create()
	if refl_rig:
		refl_rig.register_material(w_mat)
	wp.material = w_mat
	water_mesh.mesh = wp
	water_mesh.position = Vector3(53.0, -0.05, 2.0)
	water_mesh.layers = 2
	city.add_child(water_mesh)

	# Distant Skyline Towers across the water with lit emissive glass windows
	for h_i in 5:
		var hx := 76.0 + (h_i % 2) * 8.0
		var hz := -22.0 + h_i * 11.0
		var hh := 12.0 + (h_i % 3) * 6.0
		CityBuilder.detailed_building(city, Vector3(hx, 0.0, hz), Vector3(10.0, hh, 11.0), Materials.concrete_panel(Color(0.14, 0.17, 0.22)), Color(0.25, 0.65, 0.85), Color(0.2, 0.75, 0.9))

	# Independent Researcher NPC in West Courtyard
	CityBuilder.sign3d(city, "Alex Lin", Vector3(-19.0, 2.35, 3.0), 0.007)
	var alex: StaticBody3D = action_fn.call(city, Vector3(0.55, 1.7, 0.4), Vector3(-19.0, 0.93, 3.0), Color(0.26, 0.42, 0.52), "Talk to Alex Lin", talk_fn.bind("Alex Lin"))
	alex.get_child(0).hide()
	alex.add_to_group("named_npc")
	CityBuilder.add_npc_body(alex, Color(0.26, 0.42, 0.52))

static func _build_interior_shell(city: Node3D, center: Vector3, size: Vector3, wall: Material, door_plus_z: bool) -> void:
	var hw := size.x * 0.5
	var hd := size.z * 0.5
	var h := size.y
	CityBuilder.box(city, Vector3(size.x, 0.2, size.z), center + Vector3(0, h, 0), wall)
	var back_z := -hd if door_plus_z else hd
	var front_z := hd if door_plus_z else -hd
	CityBuilder.box(city, Vector3(size.x, h, 0.2), center + Vector3(0, h * 0.5, back_z), wall)
	CityBuilder.box(city, Vector3(0.2, h, size.z), center + Vector3(-hw, h * 0.5, 0), wall)
	CityBuilder.box(city, Vector3(0.2, h, size.z), center + Vector3(hw, h * 0.5, 0), wall)
	var wing := (size.x - 2.2) * 0.5
	CityBuilder.box(city, Vector3(wing, h, 0.2), center + Vector3(-hw + wing * 0.5, h * 0.5, front_z), wall)
	CityBuilder.box(city, Vector3(wing, h, 0.2), center + Vector3(hw - wing * 0.5, h * 0.5, front_z), wall)
	CityBuilder.box(city, Vector3(2.2, 0.8, 0.2), center + Vector3(0, h - 0.4, front_z), wall)
	var light := OmniLight3D.new()
	light.position = center + Vector3(0, h - 0.35, 0)
	light.omni_range = 8.0
	light.light_energy = 1.25
	light.light_color = Color(1.0, 0.92, 0.8) if door_plus_z else Color(0.55, 0.88, 1.0)
	city.add_child(light)
