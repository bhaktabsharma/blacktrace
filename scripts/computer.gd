extends StaticBody3D

const Desktop := preload("res://scripts/os/desktop.gd")
const prompt := "Use computer"

var overlay := CanvasLayer.new()
var desktop := Desktop.new()
var user: Node = null

func _ready() -> void:
	overlay.visible = false
	overlay.layer = 2
	add_child(overlay)
	overlay.add_child(desktop)
	desktop.close_requested.connect(close)

func interact(player: Node) -> void:
	user = player
	user.busy = true
	overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	desktop.show_app(true)

func close() -> void:
	if user == null:
		return
	overlay.visible = false
	user.busy = false
	user = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if user and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
