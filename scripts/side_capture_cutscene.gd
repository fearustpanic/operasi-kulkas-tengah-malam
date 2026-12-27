extends Node2D

signal cutscene_finished

const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

var rina_x: float = 140.0
var merchant_x: float = 720.0
var scene_center_x: float = 520.0
var ground_y_ref: float = 598.0

var cat_node: Node2D
var rina_run: Array[Texture2D] = []
var merchant_run: Array[Texture2D] = []
var exchange_frames: Array[Texture2D] = []

# 0 = Donat pusing di tanah, Kak Rina & Pak Pedagang berlari mendekat (BELUM pegang ikan!)
# 1 = Frame 0: Kak Rina menggendong Donat (gigit Salmon), Pak Pedagang tangan kosong menunjuk marah
# 2 = Frame 1: Adegan Pertukaran 1 ? Pak Pedagang menarik Ikan Salmon langsung dari mulut Donat!
# 3 = Frame 2: Adegan Pertukaran 2 ? Pak Pedagang pegang Salmon & tawarkan Ikan Asin biru
# 4 = Frame 3: Adegan Pertukaran 3 ? Pak Pedagang memasukkan Ikan Asin biru langsung ke mulut Donat!
# 5 = Frame 4: Kak Rina memasukkan Donat (gigit Ikan Asin) ke kandang, Pak Pedagang senang
# 6 = Frame 5: Donat terkunci di dalam kandang menggigit Ikan Asin, Kak Rina lega!
# 7 = Selesai
var stage: int = 0
var hold_t: float = 0.0
var anim_t: float = 0.0

var bubble_panel: Panel
var bubble_lbl: Label
var bubble_full_text: String = ""
var bubble_chars: float = 0.0
var bubble_voiced_idx: int = -1
var bubble_speaker: String = "donat"

func _ready() -> void:
    z_index = 12
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    rina_run = SheetLoader.load_anim_sheet("rina_run_anim", 3, 2)
    merchant_run = SheetLoader.load_anim_sheet("pedagang_run_anim", 3, 2)
    exchange_frames = SheetLoader.load_exchange_cutscene_skin(GameState.cat_skin_index)

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    ground_y_ref = ground_y
    cat_node = target_cat
    cat_node.visible = true
    cat_node.call("set_captured", true)
    cat_node.call("set_dizzy", true)
    cat_node.call("set_sulky", true)
    cat_node.z_index = 13

    scene_center_x = clampf(cat_node.position.x + 80.0, 440.0, 820.0)
    rina_x = minf(start_x, cat_node.position.x - 160.0)
    merchant_x = cat_node.position.x + 250.0

    stage = 0
    hold_t = 0.45
    _build_bubble()
    _say("Donat: Aduhh! Pusingnya...", "donat")
    SoundManager.play_hurt()
    SoundManager.play_meow()

func _build_bubble() -> void:
    bubble_panel = Panel.new()
    bubble_panel.size = Vector2(440, 48)
    bubble_panel.z_index = 18
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF8EE")
    sb.border_color = Color("#200B38")
    sb.border_width_left = 3
    sb.border_width_top = 3
    sb.border_width_right = 3
    sb.border_width_bottom = 3
    sb.corner_radius_top_left = 12
    sb.corner_radius_top_right = 12
    sb.corner_radius_bottom_left = 12
    sb.corner_radius_bottom_right = 12
    bubble_panel.add_theme_stylebox_override("panel", sb)
    add_child(bubble_panel)

    bubble_lbl = Label.new()
    bubble_lbl.size = Vector2(440, 48)
    bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    bubble_lbl.add_theme_font_size_override("font_size", 15)
    bubble_lbl.add_theme_color_override("font_color", Color("#200B38"))
    bubble_panel.add_child(bubble_lbl)

func _say(txt: String, speaker: String) -> void:
    bubble_full_text = txt
    bubble_speaker = speaker
    bubble_chars = 0.0
    bubble_voiced_idx = -1
    if bubble_lbl != null:
        bubble_lbl.text = ""

func _is_dialog_done() -> bool:
    return int(bubble_chars) >= bubble_full_text.length()

func _update_dialog_typing(delta: float) -> void:
    if bubble_lbl == null or bubble_full_text == "":
        return
    if int(bubble_chars) < bubble_full_text.length():
        bubble_chars = minf(float(bubble_full_text.length()), bubble_chars + delta * 30.0)
        var cur: int = int(bubble_chars)
        bubble_lbl.text = bubble_full_text.substr(0, cur)
        if cur > 0 and cur - bubble_voiced_idx >= 3:
            var ch: String = bubble_full_text.substr(cur - 1, 1)
            if ch != " " and ch != ":" and ch != "." and ch != "!" and ch != ",":
                SoundManager.play_char_voice(bubble_speaker)
                bubble_voiced_idx = cur

func _process(delta: float) -> void:
    anim_t += delta
    _update_dialog_typing(delta)

    var focus_x := cat_node.position.x if stage == 0 else scene_center_x
    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(focus_x - 220.0, 20.0, 820.0), ground_y_ref - 208.0)

    if stage == 0:
        cat_node.position.y = move_toward(cat_node.position.y, ground_y_ref - 28.0, 480.0 * delta)
        var r_stop := cat_node.position.x - 42.0
        var m_stop := cat_node.position.x + 115.0
        rina_x = move_toward(rina_x, r_stop, 260.0 * delta)
        merchant_x = move_toward(merchant_x, m_stop, 260.0 * delta)
        if absf(rina_x - r_stop) < 5.0 and absf(merchant_x - m_stop) < 5.0 and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 1
                hold_t = 0.70
                cat_node.visible = false
                SoundManager.play_meow()
                _say("Pak Pedagang: Hei! Ikan Salmon mahal masih di mulutnya!", "merchant")

    elif stage == 1:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 2
                hold_t = 0.85
                SoundManager.play_tick()
                _say("Kak Rina: Maaf Pak, ini saya bantu kembalikan Salmonnya!", "rina")

    elif stage == 2:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 3
                hold_t = 0.80
                SoundManager.play_coin()
                _say("Pak Pedagang: Terima kasih! Ini tukar Ikan Asin untuknya!", "merchant")

    elif stage == 3:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 4
                hold_t = 0.85
                SoundManager.play_meow()
                _say("Pak Pedagang: Nah, makan Ikan Asin ini saja ya, Gembul!", "merchant")

    elif stage == 4:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 5
                hold_t = 0.85
                SoundManager.play_cage_lock()
                _say("Kak Rina: Ayo masuk kandang dulu biar tidak nakal lagi!", "rina")

    elif stage == 5:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 6
                hold_t = 1.00
                SoundManager.play_meow()
                _say("Donat: Meoww... iya deh, makan Ikan Asin di kandang...", "donat")

    elif stage == 6:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 7
                emit_signal("cutscene_finished")

    queue_redraw()

func _draw() -> void:
    if stage == 0:
        var fi: int = int(anim_t * 11.0) % 6
        if rina_run.size() >= 6:
            _draw_sheet_char(rina_run[fi], Vector2(rina_x, ground_y_ref + 4.0), 124.0, false)
        if merchant_run.size() >= 6:
            _draw_sheet_char(merchant_run[fi], Vector2(merchant_x, ground_y_ref + 4.0), 124.0, true)
    elif stage >= 1 and stage <= 6 and exchange_frames.size() >= 6:
        var frame_idx: int = clampi(stage - 1, 0, 5)
        var tex: Texture2D = exchange_frames[frame_idx]
        _draw_sheet_char(tex, Vector2(scene_center_x, ground_y_ref + 6.0), 144.0, false)

func _draw_sheet_char(tex: Texture2D, bottom_pos: Vector2, target_h: float, flip_h: bool) -> void:
    var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
    var dw: float = target_h * aspect
    var sx: float = -1.0 if flip_h else 1.0
    draw_set_transform(bottom_pos, 0.0, Vector2(sx, 1.0))
    draw_texture_rect(tex, Rect2(Vector2(-dw * 0.5, -target_h), Vector2(dw, target_h)), false)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
