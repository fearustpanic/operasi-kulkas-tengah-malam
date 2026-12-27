extends CanvasLayer

signal mission_ready

const AnimActors = preload("res://scripts/anim_actors.gd")

enum State { LOADING, TITLE, SETTINGS, STORY, HIDDEN }

var state: int = State.LOADING
var anim_t: float = 0.0
var load_progress: float = 0.0

var story_lines: Array = []
var story_idx: int = 0
var char_progress: float = 0.0
var last_voiced_idx: int = -1
var is_speaking_now: bool = false
var current_mood: String = "hungry"

var bg_art_node: Node2D
var fg_art_node: Node2D
var stars: Array[Vector3] = []

var title_container: Control
var settings_container: Control
var skin_name_lbl: Label
var skin_buttons: Array[Button] = []

var story_container: Control
var story_level_lbl: Label
var story_speaker_lbl: Label
var story_text_lbl: Label
var story_next_btn: Button

var toast_panel: Panel
var toast_label: Label
var toast_tween: Tween

func _ready() -> void:
    layer = 25
    process_mode = Node.PROCESS_MODE_ALWAYS

    for i in range(28):
        stars.append(Vector3(randf_range(30.0, 1250.0), randf_range(16.0, 180.0), randf_range(0.0, TAU)))

    bg_art_node = Node2D.new()
    bg_art_node.z_index = -1
    bg_art_node.draw.connect(_on_bg_draw)
    add_child(bg_art_node)

    _build_title_ui()
    _build_settings_ui()
    _build_story_ui()
    _build_toast_ui()

    fg_art_node = Node2D.new()
    fg_art_node.z_index = 5
    fg_art_node.draw.connect(_on_fg_draw)
    add_child(fg_art_node)

    if not GameState.loading_done:
        _enter_state(State.LOADING)
    elif GameState.skip_title_once:
        GameState.skip_title_once = false
        _start_level_story()
    else:
        _enter_state(State.TITLE)

func _make_style(bg: Color, border: Color, radius: int = 12, border_w: int = 4) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.border_width_left = border_w
    sb.border_width_top = border_w
    sb.border_width_right = border_w
    sb.border_width_bottom = border_w
    sb.corner_radius_top_left = radius
    sb.corner_radius_top_right = radius
    sb.corner_radius_bottom_left = radius
    sb.corner_radius_bottom_right = radius
    sb.shadow_color = Color(0.08, 0.04, 0.16, 0.45)
    sb.shadow_size = 4
    sb.shadow_offset = Vector2(0, 5)
    return sb

func _style_button(btn: Button, bg: Color, hover: Color, border: Color, font_col: Color, font_sz: int) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, border, 12, 4))
    btn.add_theme_stylebox_override("hover", _make_style(hover, border, 12, 4))
    btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.12), border, 12, 4))
    btn.add_theme_color_override("font_color", font_col)
    btn.add_theme_color_override("font_hover_color", font_col)
    btn.add_theme_font_size_override("font_size", font_sz)

func _build_title_ui() -> void:
    title_container = Control.new()
    title_container.size = Vector2(1280, 720)
    add_child(title_container)

    var title_lbl := Label.new()
    title_lbl.text = "OPERASI KULKAS\nTENGAH MALAM"
    title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_lbl.position = Vector2(240, 68)
    title_lbl.size = Vector2(800, 150)
    title_lbl.add_theme_font_size_override("font_size", 54)
    title_lbl.add_theme_color_override("font_color", Color("#FFE891"))
    title_lbl.add_theme_color_override("font_outline_color", Color("#24152E"))
    title_lbl.add_theme_constant_override("outline_size", 10)
    title_container.add_child(title_lbl)

    var sub_lbl := Label.new()
    sub_lbl.text = "~ Misi Curi Ikan Salmon di Pasar Kota ~"
    sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub_lbl.position = Vector2(340, 218)
    sub_lbl.size = Vector2(600, 36)
    sub_lbl.add_theme_font_size_override("font_size", 21)
    sub_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
    sub_lbl.add_theme_color_override("font_outline_color", Color("#24152E"))
    sub_lbl.add_theme_constant_override("outline_size", 5)
    title_container.add_child(sub_lbl)

    var start_btn := Button.new()
    start_btn.text = "MULAI MAIN"
    start_btn.position = Vector2(355, 528)
    start_btn.size = Vector2(270, 72)
    _style_button(start_btn, Color("#FF9408"), Color("#FFB03B"), Color("#24152E"), Color("#24152E"), 24)
    start_btn.pressed.connect(func():
        SoundManager.play_mount()
        _start_level_story()
    )
    title_container.add_child(start_btn)

    var set_btn := Button.new()
    set_btn.text = "SETTING WARNA"
    set_btn.position = Vector2(655, 528)
    set_btn.size = Vector2(270, 72)
    _style_button(set_btn, Color("#8AB4F8"), Color("#B8D4FF"), Color("#24152E"), Color("#24152E"), 22)
    set_btn.pressed.connect(func():
        SoundManager.play_tick()
        _refresh_settings_ui()
        _enter_state(State.SETTINGS)
    )
    title_container.add_child(set_btn)

func _build_settings_ui() -> void:
    settings_container = Control.new()
    settings_container.size = Vector2(1280, 720)
    add_child(settings_container)

    var card := Panel.new()
    card.position = Vector2(240, 92)
    card.size = Vector2(800, 538)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#24152E"), 16, 5))
    settings_container.add_child(card)

    var hdr := Label.new()
    hdr.text = "SETTING WARNA KUCING DONAT"
    hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hdr.position = Vector2(50, 24)
    hdr.size = Vector2(700, 44)
    hdr.add_theme_font_size_override("font_size", 28)
    hdr.add_theme_color_override("font_color", Color("#24152E"))
    card.add_child(hdr)

    skin_name_lbl = Label.new()
    skin_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    skin_name_lbl.position = Vector2(150, 266)
    skin_name_lbl.size = Vector2(500, 36)
    skin_name_lbl.add_theme_font_size_override("font_size", 22)
    skin_name_lbl.add_theme_color_override("font_color", Color("#D62246"))
    card.add_child(skin_name_lbl)

    skin_buttons.clear()
    for i in range(GameState.cat_skins.size()):
        var sk: Dictionary = GameState.cat_skins[i]
        var col_i: int = i % 3
        var row_i: int = i / 3
        var btn := Button.new()
        btn.text = str(sk["name"])
        btn.position = Vector2(70 + col_i * 228, 316 + row_i * 64)
        btn.size = Vector2(206, 50)
        var base_c: Color = sk["base"]
        var spot_c: Color = sk["spot"]
        _style_button(btn, base_c, base_c.lightened(0.12), spot_c, Color("#24152E"), 17)
        var captured_idx: int = i
        btn.pressed.connect(func():
            GameState.cat_skin_index = captured_idx
            SoundManager.play_meow()
            _refresh_settings_ui()
        )
        card.add_child(btn)
        skin_buttons.append(btn)

    var done_btn := Button.new()
    done_btn.text = "SIMPAN & KEMBALI"
    done_btn.position = Vector2(250, 456)
    done_btn.size = Vector2(300, 58)
    _style_button(done_btn, Color("#69DB7C"), Color("#8CE99A"), Color("#24152E"), Color("#24152E"), 20)
    done_btn.pressed.connect(func():
        SoundManager.play_mount()
        _enter_state(State.TITLE)
    )
    card.add_child(done_btn)

func _refresh_settings_ui() -> void:
    var pal: Dictionary = GameState.get_cat_palette()
    skin_name_lbl.text = "Pilihan Aktif: %s" % str(pal["name"])
    for i in range(skin_buttons.size()):
        var sk: Dictionary = GameState.cat_skins[i]
        var base_c: Color = sk["base"]
        var border_c: Color = Color("#24152E") if i == GameState.cat_skin_index else sk["spot"]
        var bw: int = 5 if i == GameState.cat_skin_index else 3
        skin_buttons[i].add_theme_stylebox_override("normal", _make_style(base_c, border_c, 10, bw))
    fg_art_node.queue_redraw()

func _build_story_ui() -> void:
    story_container = Control.new()
    story_container.size = Vector2(1280, 720)
    add_child(story_container)

    var lvl_badge := Panel.new()
    lvl_badge.position = Vector2(410, 112)
    lvl_badge.size = Vector2(460, 48)
    lvl_badge.add_theme_stylebox_override("panel", _make_style(Color("#FF9408"), Color("#24152E"), 12, 4))
    story_container.add_child(lvl_badge)

    story_level_lbl = Label.new()
    story_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story_level_lbl.size = Vector2(460, 48)
    story_level_lbl.add_theme_font_size_override("font_size", 21)
    story_level_lbl.add_theme_color_override("font_color", Color("#24152E"))
    lvl_badge.add_child(story_level_lbl)

    var card := Panel.new()
    card.position = Vector2(190, 430)
    card.size = Vector2(900, 215)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#24152E"), 16, 5))
    story_container.add_child(card)

    story_speaker_lbl = Label.new()
    story_speaker_lbl.position = Vector2(40, 22)
    story_speaker_lbl.size = Vector2(400, 34)
    story_speaker_lbl.add_theme_font_size_override("font_size", 24)
    story_speaker_lbl.add_theme_color_override("font_color", Color("#D62246"))
    card.add_child(story_speaker_lbl)

    story_text_lbl = Label.new()
    story_text_lbl.position = Vector2(40, 64)
    story_text_lbl.size = Vector2(820, 95)
    story_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
    story_text_lbl.add_theme_font_size_override("font_size", 22)
    story_text_lbl.add_theme_color_override("font_color", Color("#24152E"))
    card.add_child(story_text_lbl)

    story_next_btn = Button.new()
    story_next_btn.text = "LANJUT >>"
    story_next_btn.position = Vector2(675, 148)
    story_next_btn.size = Vector2(195, 48)
    _style_button(story_next_btn, Color("#FFE66D"), Color("#FFF099"), Color("#24152E"), Color("#24152E"), 19)
    story_next_btn.pressed.connect(_on_story_next)
    card.add_child(story_next_btn)

func _build_toast_ui() -> void:
    toast_panel = Panel.new()
    toast_panel.position = Vector2(210, 82)
    toast_panel.size = Vector2(860, 50)
    toast_panel.visible = false
    toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.08, 0.24, 0.92), Color("#FFE66D"), 12, 3))
    add_child(toast_panel)

    toast_label = Label.new()
    toast_label.size = Vector2(860, 50)
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_label.add_theme_font_size_override("font_size", 17)
    toast_label.add_theme_color_override("font_color", Color("#FFF8EE"))
    toast_panel.add_child(toast_label)

func show_temp_instruction(msg: String, duration: float = 3.0) -> void:
    if toast_tween != null:
        toast_tween.kill()
    toast_label.text = msg
    toast_panel.visible = true
    toast_panel.modulate = Color(1, 1, 1, 0)
    toast_tween = create_tween()
    toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.25)
    toast_tween.tween_interval(duration)
    toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.45)
    toast_tween.tween_callback(func(): toast_panel.visible = false)

func _enter_state(new_state: int) -> void:
    state = new_state
    title_container.visible = (state == State.TITLE)
    settings_container.visible = (state == State.SETTINGS)
    story_container.visible = (state == State.STORY)
    bg_art_node.visible = (state != State.HIDDEN)
    fg_art_node.visible = (state != State.HIDDEN)
    bg_art_node.queue_redraw()
    fg_art_node.queue_redraw()

func _start_level_story() -> void:
    story_lines = GameState.get_level_story(GameState.current_level)
    story_idx = 0
    story_level_lbl.text = GameState.get_level_title(GameState.current_level)
    _load_story_line()
    _enter_state(State.STORY)

func _load_story_line() -> void:
    var entry: Dictionary = story_lines[story_idx]
    story_speaker_lbl.text = str(entry["speaker"])
    current_mood = str(entry["mood"])
    story_text_lbl.text = ""
    char_progress = 0.0
    last_voiced_idx = -1
    is_speaking_now = true
    story_next_btn.text = "MULAI MISI!" if story_idx == story_lines.size() - 1 else "LANJUT >>"
    SoundManager.play_bgm("cute")
    SoundManager.play_meow()

func _on_story_next() -> void:
    var full_text: String = str(story_lines[story_idx]["text"])
    if int(char_progress) < full_text.length():
        char_progress = float(full_text.length())
        story_text_lbl.text = full_text
        is_speaking_now = false
        return

    SoundManager.play_tick()
    story_idx += 1
    if story_idx < story_lines.size():
        _load_story_line()
    else:
        _enter_state(State.HIDDEN)
        SoundManager.play_bgm("stealth")
        emit_signal("mission_ready")

func _process(delta: float) -> void:
    anim_t += delta

    if state == State.LOADING:
        load_progress = minf(1.0, load_progress + delta * 0.42)
        bg_art_node.queue_redraw()
        fg_art_node.queue_redraw()
        if load_progress >= 1.0:
            GameState.loading_done = true
            _enter_state(State.TITLE)
    elif state == State.TITLE or state == State.SETTINGS:
        bg_art_node.queue_redraw()
        fg_art_node.queue_redraw()
    elif state == State.STORY:
        var full_text: String = str(story_lines[story_idx]["text"])
        if int(char_progress) < full_text.length():
            is_speaking_now = true
            char_progress = minf(float(full_text.length()), char_progress + delta * 28.0)
            var cur_len: int = int(char_progress)
            story_text_lbl.text = full_text.substr(0, cur_len)
            if cur_len > 0 and cur_len - last_voiced_idx >= 3:
                var ch: String = full_text.substr(cur_len - 1, 1)
                if ch != " " and ch != "." and ch != ",":
                    SoundManager.play_char_voice("donat")
                    last_voiced_idx = cur_len
        else:
            is_speaking_now = false
        bg_art_node.queue_redraw()
        fg_art_node.queue_redraw()

func _on_bg_draw() -> void:
    if state == State.HIDDEN:
        return
    # Backdrop malam cozy bersih yang menutup gameplay di belakang layar menu/setting
    var top_c := Color("#132242")
    var bot_c := Color("#2B4A78")
    for i in range(10):
        var t := float(i) / 9.0
        bg_art_node.draw_rect(Rect2(Vector2(0, float(i) * 72.0), Vector2(1280, 74.0)), top_c.lerp(bot_c, t), true)
    for s in stars:
        var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
        bg_art_node.draw_circle(Vector2(s.x, s.y), 1.5 + tw * 1.4, Color(1.0, 0.96, 0.80, tw * 0.85))
    # Bulan sabit lembut di kanan atas
    bg_art_node.draw_circle(Vector2(1110, 108), 38.0, Color("#FFF3B0"))
    bg_art_node.draw_circle(Vector2(1126, 98), 32.0, top_c.lerp(bot_c, 0.16))

func _on_fg_draw() -> void:
    var pal: Dictionary = GameState.get_cat_palette()
    var is_calico := (GameState.cat_skin_index == 4)
    var blink := fmod(anim_t, 3.2) > 3.06

    if state == State.LOADING:
        # Donat BENAR-BENAR BERLARI (4 kaki mengayuh!) mengejar Ikan Salmon gantung!
        var track_y := 428.0
        fg_art_node.draw_line(Vector2(380, track_y), Vector2(900, track_y), Color("#1A2D4F"), 10.0, true)
        AnimActors.draw_donat(fg_art_node, Vector2(560, track_y - 42), Vector2(1.45, 1.45), 0.0, "run", anim_t * 14.0, pal, "none", blink, 0.45, is_calico)

        var sway := sin(anim_t * 4.5) * 14.0
        var fish_pos := Vector2(725.0 + sway, 345.0 + cos(anim_t * 4.5) * 7.0)
        fg_art_node.draw_line(Vector2(725.0, 195.0), fish_pos, Color("#FFF8EE"), 2.5, true)
        AnimActors.draw_fish(fg_art_node, fish_pos, "red", 1.35, anim_t * 4.0)

        var bar_y := 520.0
        fg_art_node.draw_rect(Rect2(Vector2(416, bar_y - 14), Vector2(448, 28)), Color("#24152E"), true)
        fg_art_node.draw_rect(Rect2(Vector2(422, bar_y - 9), Vector2(436.0 * load_progress, 18)), Color("#FF9408"), true)

    elif state == State.TITLE:
        # Bayangan pijakan & Donat bernapas santai sambil mengibas ekor + 2 ikan melambai
        fg_art_node.draw_set_transform(Vector2(640, 444), 0.0, Vector2(2.2, 0.45))
        fg_art_node.draw_circle(Vector2.ZERO, 48.0, Color(0.05, 0.08, 0.18, 0.50))
        fg_art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        AnimActors.draw_donat(fg_art_node, Vector2(630, 392), Vector2(1.75, 1.75), 0.0, "idle", anim_t * 4.0, pal, "none", blink, 0.0, is_calico)
        AnimActors.draw_fish(fg_art_node, Vector2(815, 368 + sin(anim_t * 3.8) * 7.0), "red", 1.35, anim_t * 3.5)
        AnimActors.draw_fish(fg_art_node, Vector2(455, 376 + cos(anim_t * 3.5) * 7.0), "blue", 1.35, anim_t * 3.2)

    elif state == State.SETTINGS:
        # Preview Donat BERLARI AKTIF agar pemain melihat langsung animasi warna barunya!
        var center := Vector2(640, 260)
        fg_art_node.draw_circle(center, 78.0, Color("#24152E"))
        fg_art_node.draw_circle(center, 73.0, Color("#2D6A9F"))
        AnimActors.draw_donat(fg_art_node, center + Vector2(-4, 6), Vector2(1.38, 1.38), 0.0, "run", anim_t * 11.0, pal, "none", blink, 0.0, is_calico)

    elif state == State.STORY:
        # Potret Donat dengan mulut & kepala bergerak selaras saat berbicara!
        var center := Vector2(640, 295)
        fg_art_node.draw_circle(center, 102.0, Color("#24152E"))
        fg_art_node.draw_circle(center, 95.0, Color("#2D6A9F"))
        var m_open := absf(sin(anim_t * 18.0)) * 0.9 if is_speaking_now else 0.0
        var st := "sulky" if (current_mood == "hungry" and not is_speaking_now) else "idle"
        AnimActors.draw_donat(fg_art_node, center + Vector2(-8, 10), Vector2(1.65, 1.65), 0.0, st, anim_t * 6.0, pal, "none", blink, m_open, is_calico)
