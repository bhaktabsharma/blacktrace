extends RefCounted
## Named characters face a nearby player and comment on the hour and weather.

const Weather := preload("res://scripts/world/weather.gd")
const NOTICE_RANGE := 4.0

static func update(npcs: Array, player_pos: Vector3, delta: float) -> void:
	for npc: Node3D in npcs:
		if not npc.is_visible_in_tree():
			continue
		var to := player_pos - npc.global_position
		var yaw := atan2(to.x, to.z) if Vector2(to.x, to.z).length() < NOTICE_RANGE else 0.0
		npc.rotation.y = lerp_angle(npc.rotation.y, yaw, minf(delta * 6.0, 1.0))

static func remark(hour: int, weather_state: int) -> String:
	match weather_state:
		Weather.State.STORM:
			return " Get indoors soon, this storm is bad."
		Weather.State.RAIN:
			return " Miserable weather, isn't it?"
		Weather.State.FOG:
			return " Can barely see across the street."
	return " You're out late." if hour < 6 or hour >= 19 else ""
