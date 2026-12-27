extends Node2D

signal cutscene_finished

const AnimActors = preload("res://scripts/anim_actors.gd")

var rina_x: float = 140.0
var merchant_x: float = 640.0
var ground_y_ref: float = 598.0
var cage_x: float = 920.0

var cat_node: Node2D
var front_overlay: Node2D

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
    front_overlay = Node2D.new()
    front_overlay.z_index = 15
    front_overlay.draw.connect(_on_front_draw)
    add_child(front_overlay)

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    ground_y_ref = ground_y
    cat_node = target_cat
    cat_node.visible = true
    cat_node.call("set_captured", true)
    cat_node.call("set_dizzy", true)
    cat_node.call("set_sulky", false)
    cat_node.call("set_being_carried", false)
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
    sb.border_color = Color("#24152E")
    sb.border_width_left = 3
    sb.border_width_top = 3
    sb.border_width_right = 3
    sb.border_width_bottom = 3
    sb.corner_radius_top_left = 14
    sb.corner_radius_top_right = 14
    sb.corner_radius_bottom_left = 14
    sb.corner_radius_bottom_right = 14
    bubble_panel.add_theme_stylebox_override("panel", sb)
    add_child(bubble_panel)

    bubble_lbl = Label.new()
    bubble_lbl.size = Vector2(410, 48)
    bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    bubble_lbl.add_theme_font_size_override("font_size", 15)
    bubble_lbl.add_theme_color_override("font_color", Color("#24152E"))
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
    elif stage == 1 or stage == 4 or stage == 5:
        focus_x = rina_x + 25.0
    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(focus_x - 205.0, 20.0, 850.0), ground_y_ref - 178.0)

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
        var grab_x := cat_node.position.x - 30.0
        if not carrying:
            rina_x = move_toward(rina_x, grab_x, 320.0 * delta)
            if absf(rina_x - grab_x) < 4.0:
                carrying = true
                cat_node.call("set_being_carried", true)
                SoundManager.play_meow()
                _say("Kak Rina: Sini diangkat Kak Rina ya!", "rina")
        else:
            lift_progress = minf(1.0, lift_progress + delta * 2.2)
            _update_carried_cat()
            var m_stop := rina_x + 132.0
            merchant_x = move_toward(merchant_x, m_stop, 240.0 * delta)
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
        _update_carried_cat()
        stage_t += delta
        var t_pull := clampf(stage_t / 0.85, 0.0, 1.0)
        var start_p: Vector2 = cat_node.call("get_mouth_position")
        var m_hand := Vector2(merchant_x - 32.0, ground_y_ref - 66.0)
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
        _update_carried_cat()
        stage_t += delta
        var t_give := clampf(stage_t / 0.85, 0.0, 1.0)
        var m_hand := Vector2(merchant_x - 32.0, ground_y_ref - 58.0)
        var end_p: Vector2 = cat_node.call("get_mouth_position")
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
                hold_t = 0.40
                _say("Kak Rina: Yuk istirahat di kandang dulu!", "rina")

    elif stage == 4:
        _update_carried_cat()
        merchant_facing_left = false
        merchant_x = move_toward(merchant_x, rina_x - 165.0, 190.0 * delta)
        var stop_x := cage_x - 84.0
        rina_x = move_toward(rina_x, stop_x, 220.0 * delta)
        if absf(rina_x - stop_x) < 4.0 and _is_dialog_done():
            hold_t -= delta
            if hold_t <= 0.0:
                stage = 5
                hold_t = 0.85
                carrying = false
                cage_locked = true
                cat_node.call("set_being_carried", false)
                cat_node.position = Vector2(cage_x - 8.0, ground_y_ref - 32.0)
                cat_node.z_index = 13
                SoundManager.play_cage_lock()
                SoundManager.play_meow()
                _say("Donat: Meoww... iya deh, Kak Rina...", "donat")

    elif stage == 5:
        rina_x = move_toward(rina_x, cage_x - 134.0, 100.0 * delta)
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
    var cur_y := lerpf(ground_y_ref - 28.0, ground_y_ref - 58.0, lift_progress)
    var bob := -absf(sin(anim_t * 0.75)) * 4.5 if stage == 4 else sin(anim_t * 0.5) * 1.5
    cat_node.position = Vector2(rina_x + 30.0, cur_y + bob)

func _draw() -> void:
    _draw_cage_back()

    var talking_m := 0.8 if (not _is_dialog_done() and bubble_speaker == "merchant") else 0.0
    var talking_r := 0.8 if (not _is_dialog_done() and bubble_speaker == "rina") else 0.0

    # Pak Pedagang Ikan (animasi sendi penuh!)
    var m_pose := "run"
    var m_fish := "none"
    if stage == 0:
        m_pose = "idle"
        m_fish = "blue"
    elif stage == 1:
        m_pose = "run" if absf(merchant_x - (rina_x + 132.0)) > 6.0 else "idle"
        m_fish = "blue"
    elif stage == 2:
        m_pose = "offer"
        m_fish = "red" if merchant_has_red else "none"
    elif stage == 3:
        m_pose = "offer"
        m_fish = "red"
    else:
        m_pose = "run" if absf(merchant_x - (rina_x - 165.0)) > 8.0 else "celebrate"
        m_fish = "red"

    AnimActors.draw_human(self, Vector2(merchant_x, ground_y_ref), "merchant", anim_t, merchant_facing_left, m_pose, talking_m, m_fish, false)

    # Kak Rina (berlari -> membungkuk angkat -> menggendong -> mundur!)
    var r_pose := "run"
    if stage == 1 and carrying and lift_progress < 0.45:
        r_pose = "bend"
    elif carrying:
        r_pose = "carry"
    elif stage == 5 and absf(rina_x - (cage_x - 134.0)) < 6.0:
        r_pose = "idle"
    AnimActors.draw_human(self, Vector2(rina_x, ground_y_ref), "rina", anim_t, false, r_pose, talking_r, "none", false)

func _on_front_draw() -> void:
    # 1. Lengan depan Kak Rina melingkar DI DEPAN perut Donat saat menggendong!
    if carrying and lift_progress >= 0.45:
        AnimActors.draw_human(front_overlay, Vector2(rina_x, ground_y_ref), "rina", anim_t, false, "carry", 0.0, "none", true)

    # 2. Ikan melayang saat ditarik keluar / dimasukkan ke mulut Donat!
    if flying_fish != "none":
        front_overlay.draw_circle(flying_fish_pos, 28.0, Color(1.0, 0.94, 0.55, 0.36))
        AnimActors.draw_fish(front_overlay, flying_fish_pos, flying_fish, 1.05, anim_t)

    if swap_flash_t > 0.0 and cat_node != null:
        var mp: Vector2 = cat_node.call("get_mouth_position")
        front_overlay.draw_circle(mp, 26.0 * (swap_flash_t / 0.4), Color(1.0, 0.96, 0.72, 0.65))

    # 3. Jeruji depan kandang & gembok emas
    _draw_cage_front()

func _draw_cage_back() -> void:
    var outline := Color("#24152E")
    var cx := cage_x
    var cy := ground_y_ref - 44.0
    draw_rect(Rect2(Vector2(cx - 58, cy - 42), Vector2(116, 86)), Color("#DCE7F5"), true)
    draw_rect(Rect2(Vector2(cx - 46, cy + 20), Vector2(92, 18)), Color("#FFCCD5"), true)
    draw_rect(Rect2(Vector2(cx - 62, cy - 48), Vector2(124, 12)), Color("#5C6B8A"), true)
    draw_rect(Rect2(Vector2(cx - 62, cy - 48), Vector2(124, 12)), outline, false, 3.0)
    draw_rect(Rect2(Vector2(cx - 58, cy - 42), Vector2(116, 86)), outline, false, 4.0)

func _draw_cage_front() -> void:
    if not cage_locked:
        return
    var outline := Color("#24152E")
    var cx := cage_x
    var cy := ground_y_ref - 44.0
    var bar_col := Color("#5C6B8A")
    for bx in range(int(cx - 44), int(cx + 48), 16):
        front_overlay.draw_line(Vector2(bx, cy - 40), Vector2(bx, cy + 42), bar_col, 3.5)
    front_overlay.draw_line(Vector2(cx - 56, cy), Vector2(cx + 56, cy), bar_col, 3.0)
    front_overlay.draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), Color("#FAB005"), true)
    front_overlay.draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), outline, false, 2.5)
