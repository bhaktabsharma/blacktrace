extends RefCounted
## Expands Northbridge into a multi-neighborhood explorable 3D district:
## Main Boulevard + East Commercial/Cafe Avenue + West Residential Courtyard.

const Art := preload("res://scripts/art.gd")
const CityBuilder := preload("res://scripts/world/city_builder.gd")
const Materials := preload("res://scripts/materials.gd")
const WaterMat := preload("res://scripts/world/water_mat.gd")

static func build(city: Node3D, buy_coffee_fn: Callable, open_pc_fn: Callable, talk_fn: Callable, action_fn: Callable) -> void:
	# East Cross-Street & Park Plaza (X = +12 to +34)
	CityBuilder.box(city, Vector3(24, 0.2, 8.0), Vector3(23, -0.1, 2.0), Materials.asphalt())
	CityBuilder.box(city, Vector3(24, 0.28, 8.0), Vector3(23, -0.06, -6.0), Materials.sidewalk())
	CityBuilder.box(city, Vector3(24, 0.28, 8.0), Vector3(23, -0.06, 10.0), Materials.sidewalk())
	# Boundary walls for East Avenue (north & south; east opens to the riverfront pier)
	CityBuilder.box(city, Vector3(24, 4.2, 0.4), Vector3(23.0, 2.1, -10.2), Materials.wall_plaster(Color(0.35, 0.32, 0.30)))
	CityBuilder.box(city, Vector3(24, 4.2, 0.4), Vector3(23.0, 2.1, 14.2), Materials.wall_plaster(Color(0.35, 0.32, 0.30)))

	# Park Plaza (X = 16..22, Z = -9..-3)
	CityBuilder.box(city, Vector3(6.0, 0.04, 6.0), Vector3(18.5, 0.09, -6.2), Materials.flat(Color(0.18, 0.34, 0.17), 0.92))
	CityBuilder.add_tree(city, Vector3(16.5, 0.08, -8.2))
	CityBuilder.add_tree(city, Vector3(20.5, 0.08, -8.2))
	Art.place(city, "bench", Vector3(18.5, 0.08, -4.5), Vector3(1.6, 0.8, 0.6))
	CityBuilder.box(city, Vector3(1.4, 1.1, 1.4), Vector3(18.5, 0.65, -6.5), Materials.sidewalk())

	# Walk-in Interior 1: Northbridge Cafe (X = 25..33, Z = -9.5..-3.0, doorway facing +Z)
	_build_interior_shell(city, Vector3(29.0, 0.08, -6.2), Vector3(7.5, 3.2, 6.0), Color(0.58, 0.45, 0.36), true)
	CityBuilder.sign3d(city, "Northbridge Cafe", Vector3(29.0, 2.9, -3.05), 0.008)
	CityBuilder.box(city, Vector3(3.2, 1.0, 0.7), Vector3(29.0, 0.58, -7.8), Materials.wood_floor())
	action_fn.call(city, Vector3(0.6, 0.5, 0.5), Vector3(29.0, 1.33, -7.8), Color(0.25, 0.16, 0.12), "Buy espresso ($8)", buy_coffee_fn)
	Art.place(city, "chair_A", Vector3(27.0, 0.08, -5.2), Vector3(0.55, 1.0, 0.55), 0.4)
	Art.place(city, "chair_A", Vector3(31.0, 0.08, -5.2), Vector3(0.55, 1.0, 0.55), -0.4)

	# Walk-in Interior 2: NetPulse Internet Cafe (X = 25..33, Z = 6.5..13.0, doorway facing -Z)
	_build_interior_shell(city, Vector3(29.0, 0.08, 9.8), Vector3(7.5, 3.2, 6.0), Color(0.20, 0.24, 0.30), false)
	CityBuilder.sign3d(city, "NetPulse Internet Cafe", Vector3(29.0, 2.9, 6.65), 0.008)
	CityBuilder.box(city, Vector3(4.5, 0.78, 0.8), Vector3(29.0, 0.47, 11.4), Materials.metal(Color(0.14, 0.16, 0.20)))
	for tx in [27.5, 29.0, 30.5]:
		CityBuilder.visual_box(city, Vector3(0.7, 0.45, 0.04), Vector3(tx, 1.12, 11.6), Materials.metal(Color(0.08, 0.09, 0.11)))
		CityBuilder.visual_box(city, Vector3(0.64, 0.39, 0.01), Vector3(tx, 1.12, 11.57), Materials.emissive(Color(0.05, 0.25, 0.3), Color(0.18, 0.78, 0.92), 1.4))
	action_fn.call(city, Vector3(0.8, 0.6, 0.5), Vector3(29.0, 1.12, 11.5), Color(0.1, 0.4, 0.5), "Use public terminal", open_pc_fn).get_child(0).hide()

	# West Residential Courtyard & Alley (X = -12 to -28, Z = -4 to +10)
	CityBuilder.box(city, Vector3(16, 0.28, 16.0), Vector3(-20.0, -0.06, 2.0), Materials.sidewalk())
	CityBuilder.box(city, Vector3(0.4, 4.2, 16.4), Vector3(-28.0, 2.1, 2.0), Materials.wall_plaster(Color(0.42, 0.36, 0.34)))
	CityBuilder.box(city, Vector3(16.4, 4.2, 0.4), Vector3(-20.0, 2.1, -6.2), Materials.wall_plaster(Color(0.42, 0.36, 0.34)))
	CityBuilder.box(city, Vector3(16.4, 4.2, 0.4), Vector3(-20.0, 2.1, 10.2), Materials.wall_plaster(Color(0.42, 0.36, 0.34)))
	Art.place(city, "building_B", Vector3(-24.0, 0.08, -2.0), Vector3(6.5, 6.0, 4.5), PI / 2)
	Art.place(city, "bench", Vector3(-18.0, 0.08, 6.5), Vector3(1.6, 0.8, 0.6), PI)
	CityBuilder.add_tree(city, Vector3(-16.5, 0.08, -3.5))
	CityBuilder.add_tree(city, Vector3(-22.5, 0.08, 6.5))

	# Riverfront Pier & Shimmering Water Canal (X = 35..65)
	CityBuilder.box(city, Vector3(0.5, 1.1, 26), Vector3(34.8, 0.55, 2.0), Materials.sidewalk())
	var water_mesh := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(36.0, 44.0)
	wp.material = WaterMat.create()
	water_mesh.mesh = wp
	water_mesh.position = Vector3(53.0, -0.15, 2.0)
	city.add_child(water_mesh)
	# Distant hillside / skyline silhouette across the water
	for h_i in 5:
		var hx := 76.0 + (h_i % 2) * 8.0
		var hz := -22.0 + h_i * 11.0
		var hh := 10.0 + (h_i % 3) * 5.0
		CityBuilder.visual_box(city, Vector3(12.0, hh, 14.0), Vector3(hx, hh * 0.4, hz), Materials.flat(Color(0.14, 0.20, 0.18), 0.95))

	# Independent Researcher NPC in West Courtyard
	CityBuilder.sign3d(city, "Alex Lin", Vector3(-19.0, 2.35, 3.0), 0.007)
	var alex: StaticBody3D = action_fn.call(city, Vector3(0.55, 1.7, 0.4), Vector3(-19.0, 0.93, 3.0), Color(0.26, 0.42, 0.52), "Talk to Alex Lin", talk_fn.bind("Alex Lin"))
	alex.get_child(0).hide()
	CityBuilder.add_npc_body(alex, Color(0.26, 0.42, 0.52))

static func _build_interior_shell(city: Node3D, center: Vector3, size: Vector3, tint: Color, door_plus_z: bool) -> void:
	var wall := Materials.wall_plaster(tint)
	var hw := size.x * 0.5
	var hd := size.z * 0.5
	var h := size.y
	# Roof + back wall + side walls
	CityBuilder.box(city, Vector3(size.x, 0.2, size.z), center + Vector3(0, h, 0), wall)
	var back_z := -hd if door_plus_z else hd
	var front_z := hd if door_plus_z else -hd
	CityBuilder.box(city, Vector3(size.x, h, 0.2), center + Vector3(0, h * 0.5, back_z), wall)
	CityBuilder.box(city, Vector3(0.2, h, size.z), center + Vector3(-hw, h * 0.5, 0), wall)
	CityBuilder.box(city, Vector3(0.2, h, size.z), center + Vector3(hw, h * 0.5, 0), wall)
	# Front wall with 2.2m centered doorway
	var wing := (size.x - 2.2) * 0.5
	CityBuilder.box(city, Vector3(wing, h, 0.2), center + Vector3(-hw + wing * 0.5, h * 0.5, front_z), wall)
	CityBuilder.box(city, Vector3(wing, h, 0.2), center + Vector3(hw - wing * 0.5, h * 0.5, front_z), wall)
	CityBuilder.box(city, Vector3(2.2, 0.8, 0.2), center + Vector3(0, h - 0.4, front_z), wall)
	var light := OmniLight3D.new()
	light.position = center + Vector3(0, h - 0.35, 0)
	light.omni_range = 7.5
	light.light_energy = 1.15
	light.light_color = Color(1.0, 0.92, 0.8) if door_plus_z else Color(0.65, 0.88, 1.0)
	city.add_child(light)
