extends Node

var bgm_player: AudioStreamPlayer
var sfx_hide: AudioStreamWAV
var sfx_unhide: AudioStreamWAV
var sfx_squeak: AudioStreamWAV
var sfx_spotted: AudioStreamWAV
var sfx_tick: AudioStreamWAV
var sfx_victory: AudioStreamWAV
var sfx_step: AudioStreamWAV
var sfx_mount: AudioStreamWAV
var sfx_alarm: AudioStreamWAV
var sfx_creak: AudioStreamWAV

func _ready() -> void:
    sfx_hide = _gen_sweep(420.0, 150.0, 0.22, 0.35, 22050)
    sfx_unhide = _gen_sweep(190.0, 520.0, 0.18, 0.35, 22050)
    sfx_squeak = _gen_squeak()
    sfx_spotted = _gen_spotted()
    sfx_tick = _gen_sweep(750.0, 500.0, 0.06, 0.2, 22050)
    sfx_victory = _gen_victory()
    sfx_step = _gen_sweep(130.0, 65.0, 0.05, 0.16, 22050)
    sfx_mount = _gen_sweep(300.0, 740.0, 0.14, 0.3, 22050)
    sfx_alarm = _gen_alarm()
    sfx_creak = _gen_sweep(260.0, 115.0, 0.34, 0.36, 22050)

    bgm_player = AudioStreamPlayer.new()
    bgm_player.stream = _gen_stealth_bgm()
    bgm_player.volume_db = -8.0
    add_child(bgm_player)
    bgm_player.play()

func set_panic_mode(enabled: bool) -> void:
    bgm_player.pitch_scale = 1.28 if enabled else 1.0

func play_disguise(hiding: bool) -> void:
    _play_one_shot(sfx_hide if hiding else sfx_unhide, -2.0)

func play_squeak() -> void:
    _play_one_shot(sfx_squeak, 0.0)

func play_spotted() -> void:
    _play_one_shot(sfx_spotted, 0.0)

func play_tick() -> void:
    _play_one_shot(sfx_tick, -4.0)

func play_victory() -> void:
    _play_one_shot(sfx_victory, 0.0)

func play_step() -> void:
    _play_one_shot(sfx_step, -6.0)

func play_mount() -> void:
    _play_one_shot(sfx_mount, -2.0)

func play_creak() -> void:
    _play_one_shot(sfx_creak, -1.0)

func play_alarm() -> void:
    _play_one_shot(sfx_alarm, -1.0)

func _play_one_shot(stream: AudioStreamWAV, vol_db: float) -> void:
    var p := AudioStreamPlayer.new()
    p.stream = stream
    p.volume_db = vol_db
    add_child(p)
    p.finished.connect(p.queue_free)
    p.play()

func _make_wav(samples: PackedFloat32Array, rate: int, loop: bool = false) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = rate
    wav.stereo = false
    var data := PackedByteArray()
    data.resize(samples.size() * 2)
    for i in range(samples.size()):
        var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
        data.encode_s16(i * 2, v)
    wav.data = data
    if loop:
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_begin = 0
        wav.loop_end = samples.size()
    return wav

func _gen_sweep(f_start: float, f_end: float, dur: float, amp: float, rate: int) -> AudioStreamWAV:
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := lerpf(f_start, f_end, t)
        phase += TAU * freq / float(rate)
        var env := (1.0 - t) * minf(1.0, t * 25.0)
        buf[i] = sin(phase) * env * amp
    return _make_wav(buf, rate)

func _gen_squeak() -> AudioStreamWAV:
    var rate := 22050
    var dur := 0.26
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := 950.0 + sin(t * PI) * 950.0
        phase += TAU * freq / float(rate)
        var env := sin(t * PI)
        buf[i] = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * 0.4
    return _make_wav(buf, rate)

func _gen_spotted() -> AudioStreamWAV:
    var rate := 22050
    var dur := 0.45
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := 580.0 if t < 0.45 else 820.0
        phase += TAU * freq / float(rate)
        var raw := 1.0 if sin(phase) >= 0.0 else -1.0
        var env := 1.0 - t * 0.6
        buf[i] = raw * env * 0.25
    return _make_wav(buf, rate)

func _gen_alarm() -> AudioStreamWAV:
    var rate := 22050
    var dur := 0.65
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var beep_on := (int(t * 6.0) % 2) == 0
        var freq := 980.0 if beep_on else 0.0
        phase += TAU * freq / float(rate)
        buf[i] = (sin(phase) * 0.3) if beep_on else 0.0
    return _make_wav(buf, rate)

func _gen_victory() -> AudioStreamWAV:
    var rate := 22050
    var notes := [523.25, 659.25, 783.99, 1046.5]
    var note_dur := 0.16
    var per_note := int(note_dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(per_note * notes.size())
    for idx in range(notes.size()):
        var freq: float = notes[idx]
        var phase := 0.0
        for j in range(per_note):
            var t := float(j) / float(per_note)
            phase += TAU * freq / float(rate)
            var env := exp(-t * 3.5)
            buf[idx * per_note + j] = (sin(phase) * 0.7 + sin(phase * 2.0) * 0.3) * env * 0.35
    return _make_wav(buf, rate)

func _gen_stealth_bgm() -> AudioStreamWAV:
    var rate := 16000
    var melody := [
        130.81, 0.0, 155.56, 174.61,
        185.00, 196.00, 0.0, 155.56,
        130.81, 0.0, 116.54, 130.81,
        146.83, 0.0, 98.00, 0.0
    ]
    var step_dur := 0.25
    var step_samples := int(step_dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(step_samples * melody.size())

    for idx in range(melody.size()):
        var freq: float = melody[idx]
        if freq <= 0.0:
            continue
        var phase := 0.0
        for j in range(step_samples):
            var t := float(j) / float(step_samples)
            phase += TAU * freq / float(rate)
            var env := exp(-t * 8.0) * minf(1.0, t * 40.0)
            buf[idx * step_samples + j] = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * 0.32
    return _make_wav(buf, rate, true)


