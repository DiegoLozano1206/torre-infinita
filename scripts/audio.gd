extends Node
## audio.gd — efectos de sonido y música ambiente, 100% procedural (osciladores
## renderizados a un buffer WAV en memoria, sin archivos de audio externos).
## Puerto de web-legacy/js/features/audio.js (Web Audio API) a Godot.
##
## Autoload: se usa como `Audio.play_click()`, etc. Las preferencias
## (sfx_enabled/music_enabled/audio_volume) viven en Game.state para que se
## guarden con la partida — Audio no duplica ese estado, lo lee de ahí.
##
## No hace falta tocar esto para agregar un sonido nuevo en otro archivo:
## las funciones públicas de abajo son el equivalente a window.AudioFeature
## de la versión web.

const MIX_RATE: int = 44100
const POOL_SIZE: int = 14

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _music_timer: Timer
var _chord_idx: int = 0

const CHORDS: Array[Array] = [
	[196.0, 246.94, 293.66, 392.0],   # G
	[164.81, 246.94, 293.66, 329.63], # Em7
	[130.81, 196.0, 246.94, 329.63],  # Cmaj7
	[146.83, 220.0, 293.66, 369.99],  # D
]


func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_music_timer = Timer.new()
	_music_timer.wait_time = 5.4
	_music_timer.timeout.connect(_play_chord)
	add_child(_music_timer)

	if Game.state.get("music_enabled", false):
		start_music()


## ---------- Síntesis (reemplaza a los osciladores de Web Audio) ----------

## Renderiza un tono a un AudioStreamWAV: barrido de frecuencia opcional
## (freq -> to_freq, exponencial como en la versión web), ataque lineal +
## caída exponencial, onda sine/triangle/sawtooth.
func _render_tone(freq: float, dur: float, wave: String, to_freq: float, peak: float, attack: float) -> AudioStreamWAV:
	var n: int = max(1, int(dur * MIX_RATE))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)

	var phase: float = 0.0
	var ratio: float = (to_freq / freq) if to_freq > 0.0 else 1.0
	var decay_k: float = log(1000.0) / max(0.001, dur - attack)

	for i in n:
		var t: float = float(i) / MIX_RATE
		var f_now: float = freq * pow(ratio, t / dur) if to_freq > 0.0 else freq
		phase += TAU * f_now / MIX_RATE

		var wave_v: float
		match wave:
			"sine":
				wave_v = sin(phase)
			"sawtooth":
				var frac: float = fposmod(phase, TAU) / TAU
				wave_v = 2.0 * frac - 1.0
			_: # "triangle"
				wave_v = asin(sin(phase)) * (2.0 / PI)

		var amp: float
		if t < attack:
			amp = peak * (t / attack)
		else:
			amp = peak * exp(-decay_k * (t - attack))

		var sample: float = clamp(wave_v * amp, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


func _next_free_player() -> AudioStreamPlayer:
	# Round-robin simple: a este volumen de SFX (unas pocas notas en paralelo)
	# alcanza y sobra, no hace falta buscar uno libre de verdad.
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	return p


## opts: dur, type ("sine"/"triangle"/"sawtooth"), to_freq, gain, attack, delay.
## `delay` se hace con un await interno — llamar sin await (fire-and-forget)
## para poder lanzar varias notas superpuestas, igual que la versión web.
func _tone(freq: float, opts: Dictionary = {}) -> void:
	if not Game.state.get("sfx_enabled", true):
		return
	var delay: float = opts.get("delay", 0.0)
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout

	var stream := _render_tone(
		freq, opts.get("dur", 0.1), opts.get("type", "triangle"),
		opts.get("to_freq", -1.0), opts.get("gain", 0.22), opts.get("attack", 0.008)
	)
	var player := _next_free_player()
	player.stream = stream
	var vol: float = clamp(Game.state.get("audio_volume", 0.35), 0.0, 1.0)
	player.volume_db = linear_to_db(max(0.0001, vol))
	player.play()


## ---------- Efectos (mismo repertorio que window.AudioFeature en la web) ----------

func play_click() -> void:
	var jitter: float = 0.92 + randf() * 0.18
	_tone(190.0 * jitter, {"to_freq": 95.0 * jitter, "dur": 0.065, "type": "triangle", "gain": 0.18})


## Golpe que no conecta porque el edificio pide más herramienta de la que
## tenés (ver BUILDING_BANDS.tool_tier en main.gd) — un "clonc" sordo, bien
## distinto del golpe que sí funciona, para que quede claro que no es un
## tema de suerte sino de equipo.
func play_denied() -> void:
	_tone(110.0, {"to_freq": 60.0, "dur": 0.1, "type": "sawtooth", "gain": 0.12})


func play_buy() -> void:
	_tone(523.25, {"dur": 0.09, "type": "sine", "gain": 0.18})
	_tone(659.25, {"dur": 0.12, "delay": 0.045, "type": "sine", "gain": 0.16})


func play_floor() -> void:
	var notes: Array = [392.0, 493.88, 587.33, 783.99]
	for i in notes.size():
		_tone(notes[i], {"dur": 0.16, "delay": i * 0.04, "type": "triangle", "gain": 0.15})


func play_achievement() -> void:
	var notes: Array = [523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		_tone(notes[i], {"dur": 0.26, "delay": i * 0.075, "type": "sine", "gain": 0.18})


func play_prestige() -> void:
	_tone(140.0, {"to_freq": 48.0, "dur": 0.55, "type": "sawtooth", "gain": 0.18})
	var notes: Array = [220.0, 330.0, 440.0, 660.0]
	for i in notes.size():
		_tone(notes[i], {"dur": 0.45, "delay": 0.12 + i * 0.08, "type": "sine", "gain": 0.14})


## Más grande que play_prestige(): fundar un distrito es una capa de
## prestigio por encima (ver Game.do_found_city()).
func play_city() -> void:
	play_prestige()
	var notes: Array = [523.25, 659.25, 783.99, 1046.5, 1318.51]
	for i in notes.size():
		_tone(notes[i], {"dur": 0.4, "delay": 0.28 + i * 0.08, "type": "triangle", "gain": 0.16})


## Nuevo (no existía en la web): "cha-ching" al depositar en la máquina —
## es el momento en el que el escombro cargado recién se vuelve dinero de
## verdad (ver Game.add_bricks() en _update_machine_deposit, main.gd).
func play_deposit() -> void:
	_tone(1046.5, {"dur": 0.08, "type": "sine", "gain": 0.2})
	_tone(1567.98, {"dur": 0.16, "delay": 0.05, "type": "sine", "gain": 0.18})


## ---------- Música ambiente (acordes pentatónicos suaves, opcional) ----------

func _play_chord() -> void:
	if not Game.state.get("music_enabled", false):
		return
	var notes: Array = CHORDS[_chord_idx % CHORDS.size()]
	_chord_idx += 1
	for freq in notes:
		_tone(freq, {"dur": 6.2, "type": "sine", "gain": 0.07, "attack": 1.8})


func start_music() -> void:
	_play_chord()
	_music_timer.start()


func stop_music() -> void:
	_music_timer.stop()


## ---------- Preferencias (persisten en Game.state, ver default_state()) ----------

func set_sfx(v: bool) -> void:
	Game.state.sfx_enabled = v
	if v:
		play_buy()


func set_music(v: bool) -> void:
	Game.state.music_enabled = v
	if v:
		start_music()
	else:
		stop_music()


func set_volume(v: float) -> void:
	Game.state.audio_volume = clamp(v, 0.0, 1.0)
