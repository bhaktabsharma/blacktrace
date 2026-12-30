extends Node3D
## Lightweight dynamic weather (Clear, Overcast, Rain, Storm, Fog) with player-attached particle pool.

enum State { CLEAR = 0, OVERCAST = 1, RAIN = 2, STORM = 3, FOG = 4 }

## Road wetness each state settles at. Roads soak faster than they dry.
const WET_TARGET := [0.15, 0.68, 0.92, 1.0, 0.6]
const SOAK_PER_SEC := 0.05
const DRY_PER_SEC := 0.012

var wetness := 0.15

var state := State.CLEAR
var _rain := GPUParticles3D.new()
var _timer := 90.0

func _ready() -> void:
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(12.0, 1.0, 12.0)
	pmat.direction = Vector3(0.08, -1.0, 0.0)
	pmat.spread = 3.0
	pmat.initial_velocity_min = 14.0
	pmat.initial_velocity_max = 18.0
	pmat.gravity = Vector3.ZERO
	_rain.process_material = pmat
	_rain.amount = 220
	_rain.lifetime = 0.85
	_rain.visibility_aabb = AABB(Vector3(-14, -12, -14), Vector3(28, 16, 28))
	var drop := BoxMesh.new()
	drop.size = Vector3(0.02, 0.35, 0.02)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.72, 0.82, 0.96, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dmat
	_rain.draw_pass_1 = drop
	_rain.emitting = false
	add_child(_rain)

func update_weather(delta: float, player_pos: Vector3, outdoors: bool) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(75.0, 140.0)
		state = [State.CLEAR, State.CLEAR, State.CLEAR, State.OVERCAST, State.OVERCAST, State.RAIN, State.STORM, State.FOG][randi() % 8]
	var target: float = WET_TARGET[state]
	wetness = move_toward(wetness, target, (SOAK_PER_SEC if target > wetness else DRY_PER_SEC) * delta)
	var drops := 500 if state == State.STORM else 220
	if _rain.amount != drops:
		_rain.amount = drops
	_rain.emitting = outdoors and is_raining()
	if _rain.emitting:
		_rain.global_position = player_pos + Vector3(0, 9.0, 0)

func is_raining() -> bool:
	return state == State.RAIN or state == State.STORM

func label() -> String:
	return ["Clear", "Overcast", "Rain", "Storm", "Fog"][state]
