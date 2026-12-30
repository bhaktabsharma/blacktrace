extends SceneTree
## Saves city views to PNGs for visual checks. Overwrites the save, so it needs CI=1.
## Run: CI=1 SHOT_DIR=/some/folder godot --path . -s tests/visual_capture.gd

const Weather := preload("res://scripts/world/weather.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("CI") == "":
		print("refused: back up your saves, then set CI=1")
		quit(1)
		return
	var world: Node = load("res://scenes/apartment.tscn").instantiate()
	root.add_child(world)
	await _frames(10)
	var travel: Node = world.get_node("Travel")
	var folder := OS.get_environment("SHOT_DIR")
	var clear := Weather.State.CLEAR
	# [file name, district, weather, camera yaw, minute of day]
	for shot in [["clear", "northbridge", clear, PI, 780], ["rain", "northbridge", Weather.State.RAIN, PI, 780],
			["fog", "northbridge", Weather.State.FOG, PI, 780], ["night", "northbridge", clear, PI, 1380],
			["westhaven", "westhaven", clear, PI, 780], ["ironvale", "ironvale", clear, PI, 780],
			["blackmoor", "blackmoor", clear, PI, 780]]:
		var only := OS.get_environment("SHOTS")
		if only != "" and shot[0] not in only.split(","):
			continue
		travel.minutes = shot[4]
		travel.go(shot[1], travel.ARRIVE, shot[3])
		travel.weather.state = shot[2]
		travel.weather.wetness = Weather.WET_TARGET[shot[2]]
		travel.weather._timer = 999.0
		await _frames(40)
		root.get_texture().get_image().save_png("%s/%s.png" % [folder, shot[0]])
		print("saved ", shot[0])
	quit(0)

func _frames(count: int) -> void:
	for i in count:
		await process_frame
