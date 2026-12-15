extends Node3D
## Smooth, anatomically proportioned 3D human rig with procedural walk, run, crouch, and sit poses.

const Materials := preload("res://scripts/materials.gd")

var body_root := Node3D.new()
var torso := MeshInstance3D.new()
var collar := MeshInstance3D.new()
var head := Node3D.new()
var head_mesh := MeshInstance3D.new()
var hair_mesh := MeshInstance3D.new()
var glasses_mesh := MeshInstance3D.new()
var arm_l := Node3D.new()
var arm_r := Node3D.new()
var hand_l := MeshInstance3D.new()
var hand_r := MeshInstance3D.new()
var leg_l := Node3D.new()
var leg_r := Node3D.new()
var shoe_l := MeshInstance3D.new()
var shoe_r := MeshInstance3D.new()

var _phase := 0.0

func _ready() -> void:
	add_child(body_root)
	# Proportional torso + collar
	_cyl(torso, 0.16, 0.14, 0.54, Vector3(0, 1.05, 0), body_root, Vector3(1.15, 1.0, 0.72))
	_cyl(collar, 0.075, 0.08, 0.12, Vector3(0, 1.35, 0), body_root)

	# Smooth spherical/oval head + hair cap + glasses
	head.position = Vector3(0, 1.50, 0)
	body_root.add_child(head)
	_sphere(head_mesh, 0.115, Vector3.ZERO, head, Vector3(0.92, 1.08, 0.98))
	_sphere(hair_mesh, 0.122, Vector3(0, 0.035, 0.01), head, Vector3(0.96, 0.85, 1.02))
	_box(glasses_mesh, Vector3(0.18, 0.038, 0.04), Vector3(0, 0.015, -0.105), head)

	# Rounded capsule arms + hands
	arm_l.position = Vector3(-0.22, 1.28, 0)
	arm_r.position = Vector3(0.22, 1.28, 0)
	body_root.add_child(arm_l)
	body_root.add_child(arm_r)
	_cap(MeshInstance3D.new(), 0.052, 0.50, Vector3(0, -0.22, 0), arm_l)
	_cap(MeshInstance3D.new(), 0.052, 0.50, Vector3(0, -0.22, 0), arm_r)
	_sphere(hand_l, 0.042, Vector3(0, -0.49, 0), arm_l)
	_sphere(hand_r, 0.042, Vector3(0, -0.49, 0), arm_r)

	# Rounded capsule legs + shoes
	leg_l.position = Vector3(-0.095, 0.78, 0)
	leg_r.position = Vector3(0.095, 0.78, 0)
	body_root.add_child(leg_l)
	body_root.add_child(leg_r)
	_cap(MeshInstance3D.new(), 0.072, 0.70, Vector3(0, -0.35, 0), leg_l)
	_cap(MeshInstance3D.new(), 0.072, 0.70, Vector3(0, -0.35, 0), leg_r)
	_box(shoe_l, Vector3(0.11, 0.08, 0.22), Vector3(0, -0.73, -0.04), leg_l)
	_box(shoe_r, Vector3(0.11, 0.08, 0.22), Vector3(0, -0.73, -0.04), leg_r)

func _cyl(mi: MeshInstance3D, r_top: float, r_bot: float, h: float, pos: Vector3, parent: Node3D, sc := Vector3.ONE) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 12
	mi.mesh = m
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)

func _cap(mi: MeshInstance3D, r: float, h: float, pos: Vector3, parent: Node3D) -> void:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 4
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)

func _sphere(mi: MeshInstance3D, r: float, pos: Vector3, parent: Node3D, sc := Vector3.ONE) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	mi.mesh = m
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)

func _box(mi: MeshInstance3D, size: Vector3, pos: Vector3, parent: Node3D) -> void:
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)

func apply_profile(profile) -> void:
	var jacket := Materials.flat(profile.jacket_color(), 0.72)
	var pants := Materials.flat(profile.pants_color(), 0.85)
	var skin := Materials.flat(profile.skin_color(), 0.58)
	var hair := Materials.flat(profile.hair_color(), 0.78)
	var glass := Materials.metal(Color(0.08, 0.10, 0.14))
	var shoe := Materials.flat(Color(0.10, 0.10, 0.12), 0.6)
	torso.mesh.material = jacket
	collar.mesh.material = skin
	arm_l.get_child(0).mesh.material = jacket
	arm_r.get_child(0).mesh.material = jacket
	hand_l.mesh.material = skin
	hand_r.mesh.material = skin
	leg_l.get_child(0).mesh.material = pants
	leg_r.get_child(0).mesh.material = pants
	shoe_l.mesh.material = shoe
	shoe_r.mesh.material = shoe
	head_mesh.mesh.material = skin
	hair_mesh.mesh.material = hair
	glasses_mesh.mesh.material = glass
	glasses_mesh.visible = bool(profile.data.get("glasses", true))

func animate(delta: float, speed: float, crouching: bool, sitting: bool) -> void:
	if sitting:
		body_root.position.y = lerpf(body_root.position.y, -0.35, delta * 12.0)
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 1.45, delta * 12.0)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.45, delta * 12.0)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.55, delta * 10.0)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, 0.55, delta * 10.0)
		return
	var target_y := -0.32 if crouching else 0.0
	body_root.position.y = lerpf(body_root.position.y, target_y, delta * 12.0)
	if speed > 0.3:
		_phase += delta * (11.0 if speed > 4.0 else 7.5)
		var swing := sin(_phase) * (0.65 if speed > 4.0 else 0.42)
		leg_l.rotation.x = swing
		leg_r.rotation.x = -swing
		arm_l.rotation.x = -swing * 0.8
		arm_r.rotation.x = swing * 0.8
	else:
		_phase += delta * 2.0
		var idle := sin(_phase) * 0.03
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, delta * 10.0)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, delta * 10.0)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, idle, delta * 8.0)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, -idle, delta * 8.0)
