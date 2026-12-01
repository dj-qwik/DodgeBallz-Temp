extends Node
## Pooled one-shot SFX on dedicated buses.
## TEMPORARY ASSETS: every sound is synthesized procedurally at startup as a placeholder.

const RATE := 22050
const POOL := 16
const BUSES := ["Music", "SFX", "Voices", "Announcer", "Ambience", "Crowd", "UI"]

var streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_rng.seed = 1987
	_build()


func play(id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(id):
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = streams[id]
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch, 0.3, 3.0)
	p.play()


func _build() -> void:
	streams[&"throw"] = _wav(_whoosh(0.24, 0.9, 0.55))
	streams[&"dodge"] = _wav(_whoosh(0.15, 0.6, 0.35))
	streams[&"thump"] = _wav(_thump(0.35, 160.0, 42.0, 0.95))
	streams[&"bounce"] = _wav(_thump(0.12, 260.0, 120.0, 0.45))
	streams[&"block"] = _wav(_thump(0.16, 520.0, 220.0, 0.7))
	streams[&"splat"] = _wav(_splat(0.42))
	streams[&"catch"] = _wav(_slap())
	streams[&"perfect"] = _wav(_arp([660.0, 880.0, 1320.0, 1760.0], 0.07, 0.4))
	streams[&"super"] = _wav(_arp([220.0, 330.0, 440.0, 660.0, 880.0], 0.06, 0.45))
	streams[&"whistle"] = _wav(_whistle(0.55))
	streams[&"buzzer"] = _wav(_buzzer(0.8))
	streams[&"beat"] = _wav(_tone(1200.0, 0.035, 0.35))
	streams[&"beat_hit"] = _wav(_tone(1900.0, 0.07, 0.5))
	streams[&"jump"] = _wav(_sweep(260.0, 560.0, 0.1, 0.25))
	streams[&"pickup"] = _wav(_arp([520.0, 780.0], 0.05, 0.3))
	streams[&"warn"] = _wav(_tone(440.0, 0.14, 0.4))
	streams[&"ui"] = _wav(_tone(900.0, 0.04, 0.3))
	streams[&"meter"] = _wav(_arp([440.0, 554.0, 659.0, 880.0], 0.05, 0.35))


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _buf(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


func _whoosh(dur: float, amp: float, bright: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var env := pow(sin(PI * t), 2.0)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * lerpf(0.03, bright, t)
		out[i] = lp * env * amp * 2.5
	return out


func _thump(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var ts := float(i) / RATE
		phase += TAU * lerpf(f0, f1, sqrt(t)) / RATE
		var click := _rng.randf_range(-1.0, 1.0) * exp(-ts * 90.0) * 0.5
		out[i] = (sin(phase) * exp(-t * 5.0) + click) * amp
	return out


func _splat(dur: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.22
		var crackle := 0.0
		if _rng.randf() < 0.004:
			crackle = _rng.randf_range(-0.8, 0.8)
		out[i] = (lp * 1.8 + crackle) * exp(-t * 4.5) * 0.7
	return out


func _slap() -> PackedFloat32Array:
	var out := _buf(0.12)
	var lp := 0.0
	var phase := 0.0
	for i in out.size():
		var ts := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.3
		phase += TAU * 180.0 / RATE
		out[i] = ((n - lp) * exp(-ts * 45.0) + sin(phase) * exp(-ts * 30.0) * 0.6) * 0.8
	return out


func _arp(freqs: Array, note: float, amp: float) -> PackedFloat32Array:
	var out := _buf(note * freqs.size() + 0.1)
	var n := int(note * RATE)
	for i in out.size():
		var idx := mini(i / n, freqs.size() - 1)
		var ts := float(i - idx * n) / RATE
		var f: float = freqs[idx]
		var s := sin(TAU * f * ts) + 0.3 * sin(TAU * f * 3.0 * ts)
		out[i] = s * exp(-ts * 18.0) * amp
	return out


func _whistle(dur: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var ts := float(i) / RATE
		phase += TAU * (2600.0 + 140.0 * sin(TAU * 28.0 * ts)) / RATE
		var env := minf(1.0, t * 25.0) * minf(1.0, (1.0 - t) * 8.0)
		out[i] = (sin(phase) + _rng.randf_range(-0.15, 0.15)) * env * 0.35
	return out


func _buzzer(dur: float) -> PackedFloat32Array:
	var out := _buf(dur)
	for i in out.size():
		var t := float(i) / out.size()
		var ts := float(i) / RATE
		var s := signf(sin(TAU * 180.0 * ts)) + 0.5 * signf(sin(TAU * 186.0 * ts))
		out[i] = s * minf(1.0, (1.0 - t) * 6.0) * 0.18
	return out


func _tone(f: float, dur: float, amp: float) -> PackedFloat32Array:
	var out := _buf(dur)
	for i in out.size():
		var ts := float(i) / RATE
		out[i] = sin(TAU * f * ts) * exp(-ts / dur * 3.0) * amp
	return out


func _sweep(f0: float, f1: float, dur: float, amp: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += TAU * lerpf(f0, f1, t) / RATE
		out[i] = sin(phase) * (1.0 - t) * amp
	return out
