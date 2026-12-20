extends CharacterBody3D
## Lightweight, responsive drivable car with chase camera, fuel, and enter/exit.

const Art := preload("res://scripts/art.gd")
const Materials := preload("res://scripts/materials.gd")

const MAX_SPEED := 16.0
const REVERSE_SPEED := -6.5
const ACCEL := 11.0
const BRAKE := 18.0
const DRAG := 4.5
const TURN_SPEED := 2.2

var prompt := "Drive car"
var model_name := "car_sedan"
var driver: Node = null
var speed := 0.0
var fuel := 100.0
var health := 100.0

var spring := SpringArm3D.new()
var cam := Camera3D.new()

func _ready() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.3, 3.6)
	col.shape = box
	col.position.y = 0.65
	add_child(col)

	Art.place(self, model_name, Vector3.ZERO, Vector3(1.8, 1.4, 3.6))
	_lights()

	spring.position = Vector3(0, 1.65, 0)
	spring.spring_length = 4.6
	spring.rotation_degrees.x = -14.0
	spring.add_excluded_object(get_rid())
	add_child(spring)
	spring.add_child(cam)

func _lights() -> void:
	var hl := Materials.emissive(Color(1, 0.95, 0.85), Color(1.0, 0.9, 0.7), 1.8)
	var tl := Materials.emissive(Color(0.8, 0.1, 0.1), Color(1.0, 0.15, 0.15), 1.5)
	for sx in [-0.55, 0.55]:
		_bulb(Vector3(sx, 0.55, 1.81), hl)
		_bulb(Vector3(sx, 0.55, -1.81), tl)

func _bulb(pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.24, 0.12, 0.05)
	b.material = mat
	m.mesh = b
	m.position = pos
	add_child(m)

func interact(player: Node) -> void:
	if driver != null:
		return
	driver = player
	driver.busy = true
	driver.visible = false
	cam.make_current()

func exit_car() -> void:
	if driver == null:
		return
	var p := driver
	driver = null
	speed = 0.0
	velocity = Vector3.ZERO
	p.global_position = global_position + global_transform.basis.x * -1.9 + Vector3(0, 0.1, 0)
	p.visible = true
	p.busy = false
	p._apply_camera_mode()

func _unhandled_input(event: InputEvent) -> void:
	if driver == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E or event.physical_keycode == KEY_F:
			exit_car()
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if driver == null:
		velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
		move_and_slide()
		return

	var throttle := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var steer := float(Input.is_physical_key_pressed(KEY_A)) - float(Input.is_physical_key_pressed(KEY_D))
	var handbrake := Input.is_physical_key_pressed(KEY_SPACE)

	if handbrake:
		speed = move_toward(speed, 0.0, BRAKE * 1.4 * delta)
	elif throttle > 0.0 and fuel > 0.0 and health > 0.0:
		speed = move_toward(speed, MAX_SPEED, ACCEL * delta)
		fuel = maxf(fuel - delta * 0.25, 0.0)
	elif throttle < 0.0 and health > 0.0:
		speed = move_toward(speed, REVERSE_SPEED, BRAKE * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)

	if absf(speed) > 0.4:
		var dir_sign := 1.0 if speed >= 0.0 else -1.0
		rotate_y(steer * TURN_SPEED * dir_sign * minf(absf(speed) / 5.0, 1.0) * delta)

	var forward := global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	var pre_vel := Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	var post_vel := Vector2(velocity.x, velocity.z).length()
	if get_slide_collision_count() > 0 and pre_vel > 6.0 and post_vel < pre_vel * 0.6:
		var impact := (pre_vel - post_vel) * 1.5
		health = maxf(health - impact, 0.0)
		speed = signf(speed) * post_vel * 0.5
	driver.global_position = global_position
