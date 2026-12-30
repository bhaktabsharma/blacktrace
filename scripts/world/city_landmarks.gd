extends RefCounted
## Detailed architectural landmarks & city intelligence terminals for Westhaven, Ironvale, and Blackmoor.

const Art := preload("res://scripts/art.gd")
const CityBuilder := preload("res://scripts/world/city_builder.gd")
const Materials := preload("res://scripts/materials.gd")

static func build(id: String, city: Node3D, open_pc_fn: Callable, action_fn: Callable) -> void:
	match id:
		"westhaven":
			# University Stone Colonnade Arch, Observatory Dome & Forensics Glass Pavilion
			var stone := Materials.concrete_panel(Color(0.66, 0.63, 0.58))
			var roof_brick := Materials.brick_facade(Color(0.48, 0.26, 0.24))
			CityBuilder.box(city, Vector3(0.55, 4.4, 0.55), Vector3(-6.2, 2.2, -6.0), stone)
			CityBuilder.box(city, Vector3(0.55, 4.4, 0.55), Vector3(-2.8, 2.2, -6.0), stone)
			CityBuilder.box(city, Vector3(4.6, 0.7, 0.75), Vector3(-4.5, 4.25, -6.0), roof_brick)
			CityBuilder.visual_box(city, Vector3(4.8, 0.16, 0.9), Vector3(-4.5, 4.65, -6.0), stone)
			CityBuilder.sign3d(city, "Westhaven University", Vector3(-4.5, 5.1, -6.0), 0.008)
			# Campus Forensics Glass Pavilion + Observatory Spire
			CityBuilder.detailed_building(city, Vector3(11.8, 0.08, -2.5), Vector3(5.0, 9.0, 7.0), stone, Color(0.25, 0.85, 0.95), Color(0.22, 0.85, 0.95))
			CityBuilder.add_tree(city, Vector3(-7.5, 0.08, -2.5))
			CityBuilder.add_tree(city, Vector3(7.5, 0.08, 6.5))
			# Campus Forensics Terminal
			CityBuilder.visual_box(city, Vector3(0.95, 0.85, 0.55), Vector3(7.5, 0.45, -2.5), Materials.server_chassis())
			CityBuilder.visual_box(city, Vector3(0.7, 0.45, 0.04), Vector3(7.5, 1.12, -2.5), Materials.metal(Color(0.1, 0.12, 0.14)))
			CityBuilder.visual_box(city, Vector3(0.64, 0.39, 0.01), Vector3(7.5, 1.12, -2.47), Materials.emissive(Color(0.05, 0.25, 0.3), Color(0.2, 0.88, 1.0), 1.8))
			action_fn.call(city, Vector3(0.8, 0.9, 0.6), Vector3(7.5, 0.95, -2.5), Color(0.1, 0.4, 0.5), "Use forensics lab terminal", open_pc_fn).get_child(0).hide()
		"ironvale":
			# Stepped High-Rise Corporate Tower with Curtain-Wall Glass, Rooftop Helipad & Aviation Beacon
			var tower_metal := Materials.metal(Color(0.15, 0.19, 0.25))
			var curtain := Materials.glass_curtain(Color(0.06, 0.14, 0.22), Color(0.25, 0.78, 0.98), 0.95)
			CityBuilder.box(city, Vector3(5.6, 18.0, 5.6), Vector3(11.5, 9.0, -8.0), tower_metal)
			CityBuilder.visual_box(city, Vector3(5.72, 16.4, 5.4), Vector3(11.5, 9.2, -8.0), curtain)
			CityBuilder.box(city, Vector3(3.8, 4.0, 3.8), Vector3(11.5, 20.0, -8.0), tower_metal)
			CityBuilder.visual_cyl(city, 0.06, 0.12, 4.0, Vector3(11.5, 24.0, -8.0), tower_metal)
			CityBuilder.visual_box(city, Vector3(0.32, 0.32, 0.32), Vector3(11.5, 26.1, -8.0), Materials.emissive(Color(0.9, 0.2, 0.2), Color(1.0, 0.2, 0.2), 2.8))
			for fy in [4.0, 8.0, 12.0, 15.5]:
				CityBuilder.visual_box(city, Vector3(5.82, 0.32, 5.82), Vector3(11.5, fy, -8.0), Materials.emissive(Color(0.1, 0.4, 0.55), Color(0.25, 0.82, 1.0), 1.6))
			CityBuilder.sign3d(city, "Ironvale Capital Tower", Vector3(8.5, 4.5, -8.0), 0.008)
			# Ironvale Exchange Terminal Kiosk
			CityBuilder.visual_box(city, Vector3(0.85, 1.2, 0.55), Vector3(7.6, 0.65, 2.5), Materials.server_chassis())
			CityBuilder.visual_box(city, Vector3(0.60, 0.38, 0.02), Vector3(7.6, 1.02, 2.21), Materials.emissive(Color(0.08, 0.25, 0.32), Color(0.22, 0.88, 1.0), 1.8))
			action_fn.call(city, Vector3(0.9, 1.2, 0.6), Vector3(7.6, 0.7, 2.5), Color(0.1, 0.4, 0.5), "Access Ironvale Exchange terminal", open_pc_fn).get_child(0).hide()
		"blackmoor":
			# Industrial Shipping Containers (corrugated PBR), Overhead Gantry Crane & Smokestack Beacon
			var c_red := Materials.corrugated_steel(Color(0.50, 0.16, 0.14))
			var c_blue := Materials.corrugated_steel(Color(0.16, 0.28, 0.42))
			var c_amber := Materials.corrugated_steel(Color(0.56, 0.38, 0.12))
			CityBuilder.box(city, Vector3(2.4, 2.5, 5.8), Vector3(-9.0, 1.25, 0.5), c_red)
			CityBuilder.box(city, Vector3(2.4, 2.5, 5.8), Vector3(-9.0, 3.75, 0.5), c_blue)
			CityBuilder.box(city, Vector3(2.4, 2.5, 5.8), Vector3(-9.0, 1.25, 7.2), c_amber)
			# Gantry Crane Pillars & Crossbeam
			var gantry_mat := Materials.metal(Color(0.62, 0.46, 0.12))
			CityBuilder.box(city, Vector3(0.45, 9.0, 0.45), Vector3(-11.2, 4.5, -3.5), gantry_mat)
			CityBuilder.box(city, Vector3(0.45, 9.0, 0.45), Vector3(-6.8, 4.5, -3.5), gantry_mat)
			CityBuilder.box(city, Vector3(5.6, 0.55, 0.65), Vector3(-9.0, 9.1, -3.5), gantry_mat)
			# Smokestack + Catwalk + Red Aviation Beacon
			CityBuilder.visual_cyl(city, 0.65, 1.05, 15.0, Vector3(10.5, 7.5, 8.0), Materials.concrete_panel(Color(0.22, 0.22, 0.24)))
			CityBuilder.visual_cyl(city, 1.15, 1.15, 0.18, Vector3(10.5, 13.8, 8.0), Materials.metal(Color(0.3, 0.3, 0.34)))
			CityBuilder.visual_box(city, Vector3(0.42, 0.42, 0.42), Vector3(10.5, 15.2, 8.0), Materials.emissive(Color(0.95, 0.1, 0.1), Color(1.0, 0.18, 0.15), 2.8))
			CityBuilder.sign3d(city, "Blackmoor Freight Yard", Vector3(-6.4, 7.4, 0.5), 0.008)
			city.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			# Harbor Freight Dispatch Dead-Drop Terminal
			CityBuilder.visual_box(city, Vector3(0.85, 1.2, 0.55), Vector3(-7.4, 0.65, -2.2), Materials.server_chassis())
			CityBuilder.visual_box(city, Vector3(0.58, 0.36, 0.02), Vector3(-7.4, 1.02, -1.91), Materials.emissive(Color(0.28, 0.12, 0.05), Color(1.0, 0.48, 0.15), 1.9))
			action_fn.call(city, Vector3(0.9, 1.2, 0.6), Vector3(-7.4, 0.7, -2.2), Color(0.5, 0.25, 0.1), "Access freight dispatch terminal", open_pc_fn).get_child(0).hide()
