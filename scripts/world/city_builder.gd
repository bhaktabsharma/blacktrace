extends RefCounted
## Modular 3D city geometry: multi-tiered PBR buildings, props, traffic signals, foliage, and actors.

const Art := preload("res://scripts/art.gd")
const Materials := preload("res://scripts/materials.gd")

static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, body: StaticBody3D = null) -> StaticBody3D:
	var local := pos
	if body == null:
		body = StaticBody3D.new()
		body.position = pos
		local = Vector3.ZERO
		parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	mesh.position = local
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = size
	col.shape = cs
	col.position = local
	body.add_child(col)
	return body

## Small props stop drawing at distance; large geometry always draws.
static func _cull_by_size(m: GeometryInstance3D, longest: float) -> void:
	if longest < 1.0:
		m.visibility_range_end = 45.0
	elif longest < 3.0:
		m.visibility_range_end = 90.0

static func visual_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = pos
	_cull_by_size(m, maxf(size.x, maxf(size.y, size.z)))
	parent.add_child(m)

static func visual_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = 12
	c.material = mat
	m.mesh = c
	m.position = pos
	_cull_by_size(m, maxf(h, 2.0 * maxf(r_top, r_bot)))
	parent.add_child(m)

static func sign3d(parent: Node3D, text: String, pos: Vector3, scale_m := 0.01, col := Color(0.92, 0.96, 1.0)) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = 56
	label.pixel_size = scale_m
	label.outline_size = 12
	label.modulate = col
	parent.add_child(label)

static func detailed_building(parent: Node3D, pos: Vector3, size: Vector3, facade_mat: Material, window_glow: Color, accent: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Core structural body + recessed PBR glass facade band + cornice + rooftop HVAC + antenna
	box(root, size, Vector3(0, size.y * 0.5, 0), facade_mat)
	var glass := _window(Materials.glass_curtain(Color(0.06, 0.12, 0.18), window_glow, 0.75))
	visual_box(root, Vector3(size.x + 0.08, maxf(size.y - 1.4, 1.5), size.z * 0.86), Vector3(0, size.y * 0.52, 0), glass)
	visual_box(root, Vector3(size.x + 0.25, 0.22, size.z + 0.25), Vector3(0, size.y + 0.08, 0), Materials.concrete_panel(Color(0.28, 0.30, 0.34)))
	visual_box(root, Vector3(size.x * 0.4, 0.7, size.z * 0.35), Vector3(0, size.y + 0.45, 0), Materials.server_chassis())
	visual_cyl(root, 0.03, 0.05, 1.8, Vector3(size.x * 0.25, size.y + 1.0, -size.z * 0.2), Materials.metal(Color(0.4, 0.44, 0.48)))
	visual_box(root, Vector3(size.x + 0.14, 0.14, size.z + 0.14), Vector3(0, 2.2, 0), Materials.emissive(accent, accent, 1.5))
	facade_detail(root, size, window_glow)

## Floor ledges and end-wall windows, one draw call per material.
static func facade_detail(root: Node3D, size: Vector3, glow: Color) -> void:
	var ledges: Array[Transform3D] = []
	var lit: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	var cols := maxi(1, int(size.x / 1.4))
	for f in int((size.y - 3.2) / 1.6):
		var y := 3.2 + f * 1.6
		ledges.append(Transform3D(Basis.from_scale(Vector3(size.x + 0.3, 0.08, size.z + 0.3)), Vector3(0, y - 0.7, 0)))
		for c in cols:
			for side in [-1, 1]:
				var at := Vector3((c - (cols - 1) * 0.5) * 1.3, y, side * (size.z * 0.5 + 0.02))
				var pane := Transform3D(Basis.from_scale(Vector3(0.8, 0.95, 0.06)), at)
				if (f * 7 + c * 3 + side + 1) % 4 == 0:
					lit.append(pane)
				else:
					dark.append(pane)
	_batch(root, ledges, Materials.concrete_panel(Color(0.22, 0.24, 0.28)))
	_batch(root, lit, _window(Materials.emissive(glow, glow, 0.6)))
	_batch(root, dark, Materials.flat(Color(0.05, 0.08, 0.12), 0.15))

## Window materials and their night-time brightness.
static var _windows := {}

static func _window(mat: StandardMaterial3D) -> StandardMaterial3D:
	if not _windows.has(mat):
		_windows[mat] = mat.emission_energy_multiplier
	return mat

static func set_window_glow(factor: float) -> void:
	for mat: StandardMaterial3D in _windows:
		mat.emission_energy_multiplier = _windows[mat] * factor

## Distant blocks beyond an end wall: batched, with no collision.
static func skyline(parent: Node3D, side: float, tint: Color) -> void:
	var towers: Array[Transform3D] = []
	var lit: Array[Transform3D] = []
	for i in 22:
		var h := 7.0 + float((i * 37) % 17)
		var back := i >= 11
		var at := Vector3(-40.0 + (i % 11) * 8.0 + (4.0 if back else 0.0), h * 0.5, side * (30.0 + (16.0 if back else 0.0) + float((i * 13) % 5)))
		towers.append(Transform3D(Basis.from_scale(Vector3(5.5, h, 5.0)), at))
		for f in int(h / 2.5):
			if (i + f) % 3 == 0:
				lit.append(Transform3D(Basis.from_scale(Vector3(4.2, 0.4, 0.05)), Vector3(at.x, 1.8 + f * 2.5, at.z - side * 2.55)))
	var ground: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3(90, 0.1, 40)), Vector3(0, -0.07, side * 36.0))]
	_batch(parent, ground, Materials.flat(Color(0.12, 0.13, 0.14), 0.95))
	_batch(parent, towers, Materials.flat(tint.lerp(Color(0.3, 0.32, 0.36), 0.7), 0.9))
	_batch(parent, lit, _window(Materials.emissive(Color(0.3, 0.27, 0.22), Color(1.0, 0.75, 0.45), 0.8)))

static func _batch(root: Node3D, xforms: Array[Transform3D], mat: Material) -> void:
	if xforms.is_empty():
		return
	var cube := BoxMesh.new()
	cube.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.visibility_range_end = 90.0
	root.add_child(node)

const SIGNAL_Z := -10.75

## Lamp index that is lit: 2 green (8 s), 1 amber (2 s), 0 red (6 s).
static func signal_phase(time: float) -> int:
	var t := fposmod(time, 16.0)
	return 2 if t < 8.0 else (1 if t < 10.0 else 0)

## Returns the lamps in the order red, amber, green.
static func add_traffic_light(parent: Node3D, pos: Vector3, yaw := 0.0) -> Array:
	var tl := Node3D.new()
	tl.position = pos
	tl.rotation.y = yaw
	var pole_mat := Materials.metal(Color(0.14, 0.16, 0.19))
	visual_cyl(tl, 0.08, 0.11, 4.4, Vector3(0, 2.2, 0), pole_mat)
	visual_box(tl, Vector3(2.4, 0.10, 0.10), Vector3(1.1, 4.3, 0), pole_mat)
	visual_box(tl, Vector3(0.24, 0.68, 0.22), Vector3(2.1, 4.0, 0), pole_mat)
	visual_box(tl, Vector3(0.12, 0.12, 0.26), Vector3(2.1, 4.18, 0), Materials.emissive(Color(1, 0.15, 0.1), Color(1.0, 0.18, 0.12), 2.4))
	visual_box(tl, Vector3(0.12, 0.12, 0.26), Vector3(2.1, 4.0, 0), Materials.emissive(Color(1, 0.65, 0.1), Color(1.0, 0.68, 0.12), 1.4))
	visual_box(tl, Vector3(0.12, 0.12, 0.26), Vector3(2.1, 3.82, 0), Materials.emissive(Color(0.1, 0.9, 0.35), Color(0.15, 0.95, 0.4), 2.2))
	return tl.get_children().slice(-3)
	parent.add_child(tl)

static func add_bollard(parent: Node3D, pos: Vector3) -> void:
	visual_cyl(parent, 0.08, 0.09, 0.72, pos + Vector3(0, 0.36, 0), Materials.metal(Color(0.18, 0.20, 0.24)))
	visual_cyl(parent, 0.085, 0.085, 0.06, pos + Vector3(0, 0.62, 0), Materials.emissive(Color(1.0, 0.6, 0.1), Color(1.0, 0.65, 0.15), 1.5))

static func add_tree(parent: Node3D, pos: Vector3) -> Node3D:
	var tree := Node3D.new()
	tree.position = pos
	visual_cyl(tree, 0.14, 0.22, 2.2, Vector3(0, 1.1, 0), Materials.brick_facade(Color(0.30, 0.20, 0.13)))
	var leaves := Materials.flat(Color(0.12, 0.34, 0.15), 0.85)
	var leaves2 := Materials.flat(Color(0.16, 0.42, 0.18), 0.82)
	for offset in [
		[Vector3(0, 2.6, 0), 1.15, leaves],
		[Vector3(-0.55, 2.4, 0.35), 0.82, leaves2],
		[Vector3(0.55, 2.45, -0.35), 0.84, leaves],
		[Vector3(0, 3.45, 0), 0.85, leaves2],
	]:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = offset[1]
		sm.height = offset[1] * 1.8
		sm.radial_segments = 10
		sm.rings = 5
		sm.material = offset[2]
		mi.mesh = sm
		mi.position = offset[0]
		tree.add_child(mi)
	parent.add_child(tree)
	return tree

static func _cap_part(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 4
	m.material = mat
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)

static func add_npc_body(parent: Node3D, shirt_color: Color, offset_y := 0.0) -> void:
	var pants := Materials.flat(Color(0.14, 0.16, 0.22), 0.85)
	var jacket := Materials.flat(shirt_color, 0.68)
	var skin := Materials.flat(Color(0.76, 0.58, 0.45), 0.56)
	var hair := Materials.flat(Color(0.14, 0.11, 0.09), 0.8)
	var shoe := Materials.flat(Color(0.08, 0.09, 0.11), 0.5)
	_cap_part(parent, 0.072, 0.70, Vector3(-0.095, -0.50 + offset_y, 0), pants)
	_cap_part(parent, 0.072, 0.70, Vector3(0.095, -0.50 + offset_y, 0), pants)
	visual_box(parent, Vector3(0.11, 0.08, 0.22), Vector3(-0.095, -0.86 + offset_y, -0.04), shoe)
	visual_box(parent, Vector3(0.11, 0.08, 0.22), Vector3(0.095, -0.86 + offset_y, -0.04), shoe)
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16
	tm.bottom_radius = 0.14
	tm.height = 0.54
	tm.radial_segments = 12
	tm.material = jacket
	torso.mesh = tm
	torso.position = Vector3(0, 0.12 + offset_y, 0)
	torso.scale = Vector3(1.15, 1.0, 0.72)
	parent.add_child(torso)
	# Jacket collar + backpack accent
	visual_box(parent, Vector3(0.22, 0.28, 0.10), Vector3(0, 0.12 + offset_y, -0.14), Materials.flat(shirt_color.darkened(0.35), 0.75))
	_cap_part(parent, 0.052, 0.50, Vector3(-0.22, 0.10 + offset_y, 0), jacket)
	_cap_part(parent, 0.052, 0.50, Vector3(0.22, 0.10 + offset_y, 0), jacket)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.115
	hm.height = 0.23
	hm.radial_segments = 12
	hm.rings = 6
	hm.material = skin
	head.mesh = hm
	head.position = Vector3(0, 0.57 + offset_y, 0)
	head.scale = Vector3(0.92, 1.08, 0.98)
	parent.add_child(head)
	var hair_m := MeshInstance3D.new()
	var hcap := SphereMesh.new()
	hcap.radius = 0.12
	hcap.height = 0.20
	hcap.radial_segments = 10
	hcap.rings = 4
	hcap.material = hair
	hair_m.mesh = hcap
	hair_m.position = Vector3(0, 0.61 + offset_y, 0.01)
	parent.add_child(hair_m)

static func spawn_traffic(city: Node3D, z_min: float, z_max: float) -> Array:
	var cars := []
	for i in 2:
		var lane := -2.6 if i == 0 else 2.6
		var dir := 1.0 if i == 0 else -1.0
		var car := StaticBody3D.new()
		car.position = Vector3(lane, 0.0, -8.0 + i * 14.0)
		car.rotation.y = 0.0 if dir > 0 else PI
		var col := CollisionShape3D.new()
		var cbox := BoxShape3D.new()
		cbox.size = Vector3(1.8, 1.4, 3.6)
		col.shape = cbox
		col.position.y = 0.7
		car.add_child(col)
		Art.place(car, "car_taxi" if i == 0 else "car_sedan", Vector3.ZERO, Vector3(1.8, 1.4, 3.6))
		var hl := Materials.emissive(Color(1, 0.96, 0.85), Color(1.0, 0.92, 0.7), 2.2)
		var tl := Materials.emissive(Color(0.9, 0.1, 0.1), Color(1.0, 0.15, 0.12), 2.0)
		visual_box(car, Vector3(0.26, 0.14, 0.08), Vector3(-0.55, 0.55, 1.8), hl)
		visual_box(car, Vector3(0.26, 0.14, 0.08), Vector3(0.55, 0.55, 1.8), hl)
		visual_box(car, Vector3(0.24, 0.12, 0.06), Vector3(-0.55, 0.58, -1.8), tl)
		visual_box(car, Vector3(0.24, 0.12, 0.06), Vector3(0.55, 0.58, -1.8), tl)
		city.add_child(car)
		cars.append({"node": car, "dir": dir, "speed": 4.5 + i * 1.1, "min": z_min, "max": z_max})
	return cars

static func spawn_pedestrians(city: Node3D, z_min: float, z_max: float) -> Array:
	var peds := []
	var colors := [Color(0.25, 0.45, 0.62), Color(0.58, 0.32, 0.34), Color(0.32, 0.52, 0.38)]
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var ped := Node3D.new()
		ped.position = Vector3(side * 8.2, 0.93, z_min + 2.0 + i * (z_max - z_min - 4.0) / 5.0)
		var dir := 1.0 if i % 2 == 0 else -1.0
		ped.rotation.y = 0.0 if dir > 0 else PI
		add_npc_body(ped, colors[i % 3])
		city.add_child(ped)
		peds.append({"node": ped, "dir": dir, "speed": 1.3 + (i % 3) * 0.15, "min": z_min, "max": z_max})
	return peds

static func crowd_size(total: int, night: bool, wet: bool, storm: bool) -> int:
	var share := 0.25 if storm else (0.35 if night else (0.5 if wet else 1.0))
	return mini(total, maxi(1, ceili(total * share)))

## Cars slow and walkers hurry in rain. Walkers leave or return only at street ends.
static func tick_actors(cars: Array, peds: Array, delta: float, night := false, wet := false, storm := false, go := true) -> void:
	for c in cars:
		var n: Node3D = c.node
		var step: float = c.speed * (0.7 if wet else 1.0) * delta
		if not go:
			var stop: float = SIGNAL_Z - c.dir * 2.0
			var ahead: float = (stop - n.position.z) * c.dir
			if ahead > -0.01 and ahead < 3.0:
				step = minf(step * maxf(ahead / 3.0, 0.15), maxf(ahead, 0.0))
		n.position.z += c.dir * step
		if n.position.z > c.max:
			n.position.z = c.min
		elif n.position.z < c.min:
			n.position.z = c.max
	var outside := crowd_size(peds.size(), night, wet, storm)
	for i in peds.size():
		var p: Dictionary = peds[i]
		var n: Node3D = p.node
		n.position.z += p.dir * p.speed * (1.5 if wet else 1.0) * delta
		if n.position.z > p.max or n.position.z < p.min:
			n.position.z = clampf(n.position.z, p.min, p.max)
			p.dir *= -1.0
			n.rotation.y = 0.0 if p.dir > 0 else PI
			n.visible = i < outside
