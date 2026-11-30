# 합성 효과음 (프로토타입의 Web Audio 합성음을 PCM으로 미리 만들어 둔다)
extends Node

const RATE := 22050
const VOICES := 10

var enabled := true
var _streams := {}  # name -> Array[AudioStreamWAV] (변형 여러 개)
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()


## 첫 사용자 입력에서 호출. 웹 빌드에서 오디오를 깨우는 자리 (데스크톱·안드로이드는 할 일 없음)
func unlock() -> void:
	pass


func play(name: String, variant := -1) -> void:
	if not enabled or not _streams.has(name):
		return
	var arr: Array = _streams[name]
	var s: AudioStreamWAV = arr[variant % arr.size()] if variant >= 0 else arr[_rng.randi() % arr.size()]
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.play()


# ---------- 합성 ----------

class Buf:
	var data: PackedFloat32Array
	var rng := RandomNumberGenerator.new()

	func _init(sec: float, seed_: int) -> void:
		data = PackedFloat32Array()
		data.resize(int(sec * RATE))
		rng.seed = seed_

	func tone(freq: float, dur: float, type := "sine", vol := 0.1, slide := 0.0, delay := 0.0) -> void:
		var start := int(delay * RATE)
		var n := int((dur + 0.02) * RATE)
		var phase := 0.0
		var f_end := maxf(40.0, freq + slide)
		for i in n:
			var idx := start + i
			if idx >= data.size():
				break
			var t := float(i) / RATE
			var f := freq * pow(f_end / freq, minf(t / dur, 1.0)) if slide != 0.0 else freq
			phase = fmod(phase + f / RATE, 1.0)
			var v := 0.0
			match type:
				"square":
					v = 1.0 if phase < 0.5 else -1.0
				"triangle":
					v = 4.0 * absf(phase - 0.5) - 1.0
				"sawtooth":
					v = 2.0 * phase - 1.0
				_:
					v = sin(TAU * phase)
			# 지수 엔벨로프: 10ms 동안 올라가고 dur 에서 0.0001 로
			var g: float
			if t < 0.01:
				g = 0.0001 * pow(vol / 0.0001, t / 0.01)
			elif t < dur:
				g = vol * pow(0.0001 / vol, (t - 0.01) / maxf(0.001, dur - 0.01))
			else:
				g = 0.0
			data[idx] += v * g

	func noise(dur: float, vol := 0.1, cutoff := 1200.0, delay := 0.0) -> void:
		var start := int(delay * RATE)
		var n := int(dur * RATE)
		var a := 1.0 - exp(-TAU * cutoff / RATE)
		var lp := 0.0
		for i in n:
			var idx := start + i
			if idx >= data.size():
				break
			var r := (rng.randf() * 2.0 - 1.0) * pow(1.0 - float(i) / n, 2.0)
			lp += a * (r - lp)
			data[idx] += lp * vol * 1.6

	func to_stream() -> AudioStreamWAV:
		var bytes := PackedByteArray()
		bytes.resize(data.size() * 2)
		for i in data.size():
			var v := clampi(int(data[i] * 1.8 * 32767.0), -32768, 32767)
			bytes.encode_s16(i * 2, v)
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = RATE
		s.stereo = false
		s.data = bytes
		return s


func _add(name: String, sec: float, fn: Callable, variants := 1) -> void:
	var arr: Array = []
	for v in variants:
		var b := Buf.new(sec, hash(name) + v)
		fn.call(b, v)
		arr.append(b.to_stream())
	_streams[name] = arr


func _build() -> void:
	_add("step", 0.12, func(b: Buf, v: int):
		b.noise(0.06, 0.12, 1600)
		b.tone(180 + v * 20, 0.06, "triangle", 0.05), 4)
	_add("stamp", 0.14, func(b: Buf, _v: int):
		b.noise(0.05, 0.1, 900, 0.03)
		b.tone(320, 0.07, "sine", 0.05, -120, 0.03))
	_add("splash", 0.36, func(b: Buf, _v: int):
		b.noise(0.32, 0.22, 900)
		b.tone(420, 0.2, "sine", 0.06, -260))
	_add("wash", 0.3, func(b: Buf, _v: int):
		b.noise(0.25, 0.12, 2600)
		b.tone(900, 0.08, "sine", 0.06, 400, 0.1))
	_add("dry", 0.07, func(b: Buf, v: int):
		b.tone(1500 + v * 100, 0.04, "sine", 0.025), 3)
	_add("alert", 0.24, func(b: Buf, _v: int):
		b.tone(880, 0.08, "square", 0.05)
		b.tone(1320, 0.12, "square", 0.05, 0, 0.08))
	_add("lost", 0.4, func(b: Buf, _v: int):
		var fs := [523, 659, 784, 1047]
		for i in fs.size():
			b.tone(fs[i], 0.12, "triangle", 0.08, 0, i * 0.07))
	_add("whoosh", 0.24, func(b: Buf, _v: int):
		b.noise(0.22, 0.08, 3200))
	_add("splat", 0.26, func(b: Buf, _v: int):
		b.noise(0.22, 0.3, 700)
		b.tone(200, 0.18, "sine", 0.1, -120))
	_add("caught", 0.45, func(b: Buf, _v: int):
		b.tone(220, 0.4, "sawtooth", 0.08, -120)
		b.noise(0.15, 0.08, 500))
	_add("bump", 0.1, func(b: Buf, _v: int):
		b.tone(110, 0.07, "sine", 0.1))
	_add("push", 0.2, func(b: Buf, _v: int):
		b.noise(0.18, 0.12, 400)
		b.tone(90, 0.15, "triangle", 0.08))
	_add("win", 0.55, func(b: Buf, _v: int):
		var fs := [523, 659, 784, 1047, 1319]
		for i in fs.size():
			b.tone(fs[i], 0.16, "triangle", 0.09, 0, i * 0.08))
	_add("star", 0.2, func(b: Buf, v: int):
		b.tone(784 + v * 196, 0.14, "triangle", 0.12)
		b.tone(1568 + v * 392, 0.1, "sine", 0.05, 0, 0.03), 3)
	_add("paint", 0.08, func(b: Buf, v: int):
		b.tone(500 + v * 100, 0.05, "sine", 0.04), 4)
	_add("tap", 0.06, func(b: Buf, _v: int):
		b.tone(660, 0.04, "triangle", 0.05))
