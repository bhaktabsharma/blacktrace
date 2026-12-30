extends RefCounted
## Picks and generates footstep sounds by surface.

const Sound := preload("res://scripts/sound.gd")

static func surface_for(zone: String, wetness: float) -> String:
	if zone == "apartment":
		return "wood"
	if zone == "train":
		return "metal"
	return "wet" if wetness >= 0.75 else "pavement"

static func stream(surface: String) -> AudioStreamWAV:
	match surface:
		"wood":
			return Sound.make(0.09, 140.0, 0.5, 0.14)
		"metal":
			return Sound.make(0.14, 420.0, 0.35, 0.1)
		"wet":
			return Sound.make(0.14, 80.0, 0.95, 0.12, false, 0.35)
	return Sound.make_step()
