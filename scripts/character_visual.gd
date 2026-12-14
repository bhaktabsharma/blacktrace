extends Node3D
## Lightweight articulated 3D character rig with procedural walk, run, crouch, and sit poses.

const Materials := preload("res://scripts/materials.gd")

var body_root := Node3D.new()
var torso := MeshInstance3D.new()
var head := Node3D.new()
var head_mesh := MeshInstance3D.new()
var hair_mesh := MeshInstance3D.new()
var glasses_mesh := MeshInstance3D.new()
var arm_l := Node3D.new()
var arm_r := Node3D.new()
var leg_l := Node3D.new()
var leg_r := Node3D.new()

var _phase := 0.0

func _ready() -> void:
	add_child(body_root)
	_part(torso, Vector3(0.42, 0.58, 0.24), Vector3(0, 1.02, 0), body_root)

	head.position = Vector3(0, 1.48, 0)
	body_root.add_child(head)
	_part(head_mesh, Vector3(0.25, 0.27, 0.25), Vector3.ZERO, head)
	_part(hair_mesh, Vector3(0.27, 0.11, 0.27), Vector3(0, 0.11, 0), head)
	_part(glasses_mesh, Vector3(0.24, 0.06, 0.06), Vector3(0, 0.02, -0.13), head)

	arm_l.position = Vector3(-0.28, 1.27, 0)
	arm_r.position = Vector3(0.28, 1.27, 0)
	body_root.add_child(arm_l)
	body_root.add_child(arm_r)
	_part(MeshInstance3D.new(), Vector3(0.13, 0.52, 0.14), Vector3(0, -0.24, 0), arm_l)
	_part(MeshInstance3D.new(), Vector3(0.13, 0.52, 0.14), Vector3(0, -0.24, 0), arm_r)

	leg_l.position = Vector3(-0.11, 0.72, 0)
	leg_r.position = Vector3(0.11, 0.72, 0)
	body_root.add_child(leg_l)
	body_root.add_child(leg_r)
	_part(MeshInstance3D.new(), Vector3(0.17, 0.72, 0.18), Vector3(0, -0.36, 0), leg_l)
	_part(MeshInstance3D.new(), Vector3(0.17, 0.72, 0.18), Vector3(0, -0.36, 0), leg_r)

func _part(mi: MeshInstance3D, size: Vector3, pos: Vector3, parent: Node3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	parent.add_child(mi)

func apply_profile(profile) -> void:
	var jacket := Materials.flat(profile.jacket_color(), 0.72)
	var pants := Materials.flat(profile.pants_color(), 0.85)
	var skin := Materials.flat(profile.skin_color(), 0.65)
	var hair := Materials.flat(profile.hair_color(), 0.8)
	var glass := Materials.metal(Color(0.08, 0.10, 0.14))
	torso.mesh.material = jacket
	arm_l.get_child(0).mesh.material = jacket
	arm_r.get_child(0).mesh.material = jacket
	leg_l.get_child(0).mesh.material = pants
	leg_r.get_child(0).mesh.material = pants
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
