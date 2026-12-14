extends RefCounted
## Modular 3D city geometry, traffic pool, and pedestrian helpers (low-RAM / GTX 1650 budget).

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

static func visual_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = pos
	parent.add_child(m)

static func sign3d(parent: Node3D, text: String, pos: Vector3, scale_m := 0.01) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = 56
	label.pixel_size = scale_m
	label.outline_size = 12
	label.modulate = Color(0.92, 0.96, 1.0)
	parent.add_child(label)

static func add_tree(parent: Node3D, pos: Vector3) -> Node3D:
	var tree := Node3D.new()
	tree.position = pos
	visual_box(tree, Vector3(0.4, 2.0, 0.4), Vector3(0, 1.0, 0), Materials.flat(Color(0.28, 0.19, 0.12), 0.9))
	var leaves := Materials.flat(Color(0.13, 0.36, 0.15), 0.85)
	visual_box(tree, Vector3(1.7, 1.5, 1.7), Vector3(0, 2.5, 0), leaves)
	visual_box(tree, Vector3(1.1, 1.0, 1.1), Vector3(0, 3.6, 0), leaves)
	parent.add_child(tree)
	return tree

static func add_npc_body(parent: Node3D, shirt_color: Color, offset_y := 0.0) -> void:
	var pants := Materials.flat(Color(0.14, 0.16, 0.22), 0.85)
	var jacket := Materials.flat(shirt_color, 0.7)
	var skin := Materials.flat(Color(0.76, 0.58, 0.45), 0.65)
	visual_box(parent, Vector3(0.18, 0.72, 0.18), Vector3(-0.11, -0.49 + offset_y, 0), pants)
	visual_box(parent, Vector3(0.18, 0.72, 0.18), Vector3(0.11, -0.49 + offset_y, 0), pants)
	visual_box(parent, Vector3(0.42, 0.58, 0.24), Vector3(0, 0.14 + offset_y, 0), jacket)
	visual_box(parent, Vector3(0.13, 0.52, 0.14), Vector3(-0.29, 0.12 + offset_y, 0), jacket)
	visual_box(parent, Vector3(0.13, 0.52, 0.14), Vector3(0.29, 0.12 + offset_y, 0), jacket)
	visual_box(parent, Vector3(0.26, 0.28, 0.26), Vector3(0, 0.60 + offset_y, 0), skin)

static func spawn_traffic(city: Node3D, z_min: float, z_max: float) -> Array:
	var cars := []
	for i in 2:
		var lane := -2.6 if i == 0 else 2.6
		var dir := 1.0 if i == 0 else -1.0
		var car := Node3D.new()
		car.position = Vector3(lane, 0.0, -8.0 + i * 14.0)
		car.rotation.y = 0.0 if dir > 0 else PI
		Art.place(car, "car_taxi" if i == 0 else "car_sedan", Vector3.ZERO, Vector3(1.8, 1.4, 3.6))
		var hl := Materials.emissive(Color(1, 0.96, 0.85), Color(1.0, 0.92, 0.7), 1.8)
		visual_box(car, Vector3(0.26, 0.14, 0.08), Vector3(-0.55, 0.55, 1.8), hl)
		visual_box(car, Vector3(0.26, 0.14, 0.08), Vector3(0.55, 0.55, 1.8), hl)
		city.add_child(car)
		cars.append({"node": car, "dir": dir, "speed": 4.5 + i * 1.1, "min": z_min, "max": z_max})
	return cars

static func spawn_pedestrians(city: Node3D, z_min: float, z_max: float) -> Array:
	var peds := []
	var colors := [Color(0.25, 0.45, 0.62), Color(0.58, 0.32, 0.34), Color(0.32, 0.52, 0.38)]
	for i in 3:
		var side := -1.0 if i % 2 == 0 else 1.0
		var ped := Node3D.new()
		ped.position = Vector3(side * 8.2, 0.93, -10.0 + i * 9.0)
		var dir := 1.0 if i % 2 == 0 else -1.0
		ped.rotation.y = 0.0 if dir > 0 else PI
		add_npc_body(ped, colors[i])
		city.add_child(ped)
		peds.append({"node": ped, "dir": dir, "speed": 1.3 + i * 0.15, "min": z_min, "max": z_max})
	return peds

static func tick_actors(cars: Array, peds: Array, delta: float) -> void:
	for c in cars:
		var n: Node3D = c.node
		n.position.z += c.dir * c.speed * delta
		if n.position.z > c.max:
			n.position.z = c.min
		elif n.position.z < c.min:
			n.position.z = c.max
	for p in peds:
		var n: Node3D = p.node
		n.position.z += p.dir * p.speed * delta
		if n.position.z > p.max or n.position.z < p.min:
			p.dir *= -1.0
			n.rotation.y = 0.0 if p.dir > 0 else PI
