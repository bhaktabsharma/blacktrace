extends RefCounted
## Generates smooth procedural sound effects in code so no audio files are needed.

static func make(seconds: float, freq: float, noise: float, volume: float, loop := false, smoothing := 0.04) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var smooth := 0.0
	for i in count:
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), smoothing)
		var env := 1.0
		if not loop:
			var t := float(i) / count
			env = minf(t * 25.0, 1.0) * (1.0 - t)
		var value := (sin(TAU * freq * i / rate) * (1.0 - noise) + smooth * 3.5 * noise) * env
		data.encode_s16(i * 2, int(clampf(value * volume, -1.0, 1.0) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	return wav

static func make_ambience(seconds: float, volume: float) -> AudioStreamWAV:
	return make(seconds, 55.0, 0.85, volume, true)

static func make_rumble(seconds: float, volume: float) -> AudioStreamWAV:
	return make(seconds, 42.0, 0.72, volume, true)

static func make_chime(seconds: float, freq: float, volume: float) -> AudioStreamWAV:
	return make(seconds, freq, 0.02, volume, false)

static func make_step() -> AudioStreamWAV:
	return make(0.08, 95.0, 0.85, 0.14, false)
