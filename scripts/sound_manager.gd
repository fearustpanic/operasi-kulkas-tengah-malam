extends Node

var bgm_player: AudioStreamPlayer
var bgm_cute: AudioStreamWAV
var bgm_stealth: AudioStreamWAV
var current_bgm_name: String = ""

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
var sfx_meow: AudioStreamWAV
var sfx_cage_lock: AudioStreamWAV
var sfx_jump: AudioStreamWAV
var sfx_coin: AudioStreamWAV
var sfx_hurt: AudioStreamWAV

# Suara dialog kartun lucu (non-robotik!)
var voice_donat: AudioStreamWAV
var voice_rina: AudioStreamWAV
var voice_merchant: AudioStreamWAV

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
    sfx_meow = _gen_meow()
    sfx_cage_lock = _gen_cage_lock()
    sfx_jump = _gen_sweep(260.0, 680.0, 0.15, 0.30, 22050)
    sfx_coin = _gen_sweep(780.0, 1320.0, 0.10, 0.24, 22050)
    sfx_hurt = _gen_sweep(240.0, 90.0, 0.26, 0.38, 22050)

    voice_donat = _gen_cartoon_syllable(590.0, 760.0, 0.075, 0.24)
    voice_rina = _gen_cartoon_syllable(440.0, 520.0, 0.080, 0.22)
    voice_merchant = _gen_cartoon_syllable(230.0, 290.0, 0.085, 0.26)

    bgm_cute = _gen_cute_story_bgm()
    bgm_stealth = _gen_cute_stealth_bgm()

    bgm_player = AudioStreamPlayer.new()
    bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
    bgm_player.volume_db = -8.0
    add_child(bgm_player)
    play_bgm("cute")

func play_char_voice(speaker: String) -> void:
    var p := AudioStreamPlayer.new()
    p.process_mode = Node.PROCESS_MODE_ALWAYS
    if speaker == "rina":
        p.stream = voice_rina
        p.pitch_scale = randf_range(0.96, 1.12)
        p.volume_db = -5.0
    elif speaker == "merchant":
        p.stream = voice_merchant
        p.pitch_scale = randf_range(0.90, 1.08)
        p.volume_db = -4.0
    else:
        p.stream = voice_donat
        p.pitch_scale = randf_range(0.95, 1.18)
        p.volume_db = -5.0
    add_child(p)
    p.finished.connect(p.queue_free)
    p.play()

func speak_dialog(_text: String, _pitch: float = 1.0, _rate: float = 1.0) -> void:
    # Dinonaktifkan agar tidak lagi memakai suara robot TTS sistem
    pass

func stop_dialog() -> void:
    pass

func play_bgm(track: String) -> void:
    if current_bgm_name == track and bgm_player.playing:
        return
    current_bgm_name = track
    bgm_player.pitch_scale = 1.0
    if track == "cute":
        bgm_player.stream = bgm_cute
        bgm_player.volume_db = -7.0
    else:
        bgm_player.stream = bgm_stealth
        bgm_player.volume_db = -8.0
    bgm_player.play()

func set_panic_mode(enabled: bool) -> void:
    bgm_player.pitch_scale = 1.16 if enabled else 1.0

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

func play_meow() -> void:
    _play_one_shot(sfx_meow, 0.0)

func play_cage_lock() -> void:
    _play_one_shot(sfx_cage_lock, 0.0)

func play_jump() -> void:
    _play_one_shot(sfx_jump, -2.0)

func play_coin() -> void:
    _play_one_shot(sfx_coin, -3.0)

func play_hurt() -> void:
    _play_one_shot(sfx_hurt, 0.0)

func play_voice_blip() -> void:
    play_char_voice("donat")

func _play_one_shot(stream: AudioStreamWAV, vol_db: float) -> void:
    var p := AudioStreamPlayer.new()
    p.process_mode = Node.PROCESS_MODE_ALWAYS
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

func _gen_cartoon_syllable(f_start: float, f_peak: float, dur: float, amp: float) -> AudioStreamWAV:
    # Gelombang vokal lembut bergaya kartun/Animal Crossing
    var rate := 22050
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := lerpf(f_start, f_peak, sin(t * PI))
        phase += TAU * freq / float(rate)
        var env := sin(t * PI) * minf(1.0, t * 14.0)
        buf[i] = (sin(phase) * 0.72 + sin(phase * 2.0) * 0.22 + sin(phase * 3.0) * 0.06) * env * amp
    return _make_wav(buf, rate)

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

func _gen_meow() -> AudioStreamWAV:
    var rate := 22050
    var dur := 0.40
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := 560.0 + sin(t * PI) * 320.0 - t * 140.0
        phase += TAU * freq / float(rate)
        var env := sin(t * PI) * minf(1.0, t * 18.0)
        buf[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.1) * env * 0.36
    return _make_wav(buf, rate)

func _gen_cage_lock() -> AudioStreamWAV:
    var rate := 22050
    var dur := 0.32
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var freq := 310.0 if t < 0.14 else 620.0
        phase += TAU * freq / float(rate)
        var local_t := t if t < 0.14 else (t - 0.14)
        var env := exp(-local_t * 24.0)
        buf[i] = (sin(phase) * 0.5 + sin(phase * 2.7) * 0.5) * env * 0.42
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
    var dur := 0.55
    var n := int(dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var phase := 0.0
    for i in range(n):
        var t := float(i) / float(n)
        var beep_on := (int(t * 6.0) % 2) == 0
        var freq := 880.0 if beep_on else 0.0
        phase += TAU * freq / float(rate)
        buf[i] = (sin(phase) * 0.26) if beep_on else 0.0
    return _make_wav(buf, rate)

func _gen_victory() -> AudioStreamWAV:
    var rate := 22050
    var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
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

func _gen_cute_story_bgm() -> AudioStreamWAV:
    var rate := 16000
    var lead: Array[float] = [
        523.25, 659.25, 783.99, 659.25,
        880.00, 783.99, 659.25, 0.0,
        587.33, 659.25, 783.99, 587.33,
        659.25, 523.25, 0.0, 0.0,
        523.25, 659.25, 783.99, 1046.5,
        880.00, 783.99, 659.25, 587.33,
        659.25, 783.99, 587.33, 493.88,
        523.25, 0.0, 392.00, 0.0
    ]
    var bass: Array[float] = [
        261.63, 0.0, 196.00, 0.0,
        220.00, 0.0, 196.00, 0.0,
        174.61, 0.0, 196.00, 0.0,
        261.63, 0.0, 196.00, 0.0,
        261.63, 0.0, 196.00, 0.0,
        220.00, 0.0, 174.61, 0.0,
        196.00, 0.0, 196.00, 0.0,
        261.63, 0.0, 196.00, 0.0
    ]
    var step_dur := 0.20
    var step_samples := int(step_dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(step_samples * lead.size())

    for idx in range(lead.size()):
        var f_lead: float = lead[idx]
        var f_bass: float = bass[idx]
        var ph_l := 0.0
        var ph_b := 0.0
        for j in range(step_samples):
            var t := float(j) / float(step_samples)
            var sample := 0.0
            if f_lead > 0.0:
                ph_l += TAU * f_lead / float(rate)
                var env_l := exp(-t * 5.2) * minf(1.0, t * 50.0)
                sample += (sin(ph_l) * 0.72 + sin(ph_l * 2.0) * 0.2 + sin(ph_l * 3.0) * 0.08) * env_l * 0.26
            if f_bass > 0.0:
                ph_b += TAU * f_bass / float(rate)
                var env_b := exp(-t * 4.5) * minf(1.0, t * 35.0)
                sample += sin(ph_b) * env_b * 0.16
            buf[idx * step_samples + j] = sample
    return _make_wav(buf, rate, true)

func _gen_cute_stealth_bgm() -> AudioStreamWAV:
    var rate := 16000
    var bass: Array[float] = [
        196.00, 0.0, 220.00, 246.94,
        261.63, 0.0, 246.94, 220.00,
        196.00, 0.0, 164.81, 196.00,
        220.00, 0.0, 146.83, 0.0
    ]
    var plink: Array[float] = [
        523.25, 0.0, 0.0, 659.25,
        0.0, 783.99, 0.0, 659.25,
        587.33, 0.0, 523.25, 0.0,
        493.88, 0.0, 587.33, 0.0
    ]
    var step_dur := 0.22
    var step_samples := int(step_dur * rate)
    var buf := PackedFloat32Array()
    buf.resize(step_samples * bass.size())

    for idx in range(bass.size()):
        var fb: float = bass[idx]
        var fp: float = plink[idx]
        var ph_b := 0.0
        var ph_p := 0.0
        for j in range(step_samples):
            var t := float(j) / float(step_samples)
            var s := 0.0
            if fb > 0.0:
                ph_b += TAU * fb / float(rate)
                var eb := exp(-t * 8.5) * minf(1.0, t * 40.0)
                s += (sin(ph_b) * 0.78 + sin(ph_b * 2.0) * 0.22) * eb * 0.26
            if fp > 0.0:
                ph_p += TAU * fp / float(rate)
                var ep := exp(-t * 10.0) * minf(1.0, t * 50.0)
                s += (sin(ph_p) * 0.8 + sin(ph_p * 2.0) * 0.2) * ep * 0.16
            buf[idx * step_samples + j] = s
    return _make_wav(buf, rate, true)
