extends CanvasLayer
## Destination selector overlay for Taxi and Intercity Bus transport.

const UITheme := preload("res://scripts/ui_theme.gd")

var _title := Label.new()
var _list := VBoxContainer.new()
var _on_pick: Callable

func _ready() -> void:
	layer = 4
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UITheme.build_theme()
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_title.add_theme_font_size_override("font_size", 18)
	_title.modulate = Color(0.35, 0.88, 1.0)
	box.add_child(_title)
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)
	var cancel := Button.new()
	cancel.text = "Cancel [Esc]"
	cancel.custom_minimum_size = Vector2(260, 36)
	cancel.pressed.connect(close)
	box.add_child(cancel)

func open(title_text: String, options: Array, on_pick: Callable) -> void:
	_title.text = title_text
	_on_pick = on_pick
	for c in _list.get_children():
		c.queue_free()
	for opt in options:
		var b := Button.new()
		b.text = opt[0]
		b.custom_minimum_size = Vector2(260, 36)
		var dest_id: String = opt[1]
		b.pressed.connect(func():
			close()
			_on_pick.call(dest_id)
		)
		_list.add_child(b)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
