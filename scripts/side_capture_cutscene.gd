extends Node2D

signal cutscene_finished

const PixelSprites = preload("res://scripts/pixel_sprites.gd")

var rina_x: float = 140.0
var merchant_x: float = 640.0
var char_y: float = 531.0
var cage_x: float = 920.0
var cage_y: float = 521.0

var cat_node: Node2D
var front_overlay: Node2D
var fish_textures: Dictionary = {}

var merchant_has_red: bool = false
var merchant_has_blue: bool = true
var flying_fish: String = "none"
var flying_fish_pos: Vector2 = Vector2.ZERO
var swap_flash_t: float = 0.0

# 0 = Donat pusing "Aduhh!"
# 1 = Kak Rina lari & mengangkat Donat ke pelukannya
# 2 = Pak Pedagang menarik Ikan Salmon keluar dari mulut Donat
# 3 = Pak Pedagang memasukkan Ikan Asin ke mulut Donat
# 4 = Kak Rina menggendong Donat ke kandang
# 5 = Masuk kandang & kunci pintu
# 6 = Selesai
var stage: int = 0
var stage_t: float = 0.0
var hold_t: float = 0.0
var anim_t: float = 0.0
var lift_progress: float = 0.0
var carrying: bool = false
var rina_lifted_announced: bool = false
var cage_locked: bool = false
var merchant_facing_left: bool = true

# Sistem balon dialog typewriter yang sinkron dengan suara karakter!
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

    front_overlay = Node2D.new()
    front_overlay.z_index = 15
    front_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    front_overlay.draw.connect(_on_front_draw)
    add_child(front_overlay)

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    char_y = ground_y - 34.0
    cat_node = target_cat
    cat_node.call("set_captured", true)
    cat_node.call("set_dizzy", true)
    cat_node.call("set_sulky", true)
    cat_node.z_index = 13

    rina_x = minf(start_x, cat_node.position.x - 150.0)
    merchant_x = cat_node.position.x + 230.0
    merchant_facing_left = true
    cage_x = clampf(cat_node.position.x + 370.0, 740.0, 1110.0)
    cage_y = ground_y - 44.0

    stage = 0
    hold_t = 0.55
    _build_bubble()
    _say("Donat: Aduhh! Pusingnya...", "donat")
    SoundManager.play_hurt()
    SoundManager.play_meow()

func _build_bubble() -> void:
    bubble_panel = Panel.new()
    bubble_panel.size = Vector2(400, 48)
    bubble_panel.z_index = 18
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF8EE")
    sb.border_color = Color("#200B38")
    sb.border_width_left = 3
    sb.border_width_top = 3
    sb.border_width_right = 3
    sb.border_width_bottom = 3
    sb.corner_radius_top_left = 18
    sb.corner_radius_top_right = 18
    sb.corner_radius_bottom_left = 18
    sb.corner_radius_bottom_right = 18
    bubble_panel.add_theme_stylebox_override("panel", sb)
    add_child(bubble_panel)

    bubble_lbl = Label.new()
    bubble_lbl.size = Vector2(400, 48)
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
    anim_t += delta * 12.0
    _update_dialog_typing(delta)
    if swap_flash_t > 0.0:
        swap_flash_t = maxf(0.0, swap_flash_t - delta)

    var focus_x := cat_node.position.x
    if stage == 2 or stage == 3:
        focus_x = merchant_x - 30.0
    elif stage == 1 or stage == 4:
        focus_x = rina_x + 20.0
    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(focus_x - 200.0, 20.0, 860.0), char_y - 146.0)

    if stage == 0:
        # Donat jatuh pusing sambil berkata "Aduhh! Pusingnya..."
        cat_node.position.y = move_toward(cat_node.position.y, char_y + 6.0, 480.0 * delta)
        rina_x = move_toward(rina_x, cat_node.position.x - 68.0, 110.0 * delta)
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 1
                hold_t = 0.40
                lift_progress = 0.0
                rina_lifted_announced = false

    elif stage == 1:
        # Kak Rina berlari menempel lalu mengangkat Donat tinggi ke pelukannya!
        var grab_x := cat_node.position.x - 28.0
        if not carrying:
            rina_x = move_toward(rina_x, grab_x, 320.0 * delta)
            if absf(rina_x - grab_x) < 4.0:
                carrying = true
                SoundManager.play_meow()
                _say("Kak Rina: Sini diangkat Kak Rina ya!", "rina")
        else:
            lift_progress = minf(1.0, lift_progress + delta * 2.2)
            _update_carried_cat()
            var m_stop := rina_x + 114.0
            merchant_x = move_toward(merchant_x, m_stop, 230.0 * delta)
            if lift_progress >= 1.0 and absf(merchant_x - m_stop) < 4.0 and _is_dialog_done():
                hold_t -= delta
                if hold_t <= 0.0:
                    stage = 2
                    stage_t = 0.0
                    hold_t = 0.35
                    cat_node.call("set_carried_fish", "none")
                    flying_fish = "red"
                    flying_fish_pos = cat_node.call("get_mouth_position")
                    SoundManager.play_tick()
                    _say("Pak Pedagang: Wah, Ikan Salmon mahal ini!", "merchant")

    elif stage == 2:
        # Ikan Salmon (merah) ditarik keluar dari mulut Donat selaras dengan dialog Pak Pedagang
        _update_carried_cat()
        stage_t += delta
        var t_pull := clampf(stage_t / 0.90, 0.0, 1.0)
        var mouth_pos: Vector2 = cat_node.call("get_mouth_position")
        var m_hand := Vector2(merchant_x - 24.0, char_y - 26.0)
        flying_fish_pos = mouth_pos.lerp(m_hand, t_pull) + Vector2(0, -sin(t_pull * PI) * 26.0)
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
        # Ikan Asin (biru) dimasukkan ke mulut Donat selaras dengan dialog Pak Pedagang
        _update_carried_cat()
        stage_t += delta
        var t_give := clampf(stage_t / 0.90, 0.0, 1.0)
        var m_hand := Vector2(merchant_x - 24.0, char_y - 16.0)
        var mouth_pos: Vector2 = cat_node.call("get_mouth_position")
        flying_fish_pos = m_hand.lerp(mouth_pos, t_give) + Vector2(0, -sin(t_give * PI) * 24.0)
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
                hold_t = 0.30
                _say("Kak Rina: Yuk istirahat di kandang dulu!", "rina")

    elif stage == 4:
        # Kak Rina menggendong Donat menuju kandang sambil berbicara
        _update_carried_cat()
        merchant_facing_left = false
        merchant_x = move_toward(merchant_x, rina_x - 145.0, 190.0 * delta)
        var stop_x := cage_x - 76.0
        rina_x = move_toward(rina_x, stop_x, 215.0 * delta)
        if absf(rina_x - stop_x) < 4.0 and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 5
                hold_t = 0.70
                carrying = false
                cage_locked = true
                cat_node.position = Vector2(cage_x - 6.0, cage_y + 10.0)
                cat_node.z_index = 13
                SoundManager.play_cage_lock()
                SoundManager.play_meow()
                _say("Donat: Meoww... iya deh, Kak Rina...", "donat")

    elif stage == 5:
        # Donat di dalam kandang terkunci, Kak Rina mundur, tunggu dialog selesai!
        rina_x = move_toward(rina_x, cage_x - 128.0, 95.0 * delta)
        if _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 6
                emit_signal("cutscene_finished")

    queue_redraw()
    front_overlay.queue_redraw()

func _update_carried_cat() -> void:
    if cat_node == null:
        return
    var ground_cat_y := char_y + 6.0
    var hug_cat_y := char_y - 24.0
    var cur_y := lerpf(ground_cat_y, hug_cat_y, lift_progress)
    var bob := sin(anim_t) * 3.5 if stage == 4 else sin(anim_t * 0.6) * 1.5
    cat_node.position = Vector2(rina_x + 28.0, cur_y + bob)

func _draw() -> void:
    var outline := Color("#200B38")
    _draw_cage_back(outline)
    _draw_merchant_side(Vector2(merchant_x, char_y), outline)
    _draw_rina_back(Vector2(rina_x, char_y), outline)

func _on_front_draw() -> void:
    var outline := Color("#200B38")

    if carrying:
        var shoulder := Vector2(rina_x + 2.0, char_y - 14.0)
        var elbow := Vector2(rina_x + 22.0, char_y - 2.0)
        var hand := Vector2(rina_x + 42.0, char_y - 12.0)
        front_overlay.draw_line(shoulder, elbow, outline, 13.0, true)
        front_overlay.draw_line(elbow, hand, outline, 12.0, true)
        front_overlay.draw_line(shoulder, elbow, Color("#74C0FC"), 8.0, true)
        front_overlay.draw_line(elbow, hand, Color("#74C0FC"), 7.5, true)
        front_overlay.draw_circle(hand, 6.5, outline)
        front_overlay.draw_circle(hand, 4.8, Color("#FFD6B0"))

    if flying_fish != "none":
        var f_tex: Texture2D = fish_textures["red"] if flying_fish == "red" else fish_textures["blue"]
        front_overlay.draw_circle(flying_fish_pos, 30.0, Color(1.0, 0.94, 0.55, 0.38))
        front_overlay.draw_texture_rect(f_tex, Rect2(flying_fish_pos + Vector2(-34, -15), Vector2(68, 30)), false)

    if swap_flash_t > 0.0 and cat_node != null:
        var mp: Vector2 = cat_node.call("get_mouth_position")
        front_overlay.draw_circle(mp, 26.0 * (swap_flash_t / 0.4), Color(1.0, 0.96, 0.72, 0.65))

    _draw_cage_front(outline)

func _draw_cage_back(outline: Color) -> void:
    var cx := cage_x
    var cy := cage_y
    var bar_col := Color("#5C6B8A")
    draw_rect(Rect2(Vector2(cx - 58, cy - 44), Vector2(116, 88)), Color("#DCE7F5"), true)
    draw_rect(Rect2(Vector2(cx - 44, cy + 20), Vector2(88, 18)), Color("#FFCCD5"), true)
    draw_rect(Rect2(Vector2(cx - 62, cy - 50), Vector2(124, 12)), bar_col, true)
    draw_rect(Rect2(Vector2(cx - 62, cy - 50), Vector2(124, 12)), outline, false, 3.0)
    draw_rect(Rect2(Vector2(cx - 58, cy - 44), Vector2(116, 88)), outline, false, 4.0)

func _draw_cage_front(outline: Color) -> void:
    if not cage_locked:
        return
    var cx := cage_x
    var cy := cage_y
    var bar_col := Color("#5C6B8A")
    for bx in range(int(cx - 44), int(cx + 48), 16):
        front_overlay.draw_line(Vector2(bx, cy - 42), Vector2(bx, cy + 42), bar_col, 3.5)
    front_overlay.draw_line(Vector2(cx - 56, cy), Vector2(cx + 56, cy), bar_col, 3.0)
    front_overlay.draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), Color("#FAB005"), true)
    front_overlay.draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), outline, false, 2.5)

func _draw_merchant_side(pos: Vector2, outline: Color) -> void:
    var moving := (stage == 1 or stage == 4)
    var sw := sin(anim_t) * 12.0 if moving else 0.0
    var dir := -1.0 if merchant_facing_left else 1.0

    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - sw, 34), outline, 11.0, true)
    draw_rect(Rect2(pos + Vector2(-15, -24), Vector2(30, 40)), Color("#2B59C3"), true)
    draw_rect(Rect2(pos + Vector2(-12, -16), Vector2(24, 30)), Color("#FFF8EE"), true)
    draw_rect(Rect2(pos + Vector2(-15, -24), Vector2(30, 40)), outline, false, 3.0)

    var head := pos + Vector2(2.0 * dir, -42)
    draw_circle(head, 16.5, outline)
    draw_circle(head, 14.0, Color("#F2C094"))
    draw_rect(Rect2(head + Vector2(-15, -12), Vector2(30, 7)), Color("#FFFFFF"), true)
    draw_rect(Rect2(head + Vector2(-15, -12), Vector2(30, 7)), outline, false, 2.0)
    draw_circle(head + Vector2(7.0 * dir, -2), 2.5, outline)

    var hand := pos + Vector2(24.0 * dir, -14)
    draw_line(pos + Vector2(6.0 * dir, -12), hand, outline, 10.0, true)
    draw_line(pos + Vector2(6.0 * dir, -12), hand, Color("#2B59C3"), 6.0, true)
    draw_circle(hand, 5.0, Color("#F2C094"))

    if merchant_has_red:
        draw_texture_rect(fish_textures["red"], Rect2(hand + Vector2(-30, -24), Vector2(60, 26)), false)
    elif merchant_has_blue:
        draw_texture_rect(fish_textures["blue"], Rect2(hand + Vector2(-28, -16), Vector2(54, 22)), false)

func _draw_rina_back(pos: Vector2, outline: Color) -> void:
    var moving := (stage == 0 or (stage == 1 and not carrying) or stage == 4 or stage == 5)
    var sw := sin(anim_t) * 12.0 if moving else 0.0
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - sw, 34), outline, 11.0, true)

    if carrying:
        var b_hand := pos + Vector2(36, -24)
        draw_line(pos + Vector2(8, -16), b_hand, outline, 11.0, true)
        draw_line(pos + Vector2(8, -16), b_hand, Color("#4DABF7"), 7.0, true)
        draw_circle(b_hand, 5.5, Color("#FFD6B0"))

    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), Color("#74C0FC"), true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), outline, false, 3.0)

    var head := pos + Vector2(2, -42)
    draw_circle(head + Vector2(-16, -4), 8.5, outline)
    draw_circle(head + Vector2(-16, -4), 6.5, Color("#4A2C2A"))
    draw_circle(head + Vector2(-11, -8), 4.5, Color("#FF8FAB"))
    draw_circle(head, 16.5, outline)
    draw_circle(head, 14.0, Color("#FFD6B0"))
    draw_arc(head, 14.5, PI * 0.75, PI * 2.05, 14, Color("#4A2C2A"), 7.5)
    draw_circle(head + Vector2(7, -2), 2.5, outline)
    draw_circle(head + Vector2(5, 4), 3.0, Color(1.0, 0.56, 0.72, 0.65))

    if not carrying:
        var arm_end := pos + Vector2(18, -2)
        draw_line(pos + Vector2(4, -14), arm_end, outline, 10.0, true)
        draw_line(pos + Vector2(4, -14), arm_end, Color("#74C0FC"), 6.5, true)
