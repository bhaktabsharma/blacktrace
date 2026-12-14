extends RefCounted
## Distinct architectural landmarks for Westhaven, Ironvale, and Blackmoor.

const Art := preload("res://scripts/art.gd")
const CityBuilder := preload("res://scripts/world/city_builder.gd")
const Materials := preload("res://scripts/materials.gd")

static func build(id: String, city: Node3D, open_pc_fn: Callable, action_fn: Callable) -> void:
	match id:
		"westhaven":
			# University Campus Arch & Forensics Lab Terminal
			CityBuilder.box(city, Vector3(0.5, 4.2, 0.5), Vector3(-6.2, 2.1, -6.0), Materials.wall_plaster(Color(0.68, 0.65, 0.60)))
			CityBuilder.box(city, Vector3(0.5, 4.2, 0.5), Vector3(-2.8, 2.1, -6.0), Materials.wall_plaster(Color(0.68, 0.65, 0.60)))
			CityBuilder.box(city, Vector3(4.2, 0.6, 0.6), Vector3(-4.5, 4.1, -6.0), Materials.wall_plaster(Color(0.52, 0.30, 0.28)))
			CityBuilder.sign3d(city, "Westhaven University", Vector3(-4.5, 4.8, -6.0), 0.008)
			CityBuilder.add_tree(city, Vector3(-7.5, 0.08, -2.5))
			CityBuilder.add_tree(city, Vector3(7.5, 0.08, 6.5))
			# Campus Forensics Terminal
			CityBuilder.visual_box(city, Vector3(0.7, 0.45, 0.04), Vector3(7.5, 1.12, -2.5), Materials.metal(Color(0.1, 0.12, 0.14)))
			CityBuilder.visual_box(city, Vector3(0.64, 0.39, 0.01), Vector3(7.5, 1.12, -2.47), Materials.emissive(Color(0.05, 0.25, 0.3), Color(0.2, 0.85, 0.95), 1.4))
			action_fn.call(city, Vector3(0.8, 0.9, 0.6), Vector3(7.5, 0.95, -2.5), Color(0.1, 0.4, 0.5), "Use forensics lab terminal", open_pc_fn).get_child(0).hide()
		"ironvale":
			# High-rise Corporate Tower with glowing glass accents
			CityBuilder.box(city, Vector3(5.5, 18.0, 5.5), Vector3(11.5, 9.0, -8.0), Materials.metal(Color(0.16, 0.20, 0.26)))
			for fy in [4.0, 8.0, 12.0, 15.5]:
				CityBuilder.visual_box(city, Vector3(5.6, 0.35, 5.6), Vector3(11.5, fy, -8.0), Materials.emissive(Color(0.1, 0.4, 0.5), Color(0.25, 0.78, 0.95), 1.3))
			CityBuilder.sign3d(city, "Ironvale Capital Tower", Vector3(8.5, 4.5, -8.0), 0.008)
		"blackmoor":
			# Industrial Shipping Containers & Smokestack Beacon
			var c_red := Materials.metal(Color(0.48, 0.16, 0.14))
			var c_blue := Materials.metal(Color(0.16, 0.26, 0.38))
			CityBuilder.box(city, Vector3(2.4, 2.5, 5.8), Vector3(-9.0, 1.25, 0.5), c_red)
			CityBuilder.box(city, Vector3(2.4, 2.5, 5.8), Vector3(-9.0, 3.75, 0.5), c_blue)
			CityBuilder.box(city, Vector3(1.6, 14.0, 1.6), Vector3(10.5, 7.0, 8.0), Materials.metal(Color(0.22, 0.22, 0.24)))
			CityBuilder.visual_box(city, Vector3(0.4, 0.4, 0.4), Vector3(10.5, 14.2, 8.0), Materials.emissive(Color(0.9, 0.1, 0.1), Color(1.0, 0.15, 0.15), 2.4))
			CityBuilder.sign3d(city, "Blackmoor Freight Yard", Vector3(-8.5, 5.5, 0.5), 0.008)
