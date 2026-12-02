extends RefCounted
## Original Gh0st St0ries PCM score and foley. No sample dependencies.
const RATE := 22050
const PEAK := 0.32
const CUES := {
	"street_ambience": {"seconds": 8.0, "group": "ambient", "loop": true, "seed": 101, "caption": "[Rain patters against the shelter. Tires wash across the wet road.]"},
	"bus_arrival": {"seconds": 4.0, "group": "sfx", "loop": false, "seed": 202, "caption": "[A bus approaches. Its indicator ticks as it slows.]"},
	"bus_anomaly": {"seconds": 3.0, "group": "sfx", "loop": false, "seed": 303, "caption": "[The road sound drops away. The bus indicator repeats unevenly.]"},
	"office_ambience": {"seconds": 6.0, "group": "ambient", "loop": true, "seed": 404, "caption": "[A low ventilation hum in the quiet office.]"},
	"ui_confirm": {"seconds": 0.18, "group": "sfx", "loop": false, "seed": 505, "caption": ""},
	"opening_theme": {"seconds": 12.0, "group": "music", "loop": false, "seed": 606, "caption": ""}
}

static func metadata(cue: String) -> Dictionary:
	return CUES.get(cue, {}).duplicate(true)

static func _tone(hz: float, t: float) -> float:
	return sin(TAU * hz * t)

static func _env(t: float, duration: float, attack: float, release: float) -> float:
	return clampf(minf(t / attack, (duration - t) / release), 0.0, 1.0)

static func _tick(t: float, start: float) -> float:
	var local := t - start
	if local < 0.0 or local >= 0.075:
		return 0.0
	return _env(local, 0.075, 0.008, 0.06) * (_tone(680.0, local) + 0.3 * _tone(1050.0, local))

static func _sample(cue: String, t: float, noise: float, low: float, slow: float) -> float:
	match cue:
		"street_ambience":
			# Rain on metal/glass and distant tire wash; no dramatic thunder.
			return 0.085 * noise + 0.26 * low + 0.34 * slow * (0.65 + 0.35 * _tone(0.25, t))
		"office_ambience":
			# Cheap ventilation motor and diffuse room noise, not a threatening drone.
			return 0.014 * _tone(50.0, t) + 0.008 * _tone(100.0, t) + 0.105 * slow + 0.022 * low
		"bus_arrival":
			var approach := smoothstep(0.0, 2.2, t)
			var engine := _tone(68.0 + 9.0 * t, t) + 0.32 * _tone(136.0 + 18.0 * t, t)
			return approach * (0.052 * engine + 0.22 * low + 0.18 * slow) * _env(t, 4.0, 0.35, 0.8) + 0.065 * (_tick(t, 2.05) + _tick(t, 2.62) + _tick(t, 3.19))
		"bus_anomaly":
			# Familiar indicator falls out of rhythm. Last 1.1 seconds are silence.
			if t >= 1.9:
				return 0.0
			var wrong := _tick(t, 0.15) + _tick(t, 0.72) + _tick(t, 0.91) + _tick(t, 1.6)
			return 0.055 * wrong + 0.035 * (_tone(73.0, t) + _tone(76.0, t)) * _env(t, 1.9, 0.18, 0.45) + 0.08 * low * _env(t, 1.9, 0.1, 0.5)
		"ui_confirm":
			return 0.065 * (_tone(523.25, t) + 0.28 * _tone(783.99, t)) * _env(t, 0.18, 0.015, 0.12)
		"opening_theme":
			# Original sparse motif: D4, A4, F4, E4, D4; no borrowed melody.
			var notes := [293.665, 440.0, 349.228, 329.628, 293.665]
			var starts := [0.6, 2.3, 4.0, 6.4, 8.3]
			var out := 0.0
			for i in range(notes.size()):
				var local: float = t - starts[i]
				if local >= 0.0 and local < 2.8:
					var hz: float = notes[i]
					out += 0.047 * (_tone(hz, local) + 0.22 * _tone(hz * 2.0, local)) * _env(local, 2.8, 0.12, 2.1) * exp(-0.65 * local)
			return out
	return 0.0

static func build(cue: String) -> AudioStreamWAV:
	var info := metadata(cue)
	if info.is_empty():
		return null
	var frames := int(float(info.seconds) * RATE)
	var looped: bool = info.loop
	var overlap := int(RATE * 0.08) if looped else 0
	var samples := PackedFloat32Array()
	samples.resize(frames + overlap)
	# Park-Miller integer PRNG: independent of global RNG and frame rate.
	var state: int = info.seed
	var low := 0.0
	var slow := 0.0
	for i in range(samples.size()):
		state = (state * 48271) % 2147483647
		var white := float(state) / 1073741823.5 - 1.0
		low = lerpf(low, white, 0.13)
		slow = lerpf(slow, white, 0.012)
		samples[i] = _sample(cue, float(i) / RATE, white, low, slow)
	# Crossfade the extra tail into the start; forward loop wraps continuously.
	for i in range(overlap):
		var weight := smoothstep(0.0, float(overlap - 1), float(i))
		samples[i] = lerpf(samples[frames + i], samples[i], weight)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	for i in range(frames):
		var value := clampf(samples[i], -PEAK, PEAK)
		pcm.encode_s16(i * 2, roundi(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = pcm
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	return stream
