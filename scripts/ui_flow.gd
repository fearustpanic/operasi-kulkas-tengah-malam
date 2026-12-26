extends CanvasLayer

signal mission_ready

const PixelSprites = preload("res://scripts/pixel_sprites.gd")
const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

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
var cat_tex: Dictionary = {}
var donat_sheet: Array[Texture2D] = []
var items_sheet: Array[Texture2D] = []
var menu_bg_tex: Texture2D = null
var fish_tex: Dictionary = {}
var cached_skin: int = -1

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
    fish_tex = PixelSprites.make_fish_textures()
    items_sheet = SheetLoader.load_sheet("items_sheet", 3, 2, [3, 4], {3: 0.39, 4: 0.39})
    menu_bg_tex = SheetLoader.load_single_texture("market_bg")
    _refresh_cat_tex()

    # Bintang KHUSUS di langit bagian paling atas (y=12..120) agar tidak menimpa bangunan, judul, atau kucing!
    for i in range(26):
        stars.append(Vector3(randf_range(30.0, 1250.0), randf_range(12.0, 118.0), randf_range(0.0, TAU)))

    # Layer latar belakang menu (selalu menutup gameplay di belakang Setting/Title/Story!)
    bg_art_node = Node2D.new()
    bg_art_node.z_index = -1
    bg_art_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    bg_art_node.draw.connect(_on_bg_draw)
    add_child(bg_art_node)

    _build_title_ui()
    _build_settings_ui()
    _build_story_ui()
    _build_toast_ui()

    # Layer depan untuk maskot Donat di Loading / Title / Settings / Story
    fg_art_node = Node2D.new()
    fg_art_node.z_index = 5
    fg_art_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fg_art_node.draw.connect(_on_fg_draw)
    add_child(fg_art_node)

    if not GameState.loading_done:
        _enter_state(State.LOADING)
    elif GameState.skip_title_once:
        GameState.skip_title_once = false
        _start_level_story()
    else:
        _enter_state(State.TITLE)

func _refresh_cat_tex() -> void:
    if cached_skin != GameState.cat_skin_index:
        cached_skin = GameState.cat_skin_index
        donat_sheet = SheetLoader.load_donat_skin(cached_skin)
        cat_tex = PixelSprites.make_cat_textures(GameState.get_cat_palette())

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
    title_lbl.add_theme_color_override("font_outline_color", Color("#200B38"))
    title_lbl.add_theme_constant_override("outline_size", 10)
    title_container.add_child(title_lbl)

    var sub_lbl := Label.new()
    sub_lbl.text = "~ Misi Curi Ikan Salmon di Pasar Kota ~"
    sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub_lbl.position = Vector2(340, 218)
    sub_lbl.size = Vector2(600, 36)
    sub_lbl.add_theme_font_size_override("font_size", 21)
    sub_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
    sub_lbl.add_theme_color_override("font_outline_color", Color("#200B38"))
    sub_lbl.add_theme_constant_override("outline_size", 5)
    title_container.add_child(sub_lbl)

    var start_btn := Button.new()
    start_btn.text = "MULAI MAIN"
    start_btn.position = Vector2(355, 528)
    start_btn.size = Vector2(270, 72)
    _style_button(start_btn, Color("#FF9408"), Color("#FFB03B"), Color("#200B38"), Color("#200B38"), 24)
    start_btn.pressed.connect(func():
        SoundManager.play_mount()
        _start_level_story()
    )
    title_container.add_child(start_btn)

    var set_btn := Button.new()
    set_btn.text = "SETTING WARNA"
    set_btn.position = Vector2(655, 528)
    set_btn.size = Vector2(270, 72)
    _style_button(set_btn, Color("#8AB4F8"), Color("#B8D4FF"), Color("#200B38"), Color("#200B38"), 22)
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
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 16, 5))
    settings_container.add_child(card)

    var hdr := Label.new()
    hdr.text = "SETTING WARNA KUCING DONAT"
    hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hdr.position = Vector2(50, 24)
    hdr.size = Vector2(700, 44)
    hdr.add_theme_font_size_override("font_size", 28)
    hdr.add_theme_color_override("font_color", Color("#200B38"))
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
        _style_button(btn, base_c, base_c.lightened(0.12), spot_c, Color("#200B38"), 17)
        var captured_idx: int = i
        btn.pressed.connect(func():
            GameState.cat_skin_index = captured_idx
            _refresh_cat_tex()
            SoundManager.play_meow()
            _refresh_settings_ui()
        )
        card.add_child(btn)
        skin_buttons.append(btn)

    var done_btn := Button.new()
    done_btn.text = "SIMPAN & KEMBALI"
    done_btn.position = Vector2(250, 456)
    done_btn.size = Vector2(300, 58)
    _style_button(done_btn, Color("#69DB7C"), Color("#8CE99A"), Color("#200B38"), Color("#200B38"), 20)
    done_btn.pressed.connect(func():
        SoundManager.play_mount()
        _enter_state(State.TITLE)
    )
    card.add_child(done_btn)

func _refresh_settings_ui() -> void:
    _refresh_cat_tex()
    var pal: Dictionary = GameState.get_cat_palette()
    skin_name_lbl.text = "Pilihan Aktif: %s" % str(pal["name"])
    for i in range(skin_buttons.size()):
        var sk: Dictionary = GameState.cat_skins[i]
        var base_c: Color = sk["base"]
        var border_c: Color = Color("#200B38") if i == GameState.cat_skin_index else sk["spot"]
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
    lvl_badge.add_theme_stylebox_override("panel", _make_style(Color("#FF9408"), Color("#200B38"), 12, 4))
    story_container.add_child(lvl_badge)

    story_level_lbl = Label.new()
    story_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story_level_lbl.size = Vector2(460, 48)
    story_level_lbl.add_theme_font_size_override("font_size", 21)
    story_level_lbl.add_theme_color_override("font_color", Color("#200B38"))
    lvl_badge.add_child(story_level_lbl)

    var card := Panel.new()
    card.position = Vector2(190, 430)
    card.size = Vector2(900, 215)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 16, 5))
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
    story_text_lbl.add_theme_color_override("font_color", Color("#200B38"))
    card.add_child(story_text_lbl)

    story_next_btn = Button.new()
    story_next_btn.text = "LANJUT >>"
    story_next_btn.position = Vector2(675, 148)
    story_next_btn.size = Vector2(195, 48)
    _style_button(story_next_btn, Color("#FFE66D"), Color("#FFF099"), Color("#200B38"), Color("#200B38"), 19)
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
    _refresh_cat_tex()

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
    # Selalu tutup gameplay di belakang Loading, Title, Settings, dan Story!
    if menu_bg_tex != null:
        bg_art_node.draw_texture_rect(menu_bg_tex, Rect2(Vector2.ZERO, Vector2(1280, 720)), false, Color("#6A84B8"))
        var dim_a: float = 0.62 if state == State.SETTINGS else 0.46
        bg_art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.06, 0.09, 0.20, dim_a), true)
    else:
        bg_art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#14284B"), true)

    for s in stars:
        var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
        bg_art_node.draw_rect(Rect2(Vector2(s.x, s.y), Vector2(3, 3)), Color(1.0, 0.96, 0.80, tw * 0.85), true)

func _on_fg_draw() -> void:
    if state == State.LOADING:
        _draw_loading_scene()
    elif state == State.TITLE:
        _draw_title_mascot()
    elif state == State.SETTINGS:
        var center := Vector2(640, 262)
        fg_art_node.draw_circle(center, 78.0, Color("#200B38"))
        fg_art_node.draw_circle(center, 73.0, Color("#2D6A9F"))
        var bob := sin(anim_t * 5.0) * 3.5
        if donat_sheet.size() >= 6:
            var d_tex: Texture2D = donat_sheet[0]
            var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
            var dh: float = 96.0
            var dw: float = dh * asp
            fg_art_node.draw_texture_rect(d_tex, Rect2(center + Vector2(-dw * 0.5, -dh * 0.5 + bob), Vector2(dw, dh)), false)
        else:
            var tex: Texture2D = cat_tex["idle"]
            fg_art_node.draw_texture_rect(tex, Rect2(center + Vector2(-60, -52 + bob), Vector2(120, 96)), false)
    elif state == State.STORY:
        _draw_story_portrait()

func _draw_loading_scene() -> void:
    var bounce := absf(sin(anim_t * 7.0)) * 18.0
    if donat_sheet.size() >= 6:
        var d_tex: Texture2D = donat_sheet[1]
        var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
        fg_art_node.draw_texture_rect(d_tex, Rect2(Vector2(485, 290 - bounce), Vector2(126.0 * asp, 126.0)), false)
    else:
        var tex: Texture2D = cat_tex["run1"]
        fg_art_node.draw_texture_rect(tex, Rect2(Vector2(500, 300 - bounce), Vector2(144, 114)), false)

    var sway := sin(anim_t * 4.5) * 16.0
    var fish_pos := Vector2(740.0 + sway, 325.0 + cos(anim_t * 4.5) * 8.0)
    fg_art_node.draw_line(Vector2(740.0, 175.0), fish_pos, Color("#FFF8EE"), 3.0)
    var r_tex: Texture2D = items_sheet[0] if items_sheet.size() >= 2 else fish_tex["red"]
    var r_asp: float = float(r_tex.get_width()) / maxf(1.0, float(r_tex.get_height()))
    fg_art_node.draw_texture_rect(r_tex, Rect2(fish_pos + Vector2(-46, -22), Vector2(44.0 * r_asp, 44.0)), false)

    var bar_y := 520.0
    fg_art_node.draw_rect(Rect2(Vector2(416, bar_y - 14), Vector2(448, 28)), Color("#200B38"), true)
    fg_art_node.draw_rect(Rect2(Vector2(422, bar_y - 9), Vector2(436.0 * load_progress, 18)), Color("#FF9408"), true)

func _draw_title_mascot() -> void:
    # Alas bayangan lembut di bawah Donat agar tampak menapak rapi (tidak melayang canggung di atas atap)
    fg_art_node.draw_set_transform(Vector2(640, 448), 0.0, Vector2(2.3, 0.55))
    fg_art_node.draw_circle(Vector2.ZERO, 54.0, Color(0.06, 0.08, 0.18, 0.55))
    fg_art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var bob := sin(anim_t * 4.0) * 5.0
    if donat_sheet.size() >= 6:
        var d_tex: Texture2D = donat_sheet[0]
        var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
        var dh: float = 148.0
        var dw: float = dh * asp
        fg_art_node.draw_texture_rect(d_tex, Rect2(Vector2(640.0 - dw * 0.5, 304.0 + bob), Vector2(dw, dh)), false)
    else:
        fg_art_node.draw_texture_rect(cat_tex["idle"], Rect2(Vector2(552, 304 + bob), Vector2(176, 140)), false)

    var r_tex: Texture2D = items_sheet[0] if items_sheet.size() >= 2 else fish_tex["red"]
    var r_asp: float = float(r_tex.get_width()) / maxf(1.0, float(r_tex.get_height()))
    fg_art_node.draw_texture_rect(r_tex, Rect2(Vector2(780, 344 + sin(anim_t * 4.2) * 7.0), Vector2(44.0 * r_asp, 44.0)), false)

    var b_tex: Texture2D = items_sheet[1] if items_sheet.size() >= 2 else fish_tex["blue"]
    var b_asp: float = float(b_tex.get_width()) / maxf(1.0, float(b_tex.get_height()))
    fg_art_node.draw_texture_rect(b_tex, Rect2(Vector2(398, 352 + cos(anim_t * 3.8) * 7.0), Vector2(36.0 * b_asp, 36.0)), false)

func _draw_story_portrait() -> void:
    var center := Vector2(640, 295)
    fg_art_node.draw_circle(center, 102.0, Color("#200B38"))
    fg_art_node.draw_circle(center, 95.0, Color("#2D6A9F"))
    var talk_bob := -absf(sin(anim_t * 14.0)) * 8.0 if is_speaking_now else sin(anim_t * 3.0) * 2.5
    if donat_sheet.size() >= 6:
        var s_idx: int = 5 if current_mood == "hungry" else (2 if current_mood == "happy" else 0)
        var d_tex: Texture2D = donat_sheet[s_idx]
        var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
        var dh: float = 122.0
        var dw: float = dh * asp
        fg_art_node.draw_texture_rect(d_tex, Rect2(center + Vector2(-dw * 0.5, -dh * 0.5 + talk_bob), Vector2(dw, dh)), false)
    else:
        fg_art_node.draw_texture_rect(cat_tex["idle"], Rect2(center + Vector2(-72, -58 + talk_bob), Vector2(144, 114)), false)
