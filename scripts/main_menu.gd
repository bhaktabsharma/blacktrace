extends Control

const Settings := preload("res://scripts/settings.gd")
const Slots := preload("res://scripts/slots.gd")
const UITheme := preload("res://scripts/ui_theme.gd")

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var s := Settings.apply(get_tree())
	theme = UITheme.build_theme()

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08)
	add_child(bg)
	var center := CenterContainer.new()
	add_child(center)
	for c in [self, bg, center]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "BLACKTRACE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = Color(0.35, 0.88, 1.0)
	box.add_child(title)

	var sub := Label.new()
	sub.text = "The World Is Your Network."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.modulate = Color(0.70, 0.78, 0.86)
	box.add_child(sub)

	if _has_game():
		_button(box, "Continue", _start)
	_button(box, "New Game", _ask_new)
	for kind in ["Save", "Load"]:
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := Label.new()
		label.text = kind + " slot"
		label.custom_minimum_size.x = 104
		row.add_child(label)
		for i in [1, 2, 3]:
			var button := _button(row, str(i) + (" *" if Slots.used(i) else ""), _slot.bind(kind, i))
			button.custom_minimum_size.x = 46
			button.disabled = not _has_game() if kind == "Save" else not Slots.used(i)

	var q_names := ["Low (iGPU)", "Medium (< GTX 1650)", "High"]
	_button(box, "Graphics: " + q_names[clampi(int(s.quality), 0, 2)], _cycle_quality)
	_button(box, "Sound: " + ("Off" if s.mute else "On"), _toggle_setting.bind("mute"))
	_button(box, "Text: " + ("Large" if s.largetext else "Normal"), _toggle_setting.bind("largetext"))
	_button(box, "Toggle Fullscreen", _toggle_fullscreen)
	_button(box, "Exit", func(): get_tree().quit())

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(272, 38)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _has_game() -> bool:
	return not Slots.files("user://").is_empty()

func _cycle_quality() -> void:
	var s := Settings.load_data()
	s.quality = (int(s.quality) + 1) % 3
	Settings.save_data(s)
	get_tree().reload_current_scene()

func _toggle_setting(key: String) -> void:
	var s := Settings.load_data()
	s[key] = not bool(s.get(key, false))
	Settings.save_data(s)
	get_tree().reload_current_scene()

func _confirm(text: String, action: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = text
	dialog.confirmed.connect(action)
	add_child(dialog)
	dialog.popup_centered()

func _ask_new() -> void:
	if _has_game():
		_confirm("Erase the current game? Save it to a slot first to keep it.", _new_game)
	else:
		_new_game()

func _slot(kind: String, i: int) -> void:
	if kind == "Save":
		if Slots.used(i):
			_confirm("Overwrite slot %d?" % i, _save_to.bind(i))
		else:
			_save_to(i)
	elif _has_game():
		_confirm("Load slot %d? It replaces the current game." % i, _load_from.bind(i))
	else:
		_load_from(i)

func _save_to(i: int) -> void:
	Slots.save_slot(i)
	get_tree().reload_current_scene()

func _load_from(i: int) -> void:
	if Slots.load_slot(i):
		_start()

func _new_game() -> void:
	Slots.wipe("user://")
	_start()

func _start() -> void:
	get_tree().change_scene_to_file("res://scenes/apartment.tscn")

func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
