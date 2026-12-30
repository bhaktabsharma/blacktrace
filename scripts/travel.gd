extends Node3D
## Cities, train journey, dynamic sky/lighting, planar reflections, volumetric fog, color grading, and world save.

const Action := preload("res://scripts/action.gd")
const Art := preload("res://scripts/art.gd")
const Atmosphere := preload("res://scripts/world/atmosphere.gd")
const Car := preload("res://scripts/vehicles/car.gd")
const CityBuilder := preload("res://scripts/world/city_builder.gd")
const CityLandmarks := preload("res://scripts/world/city_landmarks.gd")
const Materials := preload("res://scripts/materials.gd")
const NorthbridgeDistrict := preload("res://scripts/world/northbridge_district.gd")
const PlanarReflection := preload("res://scripts/world/planar_reflection.gd")
const WeatherAudio := preload("res://scripts/world/weather_audio.gd")
const Footsteps := preload("res://scripts/footsteps.gd")
const Sound := preload("res://scripts/sound.gd")
const TransportUI := preload("res://scripts/vehicles/transport_ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const NpcBehavior := preload("res://scripts/world/npc_behavior.gd")
const Weather := preload("res://scripts/world/weather.gd")
const WetRoadMat := preload("res://scripts/world/wet_road_mat.gd")

const SAVE := "user://world.json"
const ZONES := {"apartment": Vector3.ZERO, "northbridge": Vector3(100, 0, 0), "train": Vector3(200, 0, 0), "westhaven": Vector3(300, 0, 0), "ironvale": Vector3(400, 0, 0), "blackmoor": Vector3(500, 0, 0)}
const NAMES := {"apartment": "Your apartment", "northbridge": "Northbridge", "train": "On the train", "westhaven": "Westhaven", "ironvale": "Ironvale", "blackmoor": "Blackmoor"}
const CITIES := ["northbridge", "westhaven", "ironvale", "blackmoor"]
const ITEMS := {"pass": ["rail pass (free tickets)", 300], "first": ["first-class card (faster trains)", 150], "lamp": ["desk lamp for home", 60], "rig": ["dual-monitor workstation", 220], "server": ["home security lab rack", 450], "car": ["personal sedan", 350]}
const ARRIVE := Vector3(0, 0.05, -9)

var player: CharacterBody3D
var computer: Node
var env: Environment
var sky_mat: ProceduralSkyMaterial
var jobs
var zone := "apartment"
var minutes := 480.0
var ticket := ""
var dest := ""
var left := 0.0
var message := ""
var timer := 0.0
var sun := DirectionalLight3D.new()
var hud := Label.new()
var zones := {}
var city_actors := {}
var cars_list: Array = []
var scenery: Array[Node3D] = []
var street_lights: Array[OmniLight3D] = []
var light_cones: Array[MeshInstance3D] = []
var owned := []
var weather := Weather.new()
var transport_ui := TransportUI.new()
var planar_refl := PlanarReflection.new()
var wet_road_mat: ShaderMaterial
var rumble := AudioStreamPlayer.new()
var weather_audio := WeatherAudio.new()
var ambience := AudioStreamPlayer.new()
var beep := AudioStreamPlayer.new()
var show_fps := false
var desk_lamp := OmniLight3D.new()
var _last_mood := ""

func _ready() -> void:
	var home := get_parent()
	player = home.get_node("Player")
	computer = home.get_node("Computer")
	jobs = computer.desktop.shell.jobs
	player.phone.bind_systems(jobs, computer.desktop.shell.skills, self, computer.desktop.shell.groups)
	env = home.find_children("*", "WorldEnvironment", false, false)[0].environment
	sky_mat = env.sky.sky_material as ProceduralSkyMaterial
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.visible = false
	add_child(sun)

	add_child(planar_refl)
	wet_road_mat = WetRoadMat.create()
	planar_refl.register_material(wet_road_mat)

	var layer := CanvasLayer.new()
	add_child(layer)
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", UITheme.pill())
	hud_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hud_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud_panel.offset_left = 16
	hud_panel.offset_top = -14
	hud_panel.offset_bottom = -14
	layer.add_child(hud_panel)
	hud.add_theme_font_size_override("font_size", 14)
	hud_panel.add_child(hud)

	_action(self, Vector3(1.0, 2.2, 0.12), Vector3(0, 1.1, 2.95), Color(0.35, 0.2, 0.1), "Go outside", func(): go("northbridge", Vector3(0, 0.05, 12), 0.0))
	_action(self, Vector3(1.3, 0.06, 1.9), Vector3(-2.2, 0.53, 1.6), Color(0.25, 0.35, 0.5), "Sleep until morning", sleep).get_child(0).hide()
	_city("northbridge", "Maya Rao", Color(0.55, 0.35, 0.28))
	_city("westhaven", "Dr. Sen", Color(0.3, 0.45, 0.4))
	_city("ironvale", "Mr. Kade", Color(0.35, 0.42, 0.55))
	_city("blackmoor", "Rook", Color(0.3, 0.28, 0.26))
	var z := 0.0
	for id in ITEMS:
		_action(zones.ironvale, Vector3(0.7, 1.2, 0.7), Vector3(-6, 0.6, z), Color(0.7, 0.3, 0.6), "Buy %s ($%d)" % ITEMS[id], buy_item.bind(id))
		z += 2.0
	_sign(zones.ironvale, "Tech Shop", Vector3(-6, 2.2, 2))
	zones.ironvale.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_action(zones.northbridge, Vector3(1.4, 2.4, 0.3), Vector3(0, 1.2, 15.7), Color(0.35, 0.2, 0.1), "Enter apartment", func(): go("apartment", Vector3(0, 0.05, 1.5), 0.0))
	_train()

	desk_lamp.position = Vector3(0.6, 1.0, -2.6)
	desk_lamp.omni_range = 3.5
	desk_lamp.light_energy = 1.2
	desk_lamp.light_color = Color(1.0, 0.75, 0.42)
	desk_lamp.shadow_enabled = true
	desk_lamp.set_meta("cast_shadow", true)
	desk_lamp.visible = false
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.07
	sphere.height = 0.14
	sphere.material = Materials.emissive(Color(1, 0.9, 0.7), Color(1.0, 0.78, 0.45), 2.4)
	bulb.mesh = sphere
	desk_lamp.add_child(bulb)
	add_child(desk_lamp)

	ambience.stream = Sound.make_ambience(3.0, 0.05)
	rumble.stream = Sound.make_rumble(1.5, 0.22)
	beep.stream = Sound.make_chime(0.14, 780.0, 0.16)
	add_child(weather_audio)
	for audio in [ambience, rumble, beep]:
		add_child(audio)
	ambience.play()
	add_child(weather)
	add_child(transport_ui)
	_load()

func _zone(id: String) -> Node3D:
	var node := Node3D.new()
	node.position = ZONES[id]
	node.visible = false
	add_child(node)
	zones[id] = node
	return node

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, body: StaticBody3D = null) -> StaticBody3D:
	return _box_mat(parent, size, pos, Materials.flat(color), body)

func _box_mat(parent: Node3D, size: Vector3, pos: Vector3, material: Material, body: StaticBody3D = null) -> StaticBody3D:
	var local := pos
	if body == null:
		body = StaticBody3D.new()
		body.position = pos
		local = Vector3.ZERO
		parent.add_child(body)
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	shape_mesh.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape_mesh
	mesh.position = local
	body.add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = local
	body.add_child(collision)
	return body

func _visual_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = pos
	parent.add_child(m)

func _action(parent: Node3D, size: Vector3, pos: Vector3, color: Color, text: String, fn: Callable) -> StaticBody3D:
	var body := Action.new()
	body.prompt = text
	body.action = fn
	body.position = pos
	parent.add_child(body)
	return _box(parent, size, Vector3.ZERO, color, body)

func _sign(parent: Node3D, text: String, pos: Vector3, scale_m := 0.01) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = 56
	label.pixel_size = scale_m
	label.outline_size = 12
	label.modulate = Color(0.92, 0.96, 1.0)
	parent.add_child(label)

func _add_npc(parent: Node3D, pos: Vector3, shirt_color: Color, npc_name: String) -> void:
	var person := _action(parent, Vector3(0.55, 1.7, 0.4), pos + Vector3(0, 0.85, 0), shirt_color, "Talk to " + npc_name, talk.bind(npc_name))
	person.get_child(0).hide()
	person.add_to_group("named_npc")
	CityBuilder.add_npc_body(person, shirt_color)

func _city(id: String, npc: String, color: Color) -> void:
	var city := _zone(id)
	# Wet PBR reflective asphalt road + sidewalks + raised granite curbs + lane markings
	var road_body := _box_mat(city, Vector3(14, 0.2, 32), Vector3(0, -0.1, 0), wet_road_mat)
	(road_body.get_child(0) as MeshInstance3D).layers = 2
	for side in [-1, 1]:
		_box_mat(city, Vector3(5.2, 0.28, 32), Vector3(side * 9.5, -0.06, 0), Materials.sidewalk())
		_box_mat(city, Vector3(0.24, 0.14, 32), Vector3(side * 7.0, 0.07, 0), Materials.concrete_panel(Color(0.42, 0.44, 0.47)))
	var yellow_line := Materials.flat(Color(0.88, 0.72, 0.18), 0.5)
	for dz in range(-14, 16, 4):
		_visual_box(city, Vector3(0.16, 0.012, 2.0), Vector3(0, 0.01, float(dz)), yellow_line)
	var white_line := Materials.flat(Color(0.85, 0.85, 0.85), 0.6)
	for cx in range(-4, 5, 2):
		_visual_box(city, Vector3(0.8, 0.012, 2.2), Vector3(float(cx), 0.01, -9.5), white_line)

	# Detailed PBR Buildings + Recessed Lit Curtain-Wall Glass + KayKit Silhouettes
	var city_idx := CITIES.find(id)
	var accent: Color = [Color(0.18, 0.82, 0.96), Color(0.25, 0.85, 0.65), Color(0.45, 0.72, 1.0), Color(0.96, 0.42, 0.18)][city_idx]
	for side in [-1, 1]:
		for i in 4:
			if id == "northbridge" and i == 2:
				continue
			var height: float = 6.2 + ((i * 3 + side + 1) % 4) * 2.2
			var bpos := Vector3(side * 12.2, 0.0, -12 + i * 8)
			var facade := Materials.brick_facade(color.darkened(i * 0.08)) if (i + city_idx) % 2 == 0 else Materials.concrete_panel(color.darkened(i * 0.08))
			CityBuilder.detailed_building(city, bpos, Vector3(4.2, height, 7.6), facade, accent, accent)
			var model: String = "building_" + "ABCD"[(i + city_idx) % 4]
			Art.place(city, model, Vector3(side * 12.2, 0, -12 + i * 8), Vector3(7.4, height * 0.65, 3.8), -side * PI / 2)

	if id == "northbridge":
		NorthbridgeDistrict.build(city, buy_coffee, func(): computer.interact(player), talk, _action, wet_road_mat, planar_refl)
	else:
		CityLandmarks.build(id, city, func(): computer.interact(player), _action)
	city_actors[id] = {
		"cars": CityBuilder.spawn_traffic(city, -13.0, 13.0),
		"peds": CityBuilder.spawn_pedestrians(city, -13.0, 13.0),
	}
	for end in [-16, 16]:
		# The tall wall still blocks the player but is no longer drawn.
		var wall := _box_mat(city, Vector3(24, 4.4, 0.4), Vector3(0, 2.2, end), Materials.concrete_panel(color))
		for mesh in wall.find_children("*", "MeshInstance3D", false, false):
			mesh.hide()
		_box_mat(city, Vector3(24, 1.1, 0.5), Vector3(0, 0.55, end), Materials.concrete_panel(color.darkened(0.42)))
		# Facades behind the train and apartment doors.
		if end < 0 or id == "northbridge":
			_box_mat(city, Vector3(3.4, 3.6, 0.4), Vector3(3 if end < 0 else 0, 1.8, end), Materials.concrete_panel(color.darkened(0.2)))
		CityBuilder.skyline(city, signf(end), color)

	# Traffic signal at station crossing + volumetric streetlight shafts
	city_actors[id]["lamps"] = CityBuilder.add_traffic_light(city, Vector3(-6.8, 0.08, -10.8), 0.0)
	var bulb_mat := Materials.emissive(Color(1.0, 0.95, 0.8), Color(1.0, 0.84, 0.55), 2.8)
	for side in [-1, 1]:
		for z in [-7, 7]:
			Art.place(city, "streetlight", Vector3(side * 7.2, 0.08, z), Vector3(0.5, 3.6, 1.0), -side * PI / 2)
			_visual_box(city, Vector3(0.24, 0.1, 0.24), Vector3(side * 6.9, 3.45, z), bulb_mat)
			var sl := OmniLight3D.new()
			sl.position = Vector3(side * 6.6, 3.3, z)
			sl.omni_range = 11.0
			sl.omni_attenuation = 0.8
			sl.light_energy = 0.0
			sl.light_color = Color(1.0, 0.82, 0.55)
			city.add_child(sl)
			street_lights.append(sl)
			var cone := Atmosphere.make_light_cone(Color(1.0, 0.84, 0.56), 3.25, 1.45)
			cone.position = Vector3(side * 6.85, 1.78, z)
			cone.visible = false
			city.add_child(cone)
			light_cones.append(cone)
		var car_z: float = 9.0 if side > 0 else -5.0
		_box(city, Vector3(1.8, 1.4, 3.6), Vector3(side * 5.2, 0.7, car_z), color).get_child(0).hide()
		Art.place(city, "car_taxi" if side > 0 else "car_sedan", Vector3(side * 5.2, 0, car_z), Vector3(1.8, 1.4, 3.6))
		Art.place(city, "bench", Vector3(side * 8.0, 0.08, -12.5), Vector3(1.6, 0.8, 0.6))
		Art.place(city, "bush", Vector3(side * 8.8, 0.08, -14.5), Vector3(1.2, 1.0, 1.2))

	# Localized Volumetric FogVolume for atmospheric depth on desktop
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		var fv := FogVolume.new()
		fv.size = Vector3(28.0, 5.5, 32.0)
		fv.position = Vector3(0.0, 2.2, 0.0)
		var fmat := FogMaterial.new()
		fmat.density = 0.014
		fmat.albedo = accent.lerp(Color(0.55, 0.64, 0.74), 0.78)
		fv.material = fmat
		city.add_child(fv)

	# Station Canopy + Neon Route Sign
	_box_mat(city, Vector3(10.5, 0.22, 4.2), Vector3(0, 3.8, -13), Materials.metal(Color(0.24, 0.27, 0.32)))
	_visual_box(city, Vector3(7.0, 0.90, 0.16), Vector3(0, 3.2, -11.05), Materials.server_chassis())
	_visual_box(city, Vector3(6.8, 0.08, 0.18), Vector3(0, 3.68, -11.05), Materials.emissive(accent, accent, 2.2))
	_sign(city, NAMES[id] + " Station", Vector3(0, 3.2, -10.95), 0.009)
	var x := -3.0
	for to in CITIES:
		if to != id:
			_action(city, Vector3(0.8, 1.4, 0.5), Vector3(x, 0.7, -13), Color(0.9, 0.7, 0.1), "Buy ticket to %s ($20)" % NAMES[to], buy.bind(to))
			_sign(city, NAMES[to], Vector3(x, 1.7 + 0.35 * (CITIES.find(to) % 2), -12.6), 0.0045)
			x -= 1.5
	_action(city, Vector3(1.4, 2.2, 0.3), Vector3(3, 1.1, -15.6), Color(0.1, 0.35, 0.6), "Board train", board)
	_action(city, Vector3(0.8, 1.8, 0.6), Vector3(-7.6, 0.9, 6.0), Color(0.85, 0.68, 0.15), "Hire Taxi ($25)", _open_taxi.bind(id))
	CityBuilder.sign3d(city, "TAXI", Vector3(-7.6, 2.1, 6.0), 0.007)
	city.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_action(city, Vector3(0.8, 1.8, 0.6), Vector3(7.6, 0.9, -8.5), Color(0.18, 0.45, 0.72), "Intercity Bus ($12)", _open_bus.bind(id))
	CityBuilder.sign3d(city, "BUS", Vector3(7.6, 2.1, -8.5), 0.007)
	city.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	if id == "northbridge":
		var car := Car.new()
		car.position = Vector3(-5.2, 0.05, 8.0)
		city.add_child(car)
		cars_list.append(car)
	_sign(city, npc, Vector3(6, 2.35, 2), 0.007)
	city.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_add_npc(city, Vector3(6, 0.08, 2), color.lightened(0.25), npc)

func _train() -> void:
	var car := _zone("train")
	var metal := Materials.metal(Color(0.46, 0.48, 0.52))
	_box_mat(car, Vector3(3.4, 0.2, 14), Vector3(0, -0.1, 0), Materials.flat(Color(0.16, 0.17, 0.20), 0.75))
	_box_mat(car, Vector3(3.4, 0.2, 14), Vector3(0, 3.1, 0), metal)
	for side in [-1.7, 1.7]:
		_box_mat(car, Vector3(0.2, 1.0, 14), Vector3(side, 0.5, 0), metal)
		_box_mat(car, Vector3(0.2, 0.8, 14), Vector3(side, 2.6, 0), metal)
		# Overhead luggage rack + glowing interior light strip
		_visual_box(car, Vector3(0.35, 0.05, 13.0), Vector3(side * 0.78, 2.25, 0), metal)
		for z in [-7.0, -3.5, 0.0, 3.5, 7.0]:
			_box_mat(car, Vector3(0.2, 1.2, 0.3), Vector3(side, 1.6, z), metal)
		for z in [-4, -1, 2]:
			_box(car, Vector3(0.9, 0.5, 0.6), Vector3(side * 0.65, 0.25, z), Color(0.15, 0.25, 0.45)).get_child(0).hide()
			Art.place(car, "armchair", Vector3(side * 0.95, 0, z), Vector3(0.8, 0.9, 0.7))
	for end in [-7.0, 7.0]:
		_box_mat(car, Vector3(3.4, 3, 0.2), Vector3(0, 1.5, end), metal)
	_visual_box(car, Vector3(0.35, 0.04, 11.5), Vector3(0, 2.98, 0), Materials.emissive(Color(0.95, 0.97, 1.0), Color(0.82, 0.92, 1.0), 1.8))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.7, 0)
	light.omni_range = 11.5
	light.light_energy = 1.25
	light.light_color = Color(1.0, 0.92, 0.8)
	light.shadow_enabled = true
	light.set_meta("cast_shadow", true)
	car.add_child(light)
	_box_mat(car, Vector3(0.8, 0.05, 0.5), Vector3(-1.1, 0.75, 0.8), Materials.wood_floor())
	_action(car, Vector3(0.5, 0.35, 0.05), Vector3(-1.1, 0.96, 0.7), Color(0.05, 0.3, 0.35), "Open laptop", func(): computer.interact(player))
	_visual_box(car, Vector3(0.46, 0.31, 0.01), Vector3(-1.1, 0.96, 0.73), Materials.emissive(Color(0.05, 0.25, 0.3), Color(0.15, 0.78, 0.92), 1.6))
	_action(car, Vector3(0.9, 0.08, 0.6), Vector3(1.1, 0.55, 2), Color(0.3, 0.45, 0.7), "Rest until arrival", rest).get_child(0).hide()
	_action(car, Vector3(1.2, 2.2, 0.2), Vector3(0, 1.1, -6.85), Color(0.1, 0.35, 0.6), "Step off", step_off)
	_box_mat(car, Vector3(60, 0.2, 60), Vector3(0, -1.2, 0), Materials.flat(Color(0.16, 0.28, 0.14), 0.95))
	for i in 12:
		var tree := CityBuilder.add_tree(car, Vector3(-6.5 if i % 2 else 6.5, -1.1, i * 3.0 - 16.0))
		scenery.append(tree)

func say(text: String) -> void:
	message = text
	beep.play()
	player._prompt = "?"

func go(to: String, at: Vector3, yaw: float) -> void:
	zone = to
	for id in zones:
		var active: bool = id == to
		zones[id].visible = active
		zones[id].process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	sun.visible = to != "apartment"
	planar_refl.plane_y = ZONES[to].y
	player.position = ZONES[to] + at
	player.velocity = Vector3.ZERO
	player.rotation.y = yaw
	player.camera.rotation.x = 0.0
	message = ""
	save()

func buy(to: String) -> void:
	if ticket == to:
		say("You already have that ticket.")
		return
	var price := 0 if "pass" in owned else 20
	if jobs.money < price and to != "northbridge":
		say("Not enough money.")
		return
	jobs.money -= mini(price, jobs.money)
	jobs._save()
	ticket = to
	save()
	say("Ticket bought. Use the blue door to board.")

func board() -> void:
	if ticket == "" or ticket == zone:
		say("Buy a ticket first.")
		return
	dest = ticket
	ticket = ""
	left = 20.0 if "first" in owned else 40.0
	go("train", Vector3(0, 0.05, 4), 0.0)

func buy_item(id: String) -> void:
	if id in owned:
		say("You already own that.")
	elif jobs.money < ITEMS[id][1]:
		say("Not enough money.")
	else:
		jobs.money -= ITEMS[id][1]
		jobs._save()
		owned.append(id)
		desk_lamp.visible = "lamp" in owned
		if id == "rig" or id == "server":
			var tier := 2 if "server" in owned else (1 if "rig" in owned else 0)
			player.profile.data.hardware_tier = maxi(int(player.profile.data.hardware_tier), tier)
			player.profile.add_item(ITEMS[id][0])
			if get_parent().has_method("refresh_hardware"):
				get_parent().refresh_hardware(int(player.profile.data.hardware_tier))
		save()
		say("Purchased: " + ITEMS[id][0])

func rest() -> void:
	left = 0.0
	say("You doze off and wake at the platform.")

func step_off() -> void:
	if left > 0.0:
		say("The train is still moving.")
		return
	minutes += 90
	go(dest, ARRIVE, PI)

func sleep() -> void:
	minutes = (floorf(minutes / 1440.0) + 1) * 1440 + 480
	computer.desktop.shell.skills.add_heat(-2)
	save()
	say("You slept until 08:00. Investigation heat cooled.")

func _open_taxi(from_city: String) -> void:
	var opts := []
	for c in CITIES:
		if c != from_city:
			opts.append(["Taxi to %s ($25)" % NAMES[c], c])
	transport_ui.open("HIRE TAXI", opts, taxi_to)

func _open_bus(from_city: String) -> void:
	var opts := []
	for c in CITIES:
		if c != from_city:
			opts.append(["Bus to %s ($12)" % NAMES[c], c])
	transport_ui.open("INTERCITY BUS", opts, bus_to)

func taxi_to(to: String) -> void:
	if jobs.money < 25:
		say("Not enough money for taxi ($25).")
		return
	jobs.money -= 25
	jobs._save()
	minutes += 35
	go(to, ARRIVE, PI)
	say("Arrived in %s by taxi." % NAMES[to])

func bus_to(to: String) -> void:
	if jobs.money < 12:
		say("Not enough money for bus ($12).")
		return
	jobs.money -= 12
	jobs._save()
	dest = to
	left = 25.0
	go("train", Vector3(0, 0.05, 4), 0.0)
	say("Boarded bus to %s. Sit to skip journey." % NAMES[to])

func buy_coffee() -> void:
	if jobs.money < 8:
		say("Not enough money for coffee ($8).")
		return
	jobs.money -= 8
	jobs._save()
	say("Bought an espresso ($8). Feeling sharp.")

func talk(npc: String) -> void:
	var others := {
		"Dr. Sen": "Once Maya's work is done, check your mail for mine — and watch the Westhaven lab feeds.",
		"Mr. Kade": "Ironvale Capital pays well for careful audits. Check bgp-edge01 if routing drifts.",
		"Rook": "Blackmoor hears things. #nullgate-ops is planning a rail hijack. Check Comms on your computer.",
		"Alex Lin": "I monitor #harbor-ghost from NetPulse Cafe. Try 'comms' or 'opsmap' on the terminal.",
	}
	var extra := NpcBehavior.remark((int(minutes) % 1440) / 60, weather.state)
	if others.has(npc):
		say(npc + ": " + others[npc] + extra)
		return
	var lines := ["Read my mail about the portal, please.", "Good first report. I have a bigger question.", "Can you check that access log?", "Thank you for the help."]
	say("Maya: " + lines[clampi(jobs.done, 0, 3)] + extra)

func _update_atmosphere() -> void:
	var day_frac := fmod(minutes, 1440.0) / 1440.0
	var hour := (int(minutes) % 1440) / 60
	var night := hour < 6 or hour >= 19
	var golden := (hour >= 6 and hour < 8) or (hour >= 17 and hour < 19)
	var raining := weather.is_raining() and zone != "apartment" and zone != "train"
	var foggy := weather.state == Weather.State.FOG and zone != "apartment" and zone != "train"
	var storm := weather.state == Weather.State.STORM and raining
	var overcast := (weather.state == Weather.State.OVERCAST or foggy) and zone != "apartment" and zone != "train"
	var mood := "night" if night else ("rain" if (raining or overcast) else ("golden" if golden else "day"))
	var refl_sky := Color(0.08, 0.14, 0.24)
	if night:
		sky_mat.sky_top_color = Color(0.06, 0.09, 0.18)
		sky_mat.sky_horizon_color = Color(0.22, 0.22, 0.30)
		env.fog_light_color = Color(0.05, 0.08, 0.14)
		sun.light_color = Color(0.55, 0.68, 0.95)
		sun.light_energy = 0.6
		sun.rotation_degrees = Vector3(-35, 40, 0)
		refl_sky = Color(0.05, 0.09, 0.16)
	elif golden:
		sky_mat.sky_top_color = Color(0.20, 0.34, 0.62)
		sky_mat.sky_horizon_color = Color(0.92, 0.56, 0.34)
		env.fog_light_color = Color(0.84, 0.58, 0.40)
		sun.light_color = Color(1.0, 0.72, 0.45)
		sun.light_energy = 0.95
		sun.rotation_degrees = Vector3(-18 if hour >= 17 else -22, 35, 0)
		refl_sky = Color(0.42, 0.28, 0.22)
	elif raining or overcast:
		sky_mat.sky_top_color = Color(0.16, 0.21, 0.28)
		sky_mat.sky_horizon_color = Color(0.42, 0.48, 0.56)
		env.fog_light_color = Color(0.40, 0.46, 0.54)
		sun.light_color = Color(0.80, 0.86, 0.94)
		sun.light_energy = 0.65
		sun.rotation_degrees = Vector3(-48, 30, 0)
		refl_sky = Color(0.22, 0.26, 0.32)
	else:
		sky_mat.sky_top_color = Color(0.30, 0.47, 0.70)
		sky_mat.sky_horizon_color = Color(0.82, 0.81, 0.77)
		env.fog_light_color = Color(0.76, 0.76, 0.73)
		sun.light_color = Color(1.0, 0.91, 0.78)
		sun.light_energy = 1.15
		sun.rotation_degrees = Vector3(lerpf(-35.0, -70.0, sin(day_frac * PI)), 30, 0)
		refl_sky = Color(0.28, 0.38, 0.50)

	# Night: a flat cool fill, because the dark sky alone leaves roads and walls unreadable.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if night else Environment.AMBIENT_SOURCE_BG
	env.ambient_light_color = Color(0.46, 0.48, 0.55)
	env.ambient_light_energy = 3.0 if night else 1.0
	wet_road_mat.set_shader_parameter("dry_asphalt", Color(0.24, 0.25, 0.28) if night else Color(0.11, 0.12, 0.14))
	wet_road_mat.set_shader_parameter("wet_asphalt", Color(0.12, 0.13, 0.16) if night else Color(0.04, 0.045, 0.055))
	var wetness := maxf(weather.wetness, 0.25) if night else weather.wetness
	planar_refl.set_sky_color(refl_sky, wetness)

	var street_on := hour < 6 or hour >= 18 or raining
	var street_energy := 5.0 if street_on else 0.0
	for sl in street_lights:
		sl.light_energy = street_energy
	for cone in light_cones:
		cone.visible = street_on

	var heat_lvl: int = int(computer.desktop.shell.skills.heat)
	var look := "%s|%s|%s" % [mood, foggy, storm]
	if look != _last_mood:
		_last_mood = look
		Atmosphere.apply_mood(env, mood, heat_lvl)
		CityBuilder.set_window_glow({"night": 1.0, "day": 0.12}.get(mood, 0.5))
		if foggy:
			env.fog_density = 0.045
		elif storm:
			env.fog_density = 0.024

func _process(delta: float) -> void:
	minutes += delta
	jobs.day = int(minutes) / 1440 + 1
	if zone == "train" and left > 0.0:
		left = maxf(left - delta, 0.0)
		for tree in scenery:
			tree.position.z = wrapf(tree.position.z + 14.0 * delta, -16.0, 18.0)
	elif city_actors.has(zone):
		var clock := (int(minutes) % 1440) / 60
		var phase := CityBuilder.signal_phase(minutes)
		var lamps: Array = city_actors[zone].get("lamps", [])
		for i in lamps.size():
			lamps[i].visible = i == phase
		CityBuilder.tick_actors(city_actors[zone].cars, city_actors[zone].peds, delta, clock < 6 or clock >= 19, weather.is_raining(), weather.state == Weather.State.STORM, phase == 2)
	weather.update_weather(delta, player.global_position, zone != "apartment" and zone != "train")
	NpcBehavior.update(get_tree().get_nodes_in_group("named_npc"), player.global_position, delta)
	weather_audio.update(delta, weather.state, zone != "apartment" and zone != "train")
	player.set_surface(Footsteps.surface_for(zone, weather.wetness))
	if rumble.playing != (zone == "train" and left > 0.0):
		rumble.playing = not rumble.playing
	computer.desktop.shell.trace.tick(delta, computer.desktop.shell.skills)
	timer += delta
	if timer > 15.0:
		timer = 0.0
		save()
	_update_atmosphere()
	var now := int(minutes)
	var hour := (now % 1440) / 60
	var journey := ""
	if zone == "train":
		journey = " | arriving in %ds" % ceili(left) if left > 0.0 else " | arrived: use the door"
	var w_str := (" | " + weather.label()) if (zone != "apartment" and zone != "train") else ""
	var car_str := ""
	for c in cars_list:
		if c.driver != null:
			car_str = " | %d km/h | Fuel %d%% [E Exit]" % [int(absf(c.speed) * 4.5), int(c.fuel)]
			break
	var tr_str: String = (" | " + computer.desktop.shell.trace.status()) if computer.desktop.shell.trace.active else ""
	hud.text = "Day %d  %02d:%02d  |  %s%s%s%s%s%s" % [now / 1440 + 1, hour, now % 60, NAMES[zone], w_str, journey, car_str, tr_str, ("\n" + message) if message else ""]
	if show_fps:
		hud.text += "\n" + preload("res://scripts/graphics/graphics_caps.gd").stats_line()

func save() -> void:
	var p: Vector3 = player.position - ZONES[zone]
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"zone": zone, "pos": [p.x, p.y, p.z], "yaw": player.rotation.y, "minutes": minutes, "ticket": ticket, "dest": dest, "left": left, "owned": owned}))

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and ZONES.has(data.get("zone")):
		minutes = data.minutes
		ticket = data.ticket
		dest = data.dest
		left = data.left
		owned = data.get("owned", [])
		desk_lamp.visible = "lamp" in owned
		go(data.zone, Vector3(data.pos[0], data.pos[1], data.pos[2]), data.yaw)

func _exit_tree() -> void:
	save()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		show_fps = not show_fps
