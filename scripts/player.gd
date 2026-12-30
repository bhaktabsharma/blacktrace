extends CharacterBody3D

signal prompt_changed(text: String)

const CharacterVisual := preload("res://scripts/character_visual.gd")
const PhoneUI := preload("res://scripts/ui/phone_ui.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const Settings := preload("res://scripts/settings.gd")
const Footsteps := preload("res://scripts/footsteps.gd")
const Sound := preload("res://scripts/sound.gd")
const UITheme := preload("res://scripts/ui_theme.gd")

const WALK := 3.2
const RUN := 5.4
const CROUCH_SPEED := 1.9
const JUMP_VEL := 4.4

var camera := Camera3D.new()
var spring_arm := SpringArm3D.new()
var camera_3p := Camera3D.new()
var ray := RayCast3D.new()
var collision := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
var profile := PlayerProfile.new()
var visual := CharacterVisual.new()

var busy := false
var paused := false
var crouching := false
var sitting := false
var third_person := false
var _sit_return := Vector3.ZERO

var _prompt := ""
var _bob := 0.0
var _step_timer := 0.0
var surface := "pavement"
var _step_audio := AudioStreamPlayer.new()
var _base_fov := 78.0
var _sensitivity := 0.0022

var _pause_layer := CanvasLayer.new()
var _inv_layer := CanvasLayer.new()
var _custom_layer := CanvasLayer.new()
var phone := PhoneUI.new()
var _inv_label: Label
var _qual_btn: Button
var _mute_btn: Button
var _sens_label: Label
var _fov_label: Label
var _custom_buttons := {}

func set_surface(value: String) -> void:
	if value != surface:
		surface = value
		_step_audio.stream = Footsteps.stream(value)

func _ready() -> void:
	capsule.radius = 0.3
	capsule.height = 1.7
	collision.shape = capsule
	collision.position.y = 0.85
	add_child(collision)

	camera.position.y = 1.55
	add_child(camera)
	ray.target_position = Vector3(0, 0, -2.5)
	ray.add_exception(self)
	camera.add_child(ray)

	spring_arm.position = Vector3(0.42, 0.12, 0.0)
	spring_arm.spring_length = 2.3
	spring_arm.add_excluded_object(get_rid())
	camera.add_child(spring_arm)
	spring_arm.add_child(camera_3p)

	add_child(visual)
	visual.apply_profile(profile)
	third_person = bool(profile.data.get("third_person", false))
	_apply_camera_mode()

	_step_audio.stream = Sound.make_step()
	add_child(_step_audio)
	_reload_settings()
	_build_pause_menu()
	_build_inventory_ui()
	_build_customizer_ui()
	add_child(phone)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _apply_camera_mode() -> void:
	visual.visible = third_person
	if third_person:
		camera_3p.make_current()
	else:
		camera.make_current()

func toggle_camera_mode() -> void:
	third_person = not third_person
	profile.data.third_person = third_person
	profile.save()
	_apply_camera_mode()

func sit_at(seat_pos: Vector3, seat_yaw: float) -> void:
	if sitting:
		sitting = false
		global_position = _sit_return
		return
	_sit_return = global_position
	global_position = seat_pos
	rotation.y = seat_yaw
	velocity = Vector3.ZERO
	sitting = true
	crouching = false

func open_inventory() -> void:
	if busy or paused:
		return
	_custom_layer.visible = false
	var show := not _inv_layer.visible
	_inv_layer.visible = show
	if show:
		_refresh_inventory()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func open_customizer() -> void:
	_inv_layer.visible = false
	_custom_layer.visible = true
	_refresh_customizer()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_overlays() -> void:
	_inv_layer.visible = false
	_custom_layer.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _reload_settings() -> void:
	var s := Settings.load_data()
	_base_fov = float(s.get("fov", 78.0))
	_sensitivity = float(s.get("sensitivity", 0.0022))
	camera.fov = _base_fov
	camera_3p.fov = _base_fov

func _build_pause_menu() -> void:
	_pause_layer.layer = 5
	_pause_layer.visible = false
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	_pause_layer.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	_add_btn(box, "Resume", func(): _set_paused(false))
	_qual_btn = _add_btn(box, "", _cycle_quality)
	_mute_btn = _add_btn(box, "", _toggle_mute)

	var sens_row := HBoxContainer.new()
	box.add_child(sens_row)
	_sens_label = Label.new()
	_sens_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_row.add_child(_sens_label)
	_add_btn(sens_row, "-", func(): _adjust_sens(-0.0004)).custom_minimum_size = Vector2(36, 32)
	_add_btn(sens_row, "+", func(): _adjust_sens(0.0004)).custom_minimum_size = Vector2(36, 32)

	var fov_row := HBoxContainer.new()
	box.add_child(fov_row)
	_fov_label = Label.new()
	_fov_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_row.add_child(_fov_label)
	_add_btn(fov_row, "-", func(): _adjust_fov(-4.0)).custom_minimum_size = Vector2(36, 32)
	_add_btn(fov_row, "+", func(): _adjust_fov(4.0)).custom_minimum_size = Vector2(36, 32)

	_add_btn(box, "Toggle Fullscreen", _toggle_fullscreen)
	_add_btn(box, "Main Menu", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	_refresh_pause_labels()

func _build_inventory_ui() -> void:
	_inv_layer.layer = 4
	_inv_layer.visible = false
	add_child(_inv_layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	_inv_layer.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "PLAYER PROFILE & INVENTORY [I]"
	title.add_theme_font_size_override("font_size", 18)
	title.modulate = Color(0.35, 0.88, 1.0)
	box.add_child(title)
	_inv_label = Label.new()
	_inv_label.custom_minimum_size = Vector2(340, 140)
	box.add_child(_inv_label)
	_add_btn(box, "Close", _close_overlays)

func _refresh_inventory() -> void:
	var tiers := ["Basic Desk", "Dual-Monitor Rig", "Home Security Lab"]
	var tier: String = tiers[clampi(int(profile.data.hardware_tier), 0, 2)]
	var items := "\n".join(PackedStringArray(profile.data.inventory))
	_inv_label.text = "Name: %s\nRole: %s\nWorkstation: %s\n\nBelongings:\n%s" % [profile.data.name, profile.data.title, tier, items]

func _build_customizer_ui() -> void:
	_custom_layer.layer = 4
	_custom_layer.visible = false
	add_child(_custom_layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	_custom_layer.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "WARDROBE & APPEARANCE"
	title.add_theme_font_size_override("font_size", 18)
	title.modulate = Color(0.35, 0.88, 1.0)
	box.add_child(title)
	for key in ["jacket", "pants", "hair", "skin", "glasses"]:
		_custom_buttons[key] = _add_btn(box, "", _cycle_appearance.bind(key))
	_add_btn(box, "Done", _close_overlays)

func _refresh_customizer() -> void:
	_custom_buttons.jacket.text = "Jacket: " + PlayerProfile.JACKETS[int(profile.data.jacket)][0]
	_custom_buttons.pants.text = "Pants: " + PlayerProfile.PANTS[int(profile.data.pants)][0]
	_custom_buttons.hair.text = "Hair: " + PlayerProfile.HAIR[int(profile.data.hair)][0]
	_custom_buttons.skin.text = "Skin: " + PlayerProfile.SKINS[int(profile.data.skin)][0]
	_custom_buttons.glasses.text = "Glasses: " + ("On" if profile.data.glasses else "Off")

func _cycle_appearance(key: String) -> void:
	match key:
		"jacket":
			profile.data.jacket = (int(profile.data.jacket) + 1) % PlayerProfile.JACKETS.size()
		"pants":
			profile.data.pants = (int(profile.data.pants) + 1) % PlayerProfile.PANTS.size()
		"hair":
			profile.data.hair = (int(profile.data.hair) + 1) % PlayerProfile.HAIR.size()
		"skin":
			profile.data.skin = (int(profile.data.skin) + 1) % PlayerProfile.SKINS.size()
		"glasses":
			profile.data.glasses = not bool(profile.data.glasses)
	profile.save()
	visual.apply_profile(profile)
	_refresh_customizer()

func _add_btn(parent: Node, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 36)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _refresh_pause_labels() -> void:
	var s := Settings.load_data()
	var names := ["Low (iGPU)", "Medium (< GTX 1650)", "High"]
	_qual_btn.text = "Graphics: " + names[clampi(int(s.quality), 0, 2)]
	_mute_btn.text = "Sound: " + ("Off" if s.mute else "On")
	_sens_label.text = "Mouse Sens: %.1fx" % (_sensitivity / 0.0022)
	_fov_label.text = "FOV: %d°" % int(_base_fov)

func _cycle_quality() -> void:
	var s := Settings.load_data()
	s.quality = (int(s.quality) + 1) % 3
	Settings.save_data(s)
	Settings.apply(get_tree(), s)
	_refresh_pause_labels()

func _toggle_mute() -> void:
	var s := Settings.load_data()
	s.mute = not bool(s.mute)
	Settings.save_data(s)
	Settings.apply(get_tree(), s)
	_refresh_pause_labels()

func _adjust_sens(delta: float) -> void:
	var s := Settings.load_data()
	s.sensitivity = clampf(float(s.sensitivity) + delta, 0.0008, 0.005)
	Settings.save_data(s)
	_reload_settings()
	_refresh_pause_labels()

func _adjust_fov(delta: float) -> void:
	var s := Settings.load_data()
	s.fov = clampf(float(s.fov) + delta, 66.0, 96.0)
	Settings.save_data(s)
	_reload_settings()
	_refresh_pause_labels()

func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _set_paused(state: bool) -> void:
	paused = state
	_pause_layer.visible = state
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if state else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if busy:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if _inv_layer.visible or _custom_layer.visible:
					_close_overlays()
				elif phone.visible:
					phone.toggle(false)
				else:
					_set_paused(not paused)
				return
			KEY_P:
				if not paused and not _inv_layer.visible and not _custom_layer.visible:
					phone.toggle(not phone.visible)
				return
			KEY_F10:
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
				return
			KEY_V:
				if not paused and not _inv_layer.visible and not _custom_layer.visible:
					toggle_camera_mode()
				return
			KEY_I:
				open_inventory()
				return
			KEY_C, KEY_CTRL:
				if not paused and not sitting:
					crouching = not crouching
				return
			KEY_SPACE:
				if not paused and sitting:
					sit_at(Vector3.ZERO, 0.0)
				elif not paused and is_on_floor() and not crouching:
					velocity.y = JUMP_VEL
				return
			KEY_E:
				if not paused and not _inv_layer.visible and not _custom_layer.visible:
					if sitting:
						sit_at(Vector3.ZERO, 0.0)
					else:
						var target: Object = _target()
						if target:
							target.interact(self)
	if paused or _inv_layer.visible or _custom_layer.visible:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * _sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * _sensitivity, -1.4, 1.4)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _target() -> Object:
	if ray.is_colliding():
		var hit: Object = ray.get_collider()
		if hit.has_method("interact"):
			return hit
	return null

func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	var sprinting := false
	if not busy and not paused and not _inv_layer.visible and not _custom_layer.visible:
		move.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		move.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		if sitting and move.length() > 0.1:
			sit_at(Vector3.ZERO, 0.0)
		sprinting = Input.is_physical_key_pressed(KEY_SHIFT) and move.length() > 0.1 and not crouching

	if not sitting:
		var speed := CROUCH_SPEED if crouching else (RUN if sprinting else WALK)
		var direction := global_transform.basis * Vector3(move.x, 0, move.y).normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
		move_and_slide()

	# Smooth capsule & eye height for crouch / sit
	var target_cap_h := 1.05 if crouching else 1.7
	capsule.height = lerpf(capsule.height, target_cap_h, delta * 12.0)
	collision.position.y = capsule.height * 0.5
	var base_eye := 1.05 if sitting else (0.98 if crouching else 1.55)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var moving := not sitting and is_on_floor() and horiz_speed > 0.4
	if moving:
		_bob += delta * (11.5 if sprinting else 7.5)
		camera.position.y = lerpf(camera.position.y, base_eye + sin(_bob) * (0.032 if sprinting else 0.018), delta * 12.0)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.32 if sprinting else 0.48
			_step_audio.pitch_scale = randf_range(0.92, 1.08)
			_step_audio.play()
	else:
		camera.position.y = lerpf(camera.position.y, base_eye, delta * 10.0)
		_step_timer = 0.05

	visual.animate(delta, horiz_speed, crouching, sitting)
	var target_fov := _base_fov + (6.0 if sprinting else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, delta * 8.0)
	camera_3p.fov = camera.fov

	var target: Object = _target()
	var text := ""
	if sitting and not busy and not paused:
		text = "[E / Space] Stand up"
	elif target and not busy and not paused and not _inv_layer.visible and not _custom_layer.visible:
		text = "[E] " + target.prompt
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
