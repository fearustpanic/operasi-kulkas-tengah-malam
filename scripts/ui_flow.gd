extends CanvasLayer

signal mission_ready

enum State { LOADING, TITLE, SETTINGS, STORY, HIDDEN }

var state: int = State.LOADING
var anim_t: float = 0.0
var load_progress: float = 0.0

var story_lines: Array = []
var story_idx: int = 0
var char_progress: float = 0.0
var current_mood: String = "hungry"

var art_node: Node2D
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

    for i in range(36):
        stars.append(Vector3(randf_range(30.0, 1250.0), randf_range(25.0, 420.0), randf_range(0.0, TAU)))

    art_node = Node2D.new()
    art_node.draw.connect(_on_art_draw)
    add_child(art_node)

    _build_title_ui()
    _build_settings_ui()
    _build_story_ui()
    _build_toast_ui()

    if not GameState.loading_done:
        _enter_state(State.LOADING)
    elif GameState.skip_title_once:
        GameState.skip_title_once = false
        _start_level_story()
    else:
        _enter_state(State.TITLE)

func _make_style(bg: Color, border: Color, radius: int = 24, border_w: int = 3) -> StyleBoxFlat:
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
    sb.shadow_color = Color(0.05, 0.04, 0.12, 0.35)
    sb.shadow_size = 8
    sb.shadow_offset = Vector2(0, 4)
    return sb

func _style_button(btn: Button, bg: Color, hover: Color, border: Color, font_col: Color, font_sz: int) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, border, 30, 4))
    btn.add_theme_stylebox_override("hover", _make_style(hover, border, 30, 4))
    btn.add_theme_stylebox_override("pressed", _make_style(border, bg, 30, 4))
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
    title_lbl.position = Vector2(240, 76)
    title_lbl.size = Vector2(800, 150)
    title_lbl.add_theme_font_size_override("font_size", 54)
    title_lbl.add_theme_color_override("font_color", Color("#FFE891"))
    title_lbl.add_theme_color_override("font_outline_color", Color("#3D2418"))
    title_lbl.add_theme_constant_override("outline_size", 10)
    title_container.add_child(title_lbl)

    var sub_lbl := Label.new()
    sub_lbl.text = "~ Petualangan Kucing Bulat di Pasar Kota ~"
    sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub_lbl.position = Vector2(340, 224)
    sub_lbl.size = Vector2(600, 36)
    sub_lbl.add_theme_font_size_override("font_size", 21)
    sub_lbl.add_theme_color_override("font_color", Color("#FFD6E0"))
    title_container.add_child(sub_lbl)

    var start_btn := Button.new()
    start_btn.text = "MULAI MAIN"
    start_btn.position = Vector2(355, 520)
    start_btn.size = Vector2(270, 76)
    _style_button(start_btn, Color("#FF9F4A"), Color("#FFB36B"), Color("#FFF4E6"), Color("#3D2418"), 26)
    start_btn.pressed.connect(func():
        SoundManager.play_mount()
        _start_level_story()
    )
    title_container.add_child(start_btn)

    var set_btn := Button.new()
    set_btn.text = "SETTING WARNA"
    set_btn.position = Vector2(655, 520)
    set_btn.size = Vector2(270, 76)
    _style_button(set_btn, Color("#A5D8FF"), Color("#D0EBFF"), Color("#FFF4E6"), Color("#2B1B12"), 24)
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
    card.position = Vector2(240, 100)
    card.size = Vector2(800, 530)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 36, 5))
    settings_container.add_child(card)

    var hdr := Label.new()
    hdr.text = "SETTING WARNA KUCING DONAT"
    hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hdr.position = Vector2(50, 26)
    hdr.size = Vector2(700, 44)
    hdr.add_theme_font_size_override("font_size", 30)
    hdr.add_theme_color_override("font_color", Color("#3D2418"))
    card.add_child(hdr)

    skin_name_lbl = Label.new()
    skin_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    skin_name_lbl.position = Vector2(150, 265)
    skin_name_lbl.size = Vector2(500, 36)
    skin_name_lbl.add_theme_font_size_override("font_size", 24)
    skin_name_lbl.add_theme_color_override("font_color", Color("#D96B27"))
    card.add_child(skin_name_lbl)

    # 6 tombol pilihan warna bulat-bulat (2 baris x 3 kolom)
    skin_buttons.clear()
    for i in range(GameState.cat_skins.size()):
        var sk: Dictionary = GameState.cat_skins[i]
        var col_i: int = i % 3
        var row_i: int = i / 3
        var btn := Button.new()
        btn.text = str(sk["name"])
        btn.position = Vector2(70 + col_i * 228, 315 + row_i * 64)
        btn.size = Vector2(206, 52)
        var base_c: Color = sk["base"]
        var spot_c: Color = sk["spot"]
        _style_button(btn, base_c, base_c.lightened(0.12), spot_c, Color("#2B1B12"), 17)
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
    done_btn.position = Vector2(250, 452)
    done_btn.size = Vector2(300, 60)
    _style_button(done_btn, Color("#69DB7C"), Color("#8CE99A"), Color("#2B1B12"), Color("#2B1B12"), 21)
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
        var border_c: Color = Color("#2B1B12") if i == GameState.cat_skin_index else sk["spot"]
        var bw: int = 5 if i == GameState.cat_skin_index else 3
        skin_buttons[i].add_theme_stylebox_override("normal", _make_style(base_c, border_c, 26, bw))
    art_node.queue_redraw()

func _build_story_ui() -> void:
    story_container = Control.new()
    story_container.size = Vector2(1280, 720)
    add_child(story_container)

    var lvl_badge := Panel.new()
    lvl_badge.position = Vector2(410, 118)
    lvl_badge.size = Vector2(460, 48)
    lvl_badge.add_theme_stylebox_override("panel", _make_style(Color("#FF9F4A"), Color("#FFF4E6"), 24, 3))
    story_container.add_child(lvl_badge)

    story_level_lbl = Label.new()
    story_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story_level_lbl.size = Vector2(460, 48)
    story_level_lbl.add_theme_font_size_override("font_size", 21)
    story_level_lbl.add_theme_color_override("font_color", Color("#3D2418"))
    lvl_badge.add_child(story_level_lbl)

    var card := Panel.new()
    card.position = Vector2(190, 430)
    card.size = Vector2(900, 215)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 32, 5))
    story_container.add_child(card)

    story_speaker_lbl = Label.new()
    story_speaker_lbl.position = Vector2(40, 22)
    story_speaker_lbl.size = Vector2(400, 34)
    story_speaker_lbl.add_theme_font_size_override("font_size", 24)
    story_speaker_lbl.add_theme_color_override("font_color", Color("#D96B27"))
    card.add_child(story_speaker_lbl)

    story_text_lbl = Label.new()
    story_text_lbl.position = Vector2(40, 64)
    story_text_lbl.size = Vector2(820, 95)
    story_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
    story_text_lbl.add_theme_font_size_override("font_size", 22)
    story_text_lbl.add_theme_color_override("font_color", Color("#3D2418"))
    card.add_child(story_text_lbl)

    story_next_btn = Button.new()
    story_next_btn.text = "LANJUT >>"
    story_next_btn.position = Vector2(675, 148)
    story_next_btn.size = Vector2(195, 50)
    _style_button(story_next_btn, Color("#FFE66D"), Color("#FFF099"), Color("#D97224"), Color("#3D2418"), 19)
    story_next_btn.pressed.connect(_on_story_next)
    card.add_child(story_next_btn)

func _build_toast_ui() -> void:
    toast_panel = Panel.new()
    toast_panel.position = Vector2(220, 82)
    toast_panel.size = Vector2(840, 52)
    toast_panel.visible = false
    toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.14, 0.28, 0.92), Color("#FFE66D"), 26, 3))
    add_child(toast_panel)

    toast_label = Label.new()
    toast_label.size = Vector2(840, 52)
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
    art_node.visible = (state != State.HIDDEN)
    # Pastikan preview kucing di Settings berada di atas kartu putih
    art_node.z_index = 5 if state == State.SETTINGS else 0
    art_node.queue_redraw()

func _start_level_story() -> void:
    story_lines = GameState.get_level_story(GameState.current_level)
    story_idx = 0
    story_level_lbl.text = GameState.get_level_title(GameState.current_level)
    _load_story_line()
    _enter_state(State.STORY)

func _load_story_line() -> void:
    var entry: Dictionary = story_lines[story_idx]
    var full_line: String = str(entry["text"])
    story_speaker_lbl.text = str(entry["speaker"])
    current_mood = str(entry["mood"])
    story_text_lbl.text = ""
    char_progress = 0.0
    if story_idx == story_lines.size() - 1:
        story_next_btn.text = "MULAI MISI!"
    else:
        story_next_btn.text = "LANJUT >>"
    SoundManager.play_bgm("cute")
    SoundManager.speak_dialog(full_line, 1.18, 1.02)

func _on_story_next() -> void:
    var full_text: String = str(story_lines[story_idx]["text"])
    if int(char_progress) < full_text.length():
        char_progress = float(full_text.length())
        story_text_lbl.text = full_text
        return

    SoundManager.play_tick()
    story_idx += 1
    if story_idx < story_lines.size():
        _load_story_line()
    else:
        _enter_state(State.HIDDEN)
        SoundManager.stop_dialog()
        SoundManager.play_bgm("stealth")
        emit_signal("mission_ready")

func _process(delta: float) -> void:
    anim_t += delta

    if state == State.LOADING:
        load_progress = minf(1.0, load_progress + delta * 0.42)
        art_node.queue_redraw()
        if load_progress >= 1.0:
            GameState.loading_done = true
            _enter_state(State.TITLE)
    elif state == State.TITLE or state == State.SETTINGS:
        art_node.queue_redraw()
    elif state == State.STORY:
        var full_text: String = str(story_lines[story_idx]["text"])
        if int(char_progress) < full_text.length():
            char_progress = minf(float(full_text.length()), char_progress + delta * 44.0)
            story_text_lbl.text = full_text.substr(0, int(char_progress))
        art_node.queue_redraw()

func _on_art_draw() -> void:
    if state == State.LOADING:
        _draw_night_sky(1.0)
        _draw_loading_scene()
    elif state == State.TITLE:
        _draw_night_sky(0.95)
        _draw_title_mascot()
    elif state == State.SETTINGS:
        # Hanya gambar preview kucing bulat besar di tengah atas panel setting
        var center := Vector2(640, 268)
        art_node.draw_circle(center, 78.0, Color("#FFE8CC"))
        art_node.draw_arc(center, 78.0, 0.0, TAU, 40, Color("#FF9F4A"), 4.0)
        var bob := sin(anim_t * 4.5) * 4.0
        _draw_ball_cat_portrait(center + Vector2(0, bob), 1.45, "happy", anim_t)
    elif state == State.STORY:
        _draw_night_sky(0.84)
        _draw_story_portrait()

func _draw_night_sky(alpha: float) -> void:
    art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.12, 0.13, 0.26, alpha), true)
    art_node.draw_circle(Vector2(1090, 115), 52.0, Color(1.0, 0.93, 0.65, alpha))
    art_node.draw_circle(Vector2(1112, 102), 45.0, Color(0.12, 0.13, 0.26, alpha))
    for s in stars:
        var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
        art_node.draw_circle(Vector2(s.x, s.y), 2.5 * tw + 1.0, Color(1.0, 0.96, 0.80, tw * alpha))

func _draw_loading_scene() -> void:
    for cx in [440.0, 540.0, 640.0, 740.0, 840.0]:
        art_node.draw_circle(Vector2(cx, 448.0), 42.0, Color(0.24, 0.22, 0.40, 0.8))

    var bounce := absf(sin(anim_t * 6.5)) * 22.0
    var cat_pos := Vector2(585.0, 365.0 - bounce)
    _draw_ball_cat_portrait(cat_pos, 1.5, "happy", anim_t)

    var sway := sin(anim_t * 4.5) * 18.0
    var fish_pos := Vector2(745.0 + sway, 325.0 + cos(anim_t * 4.5) * 8.0)
    art_node.draw_line(Vector2(745.0, 180.0), fish_pos, Color("#FFF4E6"), 2.0, true)
    _draw_salmon_icon(fish_pos, 1.15)

    # Bar loading berujung bulat (capsule)
    var bar_y := 525.0
    art_node.draw_line(Vector2(420, bar_y), Vector2(860, bar_y), Color("#2A2648"), 26.0, true)
    art_node.draw_line(Vector2(424, bar_y), Vector2(424.0 + 432.0 * load_progress, bar_y), Color("#FF9F4A"), 18.0, true)

    for i in range(6):
        var px := 440.0 + float(i) * 76.0
        var lit := load_progress >= float(i) / 6.0
        var p_col := Color("#FFE891") if lit else Color(1, 1, 1, 0.18)
        art_node.draw_circle(Vector2(px, 568.0), 7.5, p_col)

func _draw_title_mascot() -> void:
    art_node.draw_set_transform(Vector2(640, 445), 0.0, Vector2(2.4, 0.65))
    art_node.draw_circle(Vector2.ZERO, 65.0, Color("#564878"))
    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var bob := sin(anim_t * 3.5) * 7.0
    _draw_ball_cat_portrait(Vector2(640, 382 + bob), 1.75, "sneaky", anim_t)
    _draw_salmon_icon(Vector2(815, 355 + sin(anim_t * 4.2) * 10.0), 1.2)
    _draw_salmon_icon(Vector2(465, 365 + cos(anim_t * 3.8) * 10.0), 1.05)

func _draw_story_portrait() -> void:
    var center := Vector2(640, 300)
    art_node.draw_circle(center, 108.0, Color("#FF9F4A"))
    art_node.draw_circle(center, 100.0, Color("#FFF3DF"))
    var bob := sin(anim_t * 4.5) * 5.0
    _draw_ball_cat_portrait(center + Vector2(0, 6 + bob), 1.55, current_mood, anim_t)

func _draw_salmon_icon(pos: Vector2, sc: float) -> void:
    art_node.draw_set_transform(pos, sin(anim_t * 3.0) * 0.15, Vector2(sc, sc))
    var body := PackedVector2Array([Vector2(-22, -10), Vector2(18, -12), Vector2(24, 0), Vector2(18, 12), Vector2(-22, 10)])
    art_node.draw_colored_polygon(body, Color("#FF7F6B"))
    art_node.draw_line(Vector2(-10, -9), Vector2(-10, 9), Color("#FFF0E6"), 3.0)
    art_node.draw_line(Vector2(2, -10), Vector2(2, 10), Color("#FFF0E6"), 3.0)
    art_node.draw_line(Vector2(14, -9), Vector2(14, 9), Color("#FFF0E6"), 3.0)
    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_ball_cat_portrait(pos: Vector2, sc: float, mood: String, t: float) -> void:
    # Kucing super bulat bertutul ala referensi dengan warna dari GameState!
    var pal: Dictionary = GameState.get_cat_palette()
    var base_c: Color = pal["base"]
    var spot_c: Color = pal["spot"]
    var stripe_c: Color = pal["stripe"]
    var belly_c: Color = pal["belly"]
    var cheek_c: Color = pal["cheek"]
    var nose_c: Color = pal["nose"]
    var outline := Color("#24150E")

    art_node.draw_set_transform(pos, 0.0, Vector2(sc, sc))

    # Badan bola bulat sempurna
    art_node.draw_circle(Vector2.ZERO, 40.0, outline)
    art_node.draw_circle(Vector2.ZERO, 36.8, base_c)

    # Tutul-tutul bulat manis di sisi kiri & punggung (referensi kucing bola!)
    for sp in [
        Vector3(-24, -12, 6.2), Vector3(-26, 4, 7.0), Vector3(-16, 18, 6.5),
        Vector3(-12, -24, 5.5), Vector3(-6, -12, 4.8), Vector3(-18, -2, 4.5)
    ]:
        art_node.draw_circle(Vector2(sp.x, sp.y), sp.z, spot_c)

    # Ekor melingkar bulat memeluk bagian bawah
    art_node.draw_arc(Vector2(0, 2), 31.0, 0.25, 2.3, 18, outline, 11.0)
    art_node.draw_arc(Vector2(0, 2), 31.0, 0.25, 2.3, 18, stripe_c, 7.5)
    art_node.draw_circle(Vector2(24, 18), 5.0, spot_c)
    art_node.draw_circle(Vector2(10, 29), 4.5, spot_c)

    # Wajah krem bundar menyatu di sisi kanan-depan
    art_node.draw_circle(Vector2(11, -3), 22.0, belly_c)
    art_node.draw_circle(Vector2(4, 10), 14.0, belly_c)

    # Telinga kecil bulat lucu
    var ear_w := sin(t * 4.5) * 1.5
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(6, -24), Vector2(16, -42 + ear_w), Vector2(24, -22)]), outline)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(8, -24), Vector2(16, -38 + ear_w), Vector2(22, -22)]), base_c)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(11, -24), Vector2(16, -33 + ear_w), Vector2(19, -24)]), belly_c)

    art_node.draw_colored_polygon(PackedVector2Array([Vector2(25, -14), Vector2(39, -18 - ear_w), Vector2(32, -3)]), outline)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(26, -13), Vector2(36, -16 - ear_w), Vector2(31, -5)]), base_c)

    # Belang tipis di dahi kanan
    art_node.draw_line(Vector2(18, -22), Vector2(24, -16), spot_c, 2.8, true)
    art_node.draw_line(Vector2(23, -18), Vector2(28, -12), spot_c, 2.5, true)

    # Pipi peach merona bulat
    art_node.draw_circle(Vector2(3, -1), 4.8, cheek_c)
    art_node.draw_circle(Vector2(22, 5), 4.8, cheek_c)

    # Mata bulat mungil berkedip / ekspresif
    var blink := fmod(t, 3.2) > 3.05
    if blink or mood == "happy":
        art_node.draw_arc(Vector2(8, -6), 3.6, PI, TAU, 8, outline, 2.4)
        art_node.draw_arc(Vector2(21, -2), 3.6, PI, TAU, 8, outline, 2.4)
    else:
        art_node.draw_circle(Vector2(8, -6), 3.4, outline)
        art_node.draw_circle(Vector2(21, -2), 3.4, outline)
        art_node.draw_circle(Vector2(9, -7), 1.1, Color.WHITE)
        art_node.draw_circle(Vector2(22, -3), 1.1, Color.WHITE)

    # Hidung mungil & kaki depan kecil meringkuk
    art_node.draw_circle(Vector2(14, -1), 2.4, nose_c)
    art_node.draw_circle(Vector2(-3, 8), 6.5, outline)
    art_node.draw_circle(Vector2(-3, 8), 4.8, belly_c)

    if mood == "hungry":
        art_node.draw_circle(Vector2(15, 6 + absf(sin(t * 4.0)) * 2.5), 2.5, Color("#74C0FC"))

    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
