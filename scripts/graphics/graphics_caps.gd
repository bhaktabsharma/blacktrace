extends RefCounted
## Turns off preset effects the running renderer cannot draw.
## Godot 4.4: SSAO, SSR and volumetric fog are Forward+ only.

const FORWARD_ONLY := ["ssao", "ssr", "volumetric_fog"]

static func mask(cfg: Dictionary, renderer := "") -> Dictionary:
	var method := renderer if renderer != "" else RenderingServer.get_current_rendering_method()
	var out := cfg.duplicate()
	if method != "forward_plus":
		for key in FORWARD_ONLY:
			out[key] = false
	return out

## F3 readout. RAM reads 0 in release exports.
static func stats_line() -> String:
	var fps := Engine.get_frames_per_second()
	return "FPS %d (%.1f ms) | draws %d | objects %d | tris %dk | VRAM %.0fMB | RAM %.0fMB | %s" % [
		fps, 1000.0 / maxf(fps, 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		OS.get_static_memory_usage() / 1048576.0,
		RenderingServer.get_current_rendering_method()]
