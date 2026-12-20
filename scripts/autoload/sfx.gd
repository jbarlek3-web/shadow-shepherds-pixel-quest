extends Node
## Autoload "Sfx": every sound is synthesized at startup (no audio files).
## SFX are baked once into AudioStreamWAVs and played through a fixed pool of
## players (round-robin, no runtime allocation). Music loops are rendered on a
## worker thread so level loads never stall.

const RATE := 22050
const POOL_SIZE := 12

enum W { SQ, SQ25, TRI, SAW, SINE, NOISE }

var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_cache := {}
var _music_mutex := Mutex.new()
var _pending_theme := ""
var _current_theme := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -15.0
	add_child(_music)
	_build_sounds()
	if "--bake-music" in OS.get_cmdline_user_args():
		_bake_music.call_deferred()
	elif not _load_baked_music():
		WorkerThreadPool.add_task(_render_all_music, false, "music synth")
	set_process(false)


func play(sound: String, pitch := 1.0, vol_db := 0.0) -> void:
	var s: AudioStreamWAV = _sounds.get(sound)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = -6.0 + vol_db
	p.play()


func play_music(theme: String) -> void:
	if not Game.music_on:
		stop_music()
		return
	if theme == _current_theme and _music.playing:
		return
	_music_mutex.lock()
	var stream: AudioStreamWAV = _music_cache.get(theme)
	_music_mutex.unlock()
	if stream == null:
		_pending_theme = theme
		set_process(true)   # poll until the worker finishes, then stop polling
		return
	_current_theme = theme
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	_music.stop()
	_current_theme = ""
	_pending_theme = ""
	set_process(false)


func _process(_delta: float) -> void:
	if _pending_theme == "":
		set_process(false)
		return
	_music_mutex.lock()
	var done := _music_cache.has(_pending_theme)
	_music_mutex.unlock()
	if done:
		var t := _pending_theme
		_pending_theme = ""
		set_process(false)
		play_music(t)


# ------------------------------------------------------------------ synthesis
func _note(buf: PackedFloat32Array, start: int, f0: float, f1: float, dur: float, wave: int, vol: float, decay := 1.6) -> int:
	var cnt := int(dur * RATE)
	var phase := 0.0
	var held := 0.0
	var attack := 0.004 * RATE
	var size := buf.size()
	for k in cnt:
		var idx := start + k
		if idx >= size:
			break
		var t := float(k) / cnt
		phase += lerpf(f0, f1, t) / RATE
		if phase >= 1.0:
			phase -= floorf(phase)
			held = randf() * 2.0 - 1.0
		var s := 0.0
		match wave:
			W.SQ:
				s = 1.0 if phase < 0.5 else -1.0
			W.SQ25:
				s = 1.0 if phase < 0.25 else -1.0
			W.TRI:
				s = 4.0 * absf(phase - 0.5) - 1.0
			W.SAW:
				s = 2.0 * phase - 1.0
			W.SINE:
				s = sin(phase * TAU)
			W.NOISE:
				s = held
		var env := minf(1.0, k / attack) * pow(1.0 - t, decay)
		buf[idx] += s * env * vol
	return start + cnt


## parts: Array of [f0, f1, dur, wave, vol] played in sequence; a part whose
## first element is the string "+" is layered on top of the previous one instead.
func _sfx(parts: Array) -> AudioStreamWAV:
	var total := 0.0
	for p in parts:
		if typeof(p[0]) != TYPE_STRING:
			total += p[2]
	var buf := PackedFloat32Array()
	buf.resize(int(total * RATE) + 64)
	var cursor := 0
	var last_start := 0
	for p in parts:
		if typeof(p[0]) == TYPE_STRING:
			_note(buf, last_start, p[1], p[2], p[3], p[4], p[5])
		else:
			last_start = cursor
			cursor = _note(buf, cursor, p[0], p[1], p[2], p[3], p[4])
	return _to_wav(buf, false)


func _to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


func _build_sounds() -> void:
	_sounds["jump"] = _sfx([[280, 720, 0.13, W.SQ25, 0.28]])
	_sounds["double"] = _sfx([[520, 1100, 0.11, W.SQ25, 0.25], ["+", 2400, 900, 0.11, W.NOISE, 0.08]])
	_sounds["bone"] = _sfx([[1046, 1046, 0.06, W.SQ, 0.22], [1568, 1568, 0.2, W.SQ, 0.22]])
	_sounds["stomp"] = _sfx([[420, 110, 0.13, W.SQ, 0.35], ["+", 900, 200, 0.1, W.NOISE, 0.25]])
	_sounds["hurt"] = _sfx([[700, 140, 0.32, W.SAW, 0.3]])
	_sounds["bark"] = _sfx([[1500, 300, 0.05, W.NOISE, 0.4], [270, 150, 0.17, W.SAW, 0.55], ["+", 600, 200, 0.17, W.NOISE, 0.2]])
	_sounds["dash"] = _sfx([[3000, 400, 0.24, W.NOISE, 0.35], ["+", 180, 700, 0.24, W.SINE, 0.25]])
	_sounds["bump"] = _sfx([[140, 70, 0.09, W.TRI, 0.6]])
	_sounds["brick"] = _sfx([[1200, 200, 0.28, W.NOISE, 0.45], ["+", 220, 60, 0.18, W.SQ, 0.25]])
	_sounds["powerup"] = _sfx([[523, 523, 0.07, W.SQ25, 0.25], [659, 659, 0.07, W.SQ25, 0.25], [784, 784, 0.07, W.SQ25, 0.25], [1046, 1046, 0.07, W.SQ25, 0.25], [1318, 1318, 0.2, W.SQ25, 0.25]])
	_sounds["oneup"] = _sfx([[660, 660, 0.08, W.SQ, 0.22], [784, 784, 0.08, W.SQ, 0.22], [1318, 1318, 0.08, W.SQ, 0.22], [1046, 1046, 0.08, W.SQ, 0.22], [1175, 1175, 0.08, W.SQ, 0.22], [1568, 1568, 0.22, W.SQ, 0.22]])
	_sounds["checkpoint"] = _sfx([[784, 784, 0.1, W.TRI, 0.5], [1046, 1046, 0.1, W.TRI, 0.5], [1568, 1568, 0.25, W.TRI, 0.5]])
	_sounds["goal"] = _sfx([[523, 523, 0.13, W.SQ, 0.25], [659, 659, 0.13, W.SQ, 0.25], [784, 784, 0.13, W.SQ, 0.25], [1046, 1046, 0.13, W.SQ, 0.25], [784, 784, 0.13, W.SQ, 0.25], [1046, 1046, 0.5, W.SQ, 0.25]])
	_sounds["swap"] = _sfx([[380, 950, 0.16, W.SINE, 0.4], ["+", 4000, 1500, 0.16, W.NOISE, 0.1]])
	_sounds["spring"] = _sfx([[180, 950, 0.28, W.SINE, 0.45], ["+", 190, 960, 0.28, W.TRI, 0.2]])
	_sounds["pound"] = _sfx([[800, 100, 0.3, W.NOISE, 0.5], ["+", 160, 40, 0.3, W.TRI, 0.7]])
	_sounds["boss_hit"] = _sfx([[320, 80, 0.45, W.SAW, 0.4], ["+", 500, 100, 0.3, W.NOISE, 0.3]])
	_sounds["die"] = _sfx([[660, 600, 0.15, W.SQ, 0.25], [500, 120, 0.7, W.SQ, 0.25]])
	_sounds["select"] = _sfx([[880, 880, 0.05, W.SQ25, 0.2]])
	_sounds["tag"] = _sfx([[1318, 1318, 0.08, W.TRI, 0.45], [1568, 1568, 0.08, W.TRI, 0.45], [2093, 2093, 0.3, W.TRI, 0.45]])
	_sounds["crumble"] = _sfx([[500, 80, 0.3, W.NOISE, 0.35]])
	_sounds["throw"] = _sfx([[2500, 800, 0.12, W.NOISE, 0.2], ["+", 600, 380, 0.12, W.SINE, 0.25]])
	_sounds["alert"] = _sfx([[1200, 1600, 0.08, W.SQ25, 0.2]])
	_sounds["pause"] = _sfx([[988, 988, 0.06, W.SQ, 0.2], [740, 740, 0.12, W.SQ, 0.2]])


# --------------------------------------------------------------------- music
const NOTE_NAMES := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

static func _midi_hz(m: int) -> float:
	return 440.0 * pow(2.0, (m - 69) / 12.0)


func _theme_table() -> Dictionary:
	# theme -> [bpm, root midi, progression of chord degrees (semitone offsets + quality), lead wave]
	return {
		"meadow": [138, 60, [[0, "M"], [7, "M"], [9, "m"], [5, "M"]], W.SQ25],
		"rooftops": [124, 57, [[0, "m"], [8, "M"], [3, "M"], [10, "M"]], W.SQ25],
		"park": [104, 62, [[0, "m"], [5, "m"], [10, "M"], [7, "M"]], W.TRI],
		"depot": [150, 52, [[0, "m"], [0, "m"], [8, "M"], [10, "M"]], W.SQ],
		"kitchen": [132, 64, [[0, "M"], [5, "M"], [7, "M"], [0, "M"]], W.SQ25],
		"laundry": [118, 59, [[0, "M"], [9, "m"], [5, "M"], [7, "M"]], W.TRI],
		"sewer": [112, 50, [[0, "m"], [3, "M"], [10, "M"], [5, "m"]], W.TRI],
		"snow": [100, 62, [[0, "M"], [4, "m"], [9, "m"], [7, "M"]], W.TRI],
		"forest": [126, 55, [[0, "m"], [10, "M"], [8, "M"], [7, "m"]], W.SQ25],
		"lair": [156, 48, [[0, "m"], [1, "M"], [0, "m"], [8, "M"]], W.SQ],
	}


func _render_all_music() -> void:
	var themes := _theme_table()
	for key in themes:
		var wav := _render_song(themes[key])
		_music_mutex.lock()
		_music_cache[key] = wav
		_music_mutex.unlock()


func _render_song(cfg: Array) -> AudioStreamWAV:
	var bpm: float = cfg[0]
	var root: int = cfg[1]
	var prog: Array = cfg[2]
	var lead_wave: int = cfg[3]
	var beat := 60.0 / bpm
	var bars := 8
	var total_beats := bars * 4
	var buf := PackedFloat32Array()
	buf.resize(int(total_beats * beat * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = root * 31 + int(bpm)
	# A fixed melodic contour per song so the loop feels composed, not random.
	var contour: Array[int] = []
	for i in 8:
		contour.append(rng.randi_range(0, 3))
	for bar in bars:
		var chord: Array = prog[bar % prog.size()]
		var base: int = root + int(chord[0])
		var third := 4 if chord[1] == "M" else 3
		var tones := [base, base + third, base + 7, base + 12]
		var bar_start := bar * 4 * beat
		# bass: root on 1 & 3, fifth on 2 & 4
		for b in 4:
			var m: int = base - 24 + (7 if b % 2 == 1 else 0)
			_note(buf, int((bar_start + b * beat) * RATE), _midi_hz(m), _midi_hz(m), beat * 0.9, W.TRI, 0.32, 0.8)
		# arpeggio 8ths
		for e in 8:
			var m2: int = tones[(e + contour[e]) % 4] + 12
			_note(buf, int((bar_start + e * beat * 0.5) * RATE), _midi_hz(m2), _midi_hz(m2), beat * 0.45, lead_wave, 0.09, 2.2)
		# hi-hat on offbeats
		for h in 4:
			_note(buf, int((bar_start + (h + 0.5) * beat) * RATE), 7000, 5000, 0.04, W.NOISE, 0.05, 3.0)
		# melody every other bar for variety
		if bar % 2 == 1:
			for n in 4:
				var m3: int = tones[contour[(n + bar) % 8]] + 12
				_note(buf, int((bar_start + n * beat) * RATE), _midi_hz(m3), _midi_hz(m3), beat * 0.8, W.SQ, 0.07, 1.2)
	return _to_wav(buf, true)


# ------------------------------------------------------------- baked music
## Songs are pre-rendered to assets/music/*.wav (run once with `-- --bake-music`)
## so web builds without threads, and slow phones, never synthesize at runtime.
## The wav files are imported compressed (QOA); loop points are set here.
const MUSIC_DIR := "res://assets/music/"


func _load_baked_music() -> bool:
	var table := _theme_table()
	var loaded := {}
	for key in table:
		var path: String = MUSIC_DIR + key + ".wav"
		if not ResourceLoader.exists(path):
			return false
		var w := load(path) as AudioStreamWAV
		if w == null:
			return false
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		loaded[key] = w
	_music_mutex.lock()
	_music_cache = loaded
	_music_mutex.unlock()
	return true


func _bake_music() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MUSIC_DIR))
	var table := _theme_table()
	for key in table:
		var w := _render_song(table[key])
		w.loop_mode = AudioStreamWAV.LOOP_DISABLED
		var err := w.save_to_wav(ProjectSettings.globalize_path(MUSIC_DIR + key + ".wav"))
		print("baked ", key, " -> ", error_string(err))
	get_tree().quit()
