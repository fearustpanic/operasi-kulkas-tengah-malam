extends CanvasLayer

signal mission_ready

const PixelSprites = preload("res://scripts/pixel_sprites.gd")
const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

enum State { LOADING, TITLE, STORY, HIDDEN }

var state: int = State.LOADING
var anim_t: float = 0.0
var load_progress: float = 0.0

var story_lines: Array = []
var story_idx: int = 0
var char_progress: float = 0.0
var last_voiced_idx: int = -1
var current_mood: String = "hungry"

var bg_art_node: Node2D
var fg_art_node: Node2D
var stars: Array[Vector3] = []
var donat_poses: Array[Texture2D] = []
var donat_run: Array[Texture2D] = []
var donat_eat: Array[Texture2D] = []
var items_sheet: Array[Texture2D] = []
var menu_bg_tex: Texture2D = null
var fish_tex: Dictionary = {}

# Urutan frame animasi makan ikan agar terlihat santai & lucu (jeda sejenak di awal & akhir)
var eat_sequence: Array[int] = [0, 0, 1, 2, 3, 4, 5, 5]

var title_container: Control
var title_record_lbl: Label

var story_container: Control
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
    donat_poses = SheetLoader.load_sheet("donat_sheet", 3, 2)
    donat_run = SheetLoader.load_anim_sheet("donat_run_anim", 3, 2)
    donat_eat = SheetLoader.load_anim_sheet("donat_eat_anim", 3, 2, 280)

    for i in range(26):
        stars.append(Vector3(randf_range(30.0, 1250.0), randf_range(12.0, 118.0), randf_range(0.0, TAU)))

    bg_art_node = Node2D.new()
    bg_art_node.z_index = -1
    bg_art_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    bg_art_node.draw.connect(_on_bg_draw)
    add_child(bg_art_node)

    _build_title_ui()
    _build_story_ui()
    _build_toast_ui()

    fg_art_node = Node2D.new()
    fg_art_node.z_index = 5
    fg_art_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fg_art_node.draw.connect(_on_fg_draw)
    add_child(fg_art_node)

    if not GameState.loading_done:
        _enter_state(State.LOADING)
    elif GameState.skip_title_once:
        GameState.skip_title_once = false
        _start_story()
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

    var rec_badge := Panel.new()
    rec_badge.position = Vector2(930, 22)
    rec_badge.size = Vector2(320, 44)
    rec_badge.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 12, 3))
    title_container.add_child(rec_badge)

    title_record_lbl = Label.new()
    title_record_lbl.size = Vector2(320, 44)
    title_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_record_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title_record_lbl.add_theme_font_size_override("font_size", 17)
    title_record_lbl.add_theme_color_override("font_color", Color("#D96B27"))
    rec_badge.add_child(title_record_lbl)

    var title_lbl := Label.new()
    title_lbl.text = "OPERASI KULKAS\nTENGAH MALAM"
    title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_lbl.position = Vector2(240, 56)
    title_lbl.size = Vector2(800, 145)
    title_lbl.add_theme_font_size_override("font_size", 54)
    title_lbl.add_theme_color_override("font_color", Color("#FFE891"))
    title_lbl.add_theme_color_override("font_outline_color", Color("#200B38"))
    title_lbl.add_theme_constant_override("outline_size", 10)
    title_container.add_child(title_lbl)

    var sub_lbl := Label.new()
    sub_lbl.text = "~ Petualangan Donat di Pasar Ikan ~"
    sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub_lbl.position = Vector2(340, 202)
    sub_lbl.size = Vector2(600, 36)
    sub_lbl.add_theme_font_size_override("font_size", 21)
    sub_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
    sub_lbl.add_theme_color_override("font_outline_color", Color("#200B38"))
    sub_lbl.add_theme_constant_override("outline_size", 5)
    title_container.add_child(sub_lbl)

    var start_btn := Button.new()
    start_btn.text = "MULAI MAIN"
    start_btn.position = Vector2(490, 536)
    start_btn.size = Vector2(300, 74)
    _style_button(start_btn, Color("#FF9408"), Color("#FFB03B"), Color("#200B38"), Color("#200B38"), 25)
    start_btn.pressed.connect(func():
        SoundManager.play_mount()
        _start_story()
    )
    title_container.add_child(start_btn)

func _build_story_ui() -> void:
    story_container = Control.new()
    story_container.size = Vector2(1280, 720)
    add_child(story_container)

    var story_menu_btn := Button.new()
    story_menu_btn.text = "< MENU"
    story_menu_btn.position = Vector2(24, 22)
    story_menu_btn.size = Vector2(118, 44)
    _style_button(story_menu_btn, Color("#8AB4F8"), Color("#B8D4FF"), Color("#200B38"), Color("#200B38"), 17)
    story_menu_btn.pressed.connect(func():
        SoundManager.play_tick()
        _enter_state(State.TITLE)
    )
    story_container.add_child(story_menu_btn)

    var header_badge := Panel.new()
    header_badge.position = Vector2(410, 112)
    header_badge.size = Vector2(460, 48)
    header_badge.add_theme_stylebox_override("panel", _make_style(Color("#FF9408"), Color("#200B38"), 12, 4))
    story_container.add_child(header_badge)

    var header_lbl := Label.new()
    header_lbl.text = "PASAR IKAN TAMIMARU"
    header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header_lbl.size = Vector2(460, 48)
    header_lbl.add_theme_font_size_override("font_size", 21)
    header_lbl.add_theme_color_override("font_color", Color("#200B38"))
    header_badge.add_child(header_lbl)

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
    story_container.visible = (state == State.STORY)
    bg_art_node.visible = (state != State.HIDDEN)
    fg_art_node.visible = (state != State.HIDDEN)
    if title_record_lbl != null:
        title_record_lbl.text = "Rekor: %dm  |  Skor: %d" % [GameState.best_distance, GameState.best_score]
    bg_art_node.queue_redraw()
    fg_art_node.queue_redraw()

func _start_story() -> void:
    story_lines = GameState.get_story_lines()
    story_idx = 0
    _load_story_line()
    _enter_state(State.STORY)

func _load_story_line() -> void:
    var entry: Dictionary = story_lines[story_idx]
    story_speaker_lbl.text = str(entry["speaker"])
    current_mood = str(entry["mood"])
    story_text_lbl.text = ""
    char_progress = 0.0
    last_voiced_idx = -1
    story_next_btn.text = "MULAI!" if story_idx == story_lines.size() - 1 else "LANJUT >>"
    SoundManager.play_bgm("cute")
    SoundManager.play_meow()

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
    elif state == State.TITLE:
        bg_art_node.queue_redraw()
        fg_art_node.queue_redraw()
    elif state == State.STORY:
        var full_text: String = str(story_lines[story_idx]["text"])
        if int(char_progress) < full_text.length():
            char_progress = minf(float(full_text.length()), char_progress + delta * 28.0)
            var cur_len: int = int(char_progress)
            story_text_lbl.text = full_text.substr(0, cur_len)
            if cur_len > 0 and cur_len - last_voiced_idx >= 3:
                var ch: String = full_text.substr(cur_len - 1, 1)
                if ch != " " and ch != "." and ch != ",":
                    SoundManager.play_char_voice("donat")
                    last_voiced_idx = cur_len
        bg_art_node.queue_redraw()
        fg_art_node.queue_redraw()

func _on_bg_draw() -> void:
    if state == State.HIDDEN:
        return
    if menu_bg_tex != null:
        bg_art_node.draw_texture_rect(menu_bg_tex, Rect2(Vector2.ZERO, Vector2(1280, 720)), false, Color("#6A84B8"))
        bg_art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.06, 0.09, 0.20, 0.48), true)
    else:
        bg_art_node.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#14284B"), true)

    for s in stars:
        var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
        bg_art_node.draw_rect(Rect2(Vector2(s.x, s.y), Vector2(3, 3)), Color(1.0, 0.96, 0.80, tw * 0.85), true)

func _on_fg_draw() -> void:
    if state == State.LOADING:
        var fi: int = int(anim_t * 10.0) % 6
        var d_tex: Texture2D = donat_run[fi] if donat_run.size() >= 6 else (donat_poses[0] if donat_poses.size() >= 1 else null)
        if d_tex != null:
            var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
            var dh: float = 128.0
            var dw: float = dh * asp
            fg_art_node.draw_texture_rect(d_tex, Rect2(Vector2(550.0 - dw * 0.5, 428.0 - dh), Vector2(dw, dh)), false)

        var sway := sin(anim_t * 4.5) * 14.0
        var fish_pos := Vector2(738.0 + sway, 338.0 + cos(anim_t * 4.5) * 7.0)
        fg_art_node.draw_line(Vector2(738.0, 180.0), fish_pos, Color("#FFF8EE"), 3.0)
        var r_tex: Texture2D = items_sheet[0] if items_sheet.size() >= 2 else fish_tex["red"]
        var r_asp: float = float(r_tex.get_width()) / maxf(1.0, float(r_tex.get_height()))
        fg_art_node.draw_texture_rect(r_tex, Rect2(fish_pos + Vector2(-46, -22), Vector2(44.0 * r_asp, 44.0)), false)

        var bar_y := 520.0
        fg_art_node.draw_rect(Rect2(Vector2(416, bar_y - 14), Vector2(448, 28)), Color("#200B38"), true)
        fg_art_node.draw_rect(Rect2(Vector2(422, bar_y - 9), Vector2(436.0 * load_progress, 18)), Color("#FF9408"), true)

    elif state == State.TITLE:
        # Scene Home: Donat duduk lahap memakan Ikan Salmon di piring kayu!
        fg_art_node.draw_set_transform(Vector2(640, 480), 0.0, Vector2(3.1, 0.52))
        fg_art_node.draw_circle(Vector2.ZERO, 58.0, Color(0.05, 0.07, 0.16, 0.56))
        fg_art_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

        if donat_eat.size() >= 6:
            var seq_idx: int = int(anim_t * 2.6) % eat_sequence.size()
            var eat_frame: int = eat_sequence[seq_idx]
            var e_tex: Texture2D = donat_eat[eat_frame]
            var asp: float = float(e_tex.get_width()) / maxf(1.0, float(e_tex.get_height()))
            var dh: float = 205.0
            var dw: float = dh * asp
            fg_art_node.draw_texture_rect(e_tex, Rect2(Vector2(640.0 - dw * 0.5, 488.0 - dh), Vector2(dw, dh)), false)
        elif donat_poses.size() >= 1:
            var d_tex: Texture2D = donat_poses[0]
            var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
            var dh: float = 156.0
            var dw: float = dh * asp
            fg_art_node.draw_texture_rect(d_tex, Rect2(Vector2(640.0 - dw * 0.5, 476.0 - dh), Vector2(dw, dh)), false)

    elif state == State.STORY:
        var center := Vector2(640, 295)
        fg_art_node.draw_circle(center, 102.0, Color("#200B38"))
        fg_art_node.draw_circle(center, 95.0, Color("#2D6A9F"))
        if donat_poses.size() >= 6:
            var s_idx: int = 5 if current_mood == "hungry" else (2 if current_mood == "happy" else 0)
            var d_tex: Texture2D = donat_poses[s_idx]
            var asp: float = float(d_tex.get_width()) / maxf(1.0, float(d_tex.get_height()))
            var dh: float = 128.0
            var dw: float = dh * asp
            fg_art_node.draw_texture_rect(d_tex, Rect2(center + Vector2(-dw * 0.5, -dh * 0.5 + 4.0), Vector2(dw, dh)), false)
