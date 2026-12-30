extends Node3D
## Mirrored SubViewport planar reflection rig for wet asphalt puddles, marble lobbies, and river water.
## Reflective planes should be placed on visibility layer 2 (layers = 2) to prevent feedback loops.

var plane_y := 0.0
var enabled := true
var viewport: SubViewport = null
var refl_cam: Camera3D = null
var _materials: Array[ShaderMaterial] = []
var _headless := false
var update_every := 1
var _frame := 0

func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		enabled = false
		return
	viewport = SubViewport.new()
	refl_cam = Camera3D.new()
	viewport.size = Vector2i(640, 360)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.positional_shadow_atlas_size = 0
	add_child(viewport)

	# Exclude layer 2 (bit 1 -> mask bit 2) so reflective planes don't reflect themselves
	refl_cam.cull_mask = 0xFFFFFFFD
	refl_cam.current = true
	viewport.add_child(refl_cam)

func register_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	if mat not in _materials:
		_materials.append(mat)
	_sync_material(mat)

func set_enabled(state: bool, scale_res := 0.5, every := -1) -> void:
	if every > 0:
		update_every = every
	if _headless or viewport == null:
		enabled = false
		return
	enabled = state
	if viewport.is_inside_tree():
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if state else SubViewport.UPDATE_DISABLED
		var win_sz := get_viewport().get_visible_rect().size
		if win_sz.x > 64 and win_sz.y > 64:
			var w := maxi(256, int(win_sz.x * scale_res))
			var h := maxi(144, int(win_sz.y * scale_res))
			if viewport.size != Vector2i(w, h):
				viewport.size = Vector2i(w, h)
	for mat in _materials:
		_sync_material(mat)

func set_sky_color(col: Color, wetness := -1.0) -> void:
	for mat in _materials:
		mat.set_shader_parameter("sky_reflect_color", col)
		if wetness >= 0.0:
			mat.set_shader_parameter("wetness", wetness)

func _sync_material(mat: ShaderMaterial) -> void:
	if enabled and not _headless:
		mat.set_shader_parameter("reflection_tex", viewport.get_texture())
		mat.set_shader_parameter("use_reflection", 1.0)
	else:
		mat.set_shader_parameter("use_reflection", 0.0)

func _process(_delta: float) -> void:
	if not enabled or _headless:
		return
	var root_vp := get_viewport()
	if root_vp == null:
		return
	var main_cam := root_vp.get_camera_3d()
	if main_cam == null or main_cam == refl_cam:
		return
	# Lower presets redraw the reflection on every Nth frame only.
	if update_every > 1:
		_frame += 1
		if _frame % update_every != 0:
			return
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	refl_cam.fov = main_cam.fov
	refl_cam.near = main_cam.near
	refl_cam.far = main_cam.far
	refl_cam.environment = main_cam.environment

	var cam_pos := main_cam.global_position
	var mirrored_pos := Vector3(cam_pos.x, 2.0 * plane_y - cam_pos.y, cam_pos.z)
	var fwd := -main_cam.global_transform.basis.z
	var up := main_cam.global_transform.basis.y
	var mirrored_fwd := Vector3(fwd.x, -fwd.y, fwd.z).normalized()
	var mirrored_up := Vector3(up.x, -up.y, up.z).normalized()
	if absf(mirrored_fwd.dot(mirrored_up)) > 0.99:
		mirrored_up = Vector3(0, 0, 1)
	refl_cam.global_position = mirrored_pos
	refl_cam.look_at(mirrored_pos + mirrored_fwd, mirrored_up)
