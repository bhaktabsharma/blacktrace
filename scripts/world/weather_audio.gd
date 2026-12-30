extends Node
## Rain loop and thunder, generated in code. Silent indoors.

const Sound := preload("res://scripts/sound.gd")
const Weather := preload("res://scripts/world/weather.gd")

var rain := AudioStreamPlayer.new()
var thunder := AudioStreamPlayer.new()
var next_thunder := 6.0

func _ready() -> void:
	rain.stream = Sound.make(2.0, 55.0, 1.0, 0.1, true, 0.45)
	thunder.stream = Sound.make(2.5, 38.0, 0.85, 0.5)
	add_child(rain)
	add_child(thunder)

func update(delta: float, state: int, outdoors: bool) -> void:
	var raining := outdoors and (state == Weather.State.RAIN or state == Weather.State.STORM)
	rain.volume_db = 0.0 if state == Weather.State.STORM else -6.0
	if rain.playing != raining:
		rain.playing = raining
	if not (outdoors and state == Weather.State.STORM):
		next_thunder = 6.0
		return
	next_thunder -= delta
	if next_thunder <= 0.0:
		next_thunder = randf_range(12.0, 30.0)
		thunder.play()
