# 합성 효과음. 파일 없이 실행할 때 PCM으로 만들어 캐시한다.
#
# 만드는 시점: 시작할 때 한꺼번에 만들면 웹에서 1~3초 멈춘다. 그래서 _define()은 만드는 법(레시피)만
# 줄 세워 두고, _process()가 프레임마다 BAKE_BUDGET_MS 안에서 하나씩 굽는다. 아직 안 구운 소리를
# play()가 부르면 그 소리만 바로 굽는다. 한 번 구운 소리는 _streams에 남는다.
#
# 판(board.gd)은 소리를 이름으로만 부른다("step", "push", "splash", "alert", "caught"…).
# 같은 이름이 여러 상황에 쓰이므로(예: "push" = 카트 밀기 + 집게 내려치기),
# main이 행동마다 set_turn()으로 이번 턴의 이벤트를 넘겨 주면 여기서 상황에 맞는 소리로 바꿔 낸다.
# 규칙·이벤트는 읽기만 한다.
extends Node

const RATE := 22050
const VOICES := 12
const BAKE_BUDGET_MS := 4  # 프레임당 굽는 시간 (60fps 한 프레임 16ms 중)

## 이름별 음량(dB)과 음높이 흔들림 폭. 자주 나는 소리는 작게, 큰 사건은 크게
const MIX := {
	"step_wet": [-7.0, 0.07], "step_mid": [-8.0, 0.07], "step_dry": [-9.0, 0.08],
	"splash": [-4.0, 0.05], "splash_in": [-4.0, 0.05], "wash": [-6.0, 0.05],
	"stamp": [-8.0, 0.06], "dry": [-12.0, 0.08],
	"alert": [-5.0, 0.0], "lost": [-5.0, 0.0],
	"whoosh": [-6.0, 0.06], "splat": [-2.0, 0.05],
	"caught": [-2.0, 0.0], "dried": [-3.0, 0.0],
	"bump": [-6.0, 0.06], "push": [-4.0, 0.06],
	"slam": [0.0, 0.04], "claw_hit": [-1.0, 0.03], "shatter": [-3.0, 0.05], "zap": [-5.0, 0.04],
	"boss_down": [-2.0, 0.0],
	"win": [-3.0, 0.0], "star": [-3.0, 0.0],
	"paint": [-12.0, 0.1], "tap": [-11.0, 0.08],
	"card": [-14.0, 0.12], "sting_in": [-6.0, 0.0],
}

var enabled := true
var _streams := {}  # name -> Array[AudioStreamWAV] (변형 여러 개). 구운 것만
var _recipes := {}  # name -> {"sec", "fn", "variants", "done": 구운 변형들}. 다 굽기 전까지만
var _queue: Array[String] = []  # 구울 순서
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()
var _remap := {}      # 이번 턴: 판이 부르는 이름 -> 실제 낼 소리 목록 (부른 순서대로 꺼냄)
var _wet := 1.0       # 이번 턴 수분 비율 0~1 (발소리 질감)
var _last := {}       # name -> 마지막으로 낸 시각(ms). 연달아 나면 음높이를 조금씩 올린다
var _streak := {}


func _ready() -> void:
	_rng.randomize()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_define()


## 남은 레시피를 프레임 예산 안에서 굽는다. 다 구우면 멈춘다
func _process(_delta: float) -> void:
	var until := Time.get_ticks_msec() + BAKE_BUDGET_MS
	while not _queue.is_empty() and Time.get_ticks_msec() < until:
		_bake_one(_queue[0])  # 변형 하나씩 (큰 소리 하나가 한 프레임을 다 먹지 않게)
	if _queue.is_empty():
		set_process(false)


## 행동 하나의 결과(session.act의 반환값)와 최대 수분을 받아, 이번 턴에 판이 부를 이름을 상황별 소리로 바꿀 표를 만든다.
## 판이 부르는 순서(지연 시간 순)에 맞춰 줄을 세운다.
func set_turn(result: Dictionary, max_water: int) -> void:
	_remap = {}
	var n = result.get("next")
	if n != null and max_water > 0:
		_wet = clampf(float(n.water) / max_water, 0.0, 1.0)
	else:
		_wet = 1.0
	var events: Array = result.get("events", [])
	var broke := false
	for e in events:
		if e["type"] == "tank_break":
			broke = true
	var q := {}  # name -> [[delay, 소리]]
	for e in events:
		match e["type"]:
			"push":
				_q(q, "push", 0, "push")
			"boss_slam":
				_q(q, "push", 180, "slam")
			"pool":
				_q(q, "splash", 120, "splash")
			"refill":
				if not broke:
					_q(q, "splash", 120, "splash_in")
			"tank_break":
				_q(q, "splash", 100, "shatter")
			"spotted":
				_q(q, "alert", 150, "alert")
			"shock":
				_q(q, "alert", 180, "zap")
			"dried":
				_q(q, "caught", 150, "dried")
			"boss_hit":
				_q(q, "caught", 140, "claw_hit")
			"caught":
				_q(q, "caught", 150, "caught")
			"boss_down":
				_q(q, "win", 500, "boss_down")
			"win":
				_q(q, "win", 150, "win")
	for k in q:
		var arr: Array = q[k]
		arr.sort_custom(func(a, b): return a[0] < b[0])
		_remap[k] = arr.map(func(x): return x[1])


static func _q(q: Dictionary, name: String, delay: int, sound: String) -> void:
	if not q.has(name):
		q[name] = []
	q[name].append([delay, sound])


func play(name: String, variant := -1) -> void:
	if not enabled:
		return
	var real := name
	if _remap.has(name) and not _remap[name].is_empty():
		real = _remap[name].pop_front()
	elif name == "step":
		real = "step_wet" if _wet > 0.6 else ("step_mid" if _wet > 0.25 else "step_dry")
	if not _streams.has(real):
		if not _recipes.has(real):
			return
		_bake(real)
	var arr: Array = _streams[real]
	var s: AudioStreamWAV = arr[variant % arr.size()] if variant >= 0 else arr[_rng.randi() % arr.size()]
	var mix: Array = MIX.get(real, [-6.0, 0.0])
	# 같은 소리가 빨리 이어지면 조금씩 높게 (단조롭지 않게), 아니면 살짝 무작위로
	var now := Time.get_ticks_msec()
	var st: int = _streak.get(real, 0)
	st = st + 1 if now - int(_last.get(real, -10000)) < 700 else 0
	_streak[real] = st
	_last[real] = now
	var pitch: float = 1.0 + _rng.randf_range(-mix[1], mix[1]) + minf(st, 6) * mix[1] * 0.35
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.volume_db = mix[0]
	p.pitch_scale = pitch
	p.play()


# ---------- 합성 ----------

class Buf:
	const WAVES := {"sine": 0, "square": 1, "triangle": 2, "sawtooth": 3}
	var data: PackedFloat32Array
	var rng := RandomNumberGenerator.new()

	func _init(sec: float, seed_: int) -> void:
		data = PackedFloat32Array()
		data.resize(int(sec * RATE))
		rng.seed = seed_

	## 소리 하나. attack 동안 올라가고 dur까지 지수로 줄어든다. slide는 끝 주파수까지의 차이(지수 곡선)
	## 지수 곡선은 샘플마다 pow를 부르지 않고 한 샘플당 비율을 곱해 간다 (같은 곡선, 몇 배 빠름)
	func tone(freq: float, dur: float, type := "sine", vol := 0.1, slide := 0.0, delay := 0.0, attack := 0.008) -> void:
		var start := int(delay * RATE)
		var n := mini(int(dur * RATE) + 1, data.size() - start)  # dur 뒤는 소리가 0이라 건너뜀
		var wave: int = WAVES.get(type, 0)
		var decay_len := maxf(0.001, dur - attack)
		var decay := pow(0.0005, 1.0 / (decay_len * RATE))
		var f := freq
		var f_step := pow(maxf(30.0, freq + slide) / freq, 1.0 / (dur * RATE)) if slide != 0.0 else 1.0
		var g := 0.0
		var decaying := false
		var phase := 0.0
		for i in n:
			var t := float(i) / RATE
			if t >= dur:
				break
			phase += f / RATE
			phase -= floorf(phase)
			f *= f_step
			if t < attack:
				g = vol * t / attack
			elif decaying:
				g *= decay
			else:
				g = vol * pow(0.0005, (t - attack) / decay_len)
				decaying = true
			var v: float
			match wave:
				1:
					v = 1.0 if phase < 0.5 else -1.0
				2:
					v = 4.0 * absf(phase - 0.5) - 1.0
				3:
					v = 2.0 * phase - 1.0
				_:
					v = sin(TAU * phase)
			data[start + i] += v * g

	## 걸러진 잡음. cutoff_end를 주면 주파수가 그쪽으로 움직인다 (찰박·쉭 소리)
	func noise(dur: float, vol := 0.1, cutoff := 1200.0, delay := 0.0, cutoff_end := -1.0, attack := 0.002) -> void:
		var start := int(delay * RATE)
		var n := int(dur * RATE)
		var sweep := cutoff_end >= 0.0
		var a := 1.0 - exp(-TAU * cutoff / RATE)  # 주파수가 안 움직이면 한 번만 계산
		var ramp := attack * RATE + 1.0
		var lp := 0.0
		var lp2 := 0.0
		for i in mini(n, data.size() - start):
			var idx := start + i
			var u := float(i) / n
			if sweep:
				a = 1.0 - exp(-TAU * lerpf(cutoff, cutoff_end, u) / RATE)
			var fall := 1.0 - u
			var env := fall * fall * minf(1.0, float(i) / ramp)
			var r := (rng.randf() * 2.0 - 1.0) * env
			lp += a * (r - lp)
			lp2 += a * (lp - lp2)
			data[idx] += lp2 * vol * 2.2

	## 물방울 "뽁": 빠르게 올라가는 사인 (물 소리의 핵심)
	func bubble(freq: float, vol: float, delay := 0.0, dur := 0.05) -> void:
		tone(freq, dur, "sine", vol, freq * 0.9, delay, 0.003)

	## 전기 지직: 켰다 껐다 하는 톱니 + 잡음
	func buzz(dur: float, vol: float, delay := 0.0) -> void:
		var start := int(delay * RATE)
		var n := int(dur * RATE)
		var phase := 0.0
		var gate := 1.0
		for i in n:
			var idx := start + i
			if idx >= data.size():
				break
			if i % 330 == 0:
				gate = 1.0 if rng.randf() < 0.7 else 0.15
			var f := 110.0 + rng.randf() * 60.0
			phase = fmod(phase + f / RATE, 1.0)
			var env := pow(1.0 - float(i) / n, 1.2)
			data[idx] += ((2.0 * phase - 1.0) * 0.7 + (rng.randf() * 2.0 - 1.0) * 0.5) * vol * env * gate

	func to_stream() -> AudioStreamWAV:
		var bytes := PackedByteArray()
		bytes.resize(data.size() * 2)
		for i in data.size():
			# 부드럽게 눌러 깨짐 없이
			var x := data[i] * 1.8
			var v := clampi(int(x / (1.0 + absf(x)) * 1.25 * 32767.0), -32768, 32767)
			bytes.encode_s16(i * 2, v)
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = RATE
		s.stereo = false
		s.data = bytes
		return s


## 레시피 등록 (굽기는 나중에). 먼저 등록한 것부터 굽는다
func _add(name: String, sec: float, fn: Callable, variants := 1) -> void:
	_recipes[name] = {"sec": sec, "fn": fn, "variants": variants, "done": []}
	_queue.append(name)


## 남은 변형을 모두 굽는다 (play()가 아직 안 구운 소리를 부를 때)
func _bake(name: String) -> void:
	while _recipes.has(name):
		_bake_one(name)


## 변형 하나를 굽고, 다 구웠으면 _streams로 옮긴다
func _bake_one(name: String) -> void:
	var r: Dictionary = _recipes[name]
	var done: Array = r["done"]
	var v := done.size()
	var b := Buf.new(r["sec"], hash(name) + v * 7919)
	r["fn"].call(b, v)
	done.append(b.to_stream())
	if done.size() == r["variants"]:
		_streams[name] = done
		_recipes.erase(name)
		_queue.erase(name)


## 모든 소리의 레시피. 첫 화면과 첫 방에서 먼저 쓰는 소리를 앞에 둔다
func _define() -> void:
	# --- 첫 화면·버튼 ---
	_add("tap", 0.07, func(b: Buf, v: int):
		b.tone(700 + v * 60, 0.035, "triangle", 0.07, 200)
		b.noise(0.01, 0.05, 4000), 3)
	_add("sting_in", 0.25, func(b: Buf, _v: int):
		# 화면·결과 카드가 들어오는 쉭
		b.noise(0.18, 0.08, 600, 0.0, 3500, 0.12))
	_add("card", 0.06, func(b: Buf, v: int):
		b.tone(1200 + v * 150, 0.03, "sine", 0.04), 4)
	# --- 발소리: 젖을수록 찰박, 마를수록 짧고 건조한 톡 ---
	_add("step_wet", 0.16, func(b: Buf, v: int):
		b.noise(0.07, 0.18, 2200, 0.0, 500)
		b.bubble(380 + v * 45, 0.07, 0.015)
		b.tone(95, 0.06, "sine", 0.12, -30), 4)
	_add("step_mid", 0.12, func(b: Buf, v: int):
		b.noise(0.05, 0.13, 1500, 0.0, 600)
		b.bubble(300 + v * 40, 0.035, 0.01, 0.035)
		b.tone(110, 0.05, "sine", 0.1, -30), 4)
	_add("step_dry", 0.08, func(b: Buf, v: int):
		b.noise(0.025, 0.1, 3200)
		b.tone(170 + v * 15, 0.035, "triangle", 0.06, -40), 4)
	_add("stamp", 0.12, func(b: Buf, _v: int):
		b.noise(0.05, 0.08, 900, 0.02)
		b.bubble(520, 0.03, 0.02))
	_add("dry", 0.1, func(b: Buf, v: int):
		b.noise(0.06, 0.05, 5000, 0.0, 2500)
		b.tone(1300 + v * 120, 0.04, "sine", 0.02, 300), 3)
	# --- 물 ---
	_add("splash", 0.45, func(b: Buf, v: int):
		b.noise(0.38, 0.3, 2600, 0.0, 500)
		b.tone(140, 0.12, "sine", 0.16, -60)
		for k in 4:
			b.bubble(500 + b.rng.randf() * 500, 0.05, 0.06 + k * 0.055 + b.rng.randf() * 0.03), 3)
	_add("splash_in", 0.5, func(b: Buf, _v: int):
		# 물에 쏙 들어감: 큰 퐁 + 뽀글뽀글
		b.tone(160, 0.14, "sine", 0.18, 260)
		b.noise(0.22, 0.2, 1800, 0.02, 400)
		for k in 6:
			b.bubble(600 + b.rng.randf() * 700, 0.045, 0.1 + k * 0.05 + b.rng.randf() * 0.02, 0.04), 2)
	_add("wash", 0.32, func(b: Buf, _v: int):
		b.noise(0.25, 0.12, 2600)
		b.tone(900, 0.08, "sine", 0.06, 400, 0.1))
	# --- 먹물 ---
	_add("whoosh", 0.3, func(b: Buf, _v: int):
		b.noise(0.26, 0.14, 900, 0.0, 4200, 0.12)
		b.bubble(240, 0.05, 0.0, 0.08), 2)
	_add("splat", 0.4, func(b: Buf, _v: int):
		b.tone(120, 0.2, "sine", 0.3, -70)
		b.noise(0.3, 0.32, 1800, 0.0, 300)
		b.noise(0.06, 0.2, 5000)
		for k in 3:
			b.bubble(300 + b.rng.randf() * 300, 0.06, 0.08 + k * 0.06), 2)
	# --- 연구원 ---
	_add("alert", 0.32, func(b: Buf, _v: int):
		# "!?" 두 음 위로 + 짧은 쿵
		b.tone(70, 0.1, "sine", 0.2, -20)
		b.tone(740, 0.08, "square", 0.05)
		b.tone(1110, 0.16, "square", 0.05, 120, 0.08))
	_add("lost", 0.5, func(b: Buf, _v: int):
		var fs := [784, 659, 523, 392]
		for i in fs.size():
			b.tone(fs[i], 0.1, "triangle", 0.07, 0, i * 0.06)
		b.noise(0.15, 0.05, 3000, 0.25))
	_add("caught", 0.8, func(b: Buf, _v: int):
		# 쾅 + 내려가는 불협화음
		b.tone(60, 0.35, "sine", 0.35, -25)
		b.noise(0.2, 0.25, 900, 0.0, 200)
		b.tone(466, 0.55, "sawtooth", 0.06, -180, 0.05)
		b.tone(440, 0.55, "sawtooth", 0.06, -170, 0.05)
		b.tone(220, 0.6, "square", 0.04, -90, 0.08))
	_add("dried", 0.8, func(b: Buf, _v: int):
		# 말라 버림: 쉬이익 꺼지는 소리
		b.noise(0.6, 0.16, 4000, 0.0, 300, 0.05)
		b.tone(600, 0.6, "triangle", 0.07, -480)
		b.tone(50, 0.25, "sine", 0.25, -15, 0.3))
	# --- 물건 ---
	_add("bump", 0.12, func(b: Buf, _v: int):
		b.tone(95, 0.08, "sine", 0.2, -25)
		b.noise(0.03, 0.08, 700))
	_add("push", 0.36, func(b: Buf, v: int):
		# 카트: 바퀴 구르는 우르릉 + 끝에 철컥
		b.noise(0.28, 0.22, 260, 0.0, 180, 0.04)
		b.tone(75 + v * 6, 0.25, "triangle", 0.12, -10)
		b.tone(1400, 0.03, "square", 0.025, -200, 0.24)
		b.noise(0.03, 0.12, 3500, 0.24), 3)
	# --- 보스 ---
	_add("slam", 0.75, func(b: Buf, _v: int):
		# 묵직하게: 낮은 쿵 + 땅 울림 + 쇳소리 링
		b.tone(140, 0.5, "sine", 0.5, -100)
		b.tone(55, 0.6, "sine", 0.35, -15, 0.01)
		b.noise(0.22, 0.35, 1400, 0.0, 150)
		b.tone(830, 0.4, "triangle", 0.035, -20, 0.02)
		b.tone(1245, 0.3, "sine", 0.025, -30, 0.02), 2)
	_add("claw_hit", 0.8, func(b: Buf, _v: int):
		b.tone(90, 0.4, "sine", 0.4, -40)
		b.buzz(0.4, 0.2, 0.0)
		b.tone(1760, 0.25, "square", 0.03, -1200, 0.02)
		b.noise(0.12, 0.25, 6000))
	_add("shatter", 0.6, func(b: Buf, _v: int):
		# 유리 깨짐: 높은 잡음 + 여기저기 쨍 + 물 쏟아짐
		b.noise(0.08, 0.3, 7000)
		for k in 7:
			b.tone(2000 + b.rng.randf() * 2500, 0.12 + b.rng.randf() * 0.1, "sine", 0.04, 0, b.rng.randf() * 0.12)
		b.noise(0.4, 0.2, 1800, 0.08, 400), 2)
	_add("zap", 0.55, func(b: Buf, _v: int):
		b.buzz(0.45, 0.22)
		b.noise(0.05, 0.2, 8000)
		b.tone(2400, 0.08, "square", 0.03, -1500), 2)
	_add("boss_down", 1.1, func(b: Buf, _v: int):
		b.tone(300, 0.6, "sawtooth", 0.06, -240)
		b.tone(60, 0.4, "sine", 0.3, -20, 0.35)
		b.noise(0.3, 0.2, 800, 0.35, 150)
		var fs := [523, 659, 784, 1047]
		for i in fs.size():
			b.tone(fs[i], 0.25, "triangle", 0.07, 0, 0.6 + i * 0.07))
	# --- 클리어 ---
	_add("win", 1.2, func(b: Buf, _v: int):
		# 올라가는 아르페지오 → 화음 하나 길게 → 반짝
		var fs := [523, 659, 784, 1047]
		for i in fs.size():
			b.tone(fs[i], 0.14, "square", 0.035, 0, i * 0.07)
			b.tone(fs[i], 0.16, "triangle", 0.07, 0, i * 0.07)
		for f in [523, 659, 784, 1047]:
			b.tone(f, 0.7, "triangle", 0.05, 0, 0.3, 0.02)
		b.tone(130, 0.5, "sine", 0.16, 0, 0.3)
		for k in 6:
			b.tone(2093 + b.rng.randf() * 1500, 0.08, "sine", 0.025, 0, 0.35 + k * 0.08))
	_add("star", 0.45, func(b: Buf, v: int):
		# 별이 쾅 찍힘: 낮은 쿵 + 별마다 높아지는 종소리
		b.tone(90, 0.14, "sine", 0.3, -40)
		b.noise(0.05, 0.15, 1200)
		var f: float = [784, 988, 1175][v]
		b.tone(f, 0.35, "triangle", 0.1, 0, 0.02)
		b.tone(f * 2, 0.25, "sine", 0.05, 0, 0.03)
		b.tone(f * 3, 0.15, "sine", 0.02, 0, 0.03), 3)
	_add("tick", 0.06, func(b: Buf, v: int):
		# 이동 수 세기: 셀수록 높아지는 째깍
		b.tone(880 + v * 70, 0.03, "square", 0.025, 0)
		b.tone(1760 + v * 140, 0.02, "sine", 0.02, 0), 8)
	_add("perfect", 1.4, func(b: Buf, _v: int):
		# 별 3개: 팡! 하고 위로 치솟는 화음 + 반짝이 소나기
		b.noise(0.12, 0.25, 3000)
		var fs := [784, 988, 1175, 1568]
		for i in fs.size():
			b.tone(fs[i], 0.5, "triangle", 0.07, 0, i * 0.05)
			b.tone(fs[i] * 2, 0.3, "sine", 0.025, 0, i * 0.05)
		for f in [1047, 1319, 1568, 2093]:
			b.tone(f, 0.8, "triangle", 0.04, 0, 0.3, 0.02)
		b.tone(196, 0.6, "sine", 0.14, 0, 0.25)
		for k in 10:
			b.tone(2600 + b.rng.randf() * 1800, 0.06, "sine", 0.02, 0, 0.35 + k * 0.06))
	_add("paint", 0.08, func(b: Buf, v: int):
		b.bubble(500 + v * 90, 0.05, 0.0, 0.05), 4)
