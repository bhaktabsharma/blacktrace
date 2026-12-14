extends RefCounted
## Places CC0 KayKit models, scaled to the size asked for. Visual only.

static func place(parent: Node3D, file: String, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var model: Node3D = load("res://assets/%s.gltf" % file).instantiate()
	var bounds := AABB()
	var empty := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var xform: Transform3D = mesh.transform
		var node: Node = mesh.get_parent()
		while node != model:
			xform = node.transform * xform
			node = node.get_parent()
		var box: AABB = xform * mesh.get_aabb()
		bounds = box if empty else bounds.merge(box)
		empty = false
	var factor := size / bounds.size
	var center := bounds.get_center()
	model.scale = factor
	model.position = -Vector3(center.x, bounds.position.y, center.z) * factor
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.add_child(model)
	parent.add_child(holder)
