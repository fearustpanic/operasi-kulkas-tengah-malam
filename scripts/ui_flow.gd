extends CanvasLayer

signal mission_ready

enum State { LOADING, TITLE, STORY, HIDDEN }

var state: int = State.LOADING
var anim_t: float = 0.0
var load_progress: float = 0.0

var story_lines: Array = []
var story_idx: int = 0
var char_progress: float = 0.0
var current_mood: String = "hungry"

var art_node: Node2D
var stars: Array[Vector3] = []

# Widget Title
var title_container: Control
# Widget Story
var story_container: Control
var story_level_lbl: Label
var story_speaker_lbl: Label
var story_text_lbl: Label
var story_next_btn: Button
# Widget Toast Instruksi 3 Detik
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
    _build_story_ui()
    _build_toast_ui()

    if not GameState.loading_done:
        _enter_state(State.LOADING)
    elif GameState.skip_title_once:
        GameState.skip_title_once = false
        _start_level_story()
    else:
        _enter_state(State.TITLE)

func _make_style(bg: Color, border: Color, radius: int = 20, border_w: int = 3) -> StyleBoxFlat:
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
    btn.add_theme_stylebox_override("normal", _make_style(bg, border, 26, 4))
    btn.add_theme_stylebox_override("hover", _make_style(hover, border, 26, 4))
    btn.add_theme_stylebox_override("pressed", _make_style(border, bg, 26, 4))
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
    title_lbl.position = Vector2(240, 88)
    title_lbl.size = Vector2(800, 150)
    title_lbl.add_theme_font_size_override("font_size", 54)
    title_lbl.add_theme_color_override("font_color", Color("#FFE891"))
    title_lbl.add_theme_color_override("font_outline_color", Color("#3D2418"))
    title_lbl.add_theme_constant_override("outline_size", 10)
    title_container.add_child(title_lbl)

    var sub_lbl := Label.new()
    sub_lbl.text = "~ Petualangan Kucing Gembul Mencuri Salmon ~"
    sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub_lbl.position = Vector2(340, 238)
    sub_lbl.size = Vector2(600, 36)
    sub_lbl.add_theme_font_size_override("font_size", 21)
    sub_lbl.add_theme_color_override("font_color", Color("#FFD6E0"))
    title_container.add_child(sub_lbl)

    var start_btn := Button.new()
    start_btn.text = "MULAI MAIN"
    start_btn.position = Vector2(490, 520)
    start_btn.size = Vector2(300, 78)
    _style_button(start_btn, Color("#FF9F4A"), Color("#FFB36B"), Color("#FFF4E6"), Color("#3D2418"), 28)
    start_btn.pressed.connect(func():
        SoundManager.play_mount()
        _start_level_story()
    )
    title_container.add_child(start_btn)

func _build_story_ui() -> void:
    story_container = Control.new()
    story_container.size = Vector2(1280, 720)
    add_child(story_container)

    # Badge judul level di atas kotak cerita
    var lvl_badge := Panel.new()
    lvl_badge.position = Vector2(430, 125)
    lvl_badge.size = Vector2(420, 48)
    lvl_badge.add_theme_stylebox_override("panel", _make_style(Color("#FF9F4A"), Color("#FFF4E6"), 22, 3))
    story_container.add_child(lvl_badge)

    story_level_lbl = Label.new()
    story_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story_level_lbl.size = Vector2(420, 48)
    story_level_lbl.add_theme_font_size_override("font_size", 22)
    story_level_lbl.add_theme_color_override("font_color", Color("#3D2418"))
    lvl_badge.add_child(story_level_lbl)

    # Kotak dialog buku cerita krem pastel
    var card := Panel.new()
    card.position = Vector2(190, 430)
    card.size = Vector2(900, 215)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 28, 5))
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
    toast_panel.position = Vector2(260, 24)
    toast_panel.size = Vector2(760, 56)
    toast_panel.visible = false
    toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.14, 0.28, 0.92), Color("#FFE66D"), 26, 3))
    add_child(toast_panel)

    toast_label = Label.new()
    toast_label.size = Vector2(760, 56)
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_label.add_theme_font_size_override("font_size", 18)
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
    story_container.visible = (state == State.STORY)
    art_node.visible = (state != State.HIDDEN)
    art_node.queue_redraw()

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
    if story_idx == story_lines.size() - 1:
        story_next_btn.text = "MULAI MISI!"
    else:
        story_next_btn.text = "LANJUT >>"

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
        emit_signal("mission_ready")
        show_temp_instruction("Joystick/WASD: Jalan  |  NYAMAR/Spasi: Bantal  |  AKSI/E: Robot & Kulkas", 3.0)

func _process(delta: float) -> void:
    anim_t += delta

    if state == State.LOADING:
        load_progress = minf(1.0, load_progress + delta * 0.38)
        art_node.queue_redraw()
        if load_progress >= 1.0:
            GameState.loading_done = true
            _enter_state(State.TITLE)
    elif state == State.TITLE:
        art_node.queue_redraw()
    elif state == State.STORY:
        var full_text: String = str(story_lines[story_idx]["text"])
        if int(char_progress) < full_text.length():
            char_progress = minf(float(full_text.length()), char_progress + delta * 42.0)
            story_text_lbl.text = full_text.substr(0, int(char_progress))
        art_node.queue_redraw()

func _on_art_draw() -> void:
    if state == State.LOADING:
        _draw_night_sky(1.0)
        _draw_loading_scene()
    elif state == State.TITLE:
        _draw_night_sky(0.95)
        _draw_title_mascot()
    elif state == State.STORY:
        _draw_night_sky(0.84)
        _draw_story_portrait()

func _draw_night_sky(alpha: float) -> void:
    art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.13, 0.12, 0.25, alpha), true)
    # Bulan sabit pastel
    art_node.draw_circle(Vector2(1090, 115), 52.0, Color(1.0, 0.93, 0.65, alpha))
    art_node.draw_circle(Vector2(1112, 102), 45.0, Color(0.13, 0.12, 0.25, alpha))
    # Bintang berkedip
    for s in stars:
        var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
        art_node.draw_circle(Vector2(s.x, s.y), 2.5 * tw + 1.0, Color(1.0, 0.96, 0.80, tw * alpha))

func _draw_loading_scene() -> void:
    # Awan lantai empuk
    for cx in [440.0, 540.0, 640.0, 740.0, 840.0]:
        art_node.draw_circle(Vector2(cx, 448.0), 42.0, Color(0.24, 0.22, 0.40, 0.8))

    # Donat gemuk berjalan/memantul mengejar salmon gantung!
    var bounce := absf(sin(anim_t * 6.5)) * 18.0
    var cat_pos := Vector2(585.0, 365.0 - bounce)
    _draw_cute_front_cat(cat_pos, 1.35, "happy", anim_t)

    # Salmon bergoyang di ujung tali pancing
    var sway := sin(anim_t * 4.5) * 18.0
    var fish_pos := Vector2(735.0 + sway, 325.0 + cos(anim_t * 4.5) * 8.0)
    art_node.draw_line(Vector2(735.0, 180.0), fish_pos, Color("#FFF4E6"), 2.0, true)
    _draw_salmon_icon(fish_pos, 1.1)

    # Progress bar loading pastel di bawah
    var bar_rect := Rect2(Vector2(410, 515), Vector2(460, 26))
    art_node.draw_rect(bar_rect, Color("#2A2648"), true)
    art_node.draw_rect(Rect2(Vector2(414, 519), Vector2(452.0 * load_progress, 18)), Color("#FF9F4A"), true)
    art_node.draw_rect(bar_rect, Color("#FFF4E6"), false, 3.0)

    # Jejak kaki mungil berkedip sesuai progres
    for i in range(6):
        var px := 440.0 + float(i) * 76.0
        var lit := load_progress >= float(i) / 6.0
        var p_col := Color("#FFE891") if lit else Color(1, 1, 1, 0.18)
        art_node.draw_circle(Vector2(px, 570.0), 7.0, p_col)

func _draw_title_mascot() -> void:
    # Bantal alas besar tempat Donat duduk manis
    art_node.draw_set_transform(Vector2(640, 445), 0.0, Vector2(2.4, 0.65))
    art_node.draw_circle(Vector2.ZERO, 65.0, Color("#564878"))
    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var bob := sin(anim_t * 3.5) * 6.0
    _draw_cute_front_cat(Vector2(640, 385 + bob), 1.55, "sneaky", anim_t)
    _draw_salmon_icon(Vector2(800, 355 + sin(anim_t * 4.2) * 10.0), 1.2)
    _draw_salmon_icon(Vector2(480, 365 + cos(anim_t * 3.8) * 10.0), 1.0)

func _draw_story_portrait() -> void:
    # Bingkai lingkaran potret Donat di atas kotak dialog
    var center := Vector2(640, 305)
    art_node.draw_circle(center, 108.0, Color("#FF9F4A"))
    art_node.draw_circle(center, 100.0, Color("#FFF3DF"))
    var bob := sin(anim_t * 4.5) * 5.0
    _draw_cute_front_cat(center + Vector2(0, 12 + bob), 1.35, current_mood, anim_t)

func _draw_salmon_icon(pos: Vector2, sc: float) -> void:
    art_node.draw_set_transform(pos, sin(anim_t * 3.0) * 0.15, Vector2(sc, sc))
    var body := PackedVector2Array([Vector2(-22, -10), Vector2(18, -12), Vector2(24, 0), Vector2(18, 12), Vector2(-22, 10)])
    art_node.draw_colored_polygon(body, Color("#FF7F6B"))
    art_node.draw_line(Vector2(-10, -9), Vector2(-10, 9), Color("#FFF0E6"), 3.0)
    art_node.draw_line(Vector2(2, -10), Vector2(2, 10), Color("#FFF0E6"), 3.0)
    art_node.draw_line(Vector2(14, -9), Vector2(14, 9), Color("#FFF0E6"), 3.0)
    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_cute_front_cat(pos: Vector2, sc: float, mood: String, t: float) -> void:
    var orange := Color("#FF9F4A")
    var dark_orange := Color("#D97224")
    var cream := Color("#FFF0D9")
    var pink := Color("#FF9EBB")
    var outline := Color("#3D2418")

    art_node.draw_set_transform(pos, 0.0, Vector2(sc, sc))

    # Ekor bergoyang di samping
    var tail_end := Vector2(46.0 + sin(t * 5.0) * 10.0, 12.0 + cos(t * 5.0) * 8.0)
    art_node.draw_line(Vector2(26, 22), tail_end, outline, 13.0, true)
    art_node.draw_line(Vector2(26, 22), tail_end, dark_orange, 9.0, true)
    art_node.draw_circle(tail_end, 5.5, cream)

    # Badan super gembul
    art_node.draw_circle(Vector2(0, 14), 38.0, outline)
    art_node.draw_circle(Vector2(0, 14), 35.0, orange)
    art_node.draw_circle(Vector2(0, 22), 23.0, cream)

    # Kaki depan mungil
    var paw_y := 40.0 + sin(t * 7.0) * 2.5
    art_node.draw_circle(Vector2(-16, paw_y), 9.0, outline)
    art_node.draw_circle(Vector2(-16, paw_y), 7.0, cream)
    art_node.draw_circle(Vector2(16, 40.0 - sin(t * 7.0) * 2.5), 9.0, outline)
    art_node.draw_circle(Vector2(16, 40.0 - sin(t * 7.0) * 2.5), 7.0, cream)

    # Kepala bulat & telinga
    var ear_wiggle := sin(t * 4.0) * 2.5
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(-28, -22), Vector2(-34, -46 + ear_wiggle), Vector2(-10, -34)]), orange)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(28, -22), Vector2(34, -46 - ear_wiggle), Vector2(10, -34)]), orange)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(-25, -24), Vector2(-29, -40 + ear_wiggle), Vector2(-14, -32)]), pink)
    art_node.draw_colored_polygon(PackedVector2Array([Vector2(25, -24), Vector2(29, -40 - ear_wiggle), Vector2(14, -32)]), pink)

    art_node.draw_circle(Vector2(0, -16), 31.0, outline)
    art_node.draw_circle(Vector2(0, -16), 28.5, orange)

    # Belang dahi
    art_node.draw_line(Vector2(0, -42), Vector2(0, -33), dark_orange, 4.0, true)
    art_node.draw_line(Vector2(-9, -40), Vector2(-6, -33), dark_orange, 3.5, true)
    art_node.draw_line(Vector2(9, -40), Vector2(6, -33), dark_orange, 3.5, true)

    # Pipi merona
    art_node.draw_circle(Vector2(-18, -10), 6.0, Color(1.0, 0.56, 0.70, 0.65))
    art_node.draw_circle(Vector2(18, -10), 6.0, Color(1.0, 0.56, 0.70, 0.65))

    # Ekspresi mata sesuai mood
    var blink := fmod(t, 3.4) > 3.25
    if blink or mood == "happy":
        art_node.draw_arc(Vector2(-11, -17), 5.5, PI, TAU, 10, outline, 2.8)
        art_node.draw_arc(Vector2(11, -17), 5.5, PI, TAU, 10, outline, 2.8)
    else:
        art_node.draw_circle(Vector2(-11, -17), 5.5, outline)
        art_node.draw_circle(Vector2(11, -17), 5.5, outline)
        art_node.draw_circle(Vector2(-9.5, -19), 2.0, Color.WHITE)
        art_node.draw_circle(Vector2(12.5, -19), 2.0, Color.WHITE)
        if mood == "sneaky":
            art_node.draw_rect(Rect2(Vector2(-18, -24), Vector2(36, 6)), orange, true)

    # Hidung pink & mulut "w"
    art_node.draw_circle(Vector2(0, -10), 3.2, pink)
    art_node.draw_arc(Vector2(-4, -6), 4.0, 0.0, PI, 8, outline, 2.0)
    art_node.draw_arc(Vector2(4, -6), 4.0, 0.0, PI, 8, outline, 2.0)

    # Tetesan air liur lucu saat mood lapar
    if mood == "hungry":
        art_node.draw_circle(Vector2(8, -1 + absf(sin(t * 4.0)) * 3.0), 3.0, Color("#74C0FC"))

    # Kumis kiri & kanan
    art_node.draw_line(Vector2(-22, -12), Vector2(-36, -15), outline, 1.8, true)
    art_node.draw_line(Vector2(-22, -7), Vector2(-36, -6), outline, 1.8, true)
    art_node.draw_line(Vector2(22, -12), Vector2(36, -15), outline, 1.8, true)
    art_node.draw_line(Vector2(22, -7), Vector2(36, -6), outline, 1.8, true)

    art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
