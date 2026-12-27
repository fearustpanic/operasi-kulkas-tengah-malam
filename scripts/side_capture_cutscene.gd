extends Node2D

signal cutscene_finished

const PixelSprites = preload("res://scripts/pixel_sprites.gd")
const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

var rina_x: float = 140.0
var merchant_x: float = 640.0
var ground_y_ref: float = 598.0
var cage_x: float = 920.0

var cat_node: Node2D
var front_overlay: Node2D
var fish_textures: Dictionary = {}
var rina_poses: Array[Texture2D] = []
var rina_run: Array[Texture2D] = []
var merchant_poses: Array[Texture2D] = []
var merchant_run: Array[Texture2D] = []
var items_frames: Array[Texture2D] = []

var merchant_has_red: bool = false
var merchant_has_blue: bool = true
var flying_fish: String = "none"
var flying_fish_pos: Vector2 = Vector2.ZERO
var swap_flash_t: float = 0.0

var stage: int = 0
var stage_t: float = 0.0
var hold_t: float = 0.0
var anim_t: float = 0.0
var lift_progress: float = 0.0
var carrying: bool = false
var cage_locked: bool = false
var merchant_facing_left: bool = true

var bubble_panel: Panel
var bubble_lbl: Label
var bubble_full_text: String = ""
var bubble_chars: float = 0.0
var bubble_voiced_idx: int = -1
var bubble_speaker: String = "donat"

func _ready() -> void:
    z_index = 12
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fish_textures = PixelSprites.make_fish_textures()
    rina_poses = SheetLoader.load_rina_with_cat_skin(GameState.cat_skin_index)
    rina_run = SheetLoader.load_anim_sheet("rina_run_anim", 3, 2)
    merchant_poses = SheetLoader.load_sheet("pedagang_sheet", 3, 2)
    merchant_run = SheetLoader.load_anim_sheet("pedagang_run_anim", 3, 2)
    items_frames = SheetLoader.load_sheet("items_sheet", 3, 2, [3, 4], {3: 0.39, 4: 0.39})

    front_overlay = Node2D.new()
    front_overlay.z_index = 15
    front_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    front_overlay.draw.connect(_on_front_draw)
    add_child(front_overlay)

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    ground_y_ref = ground_y
    cat_node = target_cat
    cat_node.visible = true
    cat_node.call("set_captured", true)
    cat_node.call("set_dizzy", true)
    cat_node.call("set_sulky", true)
    cat_node.z_index = 13

    rina_x = minf(start_x, cat_node.position.x - 165.0)
    merchant_x = cat_node.position.x + 250.0
    merchant_facing_left = true
    cage_x = clampf(cat_node.position.x + 360.0, 740.0, 1080.0)

    stage = 0
    hold_t = 0.55
    _build_bubble()
    _say("Donat: Aduhh! Pusingnya...", "donat")
    SoundManager.play_hurt()
    SoundManager.play_meow()

func _build_bubble() -> void:
    bubble_panel = Panel.new()
    bubble_panel.size = Vector2(410, 48)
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
    bubble_lbl.size = Vector2(410, 48)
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
    if swap_flash_t > 0.0:
        swap_flash_t = maxf(0.0, swap_flash_t - delta)

    var focus_x := cat_node.position.x
    if stage == 2 or stage == 3:
        focus_x = merchant_x - 30.0
    elif stage == 1 or stage == 4 or stage == 5:
        focus_x = rina_x + 25.0
    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(focus_x - 205.0, 20.0, 850.0), ground_y_ref - 202.0)

    if stage == 0:
        cat_node.position.y = move_toward(cat_node.position.y, ground_y_ref - 28.0, 480.0 * delta)
        rina_x = move_toward(rina_x, cat_node.position.x - 75.0, 120.0 * delta)
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 1
                hold_t = 0.40
                lift_progress = 0.0

    elif stage == 1:
        var grab_x := cat_node.position.x - 28.0
        if not carrying:
            rina_x = move_toward(rina_x, grab_x, 320.0 * delta)
            if absf(rina_x - grab_x) < 4.0:
                carrying = true
                cat_node.visible = false
                SoundManager.play_meow()
                _say("Kak Rina: Sini diangkat Kak Rina ya!", "rina")
        else:
            lift_progress = minf(1.0, lift_progress + delta * 2.0)
            var m_stop := rina_x + 145.0
            merchant_x = move_toward(merchant_x, m_stop, 240.0 * delta)
            if lift_progress >= 1.0 and absf(merchant_x - m_stop) < 4.0 and _is_dialog_done():
                hold_t -= delta
                if hold_t <= 0.0:
                    stage = 2
                    stage_t = 0.0
                    hold_t = 0.35
                    cat_node.call("set_carried_fish", "none")
                    flying_fish = "red"
                    flying_fish_pos = Vector2(rina_x + 38.0, ground_y_ref - 65.0)
                    SoundManager.play_tick()
                    _say("Pak Pedagang: Wah, Ikan Salmon mahal ini!", "merchant")

    elif stage == 2:
        stage_t += delta
        var t_pull := clampf(stage_t / 0.85, 0.0, 1.0)
        var start_p := Vector2(rina_x + 38.0, ground_y_ref - 65.0)
        var m_hand := Vector2(merchant_x - 28.0, ground_y_ref - 80.0)
        flying_fish_pos = start_p.lerp(m_hand, t_pull) + Vector2(0, -sin(t_pull * PI) * 28.0)
        if t_pull >= 1.0 and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                merchant_has_red = true
                flying_fish = "blue"
                merchant_has_blue = false
                flying_fish_pos = m_hand
                stage = 3
                stage_t = 0.0
                hold_t = 0.45
                swap_flash_t = 0.35
                SoundManager.play_meow()
                _say("Pak Pedagang: Tukar Ikan Asin dulu ya!", "merchant")

    elif stage == 3:
        stage_t += delta
        var t_give := clampf(stage_t / 0.85, 0.0, 1.0)
        var m_hand := Vector2(merchant_x - 28.0, ground_y_ref - 64.0)
        var end_p := Vector2(rina_x + 38.0, ground_y_ref - 62.0)
        flying_fish_pos = m_hand.lerp(end_p, t_give) + Vector2(0, -sin(t_give * PI) * 24.0)
        if t_give >= 1.0 and flying_fish == "blue":
            flying_fish = "none"
            cat_node.call("set_carried_fish", "blue")
            cat_node.call("set_dizzy", false)
            cat_node.call("set_sulky", true)
            swap_flash_t = 0.40
            SoundManager.play_disguise(true)
            SoundManager.play_meow()
        if flying_fish == "none" and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 4
                hold_t = 0.45
                _say("Kak Rina: Yuk istirahat di kandang dulu!", "rina")

    elif stage == 4:
        merchant_facing_left = false
        merchant_x = move_toward(merchant_x, rina_x - 165.0, 190.0 * delta)
        var stop_x := cage_x - 68.0
        rina_x = move_toward(rina_x, stop_x, 220.0 * delta)
        if absf(rina_x - stop_x) < 4.0 and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 5
                hold_t = 0.85
                carrying = false
                cage_locked = true
                SoundManager.play_cage_lock()
                SoundManager.play_meow()
                _say("Donat: Meoww... iya deh, Kak Rina...", "donat")

    elif stage == 5:
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 6
                emit_signal("cutscene_finished")

    queue_redraw()
    front_overlay.queue_redraw()

func _draw() -> void:
    var fi: int = int(anim_t * 11.0) % 6

    # 1. Pak Pedagang Ikan (pakai animasi lari 6-frame saat berlari, pose khusus saat menukar ikan!)
    var m_tex: Texture2D = null
    var m_running: bool = (stage == 1 and absf(merchant_x - (rina_x + 145.0)) > 6.0) or (stage == 4 and absf(merchant_x - (rina_x - 165.0)) > 8.0)
    if m_running and merchant_run.size() >= 6:
        m_tex = merchant_run[fi]
    elif merchant_poses.size() >= 6:
        var m_idx: int = 2
        if stage == 0:
            m_idx = 1
        elif stage == 2:
            m_idx = 3 if merchant_has_red else 1
        elif stage == 3:
            m_idx = 4
        else:
            m_idx = 5
        m_tex = merchant_poses[m_idx]

    if m_tex != null:
        _draw_sheet_char(self, m_tex, Vector2(merchant_x, ground_y_ref + 4.0), 126.0, merchant_facing_left)

    # 2. Kak Rina (animasi lari 6-frame saat menghampiri Donat -> pose angkat, gendong, kandang!)
    var r_tex: Texture2D = null
    var r_h: float = 128.0
    if (stage == 0 or (stage == 1 and not carrying)) and rina_run.size() >= 6:
        r_tex = rina_run[fi]
    elif rina_poses.size() >= 6:
        var r_idx: int = 3
        if stage == 1 and lift_progress < 0.55:
            r_idx = 2
            r_h = 118.0
        elif stage == 1 or stage == 2 or stage == 3:
            r_idx = 3
        elif stage == 4:
            var dist_cage := absf(rina_x - (cage_x - 68.0))
            r_idx = 3 if dist_cage > 16.0 else 4
            r_h = 128.0 if r_idx == 3 else 126.0
        else:
            r_idx = 5
            r_h = 132.0
        r_tex = rina_poses[r_idx]

    if r_tex != null:
        _draw_sheet_char(self, r_tex, Vector2(rina_x + 20.0, ground_y_ref + 4.0), r_h, false)

func _draw_sheet_char(canvas: Node2D, tex: Texture2D, bottom_pos: Vector2, target_h: float, flip_h: bool) -> void:
    var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
    var dw: float = target_h * aspect
    var sx: float = -1.0 if flip_h else 1.0
    canvas.draw_set_transform(bottom_pos, 0.0, Vector2(sx, 1.0))
    canvas.draw_texture_rect(tex, Rect2(Vector2(-dw * 0.5, -target_h), Vector2(dw, target_h)), false)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _on_front_draw() -> void:
    if flying_fish != "none":
        var f_tex: Texture2D = (items_frames[0] if flying_fish == "red" else items_frames[1]) if items_frames.size() >= 2 else (fish_textures["red"] if flying_fish == "red" else fish_textures["blue"])
        var f_asp: float = float(f_tex.get_width()) / maxf(1.0, float(f_tex.get_height()))
        var fh: float = 32.0
        var fw: float = fh * f_asp
        front_overlay.draw_circle(flying_fish_pos, 28.0, Color(1.0, 0.94, 0.55, 0.36))
        front_overlay.draw_texture_rect(f_tex, Rect2(flying_fish_pos - Vector2(fw * 0.5, fh * 0.5), Vector2(fw, fh)), false)

    if swap_flash_t > 0.0:
        var mp := Vector2(rina_x + 38.0, ground_y_ref - 64.0)
        front_overlay.draw_circle(mp, 26.0 * (swap_flash_t / 0.4), Color(1.0, 0.96, 0.72, 0.65))
